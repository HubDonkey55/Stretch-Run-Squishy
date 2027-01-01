--!strict
-- 오늘의 목표 목록과 날짜별 고르기. 서버(server/Goals.luau)와 화면(Goals.client.luau)이 같은 것을 씁니다.
-- id는 저장 기록과 연결되니 바꾸지 마세요. text는 바꿔도 됩니다.
local Goals = {}
export type Goal = { id: string, text: string, need: number }
export type Delivery = { together: boolean, clean: boolean, seconds: number, rarity: number, course: boolean? }
Goals.FAST = 30 -- "빨리 배달"로 보는 시간(초). 처음 잡은 때부터 셉니다
Goals.FAST_COURSE = 45 -- 장애물 코스를 이 시간(초) 안에 끝내면 "빠르게"
Goals.SOLO = 4 -- 친구와 1개 대신 혼자 배달해야 하는 수

local EVERY: Goal = { id = "deliver", text = "말랑이 3개 배달", need = 3 }
local OTHERS: { Goal } = {
	{ id = "together", text = "친구와 1개 (혼자면 4개)", need = Goals.SOLO },
	{ id = "clean", text = "안 놓치고 2개 배달", need = 2 },
	{ id = "fast", text = "30초 안에 2개 배달", need = 2 },
	{ id = "rare", text = "희귀 이상 1개 배달", need = 1 },
}
-- 한국 시간 오전 9시(UTC 0시)에 바뀌는 날짜 번호
function Goals.day(now: number): number return now // 86400 end
-- 그날의 목표 3개. 모두에게 같고, 첫 번째는 늘 쉬운 목표입니다.
function Goals.pick(day: number): { Goal }
	local n = #OTHERS
	local first = day % n + 1
	local second = (first + (day // n) % (n - 1)) % n + 1
	return { EVERY, OTHERS[first], OTHERS[second] }
end
-- 배달 하나가 그 목표를 얼마나 채우는지
function Goals.points(id: string, d: Delivery): number
	if id == "deliver" then return 1 end
	if id == "together" then return if d.together then Goals.SOLO else 1 end
	if id == "clean" then return if d.clean then 1 else 0 end
	if id == "fast" then return if d.seconds <= (if d.course then Goals.FAST_COURSE else Goals.FAST) then 1 else 0 end
	if id == "rare" then return if d.rarity >= 2 then 1 else 0 end
	return 0
end
-- 목표 하나의 보상: 지금 수입 3분어치, 최소 200
function Goals.reward(income: number): number return math.max(200, math.floor(income * 180)) end
return Goals
