--!strict
-- 말랑이 목록. 줄을 추가하면 새 말랑이가 생깁니다. (진열대 자리는 순서대로, 지금은 60칸)
-- income: 초당 수입, rarity: 등급(1~5), slipAt: 놓치는 배율
export type Kind = {
	id: string, name: string, zone: number, rarity: number, income: number,
	shape: string, deco: string, color: Color3, tip: Color3, scale: number, stiffness: number, damping: number, slipAt: number, glow: boolean?,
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
-- 당기는 느낌: 탄력, 출렁임이 멈추는 빠르기, 놓치는 배율
local FEEL = {
	basic = { 130, 5, 2.7 }, -- 기본
	bouncy = { 230, 2.5, 2.6 }, -- 통통 튐
	slow = { 50, 7.5, 2.8 }, -- 천천히 늘고 돌아옴
	stretchy = { 65, 4.5, 3.1 }, -- 아주 길게 늘어남
	firm = { 260, 6, 2.4 }, -- 단단하고 잘 놓침
	wobbly = { 110, 3, 2.6 }, -- 오래 출렁거림
}
local BASE = { 1, 7, 30, 130 } -- 구역별 기본 수입
local TIMES = { 1, 2, 4, 8, 20 } -- 등급별 수입 배수
local SCALE = { 1, 1.1, 1.2, 1.35 }
local list: { Kind } = {}
local tier: { [string]: number } = {} -- 같은 구역, 같은 등급의 말랑이 수
local function add(zone: number, rarity: number, id: string, name: string, shape: string, deco: string, color: Color3, tip: Color3, feel: string)
	local key = zone .. "-" .. rarity
	tier[key] = (tier[key] or 0) + 1
	local f = (FEEL :: any)[feel]
	table.insert(list, {
		id = id, name = name, zone = zone, rarity = rarity, shape = shape, deco = deco, color = color, tip = tip,
		income = math.max(1, math.floor(BASE[zone] * TIMES[rarity] * (1 + 0.08 * (tier[key] - 1)) + 0.5)),
		scale = SCALE[zone] * (1 + 0.05 * (rarity - 1)), stiffness = f[1], damping = f[2], slipAt = f[3], glow = rarity == 5 and zone == 4,
	})
end
-- 한 줄이 말랑이 하나입니다. 구역 안에서는 등급이 낮은 것부터 적습니다.
-- add(구역, 등급, id, 이름, 모양, 장식, 몸 색, 포인트 색, 느낌)
-- 모양: bun ball cube stick egg ring   장식: Looks.luau의 DECO 이름을 띄어쓰기로 나열

-- 1구역: 가게에서 파는 말랑이 장난감 (15종)
add(1, 1, "mochi", "모찌 말랑이", "bun", "", rgb(255, 250, 240), rgb(255, 214, 224), "basic")
add(1, 1, "steambun", "찐빵 말랑이", "bun", "swirl", rgb(250, 240, 225), rgb(225, 200, 170), "slow")
add(1, 1, "dumpling", "만두 말랑이", "bun", "fold", rgb(255, 233, 214), rgb(243, 181, 146), "basic")
add(1, 1, "tofu", "두부 말랑이", "cube", "", rgb(248, 244, 232), rgb(225, 218, 200), "wobbly")
add(1, 1, "waterball", "물풍선 말랑이", "ball", "stem", rgb(110, 185, 240), rgb(60, 130, 210), "bouncy")
add(1, 2, "butter", "버터 말랑이", "stick", "", rgb(255, 228, 92), rgb(255, 245, 180), "slow")
add(1, 2, "bread", "식빵 말랑이", "cube", "crust", rgb(245, 215, 165), rgb(180, 115, 60), "slow")
add(1, 2, "egg", "반숙란 말랑이", "egg", "yolk", rgb(250, 246, 238), rgb(255, 170, 40), "wobbly")
add(1, 2, "donut", "도넛 말랑이", "ring", "seeds", rgb(250, 160, 190), rgb(255, 240, 200), "bouncy")
add(1, 3, "icecube", "얼음 큐브 말랑이", "cube", "sparkle", rgb(180, 228, 250), rgb(255, 255, 255), "firm")
add(1, 3, "cheesecake", "치즈케이크 말랑이", "stick", "cream berry", rgb(250, 220, 140), rgb(200, 145, 85), "slow")
add(1, 3, "pudding", "푸딩 말랑이", "bun", "cap", rgb(255, 214, 90), rgb(166, 93, 40), "wobbly")
add(1, 4, "grapeball", "포도알 볼 말랑이", "ball", "cluster", rgb(150, 90, 210), rgb(190, 140, 240), "bouncy")
add(1, 4, "glitter", "반짝이 젤리 말랑이", "cube", "sparkle seeds", rgb(255, 110, 180), rgb(255, 230, 120), "stretchy")
add(1, 5, "golddumpling", "황금 만두 말랑이", "bun", "fold crown", rgb(255, 205, 60), rgb(255, 240, 170), "basic")
-- 2구역: 한정판 과일 모찌 (20종)
add(2, 1, "strawberry", "딸기 모찌", "egg", "leaf seeds", rgb(240, 85, 100), rgb(255, 225, 150), "basic")
add(2, 1, "tangerine", "귤 모찌", "ball", "leaf", rgb(255, 155, 50), rgb(255, 200, 120), "bouncy")
add(2, 1, "apple", "사과 모찌", "ball", "stem leaf", rgb(225, 60, 60), rgb(255, 200, 170), "firm")
add(2, 1, "banana", "바나나 모찌", "stick", "stem", rgb(255, 225, 90), rgb(150, 110, 50), "slow")
add(2, 1, "lemon", "레몬 모찌", "bun", "leaf", rgb(255, 238, 100), rgb(255, 250, 190), "bouncy")
add(2, 1, "peach", "복숭아 모찌", "ball", "leaf blush", rgb(255, 190, 165), rgb(250, 120, 130), "wobbly")
add(2, 1, "pear", "배 모찌", "egg", "stem", rgb(230, 205, 130), rgb(205, 170, 90), "basic")
add(2, 2, "blueberry", "블루베리 모찌", "ball", "crown", rgb(80, 95, 190), rgb(120, 140, 225), "bouncy")
add(2, 2, "kiwi", "키위 모찌", "bun", "seeds", rgb(150, 200, 75), rgb(50, 45, 30), "basic")
add(2, 2, "watermelon", "수박 모찌", "ball", "stripes stem", rgb(75, 165, 80), rgb(30, 95, 45), "firm")
add(2, 2, "melon", "멜론 모찌", "ball", "stem stripes", rgb(165, 215, 140), rgb(215, 240, 195), "slow")
add(2, 2, "cherry", "체리 모찌", "ball", "stem leaf sparkle", rgb(190, 25, 55), rgb(255, 160, 170), "bouncy")
add(2, 3, "mango", "망고 모찌", "egg", "leaf blush", rgb(255, 180, 45), rgb(235, 95, 60), "stretchy")
add(2, 3, "pineapple", "파인애플 모찌", "egg", "spiky seeds", rgb(245, 195, 60), rgb(175, 115, 30), "firm")
add(2, 3, "shinemuscat", "샤인머스캣 모찌", "ball", "cluster leaf", rgb(170, 215, 90), rgb(205, 235, 140), "bouncy")
add(2, 3, "plum", "자두 모찌", "ball", "stem blush", rgb(140, 45, 95), rgb(225, 95, 120), "wobbly")
add(2, 4, "dragonfruit", "용과 모찌", "egg", "spiky seeds", rgb(235, 65, 140), rgb(110, 205, 95), "stretchy")
add(2, 4, "fig", "무화과 모찌", "egg", "stem stripes", rgb(110, 60, 110), rgb(190, 110, 140), "slow")
add(2, 4, "creamstrawberry", "생크림 딸기 모찌", "bun", "cream berry", rgb(255, 215, 220), rgb(240, 85, 100), "wobbly")
add(2, 5, "rainbowfruit", "무지개 과일 모찌", "ball", "cluster crown sparkle", rgb(255, 130, 150), rgb(110, 210, 240), "stretchy")
-- 3구역: 동물 말랑이 (20종)
add(3, 1, "rabbit", "토끼 말랑이", "bun", "longears", rgb(250, 245, 245), rgb(255, 175, 195), "bouncy")
add(3, 1, "cat", "고양이 말랑이", "bun", "pointears whiskers", rgb(255, 200, 130), rgb(225, 145, 70), "stretchy")
add(3, 1, "dog", "강아지 말랑이", "bun", "floppyears snout", rgb(215, 170, 120), rgb(130, 85, 50), "basic")
add(3, 1, "chick", "병아리 말랑이", "ball", "beak tuft", rgb(255, 225, 95), rgb(245, 150, 40), "bouncy")
add(3, 1, "hamster", "햄스터 말랑이", "bun", "roundears", rgb(245, 205, 155), rgb(255, 250, 240), "wobbly")
add(3, 1, "pig", "돼지 말랑이", "bun", "pointears snout", rgb(255, 175, 190), rgb(240, 125, 150), "slow")
add(3, 1, "duck", "오리 말랑이", "ball", "beak", rgb(250, 248, 240), rgb(245, 165, 45), "basic")
add(3, 2, "bear", "곰 말랑이", "bun", "roundears snout", rgb(150, 100, 65), rgb(215, 170, 120), "slow")
add(3, 2, "penguin", "펭귄 말랑이", "egg", "beak belly", rgb(60, 70, 100), rgb(245, 165, 45), "firm")
add(3, 2, "frog", "개구리 말랑이", "bun", "frogeyes", rgb(120, 200, 95), rgb(205, 240, 150), "bouncy")
add(3, 2, "sheep", "양 말랑이", "ball", "cluster floppyears", rgb(248, 244, 235), rgb(255, 252, 245), "wobbly")
add(3, 2, "seal", "물범 말랑이", "bun", "whiskers belly", rgb(200, 210, 220), rgb(120, 135, 150), "slow")
add(3, 3, "panda", "판다 말랑이", "bun", "roundears patches", rgb(250, 250, 250), rgb(45, 45, 55), "basic")
add(3, 3, "fox", "여우 말랑이", "bun", "pointears belly", rgb(240, 130, 55), rgb(70, 45, 40), "stretchy")
add(3, 3, "otter", "수달 말랑이", "egg", "roundears whiskers belly", rgb(140, 100, 75), rgb(95, 65, 50), "stretchy")
add(3, 3, "koala", "코알라 말랑이", "bun", "bigears nose", rgb(165, 175, 190), rgb(225, 215, 225), "slow")
add(3, 4, "redpanda", "레서판다 말랑이", "bun", "roundears belly stripes", rgb(200, 90, 50), rgb(85, 40, 35), "wobbly")
add(3, 4, "whitetiger", "백호 말랑이", "bun", "pointears stripes whiskers", rgb(245, 248, 252), rgb(60, 65, 85), "firm")
add(3, 4, "whale", "고래 말랑이", "bun", "belly spout", rgb(70, 130, 205), rgb(170, 220, 250), "stretchy")
add(3, 5, "unicorn", "유니콘 말랑이", "bun", "horn pointears mane sparkle", rgb(252, 244, 252), rgb(200, 150, 245), "wobbly")
-- 4구역: 아직 주제를 정하지 않아 임시로 둔 말랑이 (5종)
add(4, 1, "star", "별빛 말랑이", "bun", "sparkle", rgb(255, 240, 120), rgb(255, 170, 60), "bouncy")
add(4, 2, "moon", "달님 말랑이", "ball", "", rgb(235, 230, 205), rgb(150, 150, 175), "slow")
add(4, 3, "comet", "혜성 말랑이", "egg", "sparkle", rgb(90, 170, 255), rgb(235, 245, 255), "firm")
add(4, 4, "galaxy", "우주 말랑이", "ball", "sparkle stripes", rgb(80, 60, 170), rgb(230, 90, 210), "stretchy")
add(4, 5, "king", "왕 말랑이", "bun", "crown sparkle", rgb(255, 120, 90), rgb(255, 215, 70), "wobbly")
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
	-- 등급 확률은 그대로 두고, 같은 등급끼리는 똑같이 나눕니다
	local function chance(kind: Kind): number return rarities[kind.rarity].weight / tier[zone .. "-" .. kind.rarity] end
	local total, last = 0, list[1]
	for _, kind in list do if kind.zone == zone then total += chance(kind) end end
	local left = roll * total
	for _, kind in list do -- 목록은 등급이 낮은 것부터 적혀 있어야 합니다
		if kind.zone == zone then
			last = kind
			left -= chance(kind)
			if left < 0 then return kind end
		end
	end
	return last
end
return Catalog
