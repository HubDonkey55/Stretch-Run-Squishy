--!strict
-- 가게: 코인, 초당 수입, 속도 강화, 진열. 손님은 화면 연출이고 수입은 여기서만 계산합니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local Looks = require(Shared:WaitForChild("Looks")) :: any
local config = Shared:WaitForChild("MallangiConfig")
type Profile = { coins: number, level: number, stars: { [string]: number }, plot: Instance?, income: number, shelf: { [string]: Model }, ready: boolean, stand: number, rebirth: number, free: boolean, tutorial: boolean, unknown: { [string]: number } }
local Shop = {}
local profiles: { [Player]: Profile } = {}
local plots = workspace:WaitForChild("World"):WaitForChild("Plots")

local function cfg(name: string): number return config:GetAttribute(name) :: number end
local PLENTY = 1e15 -- 무한 코인인 사람에게 보여주는 값. 저장되는 코인(p.coins)은 그대로 둡니다
local function wallet(p: Profile): number return if p.free then PLENTY else p.coins end
local function pay(p: Profile, cost: number) if not p.free then p.coins -= cost end end
local function publish(player: Player, p: Profile)
	player:SetAttribute("Coins", math.floor(wallet(p)))
	player:SetAttribute("FreeCoins", p.free)
	player:SetAttribute("Rebirth", p.rebirth)
	player:SetAttribute("SpeedLevel", p.level)
	player:SetAttribute("Income", p.income)
	player:SetAttribute("StandTier", p.stand)
	if p.plot then
		p.plot:SetAttribute("Income", p.income)
		p.plot:SetAttribute("StandTier", p.stand) -- 모두의 화면에서 이 값으로 가판대를 그립니다(Stand.client.luau)
	end
	local stats = player:FindFirstChild("leaderstats")
	local coins = stats and stats:FindFirstChildOfClass("NumberValue")
	if coins then (coins :: NumberValue).Value = math.floor(p.coins) end
end
function Shop.join(player: Player)
	if profiles[player] then return end
	local p: Profile = { coins = 0, level = 0, stars = {}, plot = nil, income = 0, shelf = {}, ready = false, stand = 1, rebirth = 0, free = false, tutorial = false, unknown = {} }
	profiles[player] = p
	for i = 1, #plots:GetChildren() do
		local plot = plots:FindFirstChild("Plot" .. i)
		if plot and (plot:GetAttribute("Owner") or 0) == 0 then
			plot:SetAttribute("Owner", player.UserId)
			plot:SetAttribute("OwnerName", player.DisplayName)
			p.plot = plot
			break
		end
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("NumberValue")
	coins.Name = config:GetAttribute("CurrencyName") :: string
	coins.Parent = stats
	stats.Parent = player
	publish(player, p)
end
function Shop.leave(player: Player)
	local p = profiles[player]
	if not p then return end
	profiles[player] = nil
	for _, model in p.shelf do model:Destroy() end
	if p.plot then
		p.plot:SetAttribute("Owner", 0)
		p.plot:SetAttribute("Income", 0)
		p.plot:SetAttribute("StandTier", 1)
	end
end
function Shop.speed(player: Player): number
	local p = profiles[player]
	return Rules.walkSpeed(if p then p.level else 0, cfg("BaseSpeed"), cfg("SpeedPerLevel"))
end
function Shop.upgrade(player: Player, most: number): boolean
	local p = profiles[player]
	if not p or not p.ready then return false end -- 불러오기 전에는 강화 값을 알 수 없습니다
	local count = if p.free then cfg("MaxLevel") - p.level else (Rules.affordable(p.level, p.coins, cfg("MaxLevel")))
	count = math.min(count, most)
	for _ = 1, count do
		pay(p, Rules.upgradeCost(p.level))
		p.level += 1
	end
	if count > 0 then publish(player, p) end
	return count > 0
end
local function bonus(p: Profile): number return Rules.standBonus(p.stand) * Rules.rebirthBonus(p.rebirth) end
-- 모은 말랑이의 초당 수입 합 x 가판대 보너스 x 환생 보너스
local function countIncome(p: Profile)
	local sum = 0
	for id, count in p.stars do sum += Rules.income(Catalog.byId[id].income, count) end
	p.income = sum * bonus(p)
