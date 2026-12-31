--!strict
-- 긴장감을 주는 화면 효과와 소리. 판정에는 영향을 주지 않습니다.
-- 세기는 MallangiConfig의 ScreenShake, SpeedLines, SpeedView (0이면 끔)로 조절합니다.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MallangiConfig")
local items = ReplicatedStorage:WaitForChild("Items")
local actors = ReplicatedStorage:WaitForChild("Actors")
local viewOf = require(script.Parent:WaitForChild("MonsterView")) :: any -- 나를 쫓는 몬스터만
local notice = ReplicatedStorage:WaitForChild("MallangiNotice") :: RemoteEvent
local sounds = SoundService:WaitForChild("MallangiSounds")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local function cfg(name: string): number return config:GetAttribute(name) :: number end
local function motion(): number return if GuiService.ReducedMotionEnabled then 0 else 1 end

-- 소리 ------------------------------------------------------------
local volumes: { [string]: number } = {}
local function sound(name: string): Sound? return sounds:FindFirstChild(name) :: Sound? end
local function play(name: string, pitch: number?)
	local s = sound(name)
	if not s or s.SoundId == "" then return end
	s.PlaybackSpeed = pitch or 1
	s:Play()
end
local function loop(name: string, level: number, dt: number) -- level 0~1로 서서히 커지고 작아집니다
	local s = sound(name)
	if not s or s.SoundId == "" then return end
	if not volumes[name] then
		volumes[name] = s.Volume
		s.Volume = 0
	end
	s.Volume += (volumes[name] * level - s.Volume) * math.min(1, dt * 3)
	if level > 0 and not s.IsPlaying then s:Play() end
	if level == 0 and s.IsPlaying and s.Volume < 0.01 then s:Stop() end
end
for _, button in playerGui:WaitForChild("MallangiUI"):GetDescendants() do
	if button:IsA("GuiButton") then button.Activated:Connect(function() play("Click") end) end
end
for _, name in { "ShopPanel", "IndexPanel" } do
	local panel = playerGui:WaitForChild("MallangiUI"):WaitForChild(name) :: GuiObject
	panel:GetPropertyChangedSignal("Visible"):Connect(function() if panel.Visible then play("Open") end end)
end

-- 화면 ------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "MallangiEffects"
gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = true, false, -5
gui.Parent = playerGui
local function frame(name: string, position: UDim2, size: UDim2, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Name, f.Position, f.Size, f.BackgroundColor3 = name, position, size, color
	f.BorderSizePixel, f.BackgroundTransparency = 0, 1
	f.Parent = gui
	return f
end
local RED = Color3.fromRGB(196, 110, 104) -- 파스텔 톤 위험 표시 (눈 아프지 않게)
-- 가장자리만 붉어지는 테두리
local edges = {
	{ frame("Left", UDim2.fromScale(0, 0), UDim2.fromScale(0.24, 1), RED), 0 },
	{ frame("Right", UDim2.fromScale(0.76, 0), UDim2.fromScale(0.24, 1), RED), 180 },
	{ frame("Top", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.24), RED), 90 },
	{ frame("Bottom", UDim2.fromScale(0, 0.76), UDim2.fromScale(1, 0.24), RED), 270 },
}
for _, edge in edges do
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = edge[2] :: number
	gradient.Transparency = NumberSequence.new(0, 1)
	gradient.Parent = edge[1] :: Frame
end
local veil = frame("Veil", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Color3.new(0, 0, 0))
-- 가장자리에서 가운데로 뻗는 속도선
type Line = { part: Frame, angle: number, phase: number }
local lines: { Line } = {}
for i = 1, 22 do
	local f = frame("Line", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(100, 2), Color3.fromRGB(250, 243, 230))
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	lines[i] = { part = f, angle = i / 22 * math.pi * 2 + math.random() * 0.2, phase = math.random() }
end

-- 상태 읽기 --------------------------------------------------------
local function rootPart(): BasePart?
	local character = player.Character
	return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
local function mine(): Instance?
	for _, f in items:GetChildren() do
		if f:GetAttribute("Phase") == "held" and (f:GetAttribute("A") == player.UserId or (f:GetAttribute("B") == player.UserId and not f:GetAttribute("Ai"))) then return f end
	end
	return nil
end
local shake, kick, dark = 0, 0, 0
local danger, rush, beat, clock = 0, 0, 0, 0
local wasHeld: Instance? = nil
local wasSlips, wasStretching = 0, false
local modes: { [Instance]: string } = {}
notice.OnClientEvent:Connect(function()
	play("Deliver")
	task.delay(0.35, function() play("Coin") end)
	kick = -10
end)
local lastLevel = player:GetAttribute("SpeedLevel") or 0
player:GetAttributeChangedSignal("SpeedLevel"):Connect(function()
	local level = (player:GetAttribute("SpeedLevel") or 0) :: number
	if level > (lastLevel :: number) then play("Buy") end
	lastLevel = level
end)
local dust: ParticleEmitter? = nil
local function onCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	humanoid.Died:Connect(function()
		play("Death")
		shake, dark = 1.4, 1
	end)
	local foot = Instance.new("Attachment")
	foot.Name = "Dust"
	foot.Position = Vector3.new(0, -2.8, 0.5)
	foot.Parent = root
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(170, 160, 145))
	emitter.Size = NumberSequence.new(0.8, 2.6)
	emitter.Transparency = NumberSequence.new(0.55, 1)
	emitter.Lifetime, emitter.Speed, emitter.Rate = NumberRange.new(0.4, 0.7), NumberRange.new(1, 3), 24
	emitter.Enabled = false
	emitter.Parent = foot
	dust = emitter
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then task.spawn(onCharacter, player.Character) end

