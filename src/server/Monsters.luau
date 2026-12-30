--!strict
-- 몬스터: 자기 구역의 말랑이를 빼앗기면 깨어나 쫓고, 닿으면 플레이어가 죽습니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local config = Shared:WaitForChild("MallangiConfig")
local Carry = require(script.Parent:WaitForChild("Carry")) :: any
type Monster = { zone: number, home: Vector3, pos: Vector3, mode: string, timer: number, speed: number }
local Monsters = { list = {} :: { Monster } }
local SAFE_Z = -3 -- 이 선을 넘어 마을로는 들어오지 못합니다
local function cfg(name: string): number return config:GetAttribute(name) :: number end
local function flat(a: Vector3, b: Vector3): number return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end

function Monsters.add(part: BasePart, zone: number)
	local home = part.Position + Vector3.new(0, part.Size.Y / 2, 0)
	table.insert(Monsters.list, { zone = zone, home = home, pos = home, mode = "sleep", timer = 0, speed = Catalog.monsters[zone].speed })
end
local function quarry(m: Monster): (Vector3?, any)
	local best: Vector3?, bestItem, bestDistance = nil, nil, math.huge
	for _, item in Carry.items do
		if item.zone == m.zone and item.stolen then
			local spots: { Vector3 } = {}
			if item.phase == "held" or item.phase == "waiting" then
				for _, id in Carry.humans(item) do
					local root = Carry.root(id)
					if root then table.insert(spots, root.Position) end
				end
			else
				spots[1] = item.pos
			end
			for _, spot in spots do
				local d = flat(spot, m.pos)
				if d < bestDistance then best, bestItem, bestDistance = spot, item, d end
			end
		end
	end
	return best, bestItem
end
function Monsters.update(dt: number)
	for _, m in Monsters.list do
		local target, item = quarry(m)
		if not target then
			if m.mode ~= "sleep" then
				m.mode = "return"
				m.pos = Rules.step(m.pos, m.home, m.speed * dt)
				if flat(m.pos, m.home) < 0.5 then m.mode = "sleep" end
			end
			continue
		end
		if m.mode == "sleep" then m.mode, m.timer = "alert", cfg("MonsterWake") end
		if m.mode == "alert" then
			m.timer -= dt
			if m.timer <= 0 then m.mode = "chase" end
			continue
		end
		m.mode = "chase"
		-- 멀어지면 속도를 높여 늘 바로 뒤에서 쫓기는 느낌을 줍니다
		local rush = if flat(target, m.pos) > cfg("MonsterCatchDistance") then cfg("MonsterCatchUp") else 1
		local pos = Rules.step(m.pos, target, m.speed * rush * cfg("MonsterSpeed") * dt)
		m.pos = Vector3.new(pos.X, pos.Y, math.min(pos.Z, SAFE_Z))
		-- 깨어 있는 몬스터에 닿으면 누구든 죽습니다
		for _, player in Players:GetPlayers() do
			local root = Carry.root(player.UserId)
			if root and flat(root.Position, m.pos) < cfg("MonsterReach") and math.abs(root.Position.Y - m.pos.Y) < 12 then
				local humanoid = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
				if humanoid then humanoid.Health = 0 end
			end
		end
		if item.phase == "free" and flat(item.pos, m.pos) < 5 then Carry.returnToNest(item) end
	end
end
return Monsters
