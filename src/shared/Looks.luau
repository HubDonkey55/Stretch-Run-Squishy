--!strict
-- 진열용 말랑이와 캐릭터 모양. 외부 모델 없이 공과 상자로 만듭니다.
local Looks = {}
Looks.INK = Color3.fromRGB(53, 23, 45)
Looks.CHEEK = Color3.fromRGB(228, 161, 182)
function Looks.ball(parent: Instance, name: string, size: Vector3, color: Color3, cframe: CFrame): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.CFrame = cframe
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, size.X > 1
	local mesh = Instance.new("SpecialMesh") -- 납작한 공을 만들 수 있습니다
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = parent
	return p
end
local function face(model: Model, r: number, y: number, z: number, flat: boolean?)
	for _, side in { -1, 1 } do
		Looks.ball(model, "Eye", Vector3.new(r * 0.2, r * 0.27, r * 0.16), Looks.INK, CFrame.new(side * r * 0.3, y, -z))
		Looks.ball(model, "EyeShine", Vector3.one * r * 0.07, Color3.new(1, 1, 1), CFrame.new(side * r * 0.3 - r * 0.04, y + r * 0.07, -z - r * 0.07))
		Looks.ball(model, "Cheek", Vector3.new(r * 0.32, r * 0.19, r * 0.1), Looks.CHEEK, CFrame.new(side * r * 0.56, y - r * 0.26, -z * (if flat then 1 else 0.9)))
	end
	-- 작은 ω 입: 점 두 개를 살짝 겹쳐 귀엽게
	for _, side in { -1, 1 } do
		Looks.ball(model, "Mouth", Vector3.new(r * 0.13, r * 0.09, r * 0.07), Looks.INK, CFrame.new(side * r * 0.07, y - r * 0.22, -z - r * 0.02))
	end
end
local WHITE, GREEN, BROWN = Color3.fromRGB(255, 255, 255), Color3.fromRGB(109, 152, 98), Color3.fromRGB(104, 82, 66)
type Body = { m: Model, w: number, h: number, d: number, c: Color3, t: Color3 } -- 폭, 높이, 앞뒤 두께
local function bit(b: Body, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, turn: CFrame?): Part
	-- 위치와 크기를 몸 크기에 대한 비율로 적습니다. 앞은 -z입니다.
	return Looks.ball(b.m, "Deco", Vector3.new(sx * b.w, sy * b.h, sz * b.d), color, CFrame.new(x * b.w, y * b.h, z * b.d) * (turn or CFrame.new()))
end
local function pair(b: Body, x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, tilt: number?)
	for _, side in { -1, 1 } do bit(b, side * x, y, z, sx, sy, sz, color, CFrame.Angles(0, 0, side * (tilt or 0))) end
