--!strict
-- 내가 볼 몬스터의 자리와 상태를 찾습니다. 나(또는 함께 든 대장)를 쫓는 몬스터가 있으면 그것을, 없으면 집에서 자는 원본을 돌려줍니다.
-- 남을 쫓는 몬스터는 여기서 걸러지므로 내 화면에서는 집에서 자는 모습으로 보입니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local chases = ReplicatedStorage:WaitForChild("Chases")
return function(folder: Instance): Instance
	local number = string.match(folder.Name, "^Monster(%d+)$")
	if not number then return folder end -- AI 동료는 그대로
	return chases:FindFirstChild((player:GetAttribute("Leader") or player.UserId) .. "_" .. number) or folder
end
