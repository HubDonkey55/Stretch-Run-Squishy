--!strict
-- 게임 규칙의 계산식만 모았습니다. 서버와 클라이언트가 같은 식을 씁니다.
local Rules = {}
export type Zone = "clump" | "good" | "danger" | "slip"
export type Gate = { x: number, z: number, half: number, need: number }

Rules.GOOD_FROM, Rules.TUG_FROM = 1.2, 1.35
Rules.AI_CLOSE, Rules.AI_STRETCH = 1.08, 2.0
Rules.MAX_STARS = 5

function Rules.stretch(distance: number, restLength: number): number return distance / math.max(restLength, 0.01) end
function Rules.dangerFrom(slipAt: number): number return slipAt - 0.4 end
function Rules.zone(s: number, slipAt: number): Zone
	if s > slipAt then return "slip" end
	if s >= Rules.dangerFrom(slipAt) then return "danger" end
	if s >= Rules.GOOD_FROM then return "good" end
	return "clump"
end
function Rules.radius(s: number, restRadius: number): number return restRadius / math.max(0.8, s) ^ 0.9 end
function Rules.profile(t: number): number return 0.42 + 0.58 * math.sin(math.pi * math.clamp(t, 0, 1)) end
function Rules.speedFactor(s: number, clumpSpeed: number): number
	return clumpSpeed + (1 - clumpSpeed) * math.clamp((s - Rules.GOOD_FROM) / 0.6, 0, 1)
end
function Rules.tug(s: number): number return math.max(0, s - Rules.TUG_FROM) end
function Rules.slipTimer(timer: number, s: number, slipAt: number, dt: number): number return if s > slipAt then timer + dt else 0 end

-- AI 동료: 늘리기 모드면 2배 근처까지 버티다가 따라갑니다.
function Rules.partnerSpeed(s: number, stretching: boolean, speed: number, clumpSpeed: number): number
	if s <= (if stretching then Rules.AI_STRETCH else Rules.AI_CLOSE) then return 0 end
	return speed * Rules.speedFactor(s, clumpSpeed) + (if stretching then math.max(0, s - Rules.AI_STRETCH) else Rules.tug(s)) * speed
end

-- 성장
function Rules.walkSpeed(level: number, base: number, perLevel: number): number return base + perLevel * level end
function Rules.upgradeCost(level: number): number return math.floor(60 * 1.6 ^ level) end
function Rules.income(base: number, stars: number): number
	return if stars <= 0 then 0 else base * (1 + 0.25 * (math.min(stars, Rules.MAX_STARS) - 1))
end
function Rules.reward(base: number, together: boolean): number return base * (if together then 20 else 10) end
function Rules.short(n: number): string
	for _, unit in { { 1e12, "조" }, { 1e8, "억" }, { 1e4, "만" } } do
		local size = unit[1] :: number
		if n >= size then return string.format("%.1f%s", math.floor(n / size * 10) / 10, unit[2] :: string) end
	end
	return if n < 100 and n % 1 ~= 0 then string.format("%.1f", n) else tostring(math.floor(n))
end

-- 벽에 난 문을 지나 목표로 가는 다음 지점
function Rules.nextPoint(pos: Vector3, target: Vector3, gates: { Gate }): Vector3
	local dir = if target.Z > pos.Z then 1 else -1
	local best: Gate? = nil
	for _, g in gates do
		if (g.z - pos.Z) * dir > 0 and (target.Z - g.z) * dir > 0 and (not best or (g.z - best.z) * dir < 0) then best = g end
	end
	if not best then return target end
	if math.abs(pos.X - best.x) > best.half - 2 then return Vector3.new(best.x, pos.Y, best.z - dir * 5) end
	return Vector3.new(best.x, pos.Y, best.z + dir * 5)
end
function Rules.step(pos: Vector3, target: Vector3, distance: number, gates: { Gate }): Vector3
	local goal = Rules.nextPoint(pos, target, gates)
	local flat = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
	if flat.Magnitude < 0.05 then return pos end
	return pos + flat.Unit * math.min(flat.Magnitude, distance)
end
-- 덜 늘어난 말랑이를 든 동료는 문을 지나지 못합니다.
function Rules.blockAtGate(from: Vector3, to: Vector3, s: number, gates: { Gate }): Vector3
	for _, g in gates do
		if (from.Z - g.z) * (to.Z - g.z) <= 0 and from.Z ~= to.Z and s < g.need then
			return Vector3.new(to.X, to.Y, g.z + (if from.Z >= g.z then 1 else -1) * 0.5)
		end
	end
	return to
end
return Rules