end
-- 장식. 이름을 목록의 deco 칸에 적으면 붙습니다.
local DECO: { [string]: (Body) -> () } = {
	leaf = function(b) bit(b, 0.12, 1.06, 0, 0.36, 0.1, 0.2, GREEN, CFrame.Angles(0, 0, 0.4)) end,
	stem = function(b) bit(b, 0, 1.08, 0, 0.09, 0.26, 0.09, BROWN) end,
	spiky = function(b) for i = -1, 1 do bit(b, i * 0.16, 1.14, 0, 0.13, 0.42, 0.13, GREEN, CFrame.Angles(0, 0, -i * 0.5)) end end,
	crown = function(b) for i = -1, 1 do bit(b, i * 0.2, 1.06, 0, 0.14, 0.32, 0.14, b.t) end end,
	seeds = function(b) for i, p in { { -0.3, 0.3 }, { 0.32, 0.28 }, { -0.36, 0.72 }, { 0.36, 0.74 }, { 0, 0.88 }, { -0.12, 0.16 } } do bit(b, p[1], p[2], -0.5 * math.sqrt(math.max(0.05, 1 - (p[1] * 2) ^ 2 - (p[2] * 2 - 1) ^ 2)), 0.06, 0.08, 0.06, b.t) end end,
	sparkle = function(b) for _, p in { { -0.62, 0.95 }, { 0.66, 0.8 }, { 0.5, 1.2 } } do bit(b, p[1], p[2], 0, 0.1, 0.12, 0.1, b.t) end end, -- Neon은 눈이 아파 파스텔 유지
	stripes = function(b) for _, x in { -0.3, -0.1, 0.1, 0.3 } do local s = math.sqrt(math.max(0.1, 1 - (x * 2) ^ 2)); bit(b, x, 0.52, 0.02, 0.09, 1.0 * s, 1.02 * s, b.t) end end,
	blush = function(b) bit(b, 0.24, 0.62, -0.16, 0.5, 0.6, 0.66, b.t) end,
	cap = function(b) bit(b, 0, 0.88, 0, 0.74, 0.34, 0.74, b.t); for i = -2, 2 do bit(b, i * 0.18, 0.72 - (math.abs(i) % 2) * 0.08, -0.4, 0.14, 0.32, 0.1, b.t) end; bit(b, 0, 0.1, 0, 0.8, 0.14, 0.8, b.t:Lerp(WHITE, 0.35)) end, -- 캐러멜 흘러내림 + 접시
	cream = function(b) for i = 0, 6 do local a = i / 7 * math.pi * 2; bit(b, math.cos(a) * 0.26, 0.98, math.sin(a) * 0.24, 0.3, 0.28, 0.3, WHITE) end; bit(b, 0, 1.08, 0, 0.36, 0.3, 0.36, WHITE) end, -- 생크림 짜낸 모양
	berry = function(b) bit(b, 0, 1.22, 0, 0.27, 0.36, 0.27, Color3.fromRGB(204, 122, 129)); bit(b, 0, 1.42, 0, 0.2, 0.1, 0.2, GREEN); bit(b, -0.06, 1.26, -0.11, 0.07, 0.1, 0.05, WHITE) end, -- 딸기 + 꼭지 + 반짝이
	yolk = function(b) bit(b, 0, 0.9, -0.08, 0.52, 0.34, 0.52, b.t); bit(b, -0.1, 1.02, -0.3, 0.14, 0.1, 0.08, WHITE) end, -- 반숙 노른자 + 윤기
	crust = function(b) bit(b, 0, 0.94, 0, 1.06, 0.34, 1.04, b.t); for _, x in { -0.3, 0, 0.3 } do bit(b, x, 1.06, -0.3, 0.16, 0.1, 0.3, b.t:Lerp(WHITE, 0.25), CFrame.Angles(0, 0, 0.5)) end end, -- 식빵 윗면 크러스트 + 칼집 3개
	fold = function(b) for i = -3, 3 do bit(b, i * 0.11, 0.92 - math.abs(i) * 0.045, -0.05, 0.09, 0.3, 0.42, b.t, CFrame.Angles(0.25, 0, -i * 0.16)) end; bit(b, 0, 1.02, 0.08, 0.5, 0.16, 0.3, b.t) end, -- 만두 주름 7개 + 오므린 윗선
	swirl = function(b) bit(b, 0, 0.96, 0, 0.34, 0.22, 0.34, b.t); bit(b, 0.05, 1.08, 0, 0.2, 0.18, 0.2, b.t); bit(b, 0.1, 1.18, 0, 0.1, 0.14, 0.1, b.t) end, -- 찐빵 꼭지 소용돌이
	cluster = function(b) for i, p in { { -0.3, 0.85 }, { 0.3, 0.85 }, { 0, 0.95 }, { -0.36, 0.55 }, { 0.36, 0.55 }, { -0.18, 0.3 }, { 0.18, 0.3 }, { 0, 0.62 } } do bit(b, p[1], p[2], -0.28, 0.34, 0.38, 0.3, b.t) end end, -- 포도송이 알맹이
	longears = function(b) pair(b, 0.2, 1.3, 0.05, 0.18, 0.8, 0.14, b.c, -0.15); pair(b, 0.2, 1.3, -0.01, 0.09, 0.56, 0.08, b.t, -0.15) end,
	pointears = function(b) pair(b, 0.3, 1, 0, 0.24, 0.44, 0.16, b.c, -0.45); pair(b, 0.3, 1, -0.05, 0.12, 0.26, 0.1, b.t, -0.45) end,
	roundears = function(b) pair(b, 0.34, 0.95, 0, 0.28, 0.34, 0.16, b.t) end,
	bigears = function(b) pair(b, 0.52, 0.85, 0, 0.42, 0.52, 0.18, b.c); pair(b, 0.52, 0.85, -0.05, 0.26, 0.34, 0.14, b.t) end,
	floppyears = function(b) pair(b, 0.48, 0.62, -0.02, 0.2, 0.62, 0.26, b.t, 0.25) end,
	snout = function(b) bit(b, 0, 0.42, -0.46, 0.34, 0.28, 0.2, b.t); bit(b, 0, 0.48, -0.56, 0.12, 0.1, 0.06, Looks.INK) end,
	nose = function(b) bit(b, 0, 0.5, -0.5, 0.16, 0.26, 0.12, Looks.INK) end,
	beak = function(b) bit(b, 0, 0.46, -0.54, 0.24, 0.16, 0.26, b.t) end,
	whiskers = function(b) for _, y in { 0.4, 0.48 } do pair(b, 0.5, y, -0.3, 0.34, 0.025, 0.03, Looks.INK, 0.12) end end,
	tuft = function(b) for i = -1, 1 do bit(b, i * 0.07, 1.06, 0, 0.07, 0.26, 0.07, b.t, CFrame.Angles(0, 0, -i * 0.4)) end end,
	belly = function(b) bit(b, 0, 0.36, -0.12, 0.66, 0.66, 0.8, WHITE) end,
	patches = function(b) pair(b, 0.17, 0.6, -0.4, 0.22, 0.28, 0.16, b.t, 0.3) end,
	frogeyes = function(b) pair(b, 0.26, 1, -0.12, 0.28, 0.34, 0.26, b.c); pair(b, 0.26, 1.03, -0.24, 0.12, 0.18, 0.08, Looks.INK) end,
	horn = function(b) for i = 0, 3 do bit(b, 0, 1.04 + i * 0.13, -0.16, 0.16 - i * 0.03, 0.2, 0.16 - i * 0.03, Color3.fromRGB(227, 208, 158)) end end,
	mane = function(b) for i, color in { Color3.fromRGB(234, 181, 198), Color3.fromRGB(227, 208, 158), Color3.fromRGB(177, 212, 223), b.t } do bit(b, 0.1, 1.05 - i * 0.16, 0.18 + i * 0.09, 0.3, 0.34, 0.3, color) end end,
	dots = function(b) for _, p in { { -0.34, 0.74 }, { 0.3, 0.84 }, { -0.05, 0.4 }, { 0.38, 0.5 } } do bit(b, p[1], p[2], -0.45, 0.15, 0.15, 0.08, b.t) end; bit(b, 0, 0.98, 0, 0.4, 0.16, 0.4, WHITE) end, -- 모찌 가루 + 분홍 점
	icing = function(b) for i = 0, 11 do local a = i / 12 * math.pi * 2; bit(b, math.cos(a) * 0.34, 0.5 + math.sin(a) * 0.34 + 0.14, -0.1, 0.38, 0.34, 0.42, b.t) end; for i = -2, 2 do bit(b, i * 0.2, 0.8 - (math.abs(i) % 2) * 0.09, -0.44, 0.15, 0.34, 0.1, b.t) end end, -- 도넛 링을 따라 아이싱 + 앞면 흘러내림
	sprinkles = function(b) local cols = { Color3.fromRGB(222, 143, 157), Color3.fromRGB(143, 196, 222), Color3.fromRGB(220, 203, 135), Color3.fromRGB(152, 208, 158) }; for i, p in { { -0.34, 0.9 }, { -0.1, 1.02 }, { 0.2, 0.92 }, { 0.38, 1.04 }, { 0.02, 0.78 }, { -0.24, 0.7 } } do bit(b, p[1], p[2], -0.34, 0.16, 0.05, 0.05, cols[(i - 1) % 4 + 1], CFrame.Angles(0, 0, i * 0.7)) end end,
	pawpads = function(b) bit(b, 0, 0.34, -0.47, 0.44, 0.34, 0.1, b.t); for i, p in { { -0.36, 0.68 }, { -0.13, 0.8 }, { 0.13, 0.8 }, { 0.36, 0.68 } } do bit(b, p[1], p[2], -0.45, 0.17, 0.23, 0.1, b.t) end end, -- 큰 패드 + 발가락 4개
	scoop = function(b) bit(b, 0, 1.04, 0, 0.8, 0.66, 0.8, b.c); for i = -2, 2 do bit(b, i * 0.16, 0.78 - math.abs(i) * 0.03, -0.36, 0.15, 0.26, 0.1, b.c) end; for i = 0, 3 do bit(b, 0, 0.58 - i * 0.15, 0, 0.52 - i * 0.11, 0.2, 0.52 - i * 0.11, b.t) end; for _, a in { -0.6, 0.6 } do bit(b, 0, 0.38, -0.24, 0.05, 0.55, 0.05, b.t:Lerp(BROWN, 0.4), CFrame.Angles(0, 0, a)) end end, -- 스쿱 + 흘러내림 + 와플 콘
	cherry = function(b) bit(b, 0.14, 1.14, -0.1, 0.24, 0.28, 0.24, Color3.fromRGB(190, 100, 112)); bit(b, 0.2, 1.3, -0.1, 0.05, 0.24, 0.05, BROWN, CFrame.Angles(0, 0, -0.35)) end,
	filling = function(b) bit(b, 0, 0.5, 0, 1.05, 0.22, 1.05, b.t); for i = 0, 11 do local a = i / 12 * math.pi * 2; bit(b, math.cos(a) * 0.5, 0.42, math.sin(a) * 0.5, 0.13, 0.13, 0.13, b.c:Lerp(WHITE, 0.2)) end end, -- 마카롱 크림 + 삐에(주름 발)
	segments = function(b) for i = -2, 2 do bit(b, i * 0.19, 0.62 - math.abs(i) * 0.1, 0, 0.2, 0.72 - math.abs(i) * 0.14, 0.86, if i % 2 == 0 then b.c else b.t, CFrame.Angles(0, 0, -i * 0.22)) end end, -- 크로와상 겹겹 마디
	layers = function(b) bit(b, 0, 0.34, -0.02, 1.02, 0.16, 1.02, b.t); bit(b, 0, 0.66, -0.02, 1.02, 0.16, 1.02, WHITE); bit(b, 0, 0.06, 0, 0.9, 0.14, 0.9, b.t:Lerp(BROWN, 0.3)) end, -- 케이크 층 + 시트
	crescent = function(b) bit(b, 0.22, 0.62, -0.3, 0.72, 0.9, 0.5, b.t) end, -- 초승달 그늘
	starpoints = function(b) for i = 0, 4 do local a = i / 5 * math.pi * 2 - math.pi / 2; bit(b, math.cos(a) * 0.42, 0.55 + math.sin(a) * 0.42, 0, 0.3, 0.55, 0.42, b.c, CFrame.Angles(0, 0, a + math.pi / 2)) end end, -- 별 꼭짓점 5개
	cape = function(b) bit(b, 0, 0.42, 0.42, 0.95, 0.85, 0.22, Color3.fromRGB(196, 110, 118)) end,
	tailfin = function(b) bit(b, 0, 0.72, 0.52, 0.5, 0.62, 0.18, b.t, CFrame.Angles(-0.4, 0, 0)) end,
	shell = function(b) bit(b, 0, 0.72, 0.14, 0.92, 0.62, 0.8, b.t); for _, x in { -0.24, 0, 0.24 } do bit(b, x, 0.86, 0.1, 0.1, 0.4, 0.6, b.c) end end,
	spout = function(b) bit(b, 0, 1.12, 0, 0.08, 0.34, 0.08, b.t); pair(b, 0.12, 1.3, 0, 0.24, 0.12, 0.1, b.t, -0.4) end,
}

