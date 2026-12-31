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
type Monster = { zone: number, variant: number, home: Vector3, pos: Vector3, mode: string, timer: number, speed: number, pattern: string, reach: number, wake: number, age: number, guards: number, door: Vector3?, out: boolean }
local Monsters = { list = {} :: { Monster } }
local SAFE_Z = -3 -- 이 선을 넘어 마을로는 들어오지 못합니다
-- 월드 파일에 설정이 빠져도 퇴로를 막지 않도록 기본값을 코드에 둡니다
local DEFAULT: { [string]: number } = { MonsterJoinGap = 28, MonsterJoinSpeed = 0.85 }
local GUARDS: { [string]: number } = { Den = 3, Den2 = 2, Den3 = 1 } -- 집 이름 -> 지키는 둥지 번호
local function cfg(name: string): number return (config:GetAttribute(name) or DEFAULT[name]) :: number end
local function flat(a: Vector3, b: Vector3): number return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end

function Monsters.add(part: BasePart, zone: number, variant: number?)
	local home = part.Position + Vector3.new(0, part.Size.Y / 2, 0)
	local kinds = Catalog.monstersByZone[zone]
	local v = ((variant or 1) - 1) % #kinds + 1
	local info = kinds[v]
	table.insert(Monsters.list, { zone = zone, variant = v, home = home, pos = home, mode = "sleep", timer = 0, speed = info.speed, pattern = info.pattern, reach = info.reach, wake = info.wake, age = 0, guards = (part:GetAttribute("Guards") or GUARDS[part.Name] or 0) :: number,
		-- 벽이 있는 집은 문 앞까지 똑바로 나온 뒤에 쫓습니다(비스듬히 나오면 옆벽을 뚫고 지나감)
		door = if part:GetAttribute("Model") then home + Vector3.new(0, 0, part.Size.Z / 2 + 3) else nil, out = false })
end
-- 돌려주는 값: 목표 위치, 말랑이, 지키는 주인인지
local function quarry(m: Monster): (Vector3?, any, boolean)
	local best: Vector3?, bestItem, bestDistance, bestOwn = nil, nil, math.huge, false
	for _, item in Carry.items do
		if item.zone == m.zone and item.stolen then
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
					if spot.Z < m.pos.Z + (if m.mode == "sleep" then cfg("MonsterJoinGap") else 0) then passed = false end
				end
				if not passed then continue end
			end
			for _, spot in spots do
				local d = flat(spot, m.pos)
				if (own and not bestOwn) or (own == bestOwn and d < bestDistance) then best, bestItem, bestDistance, bestOwn = spot, item, d, own end
			end
		end
	end
	return best, bestItem, bestOwn
end
function Monsters.update(dt: number)
	for _, m in Monsters.list do
		local target, item, own = quarry(m)
		if not target then
			if m.mode ~= "sleep" then
				m.mode = "return"
				m.pos = Rules.step(m.pos, if m.door and m.out then m.door else m.home, m.speed * dt)
				if m.door and flat(m.pos, m.door) < 0.5 then m.out = false end
				if flat(m.pos, m.home) < 0.5 then m.mode = "sleep" end
			end
			continue
		end
		if m.mode == "sleep" then m.mode, m.timer = "alert", cfg("MonsterWake") * m.wake end
		if m.mode == "alert" then
			m.timer -= dt
			if m.timer <= 0 then m.mode = "chase" end
			continue
		end
		m.mode = "chase"
		m.age += dt
		-- 멀어지면 속도를 높여 늘 바로 뒤에서 쫓기는 느낌을 줍니다
		local rush = if flat(target, m.pos) > cfg("MonsterCatchDistance") then cfg("MonsterCatchUp") else 1
		-- 행동 패턴: dash는 2.2초마다 0.55초 돌진, zigzag는 옆으로 흔들며 접근, guard는 느리게
		local patternSpeed, aim = 1, target
		if m.pattern == "dash" then patternSpeed = if m.age % 2.2 < 0.55 then 1.75 else 0.72
		elseif m.pattern == "guard" then patternSpeed = 0.82
		elseif m.pattern == "zigzag" then
			local away = Vector3.new(target.X - m.pos.X, 0, target.Z - m.pos.Z)
			if away.Magnitude > 1 then aim = target + Vector3.new(-away.Z, 0, away.X).Unit * math.sin(m.age * 5) * 9 end
		end
		if m.door and not m.out then
			aim, patternSpeed = m.door, 1
			if flat(m.pos, m.door) < 1 then m.out = true end
		end
		local pos = Rules.step(m.pos, aim, m.speed * rush * patternSpeed * (if own then 1 else cfg("MonsterJoinSpeed")) * cfg("MonsterSpeed") * dt)
		m.pos = Vector3.new(pos.X, pos.Y, math.min(pos.Z, SAFE_Z))
		-- 깨어 있는 몬스터에 닿으면 누구든 죽습니다
		for _, player in Players:GetPlayers() do
			local root = Carry.root(player.UserId)
			if root and not Carry.lesson[player.UserId] and flat(root.Position, m.pos) < cfg("MonsterReach") * (m.reach / 6) and math.abs(root.Position.Y - m.pos.Y) < 12 then
				local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
				if humanoid then humanoid.Health = 0 end
			end
		end
		if own and item.phase == "free" and flat(item.pos, m.pos) < 5 then Carry.returnToNest(item) end
	end
end
return Monsters
