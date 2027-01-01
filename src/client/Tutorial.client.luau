--!strict
-- 첫 접속 컷신(약 6초)과 3단계 안내의 화면. 단계는 서버(Tutorial.luau)가 정하고 여기서는 TutorialStep 속성을 보고 그리기만 합니다.
-- 글씨와 버튼은 임시 모양입니다. 새 모델이나 애니메이션 없이 이미 있는 물체, Tween, Beam, Highlight만 씁니다.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Looks = require(Shared:WaitForChild("Looks")) :: any
local MeshBody = require(script.Parent:WaitForChild("MeshBody")) :: any
local items = ReplicatedStorage:WaitForChild("Items")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local world = workspace:WaitForChild("World")
local Course = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Course")) :: any
local courseFolder = Course.folder(world:WaitForChild("Zone1")) -- 1구역이 장애물 코스면 튜토리얼도 코스로 안내합니다
local checks: { BasePart } = if courseFolder then Course.checks(courseFolder) else {}
local PINK, WHITE, INK = Color3.fromRGB(206, 104, 138), Color3.fromRGB(255, 252, 246), Color3.fromRGB(53, 23, 45)
local GUIDE = Color3.fromRGB(246, 196, 120)
local LATE = 15 -- 게임에 들어온 지 이만큼(초) 지났으면 컷신은 건너뛰고 안내만 합니다(걷는 도중에 화면을 뺏지 않게)
local touch = UserInputService.TouchEnabled

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
local function rootPart(): BasePart?
	local character = player.Character
	return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
local function step(): number return (player:GetAttribute("TutorialStep") or 0) :: number end
local function myPlot(): Instance?
	for _, plot in world:WaitForChild("Plots"):GetChildren() do
		if plot:GetAttribute("Owner") == player.UserId then return plot end
	end
	return nil
end

-- 다른 사람의 튜토리얼 말랑이는 잡기 버튼이 뜨지 않게 합니다
local function mute(f: Instance)
	local owner = f:GetAttribute("Owner")
	if type(owner) ~= "number" or owner == 0 or owner == player.UserId then return end
	local grab = workspace:WaitForChild("Grab_" .. f.Name, 10)
	local prompt = grab and grab:WaitForChild("Prompt", 10) :: any
	if prompt then prompt.MaxActivationDistance = 0 end
end
for _, f in items:GetChildren() do task.spawn(mute, f) end
items.ChildAdded:Connect(mute)

