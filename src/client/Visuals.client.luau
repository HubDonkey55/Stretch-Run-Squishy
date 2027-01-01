--!strict
-- 말랑이, 몬스터, AI 동료, 손님, 문의 모습을 그립니다. 판정은 하지 않습니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local Looks = require(Shared:WaitForChild("Looks")) :: any
local Avatars = require(script.Parent:WaitForChild("Avatars")) :: any
local ModelKit = require(script.Parent:WaitForChild("ModelKit")) :: any
local viewOf = require(script.Parent:WaitForChild("MonsterView")) :: any
local OpenEffect = require(script.Parent:WaitForChild("OpenEffect")) :: any
local SoftBody = require(script.Parent:WaitForChild("SoftBody")) :: any
local MeshBody = require(script.Parent:WaitForChild("MeshBody")) :: any
local config = Shared:WaitForChild("MallangiConfig")
local items = ReplicatedStorage:WaitForChild("Items")
local actorFolder = ReplicatedStorage:WaitForChild("Actors")
local world = workspace:WaitForChild("World")
local player = Players.LocalPlayer
local NODES, VIEW = 15, 220
local function cfg(name: string): number return config:GetAttribute(name) :: number end
local visuals = Instance.new("Folder")
visuals.Name = "Visuals"
visuals.Parent = workspace

local function tag(adornee: Instance, text: string, height: number, size: number): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = UDim2.fromScale(size * 5, size)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = math.clamp(size * 60, 60, 260) -- 멀어서 글씨가 뭉개질 만큼 작아지면 숨깁니다
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Fonts.title
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeColor3 = Looks.INK
	label.TextStrokeTransparency = 0.35
	label.Text = text
	label.Parent = gui
	gui.Parent = adornee
	return label
end

