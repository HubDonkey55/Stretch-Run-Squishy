--!strict
--[[
	OctopusWaxBall.luau ─ 문어 말랑이 왁뿌볼 (Roblox)
	============================================================
	《Stretch Run Squishy》 에 바로 넣을 수 있는 '복숭아색 문어 말랑이 + 왁스 코팅' 조합입니다.

	  · 안쪽 말랑이: Jelly.luau 와 같은 FEEL 값(FINGER, DEPTH_START, DEPTH_MAX, DEPTH_TIME,
	    RIM, RISE_TIME, SPRING, SPRING_DAMP, PULL_SIZE, PULL_MAX, PULL_SPRING, PULL_DAMP,
	    WOBBLE, WOBBLE_DAMP, SLOW_PART=0.7)으로 누르면 들어가고 늦게 차오르며,
	    잡아당기면 늘어났다가 출렁이며 돌아옵니다.
	  · 문어 조형: 복숭아색 몸통 + 발 8개 + 윤기 나는 짙은 갈색 눈 + 흰 눈동자 반짝임 +
	    볼터치 + 오므린 'O' 입.
	  · 바깥 껍질: WaxCoat.luau — 누른 곳에서 자연스럽게 갈라져 떨어지는 왁스 코팅.

	《Stretch Run Squishy》 연동 (main / main-wwaih2 의 MeshBody.luau):
	  MeshBody.luau 안에서 이 모듈을 require 해 말랑이 모델을 만들고, 터치 입력을
	  pressAt / dragAt / release 로 넘겨 주면 됩니다.

		local OctopusWaxBall = require(script.Parent.OctopusWaxBall)
		local octo = OctopusWaxBall.new(folder, { size = 4, preset = "medium", color = "vanilla" })
		-- 터치 시작: octo:pressAt(Vector2.new(localX, localY), 1, dt)  → "wax" | "loose" | "inner" | "none"
		-- 드래그    : octo:dragAt(Vector2.new(localX, localY), Vector2.new(dx, dy), dt)
		-- 손 뗌     : octo:release()
		-- 매 프레임 : octo:step(dt)
		-- 남은 왁스 : octo:getCoverage() (0~1)
		-- 새로 입히기: octo:setCoating("thick", "strawberry") / octo:reset()

	좌표 규약: 모든 입력 localPos 는 모델 로컬 XY 평면(정면 z=0, x 오른쪽, y 위)입니다.
	모델을 캐릭터 앞에 놓을 때는 모델의 CFrame을 그대로 쓰고, 레이캐스트 히트 위치를
	model:PointToObjectSpace(hit.Position) 로 바꿔 Vector2.new(p.X, p.Y) 를 넘기면 됩니다.
--]]

local WaxCoat = require(script.Parent.WaxCoat)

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

export type Config = {
	size: number?, -- 몸통 지름(스터드). 기본 4
	preset: string?, -- "thin" | "medium" | "thick"
	color: string?, -- "vanilla" | "strawberry" | "mint" | "butter" | "lavender"
	gravity: number?, -- 조각 낙하 가속(스터드/초^2). 기본 55
	seed: number?,
	useEditableMesh: boolean?,
	bodyColor: Color3?,
	debrisFolderName: string?,
}

local OctopusWaxBall = {}
OctopusWaxBall.__index = OctopusWaxBall
OctopusWaxBall.FEEL = FEEL

--────────────────────────────────────────────────────────────
-- 1. 조형 유틸
--────────────────────────────────────────────────────────────

