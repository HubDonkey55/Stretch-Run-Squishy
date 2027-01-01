--!strict
-- 시작점: 월드의 둥지·몬스터·문을 읽어 시스템을 연결합니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Carry = require(script.Parent:WaitForChild("Carry")) :: any
local Monsters = require(script.Parent:WaitForChild("Monsters")) :: any
local Shop = require(script.Parent:WaitForChild("Shop")) :: any
local Save = require(script.Parent:WaitForChild("Save")) :: any
local Tutorial = require(script.Parent:WaitForChild("Tutorial")) :: any
local Goals = require(script.Parent:WaitForChild("Goals")) :: any
local News = require(script.Parent:WaitForChild("News")) :: any
local Daily = require(script.Parent:WaitForChild("Daily")) :: any
local Night = require(script.Parent:WaitForChild("Night")) :: any
local Obby = require(script.Parent:WaitForChild("Obby")) :: any
local Course = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Course")) :: any
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Catalog")) :: any
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rules")) :: any
local Update = require(script.Parent:WaitForChild("Update")) :: any
Update.start()
local config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MallangiConfig")
local world = workspace:WaitForChild("World")
Players.RespawnTime = 3

local remote = Instance.new("RemoteEvent")
remote.Name = "MallangiInput"
local notice = Instance.new("RemoteEvent")
notice.Name = "MallangiNotice"
notice.Parent = ReplicatedStorage

Carry.speedOf = function(userId: number): number
	local player = Players:GetPlayerByUserId(userId)
	return if player then Obby.speed(userId, Shop.speed(player)) * Tutorial.speed(userId) else 16
end
-- 저장할 값: 가게, 오늘의 목표, 본 소식
local function snapshot(player: Player): any
	local data = Shop.snapshot(player)
	if data then data.goals, data.news, data.daily = Goals.snapshot(player), News.snapshot(player), Daily.snapshot(player) end
	return data