-- ── 컷신 ───────────────────────────────────────────────────────────
local function cutscene()
	local camera = workspace.CurrentCamera :: Camera
	local gui = make("ScreenGui", { Name = "TutorialCutscene", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 600 })
	-- 화면 크기에 비례(Scale)하되 휴대폰에서도 누를 수 있는 크기를 지킵니다
	local skip = make("TextButton", { Name = "Skip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(0.96, 0.93), Size = UDim2.fromScale(0.2, 0.1), BackgroundColor3 = PINK, BorderSizePixel = 0, FontFace = Fonts.title, TextScaled = true, TextColor3 = WHITE, Text = "건너뛰기 / Skip" }, gui)
	make("UISizeConstraint", { MinSize = Vector2.new(130, 44), MaxSize = Vector2.new(300, 72) }, skip)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, skip)
	make("UIPadding", { PaddingTop = UDim.new(0.24, 0), PaddingBottom = UDim.new(0.24, 0), PaddingLeft = UDim.new(0.1, 0), PaddingRight = UDim.new(0.1, 0) }, skip)
	local over = false
	local moving: Tween? = nil
	local stage: Instance? = nil
	skip.Activated:Connect(function() over = true end)
	mainGui.Enabled = false
	gui.Parent = playerGui
	pcall(function() (GuiService :: any).TouchControlsEnabled = false end) -- 휴대폰의 점프 버튼이 건너뛰기 버튼과 겹치지 않게
	ContextActionService:BindActionAtPriority("TutorialFreeze", function() return Enum.ContextActionResult.Sink end, false, 3000,
		Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump)
	camera.CameraType = Enum.CameraType.Scriptable

	local function rest(seconds: number) -- 건너뛰면 바로 돌아옵니다
		local stop = os.clock() + seconds
		while not over and os.clock() < stop do RunService.RenderStepped:Wait() end
	end
	local function fly(goal: CFrame, seconds: number, style: Enum.EasingStyle)
		if over then return end
		local tween = TweenService:Create(camera, TweenInfo.new(seconds, style, Enum.EasingDirection.InOut), { CFrame = goal })
		moving = tween
		tween:Play()
		rest(seconds)
	end
	local function look(from: Vector3, to: Vector3): CFrame return CFrame.lookAt(from, to) end
	local function shots()
		local zone = world:WaitForChild("Zone1", 5) :: Instance
		-- 0~2초: 1구역 둥지 앞에서 통통 튀는 말랑이
		local nest = (if courseFolder then checks[#checks] else zone:WaitForChild("Nest1", 5)) :: BasePart
		local inward = if nest.Position.X > 0 then -1 else 1
		local spot = if courseFolder then nest.Position else nest.Position + Vector3.new(inward * 12, 0, 0)
		local low = if courseFolder then nest.Position.Y - nest.Size.Y / 2 else 0.1 -- 결승 발판 위
		local ground = CFrame.lookAt(Vector3.new(spot.X, low, spot.Z), Vector3.new(spot.X + inward, low, spot.Z + 0.8))
		local model = Looks.display(Catalog.byId.pudding) :: Model
		local body = model.PrimaryPart :: BasePart
		model:PivotTo(ground * CFrame.new(0, body.Size.Y / 2, 0))
		MeshBody.dress(model, Catalog.byId.pudding)
		local parts: { { part: BasePart, size: Vector3, at: CFrame } } = {}
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then table.insert(parts, { part = part, size = part.Size, at = ground:ToObjectSpace(part.CFrame) }) end
		end
		local bounce = Instance.new("NumberValue") -- 0이면 납작, 1이면 길쭉하게 떠오름
		bounce.Parent = model
		local function pose()
			local tall = 0.82 + bounce.Value * 0.34
			local wide = 1 / math.sqrt(tall)
			local scale = Vector3.new(wide, tall, wide)
			local base = ground * CFrame.new(0, bounce.Value * 1.6, 0)
			for _, p in parts do
				p.part.Size = p.size * scale
				p.part.CFrame = base * (CFrame.new(p.at.Position * scale) * p.at.Rotation)
			end
		end
		pose()
		bounce.Changed:Connect(pose)
		stage = model
		model.Parent = workspace
		TweenService:Create(bounce, TweenInfo.new(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1, true), { Value = 1 }):Play()
		local face = Vector3.new(inward, 0, 0.8).Unit
		local middle = ground.Position + Vector3.new(0, body.Size.Y * 0.6, 0)
		camera.CFrame = look(middle + face * 15 + Vector3.new(0, 5, 0), middle)
		rest(0.5) -- 로딩창이 다 걷힐 때까지
		fly(look(middle + face * 9 + Vector3.new(0, 2.5, 0), middle), 1.5, Enum.EasingStyle.Sine)
		-- 2~4초: 가까운 경비원 쪽으로 휙
		local den = (if courseFolder then courseFolder:FindFirstChild("Pin3") else zone:WaitForChild("Den3", 5)) :: BasePart -- 코스에서는 도는 밀대
		local guard = Vector3.new(den.Position.X, 5, den.Position.Z)
		fly(look(guard + Vector3.new(7, 5, 30), guard), 0.5, Enum.EasingStyle.Quint)
		fly(look(guard + Vector3.new(2, 2, 19), guard), 1.5, Enum.EasingStyle.Sine)
		-- 4~6초: 내 가게. 벽을 뚫고 날아가지 않게 화면을 바로 바꿉니다
		local plot = myPlot()
		if plot and not over then
			local front, base = (plot:WaitForChild("Front", 5) :: BasePart).Position, (plot:WaitForChild("Base", 5) :: BasePart).Position
			local shop = Vector3.new(front.X + (base.X - front.X) * 0.4, 3, base.Z)
			local side = if front.X > 0 then -1 else 1
			camera.CFrame = look(front + Vector3.new(side * 30, 32, 0), shop)
			fly(look(front + Vector3.new(side * 21, 27, 0), shop), 1.2, Enum.EasingStyle.Sine)
		end
		local root = rootPart()
		if root then fly(look((root.CFrame * CFrame.new(0, 5, 12)).Position, root.Position + Vector3.new(0, 1.5, 0)), 0.8, Enum.EasingStyle.Quad) end
	end
	local ok, why = pcall(shots)
	if not ok then warn("[튜토리얼] 컷신을 건너뜁니다: " .. tostring(why)) end
	-- 끝나거나, 건너뛰거나, 오류가 나도 반드시 여기를 지나 화면을 돌려줍니다
	if moving then (moving :: Tween):Cancel() end
	if stage then (stage :: Instance):Destroy() end
	gui:Destroy()
	ContextActionService:UnbindAction("TutorialFreeze")
	pcall(function() (GuiService :: any).TouchControlsEnabled = true end)
	mainGui.Enabled = true
	camera.CameraType = Enum.CameraType.Custom
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then camera.CameraSubject = humanoid end
end

-- ── 3단계 안내 ─────────────────────────────────────────────────────
local TEXT = {
	"말랑이를 집으세요!",
	if touch then "늘려! 버튼으로 늘이고, 안전 구역으로 돌아가세요!" else "F를 눌러 늘이고, 안전 구역으로 돌아가세요!",
	"첫 코인 획득! 이제 두 번째 말랑이를 구해보세요.",
}
if courseFolder then
	TEXT[1], TEXT[2] = "빛나는 길을 따라 출발판에 올라가요!", "장애물을 넘어 결승까지! 떨어져도 괜찮아요"
	TEXT[3] = "첫 말랑이를 만났어요! 코스를 깰 때마다 한 마리씩 와요."
end
local function myItem(): Instance? return items:FindFirstChild("Lesson" .. player.UserId) end
local function guide()
	local folder = make("Folder", { Name = "TutorialGuide" }, workspace)
	local gui = make("ScreenGui", { Name = "TutorialGuide", ResetOnSpawn = false, DisplayOrder = 20 }, playerGui)
	-- PC는 HUD가 아래에 있어 위쪽, 휴대폰은 위쪽 버튼과 아래쪽 늘어남 막대 사이에 놓습니다
	local line = make("TextLabel", { Name = "Line", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, if touch then 0.52 else 0.18), Size = UDim2.fromScale(if touch then 0.4 else 0.5, if touch then 0.1 else 0.07), BackgroundColor3 = WHITE, BackgroundTransparency = 0.1, BorderSizePixel = 0, FontFace = Fonts.title, TextScaled = true, TextColor3 = INK, Text = "" }, gui)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, line)
	make("UIPadding", { PaddingTop = UDim.new(0.22, 0), PaddingBottom = UDim.new(0.22, 0), PaddingLeft = UDim.new(0.05, 0), PaddingRight = UDim.new(0.05, 0) }, line)
	-- 도착점 표시: 바닥의 납작한 원
	local disc = make("Part", { Name = "Goal", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 12, 12), Color = GUIDE, Material = Enum.Material.SmoothPlastic, Transparency = 0.45, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, folder)
	local anchor = make("Part", { Name = "End", Size = Vector3.one, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false }, folder)
	local start = make("Part", { Name = "Start", Size = Vector3.one, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false }, folder)
	local beam = make("Beam", { Attachment0 = make("Attachment", {}, start), Attachment1 = make("Attachment", {}, anchor), Width0 = 1.6, Width1 = 1.6, FaceCamera = true, Segments = 1, Color = ColorSequence.new(GUIDE), LightEmission = 0, LightInfluence = 0, Transparency = NumberSequence.new(0.25) }, folder)
	local glow = make("Highlight", { FillColor = GUIDE, FillTransparency = 0.7, OutlineColor = WHITE, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, folder)
	local gate = Vector3.new(0, 0.3, -4) -- 1구역 입구
	local shown = 0
	while step() > 0 do
		local now = step()
		if now ~= shown then
			shown = now
			line.Text = TEXT[now] or ""
			local root = rootPart()
			if now == 2 and root then -- 집은 순간 반짝
				local spark = make("ParticleEmitter", { Rate = 0, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(6, 11), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.7, 0), Color = ColorSequence.new(GUIDE), LightEmission = 0 }, start)
				spark:Emit(18)
			end
		end
		local item, plot = myItem(), myPlot()
		local phase = item and item:GetAttribute("Phase")
		local carrying = phase == "held"
		local goal: Vector3? = nil
		local target: Instance? = disc
		if now == 3 then
			goal = gate
		elseif courseFolder then
			local stage = player:GetAttribute("ObbyStage") :: number?
			local check = checks[if stage then math.min(stage + 2, #checks) else 1]
			goal = check.Position - Vector3.new(0, check.Size.Y / 2 - 0.2, 0)
		elseif carrying then
			local front = plot and plot:FindFirstChild("Front") :: BasePart?
			if front then goal = Vector3.new(front.Position.X, 0.3, front.Position.Z) end
		elseif item then -- 아직 안 집었거나 놓쳤으면 말랑이를 가리킵니다
			local at = item:GetAttribute("Rest") :: Vector3
			goal = Vector3.new(at.X, 0.3, at.Z)
			local visuals = workspace:FindFirstChild("Visuals")
			target = (visuals and visuals:FindFirstChild(item.Name)) or disc
		end
		local root = rootPart()
		beam.Enabled = goal ~= nil and root ~= nil and phase ~= "waiting"
		glow.Adornee = if goal then target else nil
		disc.Transparency = if goal then 0.45 else 1
		if goal then
			disc.CFrame = CFrame.new(goal) * CFrame.Angles(0, 0, math.pi / 2)
			anchor.CFrame = CFrame.new(goal + Vector3.new(0, 0.3, 0))
		end
		if root then start.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.4, 0)) end
		-- 획득 화면이나 상점, 도감이 떠 있으면 글씨가 겹치지 않게 잠깐 숨깁니다
		line.Visible = mainGui.Enabled and not (mainGui.Reward.Visible or mainGui.ShopPanel.Visible or mainGui.IndexPanel.Visible)
		RunService.RenderStepped:Wait()
	end
	folder:Destroy()
	gui:Destroy()
end

local entered: number? = nil
local running = false
local function begin()
	if player:GetAttribute("Entered") and not entered then entered = os.clock() end
	if running or not entered or step() == 0 then return end
	running = true
	if step() == 1 and os.clock() - (entered :: number) < LATE then cutscene() end
	if step() > 0 then guide() end
	running = false
end
player:GetAttributeChangedSignal("Entered"):Connect(begin)
player:GetAttributeChangedSignal("TutorialStep"):Connect(begin)
begin()
