--!strict
-- 새 버전이 게시되면 옛 버전 서버에 있는 사람들에게 알립니다. 여기서는 신호만 받고, 알림은 UpdateNotice.client.luau가 띄웁니다.
-- 신호는 두 곳에서 옵니다(로블록스 MessagingService, 주제 "GameUpdate", 내용은 게시 버전 번호).
--   1) 게시 직후 GitHub가 보냄(tools/publish_place.py). API 키에 메시지 권한이 있어야 합니다
--   2) 새 버전 서버가 열릴 때와 그 뒤 몇 분마다 스스로 보냄. 권한이 없어도 됩니다
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TOPIC, AGAIN = "GameUpdate", 300
local Update = {}
function Update.start()
	local mine = game.PlaceVersion
	if mine <= 0 or game.PrivateServerId ~= "" then return end -- 스튜디오에서는 쓰지 않습니다
	local newest = mine
	local function heard(message: any)
		local version = tonumber(message.Data)
		if not version or version ~= version or version > 1e7 or version <= newest then return end
		newest = math.floor(version)
		ReplicatedStorage:SetAttribute("NewVersion", newest)
	end
	task.spawn(function()
		for try = 1, 5 do
			local ok, why = pcall(function() MessagingService:SubscribeAsync(TOPIC, heard) end)
			if ok then break end
			if try == 5 then warn("[업데이트] 알림을 받을 수 없습니다: " .. tostring(why)) end
			task.wait(2 ^ try)
		end
	end)
	task.spawn(function()
		while newest == mine do -- 옛 버전이 된 서버는 더 보내지 않습니다
			pcall(function() MessagingService:PublishAsync(TOPIC, tostring(mine)) end)
			task.wait(AGAIN)
		end
	end)
end
return Update
