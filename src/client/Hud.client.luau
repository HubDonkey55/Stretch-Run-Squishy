--!strict
-- 조작과 화면 표시: 코인, 속도 강화, 늘어남 막대, 알림, 내 캐릭터가 끌려가는 힘
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local Looks = require(Shared:WaitForChild("Looks")) :: any
local config = Shared:WaitForChild("MallangiConfig")
local remote = ReplicatedStorage:WaitForChild("MallangiInput") :: RemoteEvent
local notice = ReplicatedStorage:WaitForChild("MallangiNotice") :: RemoteEvent
local items = ReplicatedStorage:WaitForChild("Items")
local actors = ReplicatedStorage:WaitForChild("Actors")
local player = Players.LocalPlayer
local CREAM, GREEN, RED = Color3.fromRGB(255, 248, 227), Color3.fromRGB(89, 196, 141), Color3.fromRGB(240, 66, 47)
local function cfg(name: string): number return config:GetAttribute(name) :: number end
local currency = config:GetAttribute("CurrencyName") :: string

local gui = Instance.new("ScreenGui")
gui.Name = "MallangiHud"
gui.ResetOnSpawn = false
local function text(parent: Instance, position: UDim2, size: UDim2, textSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Position, label.Size = position, size
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = textSize
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeColor3 = Looks.INK
	label.TextStrokeTransparency = 0
	label.Text = ""
	label.Parent = parent
	return label
end
-- 왼쪽 아래에 속도와 돈을 크게. 휴대폰은 그 자리에 이동 조작이 있어 버튼 위로 올립니다.
local touch = UserInputService.TouchEnabled
local function corner3(phoneOffset: number, desktopOffset: number): UDim2
	return if touch then UDim2.new(0, 16, 0.42, phoneOffset) else UDim2.new(0, 16, 1, desktopOffset)
end
local speedText = text(gui, corner3(-62, -118), UDim2.fromOffset(300, 34), if touch then 20 else 28)
speedText.TextXAlignment = Enum.TextXAlignment.Left
local money = text(gui, corner3(-32, -80), UDim2.fromOffset(300, 40), if touch then 26 else 36)
money.TextColor3 = Color3.fromRGB(110, 255, 110)
money.TextXAlignment = Enum.TextXAlignment.Left
local perSecond = text(gui, corner3(2, -40), UDim2.fromOffset(300, 24), 18)
perSecond.TextXAlignment = Enum.TextXAlignment.Left
local upgrade = Instance.new("TextButton")
upgrade.Position, upgrade.Size = UDim2.new(0, 16, 0.42, 32), UDim2.fromOffset(176, 58)
upgrade.Font = Enum.Font.GothamBold
upgrade.TextSize = 17
upgrade.TextColor3 = Looks.INK
upgrade.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 14)
corner.Parent = upgrade
upgrade.Activated:Connect(function() remote:FireServer("upgrade") end)
local function refreshMoney()
	local coins = (player:GetAttribute("Coins") or 0) :: number
	local level = (player:GetAttribute("SpeedLevel") or 0) :: number
	money.Text = Rules.short(coins) .. " " .. currency
	speedText.Text = string.format("속도 %s", Rules.short(math.floor(Rules.walkSpeed(level, cfg("BaseSpeed"), cfg("SpeedPerLevel")))))
	perSecond.Text = "초당 +" .. Rules.short(player:GetAttribute("Income") or 0)
	if level >= cfg("MaxLevel") then
		upgrade.Text, upgrade.BackgroundColor3 = "속도 최고!", CREAM
	else
		local cost = Rules.upgradeCost(level)
		upgrade.Text = string.format("속도 올리기 Lv.%d\n%s %s", level + 1, Rules.short(cost), currency)
		upgrade.BackgroundColor3 = if coins >= cost then GREEN else CREAM
	end
