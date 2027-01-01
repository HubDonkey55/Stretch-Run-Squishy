--!strict
-- 문어 말랑이(복숭아색 납작 문어) 3D 말랑이 몸.
-- src/client/Jelly.luau 의 FEEL 값과 계산(누르면 쑥 들어가고, 당기면 늘어났다 출렁이며 돌아옵니다)을 그대로 쓰고,
-- 공 모양 대신 문어 모양(동그란 머리 + 바닥으로 뻗은 촉수 8개)으로 EditableMesh 를 빚습니다.
-- 눈(진한 갈색 + 흰 반짝이)과 오므린 "O" 입은 표면의 가장 가까운 점을 따라 움직입니다(nearest/moved).
-- SquishView.client.luau 에서 Jelly.new 대신 OctopusJelly.new 를 쓰면 그대로 바꿔 끼울 수 있습니다.
-- 얼굴은 문어의 -Z 쪽(Part 의 LookVector 방향)을 봅니다. 도감은 카메라 쪽으로 얼굴을 돌려 세우면 됩니다.
-- 주의: 이 파일은 로블록스 스튜디오에서 F5 로 아직 확인하지 않았습니다. (assets/octopus-squishy/README.md 참고)

local AssetService = game:GetService("AssetService")

local OctopusJelly = {}

-- 누르기·당기기의 느낌 값: src/client/Jelly.luau 와 같은 값입니다.
local FEEL = {
	FINGER = 0.4, DEPTH_START = 0.2, DEPTH_MAX = 0.52, DEPTH_TIME = 0.55, RIM = 0.3, PRESS_SPEED = 16, RISE_TIME = 0.85,
	SPRING = 95, SPRING_DAMP = 7, PULL_SIZE = 0.44, PULL_MAX = 1.5, PULL_SPRING = 95, PULL_DAMP = 5.5, WOBBLE = 110, WOBBLE_DAMP = 6,
}
local SLOW_PART = 0.7 -- 자국 중 천천히 차오르는 몫
OctopusJelly.FEEL = FEEL
OctopusJelly.SLOW_PART = SLOW_PART

-- 들고 달리기(SoftBody.luau)의 출렁임 값: 문어를 양끝에서 잡고 달릴 때 그대로 씁니다.
local CARRY_FEEL = {
	GRIP = 0.24, TIP = 0.2, WOBBLE = 210, WOBBLE_DAMP = 5.5, SPREAD = 620, STEP = 1.5, SNAP = 0.55, SAG = 0.16,
}
OctopusJelly.CARRY_FEEL = CARRY_FEEL

-- 사진(복숭아색 문어 말랑이)에서 뽑은 색입니다.
local COLORS = {
	BODY = Color3.fromRGB(248, 166, 153),
	BLUSH = Color3.fromRGB(239, 132, 121),
	EYE = Color3.fromRGB(59, 34, 29),
	GLINT = Color3.fromRGB(255, 255, 255),
	MOUTH = Color3.fromRGB(246, 183, 172),
	MOUTH_IN = Color3.fromRGB(233, 144, 132),
}
OctopusJelly.COLORS = COLORS

local DETAIL = 8 -- 점 개수 = 10 x DETAIL^2 + 2 (642개), Jelly.luau 와 같은 격자
local BOUND = 3.6 -- 메시를 처음 만들 때의 반지름(스터드). 도감에 띄운 말랑이보다 조금 크게
local TENTACLES = 8 -- 촉수 8개
local FLOOR = 0.86 -- 바닥에 닿는 높이(반지름 대비)
local FACE_LIFT = 0.012 -- 얼굴 부품을 표면에 살짝 박는 깊이(반지름 대비)
local EYE_R_K = 0.118 -- 눈 반지름(반지름 대비)
local GLINT_K = 0.038 -- 눈 반짝이 반지름(반지름 대비)
local MOUTH_RING_K = 0.080 -- 입 오므린 링의 바깥 반지름(반지름 대비)
local MOUTH_TUBE_K = 0.060 -- 입 링의 굵기(반지름 대비)
local MOUTH_IN_K = 0.048 -- 입 안쪽 작은 오목(반지름 대비)

