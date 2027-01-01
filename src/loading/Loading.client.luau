--!strict
-- 로딩창. 모델이 만들어지는 동안 가운데의 말랑이를 만지며 기다립니다.
-- 로딩이 끝나도 저절로 넘어가지 않고, 시작 버튼을 누를 때까지 기다립니다.
-- 말랑이는 Toy3D(움푹 들어가는 3D)이고, 쓸 수 없는 기기에서는 Toy2D가 나옵니다. ReplicatedFirst에 있어 가장 먼저 실행됩니다.
-- 진행률은 Models.client.luau가 플레이어의 LoadDone, LoadTotal, LoadReady 속성에 적습니다(내 화면에서만 보이는 값).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

local MIN_SHOW, SKIP_AFTER, GIVE_UP = 3, 8, 90 -- 최소로 보여주는 시간, "바로 시작"이 나오는 시간, 로딩이 안 끝나도 시작 버튼을 켜는 시간(초)
local INK, CREAM, CHOCO = Color3.fromRGB(53, 23, 45), Color3.fromRGB(250, 241, 230), Color3.fromRGB(92, 66, 58)
local PINK, WHITE = Color3.fromRGB(228, 165, 185), Color3.fromRGB(255, 252, 246)
local TIPS = {
	"둘이 양끝을 잡고 늘리면 더 빨라져요!",
	"너무 많이 늘리면 놓쳐요. 살살 당겨 보세요.",
	"몬스터에게 닿으면 바로 쓰러져요. 조심!",
	"가져온 말랑이는 가게에서 코인을 벌어 줘요.",
	"같은 말랑이를 또 가져오면 별이 올라가요.",
	"상자 색을 보면 말랑이 등급을 알 수 있어요.",
	"혼자여도 괜찮아요. 친구가 반대쪽을 잡아 줘요.",
}
local KOREAN = Font.new("rbxassetid://12187361718", Enum.FontWeight.ExtraBold) -- Shared/Fonts.luau의 title과 같은 나눔고딕
local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
-- 둥근 조각. 크기는 매 순간 정하므로 여기서는 색과 층만 정합니다.
local function blob(parent: Instance, color: Color3, z: number, outline: number?): Frame
	local f = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z }, parent)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
	if outline then make("UIStroke", { Color = INK, Thickness = outline, Transparency = 0.15 }, f) end
	return f
end
local function text(parent: Instance, words: string, z: number, color: Color3, props: { [string]: any }): any
	local label = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, FontFace = KOREAN, TextScaled = true, TextColor3 = color, Text = words, ZIndex = z }, parent)
	for key, value in props do label[key] = value end
	return label
end

ReplicatedFirst:RemoveDefaultLoadingScreen()
local gui = make("ScreenGui", { Name = "LoadingScreen", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 1000, ZIndexBehavior = Enum.ZIndexBehavior.Global })
local root = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = CREAM, BorderSizePixel = 0, Active = true }, gui)
-- 3D 말랑이가 나오면 배경을 투명하게 해서 뒤의 무대가 보이게 합니다. 아래 띠는 항상 남습니다.
local flat: { any } = {}
for _, dot in { { 0.08, 0.2, 0.34 }, { 0.92, 0.12, 0.42 }, { 0.3, 0.55, 0.26 }, { 0.74, 0.62, 0.36 }, { 0.5, 0.06, 0.2 } } do -- 연한 동그라미 무늬
	local d = blob(root, PINK, 1)
	d.Position, d.Size, d.SizeConstraint, d.BackgroundTransparency = UDim2.fromScale(dot[1], dot[2]), UDim2.fromScale(dot[3], dot[3]), Enum.SizeConstraint.RelativeYY, 0.82
	table.insert(flat, d)
