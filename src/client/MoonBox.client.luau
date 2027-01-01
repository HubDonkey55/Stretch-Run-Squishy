--!strict
-- 달빛 박스의 모습(임시)과 알림. 박스 자체는 Visuals가 등급 색으로 그리고, 여기서는 달빛 기둥과 위에 뜬 작은 달을 더합니다.
-- 언제 나오는지는 서버(Night.luau)가 정합니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Words = require(script.Parent:WaitForChild("Words")) :: any
local ModelKit = require(script.Parent:WaitForChild("ModelKit")) :: any
local items = ReplicatedStorage:WaitForChild("Items")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local touch = UserInputService.TouchEnabled
local MOON, INK, NAVY = Color3.fromRGB(214, 222, 250), Color3.fromRGB(53, 23, 45), Color3.fromRGB(88, 94, 150)
local TALL, SMALL = 55, 0.2 -- 달빛 기둥의 높이, 작은 달의 크기 배율

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
-- 달빛 기둥: Neon 없이 Beam으로 은은하게
local base = make("Part", { Name = "MoonGlow", Size = Vector3.one, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
local low = make("Attachment", { Position = Vector3.new(0, -2, 0) }, base)
local high = make("Attachment", { Position = Vector3.new(0, TALL, 0) }, base)
make("Beam", { Attachment0 = low, Attachment1 = high, Width0 = 7, Width1 = 3, FaceCamera = true, LightEmission = 0.35, LightInfluence = 0, Segments = 1, Color = ColorSequence.new(MOON), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }) }, base)
make("PointLight", { Color = MOON, Brightness = 0.9, Range = 24, Shadows = false }, base)
local small: any = nil
-- 1구역이 장애물 코스면 결승의 상자가 달빛 박스입니다
local zone = workspace:WaitForChild("World"):WaitForChild("Zone1")
local course = zone:FindFirstChild("Obby")
local prize = (if course then course:FindFirstChild("Prize") else nil) :: BasePart?
task.spawn(function()
	while not player:GetAttribute("LoadReady") do task.wait(0.5) end
	small = ModelKit.get("SleepyMoon")
	if small then small.Name, small.CastShadow, small.Size = "SmallMoon", false, small.Size * SMALL end
end)
RunService.RenderStepped:Connect(function()
	local at: Vector3? = nil
	for _, f in items:GetChildren() do
		if f:GetAttribute("Moon") == true and f:GetAttribute("Boxed") == true and f:GetAttribute("Phase") ~= "gone" then at = f:GetAttribute("Rest") :: Vector3 end
	end
	if prize and ReplicatedStorage:GetAttribute("MoonBox") == "on" then at = prize.Position + Vector3.new(0, 1.5, 0) end
	base.Parent = if at then workspace else nil
	if small then small.Parent = if at then workspace else nil end
	if not at then return end
	base.Position = at
	local camera = workspace.CurrentCamera
	if small and camera then
		local t = os.clock()
		local spot = at + Vector3.new(0, 11 + math.sin(t * 1.3) * 0.5, 0)
		local eye = camera.CFrame.Position
		small.CFrame = CFrame.lookAt(spot, Vector3.new(eye.X, spot.Y, eye.Z + 0.01)) * CFrame.Angles(0, 0, math.sin(t * 0.8) * 0.12)
	end
end)

-- 알림
local gui = make("ScreenGui", { Name = "MoonNotice", ResetOnSpawn = false, DisplayOrder = 11, Enabled = false })
local box = make("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if touch then 148 else 184), Size = UDim2.new(0.94, 0, 0, if touch then 40 else 54), BackgroundColor3 = NAVY, BackgroundTransparency = 0.1, BorderSizePixel = 0 }, gui)
make("UISizeConstraint", { MaxSize = Vector2.new(if touch then 340 else 480, 80) }, box)
make("UICorner", { CornerRadius = UDim.new(0, 16) }, box)
make("UIStroke", { Color = MOON, Thickness = 2 }, box)
local words = make("TextLabel", { Name = "Words", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), BackgroundTransparency = 1, FontFace = Fonts.title, TextSize = if touch then 13 else 17, TextWrapped = true, TextColor3 = Color3.fromRGB(255, 252, 246), Text = "" }, box)
make("UIStroke", { Color = INK, Thickness = 1 }, words)
gui.Parent = playerGui
local waiting: string? = nil
local picture: string? = nil -- 문구가 정해진 알림은 도현체 그림으로
local left = 0
local function hear()
	local state = ReplicatedStorage:GetAttribute("MoonBox")
	if state == "on" then
		waiting, picture = "달빛 박스가 나타났어요!", "moonOn"
	elseif state == "taken" then
		waiting = tostring(ReplicatedStorage:GetAttribute("MoonWinner") or "누군가") .. " 님이 달빛 박스를 데려갔어요!"
		picture = nil
	elseif state == "gone" then
		waiting, picture = "달빛 박스가 사라졌어요", "moonGone"
	end
end
ReplicatedStorage:GetAttributeChangedSignal("MoonBox"):Connect(hear)
if ReplicatedStorage:GetAttribute("MoonBox") == "on" then hear() end -- 밤에 들어온 사람에게도. 지난 소식은 알리지 않습니다
while true do
	local free = mainGui.Enabled and ((player:GetAttribute("TutorialStep") or 0) :: number) == 0
	if waiting and free then
		words.Text, waiting, left = waiting, nil, 5
		Words.put(words, picture, if touch then 21 else 28)
	end
	left = math.max(0, left - 0.25)
	gui.Enabled = left > 0 and free
	task.wait(0.25)
end
