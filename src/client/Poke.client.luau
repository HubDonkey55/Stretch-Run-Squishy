--!strict
-- 가게에 진열된 말랑이를 만집니다. 한 번 누르면 들어가고, 톡톡 두 번 누른 채 끌면 당겨집니다(로딩창과 같음).
-- 내 화면에서만 움직이고 코인이나 수입에는 영향이 없습니다. 만지는 하나만 말랑한 몸으로 바꾸고, 멈추면 원래 모습으로 돌려놓습니다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Catalog")) :: any
local Jelly = require(script.Parent:WaitForChild("Jelly")) :: any
local player = Players.LocalPlayer
local plots = workspace:WaitForChild("World"):WaitForChild("Plots")
local REACH = 30 -- 캐릭터에서 이만큼(스터드) 가까워야 만질 수 있습니다
local DOUBLE, NEAR = 0.38, 0.09 -- 두 번 누르기로 보는 시간(초)과 거리(화면 높이 비율)

type Follow = { part: BasePart, from: CFrame, home: CFrame, at: number }
type Live = { model: Model, body: BasePart, at: CFrame, follows: { Follow }, hidden: { BasePart } }
local jelly: any = nil
local broken = false
local live: Live? = nil
local holding: any = nil -- 지금 누르고 있는 손가락(마우스는 "mouse")
local frozen = false

local function radiiOf(model: Model, body: BasePart): (Vector3, boolean)
	local kind = Catalog.byId[model.Name]
	local ring = kind ~= nil and kind.shape == "ring"
	-- 고리 모양은 가운데 몸이 작아(Looks.display의 0.34, 0.34, 0.4) 전체 크기로 되돌립니다
	return if ring then Vector3.new(body.Size.X / 0.34, body.Size.Y / 0.34, body.Size.Z / 0.4) / 2 else body.Size / 2, ring
end
local function finish()
	local now = live
	if not now then return end
	live = nil
	jelly.hide()
	for _, f in now.follows do if f.part.Parent then f.part.CFrame = f.home end end
	for _, part in now.hidden do part.Transparency = 0 end
end
local function begin(model: Model, body: BasePart)
	finish()
	local radii, ring = radiiOf(model, body)
	local at = body.CFrame
	jelly.attach(at, radii, body.Color, body.Material, not ring)
	local now: Live = { model = model, body = body, at = at, follows = {}, hidden = {} }
	for _, part in model:GetDescendants() do
		if not part:IsA("BasePart") then continue end
		if not ring and part == body then
			part.Transparency = 1
			table.insert(now.hidden, part)
		else
			local from = at:ToObjectSpace(part.CFrame)
			table.insert(now.follows, { part = part, from = from, home = part.CFrame, at = jelly.nearest(from.Position) })
		end
	end
	live = now
end

local function rayAt(input: InputObject): Ray
	local camera = workspace.CurrentCamera :: Camera
	return camera:ScreenPointToRay(input.Position.X, input.Position.Y)
end
-- 광선에 닿는 가장 가까운 진열 말랑이
local function find(ray: Ray): (Model?, BasePart?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return nil, nil end
	local best: Model?, bestBody: BasePart?, near = nil, nil, math.huge
	for _, plot in plots:GetChildren() do
		for _, model in plot:GetChildren() do
			if not model:IsA("Model") or not model:GetAttribute("PerSecond") then continue end
			local body = model.PrimaryPart
			if not body or (body.Position - root.Position).Magnitude > REACH then continue end
			local radii = radiiOf(model, body)
			local dir, far = Jelly.aim(body.CFrame:PointToObjectSpace(ray.Origin), body.CFrame:VectorToObjectSpace(ray.Direction), radii, 1.12)
			if dir and far < near then best, bestBody, near = model, body, far end
		end
	end
	return best, bestBody
end
local function freeze(on: boolean) -- 휴대폰에서 말랑이를 문지를 때 화면이 함께 돌지 않게 합니다
	if on == frozen then return end
	frozen = on
	local camera = workspace.CurrentCamera
	if camera then camera.CameraType = if on then Enum.CameraType.Scriptable else Enum.CameraType.Custom end
end
local function release()
	if holding == nil then return end
	if jelly then jelly.lift(holding) end
	holding = nil
	freeze(false)
end
local function localRay(now: Live, ray: Ray): (Vector3, Vector3, Vector3)
	local camera = workspace.CurrentCamera :: Camera
	return now.at:PointToObjectSpace(ray.Origin), now.at:VectorToObjectSpace(ray.Direction), now.at:VectorToObjectSpace(camera.CFrame.LookVector)
end

local lastAt, lastX, lastY = -10, 0, 0
UserInputService.InputBegan:Connect(function(input: InputObject, used: boolean)
	local touch = input.UserInputType == Enum.UserInputType.Touch
	if used or broken or holding ~= nil or not (touch or input.UserInputType == Enum.UserInputType.MouseButton1) then return end
	local ray = rayAt(input)
	local model, body = find(ray)
	if not model or not body then return end
	if not jelly then
		local ok, made = pcall(Jelly.new, workspace)
		if not ok or not made then
			broken = true -- 못 만드는 기기에서는 더 시도하지 않습니다
			warn("[말랑이] 이 기기에서는 진열된 말랑이를 만질 수 없습니다: " .. tostring(if ok then "메모리 부족" else made))
			return
		end
		jelly = made
	end
	if not live or live.model ~= model then begin(model, body) end
	local x, y, now = input.Position.X, input.Position.Y, os.clock()
	local tall = (workspace.CurrentCamera :: Camera).ViewportSize.Y
	local double = now - lastAt < DOUBLE and math.sqrt((x - lastX) ^ 2 + (y - lastY) ^ 2) < NEAR * math.max(tall, 1)
	lastAt, lastX, lastY = if double then -10 else now, x, y
	holding = if touch then input else "mouse"
	if touch then freeze(true) end
	local from, way, look = localRay(live :: Live, ray)
	jelly.press(holding, from, way, look, double)
end)
UserInputService.InputChanged:Connect(function(input: InputObject)
	if holding == nil or not live then return end
	if input == holding or (holding == "mouse" and input.UserInputType == Enum.UserInputType.MouseMovement) then
		local from, way, look = localRay(live, rayAt(input))
		jelly.move(holding, from, way, look)
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if input == holding or (holding == "mouse" and input.UserInputType == Enum.UserInputType.MouseButton1) then release() end
end)

RunService.RenderStepped:Connect(function(dt: number)
	local now = live
	if not now then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if frozen and (not humanoid or humanoid.MoveDirection.Magnitude > 0.1) then release() end -- 걷기 시작하면 놓습니다
	if not now.model.Parent then -- 주인이 나가서 사라진 말랑이
		release()
		finish()
		return
	end
	jelly.step(dt)
	for _, f in now.follows do f.part.CFrame = now.at * (CFrame.new(jelly.moved(f.at)) * f.from) end
	if holding == nil and jelly.isQuiet() then finish() end
end)
