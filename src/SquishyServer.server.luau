--!strict
-- 서버: 잡기, 늘어남, 놓침, 몬스터의 추격과 접촉 사망, 집 도착을 판정합니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Core = require(ReplicatedStorage:WaitForChild("SquishyCore")) :: any
local Kinds = require(ReplicatedStorage:WaitForChild("SquishyKinds")) :: any
local config = ReplicatedStorage:WaitForChild("GameConfig")
local map = workspace:WaitForChild("Map")

local AI_ID, NOBODY = -1, 0
local GRAB_RANGE = 15
local AI_WAIT = 5 -- 다른 사람이 있으면 AI가 기다리는 시간(초)
local HOME_LINE = 4 -- z가 이보다 크면 집
local MONSTER_LINE = -4 -- 몬스터는 이 선을 넘지 못합니다

local function cfg(name: string): number return config:GetAttribute(name) :: number end
local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

type Mode = "sleep" | "wake" | "chase" | "carry" | "return"
type Squishy = {
	zone: number, part: Part, nest: Vector3, lair: Vector3, kind: any, pos: Vector3,
	base: string, waitTime: number, slipTime: number, freeTime: number, respawn: number,
	ai: Configuration?, aiPos: Vector3, brace: boolean, keep: number,
	actor: Configuration, mPos: Vector3, mode: Mode, wake: number, speed: number, size: number,
}
local all: { Squishy } = {}
local holding: { [number]: Squishy } = {}

local squishies = Instance.new("Folder")
squishies.Name = "Squishies"
squishies.Parent = workspace
local actors = Instance.new("Folder")
actors.Name = "Actors"
actors.Parent = ReplicatedStorage
local remote = Instance.new("RemoteEvent")
remote.Name = "SquishyInput"
remote.Parent = ReplicatedStorage
local notice = Instance.new("RemoteEvent")
notice.Name = "SquishyNotice"
notice.Parent = ReplicatedStorage

local function newActor(look: string, pos: Vector3, size: number): Configuration
	local actor = Instance.new("Configuration")
	actor.Name = look
	actor:SetAttribute("Look", look)
	actor:SetAttribute("Pos", pos)
	actor:SetAttribute("Size", size)
	actor:SetAttribute("Mode", "sleep")
	actor.Parent = actors
	return actor
end
local function get(q: Squishy, name: string): any return q.part:GetAttribute(name) end
local function set(q: Squishy, name: string, value: any) q.part:SetAttribute(name, value) end
local function phase(q: Squishy): string return get(q, "Phase") end

local function rootOf(userId: number): BasePart?
	local player = Players:GetPlayerByUserId(userId)
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then return nil end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function setSpeed(userId: number, speed: number)
	local root = rootOf(userId)
	local humanoid = root and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if humanoid and math.abs(humanoid.WalkSpeed - speed) > 0.25 then humanoid.WalkSpeed = speed end
end
local function positionOf(q: Squishy, userId: number): Vector3?
	if userId == AI_ID then return q.aiPos + Vector3.new(0, 2.6, 0) end
	local root = rootOf(userId)
	return if root then root.Position else nil
end
local function moveTo(q: Squishy, pos: Vector3)
	q.pos = pos
	q.part.Position = pos
	set(q, "Rest", pos)
end
local function removeAi(q: Squishy)
	if q.ai then q.ai:Destroy() end
	q.ai = nil
	q.brace, q.keep = false, 1.1
end
local function clearEnds(q: Squishy)
	for _, slot in { "EndA", "EndB" } do
		local userId = get(q, slot)
		if userId > 0 then
			holding[userId] = nil
			setSpeed(userId, cfg("BaseSpeed"))
		end
		set(q, slot, NOBODY)
	end
	removeAi(q)
	q.waitTime, q.slipTime, q.freeTime = 0, 0, 0
end

local function spawnAtNest(q: Squishy)
	q.kind = Kinds.pick(q.zone, math.random())
	set(q, "Kind", q.kind.id)
	local prompt = q.part:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt
	prompt.ObjectText = q.kind.name
	moveTo(q, q.nest + Vector3.new(0, q.kind.radius, 0))
	q.base = "nest"
	set(q, "Phase", "nest")
end

local function drop(q: Squishy, slipped: boolean)
	local pa, pb = positionOf(q, get(q, "EndA")), positionOf(q, get(q, "EndB"))
	local rest = q.pos
	if pa and pb then rest = (pa + pb) / 2 elseif pa then rest = pa elseif pb then rest = pb end
	moveTo(q, Vector3.new(math.clamp(rest.X, -52, 52), q.kind.radius, math.min(rest.Z, MONSTER_LINE)))
	clearEnds(q)
	q.base = "loose"
	if slipped then set(q, "Slips", get(q, "Slips") + 1) end
	set(q, "Phase", "loose")
end
-- 아직 들어 올리지 않은 '잡기 대기'를 취소합니다
local function cancelWait(q: Squishy)
	clearEnds(q)
	set(q, "Phase", q.base)
