--!strict
-- 낮과 밤. 서버 시계를 보고 각자 화면에서 계산하므로 모두가 같은 시각을 보고, 서버는 할 일이 없습니다.
-- 해가 움직이면 그림자도 함께 돕니다. 길이는 MallangiConfig의 DayMinutes, NightMinutes(분).
-- ClockLock에 0~24를 적으면 그 시각에 멈춥니다(-1이면 흐름). 시험하거나 화면을 찍을 때 씁니다.
-- 방긋 웃는 해와 쿨쿨 자는 초승달은 실제 햇빛과 달빛이 오는 쪽 하늘에 떠서 늘 나를 봅니다(모델: assets/blender/make_sky.py).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MallangiConfig")
local ModelKit = require(script.Parent:WaitForChild("ModelKit")) :: any

local AFTERNOON = 15.5 -- 로딩창과 도감에서 말랑이를 볼 때의 시각
local FAR, SUN_SIZE, MOON_SIZE = 450, 3.4, 3.4 -- 해와 달까지의 거리(스터드), 크기 배율
local STEP = if UserInputService.TouchEnabled then 0.25 else 0.1 -- 빛을 고치는 간격(초). 휴대폰은 덜 자주
type Look = { ambient: Color3, outdoor: Color3, brightness: number, exposure: number, tint: Color3, haze: Color3, decay: Color3 }
-- 밤에도 길과 몬스터가 보여야 하므로 많이 어둡게 하지 않습니다
local DAY: Look = { ambient = Color3.new(0.36, 0.34, 0.36), outdoor = Color3.new(0.46, 0.44, 0.47), brightness = 2.1, exposure = -0.08, tint = Color3.new(0, 0, 0), haze = Color3.new(0.7, 0.72, 0.74), decay = Color3.new(0.5, 0.5, 0.54) }
local DUSK: Look = { ambient = Color3.new(0.37, 0.31, 0.35), outdoor = Color3.new(0.48, 0.39, 0.43), brightness = 1.6, exposure = 0, tint = Color3.new(0.16, 0.06, 0), haze = Color3.new(0.86, 0.68, 0.62), decay = Color3.new(0.62, 0.44, 0.46) }
local NIGHT: Look = { ambient = Color3.new(0.29, 0.29, 0.4), outdoor = Color3.new(0.33, 0.35, 0.5), brightness = 1.1, exposure = 0.12, tint = Color3.new(0, 0.01, 0.06), haze = Color3.new(0.34, 0.37, 0.54), decay = Color3.new(0.22, 0.23, 0.38) }

local DayNight = {}
local held, started = false, false
local lastLook: number? = nil
local function setting(name: string, default: number): number
	local v = config:GetAttribute(name)
	return if type(v) == "number" then v else default
end
-- 지금 시각(0~24). 낮은 6시~18시, 밤은 18시~6시로 고르게 흐릅니다. 서버가 처음 열린 때와 관계없이 모든 서버가 같습니다.
function DayNight.clock(now: number): number
	local lock = setting("ClockLock", -1)
	if lock >= 0 then return lock % 24 end
	local day, night = math.max(0.1, setting("DayMinutes", 6)) * 60, math.max(0.1, setting("NightMinutes", 4)) * 60
	local t = now % (day + night)
	return if t < day then 6 + t / day * 12 else (18 + (t - day) / night * 12) % 24
end
-- 지금 그림자를 만드는 빛이 오는 쪽(낮에는 해, 밤에는 달)과 그 세기(0~1)
function DayNight.light(): (Vector3, number)
	local sun = Lighting:GetSunDirection()
	if sun.Y > 0 then return sun, math.min(1, sun.Y * 1.6) end
	local moon = Lighting:GetMoonDirection()
	return moon, math.clamp(moon.Y * 1.6, 0, 1) * 0.4
