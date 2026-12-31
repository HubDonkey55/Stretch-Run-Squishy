--!strict
-- 오늘의 목표: 배달할 때마다 채우고, 다 채우면 바로 코인을 줍니다. 셋을 모두 끝내면 한 번 더 줍니다.
-- "받았는지"는 따로 적지 않습니다. 채운 수가 need에 닿는 순간에만 주고, 채운 수는 코인과 함께 저장됩니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local List = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Goals")) :: any
local Shop = require(script.Parent:WaitForChild("Shop")) :: any
type State = { day: number, goals: { any }, done: { [string]: number }, ready: boolean }
local Goals = { onSaved = nil :: any }
local states: { [Player]: State } = {}

local function fresh(ready: boolean): State
	local day = List.day(os.time())
	return { day = day, goals = List.pick(day), done = {}, ready = ready }
end
local function publish(player: Player, state: State)
	for i, goal in state.goals do
		player:SetAttribute("GoalProgress" .. i, math.min(state.done[goal.id] or 0, goal.need))
	end
	player:SetAttribute("GoalDay", state.day) -- 마지막에 바꿔 화면이 새 값을 먼저 압니다
end
local function finished(state: State): number
	local n = 0
	for _, goal in state.goals do if (state.done[goal.id] or 0) >= goal.need then n += 1 end end
	return n
end
-- 채운 수를 더하고, 이번에 끝난 목표의 보상을 줍니다
local function add(player: Player, state: State, points: { [string]: number })
	local before = finished(state)
	for _, goal in state.goals do
		state.done[goal.id] = math.min(goal.need, (state.done[goal.id] or 0) + (points[goal.id] or 0))
	end
	local after = finished(state)
	if state.ready and after > before then
		local times = after - before + (if after == #state.goals then 1 else 0)
		local profile = Shop.get(player)
		local coins = List.reward(if profile then profile.income else 0) * times
		Shop.grant(player, coins)
		player:SetAttribute("GoalReward", coins)
		player:SetAttribute("GoalCount", ((player:GetAttribute("GoalCount") or 0) :: number) + 1)
	end
	publish(player, state)
	return after > before
end
function Goals.join(player: Player)
	states[player] = fresh(false)
	publish(player, states[player])
end
-- 저장된 것을 되돌립니다. 어제 것이면 버립니다. 불러오는 동안 배달한 것은 더합니다.
function Goals.restore(player: Player, saved: any)
	local state = states[player]
	if not state or state.ready then return end
	local early = state.done
	state.done, state.ready = {}, true
	if saved and saved.day == state.day then
		for _, goal in state.goals do state.done[goal.id] = math.min(saved.done[goal.id] or 0, goal.need) end
	end
	add(player, state, early)
end
function Goals.delivered(player: Player, delivery: any)
	local state = states[player]
	if not state then return end
	local points = {}
	for _, goal in state.goals do points[goal.id] = List.points(goal.id, delivery) end
	if add(player, state, points) and state.ready and Goals.onSaved then Goals.onSaved(player) end
end
function Goals.snapshot(player: Player): any
	local state = states[player]
	return if state and state.ready then { day = state.day, done = table.clone(state.done) } else nil
end
function Goals.leave(player: Player) states[player] = nil end
local timer = 0
function Goals.update(dt: number)
	timer += dt
	if timer < 1 then return end
	timer = 0
	local day = List.day(os.time())
	for player, state in table.clone(states) do
		if state.day == day then continue end
		states[player] = fresh(state.ready) -- 게임을 하는 중에 날이 바뀌면 새 목표로
		publish(player, states[player])
	end
end
return Goals
