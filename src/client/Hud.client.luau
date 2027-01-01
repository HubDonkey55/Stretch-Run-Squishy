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
local Fonts = require(Shared:WaitForChild("Fonts")) :: any
local Words = require(script.Parent:WaitForChild("Words")) :: any
local Portrait = require(script.Parent:WaitForChild("Portrait")) :: any
local config = Shared:WaitForChild("MallangiConfig")
local remote = ReplicatedStorage:WaitForChild("MallangiInput") :: RemoteEvent
local notice = ReplicatedStorage:WaitForChild("MallangiNotice") :: RemoteEvent
local items = ReplicatedStorage:WaitForChild("Items")
local actors = ReplicatedStorage:WaitForChild("Actors")
local player = Players.LocalPlayer
local function cfg(name: string): number return config:GetAttribute(name) :: number end
local currency = config:GetAttribute("CurrencyName") :: string

-- UI의 모양과 위치는 스튜디오의 StarterGui > MallangiUI 에서 바꿉니다. 여기서는 이름으로 찾아 값만 넣습니다.
-- 이름(Name)만 그대로 두면 색, 크기, 위치, 글꼴은 마음대로 바꿔도 됩니다.
local gui = player:WaitForChild("PlayerGui"):WaitForChild("MallangiUI")
local function find(path: string): any
	local at: Instance = gui
	for _, name in string.split(path, "/") do at = at:WaitForChild(name) end
	return at
end
local shopPanel, indexPanel = find("ShopPanel"), find("IndexPanel")
if UserInputService.TouchEnabled then -- 휴대폰은 왼손(이동)과 오른손(점프, 늘려) 자리를 비웁니다. 자리는 build_ui.py의 phone()에 있습니다
	find("Hud/Stats/PerSecond")
	find("Hud/IndexButton/Badge")
	for _, item in gui:GetDescendants() do
		if not item:IsA("GuiObject") then continue end
		item.Position = (item:GetAttribute("PhonePosition") or item.Position) :: UDim2
		item.Size = (item:GetAttribute("PhoneSize") or item.Size) :: UDim2
		if item:GetAttribute("PhoneHidden") then item.Visible = false end
		local scale = item:GetAttribute("PhoneScale")
		if type(scale) == "number" then
			local fit = item:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
			fit.Scale = scale
			fit.Parent = item
		end
	end
end

local function open(panel: any)
	local show = panel ~= nil and not panel.Visible
	shopPanel.Visible, indexPanel.Visible = false, false
	if show then panel.Visible = true end
