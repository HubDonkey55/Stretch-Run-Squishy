--!strict
-- 도감에서 말랑이를 만질 때 쓰는 말랑한 몸(SquishView.client.luau가 씁니다). 누르면 들어가고, 당기면 늘어났다가 출렁이며 돌아옵니다.
-- 로딩창의 Toy3D와 같은 계산과 같은 느낌 값입니다(Toy3D는 다른 스크립트보다 먼저 실행돼야 해서 따로 둡니다).
-- 자리와 크기는 몸을 반지름 1인 공으로 보고 계산한 뒤, 말랑이마다 다른 반지름(radii)을 곱합니다.
local AssetService = game:GetService("AssetService")
local FEEL = {
	FINGER = 0.4, DEPTH_START = 0.2, DEPTH_MAX = 0.52, DEPTH_TIME = 0.55, RIM = 0.3, PRESS_SPEED = 16, RISE_TIME = 0.85,
	SPRING = 95, SPRING_DAMP = 7, PULL_SIZE = 0.44, PULL_MAX = 1.5, PULL_SPRING = 95, PULL_DAMP = 5.5, WOBBLE = 110, WOBBLE_DAMP = 6,
}
local SLOW_PART = 0.7 -- 자국 중 천천히 차오르는 몫
local DETAIL = 8 -- 점 개수 = 10 x DETAIL^2 + 2 (642개)
local BOUND = 3.6 -- 메시를 처음 만들 때의 반지름(스터드). 도감에 띄운 말랑이보다 조금 크게

-- 고르게 나눈 공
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

type Touch = { from: Vector3, way: Vector3, dir: Vector3, age: number, depth: number, lifted: boolean }
type Pull = { from: Vector3, way: Vector3, look: Vector3, dir: Vector3, grip: { number }, share: number, offset: Vector3, speed: Vector3, held: boolean }
local Jelly = {}
-- 광선이 말랑이에 닿는 방향과 거리. margin은 살짝 벗어나도 닿은 것으로 볼 여유
function Jelly.aim(from: Vector3, way: Vector3, radii: Vector3, margin: number): (Vector3?, number)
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
-- 메시를 못 만드는 기기에서 쓰는 몸: 납작해지고 늘어나는 공 하나와, 당길 때 이어지는 작은 공들입니다. 움푹한 자국은 없지만 누르고 당기는 느낌은 같습니다.
local LINKS = 6
local function plainBody(parent: Instance): any
	local folder = Instance.new("Folder")
	folder.Name = "Jelly"
	local function ball(): Part
		local p = Instance.new("Part")
		p.Name, p.Size, p.Material = "Ball", Vector3.one, Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = p
		p.Parent = folder
		return p
	end
	local main, links = ball(), {} :: { Part }
	for i = 1, LINKS do links[i] = ball() end
	local plain = {}
	function plain.show(color: Color3, material: Enum.Material, visible: boolean)
		for _, p in folder:GetChildren() do
			(p :: Part).Color, (p :: Part).Material = color, material
		end
		folder.Parent = if visible then parent else nil
	end
	function plain.hide() folder.Parent = nil end
	-- low, high: 몸의 끝점. dent: 누른 깊이(0~1)와 방향. from, offset: 당기는 자리와 늘어난 거리
	function plain.draw(at: CFrame, low: Vector3, high: Vector3, dent: Vector3, from: Vector3?, offset: Vector3, size: number): (Vector3, Vector3) -- 몸의 크기와 가운데를 돌려줍니다
		local shrink = Vector3.new(1 - math.abs(dent.X) * 0.55, 1 - math.abs(dent.Y) * 0.55, 1 - math.abs(dent.Z) * 0.55)
		local grow = 1 / (shrink.X * shrink.Y * shrink.Z) ^ (1 / 3) -- 눌린 만큼 다른 쪽이 부풉니다
		local full = (high - low) * shrink * grow
		local middle = (low + high) / 2
		main.Size = full
		middle = Vector3.new(middle.X, low.Y + full.Y / 2, middle.Z)
		main.CFrame = at * CFrame.new(middle)
		for i, p in links do
			local t = i / LINKS
			local pulled = from ~= nil and offset.Magnitude > size * 0.08
			p.Transparency = if pulled then 0 else 1
			if pulled then
				p.Size = Vector3.one * size * (0.95 - 0.55 * t)
				p.CFrame = at * CFrame.new((from :: Vector3) * 0.72 + offset * t)
			end
		end
		return full, middle
	end
	return plain
