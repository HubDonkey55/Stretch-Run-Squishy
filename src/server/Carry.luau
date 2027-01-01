--!strict
-- 말랑이 잡기, 늘리기, 놓치기, 배달을 판정합니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local config = Shared:WaitForChild("MallangiConfig")
export type Item = {
	folder: Folder, grab: Part, kind: any, zone: number, nest: Vector3, phase: string, a: number, b: number, last: number, ai: boolean, -- last: 마지막으로 들었던 사람(놓친 말랑이를 쫓는 몬스터의 주인)
	stretching: boolean, pos: Vector3, wait: number, slip: number, free: number, stolen: boolean, missed: boolean, age: number, boxed: boolean, luck: number, place: number,
	moon: boolean, -- 밤에만 나오는 달빛 박스(Night.luau)
	owner: number, goal: Vector3?, -- 튜토리얼 말랑이만 씁니다: 잡을 수 있는 사람(0이면 누구나)과 도착점(없으면 마을)
}
local Carry = { items = {} :: { Item }, partners = {} :: { [number]: Vector3 }, lesson = {} :: { [number]: number }, busy = {} :: { [number]: boolean } } -- lesson: 튜토리얼 중인 사람의 단계, busy: 장애물 코스를 달리는 사람(AI 동료가 따라가지 않고 기다림)
Carry.onDelivered = nil :: any
Carry.speedOf = nil :: any
Carry.onLessonGrab = nil :: any
local GRAB_RANGE, HOME_Z, GOAL_RANGE = 14, 5, 18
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
	f:SetAttribute("Moon", item.moon)
	f:SetAttribute("A", item.a)
	f:SetAttribute("B", item.b)
	f:SetAttribute("Ai", item.ai)
	f:SetAttribute("Stretching", item.stretching)
	f:SetAttribute("Phase", item.phase) -- 마지막에 바꿔 화면이 새 위치를 먼저 압니다
	item.grab.Position = item.pos
	local prompt = item.grab:FindFirstChild("Prompt") :: ProximityPrompt
	prompt.ObjectText = if item.owner ~= 0 then "첫 말랑이" elseif item.boxed then (if item.moon then "달빛 " else "") .. Catalog.rarity(item.kind).name .. " 박스" else "???"
	prompt.ActionText = if item.boxed then "박스 열기" else "양끝 잡기"
	prompt.Enabled = item.phase ~= "gone" and not (item.phase == "held" and not item.ai)
end
local function clear(item: Item, phase: string, pos: Vector3)
	if item.a ~= 0 then item.last = item.a end
	item.phase, item.pos, item.a, item.b, item.ai, item.stretching = phase, pos, 0, 0, false, false
	item.wait, item.slip, item.free = 0, 0, 0
	if phase == "nest" or phase == "gone" then item.missed, item.age = false, 0 end -- 놓친 적과 걸린 시간은 둥지로 돌아갈 때만 지웁니다
	item.boxed = item.owner == 0 and (phase == "nest" or phase == "gone") -- 둥지로 돌아가면 다시 박스에 숨습니다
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
	if slipped then item.missed = true end
	if slipped then item.folder:SetAttribute("Slips", ((item.folder:GetAttribute("Slips") or 0) :: number) + 1) end
	clear(item, "free", Vector3.new(math.clamp(pos.X, -cfg("ZoneHalfWidth") + 6, cfg("ZoneHalfWidth") - 6), item.nest.Y, pos.Z))
end
function Carry.returnToNest(item: Item)
	item.stolen = false
	clear(item, "nest", item.nest)
end
local nests = 0
local function grab(item: Item, player: Player)
	local id = player.UserId
	local root = Carry.root(id)
	if not root or Carry.held(id) or item.phase == "gone" then return end
	if item.owner ~= 0 and item.owner ~= id then return end
	if item.owner == 0 and Carry.lesson[id] then -- 튜토리얼 중에는 몬스터가 잡지 않으므로 진짜 박스는 아직 못 엽니다
		if Carry.lesson[id] < 3 then return end
		Carry.onLessonGrab(id)
	end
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
local function build(name: string, item: Item)
	local f = item.folder
	f.Name = name
	f:SetAttribute("Owner", item.owner)
	local g = item.grab
	g.Name = "Grab_" .. f.Name
	g.Size, g.Transparency, g.Anchored = Vector3.one, 1, true
	g.CanCollide, g.CanQuery, g.CanTouch = false, false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Prompt"
	prompt.ActionText = "양끝 잡기"
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = GRAB_RANGE
	prompt.Parent = g
	table.insert(Carry.items, item)
	publish(item)
	g.Parent = workspace
	f.Parent = folder
	prompt.Triggered:Connect(function(player: Player) grab(item, player) end)
