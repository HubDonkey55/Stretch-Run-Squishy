--!strict
-- 가판대 재질: 가게마다 StandTier 속성을 보고 모습을 바꾸고, 내 가게에는 "다음 재질로 바꾸기" 버튼을 띄웁니다.
-- 값과 보너스는 Rules.STANDS, 실제 구매는 서버(Shop.upgradeStand)가 정합니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rules")) :: any
local ModelKit = require(script.Parent:WaitForChild("ModelKit")) :: any
local remote = ReplicatedStorage:WaitForChild("MallangiInput") :: RemoteEvent
local player = Players.LocalPlayer
local plots = workspace:WaitForChild("World"):WaitForChild("Plots")

local bodies = Instance.new("Folder")
bodies.Name = "StandBodies"
bodies.Parent = workspace

type Before = { color: Color3, material: Enum.Material, clear: number }
local function isStand(name: string): boolean -- 계산대, 기둥, 진열대 몸통. 윗판과 지붕은 가게 색을 그대로 둡니다
	return name == "ShopCounter" or string.match(name, "^ShopPole%d+$") ~= nil or string.match(name, "^Slot%d+$") ~= nil
end
local function dress(plot: Instance)
	local before: { [BasePart]: Before } = {}
	local function paint(part: Instance)
		if not part:IsA("BasePart") or not isStand(part.Name) or part.Transparency == 1 or part:GetAttribute("Model") then return end
		if not before[part] then before[part] = { color = part.Color, material = part.Material, clear = part.Transparency } end
		local old, stand = before[part], Rules.STANDS[plot:GetAttribute("StandTier") or 1]
		if stand and stand.color then
			part.Color = Color3.fromRGB(stand.color[1], stand.color[2], stand.color[3])
			part.Material = (Enum.Material :: any)[stand.material]
			part.Transparency = math.max(old.clear, stand.clear)
		else
			part.Color, part.Material, part.Transparency = old.color, old.material, old.clear
		end
	end
	-- 가판대 모델의 나무 몸통. 재질마다 새로 만들고(처음 한 번만 잠깐 걸림) 다 되면 바꿔 끼웁니다
	local counter = plot:WaitForChild("ShopCounter") :: BasePart
	local body: MeshPart? = nil
	local wanted = 0
	local function build()
		if not counter:GetAttribute("Model") then return end
		wanted += 1
		local mine = wanted
		local stand = Rules.STANDS[plot:GetAttribute("StandTier") or 1]
		local color = if stand and stand.color then Color3.fromRGB(stand.color[1], stand.color[2], stand.color[3]) else nil
		local made = ModelKit.get("MarketBody", color)
		if mine ~= wanted then -- 만드는 사이에 재질이 또 바뀌었으면 버립니다
			if made then made:Destroy() end
			return
		end
		if not made then
			if not body then counter.Transparency = 0 end -- 모델을 못 만드는 기기에서는 상자라도 보이게
			return
		end
		local data = ModelKit.data("MarketBody")
		made.Name = "MarketBody"
		made.CFrame = counter.CFrame * CFrame.new(0, -counter.Size.Y / 2, 0) * CFrame.new(data.center)
		if color then
			made.Material = (Enum.Material :: any)[stand.material]
			made.Transparency = stand.clear
		end
		made.Parent = bodies
		if body then body:Destroy() end
		body = made
	end
	local function all()
		for _, part in plot:GetChildren() do paint(part) end
		task.spawn(build)
	end
	all()
	plot.ChildAdded:Connect(paint)
	plot:GetAttributeChangedSignal("StandTier"):Connect(all)
end
for _, plot in plots:GetChildren() do dress(plot) end

local prompt = Instance.new("ProximityPrompt")
prompt.Name = "UpgradeStand"
prompt.KeyboardKeyCode = Enum.KeyCode.F -- 말랑이를 들 때의 F(늘리기)와 겹치지 않습니다. 들고 있으면 안내 버튼이 모두 숨습니다
prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
prompt.HoldDuration = 0.6 -- 실수로 사지 않게 꾹 눌러야 합니다
prompt.MaxActivationDistance = 14
prompt.RequiresLineOfSight = false
prompt.UIOffset = Vector2.new(0, 84) -- "상점 열기" 버튼 아래에 나옵니다
prompt.Enabled = false
local function refresh()
	local home: Instance? = nil
	for _, plot in plots:GetChildren() do
		if plot:GetAttribute("Owner") == player.UserId then home = plot end
	end
	local counter = home and home:FindFirstChild("ShopCounter")
	local stand = Rules.STANDS[((player:GetAttribute("StandTier") or 1) :: number) + 1]
	prompt.Enabled = counter ~= nil and stand ~= nil
	if not counter or not stand then return end
	if prompt.Parent ~= counter then prompt.Parent = counter end
	local short = stand.cost - ((player:GetAttribute("Coins") or 0) :: number)
	prompt.ActionText = if short > 0 then Rules.short(short) .. " 코인 모자라요" else "꾹 눌러 바꾸기"
	prompt.ObjectText = string.format("%s 가판대 · %s 코인 · 수입 %s배", stand.name, Rules.short(stand.cost), tostring(stand.bonus))
end
for _, name in { "Coins", "StandTier" } do player:GetAttributeChangedSignal(name):Connect(refresh) end
for _, plot in plots:GetChildren() do plot:GetAttributeChangedSignal("Owner"):Connect(refresh) end
refresh()

local asked = 0 -- 사기를 누른 시각. 저장된 재질을 불러올 때는 소리를 내지 않습니다
prompt.Triggered:Connect(function()
	asked = os.clock()
	remote:FireServer("stand")
end)
player:GetAttributeChangedSignal("StandTier"):Connect(function()
	if os.clock() - asked > 3 then return end
	asked = 0
	local sounds = game:GetService("SoundService"):FindFirstChild("MallangiSounds")
	local sound = sounds and sounds:FindFirstChild("Buy") :: any
	if sound and sound.SoundId ~= "" then sound:Play() end
end)
