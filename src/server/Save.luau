--!strict
-- 코인, 속도 단계, 가판대 재질, 모은 말랑이를 저장하고 불러옵니다(로블록스 DataStore).
-- 지키는 것 두 가지:
-- 1) 불러오지 못했으면 그 판은 저장하지 않습니다. 빈 값으로 덮어써서 모은 것이 사라지는 일을 막습니다.
-- 2) 한 번에 한 서버만 저장합니다(잠금). 서버를 옮겨 다닐 때 옛 서버가 나중에 저장해 되돌아가는 일을 막습니다.
-- 스튜디오에서는 게임 설정 > 보안에서 "스튜디오의 API 서비스 접근 허용"을 켜야 저장됩니다. 꺼져 있으면 저장 없이 플레이됩니다.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local STORE = "Save_v1" -- 바꾸면 모두 처음부터 시작합니다
local AUTOSAVE = 60 -- 저절로 저장하는 간격(초)
local LOCK_OLD = 180 -- 이만큼 갱신되지 않은 잠금은 꺼진 서버의 것으로 봅니다
local LOCK_TRIES, LOCK_WAIT = 8, 5 -- 다른 서버가 저장을 마치기를 기다리는 횟수와 간격(초)
export type Data = { coins: number, level: number, stand: number, rebirth: number, tutorial: boolean, stars: { [string]: number }, goals: any, news: number?, daily: any }

local Save = {}
local me = HttpService:GenerateGUID(false) -- 이 서버의 이름표
local store: any = nil
local mine: { [number]: boolean } = {} -- 이 서버가 저장을 맡은 사람
local working: { [number]: boolean } = {} -- 저장하는 중인 사람
local leaving: { [number]: boolean } = {} -- 마지막 저장을 하고 잠금을 푸는 중인 사람
local loading: { [number]: boolean } = {} -- 불러오는 중인 사람

local function key(userId: number): string return "p_" .. userId end
local function open(): any
	if not store then
		local ok, made = pcall(function() return DataStoreService:GetDataStore(STORE) end)
		if not ok then error(made, 0) end
		store = made
	end
	return store
end
local function number(value: any, low: number, high: number): number -- 이상한 값이 들어 있어도 게임이 멈추지 않게
	if type(value) ~= "number" or value ~= value then return low end
	return math.clamp(value, low, high)
end
local function clean(raw: any): Data
	local stars: { [string]: number } = {}
	if type(raw.stars) == "table" then
		for id, count in raw.stars do
			-- 0은 모았다가 다 판 말랑이입니다. 도감 기록이라 버리지 않습니다
			if type(id) == "string" and type(count) == "number" and count >= 0 then stars[id] = math.floor(number(count, 0, 5)) end
		end
	end
	local goals = nil -- 오늘의 목표: 날짜와 채운 수
	if type(raw.goals) == "table" and type(raw.goals.done) == "table" then
		goals = { day = number(raw.goals.day, 0, 1e9), done = {} }
		for id, count in raw.goals.done do
			if type(id) == "string" then goals.done[id] = math.floor(number(count, 0, 1000)) end
		end
	end
	local daily = nil -- 일일 보상: 마지막으로 받은 날과 이번 바퀴에서 받은 횟수
	if type(raw.daily) == "table" then daily = { day = math.floor(number(raw.daily.day, 0, 1e9)), step = math.floor(number(raw.daily.step, 0, 6)) } end
	return { coins = number(raw.coins, 0, 1e15), level = math.floor(number(raw.level, 0, 1000)), stand = math.floor(number(raw.stand, 1, 100)), rebirth = math.floor(number(raw.rebirth, 0, 1000)), tutorial = raw.tutorial == true, stars = stars, goals = goals, news = math.floor(number(raw.news, 0, 1e6)), daily = daily }
end

