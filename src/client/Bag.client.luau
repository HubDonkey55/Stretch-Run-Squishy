--!strict
-- 가방: 가진 말랑이를 보고, 필요 없는 것을 한 마리씩 팝니다(임시 모양). 값은 Rules.sellPrice, 판매는 서버(Shop.sell)가 합니다.
-- 별 하나가 한 마리입니다. 다 팔아도 도감 기록과 만지기는 남습니다. 실수로 팔지 않게 두 번 눌러야 합니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Words = require(script.Parent:WaitForChild("Words")) :: any
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local Portrait = require(script.Parent:WaitForChild("Portrait")) :: any
local remote = ReplicatedStorage:WaitForChild("MallangiInput") :: RemoteEvent
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local touch = UserInputService.TouchEnabled
local PINK, WHITE, CREAM, INK = Color3.fromRGB(206, 104, 138), Color3.fromRGB(255, 252, 246), Color3.fromRGB(250, 240, 226), Color3.fromRGB(53, 23, 45)
local GOLD, WARN, BROWN = Color3.fromRGB(246, 196, 120), Color3.fromRGB(232, 128, 128), Color3.fromRGB(186, 134, 96)

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
local function round(parent: Instance, size: number, scale: number?) make("UICorner", { CornerRadius = UDim.new(scale or 0, size) }, parent) end
local function text(props: { [string]: any }, parent: Instance): any
	local base = { BackgroundTransparency = 1, FontFace = Fonts.title, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left }
	for key, value in props do base[key] = value end
	return make("TextLabel", base, parent)
end

local gui = make("ScreenGui", { Name = "Bag", ResetOnSpawn = false, DisplayOrder = 11, Enabled = false })
-- 가방 버튼: "집으로" 버튼(Home.client.luau) 옆
local size = if touch then 36 else 58
local button = make("TextButton", { Name = "Button", Text = "", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(size, size), BackgroundColor3 = WHITE, AutoButtonColor = true }, gui)
round(button, 0, 0.5)
make("UIStroke", { Color = PINK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, button)
local function piece(x: number, y: number, w: number, h: number, color: Color3, z: number, r: number)
	local f = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z }, button)
	round(f, 0, r)
end
piece(0.5, 0.3, 0.3, 0.26, BROWN, 2, 0.5) -- 손잡이
piece(0.5, 0.33, 0.17, 0.2, WHITE, 3, 0.5)
piece(0.5, 0.58, 0.54, 0.42, GOLD, 4, 0.25) -- 몸
piece(0.5, 0.48, 0.54, 0.2, BROWN, 5, 0.4) -- 덮개
piece(0.5, 0.58, 0.12, 0.12, WHITE, 6, 0.5) -- 단추
if not touch then
	local word = text({ Name = "Word", Text = "가방", TextSize = 14, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 1, 3), Size = UDim2.new(1, 0, 0, 18) }, button)
	make("UIStroke", { Color = INK, Thickness = 2 }, word)
end

local W, H = 500, 430
local panel = make("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = true, Visible = false }, gui)
round(panel, 22)
make("UIStroke", { Color = PINK, Thickness = 4 }, panel)
local fit = make("UIScale", {}, panel)
local bagTitle = text({ Name = "Title", Text = "내 가방", TextSize = 24, Position = UDim2.fromOffset(22, 12), Size = UDim2.fromOffset(200, 32) }, panel)
text({ Name = "Hint", Text = "필요 없는 말랑이를 팔 수 있어요. 도감 기록은 남아요!", TextSize = 13, FontFace = Fonts.body, Position = UDim2.fromOffset(22, 44), Size = UDim2.fromOffset(400, 20) }, panel)
local closeButton = make("TextButton", { Name = "Close", Text = "X", FontFace = Fonts.fun, TextSize = 20, TextColor3 = WHITE, BackgroundColor3 = WARN, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(44, 44) }, panel)
round(closeButton, 12)
local list = make("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(16, 76), Size = UDim2.new(1, -32, 1, -92), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = PINK, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, panel)
make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, list)
local empty = text({ Name = "Empty", Text = "아직 말랑이가 없어요. 데려오면 여기에 담겨요!", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 30) }, panel)

Words.put(bagTitle, "bag", 28, "left")
type Row = { frame: any, stars: any, sell: any, sure: number }
local rows: { [string]: Row } = {}
local asked = 0
local function starsOf(kind: any): number
	local n = player:GetAttribute("Star_" .. kind.id)
	return if type(n) == "number" then n else 0
