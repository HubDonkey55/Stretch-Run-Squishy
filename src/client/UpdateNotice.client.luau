--!strict
-- "새 버전이 나왔어요" 알림(임시 모양). 옛 버전 서버에 있을 때만 뜹니다(server/Update.luau). 닫으면 그 버전은 다시 띄우지 않습니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mainGui = playerGui:WaitForChild("MallangiUI") :: any
local items = ReplicatedStorage:WaitForChild("Items")
local touch = UserInputService.TouchEnabled
local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
local INK, WHITE, MINT = Color3.fromRGB(53, 23, 45), Color3.fromRGB(255, 252, 246), Color3.fromRGB(120, 196, 170)
local gui = make("ScreenGui", { Name = "UpdateNotice", ResetOnSpawn = false, DisplayOrder = 12, Enabled = false })
-- 휴대폰은 위쪽이 버튼으로 차 있어 그 아래 가운데에 둡니다
local box = make("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if touch then 96 else 116), Size = UDim2.new(0.94, 0, 0, if touch then 46 else 58), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, gui)
make("UISizeConstraint", { MaxSize = Vector2.new(if touch then 340 else 460, 80) }, box)
make("UICorner", { CornerRadius = UDim.new(0, 16) }, box)
make("UIStroke", { Color = MINT, Thickness = 3 }, box)
make("TextLabel", { Name = "Words", Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -58, 1, 0), BackgroundTransparency = 1, FontFace = Fonts.title, TextSize = if touch then 13 else 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = INK, Text = "새 버전이 나왔어요!\n나갔다가 다시 들어오면 볼 수 있어요" }, box)
local close = make("TextButton", { Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = MINT, BorderSizePixel = 0, FontFace = Fonts.fun, TextSize = 16, TextColor3 = WHITE, Text = "X" }, box)
make("UICorner", { CornerRadius = UDim.new(0, 10) }, close)
local closed = 0
local function carrying(): boolean -- 쫓기는 동안 화면을 가리지 않습니다
	for _, f in items:GetChildren() do
		local phase = f:GetAttribute("Phase")
		if (phase == "held" or phase == "waiting") and (f:GetAttribute("A") == player.UserId or f:GetAttribute("B") == player.UserId) then return true end
	end
	return false
end
local function show()
	local version = ReplicatedStorage:GetAttribute("NewVersion")
	gui.Enabled = type(version) == "number" and version > closed and mainGui.Enabled and not carrying()
end
close.Activated:Connect(function()
	closed = (ReplicatedStorage:GetAttribute("NewVersion") or 0) :: number
	show()
end)
ReplicatedStorage:GetAttributeChangedSignal("NewVersion"):Connect(show)
mainGui:GetPropertyChangedSignal("Enabled"):Connect(show)
gui.Parent = playerGui
while true do
	show()
	task.wait(1)
end
