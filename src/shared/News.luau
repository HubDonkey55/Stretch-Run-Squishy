--!strict
-- 마을 소식 목록. 맨 위가 가장 새 소식입니다. 게시판에는 모두 나옵니다.
-- 새 소식 쓰는 법: 맨 위에 한 덩어리를 추가하고 id를 1 늘립니다. 이미 게시한 id는 바꾸지 않습니다(본 사람을 기억하는 번호).
-- popup = true면 업데이트 뒤 처음 들어온 사람에게 한 번 뜹니다. 작은 수정은 false로 두어 게시판에만 적습니다.
-- 한 줄은 짧게, 한 소식은 3~5줄로 씁니다.
local News = {}
export type Entry = { id: number, version: string, date: string, title: string, popup: boolean, lines: { string } }
News.LIST = {
	{
		id = 12, version = "B.1.04", date = "2027.01.01", title = "경비원들이 돌아왔어요!", popup = true,
		lines = { "베이커리 마을이 예전 모습으로 돌아왔어요", "박스를 열고 말랑이를 쭈욱 늘려 집까지 달려요", "장애물 코스는 잠시 쉬어요", "모아 둔 말랑이와 코인은 그대로예요" },
	},
	{
		id = 11, version = "B.1.03", date = "2027.01.01", title = "장애물 코스가 열렸어요!", popup = true,
		lines = { "베이커리 마을이 장애물 코스로 바뀌었어요", "끝까지 가면 말랑이 한 마리를 만나요", "떨어져도 괜찮아요. 체크포인트에서 바로 이어 해요", "친구와 함께 들어오면 둘 다 보너스!" },
	},
	{
		id = 10, version = "B.1.02", date = "2027.01.01", title = "도감이 더 편해졌어요", popup = false,
		lines = { "도감을 월드별이나 희귀도별로 나눠 볼 수 있어요", "보고 싶은 월드와 희귀도만 골라 볼 수도 있어요", "만져보기에서 말랑이를 빙글 돌려 볼 수 있어요" },
	},
	{
		id = 9, version = "B.1.01", date = "2027.01.01", title = "새 말랑이들이 왔어요!", popup = true,
		lines = { "베이커리 마을 말랑이 15종이 새 모습으로 바뀌었어요", "모아 둔 말랑이와 별은 그대로예요", "마을에 커다란 관람차가 돌아가요", "마을 게시판도 새로 꾸몄어요" },
	},
	{
		id = 8, version = "B.0.27", date = "2027.01.01", title = "시계가 생겼어요", popup = false,
		lines = { "화면 위쪽에서 게임 속 시각을 볼 수 있어요", "밤이 오는 시각을 보고 달빛 박스를 노려 보세요" },
	},
	{
		id = 7, version = "B.0.26", date = "2027.01.01", title = "속도를 더 높이 올려요", popup = false,
		lines = { "속도를 200단계까지 강화할 수 있어요", "속도 막대에서 다음 구역까지 남은 단계를 볼 수 있어요", "2구역부터 몬스터가 더 바짝 쫓아와요" },
	},
	{
		id = 6, version = "B.0.25", date = "2027.01.01", title = "글씨가 말랑말랑해졌어요", popup = false,
		lines = { "제목과 버튼 글씨가 더 귀여워졌어요", "구역 입구에서 추천 속도를 확인해 보세요", "새 구역에 들어서면 이름이 크게 떠요" },
	},
	{
		id = 5, version = "B.0.24", date = "2027.01.01", title = "경비원들이 조금 느긋해졌어요", popup = false,
		lines = { "처음에는 천천히, 속도를 올릴수록 조금씩 빨라져요", "그래도 안쪽 둥지에서는 말랑이를 쭈욱 늘려 주세요!" },
	},
	{
		id = 4, version = "B.0.23", date = "2027.01.01", title = "경비원들이 더 빨라졌어요. 도망쳐!", popup = true,
		lines = {
			"이제 말랑이를 쭈욱 늘려야 도망칠 수 있어요",
			"밤마다 달빛 박스가 한 번 나타나요",
			"매일 들어오면 일일 보상을 받아요",
			"7일째에는 말랑이 선물이 기다려요!",
		},
	},
	{
		id = 3, version = "B.0.22", date = "2026.12.31", title = "마을에 낮과 밤이 찾아왔어요!", popup = true,
		lines = {
			"축제 마을로 바뀌고 딸기 열기구가 생겼어요",
			"웃는 해와 잠자는 달이 하늘에 떠요",
			"상점에서 환생하면 수입이 영원히 1.5배!",
			"가방에서 필요 없는 말랑이를 팔 수 있어요",
			"집으로 버튼을 누르면 내 가게로 슝!",
		},
	},
	{
		id = 2, version = "B.0.21", date = "2026.12.31", title = "마을이 북적북적해졌어요!", popup = true,
		lines = {
			"나갔다 와도 코인과 말랑이가 그대로 있어요",
			"가판대를 돌부터 얼음까지 바꿔 보세요",
			"매일 새로운 목표 3개를 채우고 코인을 받아요",
			"도감에서 모은 말랑이를 꾹꾹 만질 수 있어요",
			"마을 소식은 이 게시판에서 다시 볼 수 있어요",
		},
	},
	{
		id = 1, version = "B.0.15", date = "2026.12.31", title = "베이커리 마을이 문을 열었어요", popup = false,
		lines = { "둘이서 말랑이를 쭈욱 늘려 집까지 옮겨요", "경비원에게 잡히지 않게 조심하세요!" },
	},
} :: { Entry }
function News.latest(): number return News.LIST[1].id end
-- 아직 못 본 소식 중 띄울 것들
function News.unseen(seen: number): { Entry }
	local list = {}
	for _, entry in News.LIST do if entry.popup and entry.id > seen then table.insert(list, entry) end end
	return list
end
return News
