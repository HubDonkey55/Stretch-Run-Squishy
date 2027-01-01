--!strict
-- 장애물 코스의 판정: 출발, 체크포인트, 떨어짐, 결승. 모습과 움직임, 떨어졌을 때 되돌리기는 ObbyView.client.luau가 합니다.
-- 체크포인트는 순서대로만 인정하고, 너무 빨리 도착하면(순간이동 같은 부정행위) 인정하지 않습니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Course = require(Shared:WaitForChild("Course")) :: any
local Carry = require(script.Parent:WaitForChild("Carry")) :: any
local config = Shared:WaitForChild("MallangiConfig")
local TOP_SPEED = 55 -- 이보다 빨리 온 구간은 인정하지 않습니다(스터드/초). 코스 최고 속도는 31
type Run = { zone: number, checks: { BasePart }, stage: number, start: number, last: number, falls: number, down: number }
local Obby = { onFinish = nil :: any }
local courses: { { zone: number, checks: { BasePart } } } = {}
local runs: { [number]: Run } = {}
local waiting: { [number]: boolean } = {} -- 방금 그만둔 사람. 출발판에서 내려와야 다시 출발합니다

function Obby.add(zone: number, area: Instance): boolean
	local folder = Course.folder(area)
	local checks = if folder then Course.checks(folder) else {}
	if #checks < 2 then return false end
	table.insert(courses, { zone = zone, checks = checks })
	return true
end
local function publish(player: Player, run: Run?)
	player:SetAttribute("ObbyZone", if run then run.zone else nil)
	player:SetAttribute("ObbyStart", if run then run.start else nil)
	player:SetAttribute("ObbyStage", if run then run.stage else nil) -- 마지막에 바꿔 화면이 나머지를 먼저 압니다
end
function Obby.running(id: number): boolean return runs[id] ~= nil end
function Obby.stop(player: Player)
	local id = player.UserId
	if not runs[id] then return end
	runs[id], Carry.busy[id], waiting[id] = nil, nil, true
	publish(player, nil)
end
function Obby.leave(id: number) runs[id], Carry.busy[id], waiting[id] = nil, nil, nil end
function Obby.speed(id: number, own: number): number
	return if runs[id] then Course.speed(own, (config:GetAttribute("BaseSpeed") or 22) :: number) else own
end
local function begin(player: Player, course: any, now: number)
	local run: Run = { zone = course.zone, checks = course.checks, stage = 0, start = now, last = now, falls = 0, down = 0 }
	runs[player.UserId], Carry.busy[player.UserId] = run, true
	publish(player, run)
end
local function advance(player: Player, run: Run, at: Vector3, now: number, dt: number)
	if Course.left(at, run.checks[1], run.stage) then
		Obby.stop(player)
		return
	end
	if run.stage == 0 and Course.inside(run.checks[1], at) then -- 출발판 위에서는 시간이 가지 않습니다
		run.start, run.last, run.falls = now, now, 0
		return
	end
	if Course.fell(at) then
		if run.down == 0 then run.falls += 1 end
		run.down += dt
		if run.down > 2.5 then -- 화면이 되돌리지 못하면 서버가 되돌립니다
			local root = Carry.root(player.UserId)
			if root then (root.Parent :: Model):PivotTo(CFrame.new(run.checks[run.stage + 1].Position)) end
			run.down = 0.01
		end
		return
	end
	run.down = 0
	local goal = run.checks[run.stage + 2]
	if not Course.inside(goal, at) then return end
	local far = (goal.Position - run.checks[run.stage + 1].Position).Magnitude
	if now - run.last < far / TOP_SPEED then return end
	run.stage, run.last = run.stage + 1, now
	if run.stage < #run.checks - 1 then
		publish(player, run)
		return
	end
	player:SetAttribute("ObbyTime", now - run.start)
	Obby.stop(player)
	if Obby.onFinish then Obby.onFinish(player, { zone = run.zone, seconds = now - run.start, falls = run.falls }) end
end
function Obby.update(dt: number)
	local now = workspace:GetServerTimeNow()
	for _, player in Players:GetPlayers() do
		local id = player.UserId
		local root, run = Carry.root(id), runs[id]
		if not root then
			if run then Obby.stop(player) end
		elseif run then
			advance(player, run, root.Position, now, dt)
		elseif root.Position.Y < -6 then -- 코스를 달리지 않는 사람이 낭떠러지에 빠지면 가운데 길로 올려 줍니다
			root.AssemblyLinearVelocity = Vector3.zero;
			(root.Parent :: Model):PivotTo(CFrame.new(math.sign(root.Position.X) * 18, 4, root.Position.Z))
		elseif not Carry.held(id) then
			local on: any = nil
			for _, course in courses do if Course.inside(course.checks[1], root.Position) then on = course end end
			if not on then waiting[id] = nil elseif not waiting[id] then begin(player, on, now) end
		end
	end
end
return Obby
