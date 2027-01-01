--!strict
-- 장애물 코스의 화면: 움직이는 장애물, 트램펄린과 밀대, 떨어졌을 때 되돌리기, 진행 표시, 결승의 말랑이 상자.
-- 출발, 체크포인트, 결승 판정은 서버(Obby.luau)가 합니다. 공통 규칙은 Shared/Course.luau입니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Course = require(Shared:WaitForChild("Course")) :: any
local Fonts = require(Shared:WaitForChild("Fonts")) :: any
local ModelKit = require(script.Parent:WaitForChild("ModelKit")) :: any
local remote = ReplicatedStorage:WaitForChild("MallangiInput") :: RemoteEvent
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local world = workspace:WaitForChild("World")
local touch = game:GetService("UserInputService").TouchEnabled
local INK, CREAM, PINK, MINT, GRAY, MOON = Color3.fromRGB(53, 23, 45), Color3.fromRGB(255, 252, 246), Color3.fromRGB(206, 104, 138), Color3.fromRGB(104, 190, 158), Color3.fromRGB(214, 206, 204), Color3.fromRGB(150, 160, 214)
local FAR = 330 -- 카메라가 이보다 멀면 장애물을 움직이지 않습니다
local NEAR_PAD, HIT = 1.6, 1.9 -- 트램펄린에 닿았다고 볼 높이, 밀대에 맞았다고 볼 거리