-- 배우(몬스터, AI 동료)
type Actor = { folder: Instance, model: Model, body: any, pos: Vector3, look: Vector3, label: TextLabel?, bob: number, mode: any, guard: boolean }
local actors: { [Instance]: Actor } = {}
local DEN_TALL = 1.2 -- build_world.py에서 몬스터 집을 높인 배율
local dressLater: (Instance) -> ()
local dressGuard: (Instance) -> ()
local function addActor(folder: Instance)
	local pos = folder:GetAttribute("Pos") :: Vector3
	local extra = folder:GetAttribute("Extra") :: number
	local model: Model
	local label: TextLabel? = nil
	if folder:GetAttribute("Role") == "monster" then
		local zone, variant = extra // 10, extra % 10
		local info = Catalog.monstersByZone[zone][variant] or Catalog.monsters[zone]
		local size = (1.7 + zone * 0.35) * (info.size or 1)
		model = Looks.actor("monster", info.color, size, info)
		label = tag(model.PrimaryPart :: BasePart, info.name, 4.4 * size, 3.1)
	else
		local skin = Catalog.characters[(extra - 1) % #Catalog.characters + 1]
		model = Looks.actor("partner", skin.color, 0.9, skin)
	end
	model.Parent = visuals
	actors[folder] = { folder = folder, model = model, body = Avatars.simple(model), pos = pos, look = Vector3.new(0, 0, 1), label = label, bob = 0, mode = nil, guard = false }
	if folder:GetAttribute("Role") == "monster" then task.spawn(dressGuard, folder) end
	folder:GetAttributeChangedSignal("Avatar"):Connect(function() task.spawn(dressLater, folder) end)
	task.spawn(dressLater, folder)
end
-- 동그란 임시 캐릭터를 친구 아바타로 바꿉니다
local function dress(a: Actor)
	local id = a.folder:GetAttribute("Avatar")
	if type(id) ~= "number" or id == 0 then return end
	local body = Avatars.load(id, visuals)
	if not body then return end
	if actors[a.folder] ~= a then
		body.model:Destroy()
		return
	end
	a.model:Destroy()
	a.model, a.body = body.model, body
end
-- 임시 몬스터를 Blender로 만든 경비원으로 바꿉니다. 못 만들면 임시 모습 그대로 둡니다.
dressGuard = function(folder: Instance)
	local extra = folder:GetAttribute("Extra") :: number
	local info = Catalog.monstersByZone[extra // 10][extra % 10]
	local guard = info and Looks.GUARDS[info.species]
	if not guard then return end
	local mesh = ModelKit.get(guard.kind)
	local a = actors[folder]
	if not mesh or not a then return end
	local data = ModelKit.data(guard.kind)
	local model = Looks.guard(guard, mesh, data)
	a.model:Destroy()
	model.Parent = visuals
	a.model, a.body, a.mode, a.guard = model, Avatars.simple(model), nil, true
	a.body.sway = 0.09
	a.label = tag(model.PrimaryPart :: BasePart, info.name, data.size.Y / 2 + 2.2, 3.1)
end
dressLater = function(folder: Instance)
	if actors[folder] then dress(actors[folder]) end
end
for _, f in actorFolder:GetChildren() do addActor(f) end
actorFolder.ChildAdded:Connect(addActor)
actorFolder.ChildRemoved:Connect(function(f: Instance)
	if actors[f] then actors[f].model:Destroy() end
	actors[f] = nil
end)
local function drawActors(dt: number)
	for folder, a in actors do
		local now = viewOf(folder) -- 나를 쫓는 몬스터의 자리와 상태
		local goal = now:GetAttribute("Pos") :: Vector3
		local move = goal - a.pos
		if move.Magnitude > 40 then a.pos = goal else a.pos += move * math.min(1, dt * 14) end
		local flat = Vector3.new(move.X, 0, move.Z)
		local walking = flat.Magnitude > 0.15
		if walking then
			a.look = a.look:Lerp(flat.Unit, math.min(1, dt * 10))
		elseif now:GetAttribute("Mode") == "sleep" then -- 집에 돌아오면 문 쪽을 보고 잡니다
			a.look = a.look:Lerp(Vector3.new(0, 0, 1), math.min(1, dt * 5))
		end
		a.bob += dt * (if walking then 16 else 2)
		local lookAt = if a.look.Magnitude > 0.05 then a.look else Vector3.new(0, 0, 1)
		Avatars.move(a.body, a.pos, lookAt, walking, a.bob)
		if a.label then
			local extra = folder:GetAttribute("Extra") :: number
			local info = Catalog.monstersByZone[extra // 10][extra % 10] or Catalog.monsters[extra // 10]
			local mode = now:GetAttribute("Mode")
			a.label.Text = if mode == "alert" then "!" elseif mode == "chase" then "!" elseif mode == "sleep" then info.name .. " Zzz" else info.name
			local angry = mode == "alert" or mode == "chase"
			a.label.TextColor3 = if angry then Color3.fromRGB(216, 120, 125) else Color3.new(1, 1, 1)
			if mode ~= a.mode then
				if a.guard then -- 집에서 잘 때는 이름표를 지붕 위로 올립니다
					local kind = Looks.GUARDS[info.species].kind
					local tall = ModelKit.data(kind).size.Y / 2
					local roof = ModelKit.data((string.gsub(kind, "Monster", "Den"))).size.Y * DEN_TALL
					local gui = a.label.Parent :: BillboardGui
					gui.StudsOffsetWorldSpace = Vector3.new(0, if mode == "sleep" then roof + 2.5 - tall else tall + 2.2, 0)
				end
				a.mode = mode -- 화나면 눈이 빨개지고, Blender 몬스터는 잘 때 눈을 감습니다
				for _, part in a.model:GetChildren() do
					if part:IsA("BasePart") and part.Name == "Eye" then
						local open = part:GetAttribute("Open") :: Vector3?
						part.Color = if angry then Color3.fromRGB(211, 104, 104) else Looks.INK
						if open then
							part.Size = if mode == "sleep" then Vector3.new(open.X * 1.15, open.Y * 0.16, open.Z) else open
						else
							part.Material = if angry then Enum.Material.Neon else Enum.Material.SmoothPlastic
						end
					elseif part:IsA("BasePart") and part.Name == "EyeShine" and part.Parent and a.guard then
						part.Transparency = if mode == "sleep" then 1 else 0
					end
				end
			end
		end
	end
end

-- 손의 위치
local function rootOf(userId: number): BasePart?
	local other = Players:GetPlayerByUserId(userId)
	local character = other and other.Character
	return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
local function partnerHand(userId: number): Vector3?
	local folder = actorFolder:FindFirstChild("Partner" .. userId)
	local a = folder and actors[folder]
	return if a then a.pos + Vector3.new(0, 2.6, 0) else nil
end
local function hands(folder: Instance): (Vector3?, Vector3?)
	local a, b = rootOf(folder:GetAttribute("A") :: number), nil :: Vector3?
	if folder:GetAttribute("Ai") then
		b = partnerHand(folder:GetAttribute("A") :: number)
	else
		local rb = rootOf(folder:GetAttribute("B") :: number)
		b = if rb then rb.Position else nil
	end
	return if a then a.Position else nil, b
end

-- 말랑이
type Node = { pos: Vector3, vel: Vector3, part: Part }
type Squish = { folder: Instance, model: Model, nodes: { Node }, eyes: { Part }, cheeks: { Part }, radius: number, kind: any, label: TextLabel, shown: boolean, box: Model?, boxLabel: TextLabel?, lid: BasePart?, boxBody: BasePart?, boxed: boolean, burst: number, topper: Model?, revealed: boolean, pedestal: Model?, skinned: boolean, lastHand: Vector3?, still: MeshPart?, stillSize: Vector3, pose: any, meshed: boolean, asked: boolean }
local squishes: { Squish } = {}
-- 가까운 말랑이 몇 개에만 이어진 피부를 씌웁니다. 휴대폰은 메모리가 적어 하나만(내가 든 것 우선)
local SKIN_NEAR = 110
local skins = SoftBody.pool(visuals, if game:GetService("UserInputService").TouchEnabled then 1 else 2)
local bodies = MeshBody.pool(visuals, if game:GetService("UserInputService").TouchEnabled then 1 else 2) -- Blender 말랑이의 늘어나는 몸
local function showNodes(q: Squish, on: boolean)
	for _, node in q.nodes do node.part.Transparency = if on then 0 else 1 end
end
local function handSpeed(q: Squish, a: Vector3?, b: Vector3?, center: Vector3, dt: number): number
	local now = if a and b then (a + b) / 2 else center
	local last = q.lastHand
	q.lastHand = if a and b then now else nil
	return if last and a and b then math.min(60, Vector3.new(now.X - last.X, 0, now.Z - last.Z).Magnitude / math.max(dt, 1e-3)) else 0
end
-- 도형으로 그린 몸(공, 눈, 볼)을 숨기거나 되돌립니다
local function setMeshed(q: Squish, on: boolean)
	if q.meshed == on then return end
	q.meshed = on
	if on and q.skinned then
		skins.release(q)
		q.skinned = false
	end
	showNodes(q, not on)
	for _, list in { q.eyes, q.cheeks } do for _, part in list do part.Transparency = if on then 1 else 0 end end
	if on then
		if q.topper then q.topper.Parent = nil end
	else
		bodies.release(q)
		if q.still then q.still.Parent = nil end
	end
end
-- Blender 모델이 있는 말랑이를 그립니다. 아직 준비되지 않았으면 false를 돌려주고 예전 모습으로 그립니다
local function drawMesh(q: Squish, a: Vector3?, b: Vector3?, stretch: number, rest: number, eye: Vector3, dt: number): boolean
	local kind = q.kind
	if not kind.mesh then return false end
	if not q.still then
		local part = ModelKit.peek(kind.mesh)
		if not part then
			if not q.asked then
				q.asked = true
				task.spawn(ModelKit.get, kind.mesh)
			end
			return false
		end
		q.still, q.stillSize = part, part.Size
	end
	setMeshed(q, true)
	local still, held = q.still :: MeshPart, a ~= nil and b ~= nil
	local center = q.nodes[(NODES + 1) // 2].pos
	local mine = q.folder:GetAttribute("A") == player.UserId or q.folder:GetAttribute("B") == player.UserId
	local speed = handSpeed(q, a, b, center, dt)
	local body = bodies.get(q)
	if body and (center - eye).Magnitude > SKIN_NEAR * 1.2 then
		bodies.release(q)
		body = nil
	elseif not body and (center - eye).Magnitude < SKIN_NEAR then
		body = bodies.take(q, mine, kind.mesh)
	end
	still.Parent = if body then nil else visuals
	if body then
		body.draw(q.pose, q.nodes, q.radius, rest, held, speed, stretch, eye, dt)
	else
		MeshBody.still(still, q.stillSize, q.pose, q.nodes, q.radius, rest, held, eye, dt)
	end
	return true
end
-- 피부를 씌웠으면 가운데의 굵기 배율을, 아니면 1을 돌려줍니다
local function drawSkin(q: Squish, a: Vector3?, b: Vector3?, stretch: number, floor: number, eye: Vector3, dt: number): number
	local center = q.nodes[(NODES + 1) // 2].pos
	local mine = q.folder:GetAttribute("A") == player.UserId or q.folder:GetAttribute("B") == player.UserId
	local body = skins.get(q)
	if body and (center - eye).Magnitude > SKIN_NEAR * 1.2 then
		skins.release(q)
		body = nil
	elseif not body and (center - eye).Magnitude < SKIN_NEAR then
		body = skins.take(q, mine, q.kind.color, q.kind.tip)
	end
	if (body ~= nil) ~= q.skinned then
		q.skinned = body ~= nil
		showNodes(q, not q.skinned)
	end
	if not body then return 1 end
	local held = a ~= nil and b ~= nil
	return body.draw(q.nodes, q.radius, Rules.profile, held, handSpeed(q, a, b, center, dt), stretch, if held then nil else floor, dt)
end
local OPEN_TIME, BOX_Y = 0.75, -0.95 -- 상자가 열리는 시간, 말랑이 자리에서 상자 바닥까지
-- 컵케이크 상자. Blender 모델이 준비되기 전에는 네모 상자를 보여줍니다. 둘 다 바닥이 기준입니다.
local function makeBox(q: Squish, color: Color3): Model
	local body, lid = ModelKit.peek("MallangiBox", color), ModelKit.peek("MallangiLid", color)
	if not body or not lid then
		local simple = Looks.box(color)
		simple:SetAttribute("Lift", 2)
		q.lid, q.boxBody = nil, nil
		return simple
	end
	local m = Instance.new("Model")
	m.Name = "Box"
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency = "Root", Vector3.one, 1
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow = true, false, false, false, false
	root.Parent = m
	body.Parent, lid.Parent = m, m
	m.PrimaryPart = root
	q.lid, q.boxBody = lid, body
	return m
end
-- open은 0(닫힘)~1(다 열림). 몸통은 납작해졌다 튀어 오르며 작아지고, 뚜껑은 돌면서 날아갑니다.
local function poseBox(q: Squish, base: CFrame, open: number)
	local box = q.box :: Model
	box:PivotTo(base * CFrame.new(0, (box:GetAttribute("Lift") or 0) :: number, 0))
	if not q.lid or not q.boxBody then return end
	local b, l = ModelKit.data("MallangiBox"), ModelKit.data("MallangiLid")
	local squash = math.sin(math.min(1, open / 0.35) * math.pi) * 0.3
	local shrink = 1 - math.clamp((open - 0.45) / 0.55, 0, 1) ^ 2
	local scale = Vector3.new((1 + squash * 0.6) * shrink, (1 - squash) * shrink, (1 + squash * 0.6) * shrink)
	q.boxBody.Size = b.size * math.max(0.02, shrink) * Vector3.new(1 + squash * 0.6, 1 - squash, 1 + squash * 0.6)
	q.boxBody.CFrame = base * CFrame.new(b.center * scale)
	local fly = math.clamp((open - 0.12) / 0.88, 0, 1)
	q.lid.Size = l.size * math.max(0.02, 1 - fly ^ 3)
	q.lid.CFrame = base * CFrame.new(fly * 3, 3.35 * scale.Y + math.sin(fly * math.pi * 0.62) * 11, 0) * CFrame.Angles(fly * 5, fly * 7, 0) * CFrame.new(l.center)
end
local function setBox(q: Squish, rarity: any)
	if q.box then q.box:Destroy() end
	local box = makeBox(q, rarity.color)
	local lift = (box:GetAttribute("Lift") or 0) :: number
	local tagLabel = tag(box.PrimaryPart :: BasePart, rarity.name, 8.6 - lift, 2)
	tagLabel.TextColor3 = rarity.color
	if q.kind.rarity >= 4 then -- 전설과 신화는 멀리서도 빛기둥이 보입니다
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = rarity.color, 26, 0.5, false
		light.Parent = box.PrimaryPart
		local beam = Looks.ball(box, "Pillar", Vector3.new(2.4, 60, 2.4), rarity.color, CFrame.new(0, 32, 0))
		beam.Material, beam.Transparency, beam.CastShadow = Enum.Material.Neon, 0.72, false
	end
	q.box, q.boxLabel = box, tagLabel
	-- 박스 아래 등급 받침
	if q.pedestal then q.pedestal:Destroy() end
	local ring = ModelKit.peek("NestRing", rarity.color)
	if ring then
		local m = Instance.new("Model")
		m.Name = "Pedestal"
		ring.CastShadow = false
		ring.Parent = m
		m.PrimaryPart = ring
		q.pedestal = m
	else
		q.pedestal = Looks.pedestal(rarity.color, q.kind.rarity)
	end
end
local function paint(q: Squish)
	setMeshed(q, false)
	if q.still then q.still:Destroy() end
	q.still, q.asked = nil, false
	q.kind = Catalog.byId[q.folder:GetAttribute("Kind")]
	local rarity = Catalog.rarity(q.kind)
	for i, node in q.nodes do
		local t = math.abs((i - 1) / (NODES - 1) * 2 - 1)
		-- 집에 도착할 때까지는 박스 색만 보여 어떤 말랑이인지 모릅니다
		node.part.Color = rarity.color:Lerp(Color3.new(1, 1, 1), 0.35 * t ^ 2)
		node.part.Material = Enum.Material.SmoothPlastic
	end
	q.label.Text = "???"
	q.label.TextColor3 = rarity.color
	setBox(q, rarity)
	if not q.lid then -- 모델이 다 만들어지면 네모 상자를 바꿉니다
		task.spawn(function()
			local ok = true
			for _, kind in { "MallangiBox", "MallangiLid", "NestRing" } do
				if not ModelKit.get(kind, rarity.color) then ok = false end
			end
			if ok and Catalog.rarity(q.kind) == rarity and not q.lid then setBox(q, rarity) end
		end)
	end
	-- 도감과 같은 장식 모형. 박스가 터지면 몸 위에 붙어 늘어남을 따라갑니다.
	if q.topper then q.topper:Destroy() end
	q.topper, q.revealed = Looks.topper(q.kind), false
end
local function addSquish(folder: Instance)
	local model = Instance.new("Model")
	model.Name = folder.Name
	local rest = folder:GetAttribute("Rest") :: Vector3
	local nodes: { Node } = {}
	for i = 1, NODES do
		nodes[i] = { pos = rest, vel = Vector3.zero, part = Looks.ball(model, "Node", Vector3.one, Color3.new(1, 1, 1), CFrame.new(rest)) }
	end
	local function pair(name: string, color: Color3): { Part }
		return { Looks.ball(model, name, Vector3.one, color, CFrame.new(rest)), Looks.ball(model, name, Vector3.one, color, CFrame.new(rest)) }
	end
	local q: Squish = {
		folder = folder, model = model, nodes = nodes, eyes = pair("Eye", Looks.INK), cheeks = pair("Cheek", Looks.CHEEK),
		radius = cfg("RestRadius"), kind = Catalog.list[1], label = tag(nodes[(NODES + 1) // 2].part, "", 4.5, 1.6), shown = false, box = nil, boxLabel = nil, lid = nil, boxBody = nil, boxed = true, burst = 0, topper = nil, revealed = false, pedestal = nil, skinned = false, lastHand = nil,
		still = nil, stillSize = Vector3.one, pose = MeshBody.pose(), meshed = false, asked = false,
	}
	paint(q)
	folder:GetAttributeChangedSignal("Kind"):Connect(function() paint(q) end)
	table.insert(squishes, q)
end
for _, f in items:GetChildren() do addSquish(f) end
items.ChildAdded:Connect(addSquish)
items.ChildRemoved:Connect(function(f: Instance) -- 튜토리얼 말랑이처럼 아예 없어지는 것
	for i, q in squishes do
		if q.folder ~= f then continue end
		table.remove(squishes, i)
		if q.skinned then skins.release(q) end
		setMeshed(q, false)
		if q.still then q.still:Destroy() end
		for _, thing in { q.model, q.box, q.topper, q.pedestal } :: { any } do thing:Destroy() end
		break
	end
end)

local function drawSquish(q: Squish, dt: number, eye: Vector3)
	local folder = q.folder
	local phase = folder:GetAttribute("Phase")
	local rest = folder:GetAttribute("Rest") :: Vector3
	local a, b = nil :: Vector3?, nil :: Vector3?
	if phase == "held" then a, b = hands(folder) end
	local visible = phase ~= "gone" and ((if a then a else rest) - eye).Magnitude < VIEW
	-- 둥지에서는 박스, 잡는 순간 박스가 터지며 말랑이가 나옵니다
	local boxed = folder:GetAttribute("Boxed") == true
	local box = q.box
	if box then
		if q.boxed and not boxed and phase == "held" then
			q.burst = OPEN_TIME
			if (rest - eye).Magnitude < 260 then OpenEffect.play(visuals, rest + Vector3.new(0, 1.5, 0), Catalog.rarity(q.kind).color, q.kind.rarity) end
		end
		q.burst = math.max(0, q.burst - dt)
		local far = 700 -- 박스와 빛기둥은 멀리서도 보입니다
		local showBox = (boxed and phase ~= "gone" and (rest - eye).Magnitude < far) or q.burst > 0
		box.Parent = if showBox then visuals else nil
		if showBox then
			local wiggle = if phase == "waiting" then math.sin(os.clock() * 40) * 0.12 else math.sin(os.clock() * 2 + rest.X) * 0.04
			local open = if q.burst > 0 then 1 - q.burst / OPEN_TIME else 0
			local lift = if q.burst > 0 then (if q.lid then 0 else open * 14) else math.abs(math.sin(os.clock() * 2 + rest.Z)) * 0.4
			poseBox(q, CFrame.new(rest + Vector3.new(0, lift + BOX_Y, 0)) * CFrame.Angles(wiggle, os.clock() * 0.5, wiggle), open)
			if q.boxLabel then (q.boxLabel.Parent :: BillboardGui).Enabled = q.burst <= 0 end
		end
	end
	if q.pedestal then
		local showPedestal = boxed and phase ~= "gone" and (rest - eye).Magnitude < 700
		q.pedestal.Parent = if showPedestal then visuals else nil
		if showPedestal then q.pedestal:PivotTo(CFrame.new(rest + Vector3.new(0, if q.lid then -1.3 else -2.5, 0))) end
	end
	q.boxed = boxed
	if boxed then visible = false end
	if not boxed and not q.revealed then -- 공개: 실제 색과 이름, 장식이 붙습니다
		q.revealed = true
		for i, node in q.nodes do
			local t = math.abs((i - 1) / (NODES - 1) * 2 - 1)
			node.part.Color = q.kind.color:Lerp(q.kind.tip, 0.25 * t ^ 2)
		end
		q.label.Text = q.kind.name
		q.label.TextColor3 = Color3.new(1, 1, 1)
	end
	if visible ~= q.shown then
		q.shown = visible
		q.model.Parent = if visible then visuals else nil
		if visible then
			for _, node in q.nodes do node.pos, node.vel = rest, Vector3.zero end
		end
	end
	if not visible then
		-- 배달했거나 멀어지면 장식도 함께 숨깁니다. 안 그러면 그 자리에 떠 있습니다.
		if q.topper then q.topper.Parent = nil end
		setMeshed(q, false)
		if q.skinned then
			skins.release(q)
			q.skinned, q.lastHand = false, nil
			showNodes(q, true)
		end
		return
	end
	local restRadius = cfg("RestRadius") * q.kind.scale
	local s = if a and b then Rules.stretch((a - b).Magnitude, cfg("RestLength")) else 1
	local wanted = if a and b then Rules.radius(s, restRadius) else restRadius
	local steps = math.max(1, math.ceil(dt * 120))
	local h, k = dt / steps, q.kind.stiffness
	local damp = math.exp(-q.kind.damping * h)
	local floor = rest.Y - 2.4
	for _ = 1, steps do
		q.radius += (wanted - q.radius) * math.min(1, h * k / 12)
		for i, node in q.nodes do
			local t = (i - 1) / (NODES - 1)
			local target = if a and b
				then a:Lerp(b, t) - Vector3.new(0, math.max(0, 1.6 - s) * 1.6 * math.sin(math.pi * t), 0)
				else rest + Vector3.new((t - 0.5) * 3.4 * q.kind.scale, 0, 0)
			node.vel = (node.vel + (target - node.pos) * k * h) * damp
			node.pos += node.vel * h
			local r = q.radius * Rules.profile(t)
			if not (a and b) and node.pos.Y < floor + r then
				node.pos = Vector3.new(node.pos.X, floor + r, node.pos.Z)
				node.vel = Vector3.new(node.vel.X, math.abs(node.vel.Y) * 0.3, node.vel.Z)
			end
		end
	end
	for i, node in q.nodes do
		node.part.Size = Vector3.one * q.radius * Rules.profile((i - 1) / (NODES - 1)) * 2
		node.part.CFrame = CFrame.new(node.pos)
	end
	local center = q.nodes[(NODES + 1) // 2].pos
	if drawMesh(q, a, b, s, restRadius, eye, dt) then return end
	setMeshed(q, false)
	local swell = drawSkin(q, a, b, s, floor, eye, dt)
	if q.topper then
		q.topper.Parent = if visible and not boxed then visuals else nil
		if q.topper.Parent then
			q.topper:ScaleTo(math.max(0.4, q.radius * 0.72))
			local flat = Vector3.new(eye.X, center.Y, eye.Z)
			local look = if (flat - center).Magnitude > 0.1 then CFrame.lookAt(center, flat) else CFrame.new(center)
			q.topper:PivotTo(look * CFrame.new(0, -q.radius * 0.55, 0))
		end
	end
	if (eye - center).Magnitude < 0.1 then return end
	local face, r = CFrame.lookAt(center, eye), q.radius * swell
	local function place(p: Part, x: number, y: number, size: Vector3)
		p.Size = size * r
		p.CFrame = face * CFrame.new(x * r, y * r, -math.sqrt(1 - x * x - y * y) * r)
	end
	local wide = if phase == "held" and s > Rules.dangerFrom(q.kind.slipAt) then 0.32 else 0.22
	for i, side in { -1, 1 } do
		place(q.eyes[i], side * 0.28, 0.15, Vector3.one * wide)
		place(q.cheeks[i], side * 0.52, -0.12, Vector3.new(0.28, 0.18, 0.12))
	end
end

-- 진열된 말랑이 위로 버는 돈이 떠오릅니다
type Pop = { model: Model, label: TextLabel, gui: BillboardGui, phase: number }
local pops: { [Instance]: Pop } = {}
local popClock = 0
local function drawPops(dt: number, eye: Vector3)
	popClock += dt
	for model, pop in pops do
		local base = pop.model.PrimaryPart
		if not model.Parent or not base then
			(pops :: any)[model] = nil
			continue
		end
		local t = (popClock + pop.phase) % 1
		pop.gui.Enabled = (base.Position - eye).Magnitude < 45
		pop.gui.StudsOffsetWorldSpace = Vector3.new(2.2, 1 + t * 3, 0)
		pop.label.Text = "+" .. Rules.short((model:GetAttribute("PerSecond") or 0) :: number)
		pop.label.TextTransparency, pop.label.TextStrokeTransparency = t * t, t * t
	end
end

-- 이름표가 붙은 물체(구역 안내, 진열된 말랑이, 가게 간판)
local function watchLabel(part: Instance)
	if not part:IsA("BasePart") and not part:IsA("Model") then return end
	local label: TextLabel? = nil
	local function refresh()
		local text = part:GetAttribute("Label")
		if type(text) ~= "string" then return end
		if not label then
			local base = if part:IsA("Model") then part.PrimaryPart or part else part
			local made = tag(base, text, (part:GetAttribute("LabelHeight") or 3) :: number, (part:GetAttribute("LabelSize") or 1.1) :: number)
			made.RichText = true
			local far = part:GetAttribute("LabelDistance")
			if type(far) == "number" then (made.Parent :: BillboardGui).MaxDistance = far end
			label = made
			if part:IsA("Model") and part:GetAttribute("PerSecond") and part.PrimaryPart then
				local money = tag(part.PrimaryPart, "", 1, 1.2)
				money.TextColor3 = Color3.fromRGB(158, 227, 158)
				pops[part] = { model = part, label = money, gui = money.Parent :: BillboardGui, phase = math.random() }
			end
		end
		(label :: TextLabel).Text = text
	end
	refresh()
	part:GetAttributeChangedSignal("Label"):Connect(refresh)
end
for _, part in world:GetDescendants() do watchLabel(part) end
world.DescendantAdded:Connect(watchLabel)
-- 진열된 말랑이(서버가 도형으로 놓음)에 Blender 모델을 씌웁니다
local function dressShelf(model: Instance)
	local kind = Catalog.byId[model.Name]
	if not model:IsA("Model") or not kind or not kind.mesh then return end
	local waited = 0
	while model.Parent and (not model.PrimaryPart or not model:GetAttribute("Tall")) and waited < 10 do waited += task.wait(0.1) end
	local mesh = if model.Parent and model.PrimaryPart then MeshBody.dress(model, kind) else nil
	if mesh then
		model.DescendantAdded:Connect(function(part: Instance) if part:IsA("BasePart") and part ~= mesh then part.Transparency = 1 end end)
	end
end

-- 가게 간판과 손님(연출). 수입은 서버가 초마다 계산합니다.
local plots = world:WaitForChild("Plots")
for _, plot in plots:GetChildren() do
	for _, model in plot:GetChildren() do task.spawn(dressShelf, model) end
	plot.ChildAdded:Connect(dressShelf)
	local sign = plot:WaitForChild("Sign")
	local label = tag(sign, "빈 가게", 3.5, 2)
	-- 가게 위에 주인 얼굴을 띄워 멀리서도 내 가게를 찾습니다
	local portrait = Instance.new("BillboardGui")
	portrait.Name = "Portrait"
	portrait.Size, portrait.StudsOffsetWorldSpace = UDim2.fromScale(9, 9), Vector3.new(0, 14, 0)
	portrait.LightInfluence, portrait.MaxDistance, portrait.Enabled = 0, 400, false
	local image = Instance.new("ImageLabel")
	image.Size, image.BackgroundColor3 = UDim2.fromScale(1, 1), Color3.fromRGB(249, 245, 233)
	image.Parent = portrait
	local circle = Instance.new("UICorner")
	circle.CornerRadius = UDim.new(0.5, 0)
	circle.Parent = image
	portrait.Parent = sign
	local function refresh()
		local owner = (plot:GetAttribute("Owner") or 0) :: number
		local owned = owner ~= 0
		portrait.Enabled = owned
		if owned then image.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", owner) end
		label.Text = if owned then string.format("%s의 말랑이 가게\n초당 %s%s", (plot:GetAttribute("OwnerName") or "") :: string, Rules.short(plot:GetAttribute("Income") or 0), config:GetAttribute("CurrencyName") :: string) else "빈 가게"
	end
	refresh()
	for _, name in { "Owner", "OwnerName", "Income" } do plot:GetAttributeChangedSignal(name):Connect(refresh) end
end
type Guest = { body: any, pos: Vector3, goal: Vector3, plot: Instance?, stage: string, timer: number, label: TextLabel, bob: number }
local guests: { Guest } = {}
local random = Random.new()
local colors = Catalog.characters
for i = 1, 8 do
	local skin = colors[(i - 1) % #colors + 1]
	local model = Looks.actor("guest", skin.color, 0.85, skin)
	local pos = Vector3.new(random:NextNumber(-16, 16), 0, random:NextNumber(20, 200))
	model.Parent = visuals
	guests[i] = { body = Avatars.simple(model), pos = pos, goal = pos, plot = nil, stage = "idle", timer = i * 0.7, label = tag(model.PrimaryPart :: BasePart, "", 4.5, 1.4), bob = i }
end
-- 손님도 내 친구들의 모습으로 (내 화면에서만)
task.spawn(function()
	local friends = Avatars.friends(player.UserId)
	for i = #friends, 2, -1 do
		local k = random:NextInteger(1, i)
		friends[i], friends[k] = friends[k], friends[i]
	end
	local at = 0
	for _, g in guests do
		local body = nil
		while not body and at < #friends do -- 불러오지 못한 친구는 건너뜁니다
			at += 1
			body = Avatars.load(friends[at], visuals)
		end
		if body then
			local bubble = g.label.Parent :: BillboardGui
			bubble.Parent = body.model.PrimaryPart
			g.body.model:Destroy()
			g.body = body
			Avatars.move(body, g.pos, Vector3.new(0, 0, 1), false, 0)
		end
	end
end)
local function openShops(): { Instance }
	local list = {}
	for _, plot in plots:GetChildren() do if ((plot:GetAttribute("Income") or 0) :: number) > 0 then table.insert(list, plot) end end
	return list
end
local function drawGuests(dt: number)
	for _, g in guests do
		if g.stage == "walk" then
			local move = Vector3.new(g.goal.X - g.pos.X, 0, g.goal.Z - g.pos.Z)
			if move.Magnitude < 0.3 then
				g.stage, g.timer = if g.plot then "look" else "idle", random:NextNumber(1, 2)
				if g.plot then
					g.label.Text = "음, 말랑해 보여!"
					local shelf = (g.plot:WaitForChild("Base") :: BasePart).Position
					Avatars.move(g.body, g.pos, Vector3.new(shelf.X - g.pos.X, 0, 0), false, 0)
				else
					Avatars.move(g.body, g.pos, Vector3.new(0, 0, 1), false, 0)
				end
			else
				g.pos += move.Unit * math.min(move.Magnitude, 8 * dt)
				g.bob += dt * 14
				Avatars.move(g.body, g.pos, move, true, g.bob)
			end
		else
			g.timer -= dt
			if g.timer <= 0 then
				if g.stage == "look" and g.plot then
					g.label.Text = string.format("샀다! +%s", Rules.short(((g.plot:GetAttribute("Income") or 0) :: number) * 3))
					g.stage, g.timer, g.plot = "bought", 1.5, nil
				else
					g.label.Text = ""
					local shops = openShops()
					if #shops > 0 and random:NextNumber() < 0.75 then
						local plot = shops[random:NextInteger(1, #shops)]
						local front = (plot:WaitForChild("Front") :: BasePart).Position
						g.plot, g.goal = plot, Vector3.new(front.X, 0, front.Z + random:NextNumber(-6, 6))
					else
						g.plot, g.goal = nil, Vector3.new(random:NextNumber(-18, 18), 0, random:NextNumber(15, 205))
					end
					g.stage = "walk"
				end
			end
		end
	end
end

-- 로딩이 끝나면 말랑이 모델을 하나씩 미리 만들어, 박스가 열릴 때 바로 나오게 합니다
task.spawn(function()
	while not player:GetAttribute("LoadReady") do task.wait(0.5) end
	for _, kind in Catalog.list do
		if kind.mesh then
			ModelKit.get(kind.mesh)
			task.wait(0.1)
		end
	end
end)
RunService.RenderStepped:Connect(function(dt: number)
	dt = math.min(dt, 1 / 20)
	local camera = workspace.CurrentCamera
	if not camera then return end
	drawActors(dt)
	for _, q in squishes do drawSquish(q, dt, camera.CFrame.Position) end
	drawPops(dt, camera.CFrame.Position)
	drawGuests(dt)
end)