end
-- 도감
local function button(parent: Instance, position: UDim2, size: UDim2, color: Color3, caption: string): TextButton
	local b = Instance.new("TextButton")
	b.Position, b.Size, b.BackgroundColor3 = position, size, color
	b.Font, b.TextSize, b.TextColor3, b.Text = Enum.Font.GothamBold, 18, Looks.INK, caption
	b.Parent = parent
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 14)
	round.Parent = b
	return b
end
local indexButton = button(gui, UDim2.new(0, 16, 0.42, 98), UDim2.fromOffset(176, 44), Color3.fromRGB(120, 205, 255), "도감")
local badge = button(indexButton, UDim2.new(1, -16, 0, -10), UDim2.fromOffset(28, 28), RED, "")
badge.TextColor3, badge.Visible = Color3.new(1, 1, 1), false
local panel = Instance.new("Frame")
panel.AnchorPoint, panel.Position, panel.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.9, 0.8)
panel.BackgroundColor3, panel.Visible, panel.ZIndex = CREAM, false, 5
panel.Parent = gui
local panelLimit = Instance.new("UISizeConstraint")
panelLimit.MaxSize = Vector2.new(560, 440)
panelLimit.Parent = panel
local title = text(panel, UDim2.fromOffset(16, 8), UDim2.new(1, -80, 0, 36), 24)
title.TextXAlignment = Enum.TextXAlignment.Left
local close = button(panel, UDim2.new(1, -52, 0, 8), UDim2.fromOffset(44, 44), RED, "X")
local grid = Instance.new("ScrollingFrame")
grid.Position, grid.Size = UDim2.fromOffset(12, 58), UDim2.new(1, -24, 1, -70)
grid.BackgroundTransparency, grid.BorderSizePixel, grid.ScrollBarThickness = 1, 0, 6
grid.CanvasSize, grid.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.Y
grid.Parent = panel
local layout = Instance.new("UIGridLayout")
layout.CellSize, layout.CellPadding = UDim2.new(0.25, -8, 0, 108), UDim2.fromOffset(8, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = grid
local fresh, known = 0, {} :: { [string]: boolean }
local cells: { [string]: () -> () } = {}
local function refreshTitle()
	local count = 0
	for _, kind in Catalog.list do if player:GetAttribute("Star_" .. kind.id) then count += 1 end end
	title.Text = string.format("말랑이 도감 %d/%d", count, #Catalog.list)
	badge.Visible, badge.Text = fresh > 0, tostring(fresh)
end
for i, kind in Catalog.list do
	local cell = Instance.new("Frame")
	cell.LayoutOrder, cell.BackgroundColor3 = i, Color3.new(1, 1, 1)
	cell.Parent = grid
	local dot = Instance.new("Frame")
	dot.AnchorPoint, dot.Position, dot.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 8), UDim2.fromOffset(52, 38)
	dot.Parent = cell
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = dot
	local caption = text(cell, UDim2.new(0, 2, 0, 50), UDim2.new(1, -4, 0, 54), 13)
	caption.TextColor3, caption.TextStrokeTransparency, caption.TextWrapped = Looks.INK, 1, true
	cells[kind.id] = function()
		local stars = player:GetAttribute("Star_" .. kind.id)
		local rarity = Catalog.rarity(kind)
		if type(stars) == "number" then
			dot.BackgroundColor3 = kind.color
			caption.Text = string.format("%s\n%s %s\n+%s/초", kind.name, rarity, string.rep("★", stars), Rules.short(Rules.income(kind.income, stars)))
			if not known[kind.id] then
				known[kind.id] = true
				fresh += 1
			end
		else
			dot.BackgroundColor3 = Color3.fromRGB(120, 110, 125)
			caption.Text = string.format("???\n%s\n%d구역", rarity, kind.zone)
		end
		refreshTitle()
	end
	cells[kind.id]()
	player:GetAttributeChangedSignal("Star_" .. kind.id):Connect(cells[kind.id])
end
indexButton.Activated:Connect(function()
	panel.Visible = not panel.Visible
	fresh = 0
	refreshTitle()
end)
close.Activated:Connect(function() panel.Visible = false end)

for _, name in { "Coins", "SpeedLevel", "Income" } do player:GetAttributeChangedSignal(name):Connect(refreshMoney) end
refreshMoney()

local bar = Instance.new("Frame")
bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 14), UDim2.new(0.5, 0, 0, 22)
bar.BackgroundColor3 = CREAM
bar.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(420, 22)
limit.Parent = bar
local function at(s: number): number return math.clamp((s - 0.6) / 2.8, 0, 1) end
local function segment(color: Color3): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Parent = bar
	return f
