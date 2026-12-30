--!strict
-- 말랑이 목록. 줄을 추가하면 새 말랑이가 생깁니다. (진열대 자리는 순서대로, 지금은 12칸)
-- income: 초당 수입, weight: 둥지에 나올 확률 비중, slipAt: 놓치는 배율
export type Kind = {
	id: string, name: string, zone: number, income: number, weight: number,
	color: Color3, tip: Color3, scale: number, stiffness: number, damping: number, slipAt: number, glow: boolean?,
}
local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end
local list: { Kind } = {
	{ id = "mochi", name = "모찌 말랑이", zone = 1, income = 1, weight = 60, color = rgb(255, 250, 240), tip = rgb(255, 214, 224), scale = 1, stiffness = 130, damping = 5, slipAt = 2.7 },
	{ id = "dumpling", name = "만두 말랑이", zone = 1, income = 2, weight = 30, color = rgb(255, 233, 214), tip = rgb(243, 181, 146), scale = 1, stiffness = 110, damping = 5, slipAt = 2.7 },
	{ id = "pudding", name = "푸딩 말랑이", zone = 1, income = 4, weight = 10, color = rgb(255, 214, 90), tip = rgb(166, 93, 40), scale = 1.1, stiffness = 200, damping = 2.5, slipAt = 2.6 },
	{ id = "butter", name = "버터 말랑이", zone = 2, income = 7, weight = 60, color = rgb(255, 228, 92), tip = rgb(255, 245, 180), scale = 1.1, stiffness = 45, damping = 8, slipAt = 2.8 },
	{ id = "jelly", name = "젤리 말랑이", zone = 2, income = 11, weight = 30, color = rgb(255, 90, 150), tip = rgb(255, 160, 200), scale = 1.1, stiffness = 240, damping = 2.5, slipAt = 2.6 },
	{ id = "slime", name = "슬라임 말랑이", zone = 2, income = 18, weight = 10, color = rgb(140, 220, 90), tip = rgb(70, 170, 70), scale = 1.15, stiffness = 60, damping = 4, slipAt = 3.1 },
	{ id = "cotton", name = "솜사탕 말랑이", zone = 3, income = 30, weight = 60, color = rgb(255, 190, 225), tip = rgb(170, 215, 255), scale = 1.25, stiffness = 90, damping = 6, slipAt = 2.6 },
	{ id = "ice", name = "얼음 말랑이", zone = 3, income = 48, weight = 30, color = rgb(190, 240, 255), tip = rgb(90, 180, 240), scale = 1.2, stiffness = 260, damping = 6, slipAt = 2.4 },
	{ id = "shaved", name = "빙수 말랑이", zone = 3, income = 80, weight = 10, color = rgb(245, 250, 255), tip = rgb(200, 40, 70), scale = 1.3, stiffness = 120, damping = 4, slipAt = 2.6 },
	{ id = "star", name = "별빛 말랑이", zone = 4, income = 130, weight = 60, color = rgb(255, 240, 120), tip = rgb(255, 170, 60), scale = 1.3, stiffness = 170, damping = 3, slipAt = 2.6, glow = true },
	{ id = "galaxy", name = "우주 말랑이", zone = 4, income = 210, weight = 30, color = rgb(80, 60, 170), tip = rgb(230, 90, 210), scale = 1.4, stiffness = 80, damping = 4, slipAt = 2.6 },
	{ id = "king", name = "왕 말랑이", zone = 4, income = 400, weight = 10, color = rgb(255, 120, 90), tip = rgb(255, 215, 70), scale = 1.6, stiffness = 100, damping = 3.5, slipAt = 2.5 },
}
local byId: { [string]: Kind } = {}
for _, kind in list do byId[kind.id] = kind end

local Catalog = { list = list, byId = byId }
Catalog.monsters = {
	{ name = "졸린 두더지", speed = 16, color = rgb(150, 105, 80) },
	{ name = "초코 곰", speed = 24, color = rgb(95, 60, 45) },
	{ name = "눈덩이 예티", speed = 30, color = rgb(215, 235, 250) },
	{ name = "별먹는 용", speed = 37, color = rgb(120, 70, 190) },
}
function Catalog.rarity(kind: Kind): (string, Color3, string)
	if kind.weight >= 60 then return "일반", rgb(200, 230, 200), "#C8E6C8" end
	if kind.weight >= 30 then return "희귀", rgb(110, 190, 255), "#6EBEFF" end
	return "전설", rgb(255, 190, 60), "#FFBE3C"
end
-- roll은 0 이상 1 미만의 난수
function Catalog.pick(zone: number, roll: number, luck: number?): Kind
	roll = roll ^ (1 / (luck or 1)) -- 행운이 클수록 희귀한 쪽으로 치우칩니다
	local total, last = 0, list[1]
	for _, kind in list do if kind.zone == zone then total += kind.weight end end
	local left = roll * total
	for _, kind in list do
		if kind.zone == zone then
			last = kind
			left -= kind.weight
			if left < 0 then return kind end
		end
	end
	return last
end
return Catalog
