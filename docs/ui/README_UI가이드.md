# 🍡 말랑이 협동 게임 (Stretch Run Squishy) — 나노바나나 게임 UI 세트 & 적용 가이드

- 제작: 2026-12-30, Gemini **이미지 모드(Nano Banana 3)**, 2K 해상도, 16:9 / 4:3 지정
- Gemini 대화 URL: `https://gemini.google.com/app/51b6d49c4ca9f90a` (한 채팅에서 "앞 이미지와 같은 아트 스타일"로 이어 그려 톤 통일)
- 코드 근거: `downloads/Stretch-Run-Squishy/src/client/Hud.client.luau`(캔디 UI v2, 1508행), `src/client/Visuals.client.luau`, `src/shared/Catalog.luau`, `src/shared/Looks.luau`, `src/shared/Rules.luau`
- 원본 다운로드 파일: `downloads/Gemini_Generated_Image_*.png`

---

## 1. 산출물

| 파일 | 내용 | 해상도 | 용량 | 비율 | Gemini 원본 파일명 |
|---|---|---|---|---|---|
| `01_main_hud_mockup.png` | 인게임 메인 HUD 목업 | 2720 × 1530 | 6.06 MB | 16:9 | `…_4f82e692c739cb73.png` |
| `02_index_modal.png` | 말랑이 도감 모달 (4×3) | 2336 × 1752 | 5.69 MB | 4:3 | `…_d3f13813723380d8.png` |
| `03_ui_asset_sheet.png` | UI 파츠·아이콘 18종 시트 | 2720 × 1530 | 2.64 MB | 16:9 | `…_52ad75171738a71c.png` |
| `04_squishy_icons_grid.png` | 말랑이 12종 아이콘 시트 | 2336 × 1752 | 4.68 MB | 4:3 | `…_c2cab2f6d98b21e2.png` |
| `05_action_icons.png` | 조작 버튼 액션 아이콘 4종 | 2720 × 1530 | 2.34 MB | 16:9 | `…_cda5d2cceac911e2.png` |

- 전부 **RGBA PNG, 알파 255(불투명)** 원본 그대로.
- `assets_cropped/` — 위 시트에서 **잘라내고(재단) 배경을 투명 처리한 개별 PNG 34장**. Roblox 업로드용.
  - 말랑이 12: `squishy_mochi / dumpling / pudding / butter / jelly / slime / cotton / ice / shaved / star / galaxy / king`
  - UI 18: `ui_btn_cream / ui_btn_green / ui_btn_sky / ui_btn_red / ui_close_x / ui_badge / ui_coin / ui_bolt / ui_shoe / ui_book / ui_star1 / ui_star2 / ui_star3 / ui_lock / ui_coop_hands / ui_bar_frame / ui_needle / ui_ribbon`
  - 액션 4: `ui_action_stretch`(늘려) / `ui_action_grip`(붙어) / `ui_action_release`(놓기) / `ui_action_wait`(동료 대기)

---

## 2. 확정 팔레트 (코드 ↔ 이미지)

| 이름 | HEX | Color3 | 쓰임 |
|---|---|---|---|
| CREAM | `#FFF8E3` | `(255, 248, 227)` | 카드·패널·게이지 하우징·상태 필 |
| CREAM_SOFT / CREAM_DARK | `#FFFDF6` / `#E9D4AE` | `(255,253,246)` / `(233,212,174)` | 카드 그라데이션 |
| INK (자두) | `#3A1230` | `(58, 18, 48)` | 모든 외곽선·글씨 외곽선·게이지 바늘 |
| GREEN | `#59C48D` | `(89, 196, 141)` | 강화 가능 버튼·좋은 늘어남 구간 |
| RED | `#F0422F` | `(240, 66, 47)` | 위험 구간·X 닫기·알림 배지 |
| SKY | `#78CDFF` | `(120, 205, 255)` | 도감 버튼·레벨 필 |
| CHEEK | `#FF86AB` | `(255, 134, 171)` | 볼터치 |
| LIME | `#6EFF6E` | `(110, 255, 110)` | 코인 수치 |
| GOLD | `#FFBE3C` | `(255, 190, 60)` | 전설 등급 |
| 희귀도 일반 / 희귀 / 전설 | `#C8E6C8` / `#6EBEFF` / `#FFBE3C` | `(200,230,200)` / `(110,190,255)` / `(255,190,60)` | 카드 테두리·라벨 |

---

## 3. 이미지별 검수 결과 (직접 열어 확인)

