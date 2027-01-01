# 베이커리 PC HUD와 게임 시계

[Figma 프레임](https://www.figma.com/design/SRSTCiBep2GQVhvmmikwJU?node-id=4-25)

기존 Bakery-HUD-02.png는 이전 합본이다. 새 배치는 BakeryTitle과 PCControls를 각각 사용한다. 제목 아래 키 안내는 독립적으로 배치하거나 숨긴다. 모바일은 둘 다 숨긴다.

|파일|표시 크기(px)|용도|
|---|---|---|
|BakeryTitle.png|158 × 132|크루아상과 제목|
|PCControls.png|236 × 36|E 잡기, F 늘리기, G 놓기|
|ClockSun.png|42 × 42 / 26 × 26|06:00 이상 18:00 미만|
|ClockMoon.png|42 × 42 / 26 × 26|나머지 시간|

프레임 기준 3배로 내보낸 투명 PNG다. ClockPreview는 배치 예시다. 숫자는 기존 Clock.client.luau의 Time을 계속 사용한다. 10분 단위 24시간제와 노출 조건을 유지한다. 시계는 PC 128 × 50, 모바일 82 × 30이다. 숫자 영역은 PC (42,3) 84 × 40, 모바일 (27,1) 54 × 26이다. 가운데 정렬, Fredoka One 27 / 17, 흰색, 외곽선 #25204B, 콜론은 낮 #FFE436 밤 #9AF2FF. 아이콘 위치는 PC (0,3), 모바일 (1,2). 기존 배경과 Orb, Bite는 새 아이콘과 중복 표시하지 않는다. Studio 확인 전이다.