local function newBall(name: string, parent: Instance, color: Color3, size: Vector3, pos: Vector3, reflectance: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = size
	p.Position = pos
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Reflectance = reflectance or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- 문어 실루엣(로컬 XY, 시계 방향) — 몸통 타원 + 발 8개가 만드는 굴곡
local function buildOctopusSilhouette(R: number): { Vector2 }
	local pts: { Vector2 } = {}
	local N = 96
	for i = 0, N - 1 do
		local a = (i / N) * math.pi * 2
		local x = math.cos(a)
		local y = math.sin(a)
		-- 몸통(둥근 돔) + 아래쪽 발 굴곡
		local r = 1.0
		if y < -0.18 then
			-- 아래 절반: 발이 8개 뻗친 물결
			local wave = math.abs(math.sin((a - math.pi) * 4))
			r = 0.86 + 0.14 * wave
			-- 아래로 살짝 더 볼록
			r += 0.02
		else
			-- 위쪽 돔은 매끈한 타원
			r = 1.0
		end
		pts[#pts + 1] = Vector2.new(x * R * r * 1.06, y * R * r * 0.92 + R * 0.05)
	end
	return pts
end

--────────────────────────────────────────────────────────────
-- 2. 생성
--────────────────────────────────────────────────────────────

function OctopusWaxBall.new(parent: Instance, config: Config?)
	local cfg: Config = config or {}
	local self: any = setmetatable({}, OctopusWaxBall)

	local size = cfg.size or 4
	local R = size * 0.5 -- 반지름
	self._R = R
	self._size = size

	local model = Instance.new("Model")
	model.Name = "OctopusWaxBall"
	model.Parent = parent
	self._model = model

	local peach = cfg.bodyColor or Color3.fromRGB(240, 157, 144)
	local peachLight = peach:Lerp(Color3.new(1, 0.93, 0.9), 0.22)
	local peachDark = peach:Lerp(Color3.new(0.78, 0.45, 0.40), 0.28)

	-- ── 몸통 ──
	self._bodyBase = Vector3.new(R * 1.06, R * 0.96, R * 0.98)
	local body = newBall("Body", model, peach, self._bodyBase, Vector3.new(0, R * 0.06, 0), 0.04)
	self._body = body

	-- ── 발 8개 (아래쪽 부채꼴로 뻗침) ──
	local tentacles: { Part } = {}
	local tentBase: { Vector3 } = {}
	local tentCount = 8
	for i = 1, tentCount do
		local t = (i - 1) / (tentCount - 1) -- 0..1
		local ang = math.rad(202 + t * 136) -- 202° ~ 338° (왼쪽 아래 → 오른쪽 아래)
		local dist = R * 0.66
		local px = math.cos(ang) * dist
		local py = math.sin(ang) * dist + R * 0.02
		local sz = Vector3.new(R * 0.42, R * 0.34, R * 0.40)
		local col = if i % 2 == 0 then peach else peachLight
		local part = newBall("Tentacle" .. i, model, col, sz, Vector3.new(px, py, R * 0.06), 0.03)
		tentacles[i] = part
		tentBase[i] = Vector3.new(px, py, R * 0.06)
	end
	self._tentacles = tentacles
	self._tentBase = tentBase

	-- ── 얼굴 (정면 +Z) ──
	local faceZ = R * 0.455
	-- 눈: 짙은 갈색 윤기 구슬
	self._eyeL = newBall("EyeL", model, Color3.fromRGB(52, 34, 28), Vector3.new(R * 0.20, R * 0.205, R * 0.16), Vector3.new(-R * 0.215, R * 0.07, faceZ), 0.35)
	self._eyeR = newBall("EyeR", model, Color3.fromRGB(52, 34, 28), Vector3.new(R * 0.20, R * 0.205, R * 0.16), Vector3.new(R * 0.215, R * 0.07, faceZ), 0.35)
	-- 흰 눈동자 반짝임(캐치라이트)
	self._glintL = newBall("GlintL", model, Color3.fromRGB(255, 255, 255), Vector3.new(R * 0.062, R * 0.062, R * 0.05), Vector3.new(-R * 0.245, R * 0.118, faceZ + R * 0.075), 0)
	self._glintR = newBall("GlintR", model, Color3.fromRGB(255, 255, 255), Vector3.new(R * 0.062, R * 0.062, R * 0.05), Vector3.new(R * 0.185, R * 0.118, faceZ + R * 0.075), 0)
	-- 볼터치
	local blushCol = Color3.fromRGB(247, 158, 150)
	self._blushL = newBall("BlushL", model, blushCol, Vector3.new(R * 0.20, R * 0.12, R * 0.05), Vector3.new(-R * 0.42, -R * 0.12, R * 0.355), 0)
	self._blushL.Transparency = 0.38
	self._blushR = newBall("BlushR", model, blushCol, Vector3.new(R * 0.20, R * 0.12, R * 0.05), Vector3.new(R * 0.42, -R * 0.12, R * 0.355), 0)
	self._blushR.Transparency = 0.38
	-- 오므린 'O' 입
	self._mouthRing = newBall("MouthRing", model, Color3.fromRGB(252, 214, 205), Vector3.new(R * 0.165, R * 0.155, R * 0.09), Vector3.new(0, -R * 0.115, R * 0.44), 0)
	self._mouthDot = newBall("MouthDot", model, Color3.fromRGB(232, 150, 138), Vector3.new(R * 0.07, R * 0.07, R * 0.05), Vector3.new(0, -R * 0.115, R * 0.475), 0)

	-- ── 왁스 코팅 껍질 (WaxCoat) ──
	local silhouette = buildOctopusSilhouette(R)
	self._silhouette = silhouette
	self._wax = WaxCoat.new(model, {
		silhouette = silhouette,
		scale = 1,
		gravity = cfg.gravity or 55,
		trayY = -R * 1.72,
		seed = cfg.seed or 20270101,
		useEditableMesh = cfg.useEditableMesh,
		debrisFolderName = cfg.debrisFolderName or "WaxDebris",
	})
	self._wax:coat(cfg.preset or "medium", cfg.color or "vanilla")

	-- ── 말랑이 변형 상태 (Jelly FEEL) ──
	self._dent = { x = 0, y = 0, fast = 0, fastV = 0, slow = 0, active = false }
	self._pull = { ox = 0, oy = 0, vx = 0, vy = 0, tx = 0, ty = 0, active = false }
	self._pullOrigin = Vector2.new(0, 0)

	return self
end

--────────────────────────────────────────────────────────────
-- 3. 코팅 제어
--────────────────────────────────────────────────────────────

function OctopusWaxBall.setCoating(self: any, preset: string?, color: string?)
	self._wax:coat(preset, color)
end

function OctopusWaxBall.restyle(self: any, preset: string?, color: string?)
	self._wax:setCoating(preset, color)
end

function OctopusWaxBall.reset(self: any)
	self._dent = { x = 0, y = 0, fast = 0, fastV = 0, slow = 0, active = false }
	self._pull = { ox = 0, oy = 0, vx = 0, vy = 0, tx = 0, ty = 0, active = false }
	self._wax:reset()
end

function OctopusWaxBall.getCoverage(self: any): number
	return self._wax:getCoverage()
end

function OctopusWaxBall.getShardCount(self: any): number
	return self._wax:getShardCount()
end

--────────────────────────────────────────────────────────────
-- 4. 입력 (누르기 · 문지르기 · 늘이기)
--────────────────────────────────────────────────────────────

function OctopusWaxBall._startDent(self: any, localPos: Vector2)
	local d = self._dent
	d.x = localPos.X
	d.y = localPos.Y
	d.active = true
	if d.fast < 0.05 then
		d.fast = 0.06
		d.slow = 0.02
	end
end

-- 손가락을 댄 순간. 반환: "wax" | "loose" | "inner" | "none"
function OctopusWaxBall.pressAt(self: any, localPos: Vector2, force: number?, dt: number?): string
	local res = self._wax:pressAt(localPos, force or 1, dt)
	if res == "inner" then
		self:_startDent(localPos)
	end
	return res
end

-- 손가락을 끈 동안. 왁스 위면 문질러 벗겨내고, 벗겨진 말랑이면 잡아 늘인다.
-- 반환: "wax" | "inner" | "none"
function OctopusWaxBall.dragAt(self: any, localPos: Vector2, delta: Vector2, dt: number?): string
	local touched = self._wax:dragAt(localPos, delta, dt)
	if touched > 0 then
		return "wax"
	end
	local hit = self._wax:hitTest(localPos)
	if hit == "wax" or hit == "loose" then
		self._wax:pressAt(localPos, 1, dt)
		return "wax"
	end
	if hit == "inner" or hit == "none" then
		-- 실루엣 안이면 늘이기 시작
		if hit == "inner" then
			local d = self._dent
			d.x = localPos.X
			d.y = localPos.Y
			d.active = true
			if not self._pull.active then
				self._pullOrigin = localPos
				self._pull.active = true
				self._pull.tx = 0
				self._pull.ty = 0
			end
			-- 당긴 거리(최대 PULL_MAX * 반지름 * 0.5)
			local maxPull = FEEL.PULL_MAX * self._R * 0.42
			local off = localPos - self._pullOrigin
			local m = off.Magnitude
			if m > maxPull then
				off = off.Unit * maxPull
			end
			self._pull.tx = off.X
			self._pull.ty = off.Y
			-- 주무르는 전단이 옆 왁스를 들뜨게 함
			local depth = math.clamp(self._dent.fast + self._dent.slow, 0.08, 0.8)
			self._wax:applyInnerDeform(localPos, depth)
			self._wax:applyInnerDeform(localPos + delta * 0.5, depth * 0.8)
			return "inner"
		end
	end
	return "none"
end

function OctopusWaxBall.release(self: any)
	self._dent.active = false
	self._pull.active = false
	self._pull.tx = 0
	self._pull.ty = 0
end

--────────────────────────────────────────────────────────────
-- 5. 스텝: FEEL 스프링 + 말랑이 변형 + 왁스 물리
--────────────────────────────────────────────────────────────

function OctopusWaxBall.step(self: any, dt: number?)
	local d = math.clamp(dt or (1 / 60), 0, 0.05)
	local dent = self._dent
	local pull = self._pull

	-- 누른 깊이: 빠른 스프링(SPRING/SPRING_DAMP) + 천천히 차오르는 몫(SLOW_PART/RISE_TIME)
	local fastTarget = if dent.active then FEEL.DEPTH_MAX * (1 - FEEL.SLOW_PART) else 0
	local slowTarget = if dent.active then FEEL.DEPTH_MAX * FEEL.SLOW_PART else 0
	local acc = (fastTarget - dent.fast) * FEEL.SPRING - dent.fastV * FEEL.SPRING_DAMP
	dent.fastV += acc * d
	dent.fast += dent.fastV * d
	dent.slow += (slowTarget - dent.slow) * math.min(1, d / FEEL.RISE_TIME)
	local depth = math.clamp(dent.fast + dent.slow, 0, 1)

	-- 잡아당김: PULL_SPRING / PULL_DAMP, 놓으면 WOBBLE / WOBBLE_DAMP 로 출렁 복귀
	local pk = if pull.active then FEEL.PULL_SPRING else FEEL.WOBBLE
	local pd = if pull.active then FEEL.PULL_DAMP else FEEL.WOBBLE_DAMP
	pull.vx += ((pull.tx - pull.ox) * pk - pull.vx * pd) * d
	pull.ox += pull.vx * d
	pull.vy += ((pull.ty - pull.oy) * pk - pull.vy * pd) * d
	pull.oy += pull.vy * d

	-- 말랑이 실루엣 변형 반영 (몸통 눌림/부풀림, 발 벌어짐)
	local R = self._R
	local squash = 1 - depth * 0.10
	local bulge = 1 + depth * 0.055
	local body = self._body
	if body then
		body.Size = Vector3.new(self._bodyBase.X * bulge, self._bodyBase.Y * squash, self._bodyBase.Z * bulge)
		local pullShift = Vector2.new(pull.ox, pull.oy)
		body.Position = Vector3.new(pullShift.X * 0.25, R * 0.06 * squash + pullShift.Y * 0.25, 0)
	end
	for i, part in ipairs(self._tentacles) do
		local base = self._tentBase[i]
		local spread = 1 + depth * 0.05 + 0.04 * (1 - squash) * 4
		local px = base.X * spread
		local py = base.Y - depth * R * 0.02
		part.Position = Vector3.new(px, py, base.Z)
		part.Size = Vector3.new(R * 0.42 * bulge, R * 0.34 * squash, R * 0.40 * bulge)
	end
	-- 얼굴 부품은 몸통 눌림에 맞춰 살짝 따라 내려감
	local faceDrop = R * 0.02 * depth
	local faceShift = pull.oy * 0.25
	if self._eyeL then
		self._eyeL.Position = Vector3.new(self._eyeL.Position.X, R * 0.07 - faceDrop + faceShift, R * 0.455)
	end
	if self._eyeR then
		self._eyeR.Position = Vector3.new(self._eyeR.Position.X, R * 0.07 - faceDrop + faceShift, R * 0.455)
	end

	-- 주무르는 동안 옆 왁스에 전단 전달
	if dent.active and depth > 0.06 then
		self._wax:applyInnerDeform(Vector2.new(dent.x, dent.y), depth)
	end

	self._wax:step(d)
end

function OctopusWaxBall.destroy(self: any)
	if self._wax then
		self._wax:destroy()
		self._wax = nil
	end
	if self._model then
		self._model:Destroy()
		self._model = nil
	end
end

return OctopusWaxBall
