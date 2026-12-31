--!strict
-- 로딩창. 모델이 만들어지는 동안 화면에 뿌려진 말랑이를 누르고 늘리며 기다립니다.
-- ReplicatedFirst에 있어 가장 먼저 실행되므로 다른 스크립트를 불러 쓰지 않습니다.
-- 진행률은 Models.client.luau가 플레이어의 LoadDone, LoadTotal, LoadReady 속성에 적습니다(내 화면에서만 보이는 값).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

local MIN_SHOW, SKIP_AFTER, GIVE_UP = 3, 8, 90 -- 최소로 보여주는 시간, "바로 시작"이 나오는 시간, 저절로 넘어가는 시간(초)
local COUNT = 9
local INK, CREAM, CHOCO = Color3.fromRGB(53, 23, 45), Color3.fromRGB(250, 241, 230), Color3.fromRGB(92, 66, 58)
local PINK, WHITE = Color3.fromRGB(228, 165, 185), Color3.fromRGB(255, 252, 246)
local TIPS = {
	"둘이 양끝을 잡고 늘리면 더 빨라져요!",
	"너무 많이 늘리면 놓쳐요. 살살 당겨 보세요.",
	"몬스터에게 닿으면 바로 쓰러져요. 조심!",
	"가져온 말랑이는 가게에서 코인을 벌어 줘요.",
	"같은 말랑이를 또 가져오면 별이 올라가요.",
	"상자 색을 보면 말랑이 등급을 알 수 있어요.",
	"혼자여도 괜찮아요. 친구가 반대쪽을 잡아 줘요.",
}
-- 몸 색, 볼 색, 장식
local LOOKS: { { any } } = {
	{ Color3.fromRGB(236, 176, 194), Color3.fromRGB(214, 134, 158), "cherry" },
	{ Color3.fromRGB(250, 238, 214), Color3.fromRGB(236, 182, 170), "cat" },
	{ Color3.fromRGB(176, 214, 192), Color3.fromRGB(226, 164, 164), "leaf" },
	{ Color3.fromRGB(228, 192, 146), Color3.fromRGB(216, 142, 122), "bread" },
	{ Color3.fromRGB(190, 206, 234), Color3.fromRGB(224, 164, 186), "bunny" },
	{ Color3.fromRGB(206, 188, 230), Color3.fromRGB(224, 156, 188), "none" },
	{ Color3.fromRGB(246, 222, 158), Color3.fromRGB(232, 164, 132), "leaf" },
	{ Color3.fromRGB(255, 250, 244), Color3.fromRGB(238, 178, 186), "bunny" },
	{ Color3.fromRGB(198, 160, 134), Color3.fromRGB(214, 134, 130), "cat" },
}

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
-- 둥근 조각. 크기는 매 순간 정하므로 여기서는 색과 층만 정합니다.
local function blob(parent: Instance, color: Color3, z: number, outline: number?): Frame
	local f = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z }, parent)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
	if outline then make("UIStroke", { Color = INK, Thickness = outline, Transparency = 0.15 }, f) end
	return f
end
local function text(parent: Instance, words: string, z: number, color: Color3, props: { [string]: any }): any
	local label = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = color, Text = words, ZIndex = z }, parent)
	for key, value in props do label[key] = value end
	return label
end

ReplicatedFirst:RemoveDefaultLoadingScreen()
local gui = make("ScreenGui", { Name = "LoadingScreen", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 1000, ZIndexBehavior = Enum.ZIndexBehavior.Global })
local root = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = CREAM, BorderSizePixel = 0, Active = true }, gui)
for _, dot in { { 0.08, 0.2, 0.34 }, { 0.92, 0.12, 0.42 }, { 0.3, 0.55, 0.26 }, { 0.74, 0.62, 0.36 }, { 0.5, 0.06, 0.2 } } do -- 연한 동그라미 무늬
	local d = blob(root, PINK, 1)
	d.Position, d.Size, d.SizeConstraint, d.BackgroundTransparency = UDim2.fromScale(dot[1], dot[2]), UDim2.fromScale(dot[3], dot[3]), Enum.SizeConstraint.RelativeYY, 0.82
