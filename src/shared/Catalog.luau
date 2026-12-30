--!strict
-- 말랑이 목록. 줄을 추가하면 새 말랑이가 생깁니다. (진열대 자리는 순서대로, 지금은 20칸)
-- income: 초당 수입, rarity: 등급(1~5), slipAt: 놓치는 배율
export type Kind = {
	id: string, name: string, zone: number, rarity: number, income: number,
	color: Color3, tip: Color3, scale: number, stiffness: number, damping: number, slipAt: number, glow: boolean?,
}
export type Rarity = { name: string, english: string, color: Color3, hex: string, weight: number }
local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end
-- 등급: 이름과 박스 색. weight는 나올 확률(%)입니다.
local rarities: { Rarity } = {
	{ name = "일반", english = "Common", color = rgb(232, 232, 228), hex = "#E8E8E4", weight = 50 },
	{ name = "희귀", english = "Uncommon", color = rgb(150, 215, 80), hex = "#96D750", weight = 27 },
	{ name = "초희귀", english = "Rare", color = rgb(65, 135, 235), hex = "#4187EB", weight = 14 },
	{ name = "전설", english = "Legendary", color = rgb(155, 80, 220), hex = "#9B50DC", weight = 7 },
	{ name = "신화", english = "Mythic", color = rgb(250, 205, 50), hex = "#FACD32", weight = 2 },
}
local list: { Kind } = {
	{ id = "mochi", name = "모찌 말랑이", zone = 1, rarity = 1, income = 1, color = rgb(255, 250, 240), tip = rgb(255, 214, 224), scale = 1, stiffness = 130, damping = 5, slipAt = 2.7 },
	{ id = "dumpling", name = "만두 말랑이", zone = 1, rarity = 2, income = 2, color = rgb(255, 233, 214), tip = rgb(243, 181, 146), scale = 1, stiffness = 110, damping = 5, slipAt = 2.7 },
	{ id = "bread", name = "식빵 말랑이", zone = 1, rarity = 3, income = 4, color = rgb(240, 205, 150), tip = rgb(180, 115, 60), scale = 1.05, stiffness = 60, damping = 8, slipAt = 2.8 },
	{ id = "pudding", name = "푸딩 말랑이", zone = 1, rarity = 4, income = 8, color = rgb(255, 214, 90), tip = rgb(166, 93, 40), scale = 1.1, stiffness = 200, damping = 2.5, slipAt = 2.6 },
	{ id = "goldmochi", name = "황금 모찌 말랑이", zone = 1, rarity = 5, income = 20, color = rgb(255, 205, 60), tip = rgb(255, 240, 170), scale = 1.2, stiffness = 130, damping = 3.5, slipAt = 2.6 },
	{ id = "butter", name = "버터 말랑이", zone = 2, rarity = 1, income = 7, color = rgb(255, 228, 92), tip = rgb(255, 245, 180), scale = 1.1, stiffness = 45, damping = 8, slipAt = 2.8 },
	{ id = "cheese", name = "치즈 말랑이", zone = 2, rarity = 2, income = 12, color = rgb(255, 180, 50), tip = rgb(255, 215, 120), scale = 1.1, stiffness = 55, damping = 6, slipAt = 3 },
	{ id = "jelly", name = "젤리 말랑이", zone = 2, rarity = 3, income = 20, color = rgb(255, 90, 150), tip = rgb(255, 160, 200), scale = 1.1, stiffness = 240, damping = 2.5, slipAt = 2.6 },
	{ id = "slime", name = "슬라임 말랑이", zone = 2, rarity = 4, income = 40, color = rgb(140, 220, 90), tip = rgb(70, 170, 70), scale = 1.15, stiffness = 60, damping = 4, slipAt = 3.1 },
	{ id = "honey", name = "꿀단지 말랑이", zone = 2, rarity = 5, income = 100, color = rgb(245, 160, 30), tip = rgb(150, 85, 30), scale = 1.25, stiffness = 45, damping = 7, slipAt = 2.6 },
	{ id = "cotton", name = "솜사탕 말랑이", zone = 3, rarity = 1, income = 30, color = rgb(255, 190, 225), tip = rgb(170, 215, 255), scale = 1.25, stiffness = 90, damping = 6, slipAt = 2.6 },
	{ id = "shaved", name = "빙수 말랑이", zone = 3, rarity = 2, income = 50, color = rgb(245, 250, 255), tip = rgb(200, 40, 70), scale = 1.25, stiffness = 120, damping = 4, slipAt = 2.6 },
	{ id = "ice", name = "얼음 말랑이", zone = 3, rarity = 3, income = 90, color = rgb(190, 240, 255), tip = rgb(90, 180, 240), scale = 1.2, stiffness = 260, damping = 6, slipAt = 2.4 },
	{ id = "gelato", name = "젤라또 말랑이", zone = 3, rarity = 4, income = 180, color = rgb(170, 225, 190), tip = rgb(120, 75, 55), scale = 1.3, stiffness = 100, damping = 5, slipAt = 2.6 },
	{ id = "aurora", name = "오로라 말랑이", zone = 3, rarity = 5, income = 450, color = rgb(90, 230, 190), tip = rgb(170, 110, 240), scale = 1.35, stiffness = 90, damping = 3, slipAt = 2.6, glow = true },
	{ id = "star", name = "별빛 말랑이", zone = 4, rarity = 1, income = 130, color = rgb(255, 240, 120), tip = rgb(255, 170, 60), scale = 1.3, stiffness = 170, damping = 3, slipAt = 2.6 },
	{ id = "moon", name = "달님 말랑이", zone = 4, rarity = 2, income = 210, color = rgb(235, 230, 205), tip = rgb(150, 150, 175), scale = 1.35, stiffness = 80, damping = 6, slipAt = 2.6 },
	{ id = "comet", name = "혜성 말랑이", zone = 4, rarity = 3, income = 400, color = rgb(90, 170, 255), tip = rgb(235, 245, 255), scale = 1.35, stiffness = 220, damping = 2.5, slipAt = 2.5 },
	{ id = "galaxy", name = "우주 말랑이", zone = 4, rarity = 4, income = 800, color = rgb(80, 60, 170), tip = rgb(230, 90, 210), scale = 1.4, stiffness = 80, damping = 4, slipAt = 2.6, glow = true },
	{ id = "king", name = "왕 말랑이", zone = 4, rarity = 5, income = 2000, color = rgb(255, 120, 90), tip = rgb(255, 215, 70), scale = 1.6, stiffness = 100, damping = 3.5, slipAt = 2.5 },
}
local byId: { [string]: Kind } = {}
for _, kind in list do byId[kind.id] = kind end

local Catalog = { list = list, byId = byId, rarities = rarities }
Catalog.monsters = {
	{ name = "졸린 두더지", speed = 16, color = rgb(150, 105, 80) },
	{ name = "초코 곰", speed = 24, color = rgb(95, 60, 45) },
	{ name = "눈덩이 예티", speed = 30, color = rgb(215, 235, 250) },
	{ name = "별먹는 용", speed = 37, color = rgb(120, 70, 190) },
}
function Catalog.rarity(kind: Kind): Rarity return rarities[kind.rarity] end
-- roll은 0 이상 1 미만의 난수
function Catalog.pick(zone: number, roll: number, luck: number?): Kind
	roll = roll ^ (1 / (luck or 1)) -- 행운이 클수록 희귀한 쪽으로 치우칩니다
	local total, last = 0, list[1]
	for _, kind in list do if kind.zone == zone then total += rarities[kind.rarity].weight end end
	local left = roll * total
	for _, kind in list do -- 목록은 등급이 낮은 것부터 적혀 있어야 합니다
		if kind.zone == zone then
			last = kind
			left -= rarities[kind.rarity].weight
			if left < 0 then return kind end
		end
	end
	return last
end
return Catalog
