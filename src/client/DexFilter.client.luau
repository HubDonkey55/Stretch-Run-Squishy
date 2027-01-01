--!strict
-- 도감 필터(사용자가 요청). 카드를 월드별이나 희귀도별로 묶어 제목과 함께 나눠 놓고, 고른 월드와 희귀도만 보여줍니다.
-- 카드 내용은 Hud.client.luau, 모은 것을 앞으로 보내는 순서(LayoutOrder)는 SquishView.client.luau가 정합니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Fonts = require(Shared:WaitForChild("Fonts")) :: any
local player = game:GetService("Players").LocalPlayer
local panel = player:WaitForChild("PlayerGui"):WaitForChild("MallangiUI"):WaitForChild("IndexPanel") :: any
local list, tabs, filters = panel:WaitForChild("List"), panel:WaitForChild("Tabs"), panel:WaitForChild("Filters")
local GAP, TALL, HEAD = 10, 238, 34 -- 카드 사이, 카드 높이, 묶음 제목 높이
local PLUM, WHITE = Color3.fromRGB(53, 23, 45), Color3.fromRGB(255, 252, 246)
local ZONES = { { "1구역 · 베이커리 마을", Color3.fromRGB(226, 158, 180) }, { "2구역 · 과일 정원", Color3.fromRGB(158, 200, 148) }, { "3구역 · 동물 협곡", Color3.fromRGB(150, 184, 218) }, { "4구역 · 별빛 동굴", Color3.fromRGB(178, 162, 218) } }
local RARITIES: { any } = Catalog.rarities

local cells: { [string]: any } = {}
for _, kind in Catalog.list do cells[kind.id] = list:WaitForChild(kind.id) end
local zone, rarity, byRarity = 0, 0, false -- 0이면 전체

-- 묶음 제목. 필요한 만큼 만들어 돌려씁니다
local heads: { any } = {}
local function headAt(i: number): any
	if heads[i] then return heads[i] end
	local label = Instance.new("TextLabel")
	label.Name, label.BorderSizePixel, label.FontFace, label.TextSize, label.TextXAlignment = "GroupHead", 0, Fonts.title, 18, Enum.TextXAlignment.Left
	label.TextColor3, label.ZIndex = PLUM, 7
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(0, 12), label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.Parent = UDim.new(0, 14), label
	label.Parent = list
	heads[i] = label
	return label
end
local function arrange()
	local wide = list.AbsoluteSize.X - 10 -- 스크롤 막대 자리
	if wide < 50 then return end
	local across = if wide >= 560 then 4 elseif wide >= 400 then 3 else 2
	local each = (wide - GAP * (across - 1)) / across
	local y, used = 0, 0
	for group = 1, if byRarity then #RARITIES else #ZONES do
		local kinds, got = {}, 0
		for _, kind in Catalog.list do
			if (if byRarity then kind.rarity else kind.zone) ~= group then continue end
			local shown = (zone == 0 or kind.zone == zone) and (rarity == 0 or kind.rarity == rarity)
			cells[kind.id].Visible = shown
			if shown then
				table.insert(kinds, kind)
				if type(player:GetAttribute("Star_" .. kind.id)) == "number" then got += 1 end
			end
		end
		if #kinds == 0 then continue end
		table.sort(kinds, function(a, b) return cells[a.id].LayoutOrder < cells[b.id].LayoutOrder end)
		used += 1
		local head = headAt(used)
		local name, color = if byRarity then RARITIES[group].name else ZONES[group][1], if byRarity then RARITIES[group].color else ZONES[group][2]
		head.Text, head.BackgroundColor3 = string.format("%s   %d/%d", name, got, #kinds), color:Lerp(Color3.new(1, 1, 1), 0.35)
		head.Position, head.Size, head.Visible = UDim2.fromOffset(0, y), UDim2.fromOffset(wide, HEAD), true
		y += HEAD + GAP
		for i, kind in kinds do
			local column, line = (i - 1) % across, (i - 1) // across
			local cell = cells[kind.id]
			cell.Position, cell.Size = UDim2.fromOffset(column * (each + GAP), y + line * (TALL + GAP)), UDim2.fromOffset(each, TALL)
		end
		y += math.ceil(#kinds / across) * (TALL + GAP) + 6
	end
	for i = used + 1, #heads do heads[i].Visible = false end
	list.CanvasSize = UDim2.fromOffset(0, y)
end
-- 여러 카드가 한꺼번에 바뀌어도 한 번만 다시 놓습니다
local waiting = false
local function later()
	if waiting then return end
	waiting = true
	task.defer(function()
		waiting = false
		arrange()
	end)
end

local tabOf: { [number]: any } = { [0] = tabs:WaitForChild("All") }
for i = 1, #ZONES do tabOf[i] = tabs:WaitForChild("Zone" .. i) end
local chips: { any } = {}
for i = 1, #RARITIES do chips[i] = filters:WaitForChild("Rarity" .. i) end
local groupButton = filters:WaitForChild("Group")
local function refresh()
	for i, tab in tabOf do tab.TextTransparency = if i == zone then 0 else 0.45 end
	for i, chip in chips do
		local on = rarity == i
		chip.BackgroundColor3 = if on or rarity == 0 then RARITIES[i].color else RARITIES[i].color:Lerp(WHITE, 0.65)
		chip.TextTransparency = if on or rarity == 0 then 0 else 0.45;
		chip:WaitForChild("Outline").Thickness = if on then 4 else 2
	end
	groupButton.Text = if byRarity then "희귀도별로 나눔" else "월드별로 나눔"
	list.CanvasPosition = Vector2.zero
	panel:SetAttribute("Zone", zone)
	panel:SetAttribute("Rarity", rarity)
	arrange()
end
for i, tab in tabOf do
	tab.Activated:Connect(function()
		zone = i
		refresh()
	end)
end
for i, chip in chips do
	chip.Activated:Connect(function()
		rarity = if rarity == i then 0 else i -- 한 번 더 누르면 모두 보기
		refresh()
	end)
end
groupButton.Activated:Connect(function()
	byRarity = not byRarity
	refresh()
end)
for id, cell in cells do
	cell:GetPropertyChangedSignal("LayoutOrder"):Connect(later)
	player:GetAttributeChangedSignal("Star_" .. id):Connect(later)
end
list:GetPropertyChangedSignal("AbsoluteSize"):Connect(later)
refresh()
