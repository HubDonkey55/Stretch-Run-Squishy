--!strict
-- 말랑이 그림: ViewportFrame 안에 실제 말랑이 모형을 넣어 보여줍니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Looks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Looks")) :: any
local Portrait = {}
function Portrait.clear(view: ViewportFrame)
	for _, child in view:GetChildren() do
		if child:IsA("Model") or child:IsA("Camera") then child:Destroy() end
	end
end
function Portrait.fill(view: ViewportFrame, kind: any)
	Portrait.clear(view)
	local model = Looks.display(kind)
	model.Parent = view
	local size = 1.5 * kind.scale ^ 0.5
	local camera = Instance.new("Camera")
	camera.FieldOfView = 35
	camera.CFrame = CFrame.lookAt(Vector3.new(size * 1.6, size * 1.7, -size * 5.2), Vector3.new(0, size * 0.85, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	view.Ambient, view.LightColor = Color3.fromRGB(170, 170, 170), Color3.fromRGB(255, 250, 240)
	view.LightDirection = Vector3.new(-0.5, -1, 0.8)
end
return Portrait
