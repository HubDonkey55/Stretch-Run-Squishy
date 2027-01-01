--!strict
-- 몬스터: 자기가 지키는 둥지의 말랑이를 빼앗기면 깨어나 쫓고, 닿으면 플레이어가 죽습니다.
-- 같은 구역의 다른 몬스터는 플레이어가 옆을 지나간 뒤에야 깨어나 뒤에서 합류합니다(길을 막지 않음).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local config = Shared:WaitForChild("MallangiConfig")
local Carry = require(script.Parent:WaitForChild("Carry")) :: any
-- 쫓는 몬스터는 사람마다 따로 있습니다. 남을 쫓는 몬스터는 나에게 보이지도 닿지도 않습니다.
--   list: 집에서 자는 원본(모두에게 같음). runs[대장][번호]: 그 사람 때문에 깨어난 몬스터.
--   말랑이를 함께 든 두 사람은 먼저 잡은 쪽(대장)의 몬스터를 같이 보고 같이 쫓깁니다.
type Base = { zone: number, variant: number, home: Vector3, speed: number, pattern: string, reach: number, wake: number, guards: number, door: Vector3? }
export type Run = { pos: Vector3, mode: string, timer: number, age: number, out: boolean }
local Monsters = { list = {} :: { Base }, runs = {} :: { [number]: { [number]: Run } }, haste = 1 } -- haste: 밤에 빨라지는 배율(Night.luau)
local SAFE_Z = -3 -- 이 선을 넘어 마을로는 들어오지 못합니다
-- 월드 파일에 설정이 빠져도 퇴로를 막지 않도록 기본값을 코드에 둡니다
local DEFAULT: { [string]: number } = { MonsterJoinGap = 28, MonsterJoinSpeed = 0.85, MonsterFollow = 0.62, MonsterHardAt = 15, MonsterLimitEasy = 0.82, MonsterLimit = 0.86, MonsterRushEasy = 0.9, MonsterRush = 0.97, MonsterCatchDistanceEasy = 34 }
local GUARDS: { [string]: number } = { Den = 3, Den2 = 2, Den3 = 1 } -- 집 이름 -> 지키는 둥지 번호
local function cfg(name: string): number return (config:GetAttribute(name) or DEFAULT[name]) :: number end
local function flat(a: Vector3, b: Vector3): number return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end

function Monsters.add(part: BasePart, zone: number, variant: number?)
	local home = part.Position + Vector3.new(0, part.Size.Y / 2, 0)
	local kinds = Catalog.monstersByZone[zone]
	local v = ((variant or 1) - 1) % #kinds + 1
	local info = kinds[v]
	table.insert(Monsters.list, { zone = zone, variant = v, home = home, speed = info.speed, pattern = info.pattern, reach = info.reach, wake = info.wake, guards = (part:GetAttribute("Guards") or GUARDS[part.Name] or 0) :: number,
		-- 벽이 있는 집은 문 앞까지 똑바로 나온 뒤에 쫓습니다(비스듬히 나오면 옆벽을 뚫고 지나감)
		door = if part:GetAttribute("Model") then home + Vector3.new(0, 0, part.Size.Z / 2 + 3) else nil })
end
-- 이 사람이 함께 쫓기는 대장. 남의 말랑이 반대쪽을 잡고 있으면 그 사람, 아니면 자기 자신
function Monsters.leader(id: number): number
	local item = Carry.held(id)
	return if item and item.a ~= 0 then item.a else id
end
-- 대장이 훔친 말랑이들. 놓쳐서 바닥에 있는 것은 마지막으로 들었던 사람의 것으로 봅니다
local function lootOf(id: number): { any }
	local loot = {}
	for _, item in Carry.items do
		if item.stolen and (if item.a ~= 0 then item.a else item.last) == id then table.insert(loot, item) end
	end
	return loot