end
local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function apply(clock: number)
	if lastLook == clock then return end
	lastLook = clock
	Lighting.ClockTime = clock
	local high = Lighting:GetSunDirection().Y
	local day = smooth(-0.12, 0.12, high) -- 0 밤, 1 낮
	local dusk = 1 - smooth(0, 0.32, math.abs(high)) -- 해가 땅에 가까울 때만 노을빛
	local function mix(get: (Look) -> Color3): Color3 return get(NIGHT):Lerp(get(DAY), day):Lerp(get(DUSK), dusk * 0.85) end
	local function num(get: (Look) -> number): number
		local v = get(NIGHT) + (get(DAY) - get(NIGHT)) * day
		return v + (get(DUSK) - v) * dusk * 0.85
	end
	Lighting.Ambient, Lighting.OutdoorAmbient = mix(function(l) return l.ambient end), mix(function(l) return l.outdoor end)
	Lighting.Brightness, Lighting.ExposureCompensation = num(function(l) return l.brightness end), num(function(l) return l.exposure end)
	Lighting.ColorShift_Top = mix(function(l) return l.tint end)
	local haze = Lighting:FindFirstChildOfClass("Atmosphere")
	if haze then haze.Color, haze.Decay = mix(function(l) return l.haze end), mix(function(l) return l.decay end) end
	-- 어두워지면 등이 밝아집니다(Models.client.luau). 등이 많아 조금씩 끊어서 바꿉니다
	config:SetAttribute("NightGlow", math.floor((1 - day) * 20 + 0.5) / 20)
end
-- 도감에서 말랑이를 볼 때처럼 밝은 오후 빛이 필요하면 멈춥니다. 바로 적용됩니다.
function DayNight.hold(on: boolean)
	held = on
	if on then apply(AFTERNOON) end
end
-- 한낮의 해가 머리 꼭대기가 아니라 1구역 쪽 하늘에 45도쯤 떠서 달릴 때 보이도록 위도를 고릅니다.
local function aim()
	local best, score = 0, math.huge
	local before = Lighting.ClockTime
	Lighting.ClockTime = 12
	for latitude = -70, 70, 5 do
		Lighting.GeographicLatitude = latitude
		local sun = Lighting:GetSunDirection()
		local miss = math.abs(sun.Y - 0.72) + (if sun.Z > 0 then 1 else 0)
		if miss < score then best, score = latitude, miss end
	end
	Lighting.GeographicLatitude, Lighting.ClockTime = best, before
end

type Star = { model: Model, parts: { { part: MeshPart, center: Vector3, size: Vector3, spin: number } }, scale: number, shown: boolean }
local function body(name: string, kinds: { { any } }, scale: number, glow: Color3, clear: number): Star?
	local model = Instance.new("Model")
	model.Name = name
	local parts = {}
	for _, k in kinds do
		local part = ModelKit.get(k[1])
		if not part then
			model:Destroy()
			return nil
		end
		local data = ModelKit.data(k[1])
		part.Name, part.CastShadow, part.Parent = k[1], false, model -- 제 빛을 가리지 않게 그림자를 끕니다
		table.insert(parts, { part = part, center = data.center, size = data.size, spin = k[2] })
	end
	-- 빛을 등지고 있어 어둡게 보이므로 옅은 색을 덧씌워 밝힙니다(Neon은 눈이 아파 쓰지 않음)
	local shine = Instance.new("Highlight")
	shine.FillColor, shine.FillTransparency, shine.OutlineTransparency, shine.DepthMode = glow, clear, 1, Enum.HighlightDepthMode.Occluded
	shine.Parent = model
	return { model = model, parts = parts, scale = scale, shown = false }
end
local function draw(star: Star, eye: Vector3, way: Vector3, tilt: number, breathe: number, t: number): boolean
	local rise = smooth(-0.16, -0.02, way.Y) -- 땅 가까이에서 커지며 떠오릅니다
	local show = rise > 0.01
	if show ~= star.shown then
		star.shown = show
		star.model.Parent = if show then workspace else nil
	end
	if not show then return false end
	local at = eye + way * FAR
	local base = CFrame.lookAt(at, eye) * CFrame.Angles(0, 0, tilt)
	local scale = star.scale * rise * breathe
	for _, p in star.parts do
		p.part.Size = p.size * scale
		p.part.CFrame = base * CFrame.Angles(0, 0, t * p.spin) * CFrame.new(p.center * scale)
	end
	return true
