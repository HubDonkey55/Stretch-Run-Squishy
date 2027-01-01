--!strict
-- 도감에서 모은 말랑이를 누르면 크게 띄워 만집니다. 한 번 누르면 들어가고, 톡톡 두 번 누른 채 끌면 당겨집니다(로딩창과 같음).
-- 돌려 보기(사용자가 요청): PC는 마우스 휠을 누르고, 휴대폰은 말랑이 바깥을 누릅니다. 짧게 누르면 한 바퀴 돌고, 누른 채 끌면 끄는 대로 돕니다.
-- 내 화면에서만 움직이고 코인이나 수입에는 영향이 없습니다. 도감 UI(build_ui.py)는 고치지 않고, 카드 위에 버튼만 얹습니다.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Looks = require(Shared:WaitForChild("Looks")) :: any
local Jelly = require(script.Parent:WaitForChild("Jelly")) :: any
local MeshBody = require(script.Parent:WaitForChild("MeshBody")) :: any
local ModelKit = require(script.Parent:WaitForChild("ModelKit")) :: any
local DayNight = require(script.Parent:WaitForChild("DayNight")) :: any
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local items = ReplicatedStorage:WaitForChild("Items")
local HOME = Vector3.new(0, 7000, 0) -- 아무것도 없는 높은 곳에 작은 무대를 만듭니다
local FOV = 40
local DOUBLE, NEAR = 0.38, 0.09 -- 두 번 누르기로 보는 시간(초)과 거리(화면 높이 비율)
local HINT = "꾹 누르면 쏙! 톡톡 두 번 눌러 끌면 쭈욱!"
local LOOK_HINT = if UserInputService.TouchEnabled then "말랑이 바깥을 누르면 빙글! 끌면 돌려 볼 수 있어요" else "마우스 휠을 누르면 빙글! 누른 채 끌면 돌려 볼 수 있어요"
local LAP = 2.4 -- 짧게 눌렀을 때 한 바퀴 도는 시간(초)
local HIGH = math.rad(58) -- 위에서 내려다보는 가장 큰 각도
local INK, CREAM, PINK, WHITE = Color3.fromRGB(53, 23, 45), Color3.fromRGB(250, 241, 230), Color3.fromRGB(240, 200, 212), Color3.fromRGB(255, 252, 246)

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
local function click()
	local sounds = game:GetService("SoundService"):FindFirstChild("MallangiSounds")
	local sound = sounds and sounds:FindFirstChild("Click") :: any
	if sound and sound.SoundId ~= "" then sound:Play() end
end

-- 화면: 이름, 안내, 돌아가기
local gui = make("ScreenGui", { Name = "SquishView", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 500, Enabled = false })
local pad = make("Frame", { Name = "Pad", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = true }, gui)
local function label(name: string, y: number, height: number, color: Color3): any
	local text = make("TextLabel", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, y), Size = UDim2.fromScale(0.8, height), BackgroundTransparency = 1, FontFace = Fonts.title, TextScaled = true, TextColor3 = color, Text = "" }, pad)
	return text