-- 불러오면서 이 서버의 것으로 잠급니다. 성공하면 (true, 데이터), 처음 온 사람은 (true, nil), 실패하면 (false, nil)
local function load(player: Player): (boolean, Data?)
	local id = player.UserId
	local fails = 0
	for try = 1, LOCK_TRIES + 4 do
		if player.Parent == nil then return false, nil end
		local got: any, locked = nil, false
		local ok, why = pcall(function()
			open():UpdateAsync(key(id), function(old: any)
				got, locked = old, false
				local data = if type(old) == "table" then old else {}
				local lock = data.lock
				if type(lock) == "table" and lock.id ~= me and os.time() - number(lock.time, 0, 1e12) < LOCK_OLD and try <= LOCK_TRIES then
					locked = true
					return nil -- 다른 서버가 아직 저장 중. 아무것도 바꾸지 않고 기다립니다
				end
				data.lock = { id = me, time = os.time() }
				return data
			end)
		end)
		if ok and not locked then
			if player.Parent == nil then -- 불러오는 사이 나갔으면 잠금만 풀어 줍니다
				mine[id] = true
				task.spawn(Save.unlock, id)
				return false, nil
			end
			mine[id] = true
			return true, if type(got) == "table" and got.savedAt then clean(got) else nil
		end
		if not ok then
			fails += 1
			if fails >= 4 then
				warn("[저장] 불러오지 못해 이번 판은 저장하지 않습니다: " .. tostring(why))
				return false, nil
			end
		end
		task.wait(if ok then LOCK_WAIT else 2 ^ fails)
	end
	return false, nil
end

local function write(id: number, data: Data?, release: boolean): boolean
	if release then
		if leaving[id] or not mine[id] then return false end
		leaving[id] = true
	end
	while working[id] do task.wait(0.1) end
	if not mine[id] then
		if release then leaving[id] = nil end
		return false
	end
	working[id] = true
	if release then mine[id] = nil end
	local lost = false
	local done = false
	for try = 1, 3 do
		local ok, why = pcall(function()
			open():UpdateAsync(key(id), function(old: any)
				lost = false
				if type(old) ~= "table" or type(old.lock) ~= "table" or old.lock.id ~= me then
					lost = true
					return nil -- 다른 서버가 이어받았으면 덮어쓰지 않습니다
				end
				if data then old.tutorial, old.goals, old.news, old.rebirth = data.tutorial, data.goals, data.news, data.rebirth end
				if data then old.daily = data.daily or old.daily end
				if data then old.coins, old.level, old.stand, old.stars, old.savedAt = data.coins, data.level, data.stand, data.stars, os.time() end
				old.lock = if release then nil else { id = me, time = os.time() }
				return old
			end)
		end)
		if ok then
			done = not lost
			break
		end
		if try == 3 then warn("[저장] 저장하지 못했습니다: " .. tostring(why)) else task.wait(try) end
	end
	if lost then mine[id] = nil end
	working[id] = nil
	if release then leaving[id] = nil end
	return done
end
-- 나가자마자 같은 서버로 다시 들어오면, 앞의 저장이 끝난 뒤에 불러옵니다
function Save.load(player: Player): (boolean, Data?)
	local id = player.UserId
	while loading[id] or leaving[id] or working[id] do task.wait(0.1) end
	loading[id] = true
	local ok, data = load(player)
	loading[id] = nil
	return ok, data
end
function Save.write(userId: number, data: Data): boolean return write(userId, data, false) end
function Save.leave(userId: number, data: Data): boolean return write(userId, data, true) end -- 저장하고 잠금을 풉니다
function Save.unlock(userId: number): boolean return write(userId, nil, true) end
function Save.active(userId: number): boolean return mine[userId] == true end

-- 저절로 저장과 서버가 꺼질 때의 저장. snapshot은 그 사람의 지금 값을 돌려주는 함수입니다.
function Save.start(players: () -> { number }, snapshot: (number) -> Data?)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for _, id in players() do
				local data = snapshot(id)
				if data and mine[id] then
					task.spawn(Save.write, id, data)
					task.wait(0.5) -- 한꺼번에 몰리지 않게
				end
			end
		end
	end)
	game:BindToClose(function()
		local left = 0
		for _, id in players() do
			local data = snapshot(id)
			if data and mine[id] then
				left += 1
				task.spawn(function()
					Save.leave(id, data)
					left -= 1
				end)
			end
		end
		local limit = os.clock() + 25
		while (left > 0 or next(working) ~= nil or next(leaving) ~= nil) and os.clock() < limit do task.wait(0.1) end
	end)
end
return Save