end
local function label(p: Profile, kind: any, stars: number)
	local model = p.shelf[kind.id]
	if not model then return end
	local rarity = Catalog.rarity(kind)
	local per = Rules.income(kind.income, stars) * bonus(p)
	model:SetAttribute("PerSecond", per)
	model:SetAttribute("LabelHeight", 4)
	model:SetAttribute("LabelSize", 1.5)
	model:SetAttribute("LabelDistance", 45)
	model:SetAttribute("Label", string.format('<font color="%s">%s</font>\n%s %s\n<font color="#A5E5AE">+%s/초</font>', rarity.hex, rarity.name, kind.name, string.rep("★", stars), Rules.short(per)))
end
-- 수입이 높은 순서로 진열대(Slot1~10)에 놓습니다. 자리가 모자라면 약한 말랑이부터 빠집니다.
-- 빠진 말랑이도 도감에 남고 수입(countIncome)에 그대로 들어갑니다.
local function arrange(p: Profile)
	local plot = p.plot
	if not plot then return end
	local ranks = {}
	for id, count in p.stars do
		if count <= 0 then continue end -- 다 판 말랑이. 도감에만 남습니다
		local kind = Catalog.byId[id]
		table.insert(ranks, { kind = kind, stars = count, income = Rules.income(kind.income, count), order = table.find(Catalog.list, kind) or 0 })
	end
	table.sort(ranks, function(a, b) return if a.income ~= b.income then a.income > b.income else a.order < b.order end)
	local shown: { [string]: boolean } = {}
	for i, rank in ranks do
		local slot = plot:FindFirstChild("Slot" .. i)
		if not slot or not slot:IsA("BasePart") then break end
		local id = rank.kind.id
		shown[id] = true
		local model = p.shelf[id]
		local fresh = model == nil
		if fresh then
			model = Looks.display(rank.kind)
			p.shelf[id] = model
		end
		model:PivotTo(slot.CFrame * CFrame.new(0, slot.Size.Y / 2 + model:GetAttribute("Tall") / 2, 0) * CFrame.Angles(0, if slot.Position.X < 0 then -math.pi / 2 else math.pi / 2, 0))
		if fresh then
			label(p, rank.kind, rank.stars)
			model.Parent = plot
		end
	end
	for id, model in table.clone(p.shelf) do
		if not shown[id] then
			model:Destroy()
			p.shelf[id] = nil
		end
	end
end
local function setStand(p: Profile, tier: number)
	p.stand = tier
	countIncome(p)
	for id, count in p.stars do label(p, Catalog.byId[id], count) end
end
-- 가판대를 다음 재질로 바꿉니다. 한 단계씩만 됩니다.
function Shop.upgradeStand(player: Player): boolean
	local p = profiles[player]
	local nextStand = p and Rules.STANDS[p.stand + 1]
	if not p or not p.ready or not nextStand or wallet(p) < nextStand.cost then return false end
	pay(p, nextStand.cost)
	setStand(p, p.stand + 1)
	publish(player, p)
	return true
end
-- 별 수를 정하고 진열대와 이름표, 도감, 수입을 맞춥니다
local function setStars(player: Player, p: Profile, kind: any, stars: number)
	p.stars[kind.id] = stars
	countIncome(p)
	arrange(p)
	label(p, kind, stars)
	player:SetAttribute("Star_" .. kind.id, stars)
end
-- 처음 가져오면 진열되고, 다시 가져오면 별이 올라 수입이 늘어납니다.
-- 마지막 값은 도감에 처음 오른 말랑이인지입니다(팔았다가 다시 데려온 것은 아님).
function Shop.collect(player: Player, kind: any, together: boolean): (number, number, boolean)
	local p = profiles[player]
	if not p then return 0, 0, false end
	local first = p.stars[kind.id] == nil
	local stars = math.min((p.stars[kind.id] or 0) + 1, Rules.MAX_STARS)
	setStars(player, p, kind, stars)
	local reward = Rules.reward(kind.income, together)
	p.coins += reward
	publish(player, p)
	return stars, reward, first
