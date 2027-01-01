--!strict
-- HUD의 그림(아이콘, 주아 글씨, 무늬)과 움직임. 값과 버튼 동작은 Hud.client.luau가 맡고, 여기서는 보기 좋게만 합니다.
-- 그림은 Images의 데이터로 게임 안에서 그립니다(EditableImage). 로블록스에 올린 이미지는 쓰지 않습니다.
-- Mesh / Image API가 꺼져 있거나 메모리가 부족하면 build_ui.py의 도형과 글씨가 그대로 보입니다.
local AssetService = game:GetService("AssetService")
local TweenService = game:GetService("TweenService")
local gui = script.Parent :: any
local images = script:WaitForChild("Images")
local stats = gui:WaitForChild("Hud"):WaitForChild("Stats")

local made: { [string]: Content } = {}
local function draw(name: string): Content
	if made[name] then return made[name] end
	local data = (require :: any)(images:WaitForChild(name, 5))
	local colors: { number } = {}
	for i = 0, #data.colors // 8 - 1 do -- 색 하나는 RRGGBBAA 여덟 글자
		local at = i * 8
		local function part(k: number): number return tonumber(string.sub(data.colors, at + k, at + k + 1), 16) :: number end
		colors[i] = part(1) + part(3) * 256 + part(5) * 65536 + part(7) * 16777216
	end
	local pixels = buffer.create(data.w * data.h * 4)
	for i = 1, #data.pixels do buffer.writeu32(pixels, (i - 1) * 4, colors[string.byte(data.pixels, i) - 35]) end
	local size = Vector2.new(data.w, data.h)
	local image = AssetService:CreateEditableImage({ Size = size }) :: any
	if not image then error("그림을 만들 메모리가 부족합니다") end
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	local content = Content.fromObject(image)
	-- 더 고치지 않을 그림이라 가벼운 형태로 바꿉니다. 안 되면 원래 것을 씁니다.
	local ok, result, light = pcall(function() return AssetService:CreateDataModelContentAsync(content) end)
	if ok and result == Enum.CreateContentResult.Success and light then
		content = light
		image:Destroy()
	end
	made[name] = content
	return content
end

-- 그림 자리를 채우고, 대신할 도형을 숨깁니다
local function fillArt()
	for _, label in gui:GetDescendants() do
		local name = label:GetAttribute("Art")
		if type(name) ~= "string" then continue end
		label.ImageContent = draw(name)
		label.Visible = true
		local old = label.Parent:FindFirstChild(label:GetAttribute("Replaces") or "")
		if old then old.Visible = false end
	end
	local speed, number = stats:WaitForChild("Speed"), stats:WaitForChild("SpeedNumber")
	local function copy() number.Text = (string.gsub(speed.Text, "^속도 ", "")) end -- "46 스터드/초"처럼 단위까지
	speed:GetPropertyChangedSignal("Text"):Connect(copy)
	copy()
end
task.spawn(function()
	local ok, why = pcall(fillArt)
	if not ok then warn("[HUD] 그림 대신 도형으로 보여줍니다: " .. tostring(why)) end
end)

-- 값이 오르면 통 튀어 오릅니다
local function popper(item: any, size: number): () -> ()
	-- 휴대폰에서 이미 크기를 바꿔 둔 그림(PhoneScale)이면 그 크기를 기준으로 튀어나옵니다
	local base = (if game:GetService("UserInputService").TouchEnabled then item:GetAttribute("PhoneScale") or 1 else 1) :: number
	local scale = item:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Scale = base
	scale.Parent = item
	return function()
		scale.Scale = base * size
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
	end
end
local player = game:GetService("Players").LocalPlayer
local fill = stats:WaitForChild("LevelFill")
local popCoins, popFace, popLevel = popper(stats:WaitForChild("CoinArt"), 1.18), popper(fill:WaitForChild("FaceArt"), 1.45), popper(stats:WaitForChild("LevelText"), 1.2)
local lastCoins = (player:GetAttribute("Coins") or 0) :: number
player:GetAttributeChangedSignal("Coins"):Connect(function()
	local now = (player:GetAttribute("Coins") or 0) :: number
	-- 초당 수입으로 조금씩 오를 때는 가만히 두고, 배달처럼 크게 벌 때만 튑니다
	if now - lastCoins > ((player:GetAttribute("Income") or 0) :: number) * 2 then popCoins() end
	lastCoins = now
end)
player:GetAttributeChangedSignal("SpeedLevel"):Connect(function()
	popFace()
	popLevel()
end)

-- 버튼은 누르면 쏙 내려갑니다
for _, name in { "ShopButton", "IndexButton" } do
	local button = gui.Hud:WaitForChild(name) :: any
	local home: UDim2? = nil
	local function move(down: boolean)
		if down and not home then home = button.Position end
		if not home then return end
		local goal = if down then home + UDim2.fromOffset(0, 4) else home
		TweenService:Create(button, TweenInfo.new(0.08), { Position = goal }):Play()
		if not down then
			local at = home
			home = nil
			task.delay(0.1, function() if not home then button.Position = at end end)
		end
	end
	button.MouseButton1Down:Connect(function() move(true) end)
	button.MouseButton1Up:Connect(function() move(false) end)
	button.MouseLeave:Connect(function() move(false) end)
end
