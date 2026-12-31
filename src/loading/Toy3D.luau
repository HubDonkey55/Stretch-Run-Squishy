--!strict
-- 로딩창 가운데의 3D 말랑이(분홍 찹쌀떡). 누르면 그 자리가 움푹 들어가고, 떼면 천천히 차오르며 살짝 출렁입니다.
-- 당기면 집은 자리가 손을 따라 쭈욱 늘어나고, 놓으면 출렁이며 돌아옵니다.
-- 진짜 월드의 아주 높은 곳에 작은 무대를 만들고 카메라를 잠시 그리로 옮깁니다.
-- EditableMesh를 쓰므로 Mesh / Image API가 꺼져 있거나 메모리가 부족하면 new가 nil을 돌려줍니다. 그때는 Toy2D가 나옵니다.
local AssetService = game:GetService("AssetService")
local Lighting = game:GetService("Lighting")

-- 느낌을 바꾸는 값. 길이는 말랑이 반지름(R)에 대한 비율, 시간은 초입니다.
local FEEL = {
	FINGER = 0.36, -- 자국 크기
	DEPTH_START = 0.2, DEPTH_MAX = 0.56, DEPTH_TIME = 0.55, -- 처음 깊이, 오래 눌렀을 때 깊이, 깊어지는 시간
	RIM = 0.3, -- 자국 둘레가 볼록해지는 정도
	PRESS_SPEED = 16, -- 눌리는 빠르기
	RISE_TIME = 0.85, -- 천천히 차오르는 시간. 늘리면 더 쫀득해집니다
	SPRING = 95, SPRING_DAMP = 7, -- 자국 끝부분의 작은 튕김
	PULL_SIZE = 0.44, PULL_MAX = 1.7, -- 집히는 크기, 가장 길게 늘어나는 길이
	PULL_SPRING = 95, PULL_DAMP = 5.5, -- 놓았을 때 되돌아오는 세기, 출렁임이 잦아드는 빠르기
	WOBBLE = 110, WOBBLE_DAMP = 6, -- 몸 전체 출렁임: 세기, 잦아드는 빠르기
}
local SLOW_PART = 0.7 -- 자국 중 천천히 차오르는 몫. 나머지는 살짝 튕기며 돌아옵니다
local R = 4
local WIDE, TALL, DEEP = 1.16, 0.92, 1.08 -- 찹쌀떡 모양(반지름 배율)
local BOTTOM = -0.72 -- 바닥에 닿아 납작해지는 높이
local DETAIL = 10 -- 점 개수 = 10 x DETAIL^2 + 2 (1,002개)
local HOME = Vector3.new(0, 6000, 0)
local FOV, DISTANCE = 40, 20.5
local SKIN, SKIN_LOW, SKIN_TOP = Color3.fromRGB(240, 178, 198), Color3.fromRGB(222, 146, 172), Color3.fromRGB(250, 208, 220)
local INK, CHEEK, WHITE = Color3.fromRGB(53, 23, 45), Color3.fromRGB(226, 128, 154), Color3.fromRGB(255, 252, 246)
local CREAM, PINK = Color3.fromRGB(250, 241, 230), Color3.fromRGB(240, 200, 212)

-- 당기기. grip은 점마다 얼마나 딸려 오는지(0~1), offset은 집은 자리가 끌려간 거리
type Pull = { px: number, py: number, dir: Vector3, grip: { number }, share: number, offset: Vector3, speed: Vector3, held: boolean }
type Touch = { px: number, py: number, dir: Vector3, age: number, depth: number, lifted: boolean }

-- 단위 공 위의 방향을 말랑이 모양으로 바꿉니다
local function shape(d: Vector3): Vector3
	local y = d.Y
	if y < BOTTOM then y = BOTTOM + (y - BOTTOM) * 0.12 end
	return Vector3.new(d.X * WIDE, y * TALL, d.Z * DEEP) * R
end
-- 고르게 나눈 공: 정이십면체의 면마다 DETAIL x DETAIL개의 삼각형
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

