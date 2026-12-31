--!strict
-- 일일 보상 목록. 서버(server/Daily.luau)와 화면(Daily.client.luau)이 같은 것을 씁니다.
-- 7일이 한 바퀴이고, 하루 빠져도 처음으로 돌아가지 않습니다. 날짜는 오늘의 목표와 같이 한국 시간 오전 9시에 바뀝니다.
local Daily = {}
-- coins: 최소 코인, minutes: 수입 몇 분어치. 둘 중 큰 쪽을 줍니다. gift면 말랑이도 줍니다(확률은 Catalog.MOON: 초희귀 이상)
Daily.LIST = {
	{ coins = 300, minutes = 3 },
	{ coins = 400, minutes = 4 },
	{ coins = 500, minutes = 5 },
	{ coins = 700, minutes = 6 },
	{ coins = 900, minutes = 7 },
	{ coins = 1200, minutes = 8 },
	{ coins = 1500, minutes = 10, gift = true },
} :: { any }
function Daily.day(now: number): number return now // 86400 end
-- step: 지금까지 받은 횟수(0~6)
function Daily.reward(step: number, income: number): number
	local gift = Daily.LIST[step + 1]
	return math.max(gift.coins, math.floor(income * 60 * gift.minutes))
end
return Daily
