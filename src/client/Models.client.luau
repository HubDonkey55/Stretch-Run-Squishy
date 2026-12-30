--!strict
-- Blender로 만든 모델을 그립니다. src/models의 데이터를 EditableMesh로 바꿔 자리 표시 상자 위치에 놓습니다.
-- 정식으로 출시할 때는 게임 설정에서 Mesh / Image API를 켜거나, 업로드한 MeshPart로 바꿔야 합니다.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local models = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Models")
local world = workspace:WaitForChild("World")
local BASE, TOP = 92, 92 * 92 - 1

local function pairAt(text: string, index: number): number -- 두 글자로 적힌 수
	local a, b = string.byte(text, index * 2 + 1, index * 2 + 2)
	return (a - 35) * BASE + (b - 35)
end
local function build(data: any): MeshPart
	local mesh = AssetService:CreateEditableMesh()
	local size: Vector3 = data.size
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
		colors[i] = mesh:AddColor(Color3.new((r - 35) / 91, (g - 35) / 91, (b - 35) / 91), 1)
	end
	for i = 0, #data.faceColors - 1 do
		local at = i * 6
		local face = mesh:AddTriangle(vertices[pairAt(data.faces, at)], vertices[pairAt(data.faces, at + 1)], vertices[pairAt(data.faces, at + 2)])
		mesh:SetFaceNormals(face, { normals[pairAt(data.faces, at + 3)], normals[pairAt(data.faces, at + 4)], normals[pairAt(data.faces, at + 5)] })
		local color = colors[string.byte(data.faceColors, i + 1) - 35]
		mesh:SetFaceColors(face, { color, color, color })
	end
	mesh:RemoveUnused()
	-- 더 고치지 않을 모양이므로 가벼운 형태로 바꿔 메모리를 아낍니다. 안 되면 원래 것을 씁니다.
	local content = Content.fromObject(mesh)
	local ok, result, light = pcall(function() return AssetService:CreateDataModelContentAsync(content) end)
	local converted = ok and result == Enum.CreateContentResult.Success and light ~= nil
	if converted then content = light end
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
	if converted then mesh:Destroy() end
	part.Size, part.Color, part.Material = size, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	return part
end

local folder = Instance.new("Folder")
folder.Name = "ModelVisuals"
folder.Parent = workspace
local templates: { [string]: MeshPart | false } = {}
local function place(marker: BasePart)
	local kind = marker:GetAttribute("Model")
	if type(kind) ~= "string" then return end
	local module = models:FindFirstChild(kind)
	if templates[kind] == nil then
		local ok, result = pcall(function() return build((require :: any)(module)) end)
		if not ok then warn("[모델] " .. kind .. "을(를) 그리지 못했습니다: " .. tostring(result)) end
		templates[kind] = if ok then result else false
	end
	local template = templates[kind]
	if not template then
		marker.Transparency = 0 -- 모델 대신 상자라도 보이게
		return
	end
	local data = (require :: any)(module)
	local scale = Vector3.new((marker:GetAttribute("ScaleX") or 1) :: number, (marker:GetAttribute("ScaleY") or 1) :: number, (marker:GetAttribute("ScaleZ") or 1) :: number)
	local copy = template:Clone()
	copy.Name = marker.Name
	copy.Size = data.size * scale
	copy.CFrame = marker.CFrame * CFrame.new(0, -marker.Size.Y / 2, 0) * CFrame.new(data.center * scale)
	copy.Parent = folder
end
local placed = 0
for _, item in world:GetDescendants() do
	if item:IsA("BasePart") and item:GetAttribute("Model") then
		place(item)
		placed += 1
		if placed % 4 == 0 then task.wait() end -- 한 번에 몰아 그려 화면이 멈추지 않게
	end
end
print(string.format("[모델] %d개를 배치했습니다", #folder:GetChildren()))
