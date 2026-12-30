--!strict
-- 말랑이 도감. 한 줄을 복사해 이름과 숫자를 바꾸면 새 종류가 됩니다.
-- length: 원래 길이 / radius: 굵기 / stiffness: 탄력 / damping: 출렁임이 멈추는 빠르기 / slipAt: 놓치는 배율 / weight: 나올 확률의 비중
export type Kind = {
	id: string, name: string, zone: number, weight: number, color: Color3, cheek: Color3,
	length: number, radius: number, stiffness: number, damping: number, slipAt: number, note: string, rainbow: boolean?,
}
local rgb = Color3.fromRGB
local pink = rgb(255, 134, 171)
local list: { Kind } = {
	{ id = "Mochi", name = "모찌 말랑이", zone = 1, weight = 60, color = rgb(255, 250, 240), cheek = pink, length = 8, radius = 2.4, stiffness = 130, damping = 5, slipAt = 2.7, note = "기본형" },
	{ id = "Dumpling", name = "만두 말랑이", zone = 1, weight = 30, color = rgb(255, 226, 196), cheek = pink, length = 8, radius = 2.7, stiffness = 170, damping = 7, slipAt = 2.6, note = "통통하고 빨리 돌아옴" },
	{ id = "Bread", name = "식빵 말랑이", zone = 1, weight = 10, color = rgb(226, 160, 92), cheek = rgb(240, 110, 90), length = 9, radius = 2.6, stiffness = 60, damping = 9, slipAt = 2.8, note = "폭신하고 느릿함" },
	{ id = "Pudding", name = "푸딩 말랑이", zone = 2, weight = 60, color = rgb(255, 214, 92), cheek = rgb(240, 130, 80), length = 9, radius = 2.9, stiffness = 210, damping = 2.2, slipAt = 2.6, note = "오래 출렁거림" },
	{ id = "Jelly", name = "젤리 말랑이", zone = 2, weight = 30, color = rgb(255, 110, 165), cheek = rgb(255, 190, 215), length = 9, radius = 2.8, stiffness = 260, damping = 3, slipAt = 2.5, note = "탄력이 강함" },
	{ id = "Butter", name = "버터 말랑이", zone = 2, weight = 10, color = rgb(255, 240, 130), cheek = pink, length = 9, radius = 2.9, stiffness = 40, damping = 8, slipAt = 2.9, note = "천천히 늘어남" },
	{ id = "Slime", name = "슬라임 말랑이", zone = 3, weight = 60, color = rgb(130, 220, 100), cheek = rgb(70, 165, 80), length = 10, radius = 3.2, stiffness = 80, damping = 3.5, slipAt = 3.3, note = "가장 길게 늘어남" },
	{ id = "Honey", name = "꿀 말랑이", zone = 3, weight = 30, color = rgb(255, 178, 40), cheek = rgb(225, 95, 50), length = 10, radius = 3.2, stiffness = 45, damping = 6, slipAt = 2.4, note = "끈적하고 잘 놓침" },
	{ id = "Rainbow", name = "무지개 말랑이", zone = 3, weight = 10, color = rgb(255, 150, 200), cheek = rgb(255, 255, 255), length = 11, radius = 3.5, stiffness = 150, damping = 3, slipAt = 2.7, note = "가장 크고 희귀함", rainbow = true },
}
local byId: { [string]: Kind } = {}
for _, kind in list do byId[kind.id] = kind end

local Kinds = { list = list, byId = byId }
-- roll은 0~1 사이의 난수
function Kinds.pick(zone: number, roll: number): Kind
	local total, last = 0, list[1]
	for _, kind in list do if kind.zone == zone then total += kind.weight end end
	local left = roll * total
	for _, kind in list do
		if kind.zone == zone then
			last = kind
			left -= kind.weight
			if left < 0 then return kind end
		end
	end
	return last
end
return Kinds