-- 종류 전용 그림: 이름만 보고도 알 수 있는 특징. Catalog 60종 전부 있습니다.
local ART: { [string]: (Body) -> () } = {
	mochi = function(b) pair(b, 0.42, 0.3, -0.3, 0.22, 0.18, 0.14, b.c) end,
	steambun = function(b) for i, x in { -0.25, 0.05, 0.3 } do bit(b, x, 1.35 + (i % 2) * 0.14, 0, 0.16, 0.3, 0.12, WHITE) end end, -- 김
	dumpling = function(b) pair(b, 0.44, 0.28, -0.28, 0.2, 0.16, 0.14, b.c) end,
	bread = function(b) bit(b, 0, 0.42, -0.5, 0.78, 0.62, 0.08, b.c:Lerp(WHITE, 0.45)) end, -- 잘린 단면
	croissant = function(b) pair(b, 0.52, 0.42, 0, 0.22, 0.4, 0.6, b.t, 0.7) end, -- 양끝 뾰족
	donut = function(b) end,
	cake = function(b) bit(b, 0, 0.5, -0.52, 0.9, 0.7, 0.06, WHITE) end,
	egg = function(b) bit(b, 0, 0.16, 0, 0.95, 0.2, 0.95, b.c) end, -- 흰자 퍼진 밑
	paw = function(b) pair(b, 0.3, 0.14, -0.3, 0.26, 0.2, 0.2, b.c) end,
	icecream = function(b) bit(b, 0.16, 1.38, -0.1, 0.22, 0.26, 0.22, Color3.fromRGB(190, 100, 112)) end, -- 체리
	cheesecake = function(b) bit(b, 0, 0.5, -0.52, 0.85, 0.68, 0.06, b.c:Lerp(WHITE, 0.35)) end,
	pudding = function(b) end,
	jellybear = function(b) bit(b, 0, 0.34, -0.42, 0.44, 0.5, 0.16, b.t) end, -- 배
	macaron = function(b) bit(b, 0, 0.82, 0, 0.86, 0.36, 0.86, b.c); bit(b, 0, 0.2, 0, 0.86, 0.36, 0.86, b.c) end, -- 꼬끄 두 장
	golddumpling = function(b) pair(b, 0.44, 0.28, -0.28, 0.2, 0.16, 0.14, b.c) end,
	strawberry = function(b) bit(b, 0, 0.18, -0.2, 0.4, 0.3, 0.4, b.c) end,
	tangerine = function(b) bit(b, 0, 0.98, 0, 0.3, 0.18, 0.3, b.t) end,
	apple = function(b) bit(b, -0.2, 0.72, -0.42, 0.16, 0.3, 0.08, WHITE) end, -- 윤기
	banana = function(b) for i = -2, 2 do bit(b, i * 0.2, 0.55 + math.abs(i) * 0.13, 0, 0.24, 0.5, 0.6, b.c, CFrame.Angles(0, 0, -i * 0.3)) end end, -- 휘어진 바나나
	lemon = function(b) pair(b, 0.52, 0.52, 0, 0.18, 0.3, 0.4, b.c) end, -- 양끝 꼭지
	peach = function(b) bit(b, 0, 0.55, -0.48, 0.07, 0.8, 0.08, b.t) end, -- 골
	pear = function(b) bit(b, 0, 0.3, 0, 0.95, 0.6, 0.95, b.c) end,
	blueberry = function(b) bit(b, 0, 1.0, -0.15, 0.34, 0.2, 0.34, b.t) end,
	kiwi = function(b) bit(b, 0, 0.55, -0.46, 0.55, 0.62, 0.1, Color3.fromRGB(220, 230, 180)) end, -- 단면 심
	watermelon = function(b) bit(b, 0, 0.42, -0.44, 0.62, 0.55, 0.1, Color3.fromRGB(226, 150, 155)) end, -- 속살
	melon = function(b) for i = -1, 1 do bit(b, i * 0.3, 0.55, -0.42, 0.06, 0.85, 0.08, b.t) end end, -- 그물 무늬
	cherry = function(b) bit(b, 0.34, 0.3, -0.25, 0.55, 0.6, 0.55, b.c); bit(b, 0.2, 0.85, -0.2, 0.07, 0.6, 0.07, BROWN, CFrame.Angles(0, 0, 0.5)) end, -- 쌍둥이 체리
	mango = function(b) bit(b, -0.18, 0.7, -0.42, 0.18, 0.34, 0.08, WHITE) end,
	pineapple = function(b) for _, x in { -0.3, 0, 0.3 } do bit(b, x, 0.5, -0.44, 0.07, 0.9, 0.08, b.t, CFrame.Angles(0, 0, 0.45)) end end, -- 사선 격자
	shinemuscat = function(b) end,
	plum = function(b) bit(b, -0.18, 0.72, -0.42, 0.15, 0.3, 0.08, WHITE) end,
	dragonfruit = function(b) bit(b, 0, 0.5, -0.44, 0.6, 0.68, 0.1, WHITE) end, -- 하얀 속살
	fig = function(b) bit(b, 0, 0.5, -0.44, 0.58, 0.66, 0.1, Color3.fromRGB(226, 170, 175)) end,
	creamstrawberry = function(b) end,
	rainbowfruit = function(b) for i, c in { Color3.fromRGB(226, 150, 155), Color3.fromRGB(232, 200, 140), Color3.fromRGB(165, 205, 165), Color3.fromRGB(150, 190, 225) } do bit(b, -0.3 + i * 0.2, 0.95, -0.3, 0.18, 0.3, 0.14, c) end end, -- 무지개 띠
	rabbit = function(b) pair(b, 0.42, 0.22, -0.32, 0.26, 0.18, 0.16, b.c); bit(b, 0, 0.44, -0.52, 0.14, 0.1, 0.07, Color3.fromRGB(228, 150, 165)) end,
	cat = function(b) bit(b, 0, 0.44, -0.52, 0.13, 0.09, 0.07, Color3.fromRGB(228, 150, 165)) end,
	dog = function(b) bit(b, 0.28, 0.78, -0.4, 0.34, 0.36, 0.12, b.t) end, -- 눈가 반점
	chick = function(b) pair(b, 0.3, 0.16, -0.35, 0.24, 0.12, 0.24, b.t) end, -- 발
	hamster = function(b) pair(b, 0.48, 0.42, -0.3, 0.3, 0.34, 0.18, b.c) end, -- 볼주머니
	pig = function(b) bit(b, 0.5, 0.55, 0.4, 0.16, 0.3, 0.16, b.t, CFrame.Angles(0, 0, 0.8)) end, -- 말린 꼬리
	duck = function(b) pair(b, 0.5, 0.5, 0.1, 0.18, 0.42, 0.55, b.c, 0.3) end, -- 날개
	bear = function(b) pair(b, 0.42, 0.2, -0.32, 0.28, 0.2, 0.18, b.t) end,
	penguin = function(b) pair(b, 0.52, 0.48, 0, 0.18, 0.55, 0.4, b.c, 0.25) end, -- 지느러미
	frog = function(b) bit(b, 0, 0.34, -0.44, 0.5, 0.42, 0.12, b.t) end,
	sheep = function(b) bit(b, 0, 0.52, -0.46, 0.5, 0.55, 0.14, Color3.fromRGB(120, 105, 100)) end, -- 얼굴
	seal = function(b) pair(b, 0.52, 0.3, -0.1, 0.2, 0.3, 0.6, b.t, 0.5) end, -- 앞발
	panda = function(b) pair(b, 0.44, 0.24, -0.34, 0.26, 0.2, 0.16, b.t) end,
	fox = function(b) bit(b, 0, 0.4, -0.46, 0.42, 0.4, 0.14, WHITE); bit(b, 0.48, 0.5, 0.45, 0.42, 0.7, 0.42, b.c, CFrame.Angles(0, 0, -0.5)) end, -- 흰 주둥이+꼬리
	otter = function(b) bit(b, 0.3, 0.36, -0.48, 0.3, 0.3, 0.14, Color3.fromRGB(205, 175, 150)) end, -- 조개
	koala = function(b) pair(b, 0.44, 0.22, -0.34, 0.28, 0.2, 0.18, b.t) end,
	redpanda = function(b) bit(b, 0.5, 0.55, 0.45, 0.4, 0.75, 0.4, b.t, CFrame.Angles(0, 0, -0.45)) end, -- 줄무늬 꼬리
	whitetiger = function(b) bit(b, 0, 0.86, -0.42, 0.3, 0.12, 0.08, b.t) end, -- 이마 무늬
	whale = function(b) pair(b, 0.52, 0.36, -0.05, 0.2, 0.28, 0.6, b.c, 0.5) end, -- 지느러미
	unicorn = function(b) pair(b, 0.42, 0.2, -0.34, 0.26, 0.18, 0.16, b.t) end,
	star = function(b) end,
	moon = function(b) bit(b, 0.3, 0.85, -0.35, 0.16, 0.2, 0.1, b.t) end, -- 볼터치 달
	comet = function(b) for i = 0, 3 do bit(b, 0.35 + i * 0.16, 0.75 + i * 0.13, 0.3, 0.3 - i * 0.05, 0.3 - i * 0.05, 0.3, b.t) end end, -- 꼬리
	galaxy = function(b) for i = 0, 5 do local a = i / 6 * math.pi * 2; bit(b, math.cos(a) * 0.34, 0.55 + math.sin(a) * 0.3, -0.42, 0.12, 0.12, 0.08, WHITE) end end, -- 별 소용돌이
	king = function(b) bit(b, 0, 0.3, -0.48, 0.34, 0.42, 0.1, b.t) end, -- 왕실 문장
}
local SHAPE = { bun = { 2.3, 1.7, 2 }, ball = { 2.1, 2.05, 2.1 }, cube = { 1.95, 1.75, 1.75 }, stick = { 2.6, 1.35, 1.5 }, egg = { 1.9, 2.25, 1.9 }, ring = { 2.4, 1.6, 2 }, loaf = { 2.2, 1.9, 1.8 }, paw = { 2.3, 1.8, 1.7 } }
function Looks.display(kind: any): Model
	local m = Instance.new("Model")
	m.Name = kind.id
	local r = 1.5 * kind.scale ^ 0.5
	local size = (SHAPE :: any)[kind.shape] or SHAPE.bun
	local b: Body = { m = m, w = size[1] * r, h = size[2] * r, d = size[3] * r, c = kind.color, t = kind.tip }
	local body: Part
	if kind.shape == "cube" or kind.shape == "stick" or kind.shape == "loaf" then -- 케이크·식빵도 네모 상자가 아니라 둥글게 부푼 말랑이 몸통
		body = Looks.ball(m, "Body", Vector3.new(b.w, b.h, b.d), b.c, CFrame.new(0, b.h / 2, 0))
	elseif kind.shape == "ring" then
		body = Looks.ball(m, "Body", Vector3.new(b.w * 0.34, b.h * 0.34, b.d * 0.4), b.c, CFrame.new(0, b.h * 0.5, 0)) -- 가운데 구멍이 보이게 작게
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			bit(b, math.cos(a) * 0.34, 0.5 + math.sin(a) * 0.34, 0, 0.36, 0.36, 0.5, b.c)
		end
	else
		body = Looks.ball(m, "Body", Vector3.new(b.w, b.h, b.d), b.c, CFrame.new(0, b.h / 2, 0))
	end
	if kind.shape == "bun" then Looks.ball(m, "Skirt", Vector3.new(b.w * 1.07, b.h * 0.4, b.d * 1.08), b.c:Lerp(b.t, 0.35), CFrame.new(0, b.h * 0.2, 0)) end
	for _, name in string.split(kind.deco, " ") do
		if DECO[name] then DECO[name](b) end
	end
	if ART[kind.id] then ART[kind.id](b) end
	if kind.glow then body.Material = Enum.Material.Neon end
	if not string.find(kind.deco, "frogeyes") then face(m, r * 0.95, b.h * 0.58, b.d * 0.49, kind.shape == "cube" or kind.shape == "stick" or kind.shape == "loaf") end
	m.PrimaryPart = body
	return m
