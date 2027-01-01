--!strict
--[[
	WaxCoat.luau ─ 왁뿌볼(왁스 코팅) 부수기 물리 엔진
	============================================================
	《Stretch Run Squishy》 의 말랑이 위에 '얇게 딥드립된 왁스 껍질'을 입히고,
	누른 곳에서 자연스럽게 갈라져 떨어지는 모습을 재현하는 재사용 모듈입니다.

	핵심 원리(실제 왁뿌볼 ASMR 영상 관찰):
	  1) 껍질은 균일 격자/원이 아니라 '누른 자리'에서 시작된 응력 균열로 깨진다.
	     → 임팩트 지점 (x,y) 주변에 씨앗점을 흩뿌리고, 보로노이 반평면 클립
	       (서덜랜드–호지먼)으로 조각을 잘라낸다. 중심은 촘촘하고 바깥은 큰 판.
	  2) 잘린 가장자리는 해시 기반 톱니 지터(jag)로 이웃 조각과 정확히 같은
	     이음매를 공유해 결정형(geometric) 직선이 보이지 않는다.
	  3) 2단계 분리: intact → cracked(금 감, 붙어 있음) → loose(들뜸, 살짝 기울어짐)
	     → detached(중력으로 떨어져 받침 트레이에 쌓임). 큰 조각은 떨어질 때
	     한 번 더 갈라진다(재분할).
	  4) 말랑이를 주무르면(applyInnerDeform) 옆의 왁스에 전단력이 전달되어
	     느슨해지다 갈라지거나 떨어진다.
	  5) 깨진 단면은 분필처럼 하얗게 응력 백화(stress-whitening)된다.

	렌더링: Roblox EditableMesh(상면 + 두께 옆면 압출, 파단면 흰색 정점 색)를
	먼저 시도하고, 실패하면 조각의 OBB(방향 맞춤 상자) Part 로 대체합니다.

	사용 예)
		local WaxCoat = require(path.WaxCoat)
		local wax = WaxCoat.new(ballModel, {
			silhouette = octopusOutline,   -- 로컬 XY 평면의 실루엣 폴리곤(시계/반시계 모두 허용)
			scale = 1,                     -- 스터드 단위 배율
			gravity = 60,                  -- 스터드/초^2
			trayY = -2.2,                  -- 조각이 쌓이는 바닥 높이
		})
		wax:coat("medium", "vanilla")     -- 두께 프리셋 + 색
		wax:pressAt(Vector2.new(0.4, 0.8), 1, dt) -- 누르면 깨짐
		wax:dragAt(pos, delta, dt)        -- 문지르면 벗겨짐
		wax:applyInnerDeform(center, 0.8) -- 말랑이를 주무르면 옆 왁스가 들뜸
		wax:step(dt)                      -- 매 프레임
		print(wax:getCoverage())          -- 남은 왁스 비율 0~1
		wax:reset() / wax:destroy()
--]]

local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")

--────────────────────────────────────────────────────────────
-- 1. 설정값
--────────────────────────────────────────────────────────────

export type PresetName = "thin" | "medium" | "thick"
export type PaletteName = "vanilla" | "strawberry" | "mint" | "butter" | "lavender"

export type Preset = {
	label: string,
	rScale: number, -- 임팩트 반경 배율 (얇을수록 크게 퍼짐)
	alpha: number, -- 반투명(얇을수록 속 말랑이가 살짝 비침)
	thickness: number, -- 스터드 두께(옆면)
	pitch: number, -- 소리 피치 배율(참고용)
	loosenRate: number, -- 취약도(얇을수록 잘 부서짐)
}

export type Config = {
	silhouette: { Vector2 }?, -- 로컬 XY 평면 실루엣(없으면 radiusX/Y 타원)
	radiusX: number?,
	radiusY: number?,
	scale: number?, -- 스터드 배율(실루엣 좌표 * scale)
	gravity: number?, -- 스터드/초^2 (기본 55)
	trayY: number?, -- 조각이 쌓이는 로컬 Y (기본 -radiusY*0.95)
	shardLimit: number?, -- 동적 조각 상한(기본 90)
	maxPieces: number?, -- 붙어 있는 조각 상한(기본 180)
	useEditableMesh: boolean?, -- 가능하면 EditableMesh 사용(기본 true)
	impactRadius: number?, -- 기본 임팩트 반경(로컬 단위, 기본 0.46 * min(radiusX, radiusY))
	seed: number?, -- 난수 시드
	debrisFolderName: string?,
}

export type COATPreset = Preset

local COAT: { [string]: Preset } = {
	thin = { label = "얇게 (1겹)", rScale = 1.16, alpha = 0.74, thickness = 0.055, pitch = 1.25, loosenRate = 1.25 },
	medium = { label = "보통 (2겹)", rScale = 1.00, alpha = 0.86, thickness = 0.095, pitch = 1.00, loosenRate = 1.0 },
	thick = { label = "두껍게 (3겹)", rScale = 0.84, alpha = 0.965, thickness = 0.145, pitch = 0.78, loosenRate = 0.8 },
}

local PALETTE: { [string]: Color3 } = {
	vanilla = Color3.fromHex("#F6EFE4"),
	strawberry = Color3.fromHex("#F8CBD6"),
	mint = Color3.fromHex("#BEE6DE"),
	butter = Color3.fromHex("#FBE8AE"),
	lavender = Color3.fromHex("#DACCF2"),
}

-- Jelly.luau 의 말랑이 손맛 값(참고용; 실제 변형은 OctopusWaxBall 이 담당)
local FEEL = {
	FINGER = 0.4,
	DEPTH_START = 0.2,
	DEPTH_MAX = 0.52,
	DEPTH_TIME = 0.55,
	RIM = 0.3,
	PRESS_SPEED = 16,
	RISE_TIME = 0.85,
	SPRING = 95,
	SPRING_DAMP = 7,
	PULL_SIZE = 0.44,
	PULL_MAX = 1.5,
	PULL_SPRING = 95,
	PULL_DAMP = 5.5,
	WOBBLE = 110,
	WOBBLE_DAMP = 6,
	SLOW_PART = 0.7,
}

--────────────────────────────────────────────────────────────
-- 2. 내부 타입 & 2D 기하 유틸
--────────────────────────────────────────────────────────────