end
-- 선물로 받은 말랑이. 배달 보상 없이 별만 오릅니다
function Shop.gift(player: Player, kind: any): (number, boolean)
	local p = profiles[player]
	if not p then return 0, false end
	local first = p.stars[kind.id] == nil
	local stars = math.min((p.stars[kind.id] or 0) + 1, Rules.MAX_STARS)
	setStars(player, p, kind, stars)
	publish(player, p)
	return stars, first
end
-- 별 하나(한 마리)를 팝니다. 다 팔아도 0으로 남겨 도감 기록은 사라지지 않습니다.
function Shop.sell(player: Player, id: unknown): boolean
	local p = profiles[player]
	local kind = if type(id) == "string" then Catalog.byId[id] else nil
	if not p or not p.ready or not kind then return false end
	local stars = p.stars[kind.id] or 0
	if stars <= 0 then return false end
	p.coins += Rules.sellPrice(kind.income)
	setStars(player, p, kind, stars - 1)
	publish(player, p)
	return true
end
function Shop.rebirth(player: Player): boolean
	local p = profiles[player]
	local step = p and Rules.REBIRTHS[p.rebirth + 1]
	if not p or not p.ready or not step or wallet(p) < step.cost then return false end
	p.rebirth += 1
	p.coins, p.level = 0, 0
	countIncome(p)
	for id, count in p.stars do label(p, Catalog.byId[id], count) end
	publish(player, p)
	return true
end
-- 게임 소유자의 무한 코인(Main.server.luau의 welcome). 저장된 코인은 바꾸지 않습니다.
function Shop.setFree(player: Player, on: boolean)
	local p = profiles[player]
	if not p then return end
	p.free = on
	publish(player, p)
end
-- 저장된 것을 되돌려 놓습니다. 불러오는 동안 벌거나 모은 것은 더합니다. data가 nil이면 처음 온 사람입니다.
function Shop.restore(player: Player, data: any)
	local p = profiles[player]
	if not p or p.ready then return end
	p.ready = true
	if data then
		p.coins += data.coins
		p.tutorial = data.tutorial == true
		p.level = math.min(data.level, cfg("MaxLevel"))
		p.rebirth = math.clamp(data.rebirth or 0, 0, #Rules.REBIRTHS)
		setStand(p, math.clamp(data.stand or 1, 1, #Rules.STANDS))
		for id, count in data.stars do
			local kind = Catalog.byId[id]
			if kind then
				setStars(player, p, kind, math.min((p.stars[id] or 0) + count, Rules.MAX_STARS))
			else
				p.unknown[id] = count -- 지금 도감에 없는 말랑이도 버리지 않고 그대로 저장해 둡니다
			end
		end
	end
	publish(player, p)
end
-- 저장할 값. 아직 불러오지 못했으면 nil(저장하지 않음)
function Shop.snapshot(player: Player): any
	local p = profiles[player]
	if not p or not p.ready then return nil end
	local stars = table.clone(p.unknown)
	for id, count in p.stars do stars[id] = count end
	return { coins = p.coins, level = p.level, stand = p.stand, rebirth = p.rebirth, tutorial = p.tutorial, stars = stars }
end
local timer = 0
function Shop.update(dt: number)
	timer += dt
	if timer < 1 then return end
	timer -= 1
	for player, p in profiles do
		p.coins += p.income
		publish(player, p)
	end
end
-- 튜토리얼을 끝냈다고 적고 보상을 줍니다. 한 번만 받습니다.
function Shop.finishTutorial(player: Player, bonus: number)
	local p = profiles[player]
	if not p or p.tutorial then return end
	p.tutorial = true
	p.coins += bonus
	publish(player, p)
end
function Shop.grant(player: Player, coins: number)
	local p = profiles[player]
	if not p then return end
	p.coins += coins
	publish(player, p)
end
function Shop.get(player: Player): Profile? return profiles[player] end
return Shop
