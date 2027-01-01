--!strict
-- 문구가 정해진 큰 글씨를 주아, 검은고딕, 도현체 그림으로 보여줍니다(글꼴 파일은 로블록스에 올릴 수 없음).
-- 원래 글씨(TextLabel, TextButton) 위에 그림을 얹고 글씨는 투명하게 합니다. 그림을 못 만드는 기기에서는 원래 글씨가 그대로 보입니다.
local AssetService = game:GetService("AssetService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Data = require(script.Parent:WaitForChild("WordData")) :: any
local Words = {}
local made: { [string]: Content | false } = {}
local making: { [string]: boolean } = {}

local function build(name: string): Content
	local word = Data[name]
	local size = Vector2.new(word.w, word.h)
	local pixels = buffer.create(word.w * word.h * 4)
	local at = 0
	for i = 1, #word.data, 2 do
		local level, count = string.byte(word.data, i) - 65, string.byte(word.data, i + 1) - 41
		local color = 0xFFFFFF + level * 17 * 16777216 -- 흰색. 색은 ImageColor3로 입힙니다
		for _ = 1, count do
			buffer.writeu32(pixels, at, color)
			at += 4
		end
	end
	local image = AssetService:CreateEditableImage({ Size = size }) :: any
	if not image then error("그림을 만들 메모리가 부족합니다") end
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	local content = Content.fromObject(image)
	-- 더 고치지 않을 그림이라 가벼운 형태로 바꿉니다. 안 되면 원래 것을 씁니다
	local ok, result, light = pcall(function() return AssetService:CreateDataModelContentAsync(content) end)
	if ok and result == Enum.CreateContentResult.Success and light then
		content = light
		image:Destroy()
	end
	return content
end
local function get(name: string): Content?
	while making[name] do task.wait() end
	if made[name] == nil then
		making[name] = true
		local ok, result = pcall(build, name)
		if not ok then warn("[글씨] 그림 대신 글꼴로 보여줍니다: " .. tostring(result)) end
		made[name] = if ok then result else false
		making[name] = nil
	end
	return made[name] or nil
end
-- 글씨 테두리(UIStroke)는 글씨가 투명해도 남으므로 함께 켜고 끕니다
local function outline(label: any, on: boolean)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke and stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then stroke.Enabled = on end
end
-- 처음 쓸 때 늦지 않도록 미리 만들어 둡니다
function Words.ready(names: { string })
	task.spawn(function() for _, name in names do get(name) end end)
end
-- label에 name 그림을 얹습니다. nil이면 그림을 치우고 원래 글씨로 돌아갑니다.
-- height: 그림 높이(픽셀), side: "left"나 "center", y: 세로 자리(0~1, 기본 가운데)
function Words.put(label: any, name: string?, height: number, side: string?, y: number?)
	if label:GetAttribute("Word") == name then return end
	label:SetAttribute("Word", name)
	local art = label:FindFirstChild("WordArt")
	if art then art.Visible = false end
	label.TextTransparency = 0
	outline(label, true)
	if not name then return end
	task.spawn(function()
		local content = get(name)
		if not content or label:GetAttribute("Word") ~= name then return end -- 만드는 사이 다른 글씨로 바뀐 경우
		local word = Data[name]
		art = label:FindFirstChild("WordArt")
		if not art then
			art = Instance.new("ImageLabel")
			art.Name, art.BackgroundTransparency, art.Active = "WordArt", 1, false
			local shine = Instance.new("UIGradient") -- 위는 밝고 아래는 살짝 어둡게
			shine.Color, shine.Rotation, shine.Parent = Fonts.SHINE, 90, art
			art.Parent = label
		end
		local left = side == "left"
		art.AnchorPoint = Vector2.new(if left then 0 else 0.5, 0.5)
		art.Position = UDim2.fromScale(if left then 0 else 0.5, y or 0.5)
		art.Size = UDim2.fromOffset(height * word.w / word.h, height)
		art.ImageContent, art.ImageColor3, art.ZIndex, art.Visible = content, label.TextColor3, label.ZIndex + 1, true
		label.TextTransparency = 1
		outline(label, false)
	end)
end
return Words
