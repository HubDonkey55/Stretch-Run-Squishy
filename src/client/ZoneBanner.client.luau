--!strict
-- 구역에 들어서면 이름을 잠깐 크게 보여줍니다(도현체 그림). 말랑이를 들고 쫓기는 중에는 화면을 가리지 않습니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Words = require(script.Parent:WaitForChild("Words")) :: any
local Data = require(script.Parent:WaitForChild("WordData")) :: any
local items = ReplicatedStorage:WaitForChild("Items")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local touch = game:GetService("UserInputService").TouchEnabled
local LONG = 255 -- 구역 하나의 길이(build_world.py의 ZONE_LEN)
local IN, SHOW, OUT = 0.35, 2.3, 0.5 -- 나타나는 시간, 사라지기 시작하는 때, 사라지는 시간(초)
local AGAIN = 30 -- 같은 구역은 이만큼 지나야 다시 보여줍니다(초)
local WHITE, INK = Color3.fromRGB(255, 252, 246), Color3.fromRGB(53, 23, 45)
local COLORS = { Color3.fromRGB(206, 120, 146), Color3.fromRGB(112, 158, 104), Color3.fromRGB(104, 142, 182), Color3.fromRGB(122, 104, 168) }

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.Enabled = "ZoneBanner", false, 8, false
local box = Instance.new("Frame")
box.Name, box.AnchorPoint, box.Position = "Box", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.34)
box.Size, box.BorderSizePixel = UDim2.fromOffset(if touch then 250 else 400, if touch then 74 else 116), 0
local corner = Instance.new("UICorner")
corner.CornerRadius, corner.Parent = UDim.new(0, 22), box
local small = Instance.new("TextLabel")
small.Name, small.BackgroundTransparency, small.Position, small.Size = "Small", 1, UDim2.fromScale(0, 0.08), UDim2.fromScale(1, 0.24)
small.FontFace, small.TextSize, small.TextColor3, small.Text = Fonts.body, if touch then 13 else 18, WHITE, ""
Fonts.puff(small, INK, 1.5)
small.Parent = box
local big = Instance.new("TextLabel")
big.Name, big.BackgroundTransparency, big.Position, big.Size = "Big", 1, UDim2.fromScale(0, 0.34), UDim2.fromScale(1, 0.56)
big.FontFace, big.TextSize, big.TextColor3, big.Text = Fonts.title, if touch then 28 else 44, WHITE, ""
big.Parent = box
box.Parent = gui
gui.Parent = playerGui

-- 배경, 글씨, 테두리, 글씨 그림을 늘 같은 값으로 흐리게 합니다(0 보임, 1 안 보임). 하나라도 빠지면 따로 사라져 보입니다.
-- CanvasGroup은 쓰지 않습니다: ZIndexBehavior가 Sibling이 아니면 안의 글씨가 함께 흐려지지 않습니다.
local function paint(clear: number)
	box.BackgroundTransparency = 0.06 + 0.94 * clear
	small.TextTransparency = clear
	local edge = small:FindFirstChildOfClass("UIStroke")
	if edge then edge.Transparency = clear end
	local art = big:FindFirstChild("WordArt") :: any
	local drawn = art ~= nil and art.Visible
	if drawn then art.ImageTransparency = clear end
	big.TextTransparency = if drawn then 1 else clear
end
local function carrying(): boolean
	for _, f in items:GetChildren() do
		local phase = f:GetAttribute("Phase")
		if (phase == "held" or phase == "waiting") and (f:GetAttribute("A") == player.UserId or f:GetAttribute("B") == player.UserId) then return true end
	end
	return false
end
local turn = 0
local function show(zone: number)
	turn += 1
	local mine = turn
	small.Text, big.Text = zone .. "구역", Data["zone" .. zone].text
	box.BackgroundColor3 = COLORS[zone]:Lerp(INK, 0.1)
	Words.put(big, "zone" .. zone, if touch then 34 else 54)
	paint(1)
	gui.Enabled = true
	local start = os.clock()
	while true do
		local t = os.clock() - start
		if t >= SHOW + OUT then break end
		paint(if t < IN then 1 - t / IN elseif t < SHOW then 0 else (t - SHOW) / OUT)
		task.wait()
		if mine ~= turn then return end -- 그사이 다른 구역 이름이 떴으면 그쪽에 맡깁니다
	end
	gui.Enabled = false
end
local now = 0 -- 지금 있는 구역. 마을은 0
local seen: { [number]: number } = {}
while true do
	task.wait(0.3)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not mainGui.Enabled or not player:GetAttribute("Entered") then continue end
	local z = root.Position.Z
	local zone = if z > -6 then 0 else math.clamp(math.ceil(-z / LONG), 1, 4)
	if zone == now then continue end
	now = zone
	if zone == 0 or carrying() or os.clock() - (seen[zone] or -math.huge) < AGAIN then continue end
	seen[zone] = os.clock()
	task.spawn(show, zone)
end