end
local refresh: () -> ()
local function newRow(kind: any): Row
	local rarity = Catalog.rarity(kind)
	local frame = make("Frame", { Name = kind.id, Size = UDim2.new(1, -10, 0, 62), BackgroundColor3 = CREAM, BorderSizePixel = 0 }, list)
	round(frame, 14)
	local picture = make("ViewportFrame", { Name = "Picture", Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(66, 50), BackgroundColor3 = rarity.color:Lerp(Color3.new(1, 1, 1), 0.55), BorderSizePixel = 0 }, frame)
	round(picture, 10)
	Portrait.fill(picture, kind)
	text({ Name = "Title", Text = kind.name .. "  ·  " .. rarity.name, TextSize = 16, Position = UDim2.fromOffset(86, 9), Size = UDim2.new(1, -230, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd }, frame)
	local stars = text({ Name = "Stars", RichText = true, Text = "", TextSize = 13, FontFace = Fonts.body, Position = UDim2.fromOffset(86, 33), Size = UDim2.new(1, -230, 0, 20) }, frame)
	local sell = make("TextButton", { Name = "Sell", RichText = true, Text = "", FontFace = Fonts.title, TextSize = 14, TextColor3 = INK, BackgroundColor3 = GOLD, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(124, 44) }, frame)
	round(sell, 12)
	local row: Row = { frame = frame, stars = stars, sell = sell, sure = 0 }
	sell.Activated:Connect(function()
		if starsOf(kind) <= 0 then return end
		if row.sure > 0 then
			row.sure = 0
			remote:FireServer("sell", kind.id)
		else
			asked += 1
			row.sure = asked
			local mine = asked
			task.delay(3, function()
				if row.sure ~= mine then return end
				row.sure = 0
				refresh()
			end)
		end
		refresh()
	end)
	return row
end
refresh = function()
	if not panel.Visible then return end
	local bonus = Rules.standBonus(player:GetAttribute("StandTier")) * Rules.rebirthBonus(player:GetAttribute("Rebirth"))
	local any = false
	for i, kind in Catalog.list do
		local stars = starsOf(kind)
		local row = rows[kind.id]
		if stars > 0 and not row then
			row = newRow(kind)
			rows[kind.id] = row
		end
		if not row then continue end
		row.frame.Visible = stars > 0
		if stars <= 0 then continue end
		any = true
		row.frame.LayoutOrder = math.floor(math.min(1e8, kind.income * 10)) * 10 + i % 10 -- 수입이 적은 것부터: 팔 만한 것이 위에 옵니다
		row.stars.Text = Fonts.mix(string.format("%s  +%s/초", string.rep("★", stars), Rules.short(Rules.income(kind.income, stars) * bonus)), "card")
		row.sell.Text = if row.sure > 0 then (if stars == 1 then "마지막 하나예요!\n정말 팔까요?" else "정말 팔까요?") else Fonts.mix(string.format("1마리 팔기\n+%s", Rules.short(Rules.sellPrice(kind.income))), "card")
		row.sell.BackgroundColor3 = if row.sure > 0 then WARN else GOLD
	end
	empty.Visible = not any
end
local function open(on: boolean)
	panel.Visible = on
	if on then
		mainGui.ShopPanel.Visible, mainGui.IndexPanel.Visible = false, false
		refresh()
	end
end
button.Activated:Connect(function() open(not panel.Visible) end)
closeButton.Activated:Connect(function() open(false) end)
for _, name in { "ShopPanel", "IndexPanel" } do -- 상점이나 도감을 열면 가방은 닫힙니다
	local other = mainGui:WaitForChild(name)
	other:GetPropertyChangedSignal("Visible"):Connect(function() if other.Visible then open(false) end end)
end
for _, kind in Catalog.list do player:GetAttributeChangedSignal("Star_" .. kind.id):Connect(refresh) end
for _, name in { "StandTier", "Rebirth" } do player:GetAttributeChangedSignal(name):Connect(refresh) end
local function place()
	local screen = gui.AbsoluteSize
	fit.Scale = math.clamp(math.min((screen.X - 24) / W, (screen.Y - 20) / H), 0.3, 1)
	button.Position = if not touch then UDim2.new(1, -16, 0.4, 88) elseif screen.X < 480 then UDim2.new(1, -52, 0, 138) else UDim2.new(1, -176, 0, 52)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
-- 로딩창, 컷신, 도감에서 만지기, 튜토리얼 중에는 숨깁니다
local function show()
	gui.Enabled = mainGui.Enabled and ((player:GetAttribute("TutorialStep") or 0) :: number) == 0
	if not gui.Enabled then open(false) end
end
mainGui:GetPropertyChangedSignal("Enabled"):Connect(show)
player:GetAttributeChangedSignal("TutorialStep"):Connect(show)
gui.Parent = playerGui
place()
show()