end
local FLOOR = 0.8 -- 바닥 높이(화면 비율)
make("Frame", { Position = UDim2.fromScale(0, FLOOR), Size = UDim2.fromScale(1, 1 - FLOOR), BackgroundColor3 = PINK, BorderSizePixel = 0, ZIndex = 2 }, root)
local function backdrop(on: boolean)
	root.BackgroundTransparency = if on then 0 else 1
	for _, d in flat do d.Visible = on end
end
text(root, "Stretch Run Squishy", 60, INK, { Position = UDim2.fromScale(0.5, 0.13), Size = UDim2.fromScale(0.8, 0.12), FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json") })
local hint = text(root, "", 60, CHOCO, { Position = UDim2.fromScale(0.5, 0.225), Size = UDim2.fromScale(0.8, 0.045) })
local bar = blob(root, WHITE, 60, 3)
bar.Position, bar.Size = UDim2.fromScale(0.5, 0.875), UDim2.fromScale(0.56, 0.042)
local fill = blob(bar, Color3.fromRGB(206, 122, 150), 61)
fill.AnchorPoint = Vector2.new(0, 0.5)
fill.Position, fill.Size = UDim2.fromScale(0, 0.5), UDim2.fromScale(0, 1)
local percent = text(bar, "0%", 62, INK, { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.74) })
local tip = text(root, TIPS[1], 60, INK, { Position = UDim2.fromScale(0.5, 0.943), Size = UDim2.fromScale(0.86, 0.036) })
local skip = make("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.98, 0.875), Size = UDim2.fromScale(0.17, 0.062), BackgroundColor3 = CHOCO, BorderSizePixel = 0, FontFace = KOREAN, TextScaled = true, TextColor3 = WHITE, Text = "바로 시작", Visible = false, ZIndex = 70 }, root)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, skip)
make("UIPadding", { PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0), PaddingLeft = UDim.new(0.08, 0), PaddingRight = UDim.new(0.08, 0) }, skip)
-- 로딩이 끝나면 진행 막대 자리에 나오는 시작 버튼. 누를 때까지 말랑이를 계속 만질 수 있습니다.
local start = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.863), Size = UDim2.fromScale(0.34, 0.082), BackgroundColor3 = Color3.fromRGB(206, 104, 138), BorderSizePixel = 0, AutoButtonColor = true, FontFace = KOREAN, TextScaled = true, TextColor3 = WHITE, Text = "게임 시작!", Visible = false, ZIndex = 72 }, root)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, start)
make("UIStroke", { Color = WHITE, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, start)
make("UIPadding", { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0), PaddingLeft = UDim.new(0.08, 0), PaddingRight = UDim.new(0.08, 0) }, start)
local startScale = make("UIScale", { Scale = 1 }, start)
gui.Parent = player:WaitForChild("PlayerGui")

-- 메인화면에 있는 동안 다른 화면(재화, 상점 버튼, 채팅, 인벤토리 등)을 모두 숨기고, 게임을 시작할 때 원래대로 돌려놓습니다.
local StarterGui = game:GetService("StarterGui")
local hidden: { [Instance]: boolean } = {} -- 값은 원래 켜져 있었는지
local hiding = true
local watching: { RBXScriptConnection } = {}
local function hide(screen: any)
	if screen == gui or not screen:IsA("LayerCollector") then return end
	hidden[screen] = screen.Enabled
	screen.Enabled = false
	table.insert(watching, screen:GetPropertyChangedSignal("Enabled"):Connect(function()
		if hiding and screen.Enabled then -- 다른 스크립트가 켜면 기억해 두고 다시 끕니다
			hidden[screen] = true
			screen.Enabled = false
		end
	end))
end
for _, screen in gui.Parent:GetChildren() do hide(screen) end
table.insert(watching, gui.Parent.ChildAdded:Connect(hide))
local function coreGui(on: boolean) pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, on) end) end
coreGui(false)
local function showOthers()
	hiding = false
	for _, link in watching do link:Disconnect() end
	for screen, was in hidden do (screen :: any).Enabled = was end
	coreGui(true)
end