end
-- 인게임용 장식만 모은 모형: 도감과 같은 그림이 늘어나는 몸 위에 붙습니다.
-- 장식은 몸 비율 좌표라 크기를 바꿔도 깨지지 않고, 돌출은 몸 반지름 안쪽으로 제한했습니다.
function Looks.topper(kind: any): Model
	local m = Instance.new("Model")
	m.Name = "Topper"
	local size = (SHAPE :: any)[kind.shape] or SHAPE.bun
	local b: Body = { m = m, w = size[1], h = size[2], d = size[3], c = kind.color, t = kind.tip }
	for _, name in string.split(kind.deco, " ") do
		if DECO[name] then DECO[name](b) end
	end
	if ART[kind.id] then ART[kind.id](b) end
	return m
end
-- 말랑이가 숨어 있는 박스. 색으로 등급만 알 수 있습니다.
function Looks.box(color: Color3): Model
	local m = Instance.new("Model")
	m.Name = "Box"
	local dark, light = color:Lerp(Color3.new(0, 0, 0), 0.25), color:Lerp(Color3.new(1, 1, 1), 0.55)
	local function block(name: string, size: Vector3, tint: Color3, at: CFrame): Part
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.CFrame, p.Material = name, size, tint, at, Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = m
		return p
	end
	local body = block("Body", Vector3.new(5, 4, 5), color, CFrame.new(0, 2, 0))
	block("Lid", Vector3.new(5.6, 1.1, 5.6), dark, CFrame.new(0, 4.4, 0))
	block("RibbonX", Vector3.new(5.7, 5.05, 0.9), light, CFrame.new(0, 2.5, 0))
	block("RibbonZ", Vector3.new(0.9, 5.05, 5.7), light, CFrame.new(0, 2.5, 0))
	for _, side in { -1, 1 } do Looks.ball(m, "Bow", Vector3.new(1.9, 1.3, 1), light, CFrame.new(side * 0.95, 5.6, 0)) end
	m.PrimaryPart = body
	return m