type Moving = { part: BasePart, home: CFrame, kind: string, period: number, phase: number, range: number }
type Track = { checks: { BasePart }, moving: { Moving }, flags: { BasePart }, prize: BasePart?, middle: Vector3 }
local tracks: { [number]: Track } = {}
for zone = 1, 4 do
	local area = world:FindFirstChild("Zone" .. zone)
	local folder = if area then Course.folder(area) else nil
	if not folder then continue end
	local track: Track = { checks = Course.checks(folder), moving = {}, flags = {}, prize = folder:FindFirstChild("Prize") :: BasePart?, middle = Vector3.new(0, 0, 0) }
	for _, part in folder:GetChildren() do
		if not part:IsA("BasePart") then continue end
		local kind = part:GetAttribute("Move")
		if type(kind) == "string" then
			table.insert(track.moving, { part = part, home = part.CFrame, kind = kind, period = part:GetAttribute("Period") :: number, phase = part:GetAttribute("Phase") :: number, range = part:GetAttribute("Range") :: number })
		elseif part:GetAttribute("Stage") then
			table.insert(track.flags, part)
		end
	end
	track.middle = (track.checks[1].Position + track.checks[math.ceil(#track.checks / 2)].Position) / 2
	tracks[zone] = track
end
if next(tracks) == nil then return end

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
local function play(name: string)
	local sounds = game:GetService("SoundService"):FindFirstChild("MallangiSounds")
	local sound = sounds and sounds:FindFirstChild(name) :: any
	if sound and sound.SoundId ~= "" then sound:Play() end
end
local function rootPart(): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then return nil end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function stage(): number? return player:GetAttribute("ObbyStage") :: number? end

-- ── 화면 ───────────────────────────────────────────────────────────
local gui = make("ScreenGui", { Name = "ObbyHud", ResetOnSpawn = false, DisplayOrder = 7, Enabled = false })
local W, H = if touch then 196 else 300, if touch then 40 else 58
local box = make("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(W, H), BackgroundColor3 = CREAM, BorderSizePixel = 0 }, gui)
make("UICorner", { CornerRadius = UDim.new(0, 14) }, box)
make("UIStroke", { Color = INK, Thickness = if touch then 2 else 3 }, box)
local clock = make("TextLabel", { Name = "Clock", Position = UDim2.fromOffset(10, 3), Size = UDim2.new(0.5, -10, 0.56, 0), BackgroundTransparency = 1, FontFace = Fonts.fun, TextSize = if touch then 17 else 25, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, Text = "0:00" }, box)
local quit = make("TextButton", { Name = "Quit", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 5), Size = UDim2.new(0.42, 0, 0.52, 0), BackgroundColor3 = PINK, BorderSizePixel = 0, FontFace = Fonts.title, TextSize = if touch then 12 else 16, TextColor3 = CREAM, Text = "그만하기" }, box)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, quit)
local bar = make("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -6), Size = UDim2.new(1, -20, 0, if touch then 6 else 9), BackgroundColor3 = GRAY, BorderSizePixel = 0 }, box)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
local fill = make("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = MINT, BorderSizePixel = 0 }, bar)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
local note = make("TextLabel", { Name = "Note", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, H + 14), Size = UDim2.fromOffset(420, if touch then 26 else 40), BackgroundTransparency = 1, FontFace = Fonts.title, TextSize = if touch then 20 else 32, TextColor3 = CREAM, Text = "", Visible = false }, gui)
make("UIStroke", { Color = INK, Thickness = 2.5 }, note)
local shade = make("Frame", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CREAM, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, gui)
quit.Activated:Connect(function() remote:FireServer("quit") end)
local function place() box.Position = UDim2.new(0.5, 0, 0, if touch and gui.AbsoluteSize.X < 480 then 182 else 8); note.Position = UDim2.new(0.5, 0, 0, box.Position.Y.Offset + H + 6) end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
gui.Parent = playerGui
place()
local noteTurn = 0
local function say(text: string, seconds: number)
	noteTurn += 1
	local mine = noteTurn
	note.Text, note.Visible = text, true
	task.delay(seconds, function() if mine == noteTurn then note.Visible = false end end)
end

-- ── 떨어졌을 때 ────────────────────────────────────────────────────
local returning = false
local function comeBack(track: Track, at: number)
	returning = true
	play("Slip")
	TweenService:Create(shade, TweenInfo.new(Course.BACK * 0.5), { BackgroundTransparency = 0.25 }):Play()
	task.wait(Course.BACK)
	local root = rootPart()
	if root and stage() == at then
		local from, goal = track.checks[at + 1].Position, track.checks[math.min(at + 2, #track.checks)].Position
		-- 발판의 가장자리가 아니라 가운데에 세웁니다. 다음 체크포인트 쪽을 봅니다
		local stand = Vector3.new(from.X, from.Y - track.checks[at + 1].Size.Y / 2 + 3.4, from.Z)
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero;
		(root.Parent :: Model):PivotTo(CFrame.lookAt(stand, Vector3.new(goal.X, stand.Y, goal.Z)))
	end
	TweenService:Create(shade, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
	task.wait(0.1)
	returning = false
end

-- ── 매 순간 ────────────────────────────────────────────────────────
local hitAt, bounceAt = 0, 0
local function touchThings(track: Track, root: BasePart)
	local at, now = root.Position, os.clock()
	for _, m in track.moving do
		if m.kind == "bounce" and now - bounceAt > 0.25 then
			local d, half = at - m.part.Position, m.part.Size / 2
			local feet = d.Y - half.Y - 3
			if math.abs(d.X) < half.X + 0.5 and math.abs(d.Z) < half.Z + 0.5 and feet < NEAR_PAD and feet > -2 and root.AssemblyLinearVelocity.Y < 20 then
				bounceAt = now
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, m.range, v.Z)
				play("Stretch")
				local size = m.part.Size -- 꾹 눌렸다 돌아오는 모습
				m.part.Size = Vector3.new(size.X, size.Y * 0.6, size.Z)
				TweenService:Create(m.part, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = size }):Play()
			end
		elseif m.kind == "spin" and now - hitAt > 0.6 then
			local p = m.part.CFrame:PointToObjectSpace(at)
			if math.abs(p.X) < m.part.Size.X / 2 and math.abs(p.Z) < HIT and p.Y < 2.6 + m.part.Size.Y / 2 and p.Y > -2 then
				hitAt = now
				local away = (m.part.CFrame.RightVector:Cross(Vector3.yAxis) * (if p.Z < 0 then -1 else 1))
				root.AssemblyLinearVelocity = Vector3.new(away.X * 24, 25, away.Z * 24) -- 발판 안에서 밀릴 만큼만
				play("Slip")
			end
		end
	end
end
RunService.PreSimulation:Connect(function()
	local camera = workspace.CurrentCamera
	if not camera then return end
	local t = workspace:GetServerTimeNow()
	local root = rootPart()
	local at = stage()
	local zone = player:GetAttribute("ObbyZone") :: number?
	for z, track in tracks do
		if (camera.CFrame.Position - track.middle).Magnitude > FAR then continue end
		for _, m in track.moving do
			if m.kind ~= "bounce" then m.part.CFrame = Course.pose(m.home, m.kind, t, m.period, m.phase, m.range) end
		end
		if root and not returning then touchThings(track, root) end
		if root and at and zone == z and not returning and Course.fell(root.Position) and not Course.left(root.Position, track.checks[1], at) then task.spawn(comeBack, track, at) end
	end
	if at and zone and tracks[zone] then
		local seconds = math.max(0, math.floor(t - ((player:GetAttribute("ObbyStart") or t) :: number)))
		clock.Text = string.format("%d:%02d", seconds // 60, seconds % 60)
	end
end)

-- 출발, 체크포인트, 결승
local last: number? = nil
local lastZone = 1
local function refresh()
	local now = stage()
	local zone = (player:GetAttribute("ObbyZone") or lastZone) :: number
	local track = tracks[zone]
	if not track then return end
	lastZone = zone
	gui.Enabled = now ~= nil and mainGui.Enabled
	for _, flag in track.flags do flag.Color = if now and (flag:GetAttribute("Stage") :: number) <= now then MINT else GRAY end
	fill.Size = UDim2.fromScale((now or 0) / (#track.checks - 1), 1)
	if now and last ~= now then
		if now == 0 then
			say("출발! 떨어져도 괜찮아요", 2)
		elseif now > (last or 0) then
			say("체크포인트!", 1.6)
			play("Coin")
		end
	end
	last = now
end
player:GetAttributeChangedSignal("ObbyStage"):Connect(refresh)
mainGui:GetPropertyChangedSignal("Enabled"):Connect(refresh)
player:GetAttributeChangedSignal("ObbyBonus"):Connect(function()
	local toast = mainGui:FindFirstChild("Toast")
	if not toast then return end
	local copy = toast:Clone()
	copy.Name, copy.Text, copy.Visible, copy.Parent = "ObbyNote", "친구와 함께 들어왔어요! 보너스 코인!", true, mainGui
	task.delay(2.5, function() copy:Destroy() end)
end)
refresh()

-- 결승의 말랑이 상자. 밤에 달빛 박스가 나와 있으면 달빛 색입니다
local function prize(track: Track)
	local spot = track.prize
	if not spot then return end
	local shown: Instance? = nil
	local function dress()
		local color = if ReplicatedStorage:GetAttribute("MoonBox") == "on" then MOON else Color3.fromRGB(236, 172, 190)
		local body, lid = ModelKit.get("MallangiBox", color), ModelKit.get("MallangiLid", color)
		if shown then shown:Destroy() end
		shown = nil
		if not body or not lid then return end
		local model = Instance.new("Model")
		model.Name = "ObbyPrize"
		local floor = spot.CFrame * CFrame.new(0, -0.5, 0)
		body.CFrame, lid.CFrame = floor * CFrame.new(ModelKit.data("MallangiBox").center), floor * CFrame.new(0, 3.35, 0) * CFrame.new(ModelKit.data("MallangiLid").center)
		body.Parent, lid.Parent, model.Parent = model, model, workspace
		shown = model
	end
	dress()
	ReplicatedStorage:GetAttributeChangedSignal("MoonBox"):Connect(function() task.spawn(dress) end)
end
task.spawn(function()
	while not player:GetAttribute("LoadReady") do task.wait(0.5) end
	for _, track in tracks do prize(track) end
end)
