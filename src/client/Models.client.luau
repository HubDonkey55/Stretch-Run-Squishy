--!strict
-- 월드의 자리 표시 상자마다 Blender 모델을 놓고, 가로등과 오븐의 불빛 세기를 맞춥니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ModelKit = require(script.Parent:WaitForChild("ModelKit")) :: any
local config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MallangiConfig")
local world = workspace:WaitForChild("World")
-- 그림자가 눈에 잘 띄지 않는 모델은 그림자를 꺼서 렉을 줄입니다
local NO_SHADOW: { [string]: boolean } = { BakeryWall = true, BakeryPillar = true, BakeryNest = true, FlourSacks = true, BerryPlanter = true, MenuBoard = true, World1SignText = true, SkyGate = true }

-- 불빛: 등마다 적힌 Lux 값 x MallangiConfig의 LampPower. 로블록스에는 실제 럭스 단위가 없어 400을 밝기 1로 봅니다.
local function watchLight(light: Instance)
	if not light:IsA("PointLight") or light:GetAttribute("Lux") == nil then return end
	local function refresh()
		light.Brightness = ((light:GetAttribute("Lux") or 0) :: number) / 400 * ((config:GetAttribute("LampPower") or 1) :: number)
			* (1 + 2 * ((config:GetAttribute("NightGlow") or 0) :: number)) -- 밤에는 세 배까지(DayNight.luau)
	end
	refresh()
	light:GetAttributeChangedSignal("Lux"):Connect(refresh)
	config:GetAttributeChangedSignal("LampPower"):Connect(refresh)
	config:GetAttributeChangedSignal("NightGlow"):Connect(refresh)
end

local folder = Instance.new("Folder")
folder.Name = "ModelVisuals"
folder.Parent = workspace
local function place(marker: BasePart)
	local kind = marker:GetAttribute("Model")
	if type(kind) ~= "string" then return end
	local copy = ModelKit.get(kind) :: MeshPart?
	if not copy then
		marker.Transparency = 0 -- 모델 대신 상자라도 보이게
		return
	end
	local data = ModelKit.data(kind)
	local scale = Vector3.new((marker:GetAttribute("ScaleX") or 1) :: number, (marker:GetAttribute("ScaleY") or 1) :: number, (marker:GetAttribute("ScaleZ") or 1) :: number)
	copy.Name = marker.Name
	copy.Size = data.size * scale
	copy.CFrame = marker.CFrame * CFrame.new(0, -marker.Size.Y / 2, 0) * CFrame.new(data.center * scale)
	copy.CastShadow = not NO_SHADOW[kind]
	copy.Parent = folder
end
-- 로딩창(Loading.client.luau)에 진행률을 알립니다: 만들 모델 종류 수와 만든 수
local player = game:GetService("Players").LocalPlayer
local kinds: { [string]: boolean } = {}
local total, done, placed = 0, 0, 0
local items = world:GetDescendants()
for _, item in items do
	local kind = item:GetAttribute("Model")
	if type(kind) == "string" and not kinds[kind] then
		kinds[kind] = true
		total += 1
	end
end
player:SetAttribute("LoadTotal", total)
for _, item in items do
	local kind = item:GetAttribute("Model")
	if item:IsA("BasePart") and type(kind) == "string" then
		place(item)
		if kinds[kind] then
			kinds[kind] = nil
			done += 1
			player:SetAttribute("LoadDone", done)
		end
		placed += 1
		if placed % 4 == 0 then task.wait() end -- 한 번에 몰아 그려 화면이 멈추지 않게
	else
		watchLight(item)
	end
end
player:SetAttribute("LoadReady", true)
print(string.format("[모델] %d개를 배치했습니다", #folder:GetChildren()))