end
-- 둥지 받침: 말랑이를 가리지 않는 둥근 쿠션 링. 등급은 링 색·반짝이·이름표로만 표시합니다.
function Looks.pedestal(color: Color3, rarity: number): Model
	local m = Instance.new("Model")
	m.Name = "Pedestal"
	local cream = Color3.fromRGB(250, 243, 230)
	local base = Looks.ball(m, "Cushion", Vector3.new(8.6, 1.5, 8.6), cream, CFrame.new(0, -2.5, 0))
	Looks.ball(m, "RarityRing", Vector3.new(9.4, 0.85, 9.4), color, CFrame.new(0, -3.05, 0))
	for i = 0, 11 do -- 링 둘레 구슬: 등급이 높을수록 촘촘하게 빛납니다
		local a = i / 12 * math.pi * 2
		Looks.ball(m, "RingBead", Vector3.one * (0.55 + rarity * 0.09), color, CFrame.new(math.cos(a) * 4.35, -2.45, math.sin(a) * 4.35))
		-- 구슬은 Neon 없이 등급 색만으로 표시 (V7.1 색감)
	end
	if rarity >= 2 then -- 반짝이 별: 본체를 가리지 않게 옆으로만
		for i, at in { { -4.6, 1.6 }, { 4.6, 2.6 }, { -3.9, 4.2 }, { 4.0, 5.0 } } do
			if i <= rarity then
				local star = Looks.ball(m, "Sparkle", Vector3.new(0.85, 0.85, 0.3), color, CFrame.new(at[1], at[2], 0))
				star.Transparency, star.CastShadow = 0.25, false
			end
		end
	end
	m.PrimaryPart = base
	return m
