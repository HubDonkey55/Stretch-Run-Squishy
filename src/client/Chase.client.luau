--!strict
-- 훔쳐서 도망치는 동안의 안내(임시 모양): 몬스터가 깨면 "도망쳐!", 마을까지 남은 거리, 몬스터가 바로 뒤에 오면 "바로 뒤에 있어요!"
-- 화면 가장자리의 붉은 빛, 심장 소리, 흔들림은 Effects.client.luau가 맡습니다. 판정에는 영향을 주지 않습니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Words = require(script.Parent:WaitForChild("Words")) :: any
local viewOf = require(script.Parent:WaitForChild("MonsterView")) :: any -- 나를 쫓는 몬스터만
local actors = ReplicatedStorage:WaitForChild("Actors")
local items = ReplicatedStorage:WaitForChild("Items")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local touch = UserInputService.TouchEnabled
local HOME_Z = 5 -- 서버(Carry.luau)의 마을 선과 같은 값
local CLOSE = 13 -- 이보다 가까우면 글이 바뀝니다(스터드)
local ROSE, DEEP, WHITE = Color3.fromRGB(222, 116, 122), Color3.fromRGB(196, 78, 92), Color3.fromRGB(255, 252, 246)

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
local gui = make("ScreenGui", { Name = "ChaseNotice", ResetOnSpawn = false, DisplayOrder = 9, Enabled = false })
local W, H = if touch then 176 else 280, if touch then 44 else 66
local box = make("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(W, H), BackgroundColor3 = ROSE, BorderSizePixel = 0 }, gui)
make("UICorner", { CornerRadius = UDim.new(0, 18) }, box)
make("UIStroke", { Color = WHITE, Thickness = 3 }, box)
local scale = make("UIScale", {}, box)
local head = make("TextLabel", { Name = "Head", Size = UDim2.new(1, 0, 0.62, 0), BackgroundTransparency = 1, FontFace = Fonts.title, TextSize = if touch then 19 else 29, TextColor3 = WHITE, Text = "도망쳐!" }, box)
local far = make("TextLabel", { Name = "Far", RichText = true, Position = UDim2.fromScale(0, 0.58), Size = UDim2.new(1, 0, 0.36, 0), BackgroundTransparency = 1, FontFace = Fonts.title, TextSize = if touch then 12 else 16, TextColor3 = WHITE, Text = "" }, box)
Fonts.puff(far, DEEP, 2)
local function place() -- 세로로 든 휴대폰은 위쪽 버튼 두 줄 아래로
	box.Position = UDim2.new(0.5, 0, 0, if touch and gui.AbsoluteSize.X < 480 then 182 else 8)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
gui.Parent = playerGui
place()

Words.ready({ "run", "behind" })
local function carrying(): boolean
	for _, f in items:GetChildren() do
		if f:GetAttribute("Phase") == "held" and (f:GetAttribute("A") == player.UserId or (f:GetAttribute("B") == player.UserId and not f:GetAttribute("Ai"))) then return true end
	end
	return false
end
-- 나를 쫓는 가장 가까운 몬스터까지의 거리. 없으면 nil
local function nearest(at: Vector3): number?
	local best: number? = nil
	for _, actor in actors:GetChildren() do
		if actor:GetAttribute("Role") ~= "monster" then continue end
		local now = viewOf(actor)
		local mode = now:GetAttribute("Mode")
		if mode ~= "chase" and mode ~= "alert" then continue end
		local pos = now:GetAttribute("Pos") :: Vector3
		local d = Vector3.new(pos.X - at.X, 0, pos.Z - at.Z).Magnitude
		if not best or d < best then best = d end
	end
	return best
end
local clock, since = 0, 0
RunService.Heartbeat:Connect(function(dt: number)
	clock += dt
	since += dt
	if since >= 0.1 then
		since = 0
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local danger = if root and mainGui.Enabled and carrying() then nearest(root.Position) else nil
		gui.Enabled = danger ~= nil
		if root and danger then
			local close = danger < CLOSE
			head.Text = if close then "바로 뒤에 있어요!" else "도망쳐!"
			Words.put(head, if close then "behind" else "run", if touch then (if close then 19 else 22) else (if close then 29 else 34), "center", 0.56)
			box.BackgroundColor3 = if close then DEEP else ROSE
			far.Text = Fonts.mix(string.format("마을까지 %d", math.max(0, math.ceil(HOME_Z - root.Position.Z))), "run")
		end
	end
	-- 두근거림. 움직임 줄이기를 켠 사람에게는 가만히 둡니다
	if gui.Enabled then scale.Scale = if GuiService.ReducedMotionEnabled then 1 else 1 + math.abs(math.sin(clock * 5)) * 0.05 end
end)
