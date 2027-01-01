--!strict
-- 들고 달리는 말랑이의 이어진 피부. Visuals.client.luau가 계산한 마디(node) 위에 씌웁니다.
-- 보이는 모습만 맡습니다. 늘어남과 놓치는 판정은 서버의 Carry.luau에 있고 여기와 관계없습니다.
-- 로딩창의 Toy3D처럼 EditableMesh를 쓰므로 한 번에 몇 개만 만들고, 못 만들면 예전처럼 공을 이은 모습이 나옵니다.
local AssetService = game:GetService("AssetService")

-- 느낌을 바꾸는 값
local FEEL = {
	GRIP = 0.24, -- 손에 쥐인 자리가 눌리는 깊이
	TIP = 0.2, -- 손 바깥쪽 끝이 볼록해지는 정도
	WOBBLE = 210, WOBBLE_DAMP = 5.5, -- 출렁이는 빠르기, 잦아드는 빠르기
	SPREAD = 620, -- 출렁임이 옆으로 번지는 빠르기
	STEP = 1.5, -- 달릴 때 발걸음마다 출렁이는 세기
	SNAP = 0.55, -- 갑자기 늘거나 줄 때 출렁이는 세기
	SAG = 0.16, -- 바닥에 놓였을 때 퍼지는 정도
}
local RINGS, AROUND = 25, 18 -- 길이 방향의 고리, 둘레의 점
local LONG, THICK = 22, 7 -- 메시가 차지하는 상자(스터드)

local SoftBody = {}
SoftBody.FEEL = FEEL
export type Body = { attach: (color: Color3, tip: Color3) -> (), draw: (nodes: { any }, radius: number, profile: (number) -> number, held: boolean, speed: number, stretch: number, floor: number?, dt: number) -> number, hide: () -> (), destroy: () -> () }

-- 고리마다 굵기가 용수철처럼 출렁입니다(0 = 제 굵기, 양수 = 굵어짐). Blender 말랑이(MeshBody.luau)도 함께 씁니다.
SoftBody.RINGS = RINGS
function SoftBody.shake(): any
	local fat, fatSpeed = table.create(RINGS, 0), table.create(RINGS, 0)
	local grip, gripSpeed, lastStretch, steps = 0, 0, 1, 0
	local shake = { fat = fat }
	function shake.reset()
		for r = 1, RINGS do fat[r], fatSpeed[r] = 0, 0 end
		grip, gripSpeed, lastStretch, steps = 0, 0, 1, 0
	end
	local function wobble(held: boolean, speed: number, stretch: number, dt: number)
		gripSpeed += (((if held then 1 else 0) - grip) * 260 - gripSpeed * 15) * dt
		grip += gripSpeed * dt
		-- 늘어난 정도가 갑자기 바뀌면(놓쳤을 때 퉁) 가운데부터 크게 출렁입니다
		local jerk = math.clamp((lastStretch - stretch) / math.max(dt, 1e-3), -14, 14)
		lastStretch = stretch
		local before = steps
		steps += dt * (if held then math.clamp(speed / 7, 0, 4.5) else 0)
		local stomp = math.floor(steps) ~= math.floor(before)
		for r = 1, RINGS do
			local t = (r - 1) / (RINGS - 1)
			local left, right = fat[math.max(1, r - 1)], fat[math.min(RINGS, r + 1)]
			local push = -FEEL.WOBBLE * fat[r] - FEEL.WOBBLE_DAMP * fatSpeed[r] + FEEL.SPREAD * (left + right - 2 * fat[r])
			push += jerk * FEEL.SNAP * math.sin(math.pi * t)
			fatSpeed[r] += push * dt
			if stomp then -- 발걸음은 한쪽 끝에서 시작해 반대쪽으로 번집니다
				local from = if math.floor(steps) % 2 == 0 then 0.15 else 0.85
				fatSpeed[r] += FEEL.STEP * math.exp(-((t - from) / 0.16) ^ 2)
			end
		end
		for r = 1, RINGS do
			fat[r] = math.clamp(fat[r] + fatSpeed[r] * dt, -0.32, 0.42)
		end
	end
	function shake.step(held: boolean, speed: number, stretch: number, dt: number): number -- 손에 쥔 정도(0~1)를 돌려줍니다
		local left = math.min(dt, 0.05)
		while left > 1e-4 do
			local slice = math.min(left, 1 / 120)
			wobble(held, speed, stretch, slice)
			left -= slice
		end
		return grip
	end
	return shake
