--!strict
-- 가게: 코인, 초당 수입, 속도 강화, 진열. 손님은 화면 연출이고 수입은 여기서만 계산합니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local Looks = require(Shared:WaitForChild("Looks")) :: any
local config = Shared:WaitForChild("MallangiConfig")
type Profile = { coins: number, level: number, stars: { [string]: number }, plot: Instance?, income: number, shelf: { [string]: Model } }
local Shop = {}
local profiles: { [Player]: Profile } = {}
local plots = workspace:WaitForChild("World"):WaitForChild("Plots")

local function cfg(name: string): number return config:GetAttribute(name) :: number end
local function publish(player: Player, p: Profile)
	player:SetAttribute("Coins", math.floor(p.coins))
	player:SetAttribute("SpeedLevel", p.level)
	player:SetAttribute("Income", p.income)
	if p.plot then p.plot:SetAttribute("Income", p.income) end
	local stats = player:FindFirstChild("leaderstats")
	local coins = stats and stats:FindFirstChildOfClass("NumberValue")
	if coins then (coins :: NumberValue).Value = math.floor(p.coins) end
end
function Shop.join(player: Player)
	if profiles[player] then return end
	local p: Profile = { coins = 0, level = 0, stars = {}, plot = nil, income = 0, shelf = {} }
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
	end
end
function Shop.speed(player: Player): number
	local p = profiles[player]
	return Rules.walkSpeed(if p then p.level else 0, cfg("BaseSpeed"), cfg("SpeedPerLevel"))
end
function Shop.upgrade(player: Player, most: number): boolean
	local p = profiles[player]
	if not p then return false end
	local count = Rules.affordable(p.level, p.coins, cfg("MaxLevel"))
	count = math.min(count, most)
	for _ = 1, count do
		p.coins -= Rules.upgradeCost(p.level)
		p.level += 1
	end
	if count > 0 then publish(player, p) end
	return count > 0
end
-- 처음 가져오면 진열되고, 다시 가져오면 별이 올라 수입이 늘어납니다.
function Shop.collect(player: Player, kind: any, together: boolean): (number, number)
	local p = profiles[player]
	if not p then return 0, 0 end
	local stars = math.min((p.stars[kind.id] or 0) + 1, Rules.MAX_STARS)
	p.stars[kind.id] = stars
	local reward = Rules.reward(kind.income, together)
	p.coins += reward
	p.income = 0
	for id, count in p.stars do p.income += Rules.income(Catalog.byId[id].income, count) end
	if p.plot and not p.shelf[kind.id] then
		local index = table.find(Catalog.list, kind) or 1
		local slot = p.plot:FindFirstChild("Slot" .. index)
		if slot and slot:IsA("BasePart") then
			local model = Looks.display(kind)
			model:PivotTo(slot.CFrame * CFrame.new(0, slot.Size.Y / 2 + model.PrimaryPart.Size.Y / 2, 0) * CFrame.Angles(0, if slot.Position.X < 0 then -math.pi / 2 else math.pi / 2, 0))
			model.Parent = p.plot
			p.shelf[kind.id] = model
		end
	end
	if p.shelf[kind.id] then
		local rarity = Catalog.rarity(kind)
		local per = Rules.income(kind.income, stars)
		p.shelf[kind.id]:SetAttribute("PerSecond", per)
		p.shelf[kind.id]:SetAttribute("LabelHeight", 4)
		p.shelf[kind.id]:SetAttribute("LabelSize", 1.5)
		p.shelf[kind.id]:SetAttribute("LabelDistance", 45)
		p.shelf[kind.id]:SetAttribute("Label", string.format('<font color="%s">%s</font>\n%s %s\n<font color="#A5E5AE">+%s/초</font>', rarity.hex, rarity.name, kind.name, string.rep("★", stars), Rules.short(per)))
	end
	player:SetAttribute("Star_" .. kind.id, stars)
	publish(player, p)
	return stars, reward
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
function Shop.get(player: Player): Profile? return profiles[player] end
return Shop
