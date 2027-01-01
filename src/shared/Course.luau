--!strict
-- 장애물 코스(오비)의 공통 규칙. 서버(Obby.luau)와 화면(ObbyView.client.luau)이 같은 것을 씁니다.
-- 코스의 모양은 build_world.py의 "장애물 코스" 부분입니다. 구역 폴더 안의 Obby 폴더에 Check0(출발), Check1.., 마지막(결승) 상자가 있습니다.
local Course = {}
Course.LOW = 4.4 -- 몸통 높이가 이보다 낮으면 떨어진 것입니다(발판 윗면은 3 이상)
Course.BACK = 0.6 -- 떨어진 뒤 돌아가기까지(초)
Course.TOGETHER = 5 -- 이 시간(초) 안에 이어서 들어오면 함께 들어온 것으로 봅니다
function Course.folder(zone: Instance): Instance? return zone:FindFirstChild("Obby") end
function Course.checks(folder: Instance): { BasePart }
	local list: { BasePart } = {}
	local i = 0
	while true do
		local part = folder:FindFirstChild("Check" .. i)
		if not part then return list end
		i += 1
		list[i] = part :: BasePart
	end
end
-- 상자 안에 있는지. 상자는 발판 위의 빈 공간입니다(돌리지 않은 상자)
function Course.inside(part: BasePart, at: Vector3): boolean
	local d, half = at - part.Position, part.Size / 2
	return math.abs(d.X) <= half.X and math.abs(d.Y) <= half.Y and math.abs(d.Z) <= half.Z
end
-- 떨어졌는지
function Course.fell(at: Vector3): boolean return at.Y < Course.LOW end
-- 그만두고 나간 것인지: 첫 체크포인트 전에 출발 경사로로 내려갔거나, 구역을 벗어남
function Course.left(at: Vector3, start: BasePart, stage: number): boolean
	if at.Z > start.Position.Z + start.Size.Z / 2 + 30 or at.Z < start.Position.Z - 235 then return true end
	return stage == 0 and math.abs(at.X) < math.abs(start.Position.X) - start.Size.X / 2 - 1 and math.abs(at.Z - start.Position.Z) < 14
end
-- 코스에서의 빠르기. 강화한 만큼 조금 빨라지지만, 점프가 어긋날 만큼 빨라지지는 않습니다
function Course.speed(own: number, base: number): number return if own <= base then own else base + math.min(9, (own - base) * 0.3) end
-- 움직이는 장애물의 자리. t는 서버 시계(초)라 모두 같은 모습을 봅니다
function Course.pose(home: CFrame, kind: string, t: number, period: number, phase: number, range: number): CFrame
	local turn = (t / period + phase) % 1 * math.pi * 2
	if kind == "spin" then return home * CFrame.Angles(0, turn, 0) end
	if kind == "seesaw" then return home * CFrame.Angles(0, 0, math.sin(turn) * math.rad(range)) end
	if kind == "lift" then return home + Vector3.new(0, math.sin(turn) * range, 0) end
	return home
end
return Course