end
Words.put(find("ShopPanel/Title"), "shop", 30, "left")
find("ShopPanel/Close").Activated:Connect(function() open(nil) end)
find("IndexPanel/Close").Activated:Connect(function() open(nil) end)
find("Hud/ShopButton").Activated:Connect(function() open(shopPanel) end)
-- 코인 잔액과 초당 수입은 한 버튼입니다. 기존 Stats 경로와 코인 애니메이션을 유지합니다.
do
	local hud = find("Hud") :: Frame
	local stats = find("Hud/Stats") :: Frame
	local wallet = find("Hud/Stats/CoinButton") :: TextButton
	local parts: {[GuiObject]: UDim2} = {}
	for _, name in {"CoinButton", "CoinIcon", "CoinArt", "Coins", "PerSecond"} do
		local item = stats:WaitForChild(name) :: GuiObject
		parts[item] = item.Position
	end
	local stretch = find("StretchBar") :: Frame
	local message = find("Status") :: TextLabel
	local barHome, messageHome = stretch.Position, message.Position
	local alert = find("Toast") :: TextLabel
	local alertHome = alert.Position
	local menuHome: { [GuiObject]: UDim2 } = {}
	for _, path in { "Hud/ShopButton", "Hud/IndexButton" } do menuHome[find(path)] = find(path).Position end
	local function arrange()
		local screen = hud.AbsoluteSize
		local fit = stats:FindFirstChildOfClass("UIScale")
		local scale = if fit then fit.Scale else 1
		if scale <= 0 then return end
		local bigger = wallet:FindFirstChildOfClass("UIScale")
		local own = if bigger then bigger.Scale else 1 -- 휴대폰에서 코인 버튼만 다시 키운 비율
		local width, height = wallet.Size.X.Offset * scale * own, wallet.Size.Y.Offset * scale * own
		local x, bottom = 14, 12
		local lift, slide = 0, 0
		if UserInputService.TouchEnabled then
			-- 왼쪽 위. 아래쪽에 두면 이동하려다 눌려 상점이 열립니다
			x, bottom = 8, screen.Y - height - 2
			-- 세로로 든 화면은 좁아서 상점과 도감을 코인 아래 줄로 내리고, 늘어남 막대는 조작 버튼 위로 올립니다
			local tall = screen.X < 480
			for button, home in menuHome do button.Position = home + UDim2.fromOffset(0, if tall then 84 else 0) end
			alert.Position = alertHome + UDim2.fromOffset(0, if tall then 92 else 0)
			lift = if tall then 170 else 0
			slide = if not tall and screen.X < 620 then 18 else 0 -- 아주 작은 휴대폰에서 놓기 버튼과 닿지 않게 왼쪽으로
		elseif (screen.X - stats.AbsoluteSize.X) / 2 < width + 24 then
			-- 좁은 PC 창에서는 메뉴와 겹치지 않게 진행바 위로 한 줄 올립니다.
			bottom = 144
			lift = math.ceil(height + 12)
		end
		local origin = hud.AbsolutePosition + Vector2.new(x, screen.Y - bottom - height)
		local delta = (origin - stats.AbsolutePosition) / scale
		local offset = UDim2.fromOffset(math.round(delta.X), math.round(delta.Y))
		for item, home in parts do item.Position = UDim2.fromOffset(home.X.Offset * own, home.Y.Offset * own) + offset end
		stretch.Position = barHome - UDim2.fromOffset(slide, lift)
		message.Position = messageHome - UDim2.fromOffset(slide, lift)
	end
	hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	stats:GetPropertyChangedSignal("AbsolutePosition"):Connect(arrange)
	stats:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	arrange()
	wallet.Activated:Connect(function()
		if not shopPanel.Visible then open(shopPanel) end
	end)
end
-- 진열대 옆 상점 가판대
for _, plot in workspace:WaitForChild("World"):WaitForChild("Plots"):GetChildren() do
	local prompt = plot:WaitForChild("ShopCounter"):WaitForChild("OpenShop") :: ProximityPrompt
	prompt.Triggered:Connect(function() if not shopPanel.Visible then open(shopPanel) end end)
end

local buyOne, buyMax = find("ShopPanel/List/Speed/BuyOne"), find("ShopPanel/List/Speed/BuyMax")
buyOne.Activated:Connect(function() remote:FireServer("upgrade") end)
buyMax.Activated:Connect(function() remote:FireServer("upgradeMax") end)
-- 속도 막대가 향하는 곳: 다음 구역의 추천 단계. 마지막 구역까지 넘었으면 최고 단계
local function nextGoal(level: number, top: number): (number, number, string)
	local from = 0
	for zone, need in Rules.ZONE_LEVEL do
		if level < need then return from, need, zone .. "구역까지\n" end
		from = need
	end
	return from, top, ""