end
local good, danger, needle = segment(GREEN), segment(RED), segment(Looks.INK)
needle.AnchorPoint, needle.Size, needle.ZIndex = Vector2.new(0.5, 0.5), UDim2.new(0, 8, 1.5, 0), 3
local function span(f: Frame, from: number, to: number)
	f.Position, f.Size = UDim2.fromScale(at(from), 0), UDim2.fromScale(at(to) - at(from), 1)
end
local status = text(gui, UDim2.new(0.05, 0, 0, 44), UDim2.new(0.9, 0, 0, 28), 20)
local toast = text(gui, UDim2.new(0.05, 0, 0.24, 0), UDim2.new(0.9, 0, 0, 70), 28)
gui.Parent = player:WaitForChild("PlayerGui")
local toastTime = 0
local function say(message: string, seconds: number) toast.Text, toastTime = message, seconds end
notice.OnClientEvent:Connect(function(id: string, stars: number, reward: number, together: boolean)
	local kind = Catalog.byId[id]
	local head = if stars == 1 then "새 말랑이! " .. kind.name else kind.name .. " " .. string.rep("★", stars)
	say(string.format("%s\n+%s %s%s", head, Rules.short(reward), currency, if together then " (협동 2배!)" else ""), 3.5)
end)

local function rootOf(userId: number): BasePart?
	local other = Players:GetPlayerByUserId(userId)
	local character = other and other.Character
	return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
local function mine(): Instance?
	for _, f in items:GetChildren() do
		local phase = f:GetAttribute("Phase")
		if (phase == "held" or phase == "waiting") and (f:GetAttribute("A") == player.UserId or (f:GetAttribute("B") == player.UserId and not f:GetAttribute("Ai"))) then return f end
	end
	return nil
end
local function otherEnd(f: Instance): Vector3?
	if f:GetAttribute("Ai") then
		local a = actors:FindFirstChild("Partner" .. player.UserId)
		return if a then (a:GetAttribute("Pos") :: Vector3) + Vector3.new(0, 2.6, 0) else nil
	end
	local root = rootOf((if f:GetAttribute("A") == player.UserId then f:GetAttribute("B") else f:GetAttribute("A")) :: number)
	return if root then root.Position else nil
end

local function press(action: string)
	return function(_: string, inputState: Enum.UserInputState): Enum.ContextActionResult
		if inputState == Enum.UserInputState.Begin then remote:FireServer(action) end
		return Enum.ContextActionResult.Sink
	end
end
local bound = ""
local function bind(f: Instance?)
	local held = f ~= nil and f:GetAttribute("Phase") == "held"
	local want = if f == nil or not held then "" elseif f:GetAttribute("Ai") then (if f:GetAttribute("Stretching") then "ai-on" else "ai-off") else "human"
	if want == bound then return end
	local hadAi, hasAi = string.sub(bound, 1, 2) == "ai", string.sub(want, 1, 2) == "ai"
	if bound == "" and want ~= "" then
		ContextActionService:BindAction("MallangiRelease", press("release"), true, Enum.KeyCode.G, Enum.KeyCode.ButtonB)
		ContextActionService:SetTitle("MallangiRelease", "놓기")
		ContextActionService:SetPosition("MallangiRelease", UDim2.new(1, -170, 1, -90))
	elseif want == "" then
		ContextActionService:UnbindAction("MallangiRelease")
	end
	if hasAi and not hadAi then
		ContextActionService:BindAction("MallangiStretch", press("stretch"), true, Enum.KeyCode.F, Enum.KeyCode.ButtonX)
		ContextActionService:SetPosition("MallangiStretch", UDim2.new(1, -170, 1, -170))
	elseif hadAi and not hasAi then
		ContextActionService:UnbindAction("MallangiStretch")
	end
	if hasAi then ContextActionService:SetTitle("MallangiStretch", if want == "ai-on" then "붙어!" else "늘려!") end
	bound = want