end
-- 돌려주는 값: 목표 위치, 말랑이, 지키는 주인인지
local function quarry(m: Base, run: Run?, loot: { any }): (Vector3?, any, boolean)
	local at = if run then run.pos else m.home
	local best: Vector3?, bestItem, bestDistance, bestOwn = nil, nil, math.huge, false
	for _, item in loot do
		if item.zone ~= m.zone then continue end
		local spots: { Vector3 } = {}
		local safe = false -- 튜토리얼 중인 사람은 쫓지 않습니다
		for _, id in Carry.humans(item) do safe = safe or Carry.lesson[id] ~= nil end
		if safe then continue end
		if item.phase == "held" or item.phase == "waiting" then
			for _, id in Carry.humans(item) do
				local root = Carry.root(id)
				if root then table.insert(spots, root.Position) end
			end
		else
			spots[1] = item.pos
		end
		local own = m.guards == 0 or m.guards == item.place
		if not own then
			-- 이미 쫓는 중이면 계속 쫓고, 자고 있으면 모두 옆을 지나 집 쪽으로 충분히 멀어졌을 때만 깹니다
			local passed = item.phase == "held" and #spots > 0
			for _, spot in spots do
				if spot.Z < at.Z + (if not run then cfg("MonsterJoinGap") else 0) then passed = false end
			end
			if not passed then continue end
		end
		for _, spot in spots do
			local d = flat(spot, at)
			if (own and not bestOwn) or (own == bestOwn and d < bestDistance) then best, bestItem, bestDistance, bestOwn = spot, item, d, own end
		end
	end
	return best, bestItem, bestOwn
end
-- 쫓는 빠르기. 처음에는 느긋하고, 속도를 강화할수록(MonsterHardAt 단계까지) 서서히 아슬아슬해집니다.
-- 설정마다 {처음 값, 익숙해진 뒤의 값}이 있습니다: ...Easy가 처음 값입니다.
--   MonsterLimit: 잘 늘려서 뛰는 사람 속도의 몇 배까지 내는지. 늘 1보다 작아 도망칠 수 있습니다
--   MonsterCatchDistance보다 멀어지면 MonsterRush배로 따라붙습니다. 늘 1보다 작게 둡니다. 몬스터가 사람보다 빠르면 "너무 빠르다"고 느낍니다(사용자 의견)
-- 원래 몬스터가 더 빠른 구역은 그대로라, 속도를 올려야 갈 수 있는 것은 변하지 않습니다.
-- 2구역부터는 그 구역의 추천 속도를 기준으로 합니다: 추천 단계에서는 아슬아슬하고, 더 올릴수록 여유가 생깁니다.
-- 멀어지면(FAR_GAP) 바로 뒤까지 따라붙어, 잘 뛰는 사람도 긴장하게 합니다
local OUTER_FOLLOW, OUTER_RUSH, FAR_GAP = 0.15, 1.04, 28
local function chaseSpeed(m: Base, runner: number, gap: number): number
	if m.zone > 1 then
		local need = Rules.walkSpeed(Rules.ZONE_LEVEL[m.zone] or 0, cfg("BaseSpeed"), cfg("SpeedPerLevel"))
		local pace = (m.speed + OUTER_FOLLOW * math.max(0, runner - need)) * Monsters.haste
		return if gap > FAR_GAP then math.max(pace, runner * OUTER_RUSH) else pace
	end
	-- 1구역 몬스터는 EASY_LEVEL 단계까지만 함께 빨라집니다. 더 강화하면 그만큼 여유가 생깁니다(강화할수록 어려워지면 안 됨)
	runner = math.min(runner, Rules.walkSpeed(Rules.EASY_LEVEL, cfg("BaseSpeed"), cfg("SpeedPerLevel")))
	local extra = math.max(0, runner - cfg("BaseSpeed"))
	local hard = math.clamp(extra / math.max(0.1, cfg("SpeedPerLevel") * cfg("MonsterHardAt")), 0, 1)
	local function ramp(name: string): number return cfg(name .. "Easy") + (cfg(name) - cfg(name .. "Easy")) * hard end
	local pace = math.max(m.speed, math.min((m.speed + cfg("MonsterFollow") * extra) * Monsters.haste, runner * ramp("MonsterLimit")))
	return if gap > ramp("MonsterCatchDistance") then math.max(pace, runner * ramp("MonsterRush")) else pace
