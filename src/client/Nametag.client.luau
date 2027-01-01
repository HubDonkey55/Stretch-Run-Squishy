--!strict
-- 머리 위 이름표(임시 모양): 칭호 / 닉네임 / 환생과 레벨. 로블록스 기본 이름표 대신 보여줍니다.
-- 칭호는 서버가 Rank 속성으로 정합니다. 환생은 한 번 이상 했을 때만 나옵니다. 채팅창 칭호는 ChatTag.client.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Fonts = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Fonts")) :: any
local Ranks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ranks")) :: any
local INK, WHITE, MINT = Color3.fromRGB(53, 23, 45), Color3.fromRGB(255, 252, 246), Color3.fromRGB(196, 232, 212)

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local item = Instance.new(class) :: any
	for key, value in props do item[key] = value end
	if parent then item.Parent = parent end
	return item
end
local linksOf: { [Player]: { RBXScriptConnection } } = {}
local function unlink(player: Player)
	for _, link in linksOf[player] or {} do link:Disconnect() end
	linksOf[player] = nil
end
local function attach(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10) :: BasePart?
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not head or not humanoid or player.Character ~= character then return end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- 기본 이름표와 두 번 나오지 않게
	local old = head:FindFirstChild("Nametag")
	if old then old:Destroy() end
	local gui = make("BillboardGui", { Name = "Nametag", Adornee = head, Size = UDim2.fromScale(7, 2.5), StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0), MaxDistance = 110, LightInfluence = 0, ResetOnSpawn = false })
	local function line(name: string, y: number, height: number, color: Color3): any
		local text = make("TextLabel", { Name = name, Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, height), BackgroundTransparency = 1, FontFace = Fonts.title, TextScaled = true, TextColor3 = color, Text = "" }, gui)
		make("UIStroke", { Color = INK, Thickness = 2 }, text)
		return text
	end
	local rankText, nameText, levelText = line("Rank", 0, 0.36, WHITE), line("Name", 0.36, 0.36, WHITE), line("Level", 0.73, 0.27, MINT)
	nameText.Text = player.DisplayName
	rankText.FontFace, levelText.RichText = Fonts.rank, true
	local shown: any = nil
	local function dress(rank: any) -- 칭호가 바뀔 때만 다시 칠합니다
		shown = rank
		rankText.Visible = rank ~= nil
		nameText.TextColor3 = if rank then rank.name else WHITE
		local old = rankText:FindFirstChildOfClass("UIGradient")
		if old then old:Destroy() end
		if not rank then return end
		rankText.Text = rank.text
		local gradient = make("UIGradient", { Rotation = 20, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rank.deep), ColorSequenceKeypoint.new(0.42, rank.deep), ColorSequenceKeypoint.new(0.5, rank.light), ColorSequenceKeypoint.new(0.58, rank.deep), ColorSequenceKeypoint.new(1, rank.deep) }) }, rankText)
		if rank.shine then -- 은은하게 빛이 지나갑니다
			gradient.Offset = Vector2.new(-0.7, 0)
			TweenService:Create(gradient, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 1.6), { Offset = Vector2.new(0.7, 0) }):Play()
		end
	end
	dress(nil)
	unlink(player) -- 다시 태어나면 앞의 이름표는 더 갱신하지 않습니다
	local links: { RBXScriptConnection } = {}
	linksOf[player] = links
	local function refresh()
		local rank = Ranks[player:GetAttribute("Rank") or ""]
		if rank ~= shown then dress(rank) end
		local rebirth = (player:GetAttribute("Rebirth") or 0) :: number
		local level = "Lv." .. ((player:GetAttribute("SpeedLevel") or 0) :: number)
		levelText.Text = Fonts.mix(if rebirth > 0 then string.format("환생 %d · %s", rebirth, level) else level, "stat")
	end
	for _, name in { "Rank", "Rebirth", "SpeedLevel" } do table.insert(links, player:GetAttributeChangedSignal(name):Connect(refresh)) end
	refresh()
	gui.Parent = head
end
local function watch(player: Player)
	player.CharacterAdded:Connect(function(character: Model) attach(player, character) end)
	if player.Character then attach(player, player.Character) end
end
for _, player in Players:GetPlayers() do task.spawn(watch, player) end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(unlink)