end
local function letGo(q: Squishy)
	if phase(q) == "held" then drop(q, false) elseif phase(q) == "waiting" then cancelWait(q) end
end
local function lift(q: Squishy)
	q.slipTime = 0
	set(q, "Phase", "held")
	if q.mode == "sleep" then q.mode, q.wake = "wake", cfg("WakeDelay") end
end

local function deliver(q: Squishy)
	for _, slot in { "EndA", "EndB" } do
		local player = Players:GetPlayerByUserId(get(q, slot))
		if player then
			local key = "Own_" .. q.kind.id
			player:SetAttribute(key, ((player:GetAttribute(key) or 0) :: number) + 1)
			local stats = player:FindFirstChild("leaderstats")
			local count = stats and stats:FindFirstChild("말랑이")
			if count and count:IsA("IntValue") then count.Value += 1 end
			notice:FireClient(player, "got", q.kind.name)
		end
	end
	clearEnds(q)
	q.respawn = cfg("RespawnTime")
	set(q, "Phase", "gone")
end

local function grab(q: Squishy, player: Player)
	local now, id = phase(q), player.UserId
	local root = rootOf(id)
	if holding[id] or not root or q.freeTime < 0.4 then return end
	if now ~= "nest" and now ~= "loose" and now ~= "waiting" and now ~= "held" then return end
	if (root.Position - q.pos).Magnitude > GRAB_RANGE + 5 then return end
	if get(q, "EndA") == NOBODY then
		holding[id] = q
		set(q, "EndA", id)
		q.waitTime = 0
		set(q, "Phase", "waiting")
	elseif get(q, "EndB") == NOBODY or get(q, "EndB") == AI_ID then
		holding[id] = q
		removeAi(q) -- 사람이 오면 AI가 양보합니다
		set(q, "EndB", id)
		lift(q)
	end
end

remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
	local q = holding[player.UserId]
	if not q then return end
	if action == "release" then
		letGo(q)
	elseif action == "brace" and get(q, "EndB") == AI_ID then
		local a, b = positionOf(q, get(q, "EndA")), positionOf(q, AI_ID)
		if q.brace and value ~= true and a and b then
			-- 버티기를 풀면 그때 늘어난 만큼을 유지하며 따라옵니다
			q.keep = math.clamp(Core.stretch((a - b).Magnitude, q.kind.length), 1.1, q.kind.slipAt - 0.5)
		end
		q.brace = value == true
	end
end)

local function stepSquishy(q: Squishy, dt: number)
	local now = phase(q)
	q.freeTime += dt
	if now == "gone" then
		q.respawn -= dt
		if q.respawn <= 0 and q.mode == "sleep" then spawnAtNest(q) end
		return
	elseif now ~= "waiting" and now ~= "held" then
		return
	end
	local a = get(q, "EndA")
	local pa = positionOf(q, a)
	if not pa then letGo(q); return end
	if now == "waiting" then
		q.waitTime += dt
		if (pa - q.pos).Magnitude > GRAB_RANGE + 8 then cancelWait(q); return end
		if #Players:GetPlayers() > 1 and q.waitTime < AI_WAIT then return end
		local away = flat(q.pos - pa)
		local side = if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, -1)
		q.aiPos = flat(q.pos) + side * 3
		q.ai = newActor("Partner", q.aiPos, 1.5)
		q.keep = 1.1
		set(q, "EndB", AI_ID)
		lift(q)
		return
	end
	local b = get(q, "EndB")
	local pb = positionOf(q, b)
	if not pb then drop(q, false); return end
	local s = Core.stretch((pa - pb).Magnitude, q.kind.length)
	if b == AI_ID and q.ai then
		local to = flat(pa) - q.aiPos
		local speed = Core.partnerSpeed(s, q.brace, q.keep, cfg("BaseSpeed"), cfg("ClumpSpeed"))
		if to.Magnitude > 0.1 and speed > 0 then q.aiPos += to.Unit * math.min(to.Magnitude, speed * dt) end
		q.ai:SetAttribute("Pos", q.aiPos)
	end
	local speed = cfg("BaseSpeed") * Core.speedFactor(s, cfg("ClumpSpeed"))
	setSpeed(a, speed)
	if b ~= AI_ID then setSpeed(b, speed) end
	q.pos = (pa + pb) / 2
	q.part.Position = q.pos
	if q.pos.Z > HOME_LINE then deliver(q); return end
	q.slipTime = Core.slipTimer(q.slipTime, s, q.kind.slipAt, dt)
	if q.slipTime > cfg("SlipGrace") then drop(q, true) end
end

local function walk(q: Squishy, target: Vector3, speed: number, dt: number): number
	local goal = Vector3.new(math.clamp(target.X, -56, 56), 0, math.min(target.Z, MONSTER_LINE))
	local to = goal - q.mPos
	if to.Magnitude > 0.05 then q.mPos += to.Unit * math.min(to.Magnitude, speed * dt) end
	return (goal - q.mPos).Magnitude
