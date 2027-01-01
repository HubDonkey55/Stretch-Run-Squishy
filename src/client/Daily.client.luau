--!strict
-- 일일 보상 창(임시 모양). 상점의 "일일 보상" 칸에서 열고, 받을 것이 있으면 하루에 한 번 저절로 뜹니다.
-- 받기는 서버(server/Daily.luau)가 판정합니다. 7일째 말랑이는 기존 획득 화면(Hud)이 보여줍니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Words = require(script.Parent:WaitForChild("Words")) :: any
local Shared = ReplicatedStorage:WaitForChild("Shared")
local List = require(Shared:WaitForChild("Daily")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local remote = ReplicatedStorage:WaitForChild("MallangiInput") :: RemoteEvent
local items = ReplicatedStorage:WaitForChild("Items")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local row = mainGui:WaitForChild("ShopPanel"):WaitForChild("List"):WaitForChild("Slot2")
local rowDetail, rowButton = row:WaitForChild("Detail"), row:WaitForChild("BuyOne")
local PINK, WHITE, INK = Color3.fromRGB(206, 104, 138), Color3.fromRGB(255, 252, 246), Color3.fromRGB(53, 23, 45)
local CREAM, GOLD, MINT = Color3.fromRGB(250, 240, 226), Color3.fromRGB(246, 196, 120), Color3.fromRGB(168, 214, 186)

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
local function round(parent: Instance, size: number) make("UICorner", { CornerRadius = UDim.new(0, size) }, parent) end
local function text(props: { [string]: any }, parent: Instance): any
	local all = { BackgroundTransparency = 1, FontFace = Fonts.title, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Center }
	for key, value in props do all[key] = value end
	return make("TextLabel", all, parent)
end
local W, H, CELL = 560, 316, 70
local gui = make("ScreenGui", { Name = "DailyReward", ResetOnSpawn = false, DisplayOrder = 28, Enabled = false })
make("TextButton", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.6, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, gui)
local panel = make("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, gui)
round(panel, 22)
make("UIStroke", { Color = PINK, Thickness = 4 }, panel)
local fit = make("UIScale", {}, panel)
local heading = text({ Name = "Title", Text = "일일 보상", TextSize = 26, Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 34) }, panel)
text({ Name = "Hint", Text = "하루 빠져도 이어서 받아요. 7일째에는 말랑이가 와요!", TextSize = 14, FontFace = Fonts.body, Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 20) }, panel)
local close = make("TextButton", { Name = "Close", Text = "X", FontFace = Fonts.fun, TextSize = 20, TextColor3 = WHITE, BackgroundColor3 = Color3.fromRGB(232, 128, 128), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(44, 44) }, panel)
round(close, 12)
Words.put(heading, "daily", 32)
local cells: { any } = {}
for i, gift in List.LIST do
	local cell = make("Frame", { Name = "Day" .. i, Position = UDim2.fromOffset(14 + (i - 1) * (CELL + 7), 84), Size = UDim2.fromOffset(CELL, 128), BackgroundColor3 = CREAM, BorderSizePixel = 0 }, panel)
	round(cell, 14)
	local edge = make("UIStroke", { Color = PINK, Thickness = 3, Enabled = false }, cell)
	text({ Name = "Day", Text = i .. "일째", TextSize = 14, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 18) }, cell)
	local coin = make("Frame", { Name = "Coin", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CELL / 2, 56), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = if gift.gift then Color3.fromRGB(240, 176, 196) else GOLD, BorderSizePixel = 0 }, cell)
	round(coin, 19)
	if gift.gift then -- 말랑이 얼굴
		for _, side in { -1, 1 } do round(make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + side * 0.18, 0.46), Size = UDim2.fromOffset(5, 7), BackgroundColor3 = INK, BorderSizePixel = 0 }, coin), 3) end
	else
		round(make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.fromRGB(255, 226, 160), BorderSizePixel = 0 }, coin), 12)
	end
	local amount = text({ Name = "Amount", RichText = true, TextSize = 13, Position = UDim2.fromOffset(2, 82), Size = UDim2.new(1, -4, 0, 36), Text = "" }, cell)
	cells[i] = { frame = cell, edge = edge, amount = amount, gift = gift.gift }
end
local take = make("TextButton", { Name = "Take", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(240, 54), BackgroundColor3 = PINK, BorderSizePixel = 0, FontFace = Fonts.title, TextSize = 21, TextColor3 = WHITE, Text = "받기" }, panel)
round(take, 27)

