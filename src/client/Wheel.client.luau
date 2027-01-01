--!strict
-- 말랑 관람차를 천천히 돌립니다(Codex 모델, assets/blender/Festival/Wheel). 자리는 build_world.py, 그리기는 Models.client.luau가 합니다.
-- 서버 시계로 계산해 모두 같은 모습을 봅니다. 탑승칸과 문은 축을 따라 자리만 옮기고 늘 똑바로 섭니다. 아직 탈 수는 없습니다.
local RunService = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local LAP = 60 -- 한 바퀴 도는 시간(초)
local CABINS, RADIUS = 8, 23
local FAR = 420 -- 카메라가 이보다 멀면 멈춰 둡니다(스터드)

while not player:GetAttribute("LoadReady") do task.wait(0.5) end
local spot = workspace:WaitForChild("World"):WaitForChild("LobbyDeco"):FindFirstChild("SkyWheelHub") :: BasePart?
if not spot then return end
local hub = spot.Position
local visuals = workspace:WaitForChild("ModelVisuals")
local wheel = visuals:FindFirstChild("SkyWheel") :: BasePart?
if not wheel then return end -- 모델을 못 그리는 기기에서는 상자가 제자리에 서 있습니다
local function axis(angle: number): Vector3 return hub + Vector3.new(-RADIUS * math.cos(angle), RADIUS * math.sin(angle), 0) end

local parts: { BasePart } = { wheel }
local offsets: { CFrame } = { CFrame.new(-hub) * wheel.CFrame } -- 바퀴는 축 기준 자리, 나머지는 자기 축에서 떨어진 만큼
local angles: { number } = { 0 }
for n = 0, CABINS - 1 do
	local angle = n * math.pi * 2 / CABINS
	for _, name in { "SkyCabin" .. n, "SkyGate" .. n } do
		local part = visuals:FindFirstChild(name) :: BasePart?
		if not part then continue end
		table.insert(parts, part)
		table.insert(offsets, CFrame.new(-axis(angle)) * part.CFrame)
		table.insert(angles, angle)
	end
end
local frames: { CFrame } = table.create(#parts)
RunService.Heartbeat:Connect(function()
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - hub).Magnitude > FAR then return end
	local phase = workspace:GetServerTimeNow() % LAP / LAP * math.pi * 2
	frames[1] = CFrame.new(hub) * CFrame.Angles(0, 0, -phase) * offsets[1]
	for i = 2, #parts do frames[i] = CFrame.new(axis(angles[i] + phase)) * offsets[i] end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end)
