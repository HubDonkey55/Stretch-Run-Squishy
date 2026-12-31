--!strict
-- 이름표와 채팅창에 붙는 칭호. 누구에게 줄지는 서버(Main.server.luau의 rankOf)가 정하고, 여기에는 모습만 적습니다.
-- 새 칭호를 만들려면 한 줄을 추가하고 rankOf에서 그 이름을 돌려주면 됩니다.
export type Rank = { text: string, light: Color3, deep: Color3, name: Color3, shine: boolean, chat: string } -- chat: 채팅창 칭호의 색
local rgb = Color3.fromRGB
return {
	-- 게임 소유자: 금색
	admin = { text = "ADMIN", light = rgb(255, 238, 178), deep = rgb(222, 170, 62), name = rgb(255, 232, 170), shine = true, chat = "#FFD666" },
	-- 부관리자: 붉은색. 칭호만 있고 권한은 없습니다
	subadmin = { text = "Sub_Admin", light = rgb(255, 186, 186), deep = rgb(214, 66, 70), name = rgb(255, 252, 246), shine = false, chat = "#F26B6B" },
} :: { [string]: Rank }
