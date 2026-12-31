--!strict
-- 일일 보상: 하루에 한 번, 마지막으로 받은 날(day)과 이번 바퀴에서 받은 횟수(step)를 저장합니다.
-- 저장을 불러오지 못한 판에는 오늘 받았는지 알 수 없어 주지 않습니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local List = require(Shared:WaitForChild("Daily")) :: any
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local Shop = require(script.Parent:WaitForChild("Shop")) :: any
type State = { day: number, step: number }
local Daily = { onGift = nil :: any }
local states: { [Player]: State } = {}

local function publish(player: Player, state: State)
	player:SetAttribute("DailyStep", state.step)
	player:SetAttribute("DailyReady", List.day(os.time()) > state.day)
end
function Daily.restore(player: Player, saved: any)
	if states[player] then return end
	local state = { day = 0, step = 0 }
	if saved then state.day, state.step = saved.day, saved.step % #List.LIST end
	states[player] = state
	publish(player, state)
end
-- 아직 별이 다 차지 않은 말랑이를 고릅니다. 여러 번 뽑아도 모두 다 찼으면 마지막 것을 돌려줍니다
local function pickGift(profile: any): any
	local kind = nil
	for _ = 1, 12 do
		kind = Catalog.pickMoon(1, math.random(), math.random())
		if (profile.stars[kind.id] or 0) < Rules.MAX_STARS then break end
	end
	return kind
end
function Daily.claim(player: Player): boolean
	local state, profile = states[player], Shop.get(player)
	local today = List.day(os.time())
	if not state or not profile or not profile.ready or today <= state.day then return false end
	local coins, gift = List.reward(state.step, profile.income), List.LIST[state.step + 1].gift
	state.day, state.step = today, (state.step + 1) % #List.LIST -- 먼저 적어 두 번 받는 일이 없게 합니다
	Shop.grant(player, coins)
	player:SetAttribute("DailyCoins", coins)
	if gift then
		local kind = pickGift(profile)
		local stars, first = Shop.gift(player, kind)
		if Daily.onGift then Daily.onGift(player, kind, stars, coins, first) end
	end
	publish(player, state)
	return true
end
function Daily.snapshot(player: Player): any
	local state = states[player]
	return if state then { day = state.day, step = state.step } else nil
end
function Daily.leave(player: Player) states[player] = nil end
local timer = 0
function Daily.update(dt: number) -- 게임을 하는 중에 날이 바뀌면 다시 받을 수 있습니다
	timer += dt
	if timer < 1 then return end
	timer = 0
	for player, state in states do publish(player, state) end
end
return Daily