### 01 `01_main_hud_mockup.png` — 인게임 HUD 목업 ✅
반영: 상단 게이지(크림 하우징 + 자두색 스트로크, 초록 좋은 구간 → 빨강 위험 구간, 자두색 바늘), 상태 라벨 `2.4x 쭈욱! 빨라졌어요`, 토스트 `새 말랑이! 푸딩 말랑이 ★★★` + `협동 2배!`, 좌하단 `SPEED 28 / 1.2K 코인 / 초당 +18 / 속도 강화 / 도감 + 빨간 배지 2`, 우하단 `붙어! F` / `놓기 G`, 배경은 두 캐릭터가 모찌 말랑이를 늘리는 디저트 광장.

- **한글 깨짐: 없음.** 위 11개 문자열 전부 정확히 읽힘.
- **코드와 다른 점(목업 연출)**
  1. v2 코드의 속도 카드는 `속도 28`(한글) + `Lv.3` 하늘색 필인데 목업은 `SPEED 28`만.
  2. v2의 코인 카드는 **진한 자두색 카드**에 라임 숫자, 목업은 밝은 배경 위 라임 숫자.
  3. v2의 액션 버튼 문구는 `늘려! F` / `붙어! F` / `놓기 G`(3종)인데 목업은 `붙어! F` / `놓기 G` 2개.
  4. v2 게이지는 `barHousing`(크림) → `barInner`(PEACH 트랙) 안에 초록/주황/빨강 3구간 + 눈 달린 바늘인데, 목업은 초록→빨강 **그라데이션**으로 부드럽게 이어짐(구간 경계가 딱 떨어지지 않음).
  5. 목업 토스트에는 `+4 코인 획득` 보상 문구가 없음.
- 장점: 상업 캐주얼 게임 수준 완성도, 굵은 자두색 아웃라인·캔디 광택·말랑이 표정(볼터치·눈·입)까지 코드 세계관과 일치. 홍보 이미지·스토어 스크린샷 후보.

### 02 `02_index_modal.png` — 말랑이 도감 모달 ✅
반영: 크림 패널 + 자두색 두꺼운 테두리, 헤더 `말랑이 도감 8/12` + 진행 바, 우상단 빨간 `X`, 4×3 12칸 — 1~9칸은 모찌·만두·푸딩·버터·젤리·슬라임·솜사탕·얼음·빙수(이름/희귀도/`+n/초` 모두 Catalog 수치와 일치), 10~12칸은 자물쇠 + 보라 실루엣 + `???` + `4구역`.

- **한글 깨짐: 없음.** 12종 이름·희귀도·수치 전부 정확.
- **코드(v2)와 다른 점**
  1. v2 카드는 **좌상단 구역 칩(`1구역`) + 우상단 희귀도 칩** 구조인데 목업은 희귀도가 카드 하단 이름 아래 알약으로 들어감.
  2. v2 별 표기는 `★★☆`(Rules.MAX_STARS까지 빈 별 포함)인데 목업은 획득 별만 표시.
  3. v2 잠금 카드 문구는 `??? / 미발견 / n구역에서 잡기` 3줄, 목업은 `??? / 4구역`.
  4. v2는 스크롤 그리드(4열, 칸 높이 108px), 목업은 12칸이 한 화면에 꽉 찬 팝업.
- 장점: Catalog 12종의 개성(만두 주름·푸딩 카라멜·젤리 반짝·빙수 딸기·얼음 투명)이 살아 있고, 희귀도 색 테두리 규칙이 코드와 동일. **v2 레이아웃(구역 칩·별/빈별)에 정확히 맞추려면 재생성 1회 권장.**

### 03 `03_ui_asset_sheet.png` — UI 파츠 18종 ✅
완전 분리 배치, 겹침·텍스트·워터마크 없음, 배경 균일(`#FEFEFE`). 버튼 4색, X, 알림 원, 코인, 번개, 날개 신발, 책, 별 1/2/3, 자물쇠, 협동 손, 게이지 프레임, 바늘, 리본 토스트 전부 포함.
- 참고: ①게이지 프레임·리본은 짧아 길게 늘릴 땐 9-슬라이스 필요, ②바늘에 크림색 링 장식이 둘러져 있음(v2 바늘은 눈·볼터치가 붙은 크림 사각형), ③협동 손은 '악수' 형태.

**픽셀 재단 좌표 (2720×1530)**

