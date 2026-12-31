--!strict
-- 반사광 흉내. 로블록스에는 진짜 글로벌 일루미네이션이 없어서, 내 주변 바닥의 색을 읽어 그 색의 약한 빛을 아래에서 비춥니다.
-- 분홍 길에서는 몸 아래쪽이 분홍빛, 풀밭에서는 초록빛을 띱니다. 그늘에서는 약해집니다. 내 화면에서만 움직입니다.
-- 빛은 바닥 "아래"에 둡니다. 바닥 윗면은 빛을 등지고 있어 발밑에 밝은 얼룩이 생기지 않습니다.
-- 세기는 MallangiConfig의 BounceLight(0이면 끔). 그림자 자체는 build_world.py의 Lighting 설정이 만듭니다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MallangiConfig")
local DayNight = require(script.Parent:WaitForChild("DayNight")) :: any
DayNight.start() -- 낮과 밤
local world = workspace:WaitForChild("World")
local player = Players.LocalPlayer

local POWER, SHADE = 0.7, 0.2 -- 햇빛 아래에서의 세기, 그늘에서 남는 비율
local RANGE, DEPTH = 15, 3 -- 빛이 닿는 거리, 바닥 아래로 내리는 깊이
local SPOTS, AROUND, EVERY = 6, 5, 0.06 -- 살피는 자리 수, 그 반지름, 한 자리씩 살피는 간격(초)
local LAMPS = if UserInputService.TouchEnabled then 0 else 2 -- 그림자를 내는 가까운 가로등 수. 휴대폰은 렉 때문에 끕니다

local holder = Instance.new("Part")
holder.Name, holder.Size, holder.Transparency = "BounceLight", Vector3.one, 1
holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = true, false, false, false, false
local bounce = Instance.new("PointLight")
bounce.Range, bounce.Brightness, bounce.Shadows = RANGE, 0, false
bounce.Parent = holder
holder.Parent = workspace

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { world }
-- 보이지 않는 상자는 지나쳐서 실제로 보이는 것만 찾습니다
local function look(from: Vector3, way: Vector3): RaycastResult?
	local left = way.Magnitude
	local unit = way.Unit
	for _ = 1, 5 do
		local hit = workspace:Raycast(from, unit * left, params)
		if not hit then return nil end
		if hit.Instance.Transparency < 0.5 then return hit end
		left -= hit.Distance + 0.05
		if left <= 0 then return nil end
		from = hit.Position + unit * 0.05
	end
	return nil
end

type Spot = { color: Color3, sun: number }
local spots: { Spot } = {}
local turn, floorY = 0, nil :: number?
local function sample(at: Vector3)
	turn = turn % SPOTS + 1
	local a = turn / SPOTS * math.pi * 2
	local hit = look(at + Vector3.new(math.cos(a) * AROUND, 2, math.sin(a) * AROUND), Vector3.new(0, -30, 0))
	if not hit then
		spots[turn] = nil :: any
		return
	end
	floorY = hit.Position.Y
	local from, strength = DayNight.light() -- 낮에는 해, 밤에는 달
	local lit = from.Y > 0.05 and look(hit.Position + Vector3.new(0, 0.1, 0), from * 150) == nil
	spots[turn] = { color = (hit.Instance :: BasePart).Color, sun = if lit then strength else SHADE * strength }
end

local lamps: { PointLight } = {}
for _, item in world:GetDescendants() do
	if item:IsA("PointLight") and item:GetAttribute("LampShadow") then table.insert(lamps, item) end
end
local function nearLamps(at: Vector3)
	if LAMPS == 0 then return end
	table.sort(lamps, function(a, b)
		return ((a.Parent :: BasePart).Position - at).Magnitude < ((b.Parent :: BasePart).Position - at).Magnitude
	end)
	for i, lamp in lamps do
		local on = i <= LAMPS and ((lamp.Parent :: BasePart).Position - at).Magnitude < 70
		if lamp.Shadows ~= on then lamp.Shadows = on end
	end
end

local wait1, wait2 = 0, 0
RunService.Heartbeat:Connect(function(dt: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local power = POWER * ((config:GetAttribute("BounceLight") or 1) :: number)
	if not root or power <= 0 then
		bounce.Brightness = 0
		return
	end
	wait1 += dt
	wait2 += dt
	if wait1 >= EVERY then
		wait1 = 0
		sample(root.Position)
	end
	if wait2 >= 0.5 then
		wait2 = 0
		nearLamps(root.Position)
	end
	local r, g, b, sun, n = 0, 0, 0, 0, 0
	for i = 1, SPOTS do
		local s = spots[i]
		if s then
			r += s.color.R * s.sun
			g += s.color.G * s.sun
			b += s.color.B * s.sun
			sun += s.sun
			n += 1
		end
	end
	local ease = 1 - math.exp(-dt * 5) -- 색이 툭 바뀌지 않고 스며들게
	if n > 0 and sun > 0 and floorY then
		bounce.Color = bounce.Color:Lerp(Color3.new(r / sun, g / sun, b / sun), ease)
		bounce.Brightness += (power * sun / SPOTS - bounce.Brightness) * ease
		holder.Position = Vector3.new(root.Position.X, floorY - DEPTH, root.Position.Z)
	else
		bounce.Brightness -= bounce.Brightness * ease
	end
end)
