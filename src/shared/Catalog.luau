--!strict
-- 말랑이 목록. 줄을 추가하면 새 말랑이가 생깁니다. (가게에는 수입이 높은 10개만 진열됩니다: Shop.luau의 arrange)
-- income: 초당 수입, rarity: 등급(1~5), slipAt: 놓치는 배율
export type Kind = {
	id: string, name: string, zone: number, rarity: number, income: number,
	shape: string, deco: string, color: Color3, tip: Color3, scale: number, stiffness: number, damping: number, slipAt: number, glow: boolean?,
	desc: string, home: string, study: string, mesh: string?,
}
export type Rarity = { name: string, english: string, color: Color3, hex: string, weight: number }
local function rgb(r: number, g: number, b: number): Color3 return Color3.fromRGB(r, g, b) end
-- 등급: 이름과 받침 링 색. weight는 나올 확률(%)입니다. 기준은 드라이브의 stretch_n_run_rarity_spawn_rates.md(6단계 표)이고,
-- 게임은 5단계라 표의 희귀 12와 영웅 5.5를 초희귀로 합쳤습니다. 안쪽 둥지는 행운(build_world.py의 luck 1, 1.5, 2)이 붙어 신화가 0.5%, 0.75%, 1%입니다.
local rarities: { Rarity } = {
	{ name = "일반", english = "Common", color = rgb(232, 232, 228), hex = "#E8E8E4", weight = 55 },
	{ name = "희귀", english = "Uncommon", color = rgb(149, 185, 110), hex = "#95B96E", weight = 25 },
	{ name = "초희귀", english = "Rare", color = rgb(118, 153, 202), hex = "#7699CA", weight = 17.5 },
	{ name = "전설", english = "Legendary", color = rgb(153, 112, 188), hex = "#9970BC", weight = 2 },
	{ name = "신화", english = "Mythic", color = rgb(210, 188, 111), hex = "#D2BC6F", weight = 0.5 },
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
-- 2~4구역 사전 설명·공부 포인트 (1구역은 add 줄에 직접 적음)
local INFO: { [string]: { string } } = {
	strawberry = { "빨간 딸기 모양 모찌예요.", "딸기 씨처럼 보이는 점은 실제로는 열매예요." },
	tangerine = { "동그란 귤 모양 모찌예요.", "귤 껍질에는 향기 나는 기름 주머니가 있어요." },
	apple = { "윤기 나는 사과 모양 모찌예요.", "사과는 장미과에 속하는 과일이에요." },
	banana = { "휘어진 바나나 모양 모찌예요.", "바나나는 나무가 아니라 풀에서 자라요." },
	lemon = { "상큼한 레몬 모양 모찌예요.", "레몬의 신맛은 구연산 때문이에요." },
	peach = { "볼터치한 복숭아 모양 모찌예요.", "복숭아 껍질의 솜털은 벌레를 막아줘요." },
	pear = { "배 모양 모찌예요.", "배는 사과와 같은 장미과 과일이에요." },
	blueberry = { "보랏빛 블루베리 모양 모찌예요.", "블루베리의 파란빛은 안토시아닌 색소예요." },
	kiwi = { "단면이 보이는 키위 모양 모찌예요.", "키위 씨는 작고 검은 점처럼 보여요." },
	watermelon = { "속살이 보이는 수박 모양 모찌예요.", "수박은 무게의 대부분이 물이에요." },
	melon = { "그물 무늬 멜론 모양 모찌예요.", "멜론 껍질의 그물은 자라면서 생긴 자국이에요." },
	cherry = { "쌍둥이 체리 모양 모찌예요.", "체리는 한 꼭지에 두 개가 달릴 때가 많아요." },
	mango = { "달콤한 망고 모양 모찌예요.", "망고는 익을수록 향이 진해져요." },
	pineapple = { "사선 격자 파인애플 모양 모찌예요.", "파인애플은 여러 열매가 합쳐진 과일이에요." },
	shinemuscat = { "알알이 모인 샤인머스캣 모양 모찌예요.", "포도는 덩굴에서 송이로 자라요." },
	plum = { "보랏빛 자두 모양 모찌예요.", "자두 껍질의 하얀 가루는 천연 왁스예요." },
	dragonfruit = { "하얀 속살 용과 모양 모찌예요.", "용과는 선인장의 열매예요." },
	fig = { "속이 보이는 무화과 모양 모찌예요.", "무화과는 꽃이 열매 안에 숨어 있어요." },
	creamstrawberry = { "생크림과 딸기가 올라간 모찌예요.", "생크림은 우유 지방을 거품 낸 거예요." },
	rainbowfruit = { "무지개 띠를 두른 과일 모찌예요.", "무지개는 물방울에서 빛이 꺾여 생겨요." },
	rabbit = { "긴 귀 토끼 모양 말랑이예요.", "토끼 귀는 소리를 모으고 열도 식혀요." },
	cat = { "수염 난 고양이 모양 말랑이예요.", "고양이 수염은 좁은 곳을 지날 때 길이를 재줘요." },
	dog = { "처진 귀 강아지 모양 말랑이예요.", "강아지는 사람보다 냄새를 훨씬 잘 맡아요." },
	chick = { "노란 병아리 모양 말랑이예요.", "병아리는 태어나자마자 걸을 수 있어요." },
	hamster = { "볼주머니 햄스터 모양 말랑이예요.", "햄스터는 볼주머니에 먹이를 저장해요." },
	pig = { "분홍 돼지 모양 말랑이예요.", "돼지 코는 땅을 파는 데 쓰여요." },
	duck = { "하얀 오리 모양 말랑이예요.", "오리 깃털은 기름으로 코팅돼 물에 젖지 않아요." },
	bear = { "갈색 곰 모양 말랑이예요.", "곰은 겨울잠을 자며 에너지를 아껴요." },
	penguin = { "지느러미 펭귄 모양 말랑이예요.", "펭귄 날개는 헤엄치는 지느러미로 변했어요." },
	frog = { "눈이 튀어나온 개구리 모양 말랑이예요.", "개구리는 피부로도 숨을 쉬어요." },
	sheep = { "복슬복슬 양 모양 말랑이예요.", "양털은 계속 자라서 깎아줘야 해요." },
	seal = { "수염 난 물범 모양 말랑이예요.", "물범은 물속에서 오래 숨을 참을 수 있어요." },
	panda = { "눈가 무늬 판다 모양 말랑이예요.", "판다는 주로 대나무를 먹어요." },
	fox = { "흰 주둥이 여우 모양 말랑이예요.", "여우 꼬리는 균형과 보온에 쓰여요." },
	otter = { "조개를 든 수달 모양 말랑이예요.", "수달은 돌로 조개를 깨 먹어요." },
	koala = { "큰 귀 코알라 모양 말랑이예요.", "코알라는 하루 대부분을 자며 보내요." },
	redpanda = { "줄무늬 꼬리 레서판다 모양 말랑이예요.", "레서판다는 나무를 잘 타요." },
	whitetiger = { "이마 무늬 백호 모양 말랑이예요.", "호랑이 줄무늬는 피부에도 있어요." },
	whale = { "물줄기 뿜는 고래 모양 말랑이예요.", "고래는 물고기가 아니라 포유류예요." },
	unicorn = { "뿔과 갈기 유니콘 모양 말랑이예요.", "유니콘은 전설 속 동물이에요." },
	star = { "꼭짓점 다섯 개 별빛 말랑이예요.", "별은 스스로 빛을 내는 천체예요." },
	moon = { "초승달 모양 달님 말랑이예요.", "달 모양은 태양 빛을 받는 쪽만 보여서 변해요." },
	comet = { "꼬리 달린 혜성 모양 말랑이예요.", "혜성 꼬리는 태양 반대쪽으로 뻗어요." },
	galaxy = { "별 소용돌이 우주 모양 말랑이예요.", "우리 은하는 소용돌이 모양이에요." },
	king = { "왕관과 망토를 쓴 왕 말랑이예요.", "왕관은 지위를 나타내는 장식이에요." },
}
-- Blender 모델이 있는 말랑이: id = src/models의 이름. 여기 없으면 Looks.luau의 도형으로 그립니다
local MESH: { [string]: string } = {
	mochi = "SquishyCreamBun", steambun = "SquishyPretzel", dumpling = "SquishyStrawberry", bread = "SquishyMilkToast", croissant = "SquishyCroissant",
	donut = "SquishyBerryDonut", cake = "SquishyBerryWaffle", egg = "SquishyMelonBread", paw = "SquishyMacaron",
	icecream = "SquishyFishMacaron", cheesecake = "SquishyBerryCake", pudding = "SquishyPudding",
	jellybear = "SquishySoftServe", macaron = "SquishyRainbowCake", golddumpling = "SquishyButter",
}
local function add(zone: number, rarity: number, id: string, name: string, shape: string, deco: string, color: Color3, tip: Color3, feel: string, desc: string?, study: string?)
	local key = zone .. "-" .. rarity
	tier[key] = (tier[key] or 0) + 1
	local f = (FEEL :: any)[feel]
	table.insert(list, {
		id = id, name = name, zone = zone, rarity = rarity, shape = shape, deco = deco, color = color, tip = tip,
		income = math.max(1, math.floor(BASE[zone] * TIMES[rarity] * (1 + 0.08 * (tier[key] - 1)) + 0.5)),
		scale = SCALE[zone] * (1 + 0.05 * (rarity - 1)), stiffness = f[1], damping = f[2], slipAt = f[3], glow = rarity == 5 and zone == 4,
		desc = desc or (if INFO[id] then INFO[id][1] else name .. "입니다. 양끝을 잡고 쭈욱 늘려서 옮겨요."),
		home = ZONE_HOME[zone],
		mesh = MESH[id],
		study = study or (if INFO[id] then INFO[id][2] else "늘릴수록 빨라지지만, 한계를 넘으면 놓쳐요."),
	})
end
-- 한 줄이 말랑이 하나입니다. 구역 안에서는 등급이 낮은 것부터 적습니다.
-- add(구역, 등급, id, 이름, 모양, 장식, 몸 색, 포인트 색, 느낌)
-- 모양: bun ball cube stick egg ring loaf paw   장식: Looks.luau의 DECO 이름을 띄어쓰기로 나열

-- 1구역(월드1): 베이커리 마을 — 문구점·빵집에서 흔히 보는 말랑이 (15종)
-- add(구역, 등급, id, 이름, 모양, 장식, 몸 색, 포인트 색, 느낌, 사전 설명, 공부 포인트)
-- 2027-01-01에 Codex 모델 15종으로 모습과 이름을 바꿨습니다. 저장된 기록이 끊기지 않게 id는 예전 이름 그대로 둡니다(같은 등급끼리 바꿈)
add(1, 1, "mochi", "크림빵 말랑이", "bun", "cap", rgb(246, 214, 150), rgb(226, 150, 84), "basic", "속에 크림을 가득 채운 동그란 빵이에요.", "빵은 효모가 만든 가스 때문에 부풀어요.")
add(1, 1, "steambun", "프레첼 말랑이", "ring", "seeds", rgb(196, 118, 72), rgb(248, 240, 226), "slow", "매듭처럼 꼬인 쫀득한 프레첼이에요.", "프레첼의 진한 갈색은 굽기 전에 알칼리 물에 담가서 생겨요.")
add(1, 1, "dumpling", "딸기 말랑이", "egg", "leaf seeds", rgb(214, 92, 100), rgb(244, 214, 140), "basic", "잎 모자를 쓴 새빨간 딸기예요.", "딸기 겉의 씨처럼 보이는 것이 진짜 열매예요.")
add(1, 1, "bread", "우유 식빵 말랑이", "loaf", "crust", rgb(248, 230, 196), rgb(206, 134, 76), "slow", "뽀얀 속살이 보이는 도톰한 식빵이에요.", "식빵은 틀에 넣어 구워 네모난 모양이 돼요.")
add(1, 1, "croissant", "크루아상 말랑이", "bun", "segments", rgb(236, 178, 104), rgb(214, 140, 74), "basic", "겹겹이 말린 크루아상 모양이에요.", "크루아상은 반죽과 버터를 여러 겹 접어 구워요.")
add(1, 2, "donut", "딸기 도넛 말랑이", "ring", "icing sprinkles", rgb(232, 186, 120), rgb(232, 138, 160), "bouncy", "분홍 아이싱에 알록달록 스프링클이 뿌려졌어요.", "도넛의 구멍은 속까지 골고루 익히려고 뚫어요.")
add(1, 2, "cake", "딸기 와플 말랑이", "cube", "layers cream berry", rgb(240, 186, 108), rgb(224, 142, 74), "wobbly", "바삭한 와플 사이에 크림을 넣고 딸기를 올렸어요.", "와플의 네모난 홈은 겉을 더 바삭하게 해줘요.")
add(1, 2, "egg", "멜론빵 말랑이", "bun", "dots", rgb(246, 238, 196), rgb(164, 210, 164), "wobbly", "그물 무늬가 있는 동그란 멜론빵이에요.", "멜론빵은 빵 반죽 위에 쿠키 반죽을 덮어 구워요.")
add(1, 2, "paw", "핑크 마카롱 말랑이", "bun", "filling", rgb(232, 138, 156), rgb(250, 242, 232), "stretchy", "분홍 과자 두 장 사이에 크림이 끼었어요.", "마카롱은 아몬드가루와 달걀흰자 거품으로 만들어요.")
add(1, 3, "icecream", "마카롱 붕어빵 말랑이", "bun", "filling tailfin", rgb(232, 182, 106), rgb(232, 150, 170), "bouncy", "붕어빵 사이에 분홍 크림을 넣었어요.", "붕어빵은 물고기 모양 틀에 구워서 붙은 이름이에요.")
add(1, 3, "cheesecake", "딸기 생크림 케이크 말랑이", "cube", "layers cream berry", rgb(250, 242, 232), rgb(232, 150, 168), "slow", "생크림과 딸기가 올라간 케이크예요.", "케이크는 층층이 쌓은 스펀지와 크림으로 만들어요.")
add(1, 3, "pudding", "캐러멜 푸딩 말랑이", "bun", "cap cherry", rgb(246, 222, 146), rgb(138, 84, 60), "wobbly", "캐러멜 소스가 흘러내리는 푸딩이에요.", "푸딩은 달걀과 우유를 굳혀 만든 디저트예요.")
add(1, 4, "jellybear", "딸기 소프트아이스크림 말랑이", "egg", "scoop", rgb(240, 166, 186), rgb(226, 164, 92), "stretchy", "빙글빙글 올린 딸기 아이스크림이에요. 길게 늘어나요.", "아이스크림은 얼리면서 저어 공기를 넣어 부드럽게 만들어요.")
add(1, 4, "macaron", "레인보우 케이크 말랑이", "cube", "layers cream", rgb(246, 240, 232), rgb(172, 152, 214), "firm", "일곱 빛깔로 층층이 쌓은 케이크예요.", "무지개는 물방울에서 빛이 꺾여 생겨요.")
add(1, 5, "golddumpling", "버터 말랑이", "stick", "sparkle", rgb(246, 214, 106), rgb(250, 236, 170), "basic", "베이커리 마을의 보물. 반짝이는 노란 버터예요.", "버터는 우유의 지방을 모아 굳힌 거예요.")
-- 2구역: 한정판 과일 모찌 (20종)
add(2, 1, "strawberry", "딸기 모찌", "egg", "leaf seeds", rgb(211, 135, 142), rgb(231, 215, 174), "basic")
add(2, 1, "tangerine", "귤 모찌", "ball", "leaf", rgb(213, 164, 112), rgb(229, 204, 166), "bouncy")
add(2, 1, "apple", "사과 모찌", "ball", "stem leaf", rgb(194, 111, 111), rgb(236, 206, 189), "firm")
add(2, 1, "banana", "바나나 모찌", "stick", "stem", rgb(222, 208, 143), rgb(128, 106, 72), "slow")
add(2, 1, "lemon", "레몬 모찌", "bun", "leaf", rgb(225, 217, 151), rgb(240, 238, 205), "bouncy")
add(2, 1, "peach", "복숭아 모찌", "ball", "leaf blush", rgb(235, 199, 185), rgb(226, 165, 169), "wobbly")
add(2, 1, "pear", "배 모찌", "egg", "stem", rgb(208, 194, 152), rgb(179, 160, 116), "basic")
add(2, 2, "blueberry", "블루베리 모찌", "ball", "crown", rgb(105, 113, 165), rgb(144, 155, 201), "bouncy")
add(2, 2, "kiwi", "키위 모찌", "bun", "seeds", rgb(144, 172, 103), rgb(48, 44, 32), "basic")
add(2, 2, "watermelon", "수박 모찌", "ball", "stripes stem", rgb(95, 145, 98), rgb(38, 87, 49), "firm")
add(2, 2, "melon", "멜론 모찌", "ball", "stem stripes", rgb(171, 198, 157), rgb(216, 230, 205), "slow")
add(2, 2, "cherry", "체리 모찌", "ball", "stem leaf sparkle", rgb(167, 68, 86), rgb(234, 181, 187), "bouncy")
add(2, 3, "mango", "망고 모찌", "egg", "leaf blush", rgb(212, 175, 108), rgb(201, 132, 114), "stretchy")
add(2, 3, "pineapple", "파인애플 모찌", "egg", "spiky seeds", rgb(209, 184, 117), rgb(157, 120, 69), "firm")
add(2, 3, "shinemuscat", "샤인머스캣 모찌", "ball", "cluster leaf", rgb(162, 187, 118), rgb(206, 220, 176), "bouncy")
add(2, 3, "plum", "자두 모찌", "ball", "stem blush", rgb(119, 66, 94), rgb(196, 124, 138), "wobbly")
add(2, 4, "dragonfruit", "용과 모찌", "egg", "spiky seeds", rgb(202, 118, 155), rgb(128, 180, 120), "stretchy")
add(2, 4, "fig", "무화과 모찌", "egg", "stem stripes", rgb(99, 71, 99), rgb(172, 128, 144), "slow")
add(2, 4, "creamstrawberry", "생크림 딸기 모찌", "bun", "cream berry", rgb(246, 224, 227), rgb(211, 135, 142), "wobbly")
add(2, 5, "rainbowfruit", "무지개 과일 모찌", "ball", "cluster crown sparkle", rgb(227, 158, 169), rgb(154, 202, 216), "stretchy")
-- 3구역: 동물 말랑이 (20종)
add(3, 1, "rabbit", "토끼 말랑이", "bun", "longears", rgb(247, 243, 243), rgb(237, 193, 204), "bouncy")
add(3, 1, "cat", "고양이 말랑이", "bun", "pointears whiskers", rgb(227, 197, 158), rgb(196, 156, 119), "stretchy")
add(3, 1, "dog", "강아지 말랑이", "bun", "floppyears snout", rgb(194, 169, 141), rgb(112, 87, 68), "basic")
add(3, 1, "chick", "병아리 말랑이", "ball", "beak tuft", rgb(224, 209, 147), rgb(204, 156, 101), "bouncy")
add(3, 1, "hamster", "햄스터 말랑이", "bun", "roundears", rgb(225, 203, 175), rgb(250, 247, 239), "wobbly")
add(3, 1, "pig", "돼지 말랑이", "bun", "pointears snout", rgb(237, 193, 201), rgb(220, 166, 177), "slow")
add(3, 1, "duck", "오리 말랑이", "ball", "beak", rgb(248, 246, 242), rgb(205, 165, 105), "basic")
add(3, 2, "bear", "곰 말랑이", "bun", "roundears snout", rgb(131, 103, 84), rgb(194, 169, 141), "slow")
add(3, 2, "penguin", "펭귄 말랑이", "egg", "beak belly", rgb(69, 74, 91), rgb(205, 165, 105), "firm")
add(3, 2, "frog", "개구리 말랑이", "bun", "frogeyes", rgb(132, 176, 119), rgb(200, 220, 170), "bouncy")
add(3, 2, "sheep", "양 말랑이", "ball", "cluster", rgb(245, 243, 238), rgb(250, 247, 239), "wobbly")
add(3, 2, "seal", "물범 말랑이", "bun", "whiskers belly", rgb(204, 210, 216), rgb(127, 135, 143), "slow")
add(3, 3, "panda", "판다 말랑이", "bun", "roundears patches", rgb(250, 250, 250), rgb(45, 45, 55), "basic")
add(3, 3, "fox", "여우 말랑이", "bun", "pointears belly", rgb(204, 149, 112), rgb(66, 48, 44), "stretchy")
add(3, 3, "otter", "수달 말랑이", "egg", "roundears whiskers belly", rgb(125, 103, 90), rgb(85, 68, 60), "stretchy")
add(3, 3, "koala", "코알라 말랑이", "bun", "bigears nose", rgb(171, 176, 184), rgb(223, 217, 223), "slow")
add(3, 4, "redpanda", "레서판다 말랑이", "bun", "roundears belly stripes", rgb(166, 106, 84), rgb(79, 45, 41), "wobbly")
add(3, 4, "whitetiger", "백호 말랑이", "bun", "pointears stripes whiskers", rgb(242, 244, 248), rgb(66, 68, 79), "firm")
add(3, 4, "whale", "고래 말랑이", "bun", "belly spout tailfin", rgb(100, 133, 175), rgb(188, 215, 232), "stretchy")
add(3, 5, "unicorn", "유니콘 말랑이", "bun", "horn pointears mane sparkle", rgb(248, 242, 248), rgb(199, 171, 224), "wobbly")
-- 4구역: 별빛 동굴 말랑이 (5종)
add(4, 1, "star", "별빛 말랑이", "ball", "starpoints sparkle", rgb(229, 222, 166), rgb(216, 174, 120), "bouncy")
add(4, 2, "moon", "달님 말랑이", "ball", "crescent", rgb(228, 226, 212), rgb(156, 156, 169), "slow")
add(4, 3, "comet", "혜성 말랑이", "egg", "sparkle", rgb(143, 181, 222), rgb(239, 245, 250), "firm")
add(4, 4, "galaxy", "우주 말랑이", "ball", "sparkle", rgb(96, 85, 145), rgb(205, 136, 195), "stretchy")
add(4, 5, "king", "왕 말랑이", "bun", "crown cape sparkle", rgb(222, 157, 143), rgb(218, 198, 127), "wobbly")
local byId: { [string]: Kind } = {}
for _, kind in list do byId[kind.id] = kind end

local Catalog = { list = list, byId = byId, rarities = rarities }
-- 몬스터: 구역마다 3종. pattern은 행동 방식, body/eyes/tail은 실루엣, species는 Looks.actor 전용 외형 키입니다.
-- species가 없으면 전용 그림이 안 그려지므로 새 몬스터를 넣을 때 반드시 지정하세요.
-- body: round(둥글)/wide(넓적)/tall(길쭉)/long(앞뒤 김), eyes: big/small/sleepy, tail: stub/curl/point/fluff
-- chase=곧장 추격, zigzag=지그재그, dash=주기적으로 돌진, guard=느리지만 닿는 범위 넓음, ambush=빨리 깨어남
Catalog.monstersByZone = {
	{
		{ name = "졸린 두더지", species = "mole", body = "wide", eyes = "sleepy", tail = "stub", speed = 17, color = rgb(134, 110, 96), tip = rgb(236, 208, 189), pattern = "chase", size = 1, reach = 6, wake = 0.8, deco = "roundears" },
		{ name = "크림 도둑 고양이", species = "cat", body = "long", eyes = "big", tail = "curl", speed = 18, color = rgb(222, 184, 143), tip = rgb(247, 239, 228), pattern = "zigzag", size = 0.9, reach = 5.5, wake = 0.6, deco = "pointears whiskers" },
		{ name = "빵집 경비견", species = "guarddog", body = "long", eyes = "big", tail = "curl", speed = 17, color = rgb(169, 141, 116), tip = rgb(104, 82, 66), pattern = "guard", size = 1.2, reach = 8, wake = 1, deco = "" }, -- 외형은 Looks.actor의 guarddog 전용 그림(주둥이·목줄·경비모자·조끼)
	},
	{
		{ name = "초코 곰", species = "bear", body = "wide", eyes = "small", tail = "stub", speed = 24, color = rgb(84, 65, 56), tip = rgb(194, 169, 141), pattern = "chase", size = 1.1, reach = 6.5, wake = 0.8, deco = "roundears snout" },
		{ name = "벌침 꿀벌", species = "bee", body = "round", eyes = "big", tail = "point", speed = 27, color = rgb(216, 191, 120), tip = rgb(57, 50, 43), pattern = "dash", size = 0.8, reach = 5, wake = 0.5, deco = "stripes" },
		{ name = "수박 거북", species = "turtle", body = "wide", eyes = "sleepy", tail = "stub", speed = 20, color = rgb(104, 151, 110), tip = rgb(50, 85, 58), pattern = "guard", size = 1.25, reach = 8.5, wake = 1.1, deco = "stripes" },
	},
	{
		{ name = "눈덩이 예티", species = "yeti", body = "tall", eyes = "small", tail = "fluff", speed = 30, color = rgb(223, 234, 242), tip = rgb(168, 193, 212), pattern = "chase", size = 1.2, reach = 7, wake = 0.8, deco = "bigears" },
		{ name = "얼음 여우", species = "fox", body = "long", eyes = "big", tail = "fluff", speed = 33, color = rgb(188, 215, 232), tip = rgb(255, 255, 255), pattern = "zigzag", size = 0.95, reach = 6, wake = 0.55, deco = "pointears belly" },
		{ name = "펭귄 대장", species = "penguin", body = "tall", eyes = "big", tail = "stub", speed = 28, color = rgb(72, 81, 103), tip = rgb(205, 165, 105), pattern = "dash", size = 1.05, reach = 6.5, wake = 0.7, deco = "beak belly" },
	},
	{
		{ name = "별먹는 용", species = "dragon", body = "long", eyes = "small", tail = "point", speed = 37, color = rgb(124, 97, 163), tip = rgb(218, 174, 231), pattern = "dash", size = 1.3, reach = 7.5, wake = 0.7, deco = "horn sparkle" },
		{ name = "달빛 늑대", species = "wolf", body = "long", eyes = "big", tail = "fluff", speed = 39, color = rgb(101, 104, 129), tip = rgb(228, 231, 247), pattern = "ambush", size = 1.05, reach = 6.5, wake = 0.3, deco = "pointears whiskers" },
		{ name = "우주 해파리", species = "jelly", body = "tall", eyes = "big", tail = "curl", speed = 34, color = rgb(229, 166, 204), tip = rgb(181, 220, 234), pattern = "zigzag", size = 1.15, reach = 8, wake = 0.9, deco = "sparkle cluster" },
	},
}
-- 예전 코드 호환용: 구역 대표 몬스터
Catalog.monsters = { Catalog.monstersByZone[1][1], Catalog.monstersByZone[2][1], Catalog.monstersByZone[3][1], Catalog.monstersByZone[4][1] }
-- 캐릭터 스킨: AI 동료와 손님 모습. hat은 Looks.actor가 그리는 장식 이름입니다.
Catalog.characters = {
	{ name = "베이커리 모자", color = rgb(231, 174, 185), hat = "chef", accent = rgb(255, 255, 255) },
	{ name = "딸기 리본", color = rgb(227, 158, 175), hat = "bow", accent = rgb(247, 228, 236) },
	{ name = "민트 캡", color = rgb(135, 195, 173), hat = "cap", accent = rgb(65, 125, 103) },
	{ name = "하늘 후드", color = rgb(149, 188, 221), hat = "hood", accent = rgb(220, 237, 245) },
	{ name = "레몬 선글라스", color = rgb(220, 201, 135), hat = "glasses", accent = rgb(57, 50, 43) },
	{ name = "포도 베레모", color = rgb(169, 145, 205), hat = "beret", accent = rgb(243, 212, 234) },
	{ name = "복숭아 귀마개", color = rgb(231, 193, 174), hat = "earmuff", accent = rgb(249, 241, 236) },
	{ name = "초코 스카프", color = rgb(149, 118, 96), hat = "scarf", accent = rgb(240, 227, 205) },
	{ name = "소다 머리띠", color = rgb(137, 196, 208), hat = "headband", accent = rgb(255, 255, 255) },
	{ name = "멜론 모자", color = rgb(161, 200, 150), hat = "cap", accent = rgb(243, 240, 212) },
	{ name = "체리 쌍둥이 리본", color = rgb(206, 130, 142), hat = "bow", accent = rgb(255, 255, 255) },
	{ name = "별빛 왕관", color = rgb(140, 135, 195), hat = "crown", accent = rgb(222, 206, 143) },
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
-- 밤에만 나오는 달빛 박스의 확률(%): 초희귀, 전설, 신화만 나옵니다. 둥지의 행운은 붙지 않습니다(server/Night.luau)
Catalog.MOON = { [3] = 82, [4] = 15, [5] = 3 } :: { [number]: number }
function Catalog.pickMoon(zone: number, roll: number, among: number): Kind
	local left, rarity = roll * 100, 3
	for r = 3, 5 do
		rarity = r
		left -= Catalog.MOON[r]
		if left < 0 then break end
	end
	local same = {}
	for _, kind in list do if kind.zone == zone and kind.rarity == rarity then table.insert(same, kind) end end
	return same[math.min(#same, math.floor(among * #same) + 1)]
end
return Catalog
