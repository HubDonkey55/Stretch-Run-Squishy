--!strict
-- 밤에만 있는 일: 1구역 둥지 하나에 달빛 박스가 놓이고, 몬스터가 조금 빨라집니다.
-- 밤마다 한 번이고, 해가 뜨면 사라집니다. 이미 들고 뛰는 중이면 해가 떠도 끝까지 가져갈 수 있습니다.
-- 확률은 Catalog.MOON, 모습과 알림은 MoonBox.client.luau. 화면에는 ReplicatedStorage의 MoonBox 속성(on, taken, gone)으로 알립니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Catalog")) :: any
local Rules = require(Shared:WaitForChild("Rules")) :: any
local Carry = require(script.Parent:WaitForChild("Carry")) :: any
local Monsters = require(script.Parent:WaitForChild("Monsters")) :: any
local config = Shared:WaitForChild("MallangiConfig")
local ZONE = 1
local Night = { course = false } -- course: 1구역이 장애물 코스면 둥지 대신 결승 상자가 달빛 박스가 됩니다(밤마다 처음 들어온 한 사람)
local waiting = false
local current: any = nil -- 지금 놓여 있거나 누가 옮기고 있는 달빛 박스
local lastNight, timer = -1, 1
local function cfg(name: string, default: number): number
	local v = config:GetAttribute(name)
	return if type(v) == "number" then v else default
end
-- 놓여 있는 박스 중 등급이 가장 낮은 것을 바꿉니다. 좋은 박스를 보고 달려가던 사람이 손해 보지 않게
local function choose(): any
	local best = {}
	for _, item in Carry.items do
		if item.zone ~= ZONE or item.owner ~= 0 or item.phase ~= "nest" then continue end
		if #best > 0 and item.kind.rarity < best[1].kind.rarity then best = {} end
		if #best == 0 or item.kind.rarity == best[1].kind.rarity then table.insert(best, item) end
	end
	return if #best > 0 then best[math.random(1, #best)] else nil
end
function Night.update(dt: number)
	timer += dt
	if timer < 1 then return end
	timer = 0
	local clock, count = Rules.clock(workspace:GetServerTimeNow(), cfg("DayMinutes", 6), cfg("NightMinutes", 4), cfg("ClockLock", -1))
	local night = Rules.isNight(clock)
	Monsters.haste = if night then cfg("NightMonster", 1.05) else 1
	if Night.course then
		if night and lastNight ~= count then
			lastNight, waiting = count, true
			ReplicatedStorage:SetAttribute("MoonBox", "on")
		elseif not night and waiting then
			waiting = false
			ReplicatedStorage:SetAttribute("MoonBox", "gone")
		end
		return
	end
	if current and not current.moon then current = nil end
	if night and not current and lastNight ~= count then
		local item = choose()
		if not item then return end -- 둥지가 모두 비었으면 새 박스가 놓일 때까지 기다립니다
		lastNight, current = count, item
		Carry.setMoon(item, Catalog.pickMoon(ZONE, math.random(), math.random()))
		ReplicatedStorage:SetAttribute("MoonBox", "on")
	elseif not night and current and current.phase == "nest" then
		Carry.endMoon(current)
		current = nil
		ReplicatedStorage:SetAttribute("MoonBox", "gone")
	end
end
-- 결승에 들어온 사람이 달빛 박스를 받을 차례인지. 한 번 받으면 그 밤에는 끝입니다
function Night.claim(): boolean
	local yes = waiting
	waiting = false
	return yes
end
function Night.delivered(names: { string })
	current = nil
	ReplicatedStorage:SetAttribute("MoonWinner", table.concat(names, ", "))
	ReplicatedStorage:SetAttribute("MoonBox", "taken")
end
return Night
