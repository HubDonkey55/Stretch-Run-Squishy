--!strict
-- 진열용 말랑이와 캐릭터 모양. 외부 모델 없이 공과 상자로 만듭니다.
local Looks = {}
Looks.INK = Color3.fromRGB(58, 18, 48)
Looks.CHEEK = Color3.fromRGB(255, 134, 171)
function Looks.ball(parent: Instance, name: string, size: Vector3, color: Color3, cframe: CFrame): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.CFrame = cframe
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, size.X > 1
	local mesh = Instance.new("SpecialMesh") -- 납작한 공을 만들 수 있습니다
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = parent
	return p
end
local function face(model: Model, r: number, y: number, z: number)
	for _, side in { -1, 1 } do
		Looks.ball(model, "Eye", Vector3.one * r * 0.24, Looks.INK, CFrame.new(side * r * 0.32, y, -z))
		Looks.ball(model, "Cheek", Vector3.new(r * 0.3, r * 0.18, r * 0.1), Looks.CHEEK, CFrame.new(side * r * 0.58, y - r * 0.24, -z * 0.9))
	end
end
function Looks.display(kind: any): Model
	local m = Instance.new("Model")
	m.Name = kind.id
	local r = 1.5 * kind.scale ^ 0.5
	local body = Looks.ball(m, "Body", Vector3.new(r * 2.3, r * 1.7, r * 2), kind.color, CFrame.new(0, r * 0.85, 0))
	Looks.ball(m, "Skirt", Vector3.new(r * 2.5, r * 0.7, r * 2.2), kind.tip, CFrame.new(0, r * 0.35, 0))
	if kind.glow then body.Material = Enum.Material.Neon end
	face(m, r, r * 1.05, r * 0.96)
	m.PrimaryPart = body
	return m
end
function Looks.actor(role: string, color: Color3, size: number): Model
	local m = Instance.new("Model")
	m.Name = role
	local s = size
	local body = Looks.ball(m, "Body", Vector3.new(3, 3.2, 2.8) * s, color, CFrame.new(0, 1.6 * s, 0))
	if role == "monster" then
		face(m, 1.5 * s, 2.1 * s, 1.35 * s)
		for _, side in { -1, 1 } do
			Looks.ball(m, "Ear", Vector3.new(0.9, 1.1, 0.6) * s, color, CFrame.new(side * 1 * s, 3.2 * s, 0))
			Looks.ball(m, "Paw", Vector3.new(1, 0.8, 1.3) * s, color:Lerp(Color3.new(1, 1, 1), 0.25), CFrame.new(side * 1.1 * s, 0.5 * s, -1.2 * s))
			Looks.ball(m, "Tooth", Vector3.new(0.25, 0.45, 0.2) * s, Color3.new(1, 1, 1), CFrame.new(side * 0.25 * s, 1.45 * s, -1.42 * s))
		end
	else
		Looks.ball(m, "Head", Vector3.new(2.4, 2.4, 2.4) * s, Color3.fromRGB(255, 217, 184), CFrame.new(0, 3.9 * s, 0))
		face(m, 1.1 * s, 4 * s, 1.12 * s)
	end
	m.PrimaryPart = body
	return m
end
return Looks