end
local FLOOR = 0.8 -- 바닥 높이(화면 비율)
make("Frame", { Position = UDim2.fromScale(0, FLOOR), Size = UDim2.fromScale(1, 1 - FLOOR), BackgroundColor3 = PINK, BorderSizePixel = 0, ZIndex = 2 }, root)
make("Frame", { Position = UDim2.fromScale(0, FLOOR), Size = UDim2.fromScale(1, 0.012), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 }, root)
text(root, "Stretch Run Squishy", 60, INK, { Position = UDim2.fromScale(0.5, 0.13), Size = UDim2.fromScale(0.8, 0.12), Font = Enum.Font.FredokaOne })
text(root, "말랑이를 눌러 보고 쭈욱 늘려 보세요", 60, CHOCO, { Position = UDim2.fromScale(0.5, 0.225), Size = UDim2.fromScale(0.8, 0.045) })
local bar = blob(root, WHITE, 60, 3)
bar.Position, bar.Size = UDim2.fromScale(0.5, 0.875), UDim2.fromScale(0.56, 0.042)
local fill = blob(bar, Color3.fromRGB(206, 122, 150), 61)
fill.AnchorPoint = Vector2.new(0, 0.5)
fill.Position, fill.Size = UDim2.fromScale(0, 0.5), UDim2.fromScale(0, 1)
local percent = text(bar, "0%", 62, INK, { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.74) })
local tip = text(root, TIPS[1], 60, INK, { Position = UDim2.fromScale(0.5, 0.943), Size = UDim2.fromScale(0.86, 0.036) })
local skip = make("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(0.98, 0.875), Size = UDim2.fromScale(0.17, 0.062), BackgroundColor3 = CHOCO, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = WHITE, Text = "바로 시작", Visible = false, ZIndex = 70 }, root)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, skip)
make("UIPadding", { PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0), PaddingLeft = UDim.new(0.08, 0), PaddingRight = UDim.new(0.08, 0) }, skip)
gui.Parent = player:WaitForChild("PlayerGui")

-- ── 말랑이 ─────────────────────────────────────────────────────────
-- 위치와 속도는 화면 높이를 1로 본 값이라 창 크기가 바뀌어도 그대로 맞습니다.
-- e는 늘어난 정도(0 = 동그라미, 양수 = 늘어남, 음수 = 납작), axis는 늘어나는 방향입니다.
type Squish = { x: number, y: number, vx: number, vy: number, r: number, e: number, ev: number, ax: number, ay: number, blink: number,
	body: Frame, shine: Frame, eyes: { Frame }, cheeks: { Frame }, mouth: Frame, extras: { { any } } }
type Hold = { q: Squish, x: number, y: number, dx: number, dy: number, moved: boolean }
local LONGEST = 2.4 -- 가장 길게 늘어나는 정도. 더 당기면 끌려옵니다.
local GRAVITY = 2.6
local squishes: { Squish } = {}
local holds: { [any]: Hold } = {} -- 손가락마다 하나씩(마우스는 "mouse")
local random = Random.new()
local function screen(): (number, number)
	local size = root.AbsoluteSize
	return math.max(size.X, 1), math.max(size.Y, 1)
