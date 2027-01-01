--!strict
-- 첫 접속 튜토리얼의 단계 판정: 1 첫 말랑이 줍기 -> 2 늘려서 내 가게로 -> 3 첫 보상. 화면은 Tutorial.client.luau가 그립니다.
-- 잡기, 늘리기, 배달은 Carry의 기존 규칙을 그대로 씁니다. 튜토리얼 말랑이는 주인만 잡을 수 있고, 도착점이 자기 가게입니다.
-- 단계는 Carry.lesson에 두고, 그 동안 몬스터가 쫓거나 잡지 않습니다(Monsters.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Catalog")) :: any
local Carry = require(script.Parent:WaitForChild("Carry")) :: any
local Shop = require(script.Parent:WaitForChild("Shop")) :: any
local BONUS = 200 -- 끝나자마자 첫 속도 강화(150)를 살 수 있는 값
local START_Z, LIFT = 30, 2.6 -- 스폰(z 60) 앞, 1구역 쪽 길 위
local LAST = 8 -- 3단계 안내를 보여주는 시간(초)
local GIVE_UP = 600 -- 이만큼 지나도 끝나지 않으면 보상을 주고 끝냅니다(막히는 사람이 없게)
local BOOST, BOOST_TIME = 1.5, 2.5 -- 가게에 도착했을 때 잠깐 빨라지는 정도
type State = { player: Player, item: any, step: number, age: number, after: number }
local Tutorial = { onSaved = nil :: any, course = false } -- course: 1구역이 장애물 코스면 1 코스로 가기 -> 2 결승까지 -> 3 첫 보상
local states: { [number]: State } = {}
local boosts: { [number]: number } = {}

local function easiest(): any -- 1구역에서 가장 흔하면서 가장 덜 끊어지는 말랑이
	local best = nil
	for _, kind in Catalog.list do
		if kind.zone == 1 and kind.rarity == 1 and (not best or kind.slipAt > best.slipAt) then best = kind end
	end
	return best
end
local function setStep(id: number, state: State, step: number)
	state.step = step
	Carry.lesson[id] = if step > 0 then step else nil
	state.player:SetAttribute("TutorialStep", step)
end
local function removeItem(state: State)
	if state.item then Carry.remove(state.item) end
	state.item = nil
end
local function finish(id: number)
	local state = states[id]
	if not state then return end
	states[id] = nil
	removeItem(state)
	setStep(id, state, 0)
end
local function reward(id: number, state: State)
	setStep(id, state, 3)
	Shop.finishTutorial(state.player, BONUS)
	if Tutorial.onSaved then Tutorial.onSaved(state.player) end
end
function Tutorial.begin(player: Player)
	local id = player.UserId
	local profile = Shop.get(player)
	local front = profile and profile.plot and profile.plot:FindFirstChild("Front")
	if states[id] or not front then return end
	local place = tonumber(string.match(profile.plot.Name, "%d+")) or 1 -- 여러 명이 동시에 시작해도 겹치지 않게 옆으로 나눕니다
	local state: State = { player = player, item = nil, step = 0, age = 0, after = 0 }
	if not Tutorial.course then state.item = Carry.addLesson(id, easiest(), Vector3.new((place - 3.5) * 6, LIFT, START_Z), front.Position) end
	states[id] = state
	setStep(id, state, 1)
end
function Tutorial.delivered(id: number)
	local state = states[id]
	if not state or state.step >= 3 then return end
	boosts[id] = BOOST_TIME
	reward(id, state)
end
-- 3단계 안내 중에 1구역 박스를 잡으면 바로 끝냅니다
function Tutorial.grabbed(id: number) finish(id) end
function Tutorial.speed(id: number): number return if boosts[id] then BOOST else 1 end
function Tutorial.update(dt: number)
	for id, left in table.clone(boosts) do boosts[id] = if left > dt then left - dt else nil end
	for id, state in table.clone(states) do
		state.age += dt
		if state.step == 1 and (if Tutorial.course then state.player:GetAttribute("ObbyStage") ~= nil else state.item and state.item.phase == "held") then setStep(id, state, 2) end
		if state.step == 3 then
			removeItem(state)
			state.after += dt
			if state.after > LAST then finish(id) end
		elseif state.age > GIVE_UP then
			reward(id, state)
		end
	end
end
function Tutorial.leave(id: number)
	local state = states[id]
	if state then removeItem(state) end
	states[id], boosts[id], Carry.lesson[id] = nil, nil, nil
end
return Tutorial