end
-- plain이면 메시 없이 만듭니다(항상 성공). 아니면 메시를 만들고, 메모리가 모자라면 nil을 돌려줍니다.
function Jelly.new(parent: Instance, plain: boolean?): any
	local mesh = if plain then nil else AssetService:CreateEditableMesh() :: any
	if not mesh and not plain then return nil end
	local dirs, faces = sphere()
	local n = #dirs
	local simple = if plain then plainBody(parent) else nil
	local ids, normalIds, colorIds = table.create(n), table.create(n), table.create(n)
	local low, high = dirs[1] * BOUND, dirs[1] * BOUND
	for _, d in dirs do low, high = low:Min(d * BOUND), high:Max(d * BOUND) end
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
		part.Name, part.Size, part.Color, part.Material = "Jelly", high - low, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	end
	local home = CFrame.new()

	local radii, size = Vector3.one, 1
	local rest: { Vector3 }, pos: { Vector3 }, normal: { Vector3 } = table.create(n, Vector3.zero), table.create(n, Vector3.zero), table.create(n, Vector3.zero)
	local slow, fast, speed, want = table.create(n, 0), table.create(n, 0), table.create(n, 0), table.create(n, 0)
	local touches: { [any]: Touch } = {}
	local pulls: { [any]: Pull } = {}
	local lean, leanSpeed, squash, squashSpeed, quiet = Vector3.zero, Vector3.zero, 0, 0, 0
	local sink, full, middle = Vector3.zero, Vector3.one, Vector3.zero -- 메시 없는 몸에서만 씁니다
	local jelly = { dirs = dirs }
	-- 몸의 자리(at), 반지름, 색을 정하고 보이게 합니다. visible이 false면 모양 계산만 합니다(고리 모양 말랑이)
	function jelly.attach(at: CFrame, newRadii: Vector3, color: Color3, material: Enum.Material, visible: boolean)
		radii, size = newRadii, (newRadii.X + newRadii.Y + newRadii.Z) / 3
		for i, d in dirs do
			rest[i] = d * radii
			pos[i], slow[i], fast[i], speed[i] = rest[i], 0, 0, 0
			if mesh then
				mesh:SetPosition(ids[i], rest[i])
				mesh:SetColor(colorIds[i], color)
			end
		end
		touches, pulls = {}, {}
		lean, leanSpeed, squash, squashSpeed, quiet = Vector3.zero, Vector3.zero, 0, 0, 0
		home, sink, full, middle = at, Vector3.zero, radii * 2, Vector3.zero
		if simple then
			simple.show(color, material, visible)
			return
		end
		part.CFrame, part.Material = at, material
		part.Parent = if visible then parent else nil
	end
	function jelly.turn(at: CFrame) -- 몸을 돌려 놓습니다(도감에서 돌려 보기)
		home = at
		if part then part.CFrame = at end
	end
	function jelly.hide() if simple then simple.hide() else part.Parent = nil end end
	-- from, way는 말랑이 기준의 광선, look은 말랑이 기준으로 카메라가 보는 방향입니다
	function jelly.press(key: any, from: Vector3, way: Vector3, look: Vector3, pulling: boolean)
		local dir = Jelly.aim(from, way, radii, 1.25)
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
			local dir = Jelly.aim(touch.from, touch.way, radii, 3)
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
		for i = 1, n do
			local p = rest[i] * (1 + slow[i] + fast[i] + puff)
			for _, pull in pulls do p += pull.offset * pull.grip[i] end
			local high = math.max(0, p.Y + radii.Y) -- 바닥에 닿은 밑은 그대로 붙어 있습니다
			local tilt = high / (radii.Y * 2) * size
			pos[i] = Vector3.new(p.X * side + lean.X * tilt, high * up - radii.Y, p.Z * side + lean.Z * tilt)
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
	return jelly
end
return Jelly