end
Carry.onDelivered = function(humans: { number }, kind: any, how: any)
	local names = {}
	for _, id in humans do
		local player = Players:GetPlayerByUserId(id)
		if player then
			table.insert(names, player.DisplayName)
			local stars, reward, first = Shop.collect(player, kind, #humans > 1)
			notice:FireClient(player, kind.id, stars, reward, #humans > 1, first)
			Tutorial.delivered(id)
			if not how.lesson then Goals.delivered(player, how) end
		end
	end
	if how.moon then Night.delivered(names) end
end
Carry.onLessonGrab = Tutorial.grabbed
-- 장애물 코스 결승: 그 구역의 말랑이 하나. 밤에는 처음 들어온 사람이 달빛 박스를 받습니다
local lastFinish: { player: Player, time: number, coins: number }? = nil
Obby.onFinish = function(player: Player, run: any)
	local moon = Night.claim()
	local kind = if moon then Catalog.pickMoon(run.zone, math.random(), math.random()) else Catalog.pick(run.zone, math.random(), 1)
	local before = lastFinish
	local together = before ~= nil and before.player ~= player and before.player.Parent ~= nil and os.clock() - before.time < Course.TOGETHER
	local stars, reward, first = Shop.collect(player, kind, together)
	notice:FireClient(player, kind.id, stars, reward, together, first)
	if together and before then -- 먼저 들어온 친구도 함께한 보너스를 받습니다
		Shop.grant(before.player, before.coins)
		before.player:SetAttribute("ObbyBonus", before.coins)
	end
	lastFinish = if together then nil else { player = player, time = os.clock(), coins = Rules.reward(kind.income, false) }
	local lesson = Carry.lesson[player.UserId] ~= nil
	Tutorial.delivered(player.UserId)
	if not lesson then Goals.delivered(player, { together = together, clean = run.falls == 0, seconds = run.seconds, rarity = kind.rarity, course = true }) end
	if moon then Night.delivered({ player.DisplayName }) end
end
local function saveNow(player: Player) -- 튜토리얼이나 목표를 끝낸 것은 바로 저장합니다
	local data = snapshot(player)
	if data and Save.active(player.UserId) then task.spawn(Save.write, player.UserId, data) end
end
Tutorial.onSaved, Goals.onSaved = saveNow, saveNow
Daily.onGift = function(player: Player, kind: any, stars: number, coins: number, first: boolean) notice:FireClient(player, kind.id, stars, coins, false, first) end
-- 둥지·몬스터 집은 정확한 이름으로만 찾습니다.
-- 접두사로 찾으면 DenMat/DenRoof/NestRim 같은 장식까지 몬스터·둥지로 세어져
-- 종류 번호(variant)가 밀리고 경비견 같은 3번 몬스터가 화면에 안 나옵니다.
local NESTS = { Nest1 = true, Nest2 = true, Nest3 = true }
local DENS = { Den = 1, Den2 = 2, Den3 = 3 } -- 이름 -> Catalog.monstersByZone[zone] 번호
for zone = 1, 4 do
	local area = world:WaitForChild("Zone" .. zone)
	if Obby.add(zone, area) and zone == 1 then Tutorial.course, Night.course = true, true end
	for _, part in area:GetChildren() do
		if part:IsA("BasePart") then
			if NESTS[part.Name] then Carry.addNest(part, zone) end
			local variant = DENS[part.Name]
			if variant then Monsters.add(part, zone, variant) end
		end
	end
end

-- 몬스터와 AI 동료의 위치만 보내고, 모습은 각자의 화면에서 그립니다
local actors = Instance.new("Folder")
actors.Name = "Actors"
actors.Parent = ReplicatedStorage
local function actor(name: string, role: string, pos: Vector3, extra: number): Folder
	local f = actors:FindFirstChild(name) :: Folder
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f:SetAttribute("Role", role)
		f:SetAttribute("Extra", extra)
		f:SetAttribute("Pos", pos)
		f.Parent = actors
	end
	f:SetAttribute("Pos", pos)
	return f
end

-- 집에서 자는 몬스터. 자리와 모습이 바뀌지 않으므로 한 번만 보냅니다
for i, m in Monsters.list do actor("Monster" .. i, "monster", m.home, m.zone * 10 + m.variant):SetAttribute("Mode", "sleep") end
local chases = Instance.new("Folder")
chases.Name = "Chases"
chases.Parent = ReplicatedStorage

-- AI 동료의 모습이 될 친구를 한 명 고릅니다. 모두의 화면에서 같은 친구로 보입니다.
local avatarOf: { [number]: number } = {}
local function chooseFriend(player: Player)
	local ok, pages = pcall(function() return Players:GetFriendsAsync(player.UserId) end)
	if not ok or not pages then return end
	local list = pages:GetCurrentPage()
	if #list > 0 and player.Parent then avatarOf[player.UserId] = list[math.random(1, #list)].Id end
end

local function readNews(player: Player) if News.read(player) then saveNow(player) end end
-- 내 가게 앞으로 순간이동. 말랑이를 들고 있거나 튜토리얼 중이면 안 됩니다(몬스터를 피해 옮기는 놀이가 없어지지 않게).
local lastHome: { [Player]: number } = {}
local function goHome(player: Player)
	local id = player.UserId
	local root, profile = Carry.root(id), Shop.get(player)
	local front = profile and profile.plot and profile.plot:FindFirstChild("Front")
	if not root or not front or Carry.held(id) or (Carry.lesson[id] or 3) < 3 then return end
	if os.clock() - (lastHome[player] or -math.huge) < 2 then return end
	Obby.stop(player)
	lastHome[player] = os.clock()
	local at = front.Position + Vector3.new(0, 4, 0)
	root.AssemblyLinearVelocity = Vector3.zero;
	(root.Parent :: Model):PivotTo(CFrame.lookAt(at, at + Vector3.new(math.sign(at.X), 0, 0))) -- 가게를 바라봅니다
end
local lastAction: { [Player]: number } = {}
local ACTIONS: { [string]: (Player, unknown) -> () } = {
	upgrade = function(player) Shop.upgrade(player, 1) end,
	upgradeMax = function(player) Shop.upgrade(player, math.huge) end,
	stand = function(player) Shop.upgradeStand(player) end,
	news = readNews,
	sell = function(player, id) Shop.sell(player, id) end,
	home = goHome,
	quit = function(player) Obby.stop(player) end, -- 장애물 코스 그만하기
	daily = function(player) if Daily.claim(player) then saveNow(player) end end,
	rebirth = function(player) if Shop.rebirth(player) then saveNow(player) end end,
}
remote.OnServerEvent:Connect(function(player: Player, action: unknown, detail: unknown)
	local now = os.clock()
	if now - (lastAction[player] or 0) < 0.08 then return end
	lastAction[player] = now
	local act = if type(action) == "string" then ACTIONS[action] else nil
	if act then act(player, detail) else Carry.input(player, action) end
end)
remote.Parent = ReplicatedStorage
-- 게임 소유자(개인 계정이면 그 사람, 그룹이면 그룹 소유자)인지. 스튜디오에서 시험할 때도 소유자로 봅니다.
local function isOwner(player: Player): boolean
	if RunService:IsStudio() then return true end
	if game.CreatorType == Enum.CreatorType.User then return player.UserId == game.CreatorId end
	local ok, rank = pcall(function() return player:GetRankInGroup(game.CreatorId) end)
	return ok and rank == 255
end
-- 이름표에 붙일 칭호(Shared/Ranks.luau의 이름). 없으면 nil
-- 칭호만 주는 사람: 로블록스 사용자 이름(별명 말고 @ 뒤의 이름, 소문자로). 무한 코인이나 도감 열기 같은 권한은 주지 않습니다
local TITLES: { [string]: string } = { gang_0629 = "subadmin" }
local function rankOf(player: Player, owner: boolean): string? return if owner then "admin" else TITLES[string.lower(player.Name)] end
-- 칭호를 붙이고, 도감을 모두 열어 볼 사람을 정합니다. 보기와 만져보기만 열리고, 코인이나 모은 기록은 그대로입니다.
local function welcome(player: Player)
	local owner = isOwner(player)
	player:SetAttribute("Rank", rankOf(player, owner))
	Shop.setFree(player, owner and config:GetAttribute("OwnerFreeCoins") == true) -- 무한 코인은 게임 소유자만
	local everyone = config:GetAttribute("DevShowAll") == true
	player:SetAttribute("IndexUnlocked", everyone or (config:GetAttribute("OwnerShowAll") == true and owner))
end
local function join(player: Player)
	Shop.join(player)
	task.spawn(welcome, player)
	Goals.join(player)
	task.spawn(chooseFriend, player)
	task.spawn(function()
		local ok, data = Save.load(player)
		if not player.Parent then return end
		Shop.restore(player, data)
		Goals.restore(player, data and data.goals)
		if ok or RunService:IsStudio() then Daily.restore(player, data and data.daily) end
		player:SetAttribute("SaveState", if ok then "on" else "off") -- off면 화면에 알립니다(Hud.client.luau)
		-- 튜토리얼은 끝낸 적이 없는 사람에게만. 저장을 못 읽었으면 끝냈는지 알 수 없어 건너뜁니다(스튜디오에서는 시험하게 보여줌)
		local profile = Shop.get(player)
		if profile and not profile.tutorial and (ok or RunService:IsStudio()) then Tutorial.begin(player) end
		-- 저장을 못 읽었으면 봤는지 알 수 없어 띄우지 않습니다(스튜디오에서는 시험하게 보여줌)
		News.restore(player, if ok or not RunService:IsStudio() then data else {})
	end)
end
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do join(player) end
Save.start(function()
	local ids = {}
	for _, player in Players:GetPlayers() do table.insert(ids, player.UserId) end
	return ids
end, function(id: number)
	local player = Players:GetPlayerByUserId(id)
	return if player then snapshot(player) else nil
end)
Players.PlayerRemoving:Connect(function(player: Player)
	Carry.leave(player.UserId)
	Tutorial.leave(player.UserId)
	Monsters.leave(player.UserId)
	Obby.leave(player.UserId)
	if lastFinish and lastFinish.player == player then lastFinish = nil end
	local data = snapshot(player)
	Shop.leave(player)
	Goals.leave(player)
	News.leave(player)
	Daily.leave(player)
	if data and Save.active(player.UserId) then task.spawn(Save.leave, player.UserId, data) end
	lastAction[player], lastHome[player] = nil, nil
	avatarOf[player.UserId] = nil
	local f = actors:FindFirstChild("Partner" .. player.UserId)
	if f then f:Destroy() end
end)

local sendTimer = 0
RunService.Heartbeat:Connect(function(dt: number)
	dt = math.min(dt, 0.1)
	Obby.update(dt)
	Carry.update(dt)
	Tutorial.update(dt)
	Goals.update(dt)
	Daily.update(dt)
	Night.update(dt)
	Monsters.update(dt)
	Shop.update(dt)
	for _, player in Players:GetPlayers() do
		local root = Carry.root(player.UserId)
		local humanoid = root and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
		if humanoid then
			local speed = Carry.walkSpeed(player.UserId)
			if math.abs(humanoid.WalkSpeed - speed) > 0.25 then humanoid.WalkSpeed = speed end
		end
	end
	sendTimer += dt
	if sendTimer < 1 / 20 then return end
	sendTimer = 0
	-- 깨어난 몬스터는 "대장_번호"로 따로 보냅니다. 화면은 자기 대장의 것만 그립니다(MonsterView.luau)
	local awake: { [string]: boolean } = {}
	for id, runs in Monsters.runs do
		for i, run in runs do
			local name = id .. "_" .. i
			awake[name] = true
			local f = chases:FindFirstChild(name)
			if not f then
				f = Instance.new("Folder")
				f.Name = name
			end
			f:SetAttribute("Pos", run.pos)
			f:SetAttribute("Mode", run.mode)
			if f.Parent ~= chases then f.Parent = chases end
		end
	end
	for _, f in chases:GetChildren() do if not awake[f.Name] then f:Destroy() end end
	for _, player in Players:GetPlayers() do player:SetAttribute("Leader", Monsters.leader(player.UserId)) end
	for id, pos in Carry.partners do actor("Partner" .. id, "partner", pos, id):SetAttribute("Avatar", avatarOf[id] or 0) end
end)