-- 얼굴 부위의 방향(단위 구 위, 얼굴은 -Z)
local EYE_L = Vector3.new(-0.36, 0.11, -0.925).Unit
local EYE_R = Vector3.new(0.36, 0.11, -0.925).Unit
local MOUTH_DIR = Vector3.new(0.0, -0.035, -1.0).Unit
local CHEEK_L = Vector3.new(-0.56, -0.02, -0.83).Unit
local CHEEK_R = Vector3.new(0.56, -0.02, -0.83).Unit

-- 고르게 나눈 공 (Jelly.luau 와 같은 격자)
local function sphere(): ({ Vector3 }, { { number } })
	local g = (1 + math.sqrt(5)) / 2
	local corner = { { -1, g, 0 }, { 1, g, 0 }, { -1, -g, 0 }, { 1, -g, 0 }, { 0, -1, g }, { 0, 1, g }, { 0, -1, -g }, { 0, 1, -g }, { g, 0, -1 }, { g, 0, 1 }, { -g, 0, -1 }, { -g, 0, 1 } }
	local face = { { 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 }, { 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 },
		{ 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 }, { 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 } }
	local points: { Vector3 }, faces: { { number } }, seen: { [string]: number } = {}, {}, {}
	local function add(p: Vector3): number
		local key = string.format("%d_%d_%d", math.round(p.X * 1000), math.round(p.Y * 1000), math.round(p.Z * 1000))
		if not seen[key] then
			table.insert(points, p.Unit)
			seen[key] = #points
		end
		return seen[key]
	end
	for _, f in face do
		local a, b, c = Vector3.new(unpack(corner[f[1]])), Vector3.new(unpack(corner[f[2]])), Vector3.new(unpack(corner[f[3]]))
		local grid: { { number } } = {}
		for i = 0, DETAIL do
			grid[i] = {}
			for j = 0, DETAIL - i do grid[i][j] = add(a + (b - a) * (i / DETAIL) + (c - a) * (j / DETAIL)) end
		end
		for i = 0, DETAIL - 1 do
			for j = 0, DETAIL - 1 - i do
				table.insert(faces, { grid[i][j], grid[i + 1][j], grid[i][j + 1] })
				if j < DETAIL - 1 - i then table.insert(faces, { grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1] }) end
			end
		end
	end
	return points, faces
end

-- 공 위의 점 d(단위 벡터)를 문어 모양의 점으로 바꿉니다. radii 는 몸의 반지름(스터드)입니다.
-- 위쪽은 두툼한 돔 머리, 아래쪽은 촉수 8개가 방사형으로 퍼진 넓은 밑단이고 바닥은 평평합니다.
local function shapeOf(d: Vector3, radii: Vector3): Vector3
	local x, y, z = d.X, d.Y, d.Z
	local px, py, pz = x * radii.X, y * radii.Y, z * radii.Z
	local below = math.clamp((0.20 - y) / 0.85, 0, 1) -- 0 = 머리, 1 = 바닥
	if below > 0 then
		local theta = math.atan2(z, x)
		local lobe = 0.5 + 0.5 * math.cos(theta * TENTACLES) -- 촉수 8갈래 (마디 사이는 오목)
		local bulge = 1 + below * (0.34 * lobe + 0.10) -- 촉수는 바깥으로 퍼지고
		local waist = 1 - below * (1 - lobe) * 0.10 -- 촉수 사이 홈은 살짝 들어갑니다
		px *= bulge * waist
		pz *= bulge * waist
		py -= below * lobe * radii.Y * 0.08 -- 촉수 끝은 아래로 살짝 말립니다
	end
	-- 머리 꼭대기는 살짝 넓게, 얼굴 쪽(-Z)은 아주 조금 납작하게
	local top = math.max(0, y)
	px *= 1 + 0.05 * top
	pz *= 1 - 0.03 * top * (1 + z * -0.5)
	-- 바닥에 닿은 부분은 평평하게 눌러 앉힙니다
	local floorY = -radii.Y * FLOOR
	if py < floorY then py = floorY + (py - floorY) * 0.12 end
	return Vector3.new(px, py, pz)
end