end
local function setMode(q: Squishy, mode: Mode)
	q.mode = mode
	q.actor:SetAttribute("Mode", mode)
end

local function stepMonster(q: Squishy, dt: number)
	local now = phase(q)
	if q.mode == "wake" then
		if q.actor:GetAttribute("Mode") ~= "wake" then q.actor:SetAttribute("Mode", "wake") end
		q.wake -= dt
		if q.wake <= 0 then setMode(q, "chase") end
	elseif q.mode == "chase" then
		if now == "gone" or now == "nest" then
			setMode(q, "return")
		elseif now == "held" then
			-- 말랑이를 든 사람 중 가까운 쪽으로 달려듭니다
			local best, bestDistance = nil :: Vector3?, math.huge
			for _, slot in { "EndA", "EndB" } do
				local root = rootOf(get(q, slot))
				if root then
					local d = (flat(root.Position) - q.mPos).Magnitude
					if d < bestDistance then best, bestDistance = root.Position, d end
				end
			end
			if best then walk(q, best, q.speed * cfg("MonsterSpeed"), dt) end
		else
			walk(q, q.pos, q.speed * cfg("MonsterSpeed"), dt)
			if (flat(q.pos) - q.mPos).Magnitude < q.size + 2 then
				if now == "waiting" then cancelWait(q) end
				set(q, "Phase", "carried")
				setMode(q, "carry")
			end
		end
	elseif q.mode == "carry" then
		walk(q, q.lair, q.speed * 1.2, dt)
		moveTo(q, q.mPos + Vector3.new(0, q.size * 2 + q.kind.radius, 0))
		if (q.mPos - q.lair).Magnitude < 1 then
			moveTo(q, q.nest + Vector3.new(0, q.kind.radius, 0))
			q.base = "nest"
			set(q, "Phase", "nest")
			setMode(q, "sleep")
		end
	elseif q.mode == "return" then
		if walk(q, q.lair, q.speed * 1.2, dt) < 1 then setMode(q, "sleep") end
	end
	q.actor:SetAttribute("Pos", q.mPos)
	-- 몬스터가 닿으면 바로 죽습니다. 집 안은 안전합니다.
	for _, player in Players:GetPlayers() do
		local root = rootOf(player.UserId)
		if root and root.Position.Z < 0 and root.Position.Y < q.size * 2 + 4 and (flat(root.Position) - q.mPos).Magnitude < q.size + 1.5 then
			local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid") :: Humanoid
			local held = holding[player.UserId]
			if held then letGo(held) end
			humanoid.Health = 0
			notice:FireClient(player, "caught", "")
		end
	end
end

-- Map 폴더의 Zone1, Zone2… 안에 있는 Nest와 Lair의 위치를 읽습니다. 스튜디오에서 옮겨도 됩니다.
for zone = 1, 3 do
	local folder = map:WaitForChild("Zone" .. zone)
	local lairPart = folder:WaitForChild("Lair") :: BasePart
	local nest = (folder:WaitForChild("Nest") :: BasePart).Position
	local part = Instance.new("Part")
	part.Name = "Squishy" .. zone
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part:SetAttribute("Phase", "nest")
	part:SetAttribute("Kind", Kinds.pick(zone, 0).id)
	part:SetAttribute("EndA", NOBODY)
	part:SetAttribute("EndB", NOBODY)
	part:SetAttribute("Slips", 0)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "양끝 잡기"
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = GRAB_RANGE
	prompt.Parent = part
	local lair = flat(lairPart.Position)
	local size = lairPart:GetAttribute("MonsterSize") :: number
	local q: Squishy = {
		zone = zone, part = part, nest = nest, lair = lair, kind = Kinds.pick(zone, 0), pos = nest,
		base = "nest", waitTime = 0, slipTime = 0, freeTime = 1, respawn = 0,
		ai = nil, aiPos = nest, brace = false, keep = 1.1,
		actor = newActor(lairPart:GetAttribute("Monster") :: string, lair, size), mPos = lair, mode = "sleep", wake = 0,
		speed = lairPart:GetAttribute("MonsterSpeed") :: number, size = size,
	}
	spawnAtNest(q)
	prompt.Triggered:Connect(function(player: Player) grab(q, player) end)
	part.Parent = squishies
	table.insert(all, q)
end

RunService.Heartbeat:Connect(function(dt: number)
	dt = math.min(dt, 0.1)
	for _, q in all do
		stepSquishy(q, dt)
		stepMonster(q, dt)
	end
end)

local function join(player: Player)
	if player:FindFirstChild("leaderstats") then return end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local count = Instance.new("IntValue")
	count.Name = "말랑이"
	count.Parent = stats
	stats.Parent = player
end
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do join(player) end
Players.PlayerRemoving:Connect(function(player: Player)
	local q = holding[player.UserId]
	if q then letGo(q) end
	holding[player.UserId] = nil
end)