-- ── 말랑이 ─────────────────────────────────────────────────────────
-- 3D 말랑이를 먼저 만들어 보고, 못 만들거나 너무 느리면 2D 말랑이로 바꿉니다.
local toy: any = nil
local solid = false -- 3D 말랑이가 나와 있는지
local function show2D()
	if toy then toy.destroy() end
	solid = false
	backdrop(true)
	local Toy2D = require(script:WaitForChild("Toy2D")) :: any
	toy = Toy2D.new(root)
	hint.Text = Toy2D.HINT
end
task.spawn(function()
	local late = false
	task.delay(3, function() -- 오래 걸리면 기다리지 않고 2D로
		if toy then return end
		late = true
		show2D()
	end)
	local ok, made = pcall(function()
		local Toy3D = require(script:WaitForChild("Toy3D")) :: any
		local result = Toy3D.new(root)
		if result then hint.Text = Toy3D.HINT end
		return result
	end)
	if late then
		if ok and made then made.destroy() end
	elseif ok and made then
		toy, solid = made, true
		backdrop(false)
	else
		if not ok then warn("[로딩창] 3D 말랑이를 만들지 못해 2D로 보여줍니다: " .. tostring(made)) end
		show2D()
	end
end)

-- ── 누르기와 끌기 ─────────────────────────────────────────────────
local leaving = false
local function point(input: InputObject): (number, number)
	local inset = GuiService:GetGuiInset() -- 화면 위쪽 막대만큼 어긋난 값을 맞춥니다
	return input.Position.X + inset.X, input.Position.Y + inset.Y
end
local links: { RBXScriptConnection } = {}
-- 한 번 누르면 들어가고, 톡톡 두 번 누른 채 끌면 당겨집니다. 마우스와 손가락이 똑같습니다.
local DOUBLE, NEAR = 0.38, 0.09 -- 두 번 누르기로 보는 시간(초)과 거리(화면 높이 비율)
local lastAt, lastX, lastY = -10, 0, 0
table.insert(links, root.InputBegan:Connect(function(input: InputObject)
	local touch = input.UserInputType == Enum.UserInputType.Touch
	if leaving or not toy or not (touch or input.UserInputType == Enum.UserInputType.MouseButton1) then return end
	local x, y = point(input)
	local now = os.clock()
	local double = now - lastAt < DOUBLE and math.sqrt((x - lastX) ^ 2 + (y - lastY) ^ 2) < NEAR * math.max(root.AbsoluteSize.Y, 1)
	lastAt, lastX, lastY = if double then -10 else now, x, y -- 세 번째는 다시 첫 번째로 셉니다
	toy.press(if touch then input else "mouse", x, y, double)
end))
table.insert(links, UserInputService.InputChanged:Connect(function(input: InputObject)
	local touch = input.UserInputType == Enum.UserInputType.Touch
	if toy and (touch or input.UserInputType == Enum.UserInputType.MouseMovement) then toy.move(if touch then input else "mouse", point(input)) end
end))
table.insert(links, UserInputService.InputEnded:Connect(function(input: InputObject)
	local touch = input.UserInputType == Enum.UserInputType.Touch
	if toy and (touch or input.UserInputType == Enum.UserInputType.MouseButton1) then toy.lift(if touch then input else "mouse") end
end))
-- 로딩 중에는 뒤에서 캐릭터가 걸어 다니지 않게 합니다
ContextActionService:BindActionAtPriority("LoadingFreeze", function() return Enum.ContextActionResult.Sink end, false, 3000,
	Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump)

-- ── 진행 ───────────────────────────────────────────────────────────
local started = os.clock()
local ready, chosen = false, false
local function sound(name: string) -- 소리는 SoundService의 MallangiSounds에서 바꿉니다
	local sounds = game:GetService("SoundService"):FindFirstChild("MallangiSounds")
	local item = sounds and sounds:FindFirstChild(name) :: any
	if item and item.SoundId ~= "" then item:Play() end
