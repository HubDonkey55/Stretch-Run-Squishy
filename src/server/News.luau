--!strict
-- 마을 소식을 어디까지 봤는지 기억합니다. 띄우는 것은 화면(News.client.luau)이 NewsSeen 속성을 보고 합니다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local List = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("News")) :: any
local News = {}
local seen: { [Player]: number } = {}
-- saved: 저장된 값 전체(처음 온 사람은 nil). 처음 온 사람에게는 모두 새것이라 띄우지 않습니다.
function News.restore(player: Player, saved: any)
	seen[player] = if saved then math.min(saved.news or 0, List.latest()) else List.latest()
	player:SetAttribute("NewsSeen", seen[player])
end
-- 소식 창을 닫았을 때. 새로 본 것이 있으면 true
function News.read(player: Player): boolean
	if not seen[player] or seen[player] >= List.latest() then return false end
	seen[player] = List.latest()
	player:SetAttribute("NewsSeen", seen[player])
	return true
end
function News.snapshot(player: Player): number? return seen[player] end
function News.leave(player: Player) seen[player] = nil end
return News