type Poly = { pts: { Vector2 }, kinds: { number } } -- kinds[i] = 꼭짓점 i 로 '들어오는' 변의 종류(0=원래 겉면, 1=파단면)

type Piece = {
	id: number,
	poly: Poly,
	area: number,
	center: Vector2,
	radius: number,
	state: string, -- "intact" | "cracked" | "loose"
	ox: number,
	oy: number,
	rot: number,
	lift: number,
	loose: number,
	cool: number,
	visual: Instance?,
}

type Shard = {
	pts: { Vector2 }, -- 무게중심 기준 로컬 좌표
	kinds: { number },
	pos: Vector2,
	vel: Vector2,
	angle: number,
	angVel: number,
	area: number,
	radius: number,
	grounded: boolean,
	thickness: number,
	visual: Instance?,
}

type Crack = { pts: { Vector2 }, width: number }

local function polyArea(pts: { Vector2 }): number
	local n = #pts
	local s = 0
	for i = 1, n do
		local a = pts[i]
		local b = pts[i % n + 1]
		s += a.X * b.Y - b.X * a.Y
	end
	return s * 0.5
end

local function polyCentroid(pts: { Vector2 }): Vector2
	local n = #pts
	local a2 = 0
	local cx = 0
	local cy = 0
	for i = 1, n do
		local p = pts[i]
		local q = pts[i % n + 1]
		local f = p.X * q.Y - q.X * p.Y
		a2 += f
		cx += (p.X + q.X) * f
		cy += (p.Y + q.Y) * f
	end
	if math.abs(a2) < 1e-7 then
		return pts[1]
	end
	local a = a2 * 0.5
	return Vector2.new(cx / (6 * a), cy / (6 * a))
end

local function polyRadius(pts: { Vector2 }, c: Vector2): number
	local m = 0
	for _, p in ipairs(pts) do
		local d = (p - c).Magnitude
		if d > m then
			m = d
		end
	end
	return m
end

local function pointInPoly(x: number, y: number, pts: { Vector2 }): boolean
	local inside = false
	local n = #pts
	local j = n
	for i = 1, n do
		local pi = pts[i]
		local pj = pts[j]
		local yi, yj = pi.Y, pj.Y
		if (yi > y) ~= (yj > y) then
			if x < (pj.X - pi.X) * (y - yi) / (yj - yi) + pi.X then
				inside = not inside
			end
		end
		j = i
	end
	return inside
end

local function distSeg(px: number, py: number, ax: number, ay: number, bx: number, by: number): number
	local dx, dy = bx - ax, by - ay
	local l2 = dx * dx + dy * dy
	local t = 0
	if l2 > 1e-9 then
		t = ((px - ax) * dx + (py - ay) * dy) / l2
		t = math.clamp(t, 0, 1)
	end
	local qx, qy = ax + dx * t, ay + dy * t
	return math.sqrt((px - qx) ^ 2 + (py - qy) ^ 2)
end

local function distPointPoly(x: number, y: number, pts: { Vector2 }): number
	local m = math.huge
	local n = #pts
	local j = n
	for i = 1, n do
		local pi = pts[i]
		local pj = pts[j]
		local d = distSeg(x, y, pj.X, pj.Y, pi.X, pi.Y)
		if d < m then
			m = d
		end
		j = i
	end
	return m
end

-- 이음매 일치 톱니: 정규화(사전순)된 끝점으로 해시 → 맞닿은 두 조각이 같은 지그재그를 공유
local function hashEdge(ax: number, ay: number, bx: number, by: number, seg: number): number
	local function q(v: number): number
		return math.floor(v * 40 + 0.5)
	end
	local h = 2166136261
	local vals = { q(ax), q(ay), q(bx), q(by), seg, 7 }
	for _, v in ipairs(vals) do
		h = bit32.bxor(h, bit32.band(v, 0xFFFF))
		h = bit32.band((h * 16777619) % 4294967296, 0xFFFFFFFF)
	end
	h = bit32.bxor(h, bit32.rshift(h, 13))
	h = bit32.band((h * 2246822519) % 4294967296, 0xFFFFFFFF)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	return h / 4294967296
end

local function jagPointOnEdge(a: Vector2, b: Vector2, t: number, segIndex: number): (Vector2, number)
	-- 정규화 방향(사전순)으로 계산해야 반대 방향 변에서도 같은 점이 나온다
	local A, B, tt = a, b, t
	if A.X > B.X or (A.X == B.X and A.Y > B.Y) then
		A, B = b, a
		tt = 1 - t
	end
	local dx, dy = B.X - A.X, B.Y - A.Y
	local len = math.sqrt(dx * dx + dy * dy)
	if len < 1e-6 then
		return Vector2.new(A.X, A.Y), 1
	end
	local nx, ny = -dy / len, dx / len
	local amp = math.min(0.03 * len, 0.03)
	local off = (hashEdge(A.X, A.Y, B.X, B.Y, segIndex) * 2 - 1) * amp * 10
	local p = Vector2.new(A.X + dx * tt + nx * off, A.Y + dy * tt + ny * off)
	return p, 1
end