end
-- Blender로 만든 경비원 몬스터. eyes는 눈의 자리(x, 높이, 앞뒤, 폭, 키)로 assets/blender/make_bakery_set.py의 EYES와 같은 값입니다.
Looks.GUARDS = {
	guarddog = { kind = "MonsterDog", eyes = { 1.12, 6.2, -2.5, 0.62, 0.86 } },
	mole = { kind = "MonsterMole", eyes = { 0.98, 4.98, -2.14, 0.62, 0.7 } },
	cat = { kind = "MonsterCat", eyes = { 1.14, 5.5, -2.36, 0.6, 0.8 } },
}
function Looks.guard(guard: any, mesh: MeshPart, data: any): Model
	local m = Instance.new("Model")
	m.Name = "monster"
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency, root.CFrame = "Root", Vector3.new(1, data.size.Y, 1), 1, CFrame.new(0, data.size.Y / 2, 0)
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow = true, false, false, false, false
	root.Parent = m
	mesh.Name, mesh.CFrame, mesh.Parent = "Body", CFrame.new(data.center), m
	local x, y, z, w, h = table.unpack(guard.eyes :: { number })
	for _, side in { -1, 1 } do
		local eye = Looks.ball(m, "Eye", Vector3.new(w, h, 0.4), Looks.INK, CFrame.new(side * x, y, z))
		eye:SetAttribute("Open", eye.Size) -- 잘 때 감았다가 되돌리는 크기
		Looks.ball(m, "EyeShine", Vector3.new(w * 0.34, h * 0.3, 0.16), Color3.new(1, 1, 1), CFrame.new(side * x - w * 0.14, y + h * 0.18, z - 0.16))
	end
	m.PrimaryPart = root
	return m
