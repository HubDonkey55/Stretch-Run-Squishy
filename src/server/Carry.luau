--!strict
-- 말랑이 잡기, 늘리기, 놓치기, 배달을 판정합니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local config = Shared:WaitForChild("MallangiConfig")
export type Item = {
	folder: Folder, grab: Part, kind: any, zone: number, nest: Vector3, phase: string, a: number, b: number, ai: boolean,
	stretching: boolean, pos: Vector3, wait: number, slip: number, free: number, stolen: boolean, boxed: boolean, luck: number, place: number, due: boolean,
}
local Carry = { items = {} :: { Item }, partners = {} :: { [number]: Vector3 } }
Carry.onDelivered = nil :: any
Carry.speedOf = nil :: any
local GRAB_RANGE, HOME_Z = 14, 5
local folder = Instance.new("Folder")
folder.Name = "Items"
folder.Parent = ReplicatedStorage
local function cfg(name: string): number return config:GetAttribute(name) :: number end

function Carry.root(userId: number): BasePart?
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then return nil end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function publish(item: Item)
	local f = item.folder
	f:SetAttribute("Kind", item.kind.id)
	f:SetAttribute("Rest", item.pos)
	f:SetAttribute("Boxed", item.boxed)
	f:SetAttribute("A", item.a)
	f:SetAttribute("B", item.b)
	f:SetAttribute("Ai", item.ai)
	f:SetAttribute("Stretching", item.stretching)
	f:SetAttribute("Phase", item.phase) -- 마지막에 바꿔 화면이 새 위치를 먼저 압니다
	item.grab.Position = item.pos
	local prompt = item.grab:FindFirstChild("Prompt") :: ProximityPrompt
	prompt.ObjectText = if item.boxed then Catalog.rarity(item.kind).name .. " 박스" else "???"
	prompt.ActionText = if item.boxed then "박스 열기" else "양끝 잡기"
	prompt.Enabled = item.phase ~= "gone" and not (item.phase == "held" and not item.ai)
end
local function clear(item: Item, phase: string, pos: Vector3)
	item.phase, item.pos, item.a, item.b, item.ai, item.stretching = phase, pos, 0, 0, false, false
	item.wait, item.slip, item.free = 0, 0, 0
	item.boxed = phase == "nest" or phase == "gone" -- 둥지로 돌아가면 다시 박스에 숨습니다
	publish(item)
end
function Carry.held(userId: number): Item?
	for _, item in Carry.items do
		if item.phase == "waiting" or item.phase == "held" then
			if item.a == userId or (item.b == userId and not item.ai) then return item end
		end
	end
	return nil
end
function Carry.humans(item: Item): { number }
	local list = {}
	if item.a ~= 0 then table.insert(list, item.a) end
	if item.b ~= 0 and not item.ai then table.insert(list, item.b) end
	return list
end
local function ends(item: Item): (Vector3?, Vector3?)
	local ra = Carry.root(item.a)
	local pb: Vector3? = nil
	if item.ai then
		local p = Carry.partners[item.a]
		pb = if p then p + Vector3.new(0, 2.6, 0) else nil
	else
		local rb = Carry.root(item.b)
		pb = if rb then rb.Position else nil
	end
	return if ra then ra.Position else nil, pb
end
function Carry.drop(item: Item, slipped: boolean)
	local pa, pb = ends(item)
	local pos = if pa and pb then (pa + pb) / 2 else (pa or pb or item.pos)
	if item.phase == "waiting" and not item.stolen then
		clear(item, "nest", item.nest)
		return
	end
	if slipped then item.folder:SetAttribute("Slips", ((item.folder:GetAttribute("Slips") or 0) :: number) + 1) end
	clear(item, "free", Vector3.new(math.clamp(pos.X, -cfg("ZoneHalfWidth") + 6, cfg("ZoneHalfWidth") - 6), item.nest.Y, pos.Z))
end
function Carry.returnToNest(item: Item)
	item.stolen = false
	clear(item, "nest", item.nest)
end
local function grab(item: Item, player: Player)
	local id = player.UserId
	local root = Carry.root(id)
	if not root or Carry.held(id) or item.phase == "gone" then return end
	if (root.Position - item.pos).Magnitude > GRAB_RANGE + 4 or (item.phase == "free" and item.free < 0.4) then return end
	if item.phase == "nest" or item.phase == "free" then
		item.a, item.phase, item.wait = id, "waiting", 0
	elseif item.phase == "waiting" or (item.phase == "held" and item.ai) then
		item.b, item.ai, item.phase, item.stolen, item.slip = id, false, "held", true, 0
		item.boxed = false
	else
		return
	end
	publish(item)