| # | 파츠 | x1, y1 | x2, y2 | 크기 |
|---|---|---|---|---|
| 1 | 크림 버튼 | 73, 515 | 316, 644 | 243×129 |
| 2 | 초록 버튼 | 365, 515 | 607, 644 | 242×129 |
| 3 | 하늘 버튼 | 656, 515 | 899, 644 | 243×129 |
| 4 | 빨강 버튼 | 948, 515 | 1190, 644 | 242×129 |
| 5 | 빨간 X | 1259, 479 | 1461, 680 | 202×201 |
| 6 | 알림 배지(원) | 1543, 472 | 1758, 687 | 215×215 |
| 7 | 코인 | 1834, 473 | 2049, 686 | 215×213 |
| 8 | 번개 | 2156, 472 | 2309, 687 | 153×215 |
| 9 | 날개 신발 | 2414, 466 | 2632, 693 | 218×227 |
| 10 | 책(도감) | 76, 862 | 313, 1049 | 237×187 |
| 11 | 별1 | 396, 868 | 576, 1043 | 180×175 |
| 12 | 별2 | 662, 894 | 894, 1018 | 232×124 |
| 13 | 별3 | 945, 894 | 1192, 1017 | 247×123 |
| 14 | 자물쇠 | 1274, 845 | 1446, 1065 | 172×220 |
| 15 | 협동 손 | 1530, 872 | 1772, 1039 | 242×167 |
| 16 | 게이지 프레임 | 1817, 911 | 2066, 1001 | 249×90 |
| 17 | 바늘 | 2192, 844 | 2272, 1068 | 80×224 |
| 18 | 리본 토스트 | 2392, 905 | 2652, 1006 | 260×101 |

### 04 `04_squishy_icons_grid.png` — 말랑이 12종 아이콘 ✅
4열 × 3행 정확히 12마리, 텍스트·별·워터마크 없음, 모두 동일한 정면 얼굴 규칙. Catalog `color`/`tip`/`glow`와 색 대응 일치(별빛 발광, 우주 은하수, 왕 금관).
- 아이콘 크기 편차 370~413px → 공통 슬롯에 넣을 땐 `ScaleType.Fit`.
- 밑단은 실제 3D의 납작한 `Skirt` 부품보다 접시/그림자처럼 퍼진 아이콘이 섞여 있음(아이콘용 연출로 자연스러움).

**픽셀 재단 좌표 (2336×1752)**

| # | id | 이름 | x1, y1 | x2, y2 | 크기 |
|---|---|---|---|---|---|
| 1 | `mochi` | 모찌 | 232, 225 | 607, 541 | 375×316 |
| 2 | `dumpling` | 만두 | 732, 211 | 1105, 541 | 373×330 |
| 3 | `pudding` | 푸딩 | 1223, 217 | 1614, 541 | 391×324 |
| 4 | `butter` | 버터 | 1724, 222 | 2110, 541 | 386×319 |
| 5 | `jelly` | 젤리 | 213, 720 | 625, 1054 | 412×334 |
| 6 | `slime` | 슬라임 | 712, 722 | 1125, 1054 | 413×332 |
| 7 | `cotton` | 솜사탕 | 1233, 696 | 1604, 1054 | 371×358 |
| 8 | `ice` | 얼음 | 1727, 707 | 2109, 1054 | 382×347 |
| 9 | `shaved` | 빙수 | 234, 1181 | 604, 1570 | 370×389 |
| 10 | `star` | 별빛 | 719, 1220 | 1120, 1570 | 401×350 |
| 11 | `galaxy` | 우주 | 1234, 1252 | 1603, 1570 | 369×318 |
| 12 | `king` | 왕 | 1733, 1178 | 2102, 1570 | 369×392 |

### 05 `05_action_icons.png` — 조작 버튼 액션 아이콘 4종 ✅
`늘려`(두 손으로 분홍 젤리를 늘림)·`붙어`(두 주먹 맞잡아 당김)·`놓기`(손바닥 활짝 편 손)·`동료 대기`(마주 뻗은 두 손 + 반짝). 흰 장갑 + 자두색 라인. 글자 없음, 순백 배경(`#FEFFFF`).
- 03 시트보다 선 위주(line-art) 톤이라 살짝 가볍지만, 버튼 안 24~32px 크기에서는 오히려 잘 읽힘.

**재단 좌표 (2720×1530)**: stretch `108,628→745,923` · grip `845,574→1321,970` · release `1453,541→1888,989` · wait `1997,591→2612,949`

---

## 4. Roblox Studio 업로드 & 적용

1. Studio → **보기 → 자산 관리자(Asset Manager) → 이미지 → 업로드** (또는 Creator Dashboard → Development Items → Images).
2. `05`·`04`·`03` 원본 또는 `assets_cropped/*.png`(투명본)을 올리고 **Asset ID** 확보.
   - 투명 PNG를 개별로 올리면 `ImageRectOffset` 자르기 없이 바로 쓸 수 있어 관리가 쉽다.
3. 업로드 후 실제 텍스처가 축소되면 좌표를 비율 환산: `좌표 × (실제폭 / 원본폭)`.