end
-- style: Catalog.characters 항목 또는 몬스터 정보(deco 포함). 없으면 기본 모습입니다.
function Looks.actor(role: string, color: Color3, size: number, style: any?): Model
	local m = Instance.new("Model")
	m.Name = role
	local s = size
	local accent: Color3 = if style and style.accent then style.accent else if style and style.tip then style.tip else Color3.new(1, 1, 1)
	-- 몬스터 실루엣: body 종류마다 몸 비율이 다릅니다 (Catalog.monstersByZone)
	local shape = if role == "monster" and style then style.body else nil
	local bw, bh, bd = 3, 3.2, 2.8
	if shape == "wide" then bw, bh, bd = 3.7, 2.7, 3.1
	elseif shape == "tall" then bw, bh, bd = 2.6, 3.9, 2.6
	elseif shape == "long" then bw, bh, bd = 2.9, 3, 3.7 end
	local body = Looks.ball(m, "Body", Vector3.new(bw, bh, bd) * s, color, CFrame.new(0, bh * 0.5 * s, 0))
	if role == "monster" then
		local front = bd * 0.5 -- 앞면 z. 눈·입·볼은 이 면에서 살짝만 띄워 묻히지 않게 합니다.
		-- 배 패치와 발·팔: 몸과 같은 색 덩어리가 뭉개져 보이지 않게 명도 차이를 둡니다.
		Looks.ball(m, "Belly", Vector3.new(bw * 0.62, bh * 0.58, bd * 0.5) * s,
			color:Lerp(Color3.new(1, 1, 1), 0.45), CFrame.new(0, bh * 0.38 * s, -bd * 0.3 * s))
		for _, side in { -1, 1 } do
			Looks.ball(m, "Foot", Vector3.new(1.05, 0.7, 1.5) * s, color:Lerp(Color3.new(0, 0, 0), 0.14),
				CFrame.new(side * bw * 0.32 * s, 0.35 * s, -bd * 0.32 * s))
			Looks.ball(m, "Arm", Vector3.new(0.75, 1.5, 0.75) * s, color:Lerp(Color3.new(0, 0, 0), 0.07),
				CFrame.new(side * bw * 0.52 * s, bh * 0.45 * s, -bd * 0.12 * s) * CFrame.Angles(0, 0, side * 0.35))
			Looks.ball(m, "Tooth", Vector3.new(0.26, 0.5, 0.2) * s, Color3.new(1, 1, 1),
				CFrame.new(side * 0.28 * s, bh * 0.34 * s, -front * 0.98 * s))
		end
		-- 눈: 흰자+눈동자(Eye, 화나면 빨개짐)+반짝이. 크기·졸림으로 종류 구분.
		local eyeKind = if style then style.eyes else nil
		local ew = if eyeKind == "big" then 0.52 elseif eyeKind == "small" then 0.3 else 0.42
		local eh = if eyeKind == "sleepy" then ew * 0.45 else ew * 1.15
		for _, side in { -1, 1 } do
			Looks.ball(m, "EyeWhite", Vector3.new(ew, eh, 0.22) * s, Color3.new(1, 1, 1),
				CFrame.new(side * bw * 0.2 * s, bh * 0.68 * s, -front * 0.96 * s))
			Looks.ball(m, "Eye", Vector3.new(ew * 0.55, eh * 0.62, 0.16) * s, Looks.INK,
				CFrame.new(side * bw * 0.2 * s, bh * 0.68 * s, -front * 1.02 * s))
			if eyeKind ~= "sleepy" then
				Looks.ball(m, "EyeShine", Vector3.new(0.11, 0.11, 0.08) * s, Color3.new(1, 1, 1),
					CFrame.new(side * bw * 0.2 * s - 0.08 * s, bh * 0.68 * s + eh * 0.22 * s, -front * 1.08 * s))
			end
			Looks.ball(m, "Cheek", Vector3.new(0.5, 0.3, 0.16) * s, Looks.CHEEK,
				CFrame.new(side * bw * 0.36 * s, bh * 0.5 * s, -front * 0.92 * s))
			-- 눈썹: 경비·돌진형은 사선, 나머지는 둥글게
			local browTilt = if style and (style.pattern == "guard" or style.pattern == "dash") then -side * 0.5 else side * 0.15
			Looks.ball(m, "Brow", Vector3.new(ew * 1.1, 0.13, 0.14) * s, color:Lerp(Color3.new(0, 0, 0), 0.35),
				CFrame.new(side * bw * 0.2 * s, (bh * 0.68 + eh * 0.75) * s, -front * 0.98 * s) * CFrame.Angles(0, 0, browTilt))
		end
		Looks.ball(m, "Mouth", Vector3.new(0.55, 0.3, 0.18) * s, Looks.INK,
			CFrame.new(0, bh * 0.42 * s, -front * 0.99 * s))
		-- 꼬리: 뒤(+z)에 종류별로. 몸에 0.3 이상 파묻어 떠 보이지 않게 합니다.
		local tail = if style then style.tail else nil
		if tail == "curl" then
			for i = 0, 3 do
				Looks.ball(m, "Tail", Vector3.new(0.55, 0.55, 0.55) * s, accent,
					CFrame.new(math.sin(i * 1.1) * 0.5 * s, (0.9 + i * 0.55) * s, (bd * 0.5 + 0.35 + i * 0.28) * s))
			end
		elseif tail == "point" then
			for i = 0, 2 do
				Looks.ball(m, "Tail", Vector3.new(0.6 - i * 0.16, 0.6 - i * 0.16, 0.9) * s, accent,
					CFrame.new(0, (1 + i * 0.5) * s, (bd * 0.5 + 0.4 + i * 0.55) * s) * CFrame.Angles(-0.6, 0, 0))
			end
		elseif tail == "fluff" then
			Looks.ball(m, "Tail", Vector3.new(1.5, 2, 1.6) * s, accent,
				CFrame.new(0, 1.5 * s, (bd * 0.5 + 0.55) * s) * CFrame.Angles(-0.45, 0, 0))
			Looks.ball(m, "TailTip", Vector3.new(1.1, 1.1, 1.1) * s, Color3.new(1, 1, 1),
				CFrame.new(0, 2.5 * s, (bd * 0.5 + 1.15) * s))
		else -- stub
			Looks.ball(m, "Tail", Vector3.new(0.9, 0.9, 0.9) * s, accent, CFrame.new(0, 1.1 * s, (bd * 0.5 + 0.25) * s))
		end
		-- 종(species) 전용 외형: 실루엣만으로 무슨 몬스터인지 읽히게 그립니다.
		local species = if style then style.species else nil
		local function part(name: string, sx: number, sy: number, sz: number, c: Color3, x: number, y: number, z: number, turn: CFrame?)
			return Looks.ball(m, name, Vector3.new(sx, sy, sz) * s, c, CFrame.new(x * s, y * s, z * s) * (turn or CFrame.new()))
		end
		local dark = color:Lerp(Color3.new(0, 0, 0), 0.3)
		if species == "guarddog" then
			-- 빵집 경비견: 긴 주둥이+검은 코, 처진 귀, 목줄+금빛 인식표, 경비 모자, 조끼, 위로 말린 꼬리
			part("Muzzle", 1.5, 1.05, 1.5, accent:Lerp(Color3.new(1, 1, 1), 0.35), 0, bh * 0.5, -front - 0.55)
			part("Nose", 0.62, 0.5, 0.45, Looks.INK, 0, bh * 0.58, -front - 1.25)
			part("Tongue", 0.45, 0.16, 0.7, Color3.fromRGB(228, 150, 165), 0, bh * 0.38, -front - 1.05, CFrame.Angles(0.35, 0, 0))
			for _, side in { -1, 1 } do
				part("FloppyEar", 0.85, 2.1, 1.15, dark, side * bw * 0.52, bh * 0.72, -front * 0.35, CFrame.Angles(0, 0, side * 0.22))
				part("EarInner", 0.45, 1.5, 0.6, Color3.fromRGB(232, 190, 185), side * bw * 0.56, bh * 0.68, -front * 0.55, CFrame.Angles(0, 0, side * 0.22))
				part("Spot", 1.15, 1.15, 0.5, dark, side * bw * 0.34, bh * 0.42, -front * 0.82)
			end
			part("Collar", bw * 0.78, 0.55, bd * 0.78, Color3.fromRGB(196, 92, 92), 0, bh * 0.3, -front * 0.28)
			part("Tag", 0.55, 0.65, 0.2, Color3.fromRGB(222, 196, 120), 0, bh * 0.18, -front * 0.72)
			part("GuardCap", 2.1, 0.75, 2.1, Color3.fromRGB(84, 104, 150), 0, bh * 1.02, -front * 0.3)
			part("CapBrim", 1.9, 0.22, 1.15, Color3.fromRGB(64, 82, 124), 0, bh * 0.94, -front - 0.45)
			part("CapBadge", 0.5, 0.5, 0.2, Color3.fromRGB(222, 196, 120), 0, bh * 1.04, -front - 0.55)
			part("Vest", bw * 0.92, bh * 0.42, bd * 0.62, Color3.fromRGB(104, 150, 120), 0, bh * 0.34, bd * 0.08)
			part("VestStripe", bw * 0.94, 0.4, bd * 0.64, Color3.fromRGB(240, 226, 170), 0, bh * 0.42, bd * 0.08)
		elseif species == "mole" then
			part("Muzzle", 1.2, 0.8, 1, Color3.fromRGB(232, 190, 185), 0, bh * 0.48, -front - 0.3)
			part("Nose", 0.5, 0.4, 0.4, Color3.fromRGB(214, 140, 155), 0, bh * 0.52, -front - 0.85)
			for _, side in { -1, 1 } do
				for i = 0, 2 do part("Claw", 0.22, 0.85, 0.22, Color3.new(1, 1, 1), side * bw * 0.52 + (i - 1) * 0.3, bh * 0.22, -front * 0.55, CFrame.Angles(0.7, 0, side * (i - 1) * 0.35)) end
			end
			part("FlourHat", 1.7, 0.7, 1.7, Color3.new(1, 1, 1), 0, bh * 1.0, 0)
		elseif species == "cat" then
			part("CreamOnHead", 1.15, 0.75, 1.15, Color3.new(1, 1, 1), 0, bh * 1.02, -front * 0.25)
			part("Nose", 0.42, 0.32, 0.3, Color3.fromRGB(214, 140, 155), 0, bh * 0.52, -front - 0.15)
		elseif species == "bee" then
			for _, side in { -1, 1 } do part("Wing", 1.9, 0.18, 1.15, Color3.fromRGB(225, 240, 248), side * bw * 0.55, bh * 0.88, bd * 0.25, CFrame.Angles(0, side * -0.5, side * 0.45)) end
			part("Stinger", 0.55, 0.55, 1.2, Looks.INK, 0, bh * 0.45, bd * 0.62, CFrame.Angles(1.2, 0, 0))
		elseif species == "turtle" then
			part("Shell", bw * 1.08, bh * 0.72, bd * 1.05, accent, 0, bh * 0.62, bd * 0.12)
			part("ShellRim", bw * 1.16, 0.45, bd * 1.12, accent:Lerp(Color3.new(1, 1, 1), 0.3), 0, bh * 0.34, bd * 0.12)
			part("MelonLeaf", 0.9, 0.25, 0.6, Color3.fromRGB(110, 165, 105), 0.3, bh * 1.02, 0, CFrame.Angles(0, 0, 0.4))
		elseif species == "yeti" then
			for _, side in { -1, 1 } do
				part("Horn", 0.5, 1.35, 0.5, Color3.fromRGB(220, 205, 175), side * bw * 0.42, bh * 0.98, 0, CFrame.Angles(0, 0, side * -0.55))
				part("FurSkirt", 1.25, 1.5, 1.25, Color3.new(1, 1, 1), side * bw * 0.4, bh * 0.2, bd * 0.2)
			end
		elseif species == "penguin" then
			part("CaptainHat", 1.9, 0.65, 1.9, Color3.fromRGB(84, 104, 150), 0, bh * 1.02, -front * 0.2)
			part("CapBrim", 1.7, 0.2, 1, Color3.fromRGB(64, 82, 124), 0, bh * 0.95, -front - 0.35)
			for _, side in { -1, 1 } do part("Flipper", 0.55, 1.9, 1, dark, side * bw * 0.56, bh * 0.5, 0, CFrame.Angles(0, 0, side * 0.3)) end
		elseif species == "dragon" then
			for _, side in { -1, 1 } do
				part("Wing", 2.6, 0.2, 1.7, accent, side * bw * 0.72, bh * 0.82, bd * 0.3, CFrame.Angles(0, side * -0.45, side * 0.55))
				part("Horn", 0.45, 1.25, 0.45, Color3.fromRGB(240, 230, 200), side * bw * 0.34, bh * 1.0, bd * 0.1, CFrame.Angles(-0.35, 0, side * -0.4))
			end
			part("Snout", 1.35, 0.9, 1.25, accent:Lerp(Color3.new(1, 1, 1), 0.25), 0, bh * 0.5, -front - 0.4)
		elseif species == "wolf" then
			part("Muzzle", 1.25, 0.9, 1.45, accent:Lerp(Color3.new(1, 1, 1), 0.2), 0, bh * 0.5, -front - 0.5)
			part("Nose", 0.55, 0.45, 0.4, Looks.INK, 0, bh * 0.57, -front - 1.15)
			part("MoonMark", 0.65, 0.8, 0.2, Color3.fromRGB(240, 230, 180), 0, bh * 0.88, -front - 0.08)
		elseif species == "jelly" then
			for i = -2, 2 do
				for j = 0, 2 do part("Tentacle", 0.42, 0.75, 0.42, accent, i * 0.62, 0.75 - j * 0.55, math.abs(i) * 0.18 - 0.2) end
			end
			part("DomeShine", 1.25, 0.85, 0.4, Color3.new(1, 1, 1), -bw * 0.22, bh * 0.86, -front * 0.78)
		elseif species == "bear" then
			part("HoneyPot", 1.25, 1.15, 1.25, Color3.fromRGB(196, 140, 96), bw * 0.55, bh * 0.3, -front * 0.55)
			part("Honey", 1.05, 0.4, 1.05, Color3.fromRGB(232, 192, 110), bw * 0.55, bh * 0.52, -front * 0.55)
		elseif species == "fox" then
			part("Muzzle", 1.05, 0.75, 1.25, Color3.new(1, 1, 1), 0, bh * 0.48, -front - 0.42)
			part("Nose", 0.45, 0.38, 0.35, Looks.INK, 0, bh * 0.54, -front - 1.0)
		end
		-- 몬스터 종류별 장식(귀·뿔·줄무늬 등)을 실제 몸 비율로 붙입니다.
		-- 기본 귀는 빼서 장식 귀와 겹쳐 깨져 보이지 않게 했습니다.
		if style and style.deco then
			local b: Body = { m = m, w = bw * s, h = bh * s, d = bd * s, c = color, t = accent }
			for _, name in string.split(style.deco, " ") do if DECO[name] then DECO[name](b) end end
		end
	else
		Looks.ball(m, "Head", Vector3.new(2.4, 2.4, 2.4) * s, Color3.fromRGB(239, 218, 200), CFrame.new(0, 3.9 * s, 0))
		face(m, 1.1 * s, 4 * s, 1.12 * s)
		local hat = if style then style.hat else nil
		if hat == "chef" then
			Looks.ball(m, "Hat", Vector3.new(2.2, 1.1, 2.2) * s, accent, CFrame.new(0, 5.35 * s, 0))
			Looks.ball(m, "HatBand", Vector3.new(2.35, 0.45, 2.35) * s, accent, CFrame.new(0, 4.85 * s, 0))
		elseif hat == "bow" then
			for _, side in { -1, 1 } do Looks.ball(m, "Bow", Vector3.new(1, 0.7, 0.45) * s, accent, CFrame.new(side * 0.62 * s, 5.05 * s, -0.55 * s) * CFrame.Angles(0, 0, side * 0.45)) end
			Looks.ball(m, "BowKnot", Vector3.new(0.45, 0.45, 0.45) * s, color, CFrame.new(0, 5.05 * s, -0.6 * s))
		elseif hat == "cap" then
			Looks.ball(m, "Hat", Vector3.new(2.5, 0.9, 2.5) * s, color, CFrame.new(0, 4.95 * s, 0))
			Looks.ball(m, "Brim", Vector3.new(2.1, 0.28, 1.1) * s, accent, CFrame.new(0, 4.72 * s, -1.45 * s))
		elseif hat == "hood" then
			Looks.ball(m, "Hood", Vector3.new(2.9, 2.9, 2.9) * s, color, CFrame.new(0, 4 * s, 0.55 * s))
		elseif hat == "glasses" then
			for _, side in { -1, 1 } do Looks.ball(m, "Lens", Vector3.new(0.85, 0.7, 0.18) * s, accent, CFrame.new(side * 0.48 * s, 4.05 * s, -1.18 * s)) end
		elseif hat == "beret" then
			Looks.ball(m, "Hat", Vector3.new(2.7, 0.65, 2.7) * s, color, CFrame.new(0.25 * s, 5.05 * s, 0) * CFrame.Angles(0, 0, -0.14))
		elseif hat == "earmuff" then
			for _, side in { -1, 1 } do Looks.ball(m, "Muff", Vector3.new(0.55, 1, 1) * s, accent, CFrame.new(side * 1.25 * s, 3.95 * s, 0)) end
		elseif hat == "scarf" then
			Looks.ball(m, "Scarf", Vector3.new(2.5, 0.65, 2.5) * s, accent, CFrame.new(0, 2.85 * s, 0))
			Looks.ball(m, "ScarfTail", Vector3.new(0.7, 1.3, 0.3) * s, accent, CFrame.new(0.65 * s, 2.05 * s, -1.35 * s))
		elseif hat == "headband" then
			Looks.ball(m, "Band", Vector3.new(2.55, 0.5, 2.55) * s, accent, CFrame.new(0, 4.72 * s, 0))
		elseif hat == "crown" then
			for i = -1, 1 do Looks.ball(m, "Crown", Vector3.new(0.5, 0.95, 0.5) * s, accent, CFrame.new(i * 0.72 * s, 5.2 * s, 0)) end
		end
	end
	m.PrimaryPart = body
	return m
end
return Looks
