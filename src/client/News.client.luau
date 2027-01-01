--!strict
-- 마을 소식 창(임시 모양). 업데이트 뒤 처음 들어오면 못 본 소식을 한 번 띄우고, 게시판에서는 언제든 모두 볼 수 있습니다.
-- 소식 내용은 Shared/News.luau에서 씁니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Words = require(script.Parent:WaitForChild("Words")) :: any
local List = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("News")) :: any
local remote = ReplicatedStorage:WaitForChild("MallangiInput") :: RemoteEvent
local items = ReplicatedStorage:WaitForChild("Items")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local board = workspace:WaitForChild("World"):WaitForChild("NoticeBoard")
local touch = UserInputService.TouchEnabled
local PINK, WHITE, INK = Color3.fromRGB(206, 104, 138), Color3.fromRGB(255, 252, 246), Color3.fromRGB(53, 23, 45)
local CORK, SOFT = Color3.fromRGB(214, 186, 150), Color3.fromRGB(120, 92, 84)
local PAPER = { Color3.fromRGB(255, 248, 232), Color3.fromRGB(250, 232, 238), Color3.fromRGB(230, 242, 232), Color3.fromRGB(230, 238, 248) }

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
-- 게시판 가운데 종이에는 가장 새 소식의 제목이 보입니다
local headline = board:WaitForChild("Headline"):WaitForChild("TextLeft"):WaitForChild("Label") :: any
headline.Text = List.LIST[1].title

local gui = make("ScreenGui", { Name = "VillageNews", ResetOnSpawn = false, DisplayOrder = 30, Enabled = false })
make("TextButton", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.6, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, gui) -- 뒤쪽 버튼이 눌리지 않게
local panel = make("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.86), BackgroundColor3 = CORK, BorderSizePixel = 0 }, gui)
make("UISizeConstraint", { MaxSize = Vector2.new(560, 540) }, panel)
make("UICorner", { CornerRadius = UDim.new(0, 18) }, panel)
make("UIStroke", { Color = Color3.fromRGB(150, 116, 88), Thickness = 5 }, panel)
local HEAD, FOOT = if touch then 38 else 54, if touch then 48 else 66
local title = make("TextLabel", { Name = "Title", Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, HEAD - 4), BackgroundTransparency = 1, FontFace = Fonts.title, TextSize = if touch then 20 else 28, TextColor3 = INK, Text = "" }, panel)
local list = make("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(14, HEAD), Size = UDim2.new(1, -28, 1, -HEAD - FOOT), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = SOFT, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, panel)
make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, list)
make("UIPadding", { PaddingRight = UDim.new(0, 10) }, list)
local close = make("TextButton", { Name = "Close", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(if touch then 150 else 190, FOOT - 16), BackgroundColor3 = PINK, BorderSizePixel = 0, FontFace = Fonts.title, TextSize = if touch then 17 else 21, TextColor3 = WHITE, Text = "좋아요!" }, panel)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, close)

local small, big = if touch then 13 else 17, if touch then 16 else 21
local function fill(entries: { any })
	for _, old in list:GetChildren() do if old:IsA("Frame") then old:Destroy() end end
	for i, entry in entries do
		local card = make("Frame", { Name = "News" .. entry.id, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = PAPER[(entry.id - 1) % #PAPER + 1], BorderSizePixel = 0 }, list)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, card)
		make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, card)
		make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, card)
		local function line(order: number, text: string, size: number, color: Color3, font: Font)
			make("TextLabel", { Name = "Line" .. order, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, FontFace = font, TextSize = size, TextColor3 = color, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = text }, card)
		end
		line(1, entry.title, big, INK, Fonts.title)
		line(2, entry.version .. "  ·  " .. entry.date, small - 3, SOFT, Fonts.body)
		for n, text in entry.lines do line(2 + n, "• " .. text, small, INK, Fonts.body) end
	end
	list.CanvasPosition = Vector2.new()
end
Words.put(close, "nice", if touch then 20 else 27)
local function open(entries: { any }, name: string, word: string)
	if gui.Enabled or not mainGui.Enabled then return end
	title.Text = name
	Words.put(title, word, if touch then 24 else 34)
	fill(entries)
	mainGui.ShopPanel.Visible, mainGui.IndexPanel.Visible = false, false
	gui.Enabled = true
end
local function shut()
	gui.Enabled = false
	remote:FireServer("news") -- 봤다고 저장합니다
end
close.Activated:Connect(shut)
mainGui:GetPropertyChangedSignal("Enabled"):Connect(function() if not mainGui.Enabled then gui.Enabled = false end end)
local prompt = board:WaitForChild("Panel"):WaitForChild("ReadNews") :: ProximityPrompt
prompt.Triggered:Connect(function() open(List.LIST, "마을 소식", "news") end)
gui.Parent = playerGui

-- 새 소식 띄우기: 로딩과 튜토리얼이 끝나고, 마을에 있고, 말랑이를 들고 있지 않을 때까지 기다렸다가 한 번만
local function calm(): boolean
	if not player:GetAttribute("Entered") or not mainGui.Enabled then return false end
	if ((player:GetAttribute("TutorialStep") or 0) :: number) > 0 or mainGui.ShopPanel.Visible or mainGui.IndexPanel.Visible or mainGui.Reward.Visible then return false end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or root.Position.Z < 5 then return false end
	for _, f in items:GetChildren() do
		local phase = f:GetAttribute("Phase")
		if (phase == "held" or phase == "waiting") and (f:GetAttribute("A") == player.UserId or f:GetAttribute("B") == player.UserId) then return false end
	end
	return true
end
local clock = 0
local link: RBXScriptConnection? = nil
link = RunService.Heartbeat:Connect(function(dt: number)
	local seen = player:GetAttribute("NewsSeen")
	if type(seen) ~= "number" then return end
	local entries = List.unseen(seen)
	if #entries == 0 then
		(link :: RBXScriptConnection):Disconnect()
		return
	end
	clock = if calm() then clock + dt else 0
	if clock < 1 then return end
	(link :: RBXScriptConnection):Disconnect()
	open(entries, "새 소식이 있어요!", "newsNew")
end)