end
function Carry.addNest(part: BasePart, zone: number)
	local f = Instance.new("Folder")
	f.Name = "Item" .. (#Carry.items + 1)
	local g = Instance.new("Part")
	g.Name = "Grab_" .. f.Name
	g.Size, g.Transparency, g.Anchored = Vector3.one, 1, true
	g.CanCollide, g.CanQuery, g.CanTouch = false, false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Prompt"
	prompt.ActionText = "양끝 잡기"
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = GRAB_RANGE
	prompt.Parent = g
	local nest = part.Position + Vector3.new(0, part.Size.Y / 2 + 2.4, 0)
	local luck = (part:GetAttribute("Luck") or 1) :: number
	local item: Item = {
		folder = f, grab = g, kind = Catalog.pick(zone, math.random(), luck), zone = zone, nest = nest, phase = "nest", a = 0, b = 0,
		ai = false, stretching = false, pos = nest, wait = 0, slip = 0, free = 0, stolen = false, boxed = true, luck = luck, place = tonumber(string.match(part.Name, "%d+")) or 1, due = false,
	}
	table.insert(Carry.items, item)
	publish(item)
	g.Parent = workspace
	f.Parent = folder
	prompt.Triggered:Connect(function(player: Player) grab(item, player) end)
end
function Carry.input(player: Player, action: unknown)
	local item = Carry.held(player.UserId)
	if not item then return end
	if action == "release" then
		Carry.drop(item, false)
	elseif action == "stretch" and item.ai then
		item.stretching = not item.stretching
		publish(item)
	end
end
local function friendNear(item: Item): boolean
	for _, player in Players:GetPlayers() do
		local root = if player.UserId ~= item.a then Carry.root(player.UserId) else nil
		if root and (root.Position - item.pos).Magnitude < 40 then return true end
	end
	return false
end
local function flat(a: Vector3, b: Vector3): number return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end

local function refill(item: Item)
	item.kind = Catalog.pick(item.zone, math.random(), item.luck)
	item.stolen, item.due = false, false
	clear(item, "nest", item.nest)
end
-- 정해진 시간마다 모든 둥지의 박스를 새로 채웁니다. 가져가지 않은 박스도 새것으로 바뀝니다.
local regenLeft = -1
local function regen(dt: number)
	local every = (config:GetAttribute("NestRegen") or 600) :: number
	if regenLeft < 0 or regenLeft > every then
		regenLeft = every
		folder:SetAttribute("NextRegen", workspace:GetServerTimeNow() + every)
	end
	regenLeft -= dt
	if regenLeft > 0 then return end
	regenLeft = every
	folder:SetAttribute("NextRegen", workspace:GetServerTimeNow() + every)
	for _, item in Carry.items do
		if item.phase == "nest" or item.phase == "gone" then refill(item) else item.due = true end
	end
end
function Carry.update(dt: number)
	regen(dt)
	local rest, clump = cfg("RestLength"), cfg("ClumpSpeed")
	-- 짐이 없는 AI 동료는 주인을 따라다닙니다
	for _, player in Players:GetPlayers() do
		local id = player.UserId
		local root = Carry.root(id)
		if root and not Carry.held(id) then
			local ground = root.Position - Vector3.new(0, 3, 0)
			local pos = Carry.partners[id]
			if not pos or flat(pos, ground) > 60 then
				Carry.partners[id] = ground + Vector3.new(5, 0, 0)
			elseif flat(pos, ground) > 7 then
				Carry.partners[id] = Rules.step(pos, ground, Carry.speedOf(id) * 1.1 * dt)
			end
		end
	end
	for _, item in Carry.items do
		if item.phase == "gone" then
			-- 빈 둥지는 다음 리젠까지 비어 있습니다. 들고 있는 동안 리젠이 지나갔으면 바로 채웁니다.
			item.wait += dt
			if item.due and item.wait > 3 then refill(item) end
		elseif item.phase == "free" then
			item.free += dt
			if item.free > 25 then Carry.returnToNest(item) end
		elseif item.phase == "waiting" then
			item.wait += dt
			local root = Carry.root(item.a)
			local partner = Carry.partners[item.a]
			if not root or (root.Position - item.pos).Magnitude > GRAB_RANGE + 8 then
				Carry.drop(item, false)
			elseif partner and (item.wait > cfg("AiWait") or not friendNear(item)) then
				partner = Rules.step(partner, item.pos, Carry.speedOf(item.a) * 1.4 * dt)
				Carry.partners[item.a] = partner
				if flat(partner, item.pos) < 5 then
					item.b, item.ai, item.phase, item.stolen, item.slip = item.a, true, "held", true, 0
					item.boxed = false
					publish(item)
				end
			end
		elseif item.phase == "held" then
			local pa, pb = ends(item)
			if not pa or not pb then
				Carry.drop(item, false)
				continue
			end
			local s = Rules.stretch((pa - pb).Magnitude, rest)
			local speed = Carry.speedOf(item.a)
			if item.ai then
				Carry.partners[item.a] = Rules.step(Carry.partners[item.a], pa, Rules.partnerSpeed(s, item.stretching, speed, clump) * dt)
			end
			item.pos = (pa + pb) / 2
			item.grab.Position = item.pos
			item.slip = Rules.slipTimer(item.slip, s, item.kind.slipAt, dt)
			if item.slip > cfg("SlipGrace") then
				Carry.drop(item, true)
			elseif pa.Z > HOME_Z and pb.Z > HOME_Z then
				local humans, kind = Carry.humans(item), item.kind
				clear(item, "gone", item.nest)
				item.stolen = false
				Carry.onDelivered(humans, kind)
			end
		end
	end
end
-- 함께 들면 둘 중 빠른 쪽의 속도로 움직입니다
function Carry.walkSpeed(userId: number): number
	local item = Carry.held(userId)
	local own = Carry.speedOf(userId)
	if not item or item.phase ~= "held" then return own end
	for _, id in Carry.humans(item) do own = math.max(own, Carry.speedOf(id)) end
	local pa, pb = ends(item)
	local s = if pa and pb then Rules.stretch((pa - pb).Magnitude, cfg("RestLength")) else 1
	return own * Rules.speedFactor(s, cfg("ClumpSpeed"))
end
function Carry.leave(userId: number)
	local item = Carry.held(userId)
	if item then Carry.drop(item, false) end
	Carry.partners[userId] = nil
end
return Carry
