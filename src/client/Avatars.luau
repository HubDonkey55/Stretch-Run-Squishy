--!strict
-- 친구의 아바타를 불러와 AI 동료와 손님의 모습으로 씁니다. 이름은 표시하지 않습니다.
local Players = game:GetService("Players")
export type Body = { model: Model, lift: number, hop: boolean, walk: AnimationTrack?, idle: AnimationTrack?, moving: boolean, sway: number? }
local Avatars = {}
local templates: { [number]: Model } = {}
local ANIMATIONS = {
	R15 = { walk = "rbxassetid://507777826", idle = "rbxassetid://507766388" },
	R6 = { walk = "rbxassetid://180426354", idle = "rbxassetid://180435571" },
}
function Avatars.simple(model: Model): Body
	return { model = model, lift = (model.PrimaryPart :: BasePart).Size.Y / 2, hop = true, walk = nil, idle = nil, moving = false }
end
-- 친구 번호 목록. 실패하면 빈 목록을 돌려줍니다.
function Avatars.friends(userId: number): { number }
	local list = {}
	local ok, pages = pcall(function() return Players:GetFriendsAsync(userId) end)
	if ok and pages then
		for _, friend in pages:GetCurrentPage() do table.insert(list, friend.Id) end
	end
	return list
end
local function template(userId: number): Model?
	if templates[userId] then return templates[userId] end
	local ok, model = pcall(function() return Players:CreateHumanoidModelFromUserIdAsync(userId) end)
	if not ok or not model then return nil end
	templates[userId] = model
	return model
end
function Avatars.load(userId: number, parent: Instance): Body?
	local source = template(userId)
	if not source then return nil end
	source.Archivable = true
	local model = source:Clone()
	local root = model:FindFirstChild("HumanoidRootPart")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then return nil end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide, part.CanQuery, part.CanTouch, part.Anchored = false, false, false, false
		elseif part:IsA("BaseScript") then
			part:Destroy()
		end
	end
	root.Anchored = true
	model.PrimaryPart = root
	model.Name = "Friend"
	humanoid.EvaluateStateMachine = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	model.Parent = parent
	local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local body: Body = { model = model, lift = root.Size.Y / 2 + (if r15 then humanoid.HipHeight else 2), hop = false, walk = nil, idle = nil, moving = false }
	pcall(function()
		local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = humanoid
		local ids = if r15 then ANIMATIONS.R15 else ANIMATIONS.R6
		local function track(id: string): AnimationTrack
			local animation = Instance.new("Animation")
			animation.AnimationId = id
			local loaded = (animator :: Animator):LoadAnimation(animation)
			loaded.Looped = true
			return loaded
		end
		body.walk, body.idle = track(ids.walk), track(ids.idle)
		if body.idle then body.idle:Play() end
	end)
	return body
end
function Avatars.move(body: Body, ground: Vector3, look: Vector3, walking: boolean, bob: number)
	if walking ~= body.moving then
		body.moving = walking
		local on, off = if walking then body.walk else body.idle, if walking then body.idle else body.walk
		if off then off:Stop(0.2) end
		if on then on:Play(0.2) end
	end
	local up = body.lift + (if body.hop and walking then math.abs(math.sin(bob)) * 0.6 else 0)
	local tilt = if walking then math.sin(bob) * (body.sway or 0) else 0 -- 뒤뚱뒤뚱 걷기
	body.model:PivotTo(CFrame.lookAt(ground, ground + look) * CFrame.Angles(0, 0, tilt) * CFrame.new(0, up, 0))
end
return Avatars