-- 파단면(kind 1) 변을 톱니로 세분화
local function jagPoly(poly: Poly): Poly
	local outPts: { Vector2 } = {}
	local outKinds: { number } = {}
	local n = #poly.pts
	for i = 1, n do
		local a = poly.pts[i]
		local b = poly.pts[i % n + 1]
		local kind = poly.kinds[i % n + 1] -- a→b 변의 종류는 b로 들어오는 변
		outPts[#outPts + 1] = a
		outKinds[#outKinds + 1] = poly.kinds[i]
		if kind == 1 then
			local len = (b - a).Magnitude
			local segs = math.clamp(math.floor(len / 0.16 + 0.5), 1, 3)
			for s = 1, segs do
				local t = s / (segs + 1)
				local p, k = jagPointOnEdge(a, b, t, math.floor(t * 10 + 0.5))
				outPts[#outPts + 1] = p
				outKinds[#outKinds + 1] = k
			end
		end
	end
	return { pts = outPts, kinds = outKinds }
end

-- 서덜랜드–호지먼: 반평면 nx*x+ny*y <= d 안쪽만 남김.
-- 오목한 조각이 두 덩어리로 갈라지면 클립선 위 '다리(bridge)'를 잘라 여러 조각으로 반환.
local function clipHalfPlane(poly: Poly, nx: number, ny: number, d: number): { Poly }
	local src = poly.pts
	local ks = poly.kinds
	local n = #src
	if n < 3 then
		return {}
	end
	type Node = { p: Vector2, k: number, fresh: boolean }
	local out: { Node } = {}
	local a = src[n]
	local va = nx * a.X + ny * a.Y - d
	local ka = ks[n]
	for i = 1, n do
		local b = src[i]
		local vb = nx * b.X + ny * b.Y - d
		local kb = ks[i]
		local inA = va <= 0
		local inB = vb <= 0
		if inA then
			out[#out + 1] = { p = a, k = ka, fresh = false }
		end
		if inA ~= inB then
			local t = va / (va - vb)
			out[#out + 1] = { p = a + (b - a) * t, k = 1, fresh = true }
		end
		a, va, ka = b, vb, kb
	end
	local m = #out
	if m < 3 then
		return {}
	end
	local bridges: { number } = {}
	for i = 1, m do
		local p1 = out[i]
		local q1 = out[i % m + 1]
		if p1.fresh and q1.fresh and (q1.p - p1.p).Magnitude > 0.002 then
			bridges[#bridges + 1] = i
		end
	end
	local rawParts: { { Node } } = {}
	if #bridges == 0 then
		rawParts[1] = out
	else
		for bi = 1, #bridges do
			local startIdx = bridges[bi] % m + 1
			local endIdx = bridges[bi % #bridges + 1]
			local chain: { Node } = {}
			local idx = startIdx
			local guard = 0
			while guard < m + 2 do
				guard += 1
				chain[#chain + 1] = out[idx]
				if idx == endIdx then
					break
				end
				idx = idx % m + 1
			end
			rawParts[#rawParts + 1] = chain
		end
	end
	local res: { Poly } = {}
	for _, part in ipairs(rawParts) do
		local pts: { Vector2 } = {}
		local kinds: { number } = {}
		for _, nd in ipairs(part) do
			local last = pts[#pts]
			if not last or (last - nd.p).Magnitude >= 0.002 then
				pts[#pts + 1] = nd.p
				kinds[#kinds + 1] = nd.k
			end
		end
		if #pts > 1 and (pts[1] - pts[#pts]).Magnitude < 0.002 then
			table.remove(pts)
			table.remove(kinds)
		end
		if #pts >= 3 and math.abs(polyArea(pts)) > 0.00004 then
			res[#res + 1] = { pts = pts, kinds = kinds }
		end
	end
	return res
end

local function polyFromPoints(pts: { Vector2 }, kind: number): Poly
	local kinds: { number } = {}
	for i = 1, #pts do
		kinds[i] = kind
	end
	return { pts = pts, kinds = kinds }
end

local function ellipsePoly(rx: number, ry: number, seg: number): { Vector2 }
	local pts: { Vector2 } = {}
	for i = 0, seg - 1 do
		local a = (i / seg) * math.pi * 2
		pts[#pts + 1] = Vector2.new(math.cos(a) * rx, math.sin(a) * ry)
	end
	return pts
end

--────────────────────────────────────────────────────────────
-- 3. 클래스
--────────────────────────────────────────────────────────────

local WaxCoat = {}
WaxCoat.__index = WaxCoat
WaxCoat.COAT = COAT
WaxCoat.PALETTE = PALETTE
WaxCoat.FEEL = FEEL

function WaxCoat.new(parent: Instance, config: Config?)
	local cfg: Config = config or {}
	local self: any = setmetatable({}, WaxCoat)

	self._parent = parent
	self._config = cfg
	self._scale = cfg.scale or 1
	self._gravity = cfg.gravity or 55
	self._shardLimit = cfg.shardLimit or 90
	self._maxPieces = cfg.maxPieces or 180
	self._useEditableMesh = (cfg.useEditableMesh ~= false)

	-- 실루엣
	local sil: { Vector2 }
	if cfg.silhouette and #cfg.silhouette >= 3 then
		sil = {}
		for i, p in ipairs(cfg.silhouette) do
			sil[i] = p * self._scale
		end
	else
		local rx = (cfg.radiusX or 1) * self._scale
		local ry = (cfg.radiusY or 0.9) * self._scale
		sil = ellipsePoly(rx, ry, 72)
	end
	self._silhouette = sil
	self._silArea = math.abs(polyArea(sil))
	local minR = math.huge
	for _, p in ipairs(sil) do
		local r = p.Magnitude
		if r < minR then
			minR = r
		end
	end
	self._baseRadius = math.max(0.2 * self._scale, minR * 0.55)
	self._impactRadius = cfg.impactRadius or (minR * 0.5)
	self._trayY = cfg.trayY or (-minR * 0.98)

	-- 난수 (선형 합동; 결정적 시드)
	self._rngState = (cfg.seed or 20270101) % 2147483647
	if self._rngState <= 0 then
		self._rngState = 12345
	end

	-- 상태
	self._pieces = {} :: { Piece }
	self._shards = {} :: { Shard }
	self._cracks = {} :: { Crack }
	self._pile = {} :: { number } -- 받침 트레이 열별 쌓인 높이(로컬)
	for i = 1, 24 do
		self._pile[i] = 0
	end
	self._pieceSeq = 0
	self._presetName = "medium"
	self._paletteName = "vanilla"
	self._preset = COAT.medium
	self._color = PALETTE.vanilla
	self._innerDeform = nil :: { center: Vector2, strength: number, radius: number }?

	self._folder = Instance.new("Folder")
	self._folder.Name = cfg.debrisFolderName or "WaxCoat"
	self._folder.Parent = parent

	self:coat("medium", "vanilla")
	return self
end

function WaxCoat._rand(self: any, a: number?, b: number?): number
	-- [a,b) 또는 [0,a)
	self._rngState = (self._rngState * 48271) % 2147483647
	local r = self._rngState / 2147483647
	if a == nil and b == nil then
		return r
	end
	if b == nil then
		b = a
		a = 0
	end
	return a + r * (b - a)
end

-- 난수 시드 초기화된 조각 폴리곤 생성 유틸 (로컬 단위)
function WaxCoat._makePiece(self: any, poly: Poly, state: string): Piece
	local area = math.abs(polyArea(poly.pts))
	local c = polyCentroid(poly.pts)
	self._pieceSeq += 1
	local pc: Piece = {
		id = self._pieceSeq,
		poly = poly,
		area = area,
		center = c,
		radius = polyRadius(poly.pts, c),
		state = state,
		ox = 0,
		oy = 0,
		rot = 0,
		lift = if state == "intact" then 0 else 0.5,
		loose = 0,
		cool = 0,
		visual = nil,
	}
	return pc
end

--────────────────────────────────────────────────────────────
-- 4. 코팅 / 리셋 / 제거
--────────────────────────────────────────────────────────────

function WaxCoat.coat(self: any, preset: string?, color: string?): any
	if preset && COAT[preset] then
		self._presetName = preset
	end
	if color && PALETTE[color] then
		self._paletteName = color
	end
	self._preset = COAT[self._presetName] or COAT.medium
	self._color = PALETTE[self._paletteName] or PALETTE.vanilla

	self:_clearVisuals()
	self._pieces = {}
	self._shards = {}
	self._cracks = {}
	for i = 1, #self._pile do
		self._pile[i] = 0
	end
	self._pieceSeq = 0

	local silPoly = polyFromPoints(self._silhouette, 0)
	local whole = self:_makePiece(silPoly, "intact")
	self._pieces[1] = whole
	self._rebuildVisual(whole)
	return self
end

function WaxCoat._clearVisuals(self: any)
	for _, pc in ipairs(self._pieces) do
		if pc.visual then
			pc.visual:Destroy()
			pc.visual = nil
		end
	end
	for _, sh in ipairs(self._shards) do
		if sh.visual then
			sh.visual:Destroy()
			sh.visual = nil
		end
	end
end

function WaxCoat.reset(self: any): any
	return self:coat(self._presetName, self._paletteName)
end

function WaxCoat.destroy(self: any)
	self:_clearVisuals()
	if self._folder then
		self._folder:Destroy()
		self._folder = nil
	end
end

function WaxCoat.getCoverage(self: any): number
	local a = 0
	for _, pc in ipairs(self._pieces) do
		a += pc.area
	end
	if self._silArea <= 1e-9 then
		return 0
	end
	return math.clamp(a / self._silArea, 0, 1)
end

function WaxCoat.getShardCount(self: any): number
	return #self._shards
end

function WaxCoat.getPieceCount(self: any): number
	return #self._pieces
end

function WaxCoat.setCoating(self: any, preset: string?, color: string?)
	if preset && COAT[preset] then
		self._presetName = preset
	end
	if color && PALETTE[color] then
		self._paletteName = color
	end
	self._preset = COAT[self._presetName] or COAT.medium
	self._color = PALETTE[self._paletteName] or PALETTE.vanilla
	for _, pc in ipairs(self._pieces) do
		self:_refreshVisualColor(pc)
	end
	for _, sh in ipairs(self._shards) do
		self:_refreshVisualColor(sh)
	end
end

--────────────────────────────────────────────────────────────
-- 5. 동적 파단 (보로노이 + 클립 + 톱니)
--────────────────────────────────────────────────────────────

-- 조각 하나를 (px,py) 주변 R 반경에서 임팩트 씨앗 기반 보로노이 셀로 분할
function WaxCoat._splitPieceAt(self: any, piece: Piece, px: number, py: number, R: number): { Piece }
	local seeds: { Vector2 } = { Vector2.new(px, py) }

	-- 안쪽 고리: 임팩트 바로 주변의 잘게 부서지는 조각들
	local nIn = 4 + math.floor(self:_rand(0, 3))
	local a0 = self:_rand(0, math.pi * 2)
	for i = 0, nIn - 1 do
		local ang = a0 + (i / nIn) * math.pi * 2 + self:_rand(-0.45, 0.45)
		local r = R * self:_rand(0.42, 0.95)
		seeds[#seeds + 1] = Vector2.new(px + math.cos(ang) * r, py + math.sin(ang) * r)
	end
	-- 바깥 고리 1: 임팩트 옆 중간 조각
	local nOut = 6 + math.floor(self:_rand(0, 3))
	local a1 = self:_rand(0, math.pi * 2)
	for i = 0, nOut - 1 do
		local ang = a1 + (i / nOut) * math.pi * 2 + self:_rand(-0.4, 0.4)
		local r = R * self:_rand(1.18, 1.62)
		seeds[#seeds + 1] = Vector2.new(px + math.cos(ang) * r, py + math.sin(ang) * r)
	end
	-- 바깥 고리 2: 더 먼 큰 판 (부채꼴로 길게 찢어지는 것 방지)
	local nFar = 4 + math.floor(self:_rand(0, 3))
	local a2 = self:_rand(0, math.pi * 2)
	for i = 0, nFar - 1 do
		local ang = a2 + (i / nFar) * math.pi * 2 + self:_rand(-0.5, 0.5)
		local r = R * self:_rand(1.95, 2.7)
		seeds[#seeds + 1] = Vector2.new(px + math.cos(ang) * r, py + math.sin(ang) * r)
	end

	local innerPolys: { Poly } = {}
	local outerPolys: { Poly } = {}
	for i = 1, #seeds do
		local si = seeds[i]
		local work: { Poly } = { piece.poly }
		for j = 1, #seeds do
			if j ~= i and #work > 0 then
				local sj = seeds[j]
				local nx, ny = sj.X - si.X, sj.Y - si.Y
				local d = (nx * (si.X + sj.X) + ny * (si.Y + sj.Y)) * 0.5
				local nextWork: { Poly } = {}
				for _, pl in ipairs(work) do
					local clipped = clipHalfPlane(pl, nx, ny, d)
					for _, part in ipairs(clipped) do
						nextWork[#nextWork + 1] = part
					end
				end
				work = nextWork
			end
		end
		for _, pl in ipairs(work) do
			local jp = jagPoly(pl)
			local ar = math.abs(polyArea(jp.pts))
			if ar > 0.0002 then
				local c = polyCentroid(jp.pts)
				if (c - Vector2.new(px, py)).Magnitude < R * 1.12 then
					innerPolys[#innerPolys + 1] = jp
				else
					outerPolys[#outerPolys + 1] = jp
				end
			end
		end
	end

	local out: { Piece } = {}
	for _, pl in ipairs(innerPolys) do
		local pc = self:_makePiece(pl, "loose")
		pc.ox = self:_rand(-0.012, 0.012)
		pc.oy = self:_rand(-0.01, 0.01)
		pc.rot = self:_rand(-0.04, 0.04)
		pc.lift = 0.55
		out[#out + 1] = pc
	end
	for _, pl in ipairs(outerPolys) do
		local pc = self:_makePiece(pl, "cracked")
		pc.lift = 0
		out[#out + 1] = pc
	end
	return out
end

-- 입력 (px,py)에서 발견한 조각을 깨뜨린다. opts: rImp, popProb, cracks, gentle, noChain
function WaxCoat._pressPiece(self: any, piece: Piece, px: number, py: number, opts: any?): { Piece }
	local o = opts or {}
	local idx = table.find(self._pieces, piece)
	if not idx then
		return {}
	end
	local R = (o.rImp or self._impactRadius) * (if o.usePresetScale ~= false then self._preset.rScale else 1)
	local cells = self:_splitPieceAt(piece, px, py, R)

	table.remove(self._pieces, idx)
	if piece.visual then
		piece.visual:Destroy()
		piece.visual = nil
	end
	if #cells == 0 then
		piece.state = "loose"
		piece.lift = 0.6
		table.insert(self._pieces, idx, piece)
		return {}
	end
	for _, pc in ipairs(cells) do
		if pc.state == "cracked" then
			pc.cool = if o.gentle then 1.4 else 0.45
		else
			pc.cool = 0.3
		end
		self._pieces[#self._pieces + 1] = pc
		self:_rebuildVisual(pc)
	end
	self:_addCracks(px, py, R * 1.8, o.cracks or (4 + math.floor(self:_rand(0, 3))))

	-- 중심의 들뜬(loose) 조각 중 일부를 즉시 떼어내 물리 조각으로
	local inners: { Piece } = {}
	for _, pc in ipairs(cells) do
		if pc.state == "loose" then
			inners[#inners + 1] = pc
		end
	end
	table.sort(inners, function(a, b)
		return (a.center - Vector2.new(px, py)).Magnitude < (b.center - Vector2.new(px, py)).Magnitude
	end)
	local popProb = o.popProb or 0.5
	local popped = 0
	for _, pc in ipairs(inners) do
		if popped == 0 or self:_rand() < popProb then
			self:_popPiece(pc, px, py, {
				split = (pc.area > 0.02 * self._silArea) and (self:_rand() < 0.45),
				noChain = o.noChain or false,
			})
			popped += 1
		end
	end
	return cells
end

-- 조각을 떼어내 물리 조각으로 (큰 조각은 한 번 더 갈라짐)
function WaxCoat._popPiece(self: any, pc: Piece, fx: number, fy: number, opts: any?)
	local o = opts or {}
	local idx = table.find(self._pieces, pc)
	if not idx then
		return
	end
	table.remove(self._pieces, idx)
	if pc.visual then
		pc.visual:Destroy()
		pc.visual = nil
	end
	local d = pc.center - Vector2.new(fx, fy)
	local dl = math.max(d.Magnitude, 1e-4)
	local speed = o.speed or self:_rand(0.6, 1.8)
	local polys: { Poly } = { pc.poly }
	if o.split or (pc.area > 0.024 * self._silArea and self:_rand() < 0.45) then
		local ang = self:_rand(0, math.pi * 2)
		local nx, ny = math.cos(ang), math.sin(ang)
		local dd = nx * pc.center.X + ny * pc.center.Y
		local good: { Poly } = {}
		for _, part in ipairs(clipHalfPlane(pc.poly, nx, ny, dd)) do
			local jp = jagPoly(part)
			if math.abs(polyArea(jp.pts)) > 0.0006 then
				good[#good + 1] = jp
			end
		end
		for _, part in ipairs(clipHalfPlane(pc.poly, -nx, -ny, -dd)) do
			local jp = jagPoly(part)
			if math.abs(polyArea(jp.pts)) > 0.0006 then
				good[#good + 1] = jp
			end
		end
		if #good > 0 then
			polys = good
		end
	end
	for _, pl in ipairs(polys) do
		local vx = (d.X / dl) * speed * self:_rand(0.5, 1.15)
		local vy = self:_rand(-0.4, 0.2) + (d.Y / dl) * speed * 0.25
		self:_addShardFromPoly(pl, vx, vy, self:_rand(-5, 5))
	end
	-- 이웃 들뜬 조각 연쇄
	if not o.noChain and self:_rand() < 0.5 then
		for _, other in ipairs(self._pieces) do
			if other.state == "loose" and (other.center - pc.center).Magnitude < 0.26 * self._scale + math.sqrt(other.area) then
				if self:_rand() < 0.3 then
					self:_popPiece(other, pc.center.X, pc.center.Y, { noChain = true, speed = self:_rand(0.5, 1.2) })
				end
			end
		end
	end
	self:_capShards()
end

function WaxCoat._addShardFromPoly(self: any, poly: Poly, vx: number, vy: number, va: number)
	local c = polyCentroid(poly.pts)
	local localPts: { Vector2 } = {}
	for i, p in ipairs(poly.pts) do
		localPts[i] = p - c
	end
	local area = math.abs(polyArea(poly.pts))
	local sh: Shard = {
		pts = localPts,
		kinds = poly.kinds,
		pos = c,
		vel = Vector2.new(vx, vy),
		angle = 0,
		angVel = va,
		area = area,
		radius = polyRadius(localPts, Vector2.new(0, 0)),
		grounded = false,
		thickness = self._preset.thickness,
		visual = nil,
	}
	self._shards[#self._shards + 1] = sh
	self:_rebuildShardVisual(sh)
end

function WaxCoat._capShards(self: any)
	local limit = self._shardLimit
	if #self._shards <= limit then
		return
	end
	table.sort(self._shards, function(a, b)
		if a.grounded ~= b.grounded then
			return not a.grounded
		end
		return a.area < b.area
	end)
	while #self._shards > limit do
		local sh = table.remove(self._shards, 1)
		if sh.visual then
			sh.visual:Destroy()
		end
	end
end

function WaxCoat._addCracks(self: any, px: number, py: number, maxLen: number, count: number)
	for _ = 1, count do
		local x, y = px, py
		local pts: { Vector2 } = { Vector2.new(x, y) }
		local a = self:_rand(0, math.pi * 2)
		local steps = math.clamp(math.floor(maxLen / 0.07), 4, 26)
		for _ = 1, steps do
			a += self:_rand(-0.55, 0.55)
			local st = self:_rand(0.05, 0.1)
			local nx = x + math.cos(a) * st
			local ny = y + math.sin(a) * st
			if not pointInPoly(nx, ny, self._silhouette) then
				break
			end
			x, y = nx, ny
			pts[#pts + 1] = Vector2.new(x, y)
			if #pts > 2 and self:_rand() < 0.16 then
				-- 곁가지
				local fa = a + (if self:_rand() < 0.5 then 1 else -1) * self:_rand(0.5, 1.1)
				local fx, fy = x, y
				local fp: { Vector2 } = {}
				for _ = 1, 3 + math.floor(self:_rand(0, 4)) do
					fa += self:_rand(-0.4, 0.4)
					local gx = fx + math.cos(fa) * 0.05
					local gy = fy + math.sin(fa) * 0.05
					if not pointInPoly(gx, gy, self._silhouette) then
						break
					end
					fx, fy = gx, gy
					fp[#fp + 1] = Vector2.new(fx, fy)
				end
				if #fp > 1 then
					table.insert(fp, 1, Vector2.new(x, y))
					self._cracks[#self._cracks + 1] = { pts = fp, width = self:_rand(0.006, 0.010) }
				end
			end
		end
		if #pts > 2 then
			self._cracks[#self._cracks + 1] = { pts = pts, width = self:_rand(0.007, 0.014) }
		end
	end
	while #self._cracks > 200 do
		table.remove(self._cracks, 1)
	end
end

--────────────────────────────────────────────────────────────
-- 6. 공개 조작 API
--────────────────────────────────────────────────────────────

-- 누르기. localPos: 로컬 XY(Vector2), force: 0~2(세게 누를수록 임팩트 큼)
-- 반환: "wax" (왁스가 깨짐) | "loose" (들뜬 조각이 떨어짐) | "inner" (벗겨진 말랑이) | "none"
function WaxCoat.pressAt(self: any, localPos: Vector2, force: number?, dt: number?): string
	local _ = dt
	local f = math.clamp(force or 1, 0.35, 2)
	local x, y = localPos.X, localPos.Y

	-- 1) 붙어 있는 조각 위인가?
	for i = #self._pieces, 1, -1 do
		local pc = self._pieces[i]
		if pointInPoly(x - pc.ox, y - pc.oy, pc.poly.pts) then
			if pc.state == "loose" then
				self:_popPiece(pc, x, y, { split = pc.area > 0.014 * self._silArea and self:_rand() < 0.6 })
				return "loose"
			end
			self:_pressPiece(pc, x, y, {
				rImp = self._impactRadius * (if pc.state == "intact" then 1 else 0.82) * (0.85 + 0.15 * f),
				popProb = 0.45 + 0.1 * f,
			})
			return "wax"
		end
	end
	-- 2) 벗겨진 속 말랑이
	if pointInPoly(x, y, self._silhouette) then
		return "inner"
	end
	return "none"
end

-- 지금 이 위치가 무엇인지: "wax"(붙은 왁스) | "loose"(들뜬 조각) | "inner"(벗겨진 말랑이) | "none"
function WaxCoat.hitTest(self: any, localPos: Vector2): string
	local x, y = localPos.X, localPos.Y
	for i = #self._pieces, 1, -1 do
		local pc = self._pieces[i]
		if pointInPoly(x - pc.ox, y - pc.oy, pc.poly.pts) then
			return if pc.state == "loose" then "loose" else "wax"
		end
	end
	if pointInPoly(x, y, self._silhouette) then
		return "inner"
	end
	return "none"
end

-- 문지르기: localPos 에서 delta 만큼 쓸고 지나가며 들뜬/금 간 조각을 떼어내고, 붙은 판은 작게 깨뜨림
function WaxCoat.dragAt(self: any, localPos: Vector2, delta: Vector2, dt: number?): number
	local _ = dt
	local dist = delta.Magnitude
	if dist < 1e-4 then
		return 0
	end
	local steps = math.max(1, math.ceil(dist / (0.09 * self._scale)))
	local touched = 0
	for s = 1, steps do
		local t = s / steps
		local q = localPos + delta * t
		local hits: { Piece } = {}
		for _, pc in ipairs(self._pieces) do
			if (pc.center - q).Magnitude <= pc.radius + 0.14 * self._scale then
				if pointInPoly(q.X, q.Y, pc.poly.pts) or distPointPoly(q.X, q.Y, pc.poly.pts) < 0.12 * self._scale then
					hits[#hits + 1] = pc
				end
			end
		end
		for _, pc in ipairs(hits) do
			if table.find(self._pieces, pc) then
				touched += 1
				if pc.state == "loose" then
					self:_popPiece(pc, q.X, q.Y, { split = pc.area > 0.02 * self._silArea and self:_rand() < 0.5 })
				else
					self:_pressPiece(pc, q.X, q.Y, {
						rImp = self._impactRadius * 0.7,
						popProb = 0.92,
						cracks = 1,
						gentle = true,
						noChain = false,
					})
				end
			end
		end
	end
	return touched
end

-- 말랑이를 주무르면 그 변형이 옆 왁스에 전단력으로 전달된다.
-- center: 누른 로컬 위치, strength: 0~1(누른 깊이/늘인 정도)
function WaxCoat.applyInnerDeform(self: any, center: Vector2, strength: number)
	local s = math.clamp(strength, 0, 1.5)
	if s < 0.06 then
		return
	end
	self._innerDeform = { center = center, strength = s, radius = (0.34 + 0.26 * s) * self._scale }
	local reach = (0.34 + 0.26 * s) * self._scale
	local snapshot: { Piece } = {}
	for _, pc in ipairs(self._pieces) do
		snapshot[#snapshot + 1] = pc
	end
	for _, pc in ipairs(snapshot) do
		if pc.cool <= 0 and (pc.center - center).Magnitude <= pc.radius + reach + 0.16 * self._scale then
			local edge = distPointPoly(center.X, center.Y, pc.poly.pts)
			if edge < reach then
				pc.loose += 0.16 * (1.3 + s * 2.6) * (1 - 0.4 * edge / reach) * self._preset.loosenRate * 0.25
				if pc.loose > 0.85 then
					if pc.state == "loose" or pc.area < 0.0018 * self._silArea then
						self:_popPiece(pc, center.X, center.Y, {})
					else
						self:_pressPiece(pc, center.X, center.Y, {
							rImp = self._impactRadius * 0.72,
							popProb = 1.0,
							gentle = true,
							cracks = 2,
						})
					end
				end
			end
		end
	end
end

--────────────────────────────────────────────────────────────
-- 7. 프레임 스텝 (들뜸 정착 · 조각 물리)
--────────────────────────────────────────────────────────────

function WaxCoat._pileIndex(self: any, x: number): number
	local minX = -self._baseRadius * 1.15
	local maxX = self._baseRadius * 1.15
	local n = #self._pile
	local t = (x - minX) / (maxX - minX)
	return math.clamp(math.floor(t * n) + 1, 1, n)
end

function WaxCoat._pileAt(self: any, x: number): number
	return self._pile[self:_pileIndex(x)] or 0
end

function WaxCoat._addPile(self: any, sh: Shard)
	local i0 = self:_pileIndex(sh.pos.X - sh.radius * 0.55)
	local i1 = self:_pileIndex(sh.pos.X + sh.radius * 0.55)
	local h = if sh.area > 0.02 * self._silArea then 0.055 elseif sh.area > 0.005 * self._silArea then 0.035 else 0.018
	for i = i0, i1 do
		self._pile[i] = math.min(0.9 * self._scale, (self._pile[i] or 0) + h)
	end
end

function WaxCoat._shardLowest(sh: Shard): number
	local c, s = math.cos(sh.angle), math.sin(sh.angle)
	local m = -math.huge
	for _, p in ipairs(sh.pts) do
		local y = p.X * s + p.Y * c
		if y > m then
			m = y
		end
	end
	return m
end

function WaxCoat.step(self: any, dt: number?)
	local d = math.clamp(dt or (1 / 60), 0, 0.05)

	-- 들뜬 조각의 기울기 정착
	for _, pc in ipairs(self._pieces) do
		if pc.cool > 0 then
			pc.cool = math.max(0, pc.cool - d)
		end
		if pc.state == "loose" and pc.lift < 0.995 then
			pc.lift += (1 - pc.lift) * math.min(1, d * 13)
		end
		self:_updateVisual(pc)
	end

	-- 떨어진 조각 물리
	local g = self._gravity
	local trayY = self._trayY
	local boundX = self._baseRadius * 1.12
	for _, sh in ipairs(self._shards) do
		if not sh.grounded then
			sh.vel = Vector2.new(sh.vel.X * (1 - 0.22 * d), sh.vel.Y - g * d)
			sh.angVel *= (1 - 0.35 * d)
			sh.pos += sh.vel * d
			sh.angle += sh.angVel * d
			if sh.pos.X < -boundX then
				sh.pos = Vector2.new(-boundX, sh.pos.Y)
				sh.vel = Vector2.new(math.abs(sh.vel.X) * 0.35, sh.vel.Y)
			elseif sh.pos.X > boundX then
				sh.pos = Vector2.new(boundX, sh.pos.Y)
				sh.vel = Vector2.new(-math.abs(sh.vel.X) * 0.35, sh.vel.Y)
			end
			local floorY = trayY + self:_pileAt(sh.pos.X)
			local low = self:_shardLowest(sh)
			if sh.pos.Y + low <= floorY then
				sh.pos = Vector2.new(sh.pos.X, floorY - low)
				if sh.vel.Y < -1.9 then
					sh.vel = Vector2.new(sh.vel.X * 0.72, -sh.vel.Y * 0.3)
					sh.angVel *= 0.55
				else
					sh.vel = Vector2.new(sh.vel.X * 0.5, 0)
					sh.angVel = 0
					sh.grounded = true
					self:_addPile(sh)
				end
			end
		end
		self:_updateShardVisual(sh)
	end
end

--────────────────────────────────────────────────────────────
-- 8. 시각화: EditableMesh 우선, 실패 시 OBB Part 로 대체
--────────────────────────────────────────────────────────────

function WaxCoat._sideColor(self: any): Color3
	return self._color:Lerp(Color3.new(1, 0.99, 0.96), 0.62)
end

function WaxCoat._sideShade(self: any): Color3
	return self._color:Lerp(Color3.new(0.36, 0.28, 0.24), 0.28)
end

function WaxCoat._edgeWhite(self: any): Color3
	return Color3.new(1, 0.985, 0.95)
end

function WaxCoat._obiSize(poly: Poly): (number, number, number, Vector2, Vector2)
	-- 가장 긴 변 방향을 축으로 한 OBB (center, half size, axis)
	local bestLen, ax, ay = 0, 1, 0
	local n = #poly.pts
	for i = 1, n do
		local a = poly.pts[i]
		local b = poly.pts[i % n + 1]
		local d = b - a
		local l = d.Magnitude
		if l > bestLen then
			bestLen = l
			ax, ay = d.X / math.max(l, 1e-6), d.Y / math.max(l, 1e-6)
		end
	end
	local c = polyCentroid(poly.pts)
	local minU, maxU, minV, maxV = math.huge, -math.huge, math.huge, -math.huge
	for _, p in ipairs(poly.pts) do
		local dx, dy = p.X - c.X, p.Y - c.Y
		local u = dx * ax + dy * ay
		local v = -dx * ay + dy * ax
		if u < minU then minU = u end
		if u > maxU then maxU = u end
		if v < minV then minV = v end
		if v > maxV then maxV = v end
	end
	local cu = (minU + maxU) * 0.5
	local cv = (minV + maxV) * 0.5
	local oc = Vector2.new(c.X + ax * cu - ay * cv, c.Y + ay * cu + ax * cv)
	return maxU - minU, maxV - minV, math.atan2(ay, ax), oc, Vector2.new(ax, ay)
end

function WaxCoat._tryEditableMeshPart(self: any, poly: Poly, thickness: number): Instance?
	if not self._useEditableMesh then
		return nil
	end
	local ok, result = pcall(function()
		local mesh = AssetService:CreateEditableMesh()
		if not mesh then
			error("no editable mesh")
		end
		local topColor = self._color
		local sideColor = self._sideColor()
		local edgeColor = self._edgeWhite()
		local hz = thickness * 0.5
		local n = #poly.pts
		-- 꼭짓점: 위층/아래층
		local topIds: { any } = {}
		local botIds: { any } = {}
		for i, p in ipairs(poly.pts) do
			local k = poly.kinds[i]
			local col = if k == 1 then topColor:Lerp(edgeColor, 0.85) else topColor
			local vTop = mesh:AddVertex(Vector3.new(p.X, p.Y, hz))
			mesh:SetVertexColor(vTop, col)
			local vBot = mesh:AddVertex(Vector3.new(p.X, p.Y, -hz))
			mesh:SetVertexColor(vBot, sideColor)
			topIds[i] = vTop
			botIds[i] = vBot
		end
		-- 중심 정점(부채꼴 삼각분할용): 오목 다각형도 안전하게 덮도록
		local c = polyCentroid(poly.pts)
		local vcTop = mesh:AddVertex(Vector3.new(c.X, c.Y, hz))
		mesh:SetVertexColor(vcTop, topColor)
		local vcBot = mesh:AddVertex(Vector3.new(c.X, c.Y, -hz))
		mesh:SetVertexColor(vcBot, sideColor)
		for i = 1, n do
			local j = i % n + 1
			mesh:AddTriangle(vcTop, topIds[i], topIds[j])
			mesh:AddTriangle(vcBot, botIds[j], botIds[i])
			-- 옆면(두께)
			mesh:AddTriangle(topIds[i], botIds[i], botIds[j])
			mesh:AddTriangle(topIds[i], botIds[j], topIds[j])
		end
		local meshPart = AssetService:CreateMeshPartAsync(Content.fromObject(mesh))
		meshPart.Anchored = true
		meshPart.CanCollide = false
		meshPart.CanQuery = false
		meshPart.CanTouch = false
		meshPart.Material = Enum.Material.SmoothPlastic
		meshPart.Transparency = 1 - self._preset.alpha
		meshPart.Name = "WaxPiece"
		return meshPart
	end)
	if ok and result then
		return result
	end
	return nil
end

function WaxCoat._rebuildVisual(self: any, pc: Piece)
	if pc.visual then
		pc.visual:Destroy()
		pc.visual = nil
	end
	local vis = self:_tryEditableMeshPart(pc.poly, self._preset.thickness)
	if not vis then
		-- 대체: 방향 맞춤 상자(OBB) Part
		local w, h, ang, oc = self:_obiSize(pc.poly)
		local part = Instance.new("Part")
		part.Name = "WaxPiece"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = self._color
		part.Transparency = 1 - self._preset.alpha
		part.Size = Vector3.new(math.max(0.05, w), math.max(0.05, h), self._preset.thickness)
		part.CFrame = CFrame.new(oc.X, oc.Y, 0) * CFrame.Angles(0, 0, ang)
		part.Parent = self._folder
		pc.visual = part
		pc._obbAng = ang
		pc._obbCenter = oc
		return
	end
	vis.Parent = self._folder
	vis.CFrame = CFrame.new(0, 0, 0)
	pc.visual = vis
end

function WaxCoat._rebuildShardVisual(self: any, sh: Shard)
	if sh.visual then
		sh.visual:Destroy()
		sh.visual = nil
	end
	local poly: Poly = { pts = sh.pts, kinds = sh.kinds }
	local vis = self:_tryEditableMeshPart(poly, sh.thickness)
	if not vis then
		local w, h = 0.1, 0.1
		local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
		for _, p in ipairs(sh.pts) do
			if p.X < minX then minX = p.X end
			if p.X > maxX then maxX = p.X end
			if p.Y < minY then minY = p.Y end
			if p.Y > maxY then maxY = p.Y end
		end
		w = math.max(0.05, maxX - minX)
		h = math.max(0.05, maxY - minY)
		local part = Instance.new("Part")
		part.Name = "WaxShard"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = self._color
		part.Transparency = 1 - self._preset.alpha
		part.Size = Vector3.new(w, h, sh.thickness)
		part.CFrame = CFrame.new(sh.pos.X, sh.pos.Y, 0) * CFrame.Angles(0, 0, sh.angle)
		part.Parent = self._folder
		sh.visual = part
		return
	end
	vis.Parent = self._folder
	sh.visual = vis
end

function WaxCoat._refreshVisualColor(self: any, obj: any)
	if obj.visual and obj.visual:IsA("BasePart") and not obj.visual:IsA("MeshPart") then
		(obj.visual :: any).Color = self._color
	end
end

function WaxCoat._updateVisual(self: any, pc: Piece)
	local vis = pc.visual
	if not vis then
		return
	end
	local off = if pc.state == "loose" then 1.6 + pc.lift * 2.6 else (if pc.state == "cracked" then 1.1 else 0)
	local cx = (pc._obbCenter and pc._obbCenter.X or pc.center.X) + pc.ox + off * 0.002
	local cy = (pc._obbCenter and pc._obbCenter.Y or pc.center.Y) + pc.oy - off * 0.002
	local ang = (pc._obbAng or 0) + pc.rot
	if vis:IsA("MeshPart") then
		local z = if pc.state == "loose" then 0.02 + pc.lift * 0.05 else 0
		vis.CFrame = CFrame.new(pc.ox, pc.oy, z) * CFrame.Angles(0, 0, pc.rot)
	else
		vis.CFrame = CFrame.new(cx, cy, 0) * CFrame.Angles(0, 0, ang)
	end
end

function WaxCoat._updateShardVisual(self: any, sh: Shard)
	local vis = sh.visual
	if not vis then
		return
	end
	if vis:IsA("MeshPart") then
		-- EditableMesh 조각은 로컬 원점이 무게중심 → 그대로 이동/회전
		vis.CFrame = CFrame.new(sh.pos.X, sh.pos.Y, 0) * CFrame.Angles(0, 0, sh.angle)
	else
		vis.CFrame = CFrame.new(sh.pos.X, sh.pos.Y, 0) * CFrame.Angles(0, 0, sh.angle)
	end
end

return WaxCoat