end
-- 마디를 부드럽게 이은 곡선 위의 자리
function SoftBody.along(nodes: { any }, u: number): Vector3
	local n = #nodes
	local x = math.clamp(u, 0, 1) * (n - 1) + 1
	local i = math.min(math.floor(x), n - 1)
	local t = x - i
	local a, b, c, d = nodes[math.max(1, i - 1)].pos, nodes[i].pos, nodes[i + 1].pos, nodes[math.min(n, i + 2)].pos
	return (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * (t * t) + (b * 3 - a - c * 3 + d) * (t * t * t)) * 0.5
end
function SoftBody.new(parent: Instance): Body?
	local mesh = AssetService:CreateEditableMesh() :: any
	if not mesh then return nil end
	local count = RINGS * AROUND + 2
	local first, last = count - 1, count -- 양끝 한가운데 점
	local ids, normalIds, colorIds = table.create(count), table.create(count), table.create(count)
	local pos: { Vector3 }, normal: { Vector3 } = table.create(count, Vector3.zero), table.create(count, Vector3.zero)
	local circle: { { number } } = {}
	for k = 1, AROUND do
		local a = (k - 1) / AROUND * math.pi * 2
		circle[k] = { math.cos(a), math.sin(a) }
	end
	for i = 1, count do -- 처음에는 상자를 꽉 채운 모양으로 만들어 크기를 정합니다
		local ring, k = (i - 1) // AROUND, (i - 1) % AROUND + 1
		local p = if i == first then Vector3.new(-LONG / 2, 0, 0) elseif i == last then Vector3.new(LONG / 2, 0, 0)
			else Vector3.new((ring / (RINGS - 1) - 0.5) * LONG, circle[k][1] * THICK / 2, circle[k][2] * THICK / 2)
		ids[i], normalIds[i], colorIds[i] = mesh:AddVertex(p), mesh:AddNormal(Vector3.yAxis), mesh:AddColor(Color3.new(1, 1, 1), 1)
	end
	local faces: { { number } } = {}
	for r = 0, RINGS - 2 do
		for k = 1, AROUND do
			local a, b = r * AROUND + k, r * AROUND + k % AROUND + 1
			table.insert(faces, { a, b, a + AROUND })
			table.insert(faces, { b, b + AROUND, a + AROUND })
		end
	end
	for k = 1, AROUND do
		table.insert(faces, { first, k % AROUND + 1, k })
		table.insert(faces, { last, (RINGS - 1) * AROUND + k, (RINGS - 1) * AROUND + k % AROUND + 1 })
	end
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
	local part = made :: any
	part.Name, part.Size, part.Color, part.Material = "SoftBody", Vector3.new(LONG, THICK, THICK), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false

	local shake = SoftBody.shake()
	local fat = shake.fat
	local axis = Vector3.xAxis -- 몸이 놓인 방향. 짧아져도 갑자기 뒤집히지 않게 기억해 둡니다
	local body = {}
	function body.attach(color: Color3, tip: Color3)
		for i = 1, count do
			local ring = if i == first then 0 elseif i == last then RINGS - 1 else (i - 1) // AROUND
			local up = if i >= first then 0 else circle[(i - 1) % AROUND + 1][1]
			local t = math.abs(ring / (RINGS - 1) * 2 - 1)
			local base = color:Lerp(tip, 0.25 * t * t)
			mesh:SetColor(colorIds[i], if up > 0 then base:Lerp(Color3.new(1, 1, 1), up * 0.14) else base:Lerp(Color3.new(0.35, 0.16, 0.24), -up * 0.13))
		end
		shake.reset()
		part.Parent = parent
	end
	function body.hide() part.Parent = nil end
	function body.destroy()
		part:Destroy()
		mesh:Destroy()
	end
	-- 한 번 그리고, 가운데의 굵기 배율을 돌려줍니다(얼굴을 표면에 붙이는 데 씁니다)
	function body.draw(nodes: { any }, radius: number, profile: (number) -> number, held: boolean, speed: number, stretch: number, floor: number?, dt: number): number
		local grip = shake.step(held, speed, stretch, dt)
		local n = #nodes
		local head, tail = nodes[1].pos, nodes[n].pos
		local span = tail - head
		if held and span.Magnitude > 1 then
			axis = span.Unit
		elseif Vector3.new(span.X, 0, span.Z).Magnitude > 1.5 then
			axis = axis:Lerp(Vector3.new(span.X, 0, span.Z).Unit, math.min(1, dt * 10))
			axis = if axis.Magnitude > 0.1 then axis.Unit else Vector3.new(span.X, 0, span.Z).Unit
		end
		local side = axis:Cross(Vector3.yAxis)
		side = if side.Magnitude > 0.05 then side.Unit else Vector3.zAxis
		local up = side:Cross(axis)
		local middle = (head + tail) / 2
		local long = math.max(0, span:Dot(axis)) -- 양끝 마디 사이의 길이
		local tip = radius * profile(0)
		local half = math.max(long / 2 + tip, radius * 0.94)
		-- 0이면 둥근 찹쌀떡, 1이면 길게 늘어난 떡. 그 사이는 부드럽게 섞습니다
		local pulled = math.clamp((half / radius - 1.05) / 2, 0, 1)
		pulled = pulled * pulled * (3 - 2 * pulled)
		local function put(i: number, p: Vector3)
			if floor then p = Vector3.new(p.X, math.max(floor, p.Y - radius * FEEL.SAG), p.Z) end -- 바닥에 놓이면 밑이 납작해집니다
			local d = p - middle
			pos[i] = Vector3.new(d:Dot(axis), d:Dot(up), d:Dot(side))
		end
		for ring = 0, RINGS + 1 do -- 0과 RINGS + 1은 양끝의 한 점
			local x = -math.cos(ring / (RINGS + 1) * math.pi)
			local u = if long > 0.1 then math.clamp(x * half / long + 0.5, 0, 1) else 0.5
			-- 마디가 휜 만큼 몸도 휩니다(길이 방향은 빼고)
			local bend = SoftBody.along(nodes, u) - (middle + axis * ((u - 0.5) * long))
			bend -= axis * bend:Dot(axis)
			local center = middle + axis * (x * half) + bend * (0.35 + 0.65 * pulled)
			if ring == 0 or ring == RINGS + 1 then
				put(if ring == 0 then first else last, center)
				continue
			end
			local round = math.sqrt(1 - x * x) * radius
			local edge = half - math.abs(x) * half -- 끝에서 떨어진 거리(스터드)
			local cap = if edge < tip then math.sqrt(1 - (1 - edge / tip) ^ 2) else 1
			local wide = round + (radius * profile(u) * cap - round) * pulled
			-- 손에 쥔 자리는 잘록하게, 손 바깥 끝은 볼록하게
			local pinch = FEEL.GRIP * math.exp(-((edge - tip * 1.9) / (tip * 0.9)) ^ 2)
			local bulb = FEEL.TIP * math.exp(-((edge - tip * 0.7) / (tip * 0.7)) ^ 2)
			wide *= 1 + fat[ring] + grip * (bulb - pinch)
			for k = 1, AROUND do
				local c = circle[k]
				local spread = if floor then 1 + FEEL.SAG * (1 - c[1]) * 0.6 else 1 -- 놓이면 아래쪽이 옆으로 퍼집니다
				put((ring - 1) * AROUND + k, center + up * (c[1] * wide) + side * (c[2] * wide * spread))
			end
		end
		for i = 1, count do normal[i] = Vector3.zero end
		for _, f in faces do
			local a, b, c = f[1], f[2], f[3]
			local face = (pos[b] - pos[a]):Cross(pos[c] - pos[a])
			normal[a] += face
			normal[b] += face
			normal[c] += face
		end
		for i = 1, count do
			mesh:SetPosition(ids[i], pos[i])
			if normal[i].Magnitude > 1e-6 then mesh:SetNormal(normalIds[i], normal[i].Unit) end
		end
		part.CFrame = CFrame.fromMatrix(middle, axis, up, side)
		return 1 + fat[(RINGS + 1) // 2]
	end
	return body
end

-- 몇 개만 돌려쓰는 묶음. 내가 든 말랑이가 먼저입니다.
type Slot = { body: Body, user: any, mine: boolean }
function SoftBody.pool(parent: Instance, limit: number): any
	local slots: { Slot } = {}
	local making, retryAt, fails = false, 0, 0
	local pool = {}
	function pool.get(user: any): Body?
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
	-- 피부를 빌립니다. 아직 없으면 뒤에서 만들고 이번에는 nil을 돌려줍니다.
	function pool.take(user: any, mine: boolean, color: Color3, tip: Color3): Body?
		local found: Slot? = nil
		for _, slot in slots do if slot.user == nil then found = slot end end
		if not found and #slots < limit and not making and os.clock() >= retryAt then
			making = true
			task.spawn(function()
				local ok, body = pcall(SoftBody.new, parent)
				if ok and body then
					table.insert(slots, { body = body, user = nil, mine = false })
				else
					fails += 1
					retryAt = os.clock() + math.min(60, 5 * fails) -- 메모리가 잠깐 모자랐을 수 있어 조금 뒤 다시 시도합니다
					if fails == 1 then warn("[말랑이] 이어진 피부 대신 예전 모습으로 보여줍니다: " .. tostring(if ok then "메모리 부족" else body)) end
				end
				making = false
			end)
		end
		if not found and mine then
			for _, slot in slots do if not slot.mine then found = slot end end
		end
		if not found then return nil end
		found.user, found.mine = user, mine
		found.body.attach(color, tip)
		return found.body
	end
	return pool
end
return SoftBody