local Toy3D = {}
Toy3D.HINT = "꾹 누르면 쏙! 톡톡 두 번 눌러 끌면 쭈욱!"
function Toy3D.new(_root: any): any
	local mesh = AssetService:CreateEditableMesh() :: any
	if not mesh then return nil end
	local dirs, faces = sphere()
	local n = #dirs
	local rest: { Vector3 }, out: { Vector3 }, pos: { Vector3 }, normal: { Vector3 } = table.create(n), table.create(n), table.create(n), table.create(n)
	local vertexId, normalId, colorId = table.create(n), table.create(n), table.create(n)
	-- 메시의 원점이 점들의 한가운데가 되도록, 모양의 중심(mid)을 빼서 넣습니다
	local low, high = shape(dirs[1]), shape(dirs[1])
	for i, d in dirs do
		rest[i] = shape(d)
		low, high = low:Min(rest[i]), high:Max(rest[i])
	end
	local mid = (low + high) / 2
	for i, d in dirs do
		out[i] = Vector3.new(d.X / WIDE, if d.Y < BOTTOM then -1 else d.Y / TALL, d.Z / DEEP).Unit
		pos[i], normal[i] = rest[i], out[i]
		vertexId[i], normalId[i] = mesh:AddVertex(rest[i] - mid), mesh:AddNormal(out[i])
		colorId[i] = mesh:AddColor(if d.Y < 0 then SKIN:Lerp(SKIN_LOW, math.min(1, -d.Y * 1.3)) else SKIN:Lerp(SKIN_TOP, d.Y), 1)
	end
	for _, f in faces do
		local id = mesh:AddTriangle(vertexId[f[1]], vertexId[f[2]], vertexId[f[3]])
		mesh:SetFaceNormals(id, { normalId[f[1]], normalId[f[2]], normalId[f[3]] })
		mesh:SetFaceColors(id, { colorId[f[1]], colorId[f[2]], colorId[f[3]] })
	end
	local ok, part = pcall(function() return AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box }) end)
	if not ok or not part then
		mesh:Destroy()
		return nil
	end
	-- 해가 말랑이의 왼쪽 앞을 비추도록 무대 전체를 돌립니다. 아래의 자리는 모두 돌리기 전 기준이고 앞은 -Z입니다.
	local sun = Lighting:GetSunDirection()
	local yaw = math.atan2(sun.X, sun.Z) - math.atan2(0.6, -1)
	local cos, sin = math.cos(yaw), math.sin(yaw)
	local facing = CFrame.Angles(0, yaw, 0)
	local function turn(v: Vector3): Vector3 return Vector3.new(v.X * cos + v.Z * sin, v.Y, v.Z * cos - v.X * sin) end
	local function unturn(v: Vector3): Vector3 return Vector3.new(v.X * cos - v.Z * sin, v.Y, v.Z * cos + v.X * sin) end
	local stage = Instance.new("Folder")
	stage.Name = "LoadingStage"
	local function block(size: Vector3, at: Vector3, color: Color3, ball: boolean?): any
		local b = Instance.new("Part") :: any
		b.Size, b.CFrame, b.Color, b.Material = size, CFrame.new(HOME + turn(at)) * facing, color, Enum.Material.SmoothPlastic
		b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
		if ball then
			local m = Instance.new("SpecialMesh") :: any
			m.MeshType, m.Parent = Enum.MeshType.Sphere, b
		end
		b.Parent = stage
		return b
	end
	local floorY = low.Y
	block(Vector3.new(400, 1, 90), Vector3.new(0, floorY - 0.5, 30), PINK)
	block(Vector3.new(400, 200, 1), Vector3.new(0, 0, 45), CREAM)
	local shadow = block(Vector3.new(1, 0.06, 1), Vector3.new(0, floorY + 0.03, 0), Color3.fromRGB(196, 128, 150), true)
	local body = part :: any
	body.Color, body.Material, body.Anchored = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, true
	body.CanCollide, body.CanQuery, body.CanTouch, body.CastShadow = false, false, false, false
	body.Size, body.CFrame = high - low, CFrame.new(HOME + turn(mid)) * facing
	body.Parent = stage
	local lamp = block(Vector3.one, Vector3.new(7, 9, -13), WHITE) -- 앞쪽의 부드러운 조명
	lamp.Transparency = 1
	local glow = Instance.new("PointLight") :: any
	glow.Color, glow.Brightness, glow.Range, glow.Shadows = Color3.fromRGB(255, 244, 236), 0.9, 45, false
	glow.Parent = lamp
	-- 얼굴은 표면의 가장 가까운 점을 따라다닙니다. 앞면은 -Z
	local features: { any } = {}
	local function feature(x: number, y: number, size: Vector3, color: Color3, kind: string, lift: number)
		local d = Vector3.new(x, y, -math.sqrt(math.max(0, 1 - x * x - y * y)))
		local best, near = 1, math.huge
		for i, other in dirs do
			local gap = (other - d).Magnitude
			if gap < near then best, near = i, gap end
		end
		table.insert(features, { part = block(size, Vector3.zero, color, true), at = best, off = shape(d) - rest[best], size = size, kind = kind, lift = lift })
	end
	for _, side in { -1, 1 } do
		feature(side * 0.3, 0.12, Vector3.new(0.62, 0.88, 0.3), INK, "eye", 0.02)
		feature(side * 0.3 + 0.045, 0.2, Vector3.new(0.2, 0.24, 0.12), WHITE, "shine", 0.15)
		feature(side * 0.52, -0.06, Vector3.new(1, 0.56, 0.2), CHEEK, "cheek", 0)
	end
	feature(0, -0.02, Vector3.new(0.46, 0.26, 0.24), INK, "mouth", 0.02)
	stage.Parent = workspace

	local camera = workspace.CurrentCamera :: Camera
	local oldFov = camera.FieldOfView
	local slow, fast, speed, height = table.create(n, 0), table.create(n, 0), table.create(n, 0), table.create(n, 0)
	local want = table.create(n, 0)
	local sent: { Vector3 } = table.clone(pos) -- 메시에 마지막으로 보낸 자리
	local touches: { [any]: Touch } = {}
	local pulls: { [any]: Pull } = {}
	local lean, leanSpeed, squash, squashSpeed = Vector3.zero, Vector3.zero, 0, 0
	local clock, blink, skipDraw, cost, frames, leaving = 0, 2, false, 0, 0, false

	local toy = {}
	-- 화면의 점이 가리키는 말랑이 표면(처음 모양 기준)의 방향. 살짝 벗어나면 가장자리, 많이 벗어나면 nil
	local function aim(px: number, py: number, loose: boolean): Vector3?
		local ray = camera:ViewportPointToRay(px, py)
		local scale = Vector3.new(1 / (WIDE * R), 1 / (TALL * R), 1 / (DEEP * R)) -- 말랑이를 반지름 1인 공으로 바꿔 계산
		local o, d = unturn(ray.Origin - HOME) * scale, (unturn(ray.Direction) * scale).Unit
		local along = -o:Dot(d)
		local closest = o + d * along
		local miss = closest.Magnitude
		if miss > (if loose then 3 else 1.12) then return nil end
		if miss >= 0.97 then return closest.Unit end
		return (o + d * (along - math.sqrt(1 - miss * miss))).Unit
	end
	function toy.camera() -- 다른 스크립트가 카메라를 돌려놓지 못하게 매 순간 다시 맞춥니다
		local view = camera.ViewportSize
		local far = DISTANCE * math.max(1, 0.8 / math.max(view.X / math.max(view.Y, 1), 0.1)) -- 세로로 긴 화면에서는 뒤로 물러납니다
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Scriptable, FOV
		camera.CFrame = CFrame.lookAt(HOME + turn(Vector3.new(0, 2.6, -far)), HOME + Vector3.new(0, far * 0.036, 0))
	end
	toy.camera()
	-- 손이 가리키는 곳까지의 거리. 집은 자리를 지나고 화면과 나란한 면에서 잽니다
	local function reach(pull: Pull): Vector3
		local ray = camera:ViewportPointToRay(pull.px, pull.py)
		local from, ahead, look = unturn(ray.Origin - HOME), unturn(ray.Direction), unturn(camera.CFrame.LookVector)
		local grab = shape(pull.dir)
		local slant = ahead:Dot(look)
		if slant < 0.05 then return pull.offset end
		local goal = from + ahead * ((grab - from):Dot(look) / slant) - grab + pull.dir * R * 0.3 -- 집기만 해도 살짝 딸려 나옵니다
		local far, most = goal.Magnitude, FEEL.PULL_MAX * R
		return if far < 0.001 then goal else goal.Unit * most * (1 - math.exp(-far / most)) -- 멀리 당길수록 뻑뻑해집니다
	end
	function toy.press(key: any, px: number, py: number, pulling: boolean?)
		local dir = aim(px, py, false)
		if dir and not leaving and pulling then
			local grip, sum = table.create(n), 0
			for i, d in dirs do
				local gap = (d - dir).Magnitude / FEEL.PULL_SIZE
				local w = 1 / (1 + gap * gap) ^ 2
				grip[i] = w
				sum += w
			end
			pulls[key] = { px = px, py = py, dir = dir, grip = grip, share = sum / n, offset = Vector3.zero, speed = Vector3.zero, held = true }
		elseif dir and not leaving then touches[key] = { px = px, py = py, dir = dir, age = 0, depth = 0, lifted = false } end
	end
	function toy.move(key: any, px: number, py: number)
		local touch = touches[key]
		if touch and not touch.lifted then touch.px, touch.py = px, py end
		local pull = pulls[key]
		if pull and pull.held then pull.px, pull.py = px, py end
	end
	function toy.lift(key: any)
		local pull = pulls[key]
		if pull and pull.held then
			pull.held = false
			pulls[key] = nil
			pulls[pull] = pull -- 다 돌아올 때까지 남겨 둡니다
		end
		local touch = touches[key]
		if not touch then return end
		touches[key] = nil
		touch.lifted = true
		if touch.age < 0.13 then touches[touch] = touch end -- 톡 친 것도 자국이 보이게 잠깐 더 누릅니다
	end
	local function physics(dt: number)
		clock += dt
		local push, down = Vector3.zero, 0
		for i = 1, n do want[i] = 0 end
		for key, touch in touches do
			touch.age += dt
			if touch.lifted and touch.age > 0.13 then
				touches[key] = nil
				continue
			end
			local dir = aim(touch.px, touch.py, true)
			if dir then touch.dir = touch.dir:Lerp(dir, math.min(1, dt * 22)).Unit end -- 문지르면 자국이 손을 따라갑니다
			touch.depth = FEEL.DEPTH_START + (FEEL.DEPTH_MAX - FEEL.DEPTH_START) * (1 - math.exp(-touch.age / FEEL.DEPTH_TIME))
			local at, depth, finger = touch.dir, touch.depth * R, FEEL.FINGER
			for i = 1, n do
				local gap = (dirs[i] - at).Magnitude / finger
				if gap < 4 then
					local rim = (gap - 2) / 0.75
					want[i] += depth * (FEEL.RIM * math.exp(-rim * rim) - math.exp(-gap * gap))
				end
			end
			push -= at * touch.depth
			down += touch.depth * math.max(0, at.Y + 0.25)
		end
		local pulledOut = 0
		for key, pull in pulls do
			if pull.held then
				pull.offset = pull.offset:Lerp(reach(pull), math.min(1, dt * 18))
				pull.speed = Vector3.zero
			else
				pull.speed += (pull.offset * -FEEL.PULL_SPRING - pull.speed * FEEL.PULL_DAMP) * dt
				pull.offset += pull.speed * dt
				if pull.offset.Magnitude < 0.02 and pull.speed.Magnitude < 0.1 then
					pulls[key] = nil
					continue
				end
			end
			push += pull.offset * (0.3 / R) -- 몸도 당기는 쪽으로 딸려 갑니다
			down -= pull.offset.Y / R * 0.35
			pulledOut += pull.offset:Dot(pull.dir) * pull.share
		end
		-- 자국: 천천히 차오르는 몫 + 살짝 튕기는 몫
		local press, rise = math.min(1, dt * FEEL.PRESS_SPEED), math.min(1, dt / FEEL.RISE_TIME)
		local total = 0
		for i = 1, n do
			local goal = math.max(want[i], -0.62 * R)
			local touched = goal < -0.03
			local s = goal * SLOW_PART
			slow[i] += (s - slow[i]) * (if touched and s < slow[i] then press else rise)
			local k, c = if touched then 300 else FEEL.SPRING, if touched then 30 else FEEL.SPRING_DAMP
			speed[i] += (k * (goal * (1 - SLOW_PART) - fast[i]) - c * speed[i]) * dt
			fast[i] += speed[i] * dt
			height[i] = slow[i] + fast[i]
			total += height[i]
		end
		local puff = -(total / n + pulledOut) * 0.85 -- 들어간 만큼 온몸이 부풀어 부피가 비슷하게 유지됩니다
		-- 몸 전체의 기울기와 눌림. 떼면 출렁입니다
		leanSpeed += ((push * 0.75 - lean) * FEEL.WOBBLE - leanSpeed * FEEL.WOBBLE_DAMP) * dt
		lean += leanSpeed * dt
		squashSpeed += ((math.clamp(down * 0.34, -0.2, 0.3) - squash) * FEEL.WOBBLE - squashSpeed * FEEL.WOBBLE_DAMP) * dt
		squash += squashSpeed * dt
		local breath = math.sin(clock * 2) * 0.012
		local up, side = 1 - squash + breath, 1 + squash * 0.45 - breath * 0.5
		local tall = high.Y - floorY
		for i = 1, n do
			local p = rest[i] + out[i] * (height[i] + puff)
			for _, pull in pulls do p += pull.offset * pull.grip[i] end
			local rise01 = math.max(0, p.Y - floorY) / tall
			pos[i] = Vector3.new(p.X * side + lean.X * rise01, floorY + math.max(0, p.Y - floorY) * up, p.Z * side + lean.Z * rise01)
		end
	end
	local function draw()
		-- 매끈해 보이도록 면에서 점마다의 방향을 다시 구합니다
		for i = 1, n do normal[i] = Vector3.zero end
		for _, f in faces do
			local a, b, c = f[1], f[2], f[3]
			local face = (pos[b] - pos[a]):Cross(pos[c] - pos[a])
			normal[a] += face
			normal[b] += face
			normal[c] += face
		end
		for i = 1, n do
			if (pos[i] - sent[i]).Magnitude > 0.004 then -- 움직인 점만 보냅니다
				sent[i] = pos[i]
				mesh:SetPosition(vertexId[i], pos[i] - mid)
				if normal[i].Magnitude > 1e-6 then mesh:SetNormal(normalId[i], normal[i].Unit) end
			end
		end
		local pressed = 0
		for _, touch in touches do pressed = math.max(pressed, touch.depth) end
		local pulled = 0
		for _, pull in pulls do if pull.held then pulled = math.max(pulled, pull.offset.Magnitude / R) end end
		local shut = if blink < 0.12 then 0.14 elseif pressed > 0.3 then 0.35 elseif pulled > 0.5 then 1.2 else 1 -- 꾹 누르면 눈을 질끈 감고, 당기면 동그랗게 뜹니다
		for _, f in features do
			local face = if normal[f.at].Magnitude > 1e-6 then normal[f.at].Unit else out[f.at]
			local size = f.size
			if f.kind == "eye" then size *= Vector3.new(1, shut, 1)
			elseif f.kind == "shine" then size *= if shut < 1 then 0.02 else 1
			elseif f.kind == "mouth" and pulled > 0.4 then size *= Vector3.new(1.2, 2.4, 1)
			elseif f.kind == "mouth" and pressed > 0.05 then size *= Vector3.new(1, 1 + pressed * 3.4, 1) end
			f.part.Size = size
			local at = HOME + turn(pos[f.at] + f.off + face * f.lift)
			f.part.CFrame = CFrame.lookAt(at, at + turn(face))
		end
		shadow.Size = Vector3.new(R * WIDE * 1.75 * (1 + squash * 0.5), 0.06, R * DEEP * 1.75 * (1 + squash * 0.5))
		shadow.CFrame = CFrame.new(HOME + Vector3.new(0, floorY + 0.03, 0)) * facing
	end
	-- 한 번 그리는 데 걸린 시간(초)을 돌려줍니다. 느린 기기에서는 두 번에 한 번만 그립니다.
	function toy.step(dt: number)
		local begin = os.clock()
		blink -= dt
		if blink < 0 then blink = 2 + math.random() * 3 end
		local left = math.min(dt, 0.1)
		while left > 1e-4 do
			local slice = math.min(left, 1 / 60)
			physics(slice)
			left -= slice
		end
		skipDraw = not skipDraw and cost > 0.007
		if not skipDraw then draw() end
		frames += 1
		local used = os.clock() - begin
		cost = if frames < 5 then used else cost + (used - cost) * 0.05
	end
	function toy.tooSlow(): boolean return frames > 90 and cost > 0.02 end
	function toy.leave()
		leaving = true
		touches = {}
		for key in table.clone(pulls) do toy.lift(key) end
		squashSpeed -= 5 -- 신나서 쭉 늘어납니다
	end
	function toy.destroy()
		stage:Destroy()
		mesh:Destroy()
		camera.CameraType, camera.FieldOfView = Enum.CameraType.Custom, oldFov
	end
	draw()
	return toy
end
return Toy3D