end
-- 몬스터 하나를 움직입니다. 집에 돌아와 잠들면 false. runner는 쫓기는 사람의 제 속도입니다
local function step(m: Base, run: Run, target: Vector3?, item: any, own: boolean, runner: number, dt: number): boolean
	if not target then
		run.mode = "return"
		run.pos = Rules.step(run.pos, if m.door and run.out then m.door else m.home, m.speed * dt)
		if m.door and flat(run.pos, m.door) < 0.5 then run.out = false end
		return flat(run.pos, m.home) >= 0.5
	end
	if run.mode == "alert" then
		run.timer -= dt
		if run.timer <= 0 then run.mode = "chase" end
		return true
	end
	run.mode = "chase"
	run.age += dt
	-- 멀어지면 속도를 높여 늘 바로 뒤에서 쫓기는 느낌을 줍니다
	local pace = chaseSpeed(m, runner, flat(target, run.pos))
	-- 행동 패턴: dash는 2.2초마다 0.55초 돌진, zigzag는 옆으로 흔들며 접근, guard는 느리게
	local patternSpeed, aim = 1, target
	if m.pattern == "dash" then patternSpeed = if run.age % 2.2 < 0.55 then 1.75 else 0.72
	elseif m.pattern == "guard" then patternSpeed = 0.9
	elseif m.pattern == "zigzag" then
		local away = Vector3.new(target.X - run.pos.X, 0, target.Z - run.pos.Z)
		if away.Magnitude > 1 then aim = target + Vector3.new(-away.Z, 0, away.X).Unit * math.sin(run.age * 5) * 9 end
	end
	if m.door and not run.out then
		aim, patternSpeed = m.door, 1
		if flat(run.pos, m.door) < 1 then run.out = true end
	end
	local pos = Rules.step(run.pos, aim, pace * patternSpeed * (if own then 1 else cfg("MonsterJoinSpeed")) * cfg("MonsterSpeed") * dt)
	run.pos = Vector3.new(pos.X, pos.Y, math.min(pos.Z, SAFE_Z))
	return true
end
-- 깨어 있는 몬스터에 닿으면 죽습니다. 이 몬스터가 쫓는 사람들(대장과 함께 든 사람)만 닿습니다
local function catch(m: Base, run: Run, group: { number })
	for _, id in group do
		local root = Carry.root(id)
		if root and not Carry.lesson[id] and flat(root.Position, run.pos) < cfg("MonsterReach") * (m.reach / 6) and math.abs(root.Position.Y - run.pos.Y) < 12 then
			local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
			if humanoid then humanoid.Health = 0 end
		end
	end
end
function Monsters.update(dt: number)
	local groups: { [number]: { number } } = {}
	for _, player in Players:GetPlayers() do
		local boss = Monsters.leader(player.UserId)
		groups[boss] = groups[boss] or {}
		table.insert(groups[boss], player.UserId)
	end
	for _, player in Players:GetPlayers() do
		local id = player.UserId
		local loot = lootOf(id)
		local runs = Monsters.runs[id]
		if #loot == 0 and not runs then continue end
		runs = runs or {}
		local runner = 0 -- 함께 들면 둘 중 빠른 쪽
		for _, one in groups[id] or {} do runner = math.max(runner, Carry.speedOf(one)) end
		for i, m in Monsters.list do
			local run = runs[i]
			local target, item, own = quarry(m, run, loot)
			if target and not run then
				run = { pos = m.home, mode = "alert", timer = cfg("MonsterWake") * m.wake, age = 0, out = false }
				runs[i] = run
			end
			if not run then continue end
			if not step(m, run, target, item, own, runner, dt) then
				runs[i] = nil
				continue
			end
			if run.mode ~= "chase" then continue end
			catch(m, run, groups[id] or {})
			if own and item.phase == "free" and flat(item.pos, run.pos) < 5 then Carry.returnToNest(item) end
		end
		Monsters.runs[id] = if next(runs) then runs else nil
	end
end
function Monsters.leave(id: number) Monsters.runs[id] = nil end
return Monsters
