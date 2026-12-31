--!strict
-- 말랑이 상자가 열릴 때의 이펙트: 반짝이, 크림 가루, 스프링클, 퍼지는 고리, 번쩍임. 등급이 높을수록 풍성합니다.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Looks = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Looks")) :: any
local OpenEffect = {}
local SPRINKLES = { Color3.fromRGB(228, 165, 185), Color3.fromRGB(168, 208, 188), Color3.fromRGB(222, 190, 118), Color3.fromRGB(158, 196, 227), Color3.fromRGB(250, 241, 230) }
local LIFE = 1.3

local function burst(parent: Instance, texture: string, color: ColorSequence, count: number, size: number, speed: number, gravity: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.Enabled = texture, color, false
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(0.3, size * 1.2), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.1, 1)
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.5, 1), NumberRange.new(speed * 0.5, speed), Vector2.new(70, 70)
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-120, 120)
	e.Drag, e.Acceleration, e.LightEmission = 2, Vector3.new(0, gravity, 0), 0.2
	e.Parent = parent
	e:Emit(count)
end
local function ring(folder: Instance, at: Vector3, color: Color3, wide: number, seconds: number)
	local r = Looks.ball(folder, "Ring", Vector3.new(3, 0.5, 3), color, CFrame.new(at))
	r.Transparency, r.CastShadow = 0.35, false
	TweenService:Create(r, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(wide, 0.1, wide), Transparency = 1 }):Play()
end
-- at: 상자 가운데, rarity: 1(일반)~5(신화)
function OpenEffect.play(parent: Instance, at: Vector3, color: Color3, rarity: number)
	local calm = GuiService.ReducedMotionEnabled -- 움직임 줄이기를 켠 사람에게는 반짝이만
	local folder = Instance.new("Folder")
	folder.Name = "OpenEffect"
	folder.Parent = parent
	local origin = Instance.new("Part")
	origin.Name, origin.Size, origin.Transparency, origin.CFrame = "Origin", Vector3.one, 1, CFrame.new(at)
	origin.Anchored, origin.CanCollide, origin.CanQuery, origin.CanTouch, origin.CastShadow = true, false, false, false, false
	origin.Parent = folder
	local pale = color:Lerp(Color3.new(1, 1, 1), 0.5)
	burst(origin, "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(pale, color), 8 + rarity * 5, 1.1 + rarity * 0.12, 26, -18)
	if not calm then
		burst(origin, "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(Color3.fromRGB(250, 241, 230)), 8, 2.6, 12, 2)
		ring(folder, at - Vector3.new(0, 1.5, 0), color, 14 + rarity * 3, 0.5)
		if rarity >= 4 then task.delay(0.16, function() if folder.Parent then ring(folder, at, pale, 24 + rarity * 3, 0.65) end end) end
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = pale, 14 + rarity * 3, 0.4 + rarity * 0.15, false
		light.Parent = origin
		TweenService:Create(light, TweenInfo.new(0.6), { Brightness = 0 }):Play()
		-- 컵케이크에서 튀어나온 스프링클
		local bits: { { part: Part, vel: Vector3, spin: number } } = {}
		for i = 1, 6 + rarity * 2 do
			local a = i / (6 + rarity * 2) * math.pi * 2 + math.random() * 0.4
			local tint = if i % 3 == 0 then color else SPRINKLES[(i - 1) % #SPRINKLES + 1]
			local part = Looks.ball(folder, "Sprinkle", Vector3.new(0.3, 0.95, 0.3), tint, CFrame.new(at))
			part.CastShadow = false
			local out = 7 + math.random() * 8
			table.insert(bits, { part = part, vel = Vector3.new(math.cos(a) * out, 18 + math.random() * 12, math.sin(a) * out), spin = math.random(-12, 12) })
		end
		local age = 0
		local step: RBXScriptConnection
		step = RunService.RenderStepped:Connect(function(dt: number)
			age += dt
			if age > LIFE or not folder.Parent then
				step:Disconnect()
				return
			end
			for _, b in bits do
				b.vel -= Vector3.new(0, 55 * dt, 0)
				b.part.CFrame = CFrame.new(b.part.Position + b.vel * dt) * CFrame.Angles(age * b.spin, 0, age * b.spin * 0.7)
				b.part.Transparency = math.clamp((age - LIFE * 0.6) / (LIFE * 0.4), 0, 1)
			end
		end)
	end
	task.delay(LIFE + 0.1, function() folder:Destroy() end)
end
return OpenEffect
