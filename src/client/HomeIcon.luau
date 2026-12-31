--!strict
-- 집 모양 아이콘(임시 모양). 그림을 올리지 않고 도형으로 그립니다. 내 마켓 표시와 "집으로" 버튼이 함께 씁니다.
local PINK, CREAM, WHITE, MINT, BROWN = Color3.fromRGB(226, 138, 162), Color3.fromRGB(255, 240, 214), Color3.fromRGB(255, 252, 246), Color3.fromRGB(120, 196, 170), Color3.fromRGB(150, 110, 84)
local function piece(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, turn: number?, round: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	f.BackgroundColor3, f.BorderSizePixel, f.Rotation, f.ZIndex = color, 0, turn or 0, z
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(round, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end
-- parent는 정사각형이어야 모양이 맞습니다
return function(parent: Instance)
	local back = piece(parent, 0.5, 0.5, 1, 1, WHITE, 1, 0, 0.5)
	back.Name = "Back"
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness = PINK, 3
	edge.Parent = back
	piece(parent, 0.67, 0.3, 0.09, 0.2, BROWN, 2) -- 굴뚝
	piece(parent, 0.5, 0.46, 0.33, 0.33, CREAM, 3, 45) -- 지붕 아래 세모 벽
	piece(parent, 0.5, 0.63, 0.46, 0.32, CREAM, 3, 0, 0.12)
	piece(parent, 0.355, 0.38, 0.46, 0.105, PINK, 4, -42, 0.5) -- 지붕 양쪽
	piece(parent, 0.645, 0.38, 0.46, 0.105, PINK, 4, 42, 0.5)
	piece(parent, 0.5, 0.69, 0.15, 0.2, MINT, 5, 0, 0.25) -- 문
end
