--!strict
-- 상점의 환생 칸(ShopPanel/List/Slot3). 값과 보너스는 Rules.REBIRTHS, 실제 환생은 서버(Shop.luau)가 합니다.
-- 되돌릴 수 없으므로 한 번 더 눌러야 합니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rules")) :: any
local remote = ReplicatedStorage:WaitForChild("MallangiInput") :: RemoteEvent
local player = Players.LocalPlayer
local panel = player:WaitForChild("PlayerGui"):WaitForChild("MallangiUI"):WaitForChild("ShopPanel") :: any
local row = panel:WaitForChild("List"):WaitForChild("Slot3")
local title, detail, button = row:WaitForChild("Title"), row:WaitForChild("Detail"), row:WaitForChild("BuyOne")
local sure = 0 -- 되묻는 동안의 번호. 0이면 묻지 않는 중
local count = 0
local function refresh()
	local done = (player:GetAttribute("Rebirth") or 0) :: number
	local step = Rules.REBIRTHS[done + 1]
	if not step then
		title.Text, detail.Text, button.Text = "환생 " .. done, string.format("초당 수입 %s배를 받고 있어요", tostring(Rules.rebirthBonus(done))), "완료"
		button.TextTransparency = 0.5
		return
	end
	local enough = ((player:GetAttribute("Coins") or 0) :: number) >= step.cost
	title.Text = "환생 " .. (done + 1)
	button.TextTransparency = if enough then 0 else 0.5
	if sure > 0 then
		detail.Text, button.Text = "코인과 속도가 0이 돼요. 말랑이와 가판대는 그대로!", "정말 할까요?\n한 번 더 누르기"
	else
		detail.Text, button.Text = string.format("코인과 속도는 처음부터, 초당 수입은 영원히 %s배", tostring(step.bonus)), string.format("환생하기\n%s", Rules.short(step.cost))
	end
end
button.Activated:Connect(function()
	local step = Rules.REBIRTHS[((player:GetAttribute("Rebirth") or 0) :: number) + 1]
	if not step or ((player:GetAttribute("Coins") or 0) :: number) < step.cost then return end
	if sure > 0 then
		sure = 0
		remote:FireServer("rebirth")
	else
		count += 1
		sure = count
		local mine = count
		task.delay(4, function()
			if sure ~= mine then return end
			sure = 0
			refresh()
		end)
	end
	refresh()
end)
for _, name in { "Coins", "Rebirth" } do player:GetAttributeChangedSignal(name):Connect(refresh) end
refresh()
