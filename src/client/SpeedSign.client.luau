--!strict
-- 2~4구역 입구 표지판: 추천 속도 단계와 내 단계를 함께 보여줍니다. 막지는 않고 알려주기만 합니다.
-- 추천 단계는 build_world.py의 RECOMMEND(표지판의 NeedLevel 속성)입니다.
local player = game:GetService("Players").LocalPlayer
local world = workspace:WaitForChild("World")
local READY, EARLY = Color3.fromRGB(44, 110, 78), Color3.fromRGB(176, 66, 80) -- 충분함, 아직 이름
for zone = 2, 4 do
	local sign = world:WaitForChild("Zone" .. zone):WaitForChild("Sign")
	local need = sign:GetAttribute("NeedLevel")
	local label = sign:WaitForChild("TextBack"):WaitForChild("Label") :: TextLabel
	if type(need) ~= "number" then continue end
	local function refresh()
		local level = (player:GetAttribute("SpeedLevel") or 0) :: number
		local ready = level >= need
		label.Text = string.format("추천 속도 %d단계\n%s", need, if ready then "준비됐어요!" else string.format("나는 지금 %d단계", level))
		label.TextColor3 = if ready then READY else EARLY
	end
	player:GetAttributeChangedSignal("SpeedLevel"):Connect(refresh)
	refresh()
end