end
function Carry.addNest(part: BasePart, zone: number)
	local nest = part.Position + Vector3.new(0, part.Size.Y / 2 + 2.4, 0)
	local luck = (part:GetAttribute("Luck") or 1) :: number
	nests += 1
	build("Item" .. nests, {
		folder = Instance.new("Folder"), grab = Instance.new("Part"), kind = Catalog.pick(zone, math.random(), luck), zone = zone, nest = nest, phase = "nest", a = 0, b = 0, last = 0,
		ai = false, stretching = false, pos = nest, wait = 0, slip = 0, free = 0, stolen = false, missed = false, age = 0, boxed = true, luck = luck, place = tonumber(string.match(part.Name, "%d+")) or 1,
		owner = 0, goal = nil, moon = false,
	})
end
-- 튜토리얼 말랑이: 상자 없이 보이고, 주인만 잡고, goal에 닿으면 배달됩니다. 구역이 0이라 몬스터가 쫓지 않습니다.
function Carry.addLesson(owner: number, kind: any, pos: Vector3, goal: Vector3): Item
	local item: Item = {
		folder = Instance.new("Folder"), grab = Instance.new("Part"), kind = kind, zone = 0, nest = pos, phase = "nest", a = 0, b = 0, last = 0,
		ai = false, stretching = false, pos = pos, wait = 0, slip = 0, free = 0, stolen = false, missed = false, age = 0, boxed = false, luck = 1, place = 0,
		owner = owner, goal = goal, moon = false,
	}
	build("Lesson" .. owner, item)
	return item
end
function Carry.remove(item: Item)
	local index = table.find(Carry.items, item)
	if index then table.remove(Carry.items, index) end
	clear(item, "gone", item.nest)
	item.folder:Destroy()
	item.grab:Destroy()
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

-- 둥지에 새 박스를 놓습니다. swap이면 전과 다른 말랑이로 고릅니다.
local function refill(item: Item, swap: boolean)
	local old = item.kind
	for _ = 1, 12 do
		item.kind = Catalog.pick(item.zone, math.random(), item.luck)
		if not swap or item.kind ~= old then break end
	end
	item.stolen, item.moon = false, false
	clear(item, "nest", item.nest)
end
function Carry.setMoon(item: Item, kind: any) -- 둥지에 놓인 박스를 달빛 박스로 바꿉니다
	item.kind, item.moon = kind, true
	clear(item, "nest", item.nest)
end
function Carry.endMoon(item: Item) refill(item, false) end
function Carry.update(dt: number)
	local rest, clump = cfg("RestLength"), cfg("ClumpSpeed")
	-- 짐이 없는 AI 동료는 주인을 따라다닙니다
	for _, player in Players:GetPlayers() do
		local id = player.UserId
		local root = Carry.root(id)
		if root and not Carry.held(id) and not Carry.busy[id] then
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
		if item.stolen then item.age += dt end
		if item.phase == "gone" then
			-- 가져간 둥지는 몇 초 뒤에 새 박스가 놓입니다
			item.wait += dt
			if item.owner == 0 and item.wait > cfg("NestRespawn") then refill(item, false) end
		elseif item.phase == "nest" then
			-- 아무도 집어 들지 않은 박스는 오래 지나면 다른 박스로 바뀝니다. 누가 집었다 놓으면 처음부터 다시 셉니다.
			item.wait += dt
			if item.owner == 0 and not item.moon and item.wait > cfg("NestRegen") then refill(item, true) end
		elseif item.phase == "free" then
			item.free += dt
			if item.free > 25 then Carry.returnToNest(item) end
		elseif item.phase == "waiting" then
			item.wait += dt
			local root = Carry.root(item.a)
			local partner = Carry.partners[item.a]
			if not root or (root.Position - item.pos).Magnitude > GRAB_RANGE + 8 then
				Carry.drop(item, false)
			elseif partner and (item.wait > cfg("AiWait") or item.owner ~= 0 or not friendNear(item)) then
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
			elseif if item.goal then flat(pa, item.goal) < GOAL_RANGE else pa.Z > HOME_Z and pb.Z > HOME_Z then
				local humans, kind = Carry.humans(item), item.kind
				local how = { together = #humans > 1, clean = not item.missed, seconds = item.age, rarity = kind.rarity, lesson = item.owner ~= 0, moon = item.moon }
				clear(item, "gone", item.nest)
				item.stolen = false
				Carry.onDelivered(humans, kind, how)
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