end
local function snore(): (BasePart, { TextLabel }) -- 달 옆으로 떠오르는 z z z
	local spot = Instance.new("Part")
	spot.Name, spot.Size, spot.Transparency = "Snore", Vector3.one, 1
	spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch, spot.CastShadow = true, false, false, false, false
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.LightInfluence, gui.MaxDistance = UDim2.fromScale(44, 44), 0, FAR * 2
	gui.Parent = spot
	local letters = {}
	for i = 1, 3 do
		local z = Instance.new("TextLabel")
		z.BackgroundTransparency, z.Text, z.Font, z.TextScaled = 1, "z", Enum.Font.FredokaOne, true
		z.TextColor3, z.AnchorPoint, z.Parent = Color3.fromRGB(222, 226, 250), Vector2.new(0.5, 0.5), gui
		letters[i] = z
	end
	return spot, letters
end

function DayNight.start()
	if started then return end
	started = true
	local player = Players.LocalPlayer
	-- 로블록스의 기본 해와 달은 숨기고 별만 남깁니다
	local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	sky.SunAngularSize, sky.MoonAngularSize = 0, 0
	sky.Parent = Lighting
	local sun: Star?, moon: Star? = nil, nil
	local spot, letters = snore()
	task.spawn(function()
		while not player:GetAttribute("LoadReady") do task.wait(0.2) end -- 월드 모델이 먼저입니다
		sun = body("SmilingSun", { { "SunFace", 0 }, { "SunRays", 0.12 } }, SUN_SIZE, Color3.fromRGB(255, 226, 140), 0.6)
		moon = body("SleepyMoon", { { "SleepyMoon", 0 } }, MOON_SIZE, Color3.fromRGB(224, 229, 246), 0.62)
	end)
	local since, entered = STEP, false
	RunService.RenderStepped:Connect(function(dt: number)
		-- 로딩창이 끝난 뒤에 시작합니다. 그 전에는 로딩창의 말랑이를 비추는 빛을 건드리지 않습니다
		if not entered then
			if not player:GetAttribute("Entered") then return end
			entered = true
			aim()
		end
		since += dt
		local now = workspace:GetServerTimeNow()
		if since >= STEP then
			since = 0
			apply(if held then AFTERNOON else DayNight.clock(now)) -- 도감을 보는 동안에는 오후에 머뭅니다
		end
		local camera = workspace.CurrentCamera
		if not camera then return end
		local eye, t = camera.CFrame.Position, now % 3600
		if sun then draw(sun, eye, Lighting:GetSunDirection(), math.sin(t * 0.9) * 0.07, 1 + math.sin(t * 1.8) * 0.015, t) end
		if moon then
			local breath = math.sin(t * 1.3) -- 새근새근 숨 쉬기
			local way = Lighting:GetMoonDirection()
			local up = draw(moon, eye, way, math.sin(t * 0.65) * 0.05, 1 + breath * 0.03, t)
			spot.Parent = if up then workspace else nil
			if up then
				spot.CFrame = CFrame.lookAt(eye + way * FAR, eye) * CFrame.new(-34, 34, -14) -- 모자 옆 위쪽
				for i, z in letters do
					local k = (t * 0.28 + i / 3) % 1
					z.Position = UDim2.fromScale(0.2 + k * 0.6 + math.sin(k * 9) * 0.04, 0.85 - k * 0.7)
					z.Size = UDim2.fromScale(0.16 + k * 0.2, 0.16 + k * 0.2)
					z.TextTransparency = 1 - math.min(1, k * 5, (1 - k) * 3) * 0.9
				end
			end
		end
	end)
end
return DayNight
