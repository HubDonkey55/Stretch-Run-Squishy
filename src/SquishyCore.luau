--!strict
-- 말랑이의 규칙(순수 계산). 서버와 클라이언트가 같은 식을 씁니다.
local Core = {}

export type Zone = "clump" | "good" | "danger" | "slip"

Core.GOOD_FROM = 1.2
Core.DANGER_FROM = 2.2
Core.TUG_FROM = 1.35

function Core.stretch(distance: number, restLength: number): number
	return distance / math.max(restLength, 0.01)
end

function Core.zone(s: number, slipAt: number): Zone
	if s > slipAt then return "slip" end
	if s >= Core.DANGER_FROM then return "danger" end
	if s >= Core.GOOD_FROM then return "good" end
	return "clump"
end

-- 늘어날수록 얇아집니다.
function Core.radius(s: number, restRadius: number): number
	return restRadius / math.max(0.8, s) ^ 0.9
end

-- 뭉치면 느리고, 늘어나면 제 속도가 납니다.
function Core.speedFactor(s: number, clumpSpeed: number): number
	return clumpSpeed + (1 - clumpSpeed) * math.clamp(s - Core.GOOD_FROM, 0, 1)
end

-- 많이 늘어난 만큼 서로를 끌어당기는 세기(0부터).
function Core.tug(s: number): number
	return math.max(0, s - Core.TUG_FROM)
end

-- 한계를 넘은 시간이 grace를 넘으면 놓칩니다. 순간적인 지연으로 놓치는 일을 줄입니다.
function Core.slipTimer(timer: number, s: number, slipAt: number, dt: number): number
	return if s > slipAt then timer + dt else 0
end

-- 끝은 가늘고 가운데는 통통한 모양. t는 0~1.
function Core.profile(t: number): number
	return 0.42 + 0.58 * math.sin(math.pi * math.clamp(t, 0, 1))
end

-- AI 동료의 이동 속도(+면 상대 쪽으로). keep 배율까지는 늘어난 채로 따라갑니다.
function Core.partnerSpeed(s: number, holding: boolean, keep: number, baseSpeed: number, clumpSpeed: number): number
	if holding or s <= keep then return 0 end
	return baseSpeed * Core.speedFactor(s, clumpSpeed) + Core.tug(s) * 9 + (s - keep) * 6
end

return Core