end
local function refreshMoney()
	local coins = (player:GetAttribute("Coins") or 0) :: number
	local level = (player:GetAttribute("SpeedLevel") or 0) :: number
	local top = cfg("MaxLevel")
	local function speedAt(l: number): string return Rules.short(Rules.score(l)) end
	-- 숫자는 크게, 단위는 작게(RichText)
	find("Hud/Stats/Speed").Text = "속도 " .. Fonts.hangul(speedAt(level))
	local from, to, place = nextGoal(level, top)
	find("Hud/Stats/LevelText").Text = Fonts.hangul(place) .. level .. "/" .. to
	local filled = math.clamp((level - from) / math.max(to - from, 1), 0, 1)
	find("Hud/Stats/LevelFill").Size = UDim2.new(filled, 54 * (1 - filled), 0, 50) -- 0단계에도 말랑이 얼굴은 보이게
	local purse = if player:GetAttribute("FreeCoins") then "무한" else Rules.short(coins) -- 게임 소유자는 무한 코인
	find("Hud/Stats/Coins").Text = Fonts.hangul(purse) .. " " .. Fonts.unit(currency, 22)
	find("Hud/Stats/PerSecond").Text = "+" .. Fonts.hangul(Rules.short((player:GetAttribute("Income") or 0) :: number)) .. Fonts.unit("/초", 17)
	find("ShopPanel/Coins").Text = purse .. " " .. currency
	local detail = find("ShopPanel/List/Speed/Detail")
	if level >= top then
		detail.Text, buyOne.Text, buyMax.Text = string.format("Lv.%d (최고)  속도 %s", level, speedAt(level)), "완료", "완료"
		buyOne.AutoButtonColor, buyMax.AutoButtonColor = false, false
		return
	end
	local cost = Rules.upgradeCost(level)
	local count, total = Rules.affordable(level, coins, top)
	detail.Text = string.format("Lv.%d → %d   속도 %s → %s", level, level + 1, speedAt(level), speedAt(level + 1))
	buyOne.Text = string.format("+1\n%s", Rules.short(cost))
	buyMax.Text = if count > 1 then string.format("+%d\n%s", count, Rules.short(total)) else "최대"
	buyOne.TextTransparency = if count > 0 then 0 else 0.5
	buyMax.TextTransparency = if count > 1 then 0 else 0.5
end
for _, name in { "Coins", "SpeedLevel", "Income", "FreeCoins" } do player:GetAttributeChangedSignal(name):Connect(refreshMoney) end
refreshMoney()

-- 도감: Template 한 칸을 복사해 말랑이 수만큼 만듭니다
local grid, template, badge = find("IndexPanel/List"), find("IndexPanel/Template"), find("Hud/IndexButton/Badge")
template.Visible = false
local fresh, known = 0, {} :: { [string]: boolean }
-- 모으지 않은 말랑이도 보여줄 사람인지. 서버가 정합니다(Main.server.luau의 welcome): 지금은 게임 소유자만.
local function showAll(): boolean return player:GetAttribute("IndexUnlocked") == true end
local zoneShown = 0 -- 0이면 전체
local function refreshTitle()
	local count, total = 0, 0
	for _, kind in Catalog.list do
		if zoneShown == 0 or kind.zone == zoneShown then
			total += 1
			if player:GetAttribute("Star_" .. kind.id) then count += 1 end
		end
	end
	find("IndexPanel/Title").Text = string.format("말랑이 도감 %s%d/%d", if zoneShown == 0 then "" else zoneShown .. "구역 ", count, total)
	badge.Visible, badge.Text = fresh > 0, tostring(fresh)
