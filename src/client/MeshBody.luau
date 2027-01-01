--!strict
-- Blender로 만든 말랑이(Codex 모델, assets/blender/World1Squishy)의 몸. 모습만 맡고 판정은 하지 않습니다.
--   들고 달릴 때: 얼굴과 장식이 있는 가운데는 모양을 지키고 양옆만 늘어납니다(pool, still)
--   도감에서 만질 때: 모델의 점들이 Jelly의 눌림과 당김을 따라갑니다(touch)
--   진열대, 도감 그림: 움직이지 않는 모델을 씌웁니다(dress)
-- 어느 말랑이가 어떤 모델인지는 Catalog의 MESH에 있습니다. 모델을 못 그리면 예전 모습(Looks.display, SoftBody)이 나옵니다.
local ModelKit = require(script.Parent:WaitForChild("ModelKit")) :: any
local SoftBody = require(script.Parent:WaitForChild("SoftBody")) :: any
local CORE = 0.5 -- 늘어나지 않는 가운데의 폭(몸 절반의 비율). 얼굴이 이 안에 있습니다
local CORES: { [string]: number } = { SquishyFishMacaron = 0.66 } -- 얼굴이 옆으로 치우친 모델은 더 넓게
local THIN = 0.6 -- 늘어났을 때 양옆이 가늘어지는 정도
local BEAD = 0.55 -- 늘어나도 가운데가 덜 작아지게 하는 정도(0이면 몸 굵기 그대로)
local BOX = Vector3.new(28, 9, 9) -- 움직일 수 있는 범위(스터드)
local RINGS = SoftBody.RINGS
local MeshBody = {}

-- 반지름이 radius인 말랑이 자리에 맞추는 배율
function MeshBody.scale(size: Vector3, radius: number): number return 1.9 * radius / math.max(size.X * 0.85, size.Y) end
-- Looks.display로 만든 모형의 공들을 숨기고 모델을 씌웁니다. 만드는 동안 잠깐 기다릴 수 있고, 못 만들면 nil
function MeshBody.dress(model: Model, kind: any): MeshPart?
	local mesh = if kind.mesh then ModelKit.get(kind.mesh) else nil
	local body = model.PrimaryPart
	if not mesh or not body then return nil end
	local k = MeshBody.scale(mesh.Size, 1.5 * kind.scale ^ 0.5)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then part.Transparency = 1 end
	end
	mesh.Name, mesh.Size = "Mesh", mesh.Size * k
	local lift = mesh.Size.Y / 2 - ((model:GetAttribute("Tall") or body.Size.Y) :: number) / 2 -- 바닥을 맞춥니다
	local function follow() mesh.CFrame = body.CFrame * CFrame.new(0, lift, 0) end
	follow()
	body:GetPropertyChangedSignal("CFrame"):Connect(follow)
	mesh.Parent = model
	return mesh
end

