--!strict
-- 글꼴을 한곳에서 정합니다(쓰임새는 사용자가 준 표를 따름).
-- 표의 글꼴 7개에는 한글이 없습니다. 한글은 로블록스 스토어의 유일한 한글 글꼴인 나눔고딕으로 쓰고,
-- 숫자와 영어는 Fonts.mix로 표의 글꼴을 섞습니다. 주아는 로블록스에 없어 그림(HUD의 큰 글씨, 간판)에만 씁니다.
local Fonts = {}
local NANUM = "rbxassetid://12187361718"
local function built(name: string): string return "rbxasset://fonts/families/" .. name .. ".json" end
local heavy, bold = Enum.FontWeight.ExtraBold, Enum.FontWeight.Bold
Fonts.title = Font.new(NANUM, heavy) -- 제목, 버튼, 강조
Fonts.body = Font.new(NANUM, bold) -- 안내 글, 설명
Fonts.fun = Font.new(built("FredokaOne")) -- 로고, HUD 숫자, 닫기 버튼처럼 숫자나 영어만 있는 곳
Fonts.rank = Font.new(built("LuckiestGuy")) -- ADMIN 같은 영어 칭호
-- 한글 문장 속 숫자와 영어에 쓰는 글꼴. 나눔고딕과 굵기가 맞는 것만 넣었습니다.
-- Cartoon과 Bangers는 숫자만 가늘거나 기울어져 튀어서, 안내문과 이벤트 글은 숫자까지 나눔고딕으로 둡니다.
local LATIN: { [string]: { family: string, weight: number } } = {
	button = { family = built("FredokaOne"), weight = 400 }, -- 버튼, HUD
	run = { family = built("LuckiestGuy"), weight = 400 }, -- 도망쳐 안내
	card = { family = built("Nunito"), weight = 800 }, -- 상점 설명, 카드 정보
	stat = { family = built("Montserrat"), weight = 800 }, -- 수익, 레벨, 개수
}
local SAFE = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }
-- 숫자와 영어 덩어리만 다른 글꼴로 감쌉니다. 쓰는 글씨는 RichText = true여야 합니다
function Fonts.mix(words: string, role: string): string
	local latin = LATIN[role]
	local open = string.format('<font family="%s" weight="%d">', latin.family, latin.weight)
	local out, last = {}, 1
	while true do
		local from, to = string.find(words, "[%w%+][%w%+%./_:,%%%-]*", last)
		if not from or not to then break end
		table.insert(out, (string.gsub(string.sub(words, last, from - 1), "[&<>\"']", SAFE)))
		table.insert(out, open .. string.sub(words, from, to) .. "</font>")
		last = to + 1
	end
	table.insert(out, (string.gsub(string.sub(words, last), "[&<>\"']", SAFE)))
	return table.concat(out)
end
-- 통통한 글씨: 어두운 테두리와 위아래 밝기 차이. 바탕이 투명한 큰 글씨에만 씁니다(작은 본문은 뭉개져 읽기 어려움)
Fonts.SHINE = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(226, 210, 222))
function Fonts.puff(label: any, edge: Color3, thick: number)
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness, stroke.Parent = edge, thick, label
	local shine = Instance.new("UIGradient")
	shine.Color, shine.Rotation, shine.Parent = Fonts.SHINE, 90, label
end
-- Fonts.fun을 쓰는 숫자 옆의 한글 단위(코인, /초). size는 글씨 크기
function Fonts.unit(words: string, size: number): string
	return string.format('<font family="%s" weight="800" size="%d">%s</font>', NANUM, size, words)
end
-- Fonts.fun을 쓰는 글씨 안의 한글(만, 억, 무한)을 나눔고딕으로 바꿉니다
function Fonts.hangul(words: string): string
	return (string.gsub(words, "[\128-\255]+", function(part) return string.format('<font family="%s" weight="800">%s</font>', NANUM, part) end))
end
return Fonts
