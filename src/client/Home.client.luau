--!strict
-- 내 마켓 위의 집 아이콘과 "집으로" 버튼(임시 모양). 순간이동은 서버(Main.server.luau의 goHome)가 합니다.
-- 말랑이를 들고 있을 때는 갈 수 없습니다. 몬스터를 피해 옮기는 놀이가 없어지기 때문입니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local drawHouse = require(script.Parent:WaitForChild("HomeIcon")) :: any
local remote = ReplicatedStorage:WaitForChild("MallangiInput") :: RemoteEvent
local items = ReplicatedStorage:WaitForChild("Items")
local plots = workspace:WaitForChild("World"):WaitForChild("Plots")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local toast = mainGui:WaitForChild("Toast") :: TextLabel
local touch = UserInputService.TouchEnabled
local WHITE, INK = Color3.fromRGB(255, 252, 246), Color3.fromRGB(53, 23, 45)
local NEAR = 45 -- 이보다 가까우면 집 표시를 숨깁니다(스터드)

-- 내 마켓 표시: 멀리서도, 벽 너머로도 보입니다
local marker = Instance.new("BillboardGui")
marker.Name, marker.ResetOnSpawn, marker.AlwaysOnTop, marker.LightInfluence = "HomeMarker", false, true, 0
marker.Size, marker.StudsOffsetWorldSpace, marker.Enabled = UDim2.fromOffset(if touch then 38 else 50, if touch then 38 else 50), Vector3.new(0, 18, 0), false
drawHouse(marker)
marker.Parent = playerGui
local counter: BasePart? = nil
local function findHome()
	counter = nil
	for _, plot in plots:GetChildren() do
		if plot:GetAttribute("Owner") == player.UserId then counter = plot:FindFirstChild("ShopCounter") :: BasePart? end
	end
	marker.Adornee = counter
end
for _, plot in plots:GetChildren() do plot:GetAttributeChangedSignal("Owner"):Connect(findHome) end
findHome()

-- "집으로" 버튼. PC는 오른쪽 가운데, 휴대폰은 오른쪽 위 "오늘의 목표" 왼쪽(두 손 자리를 피함). 가방 버튼(Bag.client.luau)이 바로 옆입니다
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.Enabled = "HomeButton", false, 5, false
local button = Instance.new("TextButton")
button.Name, button.Text, button.BackgroundTransparency, button.AnchorPoint = "Button", "", 1, Vector2.new(1, 0)
button.Size = UDim2.fromOffset(if touch then 36 else 58, if touch then 36 else 58)
button.Parent = gui
drawHouse(button)
if not touch then
	local word = Instance.new("TextLabel")
	word.Name, word.Text, word.FontFace, word.TextSize, word.TextColor3 = "Word", "집으로", Fonts.title, 14, WHITE
	word.BackgroundTransparency, word.Position, word.Size = 1, UDim2.new(0, 0, 1, 3), UDim2.new(1, 0, 0, 18)
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness, edge.Parent = INK, 2, word
	word.Parent = button
end
local function place()
	local wide = gui.AbsoluteSize.X
	-- 세로로 든 휴대폰은 한 줄 내려온 상점과 도감 버튼의 아래로 내립니다
	button.Position = if not touch then UDim2.new(1, -16, 0.4, 0) elseif wide < 480 then UDim2.new(1, -8, 0, 138) else UDim2.new(1, -132, 0, 52)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
gui.Parent = playerGui
place()

local function carrying(): boolean
	for _, f in items:GetChildren() do
		local phase = f:GetAttribute("Phase")
		if (phase == "held" or phase == "waiting") and (f:GetAttribute("A") == player.UserId or (f:GetAttribute("B") == player.UserId and not f:GetAttribute("Ai"))) then return true end
	end
	return false
end
local telling = false
button.Activated:Connect(function()
	if not carrying() then
		remote:FireServer("home")
		return
	end
	if telling then return end
	telling = true
	-- 알림 글씨(Toast)는 Hud.client.luau가 매 순간 지우므로 따로 만들어 띄웁니다
	local note = toast:Clone()
	note.Name, note.Text, note.Visible, note.Parent = "HomeNote", "말랑이를 든 채로는 못 가요. 먼저 내려놓아 주세요!", true, mainGui
	task.delay(2, function()
		note:Destroy()
		telling = false
	end)
end)
-- 로딩창, 컷신, 도감에서 만지기, 튜토리얼 중에는 숨깁니다
local function show()
	gui.Enabled = mainGui.Enabled and ((player:GetAttribute("TutorialStep") or 0) :: number) == 0
end
mainGui:GetPropertyChangedSignal("Enabled"):Connect(show)
player:GetAttributeChangedSignal("TutorialStep"):Connect(show)
show()
while true do
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	marker.Enabled = mainGui.Enabled and counter ~= nil and root ~= nil and ((root :: BasePart).Position - (counter :: BasePart).Position).Magnitude > NEAR
	task.wait(0.25)
end
