--!strict
-- 채팅창에서 칭호가 있는 사람의 닉네임 앞에 칭호를 붙입니다. 칭호와 색은 Shared/Ranks.luau, 누구에게 줄지는 서버(Rank 속성)가 정합니다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local Ranks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Ranks")) :: any
TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
	local source = message.TextSource
	local speaker = source and Players:GetPlayerByUserId(source.UserId)
	local rank = speaker and Ranks[speaker:GetAttribute("Rank") or ""]
	if not rank then return nil end -- 칭호가 없으면 원래 모습 그대로
	local look = Instance.new("TextChatMessageProperties")
	look.PrefixText = string.format('<font color="%s"><b>[%s]</b></font> %s', rank.chat, rank.text, message.PrefixText)
	return look
end