end
for i = 1, COUNT do
	local look = LOOKS[(i - 1) % #LOOKS + 1]
	local z = 4 + i * 5
	local extras: { { any } } = {}
	-- 장식: 조각, 가로 자리, 세로 자리(몸 위쪽 끝에서), 너비, 높이, 기울기. 모두 반지름에 대한 비율
	local function extra(color: Color3, layer: number, x: number, y: number, w: number, h: number, turn: number)
		local f = blob(root, color, z + layer, if layer < 1 then 2 else nil)
		f.Rotation = turn
		table.insert(extras, { f, x, y, w, h })
	end
	local kind = look[3]
	if kind == "cat" then
		extra(look[1], 0, -0.5, 0.12, 0.5, 0.72, -28); extra(look[1], 0, 0.5, 0.12, 0.5, 0.72, 28)
	elseif kind == "bunny" then
		extra(look[1], 0, -0.36, -0.42, 0.38, 1.25, -10); extra(look[1], 0, 0.36, -0.42, 0.38, 1.25, 10)
	elseif kind == "leaf" then
		extra(Color3.fromRGB(132, 168, 118), 0, -0.24, -0.1, 0.26, 0.6, -42); extra(Color3.fromRGB(150, 186, 132), 0, 0.24, -0.1, 0.26, 0.6, 42)
	elseif kind == "cherry" then
		extra(Color3.fromRGB(196, 84, 96), 0, 0, -0.12, 0.52, 0.52, 0)
	elseif kind == "bread" then
		for k = -1, 1 do extra(Color3.fromRGB(250, 232, 200), 3, k * 0.36, 0.3, 0.13, 0.36, 24) end
	end
	local q: Squish = {
		x = 0.2 + i * 0.16, y = -0.15 - i * 0.16, vx = random:NextNumber(-0.25, 0.25), vy = 0, r = random:NextNumber(0.062, 0.09),
		e = 0, ev = 0, ax = 0, ay = 1, blink = random:NextNumber(1, 4), extras = extras,
		body = blob(root, look[1], z + 1, 3), shine = blob(root, WHITE, z + 2),
		eyes = { blob(root, INK, z + 4), blob(root, INK, z + 4) }, cheeks = { blob(root, look[2], z + 3), blob(root, look[2], z + 3) }, mouth = blob(root, INK, z + 4),
	}
	q.shine.BackgroundTransparency = 0.35
	table.insert(squishes, q)
end
local function spread() -- 화면 너비에 맞춰 고르게 뿌립니다
	local w, h = screen()
	local fit = math.clamp(math.sqrt(w / h / 1.2), 0.72, 1) -- 세로로 긴 화면에서는 조금 작게
	for i, q in squishes do
		q.x = w / h * (i - 0.5) / COUNT
		q.r *= fit
	end
end
spread()

local function length(q: Squish): number return q.r * 2 * (1 + q.e) end
local function thick(q: Squish): number return q.r * 2 / (1 + q.e) ^ 0.55 end
-- 중심에서 옆과 위로 얼마나 차지하는지
local function reach(q: Squish): (number, number)
	local l, t = length(q) / 2, thick(q) / 2
	local core = math.max(0, l - t)
	local round = math.min(l, t)
	if l < t then -- 납작할 때는 늘어나는 방향의 옆으로 퍼집니다
		return l * math.abs(q.ax) + t * math.abs(q.ay), l * math.abs(q.ay) + t * math.abs(q.ax)
	end
	return core * math.abs(q.ax) + round, core * math.abs(q.ay) + round
end
local function squash(q: Squish, ax: number, ay: number, power: number) -- 부딪힌 방향으로 납작해집니다
	if math.abs(q.e) > 0.5 then return end
	q.ax, q.ay = ax, ay
	q.ev -= power
end
local function place(f: GuiObject, x: number, y: number, w: number, h: number)
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(math.max(1, w), math.max(1, h))
end
local function draw(q: Squish, h: number)
	local x, y, r = q.x * h, q.y * h, q.r * h
	-- 몸 한가운데에서 잰 가로와 세로 두께(반). 비스듬히 늘어나도 귀와 얼굴이 몸에 붙어 있게 합니다
	local side, up = reach(q)
	side = math.min(side, thick(q) / 2 / math.max(math.abs(q.ay), 0.01)) * h
	up = math.min(up, thick(q) / 2 / math.max(math.abs(q.ax), 0.01)) * h
	place(q.body, x, y, length(q) * h, thick(q) * h)
	q.body.Rotation = math.deg(math.atan2(q.ay, q.ax))
	-- 얼굴은 돌지 않고, 몸이 얇아지면 함께 작아집니다
	local s = r * math.clamp(math.min(up, side) / r, 0.5, 1.1)
	local open = if q.blink < 0.12 then 0.15 elseif q.e > 0.9 then 1.35 else 1
	for i, left in { -1, 1 } do
		place(q.eyes[i], x + left * s * 0.36, y - s * 0.06, s * 0.17, s * 0.25 * open)
		place(q.cheeks[i], x + left * s * 0.62, y + s * 0.2, s * 0.26, s * 0.15)
	end
	if q.e > 0.9 then place(q.mouth, x, y + s * 0.26, s * 0.2, s * 0.24) else place(q.mouth, x, y + s * 0.2, s * 0.2, s * 0.08) end
	place(q.shine, x - s * 0.42, y - up + s * 0.36, s * 0.34, s * 0.17)
	for _, e in q.extras do place(e[1], x + e[2] * math.min(r, side), y - up + e[3] * r, e[4] * r, e[5] * r) end
end

local leaving = false
local function step(dt: number, wide: number)
	for _, q in squishes do
		local held: Hold? = nil
		for _, hold in holds do if hold.q == q then held = hold end end
		q.blink -= dt
		if q.blink < 0 then q.blink = random:NextNumber(1.5, 5) end
		if held then
			-- 잡은 쪽은 손을 따라가고 반대쪽 끝은 제자리에 붙어 있어 쭈욱 늘어납니다
			local dx, dy = held.x - held.dx, held.y - held.dy
			local far = math.sqrt(dx * dx + dy * dy)
			local want = far / (q.r * 2)
			if far > 0.004 then q.ax, q.ay = dx / far, dy / far end
			if want > LONGEST then -- 끝까지 늘어나면 뒤쪽도 끌려옵니다
				local pull = far - LONGEST * q.r * 2
				held.dx += q.ax * pull
				held.dy += q.ay * pull
				want = LONGEST
			end
			q.ev = 0
			q.e += ((if held.moved then want else -0.28) - q.e) * math.min(1, dt * 24)
			q.x, q.y = held.dx + q.ax * q.e * q.r, held.dy + q.ay * q.e * q.r
			q.vx, q.vy = 0, 0
		else
			q.ev += (-190 * q.e - 7 * q.ev) * dt
			q.e = math.clamp(q.e + q.ev * dt, -0.45, LONGEST)
			q.vy += (if leaving then -5 else GRAVITY) * dt
			q.vx *= 1 - dt * 0.6
			q.x += q.vx * dt
			q.y += q.vy * dt
		end
		local side, up = reach(q)
		if q.x < side then
			if q.vx < -0.2 then squash(q, 1, 0, -q.vx * 3) end
			q.x, q.vx = side, math.abs(q.vx) * 0.6
		elseif q.x > wide - side then
			if q.vx > 0.2 then squash(q, 1, 0, q.vx * 3) end
			q.x, q.vx = wide - side, -math.abs(q.vx) * 0.6
		end
		if q.y > FLOOR - up and not leaving then
			if q.vy > 0.25 then squash(q, 0, 1, q.vy * 5) end
			q.y, q.vy = FLOOR - up, if q.vy > 0.25 then -q.vy * 0.55 else 0
			q.vx *= math.max(0, 1 - dt * 3)
		end
	end
	for i = 1, #squishes do -- 서로 밀어내기
		for j = i + 1, #squishes do
			local a, b = squishes[i], squishes[j]
			local dx, dy = b.x - a.x, b.y - a.y
			local gap = a.r + b.r
			local d = math.sqrt(dx * dx + dy * dy)
			if d < gap and d > 0.0001 and a.y > 0 and b.y > 0 then
				local nx, ny = dx / d, dy / d
				local push = (gap - d) / 2
				a.x -= nx * push; a.y -= ny * push
				b.x += nx * push; b.y += ny * push
				local hit = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny
				if hit < 0 then
					local power = hit * (if hit < -0.5 then 0.75 else 0.5) -- 살살 닿을 때는 튀지 않고 그대로 얹힙니다
					a.vx += nx * power; a.vy += ny * power
					b.vx -= nx * power; b.vy -= ny * power
					-- 맞닿아 있으면 옆으로 미끄러지는 속도를 줄여 금방 멈춥니다
					local slide = ((b.vx - a.vx) * -ny + (b.vy - a.vy) * nx) * math.min(0.5, dt * 6)
					a.vx += -ny * slide; a.vy += nx * slide
					b.vx -= -ny * slide; b.vy -= nx * slide
					if hit < -0.5 then squash(a, nx, ny, -hit * 2.5); squash(b, nx, ny, -hit * 2.5) end
				end
			end
		end
	end
end

-- ── 누르기와 끌기 ─────────────────────────────────────────────────
local function point(input: InputObject): (number, number)
	local _, h = screen()
	local inset = GuiService:GetGuiInset() -- 화면 위쪽 막대만큼 어긋난 값을 맞춥니다
	return (input.Position.X + inset.X) / h, (input.Position.Y + inset.Y) / h
end
local links: { RBXScriptConnection } = {}
table.insert(links, root.InputBegan:Connect(function(input: InputObject)
	local touch = input.UserInputType == Enum.UserInputType.Touch
	if leaving or not (touch or input.UserInputType == Enum.UserInputType.MouseButton1) then return end
	local x, y = point(input)
	local best: Squish?, near = nil, math.huge
	for _, q in squishes do
		local d = math.sqrt((q.x - x) ^ 2 + (q.y - y) ^ 2)
		if d < q.r * 1.35 and d < near then best, near = q, d end
	end
	if not best then return end
	for _, hold in holds do if hold.q == best then return end end
	holds[if touch then input else "mouse"] = { q = best, x = best.x, y = best.y, dx = best.x, dy = best.y, moved = false }
	best.ax, best.ay = 0, 1
end))
table.insert(links, UserInputService.InputChanged:Connect(function(input: InputObject)
	local hold = holds[if input.UserInputType == Enum.UserInputType.Touch then input else "mouse"]
	if not hold or (input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
	hold.x, hold.y = point(input)
	if math.sqrt((hold.x - hold.dx) ^ 2 + (hold.y - hold.dy) ^ 2) > hold.q.r * 0.35 then hold.moved = true end
end))
table.insert(links, UserInputService.InputEnded:Connect(function(input: InputObject)
	local key: any = if input.UserInputType == Enum.UserInputType.Touch then input else "mouse"
	if key == "mouse" and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	local hold = holds[key]
	if not hold then return end
	holds[key] = nil
	local q = hold.q
	if hold.moved then -- 늘어난 만큼 당긴 쪽으로 튕겨 나갑니다
		q.vx, q.vy = q.ax * q.e * 1.1, q.ay * q.e * 1.1
	else -- 톡 누르면 폴짝 뜁니다
		q.vy, q.vx, q.ev = -1.05, random:NextNumber(-0.35, 0.35), 9
		for _, near in squishes do -- 주변 말랑이도 덩달아 튑니다. 밑에 깔린 말랑이도 뛸 수 있습니다
			local dx, dy = near.x - q.x, near.y - q.y
			if near ~= q and math.sqrt(dx * dx + dy * dy) < (near.r + q.r) * 1.25 then
				near.vx += (if dx < 0 then -0.45 else 0.45)
				near.vy = math.min(near.vy, if dy < 0 then -1.25 else -0.6)
			end
		end
	end
end))
-- 로딩 중에는 뒤에서 캐릭터가 걸어 다니지 않게 합니다
ContextActionService:BindActionAtPriority("LoadingFreeze", function() return Enum.ContextActionResult.Sink end, false, 3000,
	Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward, Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump)

-- ── 진행 ───────────────────────────────────────────────────────────
local started = os.clock()
local skipped = false
table.insert(links, skip.Activated:Connect(function() skipped = true end))
local function progress(): number
	if player:GetAttribute("LoadReady") then return 1 end
	local total = (player:GetAttribute("LoadTotal") or 0) :: number
	local done = (player:GetAttribute("LoadDone") or 0) :: number
	return (if game:IsLoaded() then 0.08 else 0.03) + (if total > 0 then 0.9 * done / total else 0)
end
local shown, spare, tipAt, tipIndex = 0, 0, 0, 1
local function finish()
	leaving = true
	holds = {}
	for _, q in squishes do q.vy, q.vx, q.ev = random:NextNumber(-2.2, -1.5), random:NextNumber(-0.3, 0.3), 6 end
	ContextActionService:UnbindAction("LoadingFreeze")
	task.wait(0.55)
	local slide = TweenService:Create(root, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0, -1.05) })
	slide:Play()
	slide.Completed:Wait()
	for _, link in links do link:Disconnect() end
	gui:Destroy()
end
table.insert(links, RunService.RenderStepped:Connect(function(dt: number)
	local w, h = screen()
	spare = math.min(spare + dt, 0.1) -- 화면이 잠깐 멈췄다 풀려도 말랑이가 튀지 않게
	while spare >= 1 / 90 do
		spare -= 1 / 90
		step(1 / 90, w / h)
	end
	for _, q in squishes do draw(q, h) end
	if leaving then return end
	local age = os.clock() - started
	local goal = progress()
	shown = math.max(shown, shown + (goal - shown) * math.min(1, dt * 5))
	if goal >= 1 and shown > 0.985 then shown = 1 end
	fill.Size = UDim2.fromScale(math.max(shown, 0.03), 1)
	percent.Text = math.floor(shown * 100) .. "%"
	if age - tipAt > 4 then
		tipAt, tipIndex = age, tipIndex % #TIPS + 1
		tip.Text = TIPS[tipIndex]
	end
	if age > SKIP_AFTER then skip.Visible = true end
	if (shown >= 1 and age > MIN_SHOW) or skipped or age > GIVE_UP then task.spawn(finish) end
end))