end
local function choose()
	if chosen then return end
	chosen = true
	sound("Click")
end
table.insert(links, skip.Activated:Connect(choose))
table.insert(links, start.Activated:Connect(choose))
table.insert(links, UserInputService.InputBegan:Connect(function(input: InputObject, used: boolean) -- 키보드 Enter와 게임패드 A
	if ready and not used and (input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.ButtonA) then choose() end
end))
-- 다 됐다고 한 번 알립니다: 효과음 + 버튼이 통 튀어나오고 둘레로 고리가 퍼집니다
local function announce()
	ready = true
	sound("LoadReady")
	skip.Visible, bar.Visible, start.Visible = false, false, true
	hint.Text = "준비 끝! 마음껏 만지다가 시작하세요"
	startScale.Scale = 0.3
	TweenService:Create(startScale, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	local ring = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = start.Position, Size = start.Size, BackgroundTransparency = 1, ZIndex = 71 }, root)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	local line = make("UIStroke", { Color = WHITE, Thickness = 8, Transparency = 0 }, ring)
	local spread = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.15)
	TweenService:Create(ring, spread, { Size = UDim2.fromScale(0.5, 0.2) }):Play()
	TweenService:Create(line, spread, { Transparency = 1 }):Play()
	task.delay(1.2, function() ring:Destroy() end)
end
local function progress(): number
	if player:GetAttribute("LoadReady") then return 1 end
	local total = (player:GetAttribute("LoadTotal") or 0) :: number
	local done = (player:GetAttribute("LoadDone") or 0) :: number
	return (if game:IsLoaded() then 0.08 else 0.03) + (if total > 0 then 0.9 * done / total else 0)
end
local shown, tipAt, tipIndex = 0, 0, 1
local cover = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = CREAM, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 50 }, root)
local function finish()
	leaving = true
	if toy then toy.leave() end
	task.wait(0.45)
	if solid then -- 화면을 잠깐 덮은 사이에 카메라를 캐릭터에게 돌려줍니다
		local fade = TweenService:Create(cover, TweenInfo.new(0.25), { BackgroundTransparency = 0 })
		fade:Play()
		fade.Completed:Wait()
	end
	RunService:UnbindFromRenderStep("LoadingCamera")
	if toy then toy.destroy() end
	toy = nil
	ContextActionService:UnbindAction("LoadingFreeze")
	showOthers()
	player:SetAttribute("Entered", true) -- 첫 접속 컷신이 이때 시작합니다(Tutorial.client.luau)
	local slide = TweenService:Create(root, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0, -1.05) })
	slide:Play()
	slide.Completed:Wait()
	for _, link in links do link:Disconnect() end
	gui:Destroy()
end
RunService:BindToRenderStep("LoadingCamera", Enum.RenderPriority.Last.Value, function()
	if solid and toy then toy.camera() end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default -- 카메라 스크립트 때문에 마우스가 한자리에 묶이지 않게
end)
table.insert(links, RunService.RenderStepped:Connect(function(dt: number)
	if toy then toy.step(dt) end
	if leaving then return end
	if solid and toy.tooSlow() then show2D() end
	local age = os.clock() - started
	local goal = progress()
	shown = math.max(shown, shown + (goal - shown) * math.min(1, dt * 5))
	if goal >= 1 and shown > 0.985 then shown = 1 end
	fill.Size = UDim2.fromScale(math.max(shown, 0.03), 1)
	percent.Text = math.floor(shown * 100) .. "%"
	if age - tipAt > 4 then
		tipAt, tipIndex = age, tipIndex % #TIPS + 1
		tip.Text = TIPS[tipIndex]
	end
	if age > SKIP_AFTER and not ready then skip.Visible = true end
	if chosen then
		task.spawn(finish)
	elseif not ready and ((shown >= 1 and age > MIN_SHOW) or age > GIVE_UP) then
		announce()
	end
end))
