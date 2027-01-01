--!strict
-- Blender로 만든 모델을 MeshPart로 바꿔 나눠 줍니다. 같은 모델은 한 번만 만들고 복제해서 씁니다.
-- 정식으로 출시할 때는 게임 설정에서 Mesh / Image API를 켜거나, 업로드한 MeshPart로 바꿔야 합니다.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local models = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Models")
local BASE, TOP = 92, 92 * 92 - 1

local function pairAt(text: string, index: number): number -- 두 글자로 적힌 수
	local a, b = string.byte(text, index * 2 + 1, index * 2 + 2)
	return (a - 35) * BASE + (b - 35)
end
-- 모델 데이터의 (255,0,255) 계열은 등급 색이 들어갈 자리입니다. kit.py의 tint, tint_dark, tint_light와 짝입니다.
-- 데이터에 recolor가 있으면 등급 자리만이 아니라 모든 색을 tint로 바꾸고 명암만 남깁니다(가판대 재질).
local function tinted(r: number, g: number, b: number, tint: Color3?, recolor: number?): Color3
	if tint and recolor then
		local light = ((r - 35) * 0.3 + (g - 35) * 0.59 + (b - 35) * 0.11) / 91 / recolor
		return if light < 1 then tint:Lerp(Color3.new(0, 0, 0), (1 - light) * 0.6) else tint:Lerp(Color3.new(1, 1, 1), math.min(1, light - 1) * 0.8)
	end
	if tint and g == 35 and r == b and r > 35 then
		local level = r - 35
		if level > 85 then return tint elseif level > 60 then return tint:Lerp(Color3.new(0, 0, 0), 0.18) else return tint:Lerp(Color3.new(1, 1, 1), 0.6) end
	end
	return Color3.new((r - 35) / 91, (g - 35) / 91, (b - 35) / 91)
end
-- 메모리가 적은 기기에서는 한도에 걸려 빈 값이 옵니다. 앞의 모델이 정리되도록 잠깐 기다렸다가 다시 시도합니다.
local TRIES = 40
local function newMesh(): EditableMesh
	for _ = 1, TRIES do
		local ok, mesh = pcall(function() return AssetService:CreateEditableMesh() end)
		if ok and mesh then return mesh end
		task.wait(0.25)
	end
	error("모델을 만들 메모리가 부족합니다")
end
-- 데이터의 점, 법선, 색, 면을 메시에 넣고 점 번호를 돌려줍니다. box가 있으면 그 크기를 꽉 채웁니다(계속 고칠 메시용)
local function pour(mesh: EditableMesh, data: any, tint: Color3?, box: Vector3?): { number }
	local size: Vector3 = box or data.size
	local vertices: { number }, normals: { number }, colors: { number } = {}, {}, {}
	for i = 0, #data.vertices // 6 - 1 do -- 모델의 한가운데를 원점으로
		local x, y, z = pairAt(data.vertices, i * 3), pairAt(data.vertices, i * 3 + 1), pairAt(data.vertices, i * 3 + 2)
		vertices[i] = mesh:AddVertex(Vector3.new((x / TOP - 0.5) * size.X, (y / TOP - 0.5) * size.Y, (z / TOP - 0.5) * size.Z))
	end
	for i = 0, #data.normals // 3 - 1 do
		local x, y, z = string.byte(data.normals, i * 3 + 1, i * 3 + 3)
		normals[i] = mesh:AddNormal(Vector3.new(x - 80, y - 80, z - 80).Unit)
	end
	for i = 0, #data.colors // 3 - 1 do
		local r, g, b = string.byte(data.colors, i * 3 + 1, i * 3 + 3)
		colors[i] = mesh:AddColor(tinted(r, g, b, tint, data.recolor), 1)
	end
	for i = 0, #data.faceColors - 1 do
		local at = i * 6
		local face = mesh:AddTriangle(vertices[pairAt(data.faces, at)], vertices[pairAt(data.faces, at + 1)], vertices[pairAt(data.faces, at + 2)])
		mesh:SetFaceNormals(face, { normals[pairAt(data.faces, at + 3)], normals[pairAt(data.faces, at + 4)], normals[pairAt(data.faces, at + 5)] })
		local color = colors[string.byte(data.faceColors, i + 1) - 35]
		mesh:SetFaceColors(face, { color, color, color })
	end
	return vertices