-- 몸이 놓인 방향을 기억합니다. 얼굴은 늘 카메라 쪽입니다
type Pose = { axis: Vector3, turn: number, held: boolean }
type Shape = { cframe: CFrame, scale: number, half: number, natural: number, long: number, along: Vector3, pulled: number }
function MeshBody.pose(): Pose return { axis = Vector3.xAxis, turn = 1, held = false } end
local function shapeOf(pose: Pose, nodes: { any }, size: Vector3, radius: number, rest: number, held: boolean, eye: Vector3, dt: number): Shape
	local scale = MeshBody.scale(size, radius + BEAD * math.max(0, rest - radius))
	local natural = scale * size.X / 2
	local head, tail = nodes[1].pos, nodes[#nodes].pos
	local span = tail - head
	local long = span.Magnitude
	if held and long > 1 then
		local along = span / long
		if not pose.held then pose.turn = if pose.axis:Dot(along) < 0 then -1 else 1 end
		pose.held = true
		local middle = (head + tail) / 2
		local axis = along * pose.turn
		local see = eye - middle
		if Vector3.yAxis:Cross(axis):Dot(see) < -0.12 * see.Magnitude then -- 카메라가 뒤로 돌아가면 앞뒤를 바꿉니다
			pose.turn = -pose.turn
			axis = -axis
		end
		pose.axis = axis
		local side = axis:Cross(Vector3.yAxis)
		side = if side.Magnitude > 0.05 then side.Unit else Vector3.zAxis
		local half = math.max(long / 2 + radius * 0.42, natural * 0.9)
		local pulled = math.clamp((half / natural - 1) / 1.2, 0, 1)
		return { cframe = CFrame.fromMatrix(middle, axis, side:Cross(axis), side), scale = scale, half = half, natural = natural, long = long, along = along, pulled = pulled * pulled * (3 - 2 * pulled) }
	end
	pose.held = false
	local middle = nodes[(#nodes + 1) // 2].pos
	local see = Vector3.new(eye.X - middle.X, 0, eye.Z - middle.Z)
	if see.Magnitude > 0.1 then
		local flat = Vector3.new(pose.axis.X, 0, pose.axis.Z):Lerp(see.Unit:Cross(Vector3.yAxis), math.min(1, dt * 10))
		pose.axis = if flat.Magnitude > 0.05 then flat.Unit else see.Unit:Cross(Vector3.yAxis)
	end
	local axis = if math.abs(pose.axis.Y) < 0.01 then pose.axis else Vector3.xAxis
	local up = middle + Vector3.new(0, scale * size.Y / 2 - radius, 0) -- 밑이 바닥에 닿게
	return { cframe = CFrame.fromMatrix(up, axis, Vector3.yAxis, axis:Cross(Vector3.yAxis)), scale = scale, half = natural, natural = natural, long = 0, along = axis, pulled = 0 }
end
-- 멀리 있거나 메모리가 모자랄 때: 모델을 통째로 늘립니다
function MeshBody.still(part: MeshPart, size: Vector3, pose: Pose, nodes: { any }, radius: number, rest: number, held: boolean, eye: Vector3, dt: number)
	local s = shapeOf(pose, nodes, size, radius, rest, held, eye, dt)
	local thin = s.scale * (1 - 0.3 * s.pulled)
	part.Size = Vector3.new(s.half * 2, size.Y * thin, size.Z * thin)
	part.CFrame = s.cframe
end

-- 점을 움직여 늘어나는 몸
local function new(parent: Instance, kind: string): any
	local live = ModelKit.live(kind, BOX)
	if not live then return nil end
	local mesh, ids, size = live.mesh, live.ids, live.size
	local n = #ids
	local xs, ys, zs, far = table.create(n, 0), table.create(n, 0), table.create(n, 0), table.create(n, 0)
	local core = CORES[kind] or CORE
	for i, p in live.home do
		xs[i], ys[i], zs[i] = p.X * size.X / 2, p.Y * size.Y / 2, p.Z * size.Z / 2
		far[i] = math.sign(p.X) * math.clamp((math.abs(p.X) - core) / (1 - core), 0, 1) ^ 1.7 -- 늘어난 길이를 나눠 갖는 몫
	end
	local shake = SoftBody.shake()
	local fat = shake.fat
	local lift, push, wide = table.create(RINGS, 0), table.create(RINGS, 0), table.create(RINGS, 1)
	local body = { kind = kind, size = size }
	function body.attach()
		shake.reset()
		live.part.Parent = parent
	end
	function body.hide() live.part.Parent = nil end
	body.destroy = live.destroy
	function body.draw(pose: Pose, nodes: { any }, radius: number, rest: number, held: boolean, speed: number, stretch: number, eye: Vector3, dt: number)
		local grip = shake.step(held, speed, stretch, dt)
		local s = shapeOf(pose, nodes, size, radius, rest, held, eye, dt)
		local middle, up, side = s.cframe.Position, s.cframe.UpVector, -s.cframe.LookVector
		local tip, extra = radius * 0.42, s.half - s.natural
		for r = 1, RINGS do
			local x = ((r - 1) / (RINGS - 1) * 2 - 1) * s.half
			if s.long > 0.1 then -- 마디가 휜 만큼 몸도 휩니다
				local u = math.clamp(pose.turn * x / s.long + 0.5, 0, 1)
				local bend = SoftBody.along(nodes, u) - (middle + s.along * ((u - 0.5) * s.long))
				local much = 0.35 + 0.65 * s.pulled
				lift[r], push[r] = bend:Dot(up) * much, bend:Dot(side) * much
			else
				lift[r], push[r] = 0, 0
			end
			local edge = s.half - math.abs(x)
			local out = math.clamp((math.abs(x) - s.natural * 0.55) / (s.natural * 1.1), 0, 1)
			local pinch = math.exp(-((edge - tip * 1.9) / (tip * 0.9)) ^ 2)
			local bulb = math.exp(-((edge - tip * 0.7) / (tip * 0.7)) ^ 2)
			wide[r] = (1 - THIN * s.pulled * out * out * (3 - 2 * out)) * (1 + fat[r] * 0.8 + grip * s.pulled * (0.22 * bulb - 0.2 * pinch))
		end
		local scale, half = s.scale, s.half
		for i = 1, n do
			local x = scale * xs[i] + extra * far[i]
			local at = math.clamp((x / half + 1) / 2, 0, 1) * (RINGS - 1) + 1
			local r = math.min(math.floor(at), RINGS - 1)
			local t = at - r
			local w = scale * (wide[r] + (wide[r + 1] - wide[r]) * t)
			mesh:SetPosition(ids[i], Vector3.new(x, lift[r] + (lift[r + 1] - lift[r]) * t + ys[i] * w, push[r] + (push[r + 1] - push[r]) * t + zs[i] * w))
		end
		live.part.CFrame = s.cframe
	end
	return body
end
-- 몇 개만 돌려쓰는 묶음. 종류가 다르면 쉬고 있는 몸을 지우고 새로 만듭니다. 내가 든 말랑이가 먼저입니다.
type Slot = { body: any, user: any, mine: boolean }
function MeshBody.pool(parent: Instance, limit: number): any
	local slots: { Slot } = {}
	local making, retryAt, fails = false, 0, 0
	local pool = {}
	function pool.get(user: any): any
		for _, slot in slots do if slot.user == user then return slot.body end end
		return nil
	end
	function pool.release(user: any)
		for _, slot in slots do
			if slot.user == user then
				slot.user = nil
				slot.body.hide()
			end
		end
	end
	-- 아직 없으면 뒤에서 만들고 이번에는 nil을 돌려줍니다
	function pool.take(user: any, mine: boolean, kind: string): any
		for _, slot in slots do
			if slot.user == nil and slot.body.kind == kind then
				slot.user, slot.mine = user, mine
				slot.body.attach()
				return slot.body
			end
		end
		if making or os.clock() < retryAt then return nil end
		if #slots >= limit then
			local old: number? = nil
			for i, slot in slots do if slot.user == nil or (mine and not slot.mine and not old) then old = i end end
			if not old then return nil end
			slots[old].body.destroy()
			table.remove(slots, old)
		end
		making = true
		task.spawn(function()
			local ok, body = pcall(new, parent, kind)
			if ok and body then
				table.insert(slots, { body = body, user = nil, mine = false })
			else
				fails += 1
				retryAt = os.clock() + math.min(60, 5 * fails)
				if not ok then warn("[말랑이] 늘어나는 몸 대신 모델을 통째로 늘립니다: " .. tostring(body)) end
			end
			making = false
		end)
		return nil
	end
	return pool
end

-- 도감에서 만지는 몸. jelly는 이미 attach한 Jelly이고, 모델의 점마다 가까운 세 점의 움직임을 나눠 따라갑니다.
-- 메모리가 모자라면 점 대신 모델 전체가 눌리고 늘어납니다. 모델을 아예 못 그리면 nil
function MeshBody.touch(parent: Instance, kind: any, at: CFrame, scale: number, jelly: any): any
	local live = ModelKit.live(kind.mesh, Vector3.one * 9)
	if not live then
		local part = ModelKit.get(kind.mesh)
		if not part then return nil end
		local full = part.Size * scale
		local ends = { jelly.nearest(Vector3.xAxis), jelly.nearest(-Vector3.xAxis), jelly.nearest(Vector3.yAxis), jelly.nearest(-Vector3.yAxis), jelly.nearest(Vector3.zAxis), jelly.nearest(-Vector3.zAxis) }
		local function draw()
			local a, b, c, d, e, f = jelly.moved(ends[1]), jelly.moved(ends[2]), jelly.moved(ends[3]), jelly.moved(ends[4]), jelly.moved(ends[5]), jelly.moved(ends[6])
			local size = full + Vector3.new(a.X - b.X, c.Y - d.Y, e.Z - f.Z)
			part.Size = size:Max(full * 0.35)
			part.CFrame = at * CFrame.new((a + b + c + d + e + f) / 6)
		end
		draw()
		part.Parent = parent
		return { draw = draw, turn = function(now: CFrame)
			at = now
			draw()
		end, destroy = function() part:Destroy() end }
	end
	local mesh, ids, n = live.mesh, live.ids, #live.ids
	local dirs: { Vector3 } = jelly.dirs
	local rest: { Vector3 }, near: { { number } } = table.create(n, Vector3.zero), table.create(n)
	local clock = os.clock()
	for i, p in live.home do
		rest[i] = p * live.size / 2 * scale
		local d = if p.Magnitude > 0.01 then p.Unit else Vector3.yAxis
		local a, b, c, da, db, dc = 1, 1, 1, -2, -2, -2 -- 가장 가까운 세 점
		for q, other in dirs do
			local dot = other:Dot(d)
			if dot > da then
				a, b, c, da, db, dc = q, a, b, dot, da, db
			elseif dot > db then
				b, c, db, dc = q, b, dot, db
			elseif dot > dc then
				c, dc = q, dot
			end
		end
		local wa, wb, wc = 1 / (1.0005 - da), 1 / (1.0005 - db), 1 / (1.0005 - dc)
		local sum = wa + wb + wc
		near[i] = { a, b, c, wa / sum, wb / sum, wc / sum }
		mesh:SetPosition(ids[i], rest[i])
		if os.clock() - clock > 0.008 then -- 화면이 멈추지 않게 나눠서 셉니다
			task.wait()
			clock = os.clock()
		end
	end
	live.part.CFrame = at
	live.part.Parent = parent
	return {
		turn = function(now: CFrame) live.part.CFrame = now end,
		draw = function()
			local moved = table.create(#dirs, Vector3.zero)
			for q = 1, #dirs do moved[q] = jelly.moved(q) end
			for i = 1, n do
				local w = near[i]
				mesh:SetPosition(ids[i], rest[i] + moved[w[1]] * w[4] + moved[w[2]] * w[5] + moved[w[3]] * w[6])
			end
		end,
		destroy = live.destroy,
	}
end
return MeshBody
