--!strict
-- 오늘의 목표 화면(임시 모양). 채운 수는 서버(server/Goals.luau)가 속성으로 보내고 여기서는 보여주기만 합니다.
-- 버튼을 누르면 목록이 열리고 닫힙니다. PC는 열린 채로, 휴대폰은 자리가 좁아 닫힌 채로 시작합니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Shared = ReplicatedStorage:WaitForChild("Shared")
local List = require(Shared:WaitForChild("Goals")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local items = ReplicatedStorage:WaitForChild("Items")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local touch = UserInputService.TouchEnabled
local PINK, WHITE, INK = Color3.fromRGB(206, 104, 138), Color3.fromRGB(255, 252, 246), Color3.fromRGB(53, 23, 45)
local BACK, FILL, DONE = Color3.fromRGB(238, 226, 218), Color3.fromRGB(246, 196, 120), Color3.fromRGB(168, 206, 158)

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
local function round(parent: Instance, size: number) make("UICorner", { CornerRadius = UDim.new(0, size) }, parent) end
local gui = make("ScreenGui", { Name = "DailyGoals", ResetOnSpawn = false, DisplayOrder = 5, Enabled = false })
-- PC는 왼쪽 가운데(위는 채팅, 아래 가운데는 HUD), 휴대폰은 오른쪽 위(왼쪽은 HUD, 오른쪽 아래는 조작 버튼)
local side = if touch then 1 else 0
local W, H = if touch then 196 else 264, if touch then 28 else 36 -- 폭, 버튼 높이
local ROW = if touch then 27 else 40
local holder = make("Frame", { Name = "Holder", AnchorPoint = Vector2.new(side, 0), Position = if touch then UDim2.new(1, -8, 0, 52) else UDim2.new(0, 14, 0.42, 0), Size = UDim2.fromOffset(W, H + 6 + ROW * 3 + (if touch then 8 else 32)), BackgroundTransparency = 1 }, gui)
local button = make("TextButton", { Name = "Button", AnchorPoint = Vector2.new(side, 0), Position = UDim2.fromScale(side, 0), Size = UDim2.fromOffset(if touch then 116 else 176, H), BackgroundColor3 = PINK, BorderSizePixel = 0, FontFace = Fonts.title, TextSize = if touch then 13 else 16, TextColor3 = WHITE, Text = "" }, holder)
round(button, H // 2)
local panel = make("Frame", { Name = "Panel", Position = UDim2.fromOffset(0, H + 6), Size = UDim2.new(1, 0, 1, -H - 6), BackgroundColor3 = WHITE, BackgroundTransparency = 0.08, BorderSizePixel = 0, Visible = not touch }, holder)
round(panel, 12)
local rows: { any } = {}
for i = 1, 3 do
	local y = 4 + (i - 1) * ROW
	local text = make("TextLabel", { Name = "Goal" .. i, Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -58, 0, ROW - 9), BackgroundTransparency = 1, FontFace = Fonts.title, TextSize = if touch then 11 else 14, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, panel)
	local count = make("TextLabel", { Name = "Count" .. i, RichText = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, y), Size = UDim2.fromOffset(40, ROW - 9), BackgroundTransparency = 1, FontFace = Fonts.title, TextSize = if touch then 11 else 14, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Right, Text = "" }, panel)
	local bar = make("Frame", { Name = "Bar" .. i, Position = UDim2.fromOffset(10, y + ROW - 9), Size = UDim2.new(1, -20, 0, 5), BackgroundColor3 = BACK, BorderSizePixel = 0 }, panel)
	round(bar, 3)
	local fill = make("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = FILL, BorderSizePixel = 0 }, bar)
	round(fill, 3)
	rows[i] = { text = text, count = count, fill = fill }
end
local foot: any = nil
if not touch then foot = make("TextLabel", { Name = "Foot", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -5), Size = UDim2.new(1, -20, 0, 18), BackgroundTransparency = 1, FontFace = Fonts.body, TextSize = 12, TextColor3 = INK, TextTransparency = 0.25, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, panel) end

local cheer = 0 -- 보상 글씨를 보여주는 동안의 번호
local function refresh()
	local day = player:GetAttribute("GoalDay")
	if type(day) ~= "number" then return end
	local finished = 0
	for i, goal in List.pick(day) do
		local n = (player:GetAttribute("GoalProgress" .. i) or 0) :: number
		local done = n >= goal.need
		if done then finished += 1 end
		rows[i].text.Text, rows[i].count.Text = goal.text, if done then "완료" else Fonts.mix(string.format("%d/%d", n, goal.need), "stat")
		rows[i].fill.Size, rows[i].fill.BackgroundColor3 = UDim2.fromScale(math.clamp(n / goal.need, 0, 1), 1), if done then DONE else FILL
	end
	if cheer == 0 then button.Text = string.format("오늘의 목표 %d/3", finished) end
	if foot then
		local left = (day + 1) * 86400 - os.time()
		local coins = Rules.short(List.reward((player:GetAttribute("Income") or 0) :: number))
		foot.Text = if finished == 3 then string.format("모두 완료! 새 목표까지 %d시간", math.max(1, math.ceil(left / 3600))) else string.format("하나에 %s 코인, 다 하면 한 번 더", coins)
	end
end
-- 로딩창, 컷신, 도감에서 만지기 중에는 다른 UI와 함께 숨고, 튜토리얼 중에도 숨깁니다
local function show()
	gui.Enabled = mainGui.Enabled and ((player:GetAttribute("TutorialStep") or 0) :: number) == 0 and player:GetAttribute("GoalDay") ~= nil
end
button.Activated:Connect(function() panel.Visible = not panel.Visible end)
for _, name in { "GoalDay", "GoalProgress1", "GoalProgress2", "GoalProgress3", "Income" } do player:GetAttributeChangedSignal(name):Connect(refresh) end
player:GetAttributeChangedSignal("GoalDay"):Connect(show)
player:GetAttributeChangedSignal("TutorialStep"):Connect(show)
mainGui:GetPropertyChangedSignal("Enabled"):Connect(show)
player:GetAttributeChangedSignal("GoalCount"):Connect(function()
	cheer += 1
	local mine = cheer
	button.Text, button.BackgroundColor3, button.TextColor3 = "목표 완료! +" .. Rules.short((player:GetAttribute("GoalReward") or 0) :: number), FILL, INK
	local sounds = game:GetService("SoundService"):FindFirstChild("MallangiSounds")
	local sound = sounds and sounds:FindFirstChild("Buy") :: any
	if sound and sound.SoundId ~= "" then sound:Play() end
	task.delay(4, function()
		if cheer ~= mine then return end
		cheer = 0
		button.BackgroundColor3, button.TextColor3 = PINK, WHITE
		refresh()
	end)
end)
-- 휴대폰에서 말랑이를 들면 목록을 접어 조작 버튼과 겹치지 않게 합니다
if touch then
	local function watch(f: Instance)
		f:GetAttributeChangedSignal("Phase"):Connect(function()
			if f:GetAttribute("Phase") == "held" and (f:GetAttribute("A") == player.UserId or f:GetAttribute("B") == player.UserId) then panel.Visible = false end
		end)
	end
	for _, f in items:GetChildren() do watch(f) end
	items.ChildAdded:Connect(watch)
end
-- 작은 PC 창에서는 코인 버튼이 진행바 위까지 올라옵니다(Hud.client.luau). 그 위에 오도록 올립니다
local COIN_TOP = 224 -- 화면 아래에서 코인 버튼 윗변까지의 가장 큰 거리 + 여백
local function arrange()
	if touch then -- 상점과 도감 바로 아래. 세로로 든 화면에서는 그 버튼들이 한 줄 내려옵니다(Hud.client.luau)
		holder.Position = UDim2.new(1, -8, 0, if gui.AbsoluteSize.X < 480 then 136 else 52)
		return
	end
	local tall = gui.AbsoluteSize.Y
	holder.Position = UDim2.fromOffset(14, math.max(4, math.min(math.floor(tall * 0.42), tall - COIN_TOP - holder.Size.Y.Offset)))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
refresh()
show()
gui.Parent = playerGui
arrange()