-- 얼굴 방향(단위 벡터)에서 가장 가까운 격자 점의 번호
local function nearestDir(dirs: { Vector3 }, p: Vector3): number
	local best, near = 1, math.huge
	for i, other in dirs do
		local gap = (other - p).Magnitude
		if gap < near then best, near = i, gap end
	end
	return best
end

-- 볼터치 진하기(0~1): 양쪽 볼 방향에서 가까울수록 진합니다
local function blushOf(d: Vector3): number
	local a1 = math.acos(math.clamp(d:Dot(CHEEK_L), -1, 1))
	local a2 = math.acos(math.clamp(d:Dot(CHEEK_R), -1, 1))
	return math.clamp(math.exp(-(a1 / 0.30) ^ 2) + math.exp(-(a2 / 0.30) ^ 2), 0, 1)
end

-- 메시를 못 만드는 기기에서 쓰는 몸: 문어 모양 공들로 대신합니다. 움푹한 자국은 없지만 누르고 당기는 느낌은 같습니다.
local function plainBody(parent: Instance): any
	local folder = Instance.new("Folder")
	folder.Name = "OctopusJelly"
	local bodyParts: { any } = {} -- { part, pos(Vector3, 반지름 1 기준), size(Vector3, 반지름 1 기준) }
	local faceParts: { any } = {} -- { part, pos, size, rot(CFrame), color, material }
	local function ball(name: string, color: Color3, material: Enum.Material): Part
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Material = name, Vector3.one, color, material
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		p.Parent = folder
		return p
	end
	local head = ball("Head", COLORS.BODY, Enum.Material.SmoothPlastic)
	table.insert(bodyParts, { part = head, pos = Vector3.new(0, -0.14, 0), size = Vector3.new(1.78, 1.80, 1.72) })
	for k = 1, TENTACLES do
		local a = (k - 1) / TENTACLES * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local t = ball("Tentacle", COLORS.BODY, Enum.Material.SmoothPlastic)
		table.insert(bodyParts, { part = t, pos = Vector3.new(dir.X * 0.72, -0.70, dir.Z * 0.72), size = Vector3.new(0.56, 0.36, 0.56) })
	end
	local function faceBall(name: string, color: Color3, material: Enum.Material, pos: Vector3, size: Vector3): Part
		local p = ball(name, color, material)
		table.insert(faceParts, { part = p, pos = pos, size = size, rot = CFrame.new(), color = color, material = material })
		return p
	end
	for _, side in { -1, 1 } do
		local ex = side * 0.31
		faceBall("Eye", COLORS.EYE, Enum.Material.SmoothPlastic, Vector3.new(ex, 0.06, -0.80), Vector3.one * (EYE_R_K * 2))
		faceBall("Glint", COLORS.GLINT, Enum.Material.Neon, Vector3.new(ex - side * 0.030, 0.06 + 0.036, -0.80 - 0.085), Vector3.one * (GLINT_K * 2))
	end
	local mouthPart = ball("MouthRing", COLORS.MOUTH, Enum.Material.SmoothPlastic)
	do
		local m = mouthPart:FindFirstChildOfClass("SpecialMesh") :: any
		if m then
			m.MeshType = Enum.MeshType.Torus
			m.Scale = Vector3.new(MOUTH_RING_K * 2, MOUTH_TUBE_K * 2, MOUTH_RING_K * 2)
		end
		table.insert(faceParts, { part = mouthPart, pos = Vector3.new(0, -0.02, -0.86), size = Vector3.one, rot = CFrame.Angles(math.rad(-90), 0, 0), color = COLORS.MOUTH, material = Enum.Material.SmoothPlastic })
		local inner = faceBall("MouthIn", COLORS.MOUTH_IN, Enum.Material.SmoothPlastic, Vector3.new(0, -0.02, -0.845), Vector3.one * (MOUTH_IN_K * 2))
		inner.Name = "MouthIn"
	end
	local plain: any = {}
	local radii = Vector3.one
	function plain.show(color: Color3, material: Enum.Material, visible: boolean)
		for _, b in bodyParts do
			(b.part :: Part).Color, (b.part :: Part).Material = color, material
		end
		folder.Parent = if visible then parent else nil
	end
	function plain.hide() folder.Parent = nil end
	function plain.attach(newRadii: Vector3)
		radii = newRadii
		for _, b in bodyParts do
			(b.part :: Part).Size = (b.size :: Vector3) * newRadii
		end
		for _, f in faceParts do
			(f.part :: Part).Size = (f.size :: Vector3) * newRadii.X
		end
	end
	-- low, high: 몸의 끝점. dent: 누른 깊이(0~1)와 방향. from, offset: 당기는 자리와 늘어난 거리
	function plain.draw(at: CFrame, low: Vector3, high: Vector3, dent: Vector3, from: Vector3?, offset: Vector3, size: number): (Vector3, Vector3)
		local shrink = Vector3.new(1 - math.abs(dent.X) * 0.55, 1 - math.abs(dent.Y) * 0.55, 1 - math.abs(dent.Z) * 0.55)
		local grow = 1 / (shrink.X * shrink.Y * shrink.Z) ^ (1 / 3) -- 눌린 만큼 다른 쪽이 부풉니다
		local full = (high - low) * shrink * grow
		local middle = (low + high) / 2
		local center = Vector3.new(middle.X, low.Y + full.Y / 2, middle.Z)
		local twice = radii * 2
		local sc = Vector3.new(full.X / twice.X, full.Y / twice.Y, full.Z / twice.Z) -- 축마다 늘고 주는 배율
		local mean = (sc.X + sc.Y + sc.Z) / 3
		for _, b in bodyParts do
			local pos = (b.pos :: Vector3) * radii
			local world = center + Vector3.new(pos.X * sc.X, pos.Y * sc.Y, pos.Z * sc.Z)
			local pullWeight = 0
			if from then
				local gap = (pos - from).Magnitude / math.max(0.05, FEEL.PULL_SIZE * size)
				pullWeight = 1 / (1 + gap * gap) ^ 2
				world += offset * pullWeight
			end
			local part = b.part :: Part
			part.Size = (b.size :: Vector3) * radii * sc
			part.CFrame = at * CFrame.new(world)
		end
		for _, f in faceParts do
			local pos = (f.pos :: Vector3) * radii
			local world = center + Vector3.new(pos.X * sc.X, pos.Y * sc.Y, pos.Z * sc.Z)
			if from then
				local gap = (pos - from).Magnitude / math.max(0.05, FEEL.PULL_SIZE * size)
				world += offset * (1 / (1 + gap * gap) ^ 2)
			end
			local part = f.part :: Part
			part.Size = (f.size :: Vector3) * radii.X * mean
			part.CFrame = at * CFrame.new(world) * (f.rot :: CFrame)
		end
		return full, center
	end
	return plain