end
local function still(part: MeshPart)
	part.Color, part.Material = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
end
local function fill(mesh: EditableMesh, data: any, tint: Color3?): MeshPart
	pour(mesh, data, tint)
	mesh:RemoveUnused()
	-- 더 고치지 않을 모양이므로 가벼운 형태로 바꿔 메모리를 아낍니다. 안 되면 원래 것을 씁니다.
	local content = Content.fromObject(mesh)
	local ok, result, light = pcall(function() return AssetService:CreateDataModelContentAsync(content) end)
	local converted = ok and result == Enum.CreateContentResult.Success and light ~= nil
	if converted then
		content = light
		mesh:Destroy() -- 다음 모델이 쓸 메모리를 바로 돌려줍니다
	end
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Size = data.size
	still(part)
	return part
end
-- 한 번에 하나씩만 만듭니다. 여러 개를 동시에 만들면 메모리 한도를 넘어 일부가 빈 상자로 남습니다.
local busy = false
local function build(data: any, tint: Color3?): MeshPart
	while busy do task.wait() end
	busy = true
	local mesh: EditableMesh? = nil
	local ok, result = pcall(function()
		mesh = newMesh()
		return fill(mesh :: EditableMesh, data, tint)
	end)
	busy = false
	if not ok then
		if mesh then (mesh :: EditableMesh):Destroy() end
		error(result, 0)
	end
	return result
end

local ModelKit = {}
local ready: { [string]: MeshPart | false } = {}
local making: { [string]: boolean } = {}
local function keyOf(kind: string, tint: Color3?): string return if tint then kind .. "#" .. tint:ToHex() else kind end
function ModelKit.data(kind: string): any return (require :: any)(models:FindFirstChild(kind)) end
-- 이미 만들어 둔 모델만 바로 돌려줍니다. 없으면 nil
function ModelKit.peek(kind: string, tint: Color3?): MeshPart?
	local made = ready[keyOf(kind, tint)]
	return if made then made:Clone() else nil
end
-- 없으면 만들어서 돌려줍니다(잠깐 기다릴 수 있음). 만들 수 없으면 nil
function ModelKit.get(kind: string, tint: Color3?): MeshPart?
	local key = keyOf(kind, tint)
	while making[key] do task.wait() end
	if ready[key] == nil then
		making[key] = true
		local ok, result = pcall(function() return build(ModelKit.data(kind), tint) end)
		if not ok then warn("[모델] " .. kind .. "을(를) 그리지 못했습니다: " .. tostring(result)) end
		ready[key] = if ok then result else false
		making[key] = nil :: any
	end
	return ModelKit.peek(kind, tint)
end
-- 점을 계속 움직일 수 있는 모델(말랑이 몸). 점 번호 i의 제자리는 home[i](-1~1, 모델 크기의 절반이 1)입니다.
-- 메모리를 많이 쓰므로 꼭 필요한 몇 개만 만들고 destroy로 지웁니다. box는 움직일 수 있는 범위(스터드)입니다.
export type Live = { part: MeshPart, mesh: any, ids: { number }, home: { Vector3 }, size: Vector3, destroy: () -> () }
function ModelKit.live(kind: string, box: Vector3): Live?
	while busy do task.wait() end
	busy = true
	local mesh: any = nil
	local ok, result = pcall(function(): Live?
		mesh = AssetService:CreateEditableMesh()
		if not mesh then return nil end
		local data = ModelKit.data(kind)
		local zero = pour(mesh, data, nil, box)
		local ids, home = {}, {}
		for i = 0, #data.vertices // 6 - 1 do
			ids[i + 1] = zero[i]
			home[i + 1] = Vector3.new(pairAt(data.vertices, i * 3), pairAt(data.vertices, i * 3 + 1), pairAt(data.vertices, i * 3 + 2)) / TOP * 2 - Vector3.one
		end
		local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
		part.Size = box
		still(part)
		return { part = part, mesh = mesh, ids = ids, home = home, size = data.size, destroy = function()
			part:Destroy()
			mesh:Destroy()
		end }
	end)
	busy = false
	if ok then return result end
	if mesh then mesh:Destroy() end
	warn("[모델] 말랑이 몸을 만들지 못했습니다: " .. tostring(result))
	return nil
end
return ModelKit