end
for i, kind in Catalog.list do
	local cell = template:Clone()
	cell.Name, cell.LayoutOrder, cell.Visible = kind.id, i, true
	cell.Parent = grid
	local picture, title, rarityText, detail = cell:WaitForChild("Picture"), cell:WaitForChild("Title"), cell:WaitForChild("Rarity"), cell:WaitForChild("Detail")
	local function refresh()
		local stars = player:GetAttribute("Star_" .. kind.id)
		local rarity = Catalog.rarity(kind)
		-- 등급은 색 바탕에 진한 글씨로: 작은 글씨에 테두리를 두르면 뭉개집니다
		rarityText.Text, rarityText.TextStrokeTransparency = rarity.name, 1
		rarityText.BackgroundTransparency, rarityText.BackgroundColor3 = 0, rarity.color
		local bright = rarity.color.R * 0.3 + rarity.color.G * 0.59 + rarity.color.B * 0.11 > 0.55
		rarityText.TextColor3 = if bright then Color3.fromRGB(42, 23, 38) else Color3.new(1, 1, 1)
		picture.BackgroundColor3 = rarity.color:Lerp(Color3.new(1, 1, 1), 0.55) -- 파스텔 배경, 본체가 묻히지 않게
		picture:WaitForChild("Mark").Visible = type(stars) ~= "number" and not showAll()
		if type(stars) == "number" then
			local bonus = Rules.standBonus(player:GetAttribute("StandTier")) * Rules.rebirthBonus(player:GetAttribute("Rebirth"))
			if not known[kind.id] then Portrait.fill(picture, kind) end
			title.Text = kind.name
			detail.Text = string.format("%s +%s/초\n%s\n%s", if stars > 0 then string.rep("★", stars) else "모두 팔았어요", Rules.short(Rules.income(kind.income, stars) * bonus), kind.desc, kind.study)
			if not known[kind.id] then
				known[kind.id] = true
			end
		elseif showAll() then
			Portrait.fill(picture, kind)
			title.Text = kind.name
			detail.Text = string.format("미수집 +%s/초\n%s\n%s", Rules.short(kind.income), kind.desc, kind.study)
		else
			title.Text = "???"
			detail.Text = string.format("%s\n훔쳐오면 사전이 열려요", kind.home)
		end
		refreshTitle()
	end
	refresh()
	player:GetAttributeChangedSignal("IndexUnlocked"):Connect(refresh)
	player:GetAttributeChangedSignal("Star_" .. kind.id):Connect(refresh)
	for _, name in { "StandTier", "Rebirth" } do player:GetAttributeChangedSignal(name):Connect(function() if type(player:GetAttribute("Star_" .. kind.id)) == "number" then refresh() end end) end
end
-- 구역별로 골라 보기
local tabs = { [0] = find("IndexPanel/Tabs/All"), find("IndexPanel/Tabs/Zone1"), find("IndexPanel/Tabs/Zone2"), find("IndexPanel/Tabs/Zone3"), find("IndexPanel/Tabs/Zone4") }
local function showZone(zone: number)
	zoneShown = zone
	for _, kind in Catalog.list do grid:WaitForChild(kind.id).Visible = zone == 0 or kind.zone == zone end
	for i, tab in tabs do tab.TextTransparency = if i == zone then 0 else 0.45 end
	grid.CanvasPosition = Vector2.new(0, 0)
	refreshTitle()
end
for zone, tab in tabs do tab.Activated:Connect(function() showZone(zone) end) end
showZone(0)
find("Hud/IndexButton").Activated:Connect(function()
	open(indexPanel)
	fresh = 0
	refreshTitle()
end)

local bar, good, danger, needle = find("StretchBar"), find("StretchBar/Good"), find("StretchBar/Danger"), find("StretchBar/Needle")
local function at(s: number): number return math.clamp((s - 0.6) / 2.8, 0, 1) end
local function span(f: any, from: number, to: number)
	f.Position, f.Size = UDim2.fromScale(at(from), 0), UDim2.fromScale(at(to) - at(from), 1)
end
local status, toast = find("Status"), find("Toast")
local toastTime = 0
local function say(message: string, seconds: number) toast.Text, toastTime = message, seconds end
-- 획득 화면: 말랑이 그림 뒤로 등급 색의 빛이 퍼집니다
local card = find("Reward")
local glow, rewardPicture = card:WaitForChild("Glow"), card:WaitForChild("Picture")
local rays: { any } = {}
for i = 1, 14 do
	local ray = card:WaitForChild("Ray"):Clone()
	ray.Name, ray.Rotation, ray.Visible = "Ray" .. i, i / 14 * 360, true
	ray.Parent = card
	rays[i] = ray