local function read(dt: number)
	local root = rootPart()
	local held = mine()
	local near = 0
	for _, actor in actors:GetChildren() do
		if actor:GetAttribute("Role") == "monster" then
			local now = viewOf(actor)
			local mode = (now:GetAttribute("Mode") or "sleep") :: string
			if root then
				local pos = now:GetAttribute("Pos") :: Vector3
				local distance = Vector3.new(pos.X - root.Position.X, 0, pos.Z - root.Position.Z).Magnitude
				if mode ~= modes[actor] and mode == "alert" and distance < 200 then
					play("MonsterWake")
					shake = math.max(shake, 1)
				end
				if mode == "chase" and (held or distance < 40) then near = math.max(near, 1 - math.clamp((distance - 8) / 62, 0, 1)) end
			end
			modes[actor] = mode
		end
	end
	if held and held ~= wasHeld then
		play("Grab")
		wasSlips, wasStretching = (held:GetAttribute("Slips") or 0) :: number, false
	elseif wasHeld and not held and ((wasHeld:GetAttribute("Slips") or 0) :: number) > wasSlips then
		play("Slip")
		shake, kick = math.max(shake, 0.8), 8
	end
	if held then
		local stretching = held:GetAttribute("Stretching") == true
		if stretching and not wasStretching then play("Stretch") end
		wasStretching = stretching
	end
	wasHeld = held
	local speed = if root then Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude else 0
	local running = math.clamp((speed - 14) / 26, 0, 1)
	danger += (near - danger) * math.min(1, dt * 5)
	rush += (running * (if near > 0 then 1 else 0.35) - rush) * math.min(1, dt * 5)
	if dust then dust.Enabled = speed > 16 end
	-- 가까울수록 빨라지는 심장 소리
	if danger > 0.15 then
		beat += dt
		if beat > 0.95 - danger * 0.5 then
			beat = 0
			play("Heartbeat", 0.9 + danger * 0.3)
		end
	end
	local home = root ~= nil and root.Position.Z > 0
	loop("LobbyMusic", if home then 1 elseif danger > 0.05 then 0 else 0.35, dt)
	loop("ChaseMusic", if danger > 0.05 then 0.5 + danger * 0.5 else 0, dt)
	loop("Wind", if rush > 0.1 then rush else 0, dt)
end
local function draw(dt: number)
	local calm = motion()
	-- 붉은 테두리: 심장 박동에 맞춰 부드럽게 커졌다 작아집니다
	local pulse = math.exp(-beat * 4) * 0.18
	for _, edge in edges do (edge[1] :: Frame).BackgroundTransparency = 1 - math.clamp(danger * 0.55 + danger * pulse, 0, 0.75) end
	dark = math.max(0, dark - dt / 2.5)
	veil.BackgroundTransparency = 1 - math.min(0.7, dark)
	local strength = rush * cfg("SpeedLines") * calm
	for _, line in lines do
		line.phase += dt * 2.6
		local t = line.phase % 1
		local radius = 0.62 - t * 0.2
		line.part.Position = UDim2.fromScale(0.5 + math.cos(line.angle) * radius, 0.5 + math.sin(line.angle) * radius)
		line.part.Rotation = math.deg(line.angle)
		line.part.Size = UDim2.fromOffset(70 + rush * 130, 2)
		line.part.BackgroundTransparency = 1 - math.clamp(strength * math.sin(t * math.pi) * 0.5, 0, 0.6)
	end
end
RunService:BindToRenderStep("MallangiEffects", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	dt = math.min(dt, 0.05)
	clock += dt
	read(dt)
	draw(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local calm = motion()
	kick *= math.exp(-dt * 6)
	-- 빨라질수록 시야가 넓어져 더 빠르게 느껴집니다
	local view = 70 + (rush * 16 + kick) * cfg("SpeedView") * calm
	camera.FieldOfView += (view - camera.FieldOfView) * math.min(1, dt * 8)
	shake *= math.exp(-dt * 3.2)
	local power = (shake + danger * danger * 0.35) * cfg("ScreenShake") * calm
	if power > 0.01 then
		camera.CFrame *= CFrame.Angles(math.noise(clock * 14, 1) * power * 0.03, math.noise(clock * 14, 2) * power * 0.03, math.noise(clock * 14, 3) * power * 0.02)
	end
end)