end
local title, hint = label("Title", 0.13, 0.08, INK), label("Hint", 0.21, 0.042, Color3.fromRGB(92, 66, 58))
label("LookHint", 0.257, 0.034, Color3.fromRGB(122, 92, 84)).Text = LOOK_HINT
local back = make("TextButton", { Name = "Back", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.new(0.24, 40, 0.06, 20), BackgroundColor3 = Color3.fromRGB(206, 104, 138), BorderSizePixel = 0, FontFace = Fonts.title, TextScaled = true, TextColor3 = WHITE, Text = "도감으로 돌아가기", ZIndex = 5 }, pad)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, back)
make("UIStroke", { Color = WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, back)
make("UIPadding", { PaddingTop = UDim.new(0.24, 0), PaddingBottom = UDim.new(0.24, 0), PaddingLeft = UDim.new(0.1, 0), PaddingRight = UDim.new(0.1, 0) }, back)
gui.Parent = playerGui

type Follow = { part: BasePart, from: CFrame, at: number }
type View = { stage: Folder, model: Model, at: CFrame, follows: { Follow }, skin: any, eye: Vector3, look: Vector3, home: CFrame, base: CFrame, radii: Vector3, yaw: number, goal: number, high: number, highGoal: number, lap: number }
local jelly: any = nil -- 지금 만지는 몸(soft나 plain)
local soft: any, plain: any = nil, nil -- 메시로 만든 몸 / 메시 없이 만든 대신할 몸
local opening = false
local view: View? = nil
local turning: any = nil -- 돌리고 있는 손가락(마우스 휠은 "wheel")
local turnX, turnY, turnFar, turnAt = 0, 0, 0, 0
local holding: any = nil -- 지금 누르고 있는 손가락(마우스는 "mouse")
local oldFov = 70

local function radiiOf(kind: any, body: BasePart): (Vector3, boolean)
	-- 고리 모양은 가운데 몸이 작아(Looks.display의 0.34, 0.34, 0.4) 전체 크기로 되돌립니다
	if kind.shape == "ring" then return Vector3.new(body.Size.X / 0.34, body.Size.Y / 0.34, body.Size.Z / 0.4) / 2, true end
	return body.Size / 2, false
end
local function close()
	local now = view
	if not now then return end
	view, holding, turning = nil, nil, nil
	if jelly then jelly.hide() end
	if now.skin then now.skin.destroy() end
	now.stage:Destroy()
	DayNight.hold(false)
	RunService:UnbindFromRenderStep("SquishView")
	ContextActionService:UnbindAction("SquishViewFreeze")
	local camera = workspace.CurrentCamera :: Camera
	camera.CameraType, camera.FieldOfView = Enum.CameraType.Custom, oldFov
	gui.Enabled, mainGui.Enabled = false, true
end
local function busy(): boolean -- 말랑이를 들고 있을 때는 열지 않습니다(동료와 함께 끌려가지 않게)
	for _, f in items:GetChildren() do
		local phase = f:GetAttribute("Phase")
		if (phase == "held" or phase == "waiting") and (f:GetAttribute("A") == player.UserId or f:GetAttribute("B") == player.UserId) then return true end
	end
	return false
end
-- 모은 말랑이만 만질 수 있습니다. 게임 소유자는 시험하기 위해 모두 만질 수 있습니다
local function canTouch(kind: any): boolean
	return type(player:GetAttribute("Star_" .. kind.id)) == "number" or player:GetAttribute("IndexUnlocked") == true
end
local function open(kind: any)
	if view or opening or not canTouch(kind) or busy() then return end
	opening = true
	-- 메시로 만든 몸을 먼저 씁니다. 메모리가 잠깐 모자랄 수 있어 몇 번 시도하고, 그래도 안 되면 메시 없는 몸으로 만집니다.
	-- 다음에 열 때 다시 시도하므로, 한 번 실패했다고 그 판 내내 못 쓰게 되지 않습니다.
	for try = 1, 3 do
		if soft then break end
		local ok, made = pcall(Jelly.new, workspace)
		if ok and made then
			soft = made
		elseif try == 3 then
			warn("[말랑이] 메시 없는 몸으로 만집니다: " .. tostring(if ok then "메모리 부족" else made))
		else
			task.wait(0.12)
		end
	end
	if not soft and not plain then plain = Jelly.new(workspace, true) end
	jelly = soft or plain
	local shape = if kind.mesh then ModelKit.get(kind.mesh) else nil -- Blender 모델(못 만들면 예전 모습으로)
	opening = false
	if view or busy() then return end -- 만드는 동안 상황이 바뀐 경우
	DayNight.hold(true) -- 밤에도 밝은 오후 빛에서 봅니다
	-- 해가 말랑이의 왼쪽 앞을 비추도록 무대를 돌립니다. 앞은 -Z
	local sun = Lighting:GetSunDirection()
	local base = CFrame.new(HOME) * CFrame.Angles(0, math.atan2(sun.X, sun.Z) - math.atan2(0.6, -1), 0)
	local stage = Instance.new("Folder")
	stage.Name = "SquishStage"
	local model = Looks.display(kind) :: Model
	local body = model.PrimaryPart :: BasePart
	local radii, ring = radiiOf(kind, body)
	local skin: any = nil
	if shape then
		local scale = MeshBody.scale(shape.Size, 1.5 * kind.scale ^ 0.5)
		local place = base * CFrame.new(0, shape.Size.Y * scale / 2, 0)
		opening = true
		jelly.attach(place, shape.Size / 2 * scale, body.Color, Enum.Material.SmoothPlastic, false)
		local ok, made = pcall(MeshBody.touch, stage, kind, place, scale, jelly)
		opening = false
		if ok then skin = made else warn("[말랑이] 모델을 만지지 못합니다: " .. tostring(made)) end
		if busy() then -- 만드는 동안 말랑이를 들었으면 열지 않습니다
			if skin then skin.destroy() end
			jelly.hide()
			stage:Destroy()
			DayNight.hold(false)
			return
		end
		if skin then radii = shape.Size / 2 * scale end
	end
	local tall = radii.Y * 2
	model:PivotTo(base * CFrame.new(0, radii.Y, 0))
	local at = if skin then base * CFrame.new(0, radii.Y, 0) else body.CFrame
	local function block(size: Vector3, where: Vector3, color: Color3): any
		return make("Part", { Size = size, CFrame = base * CFrame.new(where), Color = color, Material = Enum.Material.SmoothPlastic, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, stage)
	end
	block(Vector3.new(400, 1, 170), Vector3.new(0, -0.5, -10), PINK)
	block(Vector3.new(400, 200, 1), Vector3.new(0, 0, 45), CREAM)
	local lamp = block(Vector3.one, Vector3.new(5, 8, -10), WHITE)
	lamp.Transparency = 1
	make("PointLight", { Color = Color3.fromRGB(255, 244, 236), Brightness = 0.9, Range = 40, Shadows = false }, lamp)
	local follows: { Follow } = {}
	if not skin then
		model.Parent = stage
		jelly.attach(at, radii, body.Color, Enum.Material.SmoothPlastic, not ring) -- 빛나는 말랑이도 크게 볼 때는 눈이 편한 재질로
		for _, part in model:GetDescendants() do
			if not part:IsA("BasePart") then continue end
			if part == body and not ring then
				part.Transparency = 1
			else
				local from = at:ToObjectSpace(part.CFrame)
				table.insert(follows, { part = part, from = from, at = jelly.nearest(from.Position) })
			end
		end
	end
	stage.Parent = workspace
	local camera = workspace.CurrentCamera :: Camera
	oldFov = camera.FieldOfView
	local wide = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local far = math.max(tall, radii.X * 2) * 2.35 * math.max(1, 0.9 / math.max(wide, 0.1)) -- 세로로 긴 화면에서는 뒤로 물러납니다
	local eye, look = (base * CFrame.new(0, tall * 0.5 + far * 0.13, -far)).Position, (base * CFrame.new(0, tall * 0.5 + far * 0.015, 0)).Position
	view = { stage = stage, model = model, at = at, follows = follows, skin = skin, eye = eye, look = look, home = at, base = base, radii = radii, yaw = 0, goal = 0, high = 0, highGoal = 0, lap = 0 }
	title.Text, hint.Text = kind.name, HINT
	mainGui.Enabled, gui.Enabled = false, true
	click()
	ContextActionService:BindActionAtPriority("SquishViewFreeze", function() return Enum.ContextActionResult.Sink end, false, 3000,
		Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump)
	RunService:BindToRenderStep("SquishView", Enum.RenderPriority.Last.Value, function()
		local now = view
		if not now then return end
		camera.CameraType, camera.FieldOfView, camera.CFrame = Enum.CameraType.Scriptable, FOV, CFrame.lookAt(now.look + now.base:VectorToWorldSpace(CFrame.Angles(now.high, 0, 0) * now.base:VectorToObjectSpace(now.eye - now.look)), now.look)
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end)
end
back.Activated:Connect(function()
	click()
	close()
end)
-- 구경하다 쓰러지면 바로 닫아 상황을 알 수 있게 합니다
local function watch(character: Model)
	close()
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then humanoid.Died:Connect(close) end
end
if player.Character then task.spawn(watch, player.Character) end
player.CharacterAdded:Connect(watch)

-- 누르기와 끌기
local function aim(input: InputObject): (Vector3, Vector3, Vector3)
	local now, camera = view :: View, workspace.CurrentCamera :: Camera
	local inset = GuiService:GetGuiInset()
	local ray = camera:ViewportPointToRay(input.Position.X + inset.X, input.Position.Y + inset.Y)
	return now.at:PointToObjectSpace(ray.Origin), now.at:VectorToObjectSpace(ray.Direction), now.at:VectorToObjectSpace(camera.CFrame.LookVector)
end
local lastAt, lastX, lastY = -10, 0, 0
local function startTurn(key: any, x: number, y: number)
	if turning ~= nil then return end
	turning, turnX, turnY, turnFar, turnAt = key, x, y, 0, os.clock()
end
local function dragTurn(x: number, y: number)
	local now, tall = view :: View, math.max(pad.AbsoluteSize.Y, 1)
	local dx, dy = (x - turnX) / tall, (y - turnY) / tall
	turnX, turnY = x, y
	turnFar += math.abs(dx) + math.abs(dy)
	if turnFar < 0.012 then return end -- 손이 살짝 떨린 것은 짧게 누른 것으로 봅니다
	now.lap = 0
	now.goal += dx * 5.5
	now.highGoal = math.clamp(now.highGoal + dy * 3, 0, HIGH)
end
local function endTurn()
	turning = nil
	local now = view
	if now and turnFar < 0.012 and os.clock() - turnAt < 0.4 then now.lap = math.pi * 2 end
end
-- 마우스 휠 누르기
UserInputService.InputBegan:Connect(function(input: InputObject)
	if view and input.UserInputType == Enum.UserInputType.MouseButton3 then startTurn("wheel", input.Position.X, input.Position.Y) end
end)
pad.InputBegan:Connect(function(input: InputObject)
	local touch = input.UserInputType == Enum.UserInputType.Touch
	if not view or holding ~= nil or not (touch or input.UserInputType == Enum.UserInputType.MouseButton1) then return end
	local x, y, now = input.Position.X, input.Position.Y, os.clock()
	local double = now - lastAt < DOUBLE and math.sqrt((x - lastX) ^ 2 + (y - lastY) ^ 2) < NEAR * math.max(pad.AbsoluteSize.Y, 1)
	local from, way, look = aim(input)
	if touch and not double and not Jelly.aim(from, way, (view :: View).radii, 1.2) then -- 말랑이 바깥: 돌려 보기
		startTurn(input, x, y)
		return
	end
	lastAt, lastX, lastY = if double then -10 else now, x, y
	holding = if touch then input else "mouse"
	jelly.press(holding, from, way, look, double)
end)
UserInputService.InputChanged:Connect(function(input: InputObject)
	if view and turning ~= nil and (input == turning or (turning == "wheel" and input.UserInputType == Enum.UserInputType.MouseMovement)) then
		dragTurn(input.Position.X, input.Position.Y)
	end
	if holding == nil or not view then return end
	if input == holding or (holding == "mouse" and input.UserInputType == Enum.UserInputType.MouseMovement) then
		local from, way, look = aim(input)
		jelly.move(holding, from, way, look)
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if turning ~= nil and (input == turning or (turning == "wheel" and input.UserInputType == Enum.UserInputType.MouseButton3)) then endTurn() end
	if holding == nil then return end
	if input == holding or (holding == "mouse" and input.UserInputType == Enum.UserInputType.MouseButton1) then
		jelly.lift(holding)
		holding = nil
	end
end)
RunService.RenderStepped:Connect(function(dt: number)
	local now = view
	if not now then return end
	if now.lap > 0 then -- 짧게 누르면 한 바퀴
		local part = math.min(now.lap, dt * math.pi * 2 / LAP)
		now.lap -= part
		now.goal += part
	end
	local yaw = now.yaw + (now.goal - now.yaw) * math.min(1, dt * 12)
	now.high += (now.highGoal - now.high) * math.min(1, dt * 12)
	if math.abs(yaw - now.yaw) > 1e-5 then
		now.yaw = yaw
		now.at = now.home * CFrame.Angles(0, yaw, 0)
		jelly.turn(now.at)
		if now.skin then now.skin.turn(now.at) end
	end
	jelly.step(dt)
	if now.skin and not jelly.isQuiet() then now.skin.draw() end
	for _, f in now.follows do f.part.CFrame = now.at * (CFrame.new(jelly.moved(f.at)) * f.from) end
end)

-- 도감 카드: 모은 말랑이는 앞으로 모으고 "만지기" 표시를 얹습니다. 아직 못 모은 것을 누르면 이유를 알려줍니다(모은 것만 만질 수 있음).
local indexPanel = mainGui:WaitForChild("IndexPanel")
local list = indexPanel:WaitForChild("List")
local note = make("TextLabel", { Name = "TouchNote", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(330, 40), BackgroundColor3 = INK, BackgroundTransparency = 0.1, BorderSizePixel = 0, FontFace = Fonts.title, TextSize = 16, TextColor3 = WHITE, Text = "", Visible = false, ZIndex = 80 }, indexPanel)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, note)
local noteId = 0
local function tell(message: string)
	noteId += 1
	local mine = noteId
	note.Text, note.Visible = message, true
	task.delay(2.2, function() if noteId == mine then note.Visible = false end end)
end
local function dress(cell: Instance)
	local kind = Catalog.byId[cell.Name]
	if not kind or cell:FindFirstChild("Touch") then return end
	local order = (cell :: any).LayoutOrder
	local button = make("TextButton", { Name = "Touch", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 50 }, cell)
	local mark = make("TextLabel", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 71), Size = UDim2.fromOffset(84, 24), BackgroundColor3 = Color3.fromRGB(206, 104, 138), BorderSizePixel = 0, FontFace = Fonts.title, TextSize = 14, TextColor3 = WHITE, Text = "만져보기", ZIndex = 51 }, button)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, mark)
	local function mineNow(): boolean return canTouch(kind) end
	local function refresh()
		mark.Visible = mineNow();
		(cell :: any).LayoutOrder = if type(player:GetAttribute("Star_" .. kind.id)) == "number" then order - 1000 else order
	end
	refresh()
	player:GetAttributeChangedSignal("Star_" .. kind.id):Connect(refresh)
	player:GetAttributeChangedSignal("IndexUnlocked"):Connect(refresh)
	button.Activated:Connect(function()
		if not mineNow() then
			tell("집으로 데려오면 만질 수 있어요!")
		elseif busy() then
			tell("들고 있는 말랑이를 먼저 옮겨 주세요")
		else
			open(kind)
		end
	end)
end
for _, cell in list:GetChildren() do dress(cell) end
list.ChildAdded:Connect(dress)