end

-- 늘어난 만큼 내 캐릭터가 상대 쪽으로 끌립니다
local force: VectorForce? = nil
local function tug(root: BasePart, power: Vector3)
	local f = force
	if not f or f.Parent ~= root then
		if power.Magnitude == 0 then return end
		if f then f:Destroy() end
		local attachment = Instance.new("Attachment")
		attachment.Parent = root
		local new = Instance.new("VectorForce")
		new.Attachment0 = attachment
		new.RelativeTo = Enum.ActuatorRelativeTo.World
		new.ApplyAtCenterOfMass = true
		new.Parent = root
		force, f = new, new
	end
	(f :: VectorForce).Force = power
end
local lastFolder: Instance? = nil
local lastSlips: { [Instance]: number } = {}

RunService.RenderStepped:Connect(function(dt: number)
	local f = mine()
	bind(f)
	if ProximityPromptService.Enabled ~= (f == nil) then ProximityPromptService.Enabled = f == nil end -- 들고 있을 때는 잡기 안내를 숨깁니다
	local held = f ~= nil and f:GetAttribute("Phase") == "held"
	local root = rootOf(player.UserId)
	local other = if f and held then otherEnd(f) else nil
	local power = Vector3.zero
	bar.Visible = held
	if f and root and other then
		local kind = Catalog.byId[f:GetAttribute("Kind")]
		local s = Rules.stretch((root.Position - other).Magnitude, cfg("RestLength"))
		local flat = Vector3.new(other.X - root.Position.X, 0, other.Z - root.Position.Z)
		if flat.Magnitude > 0.1 then power = flat.Unit * Rules.tug(s) * cfg("TugForce") * root.AssemblyMass end
		span(good, Rules.GOOD_FROM, Rules.dangerFrom(kind.slipAt))
		span(danger, Rules.dangerFrom(kind.slipAt), kind.slipAt)
		needle.Position = UDim2.fromScale(at(s), 0.5)
		local words = { clump = "뭉쳐서 느려요. 늘려 보세요 (F)", good = "쭈욱! 빨라졌어요", danger = "위험해요, 곧 놓쳐요!", slip = "한계!" }
		if not f:GetAttribute("Ai") then words.clump = "뭉쳐서 느려요. 서로 멀어져 보세요" end
		status.Text = string.format("%.1f배  %s", s, words[Rules.zone(s, kind.slipAt)])
	else
		status.Text = if f then "반대쪽을 잡을 동료를 기다려요" else ""
	end
	if root then tug(root, power) end
	if lastFolder and not held then
		local slips = (lastFolder:GetAttribute("Slips") or 0) :: number
		if slips > (lastSlips[lastFolder] or 0) then
			say("퉁! 놓쳤어요. 몬스터보다 먼저 잡아요!", 2)
			if root then
				local away = root.Position - (lastFolder:GetAttribute("Rest") :: Vector3)
				away = Vector3.new(away.X, 0, away.Z)
				if away.Magnitude > 0.1 then root:ApplyImpulse((away.Unit + Vector3.new(0, 0.5, 0)) * cfg("SnapKick") * root.AssemblyMass) end
			end
		end
	end
	if f and held and f ~= lastFolder then lastSlips[f] = (f:GetAttribute("Slips") or 0) :: number end
	lastFolder = if held then f else nil
	toastTime = math.max(0, toastTime - dt)
	if toastTime == 0 then toast.Text = "" end
end)