```lua
-- ① 시트에서 잘라 쓰기 (03·04·05 원본을 그대로 올린 경우)
local part = Instance.new("ImageLabel")
part.Image = "rbxassetid://<시트ID>"
part.BackgroundTransparency = 1
part.ScaleType = Enum.ScaleType.Crop
part.ImageRectOffset = Vector2.new(73, 515)    -- 위 표의 x1, y1
part.ImageRectSize   = Vector2.new(243, 129)   -- 위 표의 w, h
```

```lua
-- ② 투명 PNG를 파츠별로 올린 경우 (권장)
local icon = Instance.new("ImageLabel")
icon.Image = "rbxassetid://<ui_coin.png ID>"
icon.BackgroundTransparency = 1
icon.ScaleType = Enum.ScaleType.Fit
```

### Hud.client.luau v2의 `ASSET_IDS` 자리 채우기
`src/client/Hud.client.luau` 상단(37행 근처)의 표가 나노바나나 PNG 교체용으로 비어 있다. 대응 파일:

| ASSET_IDS 키 | 넣을 파일 |
|---|---|
| `coin` | `assets_cropped/ui_coin.png` |
| `speed` | `assets_cropped/ui_bolt.png` (또는 `ui_shoe.png`) |
| `book` | `assets_cropped/ui_book.png` |
| `stretch` | `assets_cropped/ui_action_stretch.png` |
| `release` | `assets_cropped/ui_action_release.png` |
| `close` | `assets_cropped/ui_close_x.png` |
| `squishies.<id>` | `assets_cropped/squishy_<id>.png` 12종 (`squishies = { mochi = "rbxassetid://…", … }`) |

```lua
local ASSET_IDS = {
    coin = "rbxassetid://0000000001",
    speed = "rbxassetid://0000000002",
    book = "rbxassetid://0000000003",
    stretch = "rbxassetid://0000000004",
    release = "rbxassetid://0000000005",
    close = "rbxassetid://0000000006",
    squishies = {
        mochi = "rbxassetid://0000000011", dumpling = "rbxassetid://0000000012",
        pudding = "rbxassetid://0000000013", butter = "rbxassetid://0000000014",
        jelly = "rbxassetid://0000000015", slime = "rbxassetid://0000000016",
        cotton = "rbxassetid://0000000017", ice = "rbxassetid://0000000018",
        shaved = "rbxassetid://0000000019", star = "rbxassetid://0000000020",
        galaxy = "rbxassetid://0000000021", king = "rbxassetid://0000000022",
    },
}
```

---

## 5. 9-슬라이스(버튼을 늘려 쓸 때)

```lua
img.ScaleType = Enum.ScaleType.Slice
img.SliceCenter = Rect.new(52, 52, 191, 77)   -- 243×129 버튼, 모서리 52px 고정
```

| 파츠 | 원본 크기 | 권장 SliceCenter |
|---|---|---|
| 버튼 4색 | 243×129 | `Rect.new(52, 52, 191, 77)` |
| X 닫기 | 202×201 | `Rect.new(70, 70, 132, 131)` |
| 게이지 프레임 | 249×90 | 가로 확장용 `Rect.new(48, 0, 201, 90)` |
| 리본 토스트 | 260×101 | 가로 확장용 `Rect.new(75, 0, 185, 101)` |

- 늘어남 게이지는 v2가 `Frame` 3구간 + 눈 달린 바늘로 그리므로, **하우징 배경만** `ui_bar_frame.png`로 바꾸고 기존 `span()` 로직을 유지하는 쪽이 가장 안전.

---

## 6. 배경 처리

- `03_ui_asset_sheet.png`는 배경 `#FEFEFE`, `04_squishy_icons_grid.png`는 `#F9FAF4`, `05_action_icons.png`는 `#FEFFFF` — **불투명 배경**이다.
- Roblox `ImageLabel`에는 크로마키가 없어 사각 Crop 시 모서리 흰 영역이 남는다. 그래서 **`assets_cropped/`의 투명 PNG(테두리 플러드필로 배경 제거, 내부 흰색은 보존)** 를 만들었다. 말랑이 12종·아이콘 18종·액션 4종 모두 파란 배경 합성 검수로 흰 테두리·누끼 오류 없는 것 확인.

---

## 7. 재생성·수정

- 같은 Gemini 채팅에서 이미지를 열고 **"수정사항을 설명하세요"** 로 부분 수정 가능(예: "게이지를 그라데이션 없이 초록/주황/빨강 세 구간으로", "도감 카드 위에 구역 칩 추가, 별은 ★★☆로").
- 전면 재생성 시 `[스타일]`·`[색 팔레트]` 블록과 16:9/4:3, 2K 설정을 그대로 쓰면 톤이 유지된다.
