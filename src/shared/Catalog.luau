--!strict
-- 말랑이 목록. 줄을 추가하면 새 말랑이가 생깁니다. (진열대 자리는 순서대로, 지금은 60칸)
-- income: 초당 수입, rarity: 등급(1~5), slipAt: 놓치는 배율
export type Kind = {
	id: string, name: string, zone: number, rarity: number, income: number,
	shape: string, deco: string, color: Color3, tip: Color3, scale: number, stiffness: number, damping: number, slipAt: number, glow: boolean?,
	desc: string, home: string, study: string,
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
local ZONE_HOME = { "1구역 · 베이커리 마을", "2구역 · 과일 정원", "3구역 · 동물 협곡", "4구역 · 별빛 동굴" }
local function add(zone: number, rarity: number, id: string, name: string, shape: string, deco: string, color: Color3, tip: Color3, feel: string, desc: string?, study: string?)
	local key = zone .. "-" .. rarity
	tier[key] = (tier[key] or 0) + 1
	local f = (FEEL :: any)[feel]
	table.insert(list, {
		id = id, name = name, zone = zone, rarity = rarity, shape = shape, deco = deco, color = color, tip = tip,
		income = math.max(1, math.floor(BASE[zone] * TIMES[rarity] * (1 + 0.08 * (tier[key] - 1)) + 0.5)),
		scale = SCALE[zone] * (1 + 0.05 * (rarity - 1)), stiffness = f[1], damping = f[2], slipAt = f[3], glow = rarity == 5 and zone == 4,
		desc = desc or (name .. "입니다. 양끝을 잡고 쭈욱 늘려서 옮겨요."),
		home = ZONE_HOME[zone],
		study = study or "늘릴수록 빨라지지만, 한계를 넘으면 놓쳐요.",
	})
end
-- 한 줄이 말랑이 하나입니다. 구역 안에서는 등급이 낮은 것부터 적습니다.
-- add(구역, 등급, id, 이름, 모양, 장식, 몸 색, 포인트 색, 느낌)
-- 모양: bun ball cube stick egg ring   장식: Looks.luau의 DECO 이름을 띄어쓰기로 나열

-- 1구역(월드1): 베이커리 마을 — 문구점·빵집에서 흔히 보는 말랑이 (15종)
-- add(구역, 등급, id, 이름, 모양, 장식, 몸 색, 포인트 색, 느낌, 사전 설명, 공부 포인트)
add(1, 1, "mochi", "모찌 말랑이", "bun", "dots", rgb(255, 250, 240), rgb(255, 190, 205), "basic", "하얀 찹쌀떡 모양. 누르면 천천히 원래대로 돌아와요.", "찹쌀떡은 찹쌀가루를 쪄서 만든 떡이에요.")
add(1, 1, "steambun", "찐빵 말랑이", "bun", "swirl", rgb(250, 240, 225), rgb(225, 200, 170), "slow", "김이 모락모락 나는 찐빵 모양이에요.", "찐빵은 반죽을 쪄서 부풀린 빵이에요.")
add(1, 1, "dumpling", "만두 말랑이", "bun", "fold", rgb(255, 233, 214), rgb(243, 181, 146), "basic", "주름이 예쁜 만두 모양이에요.", "만두피의 주름은 속이 새지 않게 오므린 자국이에요.")
add(1, 1, "bread", "식빵 말랑이", "loaf", "crust", rgb(250, 224, 178), rgb(185, 118, 62), "slow", "네모난 식빵 한 덩이 모양이에요.", "식빵은 틀에 넣어 구워 네모난 모양이 돼요.")
add(1, 1, "croissant", "크로와상 말랑이", "bun", "stripes", rgb(232, 168, 92), rgb(190, 112, 48), "basic", "겹겹이 말린 크로와상 모양이에요.", "크로와상은 반죽과 버터를 여러 겹 접어 구워요.")
add(1, 2, "donut", "딸기 도넛 말랑이", "ring", "icing sprinkles", rgb(250, 190, 150), rgb(255, 130, 175), "bouncy", "분홍 아이싱에 알록달록 스프링클이 뿌려졌어요.", "도넛의 구멍은 속까지 골고루 익히려고 뚫어요.")
add(1, 2, "cake", "딸기 케이크 말랑이", "cube", "cream berry icing", rgb(255, 232, 238), rgb(255, 120, 155), "wobbly", "생크림과 딸기가 올라간 케이크 한 조각이에요.", "케이크는 층층이 쌓은 스펀지와 크림으로 만들어요.")
add(1, 2, "egg", "반숙란 말랑이", "egg", "yolk", rgb(250, 246, 238), rgb(255, 170, 40), "wobbly", "노른자가 반짝이는 반숙 달걀 모양이에요.", "반숙은 노른자가 완전히 굳지 않은 상태예요.")
add(1, 2, "paw", "고양이 발바닥 말랑이", "paw", "pawpads", rgb(255, 240, 235), rgb(255, 150, 175), "stretchy", "분홍 젤리 발바닥이 콕콕 찍혀 있어요.", "고양이 발바닥 젤리는 걸을 때 충격을 줄여줘요.")
add(1, 3, "icecream", "아이스크림 말랑이", "egg", "scoop sprinkles", rgb(255, 205, 225), rgb(205, 140, 80), "bouncy", "콘 위에 동그란 아이스크림이 얹혔어요.", "아이스크림은 얼리면서 저어 공기를 넣어 부드럽게 만들어요.")
add(1, 3, "cheesecake", "치즈케이크 말랑이", "stick", "cream berry", rgb(250, 220, 140), rgb(200, 145, 85), "slow", "꾸덕한 치즈케이크 한 조각이에요.", "치즈케이크는 크림치즈가 주재료예요.")
add(1, 3, "pudding", "푸딩 말랑이", "bun", "cap cherry", rgb(255, 214, 90), rgb(166, 93, 40), "wobbly", "캐러멜 소스가 흘러내리는 푸딩이에요.", "푸딩은 달걀과 우유를 굳혀 만든 디저트예요.")
add(1, 4, "jellybear", "젤리곰 말랑이", "bun", "roundears snout sparkle", rgb(255, 105, 150), rgb(255, 190, 210), "stretchy", "반투명한 젤리곰 모양이에요. 길게 늘어나요.", "젤리는 젤라틴이 굳어서 탱글한 식감이 나요.")
add(1, 4, "macaron", "마카롱 말랑이", "bun", "filling sprinkles", rgb(190, 225, 255), rgb(255, 170, 205), "firm", "파스텔 마카롱 두 장 사이에 크림이 끼었어요.", "마카롱 꼬끄는 아몬드가루와 머랭으로 만들어요.")
add(1, 5, "golddumpling", "황금 만두 말랑이", "bun", "fold crown sparkle", rgb(255, 205, 60), rgb(255, 240, 170), "basic", "베이커리 마을의 보물. 왕관을 쓴 황금 만두예요.", "황금은 녹슬지 않아 보물로 쓰여 왔어요.")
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
-- 몬스터: 구역마다 3종. pattern은 행동 방식입니다.
-- chase=곧장 추격, zigzag=지그재그, dash=주기적으로 돌진, guard=느리지만 닿는 범위 넓음, ambush=빨리 깨어남
Catalog.monstersByZone = {
	{
		{ name = "졸린 두더지", speed = 16, color = rgb(150, 105, 80), tip = rgb(255, 205, 170), pattern = "chase", size = 1, reach = 6, wake = 0.8, deco = "roundears" },
		{ name = "크림 도둑 고양이", speed = 19, color = rgb(255, 175, 90), tip = rgb(255, 240, 220), pattern = "zigzag", size = 0.9, reach = 5.5, wake = 0.6, deco = "pointears whiskers" },
		{ name = "빵집 경비견", speed = 15, color = rgb(190, 140, 95), tip = rgb(120, 80, 50), pattern = "guard", size = 1.15, reach = 8, wake = 1, deco = "floppyears snout" },
	},
	{
		{ name = "초코 곰", speed = 24, color = rgb(95, 60, 45), tip = rgb(215, 170, 120), pattern = "chase", size = 1.1, reach = 6.5, wake = 0.8, deco = "roundears snout" },
		{ name = "벌침 꿀벌", speed = 27, color = rgb(255, 205, 60), tip = rgb(60, 50, 40), pattern = "dash", size = 0.8, reach = 5, wake = 0.5, deco = "stripes" },
		{ name = "수박 거북", speed = 20, color = rgb(85, 170, 95), tip = rgb(35, 100, 50), pattern = "guard", size = 1.25, reach = 8.5, wake = 1.1, deco = "stripes" },
	},
	{
		{ name = "눈덩이 예티", speed = 30, color = rgb(215, 235, 250), tip = rgb(150, 195, 230), pattern = "chase", size = 1.2, reach = 7, wake = 0.8, deco = "bigears" },
		{ name = "얼음 여우", speed = 33, color = rgb(170, 220, 250), tip = rgb(255, 255, 255), pattern = "zigzag", size = 0.95, reach = 6, wake = 0.55, deco = "pointears belly" },
		{ name = "펭귄 대장", speed = 28, color = rgb(60, 75, 115), tip = rgb(245, 165, 45), pattern = "dash", size = 1.05, reach = 6.5, wake = 0.7, deco = "beak belly" },
	},
	{
		{ name = "별먹는 용", speed = 37, color = rgb(120, 70, 190), tip = rgb(230, 150, 255), pattern = "dash", size = 1.3, reach = 7.5, wake = 0.7, deco = "horn sparkle" },
		{ name = "달빛 늑대", speed = 39, color = rgb(90, 95, 140), tip = rgb(220, 225, 255), pattern = "ambush", size = 1.05, reach = 6.5, wake = 0.3, deco = "pointears whiskers" },
		{ name = "우주 해파리", speed = 34, color = rgb(255, 140, 210), tip = rgb(160, 230, 255), pattern = "zigzag", size = 1.15, reach = 8, wake = 0.9, deco = "sparkle cluster" },
	},
}
-- 예전 코드 호환용: 구역 대표 몬스터
Catalog.monsters = { Catalog.monstersByZone[1][1], Catalog.monstersByZone[2][1], Catalog.monstersByZone[3][1], Catalog.monstersByZone[4][1] }
-- 캐릭터 스킨: AI 동료와 손님 모습. hat은 Looks.actor가 그리는 장식 이름입니다.
Catalog.characters = {
	{ name = "베이커리 모자", color = rgb(255, 150, 170), hat = "chef", accent = rgb(255, 255, 255) },
	{ name = "딸기 리본", color = rgb(255, 110, 145), hat = "bow", accent = rgb(255, 220, 235) },
	{ name = "민트 캡", color = rgb(110, 220, 180), hat = "cap", accent = rgb(40, 150, 110) },
	{ name = "하늘 후드", color = rgb(100, 180, 250), hat = "hood", accent = rgb(210, 240, 255) },
	{ name = "레몬 선글라스", color = rgb(255, 215, 80), hat = "glasses", accent = rgb(60, 50, 40) },
	{ name = "포도 베레모", color = rgb(165, 120, 230), hat = "beret", accent = rgb(255, 200, 240) },
	{ name = "복숭아 귀마개", color = rgb(255, 185, 150), hat = "earmuff", accent = rgb(255, 240, 230) },
	{ name = "초코 스카프", color = rgb(170, 115, 75), hat = "scarf", accent = rgb(255, 230, 190) },
	{ name = "소다 머리띠", color = rgb(90, 210, 235), hat = "headband", accent = rgb(255, 255, 255) },
	{ name = "멜론 모자", color = rgb(150, 220, 130), hat = "cap", accent = rgb(255, 250, 200) },
	{ name = "체리 쌍둥이 리본", color = rgb(235, 80, 105), hat = "bow", accent = rgb(255, 255, 255) },
	{ name = "별빛 왕관", color = rgb(120, 110, 220), hat = "crown", accent = rgb(255, 220, 90) },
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
