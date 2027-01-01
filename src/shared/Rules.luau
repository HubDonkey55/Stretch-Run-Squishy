--!strict
-- 게임 규칙의 계산식만 모았습니다. 서버와 클라이언트가 같은 식을 씁니다.
local Rules = {}
export type Zone = "clump" | "good" | "danger" | "slip"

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
-- 속도는 둘로 나뉩니다(사용자가 정함).
--   보이는 숫자(score): 단계마다 15%씩 커져 끝없이 늘어납니다. 0단계 22, 25단계 약 700, 200단계 약 30조
--   실제로 달리는 빠르기(walkSpeed, 스터드/초): 25단계까지는 한 단계에 1.2씩, 그 뒤로는 90에 서서히 가까워집니다.
--   더 빠르면 구역을 몇 초 만에 지나가 조종하기 어렵고, 벽과 몬스터 판정이 어긋날 수 있습니다
local EASY, TOP = 25, 90
Rules.EASY_LEVEL = EASY
function Rules.score(level: number): number return math.floor(22 * 1.15 ^ level + 0.5) end
function Rules.walkSpeed(level: number, base: number, perLevel: number): number
	local knee = base + perLevel * EASY
	if level <= EASY then return base + perLevel * level end
	return knee + (TOP - knee) * (1 - math.exp(-(level - EASY) * perLevel / (TOP - knee)))
end
-- 구역마다 추천 속도 단계. 가끔 실수하는 사람이 거의 살아남는 단계를 서버 코드로 뛰어 보게 해서 쟀습니다.
-- 새 월드를 만들면 뒤에 더합니다. 4구역이 몇백 수준이고, 그 위의 큰 숫자는 앞으로 나올 월드의 몫입니다
Rules.ZONE_LEVEL = { 0, 6, 10, 18 } :: { number }
-- 강화 값. 25단계까지는 1.65배씩, 그 뒤로는 1.09배씩 비싸집니다
function Rules.upgradeCost(level: number): number
	return math.floor(150 * 1.65 ^ math.min(level, EASY) * 1.09 ^ math.max(0, level - EASY))
end
-- 가진 돈으로 살 수 있는 단계 수와 값
function Rules.affordable(level: number, coins: number, maxLevel: number): (number, number)
	local count, total = 0, 0
	while level + count < maxLevel and total + Rules.upgradeCost(level + count) <= coins do
		total += Rules.upgradeCost(level + count)
		count += 1
	end
	return count, total
end
function Rules.income(base: number, stars: number): number
	return if stars <= 0 then 0 else base * (1 + 0.25 * (math.min(stars, Rules.MAX_STARS) - 1))
end
-- 가판대 재질(사용자가 정한 순서). cost: 이 단계로 바꾸는 값, bonus: 초당 수입 배율. 배달 보상에는 붙지 않습니다.
-- color, material, clear(투명도)는 모델이 나오기 전까지 쓰는 임시 모습입니다. 1단계는 원래 모습 그대로입니다.
Rules.STANDS = {
	{ name = "나무", cost = 0, bonus = 1 },
	{ name = "돌", cost = 2000, bonus = 1.1, color = { 172, 172, 168 }, material = "Slate", clear = 0 },
	{ name = "철", cost = 10000, bonus = 1.25, color = { 176, 186, 196 }, material = "Metal", clear = 0 },
	{ name = "대리석", cost = 50000, bonus = 1.4, color = { 236, 232, 226 }, material = "Marble", clear = 0 },
	{ name = "금", cost = 200000, bonus = 1.6, color = { 226, 200, 128 }, material = "Metal", clear = 0 },
	{ name = "다이아몬드", cost = 800000, bonus = 1.85, color = { 172, 216, 232 }, material = "Glass", clear = 0.1 },
	{ name = "유리", cost = 3000000, bonus = 2.2, color = { 214, 232, 228 }, material = "Glass", clear = 0.45 },
	{ name = "보라색 수정", cost = 10000000, bonus = 2.6, color = { 190, 162, 220 }, material = "Glass", clear = 0.15 },
	{ name = "얼음", cost = 30000000, bonus = 3, color = { 196, 226, 240 }, material = "Ice", clear = 0.1 },
} :: { any }
function Rules.standBonus(tier: any): number
	local stand = Rules.STANDS[tier]
	return if stand then stand.bonus else 1
end
-- 환생. 코인과 속도 단계가 처음으로 돌아가는 대신 초당 수입이 영원히 늘어납니다. 말랑이, 도감, 가판대는 그대로입니다.
-- 값은 드라이브의 기획 문서(stretch_n_run_monetization_balance.md)의 "첫 환생": 1,000~1,500코인, 수익 1.5배. 다음 환생은 아래에 줄을 더합니다.
Rules.REBIRTHS = { { cost = 1500, bonus = 1.5 } } :: { any }
function Rules.rebirthBonus(count: any): number
	local step = Rules.REBIRTHS[count]
	return if step then step.bonus else 1
end
-- 별 하나(한 마리)를 팔 때 받는 코인. 초당 수입 20초어치라 갖고 있는 쪽이 길게는 이득입니다.
function Rules.sellPrice(base: number): number return math.max(1, math.floor(base * 20)) end
function Rules.reward(base: number, together: boolean): number return base * (if together then 20 else 10) end
function Rules.short(n: number): string
	for _, unit in { { 1e12, "조" }, { 1e8, "억" }, { 1e4, "만" } } do
		local size = unit[1] :: number
		if n >= size then return string.format("%.1f%s", math.floor(n / size * 10) / 10, unit[2] :: string) end
	end
	return if n < 100 and n % 1 ~= 0 then string.format("%.1f", n) else tostring(math.floor(n))
end

-- 게임 속 시각(0~24)과 몇 번째 날인지. now는 서버 시계(초), day와 night는 길이(분), lock이 0 이상이면 그 시각에 멈춥니다.
-- 화면(DayNight.luau)과 서버(Night.luau)가 같은 식을 써서 낮밤이 어긋나지 않습니다. 낮은 6시~18시입니다.
function Rules.clock(now: number, day: number, night: number, lock: number): (number, number)
	local long, dark = math.max(0.1, day) * 60, math.max(0.1, night) * 60
	local count, t = now // (long + dark), now % (long + dark)
	if lock >= 0 then return lock % 24, count end
	return if t < long then 6 + t / long * 12 else (18 + (t - long) / dark * 12) % 24, count
end
function Rules.isNight(clock: number): boolean return clock >= 18 or clock < 6 end

-- 목표 쪽으로 최대 distance만큼 움직인 자리
function Rules.step(pos: Vector3, target: Vector3, distance: number): Vector3
	local flat = Vector3.new(target.X - pos.X, 0, target.Z - pos.Z)
	if flat.Magnitude < 0.05 then return pos end
	return pos + flat.Unit * math.min(flat.Magnitude, distance)
end
return Rules