end

type Touch = { from: Vector3, way: Vector3, dir: Vector3, age: number, depth: number, lifted: boolean }
type Pull = { from: Vector3, way: Vector3, look: Vector3, dir: Vector3, grip: { number }, share: number, offset: Vector3, speed: Vector3, held: boolean }

-- 광선이 말랑이에 닿는 방향과 거리. margin은 살짝 벗어나도 닿은 것으로 볼 여유
function OctopusJelly.aim(from: Vector3, way: Vector3, radii: Vector3, margin: number): (Vector3?, number)
	local o, d = Vector3.new(from.X / radii.X, from.Y / radii.Y, from.Z / radii.Z), Vector3.new(way.X / radii.X, way.Y / radii.Y, way.Z / radii.Z)
	local long = d.Magnitude
	d = d.Unit
	local along = -o:Dot(d)
	local closest = o + d * along
	local miss = closest.Magnitude
	if along < 0 or miss > margin then return nil, 0 end
	if miss >= 0.97 then return closest.Unit, along / long end
	local hit = along - math.sqrt(1 - miss * miss)
	return (o + d * hit).Unit, hit / long
end

-- plain이면 메시 없이 만듭니다(항상 성공). 아니면 문어 메시를 만들고, 메모리가 모자라면 nil을 돌려줍니다.
function OctopusJelly.new(parent: Instance, plain: boolean?): any
	local mesh = if plain then nil else AssetService:CreateEditableMesh() :: any
	if not mesh and not plain then return nil end
	local dirs, faces = sphere()
	local n = #dirs
	local simple = if plain then plainBody(parent) else nil
	local ids, normalIds, colorIds = table.create(n), table.create(n), table.create(n)
	local low, high = dirs[1] * BOUND, dirs[1] * BOUND
	for _, d in dirs do low, high = low:Min(d * BOUND), high:Max(d * BOUND) end
	local blush = table.create(n, 0)
	for i, d in dirs do blush[i] = blushOf(d) end

	local part: any = nil
	if mesh then
		for i, d in dirs do ids[i], normalIds[i], colorIds[i] = mesh:AddVertex(d * BOUND), mesh:AddNormal(d), mesh:AddColor(Color3.new(1, 1, 1), 1) end
		for _, f in faces do
			local id = mesh:AddTriangle(ids[f[1]], ids[f[2]], ids[f[3]])
			mesh:SetFaceNormals(id, { normalIds[f[1]], normalIds[f[2]], normalIds[f[3]] })
			mesh:SetFaceColors(id, { colorIds[f[1]], colorIds[f[2]], colorIds[f[3]] })
		end
		local ok, made = pcall(function() return AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box }) end)
		if not ok or not made then
			mesh:Destroy()
			return nil
		end
		part = made :: any
		part.Name, part.Size, part.Color, part.Material = "OctopusJelly", high - low, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	end

	-- 얼굴 장식: 메시 몸에 붙는 부품들(눈, 눈 반짝이, 입 링, 입 안쪽). plain 이면 plainBody 가 따로 만듭니다.
	local eyeLi = nearestDir(dirs, EYE_L)
	local eyeRi = nearestDir(dirs, EYE_R)
	local mouthI = nearestDir(dirs, MOUTH_DIR)
	type Deco = { part: Part, index: number, kind: string, lift: number, extra: CFrame? }
	local decos: { Deco } = {}
	local decoFolder: Folder? = nil
	local function makeBall(name: string, color: Color3, material: Enum.Material, shape: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Material = name, Vector3.one, color, material
		if shape then
			p.Shape = shape
		else
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = parent
		return p
	end
	if not simple then
		local folder = Instance.new("Folder")
		folder.Name = "OctopusJellyFace"
		folder.Parent = parent
		decoFolder = folder
		for _, side in { -1, 1 } do
			local idx = if side < 0 then eyeLi else eyeRi
			local eye = makeBall("Eye", COLORS.EYE, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			eye.Reflectance = 0.12
			eye.Parent = folder
			table.insert(decos, { part = eye, index = idx, kind = "eye", lift = 0, extra = nil })
			local glint = makeBall("Glint", COLORS.GLINT, Enum.Material.Neon, Enum.PartType.Ball)
			glint.Parent = folder
			table.insert(decos, { part = glint, index = idx, kind = "glint", lift = 0, extra = nil })
		end
		local ring = makeBall("MouthRing", COLORS.MOUTH, Enum.Material.SmoothPlastic, nil)
		local rm = ring:FindFirstChildOfClass("SpecialMesh") :: any
		if rm then
			rm.MeshType = Enum.MeshType.Torus
			rm.Scale = Vector3.new(1, 0.75, 1)
		end
		ring.Parent = folder
		table.insert(decos, { part = ring, index = mouthI, kind = "ring", lift = 0, extra = CFrame.Angles(math.rad(-90), 0, 0) })
		local mouthIn = makeBall("MouthIn", COLORS.MOUTH_IN, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		mouthIn.Parent = folder
		table.insert(decos, { part = mouthIn, index = mouthI, kind = "mouthIn", lift = 0, extra = nil })
	end

	local home = CFrame.new()
	local radii, size = Vector3.one, 1
	local rest: { Vector3 }, pos: { Vector3 }, normal: { Vector3 } = table.create(n, Vector3.zero), table.create(n, Vector3.zero), table.create(n, Vector3.zero)
	local slow, fast, speed, want = table.create(n, 0), table.create(n, 0), table.create(n, 0), table.create(n, 0)
	local touches: { [any]: Touch } = {}
	local pulls: { [any]: Pull } = {}
	local lean, leanSpeed, squash, squashSpeed, quiet = Vector3.zero, Vector3.zero, 0, 0, 0
	local sink, full, middle = Vector3.zero, Vector3.one, Vector3.zero -- 메시 없는 몸에서만 씁니다
	local jelly = {}

	-- 얼굴 장식을 지금 표면에 맞춥니다
	local function placeFace()
		if simple or #decos == 0 then return end
		local rX = radii.X
		local eyeR = EYE_R_K * rX
		local lift = -FACE_LIFT * rX
		for _, deco in decos do
			local i = deco.index
			local surface = pos[i] + dirs[i] * lift
			local cf: CFrame
			if deco.kind == "eye" or deco.kind == "glint" then
				cf = home * CFrame.new(surface) * CFrame.lookAt(Vector3.zero, dirs[i])
				if deco.kind == "glint" then
					-- 눈 위 왼쪽 위에 작은 흰 반짝이
					cf = cf * CFrame.new(Vector3.new(-eyeR * 0.30, eyeR * 0.36, -eyeR * 0.80))
				end
			elseif deco.kind == "ring" then
				cf = home * CFrame.new(surface + dirs[i] * (rX * 0.020)) * CFrame.lookAt(Vector3.zero, dirs[i]) * (deco.extra :: CFrame)
			else -- mouthIn
				cf = home * CFrame.new(surface + dirs[i] * (rX * 0.004)) * CFrame.lookAt(Vector3.zero, dirs[i])
			end
			deco.part.CFrame = cf
		end
	end

	-- 몸의 자리(at), 반지름, 색을 정하고 보이게 합니다. visible이 false면 모양 계산만 합니다
	function jelly.attach(at: CFrame, newRadii: Vector3, color: Color3, material: Enum.Material, show: boolean)
		radii, size = newRadii, (newRadii.X + newRadii.Y + newRadii.Z) / 3
		for i, d in dirs do
			rest[i] = shapeOf(d, newRadii)
			pos[i], slow[i], fast[i], speed[i] = rest[i], 0, 0, 0
			if mesh then
				mesh:SetPosition(ids[i], rest[i])
				mesh:SetColor(colorIds[i], color:Lerp(COLORS.BLUSH, blush[i] * 0.85))
			end
		end
		touches, pulls = {}, {}
		lean, leanSpeed, squash, squashSpeed, quiet = Vector3.zero, Vector3.zero, 0, 0, 0
		home, sink, full, middle = at, Vector3.zero, newRadii * 2, Vector3.zero
		if simple then
			simple.attach(newRadii)
			simple.show(color, material, show)
			return
		end
		-- 얼굴 부품 크기(반지름에 맞춰)
		for _, deco in decos do
			local p = deco.part
			if deco.kind == "eye" then
				p.Size = Vector3.one * (EYE_R_K * 2 * newRadii.X)
			elseif deco.kind == "glint" then
				p.Size = Vector3.one * (GLINT_K * 2 * newRadii.X)
			elseif deco.kind == "ring" then
				p.Size = Vector3.one * (MOUTH_RING_K * 2 * newRadii.X)
				local m = p:FindFirstChildOfClass("SpecialMesh") :: any
				if m then m.Scale = Vector3.new(MOUTH_RING_K * 2, MOUTH_TUBE_K * 2, MOUTH_RING_K * 2) * newRadii.X * 0.5 end
			else
				p.Size = Vector3.one * (MOUTH_IN_K * 2 * newRadii.X)
			end
		end
		part.CFrame, part.Material = at, material
		part.Parent = if show then parent else nil
		if decoFolder then decoFolder.Parent = if show then parent else nil end
		placeFace()
	end

	function jelly.hide()
		if simple then
			simple.hide()
		else
			part.Parent = nil
			if decoFolder then decoFolder.Parent = nil end
		end
	end

	-- from, way는 말랑이 기준의 광선, look은 말랑이 기준으로 카메라가 보는 방향입니다
	function jelly.press(key: any, from: Vector3, way: Vector3, look: Vector3, pulling: boolean)
		local dir = OctopusJelly.aim(from, way, radii, 1.25)
		if not dir then return end
		quiet = 0
		if not pulling then
			touches[key] = { from = from, way = way, dir = dir, age = 0, depth = 0, lifted = false }
			return
		end
		local grip, sum = table.create(n), 0
		for i, d in dirs do
			local gap = (d - dir).Magnitude / FEEL.PULL_SIZE
			grip[i] = 1 / (1 + gap * gap) ^ 2
			sum += grip[i]
		end
		pulls[key] = { from = from, way = way, look = look, dir = dir, grip = grip, share = sum / n, offset = Vector3.zero, speed = Vector3.zero, held = true }
	end

	function jelly.move(key: any, from: Vector3, way: Vector3, look: Vector3)
		local touch, pull = touches[key], pulls[key]
		if touch and not touch.lifted then touch.from, touch.way = from, way end
		if pull and pull.held then pull.from, pull.way, pull.look = from, way, look end
	end

	function jelly.lift(key: any)
		local touch, pull = touches[key], pulls[key]
		if touch then
			touches[key] = nil
			touch.lifted = true
			if touch.age < 0.13 then touches[touch] = touch end -- 톡 친 것도 자국이 보이게
		end
		if pull and pull.held then
			pull.held = false
			pulls[key] = nil
			pulls[pull] = pull
		end
	end

	local function physics(dt: number)
		local push, down, pulledOut, total = Vector3.zero, 0, 0, 0
		for i = 1, n do want[i] = 0 end
		for key, touch in touches do
			touch.age += dt
			if touch.lifted and touch.age > 0.13 then
				touches[key] = nil
				continue
			end
			local dir = OctopusJelly.aim(touch.from, touch.way, radii, 3)
			if dir then touch.dir = touch.dir:Lerp(dir, math.min(1, dt * 22)).Unit end
			touch.depth = FEEL.DEPTH_START + (FEEL.DEPTH_MAX - FEEL.DEPTH_START) * (1 - math.exp(-touch.age / FEEL.DEPTH_TIME))
			for i = 1, n do
				local gap = (dirs[i] - touch.dir).Magnitude / FEEL.FINGER
				if gap < 4 then
					local rim = (gap - 2) / 0.75
					want[i] += touch.depth * (FEEL.RIM * math.exp(-rim * rim) - math.exp(-gap * gap))
				end
			end
			push -= touch.dir * touch.depth
			down += touch.depth * math.max(0, touch.dir.Y + 0.25)
		end
		for key, pull in pulls do
			if pull.held then
				local grab, slant = pull.dir * radii, pull.way:Dot(pull.look)
				if slant > 0.05 then
					local goal = pull.from + pull.way * ((grab - pull.from):Dot(pull.look) / slant) - grab + pull.dir * size * 0.3
					local far, most = goal.Magnitude, FEEL.PULL_MAX * size
					if far > 0.001 then goal = goal.Unit * most * (1 - math.exp(-far / most)) end
					pull.offset = pull.offset:Lerp(goal, math.min(1, dt * 18))
				end
				pull.speed = Vector3.zero
			else
				pull.speed += (pull.offset * -FEEL.PULL_SPRING - pull.speed * FEEL.PULL_DAMP) * dt
				pull.offset += pull.speed * dt
				if pull.offset.Magnitude < 0.01 * size and pull.speed.Magnitude < 0.05 * size then
					pulls[key] = nil
					continue
				end
			end
			push += pull.offset * (0.3 / size)
			down -= pull.offset.Y / size * 0.35
			pulledOut += pull.offset:Dot(pull.dir) / size * pull.share
		end
		local press, rise = math.min(1, dt * FEEL.PRESS_SPEED), math.min(1, dt / FEEL.RISE_TIME)
		for i = 1, n do
			local goal = math.max(want[i], -0.62)
			local touched = goal < -0.008
			local s = goal * SLOW_PART
			slow[i] += (s - slow[i]) * (if touched and s < slow[i] then press else rise)
			local k, c = if touched then 300 else FEEL.SPRING, if touched then 30 else FEEL.SPRING_DAMP
			speed[i] += (k * (goal * (1 - SLOW_PART) - fast[i]) - c * speed[i]) * dt
			fast[i] += speed[i] * dt
			total += slow[i] + fast[i]
		end
		local puff = -(total / n + pulledOut) * 0.85 -- 부피가 비슷하게 유지됩니다
		leanSpeed += ((push * 0.19 - lean) * FEEL.WOBBLE - leanSpeed * FEEL.WOBBLE_DAMP) * dt
		lean += leanSpeed * dt
		squashSpeed += ((math.clamp(down * 0.34, -0.2, 0.3) - squash) * FEEL.WOBBLE - squashSpeed * FEEL.WOBBLE_DAMP) * dt
		squash += squashSpeed * dt
		local up, side = 1 - squash, 1 + squash * 0.45
		local floorY = -radii.Y * FLOOR
		for i = 1, n do
			local p = rest[i] * (1 + slow[i] + fast[i] + puff)
			for _, pull in pulls do p += pull.offset * pull.grip[i] end
			local high = math.max(0, p.Y - floorY) -- 바닥에 닿은 밑은 그대로 붙어 있습니다
			local tilt = high / (radii.Y * 2) * size
			pos[i] = Vector3.new(p.X * side + lean.X * tilt, floorY + high * up, p.Z * side + lean.Z * tilt)
		end
	end

	function jelly.step(dt: number)
		local left = math.min(dt, 0.1)
		while left > 1e-4 do
			local slice = math.min(left, 1 / 60)
			physics(slice)
			left -= slice
		end
		local most = 0
		for i = 1, n do
			most = math.max(most, (pos[i] - rest[i]).Magnitude)
			normal[i] = Vector3.zero
		end
		quiet = if next(touches) == nil and next(pulls) == nil and most < 0.02 * size then quiet + dt else 0
		if simple then
			local low, high = pos[1], pos[1]
			for i = 2, n do low, high = low:Min(pos[i]), high:Max(pos[i]) end
			local dent, from, offset = Vector3.zero, nil :: Vector3?, Vector3.zero
			for _, touch in touches do dent += touch.dir * touch.depth end
			sink = sink:Lerp(dent, math.min(1, dt * 14)) -- 놓으면 부드럽게 돌아옵니다
			for _, pull in pulls do from, offset = pull.dir * radii, pull.offset end
			-- 당긴 자리까지 몸통이 커지지 않게, 늘어난 쪽은 작은 공들이 맡습니다
			if from then low, high = low:Max(-radii * 1.15), high:Min(radii * 1.15) end
			full, middle = simple.draw(home, low, high, sink, from, offset, size)
			return
		end
		for _, f in faces do
			local a, b, c = f[1], f[2], f[3]
			local face = (pos[b] - pos[a]):Cross(pos[c] - pos[a])
			normal[a] += face
			normal[b] += face
			normal[c] += face
		end
		for i = 1, n do
			mesh:SetPosition(ids[i], pos[i])
			if normal[i].Magnitude > 1e-6 then mesh:SetNormal(normalIds[i], normal[i].Unit) end
		end
		placeFace()
	end

	-- 이 자리에 붙은 장식이 따라갈 점의 번호와, 지금 움직인 거리
	function jelly.nearest(p: Vector3): number
		local d = Vector3.new(p.X / radii.X, p.Y / radii.Y, p.Z / radii.Z)
		d = if d.Magnitude > 0.01 then d.Unit else Vector3.yAxis
		local best, near = 1, math.huge
		for i, other in dirs do
			local gap = (other - d).Magnitude
			if gap < near then best, near = i, gap end
		end
		return best
	end

	function jelly.moved(i: number): Vector3
		if not simple then return pos[i] - rest[i] end
		local out = middle + dirs[i] * full / 2 - rest[i] -- 납작해진 공의 겉면을 따라갑니다
		for _, pull in pulls do out += pull.offset * pull.grip[i] end
		return out
	end

	function jelly.isQuiet(): boolean return quiet > 0.4 end

	-- 지금 문어의 몸 크기(반지름). 얼굴·장식을 따로 붙일 때 씁니다
	function jelly.getRadii(): Vector3 return radii end

	return jelly
end

return OctopusJelly