local function ready(): boolean return player:GetAttribute("DailyReady") == true end
local function refresh()
	local step = player:GetAttribute("DailyStep")
	if type(step) ~= "number" then -- 저장을 불러오지 못한 판
		rowDetail.Text, rowButton.Text, rowButton.TextTransparency = "저장 서버에 연결되면 받을 수 있어요", "잠시 뒤에", 0.5
		return
	end
	local can = ready()
	-- 7일째를 막 받았으면 다음 바퀴로 넘어가기 전까지 모두 받은 모습으로 둡니다
	local got = if step == 0 and not can then #List.LIST else step
	local income = (player:GetAttribute("Income") or 0) :: number
	for i, cell in cells do
		local mine = can and i == step + 1
		cell.frame.BackgroundColor3 = if i <= got then MINT else CREAM
		cell.edge.Enabled = mine
		cell.amount.Text = if i <= got then "받았어요" else Fonts.mix(Rules.short(List.reward(i - 1, income)), "stat") .. (if cell.gift then "\n+ 말랑이" else "\n코인")
	end
	local left = (List.day(os.time()) + 1) * 86400 - os.time()
	local wait = string.format("%d시간 뒤에", math.max(1, math.ceil(left / 3600)))
	take.Text, take.BackgroundColor3 = if can then "받기" else wait .. " 또 만나요", if can then PINK else Color3.fromRGB(190, 176, 184)
	Words.put(take, if can then "take" else nil, 26)
	rowDetail.Text = if can then (step + 1) .. "일째 보상이 기다려요!" else "오늘 보상을 받았어요"
	rowButton.Text, rowButton.TextTransparency = if can then "받으러 가기" else "보기", 0
end
local function open()
	if gui.Enabled or not mainGui.Enabled then return end
	mainGui.ShopPanel.Visible, mainGui.IndexPanel.Visible = false, false
	refresh()
	gui.Enabled = true
end
rowButton.Activated:Connect(function() if type(player:GetAttribute("DailyStep")) == "number" then open() end end)
close.Activated:Connect(function() gui.Enabled = false end)
take.Activated:Connect(function() if ready() then remote:FireServer("daily") else gui.Enabled = false end end)
for _, name in { "DailyStep", "DailyReady", "Income" } do player:GetAttributeChangedSignal(name):Connect(refresh) end
player:GetAttributeChangedSignal("DailyReady"):Connect(function()
	if ready() or not gui.Enabled then return end
	Words.put(take, nil, 26)
	take.Text = "+" .. Rules.short((player:GetAttribute("DailyCoins") or 0) :: number) .. " 코인!"
	if player:GetAttribute("DailyStep") == 0 then gui.Enabled = false return end -- 7일째는 말랑이 획득 화면이 보이게 닫습니다
	task.delay(1.6, function() if not ready() then gui.Enabled = false end end)
end)
mainGui:GetPropertyChangedSignal("Enabled"):Connect(function() if not mainGui.Enabled then gui.Enabled = false end end)
local function place()
	local screen = gui.AbsoluteSize
	fit.Scale = math.clamp(math.min((screen.X - 20) / W, (screen.Y - 20) / H), 0.3, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
gui.Parent = playerGui
place()
refresh()

-- 저절로 띄우기: 로딩과 튜토리얼이 끝나고, 마을에 있고, 아무 창도 없고, 말랑이를 들고 있지 않을 때. 소식 창이 먼저입니다
local function calm(): boolean
	if not ready() or not player:GetAttribute("Entered") or not mainGui.Enabled then return false end
	if ((player:GetAttribute("TutorialStep") or 0) :: number) > 0 or mainGui.ShopPanel.Visible or mainGui.IndexPanel.Visible or mainGui.Reward.Visible then return false end
	local news, bag = playerGui:FindFirstChild("VillageNews") :: any, playerGui:FindFirstChild("Bag") :: any
	if (news and news.Enabled) or (bag and bag.Panel.Visible) then return false end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or root.Position.Z < 5 then return false end
	for _, f in items:GetChildren() do
		local phase = f:GetAttribute("Phase")
		if (phase == "held" or phase == "waiting") and (f:GetAttribute("A") == player.UserId or f:GetAttribute("B") == player.UserId) then return false end
	end
	return true
end
local shownDay, quiet = 0, 0
while true do
	task.wait(0.5)
	quiet = if calm() then quiet + 0.5 else 0
	local today = List.day(os.time())
	if quiet >= 2.5 and shownDay ~= today then
		shownDay = today -- 닫으면 그날은 다시 띄우지 않습니다
		open()
	end
end