end
local cardTime, cardAge = 0, 0
local function showReward(kind: any, stars: number, reward: number, together: boolean, first: boolean)
	local rarity = Catalog.rarity(kind)
	Portrait.fill(rewardPicture, kind)
	glow.BackgroundColor3 = rarity.color
	for _, ray in rays do ray.BackgroundColor3 = rarity.color end
	local rarityText = card:WaitForChild("Rarity")
	rarityText.Text, rarityText.TextColor3 = rarity.name, Color3.new(1, 1, 1) -- 등급 색 글씨는 밝은 등급에서 안 읽힘
	card:WaitForChild("Title").Text = kind.name
	card:WaitForChild("Detail").Text = string.format("%s  +%s/초\n+%s %s%s", if first then "NEW!" else string.rep("★", stars), Rules.short(Rules.income(kind.income, stars)), Rules.short(reward), currency, if together then " (협동 2배!)" else "")
	cardTime, cardAge = 2.6 + kind.rarity * 0.4, 0 -- 희귀할수록 오래 보여줍니다
	card.Visible = true
end
local function drawReward(dt: number)
	if cardTime <= 0 then return end
	cardTime -= dt
	cardAge += dt
	if cardTime <= 0 then
		card.Visible = false
		return
	end
	local grow = math.min(1, cardAge * 5)
	local pop = grow + math.sin(grow * math.pi) * 0.18 -- 살짝 커졌다가 제자리로
	rewardPicture.Size = UDim2.fromOffset(200 * pop, 200 * pop)
	local fade = math.min(1, cardTime * 2.5)
	glow.Size = UDim2.fromOffset(260 * pop + math.sin(cardAge * 4) * 10, 260 * pop + math.sin(cardAge * 4) * 10)
	glow.BackgroundTransparency = 1 - 0.55 * fade
	for i, ray in rays do
		ray.Rotation = i / #rays * 360 + cardAge * 28
		ray.Size = UDim2.fromOffset(34, 520 * pop)
		ray.BackgroundTransparency = 1 - 0.7 * fade
	end
end
notice.OnClientEvent:Connect(function(id: string, stars: number, reward: number, together: boolean, first: boolean)
	local kind = Catalog.byId[id]
	showReward(kind, stars, reward, together, first)
	if first then -- 새로 모은 것만 셉니다. 저장에서 불러온 말랑이는 새 것이 아닙니다
		fresh += 1
		refreshTitle()
	end
end)
local function checkSave()
	if player:GetAttribute("SaveState") == "off" then say("저장 서버에 연결하지 못했어요. 이번에 모은 것은 저장되지 않아요.", 8) end
end
player:GetAttributeChangedSignal("SaveState"):Connect(checkSave)
checkSave()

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
		local words = { clump = "뭉쳐서 느려요. 늘려 보세요 (F)", good = "쭈욱! 빨라졌어요", danger = "위험해요, 곧 끊어져요! 가까워지세요", slip = "한계! 끊어지기 직전!" }
		if not f:GetAttribute("Ai") then words.clump = "뭉쳐서 느려요. 서로 멀어져 보세요" end
		status.Text = string.format("%.1f배  %s", s, words[Rules.zone(s, kind.slipAt)])
	else
		status.Text = if f then "반대쪽을 잡을 동료를 기다려요" else ""
	end
	if root then tug(root, power) end
	if lastFolder and not held then
		local slips = (lastFolder:GetAttribute("Slips") or 0) :: number
		if slips > (lastSlips[lastFolder] or 0) then
			say("수집 실패! 놓쳤어요. 몬스터보다 먼저 잡아요!", 2.4)
			if root then
				local away = root.Position - (lastFolder:GetAttribute("Rest") :: Vector3)
				away = Vector3.new(away.X, 0, away.Z)
				if away.Magnitude > 0.1 then root:ApplyImpulse((away.Unit + Vector3.new(0, 0.5, 0)) * cfg("SnapKick") * root.AssemblyMass) end
			end
		end
	end
	if f and held and f ~= lastFolder then lastSlips[f] = (f:GetAttribute("Slips") or 0) :: number end
	lastFolder = if held then f else nil
	drawReward(dt)
	toastTime = math.max(0, toastTime - dt)
	if toastTime == 0 then toast.Text = "" end
end)
