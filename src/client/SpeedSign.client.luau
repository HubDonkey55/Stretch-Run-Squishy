--!strict
-- 2~4구역 입구 표지판: 추천 속도와 내 속도를 함께 보여줍니다. 막지는 않고 알려주기만 합니다.
-- 추천 단계는 Rules.ZONE_LEVEL, 보이는 숫자는 Rules.score입니다.
local Rules = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Rules")) :: any
local player = game:GetService("Players").LocalPlayer
local world = workspace:WaitForChild("World")
local READY, EARLY = Color3.fromRGB(44, 110, 78), Color3.fromRGB(176, 66, 80) -- 충분함, 아직 이름
for zone = 2, #Rules.ZONE_LEVEL do
	local need = Rules.ZONE_LEVEL[zone]
	local label = world:WaitForChild("Zone" .. zone):WaitForChild("Sign"):WaitForChild("TextBack"):WaitForChild("Label") :: TextLabel
	local function refresh()
		local level = (player:GetAttribute("SpeedLevel") or 0) :: number
		local ready = level >= need
		label.Text = string.format("추천 속도 %s\n%s", Rules.short(Rules.score(need)), if ready then "준비됐어요!" else "내 속도 " .. Rules.short(Rules.score(level)))
		label.TextColor3 = if ready then READY else EARLY
	end
	player:GetAttributeChangedSignal("SpeedLevel"):Connect(refresh)
	refresh()
end
