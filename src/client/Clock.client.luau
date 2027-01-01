--!strict
-- 게임 속 시각 시계(사용자가 요청). PC는 오른쪽 위 "말랑이 베이커리" 왼쪽, 휴대폰은 그 이름이 숨겨져 가방 버튼 왼쪽입니다.
-- 하늘(DayNight.luau)과 같은 Rules.clock을 써서 해와 달에 늘 맞습니다. 하루의 길이는 MallangiConfig의 DayMinutes + NightMinutes(분)입니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local touch = game:GetService("UserInputService").TouchEnabled
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fonts = require(Shared:WaitForChild("Fonts")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local config = Shared:WaitForChild("MallangiConfig")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local STEP = 10 -- 몇 분 단위로 보여줄지. 1분은 0.5초 만에 지나가 숫자가 정신없이 바뀝니다
local INK, CREAM, NIGHT = Color3.fromRGB(53, 23, 45), Color3.fromRGB(255, 240, 214), Color3.fromRGB(84, 90, 140)
local SUN, MOON = Color3.fromRGB(246, 190, 96), Color3.fromRGB(226, 228, 236)

local function make(class: string, props: { [string]: any }, parent: Instance): any
	local o = Instance.new(class) :: any
	for key, value in props do o[key] = value end
	o.Parent = parent
	return o
end
local function disc(name: string, x: number, y: number, size: number, color: Color3, z: number, parent: Instance): any
	local f = make("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, x, 0.5, y), Size = UDim2.fromOffset(size, size), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z }, parent)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
	return f
end
local H = if touch then 30 else 50
local gui = make("ScreenGui", { Name = "ClockFace", ResetOnSpawn = false, DisplayOrder = 5, Enabled = false }, playerGui)
local box = make("Frame", { Name = "Box", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(if touch then 82 else 128, H), BackgroundColor3 = CREAM, BorderSizePixel = 0 }, gui)
make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, box)
make("UIStroke", { Color = INK, Thickness = if touch then 2 else 4 }, box)
local icon = math.floor(H * 0.52)
local orb = disc("Orb", H * 0.55, 0, icon, SUN, 2, box) -- 낮에는 해, 밤에는 달
local bite = disc("Bite", H * 0.55 + icon * 0.28, -icon * 0.16, math.floor(icon * 0.84), NIGHT, 3, box) -- 바탕색 원으로 가려 초승달을 만듭니다
local words = make("TextLabel", { Name = "Time", Position = UDim2.fromOffset(H * 0.9, 0), Size = UDim2.new(1, -H * 1.05, 1, 0), BackgroundTransparency = 1, FontFace = Fonts.fun, TextSize = if touch then 17 else 27, TextColor3 = INK, Text = "", ZIndex = 2 }, box)

local function place()
	box.Position = if not touch then UDim2.new(1, -268, 0, 14) elseif gui.AbsoluteSize.X < 480 then UDim2.new(1, -98, 0, 141) else UDim2.new(1, -222, 0, 55)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
place()
-- 로딩창, 컷신, 도감에서 만지기, 튜토리얼 중에는 숨깁니다
local function show()
	gui.Enabled = mainGui.Enabled and ((player:GetAttribute("TutorialStep") or 0) :: number) == 0
end
mainGui:GetPropertyChangedSignal("Enabled"):Connect(show)
player:GetAttributeChangedSignal("TutorialStep"):Connect(show)
show()
local function setting(name: string, default: number): number
	local v = config:GetAttribute(name)
	return if type(v) == "number" then v else default
end
while true do
	local clock = Rules.clock(workspace:GetServerTimeNow(), setting("DayMinutes", 6), setting("NightMinutes", 4), setting("ClockLock", -1)) :: number
	local minutes = math.floor(clock * 60 / STEP + 1e-6) * STEP
	local day = clock >= 6 and clock < 18
	words.Text = string.format("%02d:%02d", minutes // 60 % 24, minutes % 60)
	box.BackgroundColor3 = if day then CREAM else NIGHT
	words.TextColor3 = if day then INK else CREAM
	orb.BackgroundColor3, bite.Visible = if day then SUN else MOON, not day
	task.wait(0.25)
end
