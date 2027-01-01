# 🧊 문어 말랑이 왁뿌볼 — 왁스 코팅 부수기 (Wax-Cracking Coating)

《Stretch Run Squishy》용 **왁뿌볼(왁스 코팅 말랑이) 부수기 물리 로직**과 **문어 말랑이 왁뿌볼 인터랙티브 데모**입니다.
바깥의 얇고 바삭한 왁스 껍질을 누르면 **누른 바로 그 자리에서** 자연스럽게 갈라져 떨어지고, 벗겨진 안쪽의 복숭아색 문어 말랑이를 누르면 말랑하게 들어갔다 늦게 차오르며, 잡아당기면 늘어났다 출렁이며 돌아옵니다.

---

## 폴더 구성 (`assets/wax-ball/`)

| 파일 | 설명 |
|---|---|
| `index.html` | 단일 파일 인터랙티브 ASMR 데모 (외부 네트워크 의존 0, 컷아웃 PNG를 data URI로 내장). 모바일 세로 화면 우선. |
| `octopus_cutout.png` | 사용자 제공 사진(민트 배경 + 복숭아 문어)에서 배경·접지 그림자·우하단 워터마크를 제거한 640×640 RGBA 컷아웃. |
| `WaxCoat.luau` | Roblox Luau(`--!strict`) **왁스 코팅 파단 엔진** — 어떤 말랑이에도 붙일 수 있는 재사용 모듈. |
| `OctopusWaxBall.luau` | Roblox Luau(`--!strict`) **문어 말랑이 왁뿌볼** — 절차적 문어 조형 + `Jelly.luau` FEEL 손맛 + `WaxCoat` 껍질을 합친 래퍼. |
| `README.md` | 이 문서. |

---

## 실제 왁뿌볼의 물리 (참고)

왁뿌볼은 말랑이(스퀴시)를 **녹인 왁스에 담갔다 빼서** 표면에 얇은 껍질을 입힌 것입니다(왁스 코팅 구조 설명: 동아사이언스 2026-07 왁뿌볼 기사 등; ASMR 왁뿌볼 깨짐 영상 관찰).

- **두 재료의 성질 차이**: 바깥은 유리처럼 딱딱하게 부서지는 왁스, 안쪽은 천천히 차오르는 말랑이.
- **깨짐은 균일하지 않다**: 손가락이 닿은 곳에 응력이 집중되어 **그 지점에서 방사형으로 금이 퍼지고**, 닿은 면적은 잘게 부서지며 멀어질수록 큰 판으로 남습니다. 격자·원·정형 슬라이스처럼 일정하게 부서지지 않습니다.
- **2단계 분리**: 처음에는 금이 가고 살짝 들떠(기울어) 있고, 다시 누르거나 문지르거나 옆의 말랑이를 주무르면 떨어집니다. 큰 판은 떨어질 때 한 번 더 갈라집니다.
- **파단면의 백화**: 깨진 단면은 응력이 풀리며 분필처럼 하얗게 보입니다(`stress-whitening`).
- **떨어진 조각**: 받침 위에 굴러 떨어져 부딪히며 쌓이고, 큰 조각을 다시 톡 치면 두 동강 납니다.

---

## 깨짐 수학 — 왜 "누른 곳"에서 유기적으로 깨지는가

`index.html`(JS)과 `WaxCoat.luau`(Luau)가 **같은 알고리즘**을 씁니다.

1. **실루엣 폴리곤** — 알파 마스크(256×256)를 무어 이웃 추적으로 윤곽선을 뽑고, 더글라스–피커퍼로 단순화한 뒤(JS 데모는 Chaikin 코너 커팅까지) 왁스 껍질의 시작 폴리곤으로 씁니다. 왁스는 이 실루엣에 정확히 클립됩니다.
2. **임팩트 씨앗점** — 누른 `(x, y)`에 씨앗점을 두고, 반경 `R` 기준 세 고리로 흩뿌립니다.
   - 안쪽 고리(4~6개, `0.42R~0.95R`) → 잘게 부서지는 조각
   - 바깥 고리 1(6~8개, `1.18R~1.62R`) → 중간 크기 조각
   - 바깥 고리 2(4~6개, `1.95R~2.7R`) → 큰 판 (부채꼴로 길게 찢어지는 것 방지)
   - 각도는 매번 난수로 흩어져 **누른 위치가 바뀌면 결과가 완전히 달라집니다.**
3. **보로노이 분할 + 서덜랜드–호지먼 클리핑** — 각 씨앗점의 셀은 다른 씨앗점과의 **수직이등분선 반평면**(`n·x ≤ d`)으로 조각을 반복 클리핑해 만듭니다.
   - 오목한 조각이 반평면에서 두 덩어리로 갈라질 때 생기는 클립선 위의 '다리(bridge)'는 잘라내 여러 단순 폴리곤으로 반환합니다(가느다란 종이 조각 아티팩트 방지).
4. **이음매 일치 톱니(jag)** — 파단면 변(`kind=1`)은 끝점을 사전순으로 정규화한 뒤 **결정적 해시**로 변을 세분화하고 수직 방향으로 밀어 톱니를 만듭니다. 맞닿은 두 조각이 같은 해시를 쓰므로 이음매가 정확히 맞물리고, 기계적인 직선이 사라집니다.
5. **분류** — 셀 무게중심이 임팩트에서 `1.12R` 안쪽이면 `loose`(들뜸: 살짝 기울고 그림자·두께 옆면이 보임), 바깥이면 `cracked`(금 간 채 붙어 있음). 들뜬 조각 중 중심에 가까운 것 일부는 즉시 `detached`(물리 조각)로 떨어집니다.
6. **헤어라인 균열 그래프** — 임팩트에서 출발한 불규칙 폴리라인(방향 랜덤워크 + 곁가지 포크)을 `source-atop`으로 왁스 위에만 그려, 붙어 있는 이웃 판에도 금이 퍼진 것처럼 보이게 합니다.
7. **2단계 분리와 전단 전파** — 들뜬 조각은 다시 누르기/문지르기/주무르기(말랑이 변형 `applyInnerDeform`)에 의해 `loose` 누적치가 차면 떨어지고, 같은 자리에서 다시 갈라지지 않도록 쿨다운을 둡니다.
8. **떨어진 조각 물리** — 중력·공기저항·회전, 받침 트레이 벽·바닥과의 반발(0.3)·마찰, 열별 쌓임 높이(`pile`)로 더미를 만들고, 큰 조각을 톡 치면 임의의 직선으로 다시 클리핑(+톱니)해 두 동강 냅니다.

### 두께 프리셋과 효과

| 프리셋 | 임팩트 반경 `rScale` | 왁스 불투명도 `alpha` | 옆면 두께 | 소리 피치 | 취약도 |
|---|---|---|---|---|---|
| `thin` 얇게 (1겹) | 1.16 (크게 퍼짐) | 0.74 (속이 살짝 비침) | 1.8px / 0.055 | 1.25 (높음) | 1.25 |
| `medium` 보통 (2겹) | 1.00 | 0.86 | 2.5px / 0.095 | 1.00 | 1.00 |
| `thick` 두껍게 (3겹) | 0.84 (작고 단단) | 0.965 (거의 불투명) | 3.3px / 0.145 | 0.78 (낮음) | 0.80 |

### 색 팔레트

`vanilla` 바닐라 크림 `#F6EFE4` · `strawberry` 딸기 우유 `#F8CBD6` · `mint` 민트 소다 `#BEE6DE` · `butter` 버터 레몬 `#FBE8AE` · `lavender` 라벤더 `#DACCF2`

---

## `index.html` — 인터랙티브 데모

- **조작**: 누른 곳이 왁스면 깨지고, 벗겨진 말랑이면 바로 들어가고 당겨지며, 드래그하면 왁스가 벗겨지거나 말랑이가 늘어납니다. 모드 전환 버튼이 필요 없는 통합 조작입니다.
  - 왁스 드래그 → 지나간 길을 따라 벗겨지는 트레일
  - 말랑이 누르기/주무르기 → `Jelly.luau` FEEL 그대로의 눌림·테두리 부풀림·느린 복원, 옆 왁스가 전단으로 들떠 떨어짐
  - 말랑이 당기기 → 잡은 부위가 늘어나고 놓으면 출렁이며 복귀
  - 트레이의 큰 조각 톡 치기 → 다시 두 동강
- **렌더링 레이어**
  1. 배경/받침 트레이(2D 캔버스, 정적)
  2. 변형되는 문어 말랑이 — 컷아웃 사진을 **WebGL 메시(44×44 그리드)** 로 그리고 정점별 변위·음영을 실시간 계산 (WebGL 불가 시 2D 대체 렌더)
  3. 왁스 껍질(오프스크린 2D 캔버스 → 합성): 돔 그라데이션·스페큘러·그레인·베벨, 파단면 흰 백화선, 두께 옆면, 들뜬 조각 그림자, 헤어라인 금, 떨어진 조각·부스러기·잔물결
- **소리(Web Audio)**: 노이즈 버스트 다중 틱(파사삭/뽀각) + 낮은 '뽁' + 트레이 부딪힘 클링크 + 말랑이 누름 소리. `소리 ON/OFF` 버튼. `AudioContext`가 없는 환경에서는 조용히 비활성화됩니다.
- **UI**: 색 스와치 5종, 두께 3종(얇게 1겹/보통 2겹/두껍게 3겹), `새 왁스 입히기`, `소리 ON/OFF`, 실시간 `남은 왁스 N% · 조각 N개`. 모든 버튼 44px 이상.

---

## Roblox Luau 모듈

### `WaxCoat.luau`

```lua
local WaxCoat = require(path.WaxCoat)

local wax = WaxCoat.new(parentInstance, {
    silhouette = octopusOutline,  -- 로컬 XY 평면 폴리곤 {Vector2} (생략 시 타원)
    scale = 1,
    gravity = 55,                 -- 스터드/초^2
    trayY = -3.2,                 -- 조각이 쌓이는 로컬 Y
    shardLimit = 90,
    seed = 20270101,
    useEditableMesh = true,
})

wax:coat("medium", "vanilla")                 -- (프리셋, 색)으로 새로 입힘
wax:pressAt(Vector2.new(0.4, 0.8), 1.0, dt)   -- 반환 "wax" | "loose" | "inner" | "none"
wax:dragAt(pos, delta, dt)                    -- 지나간 자리 벗겨내기(닿은 조각 수 반환)
wax:applyInnerDeform(center, strength)        -- 말랑이 변형 → 옆 왁스 전단 들뜸/파단
wax:step(dt)                                  -- 매 프레임(들뜸 정착 + 조각 물리)
wax:getCoverage()                             -- 남은 왁스 비율 0~1
wax:getShardCount()
wax:setCoating("thick", "strawberry")         -- 색/두께만 바꿈(조각 유지)
wax:hitTest(localPos)
wax:reset()
wax:destroy()
```

- 상수: `WaxCoat.COAT` (thin/medium/thick), `WaxCoat.PALETTE` (vanilla/strawberry/mint/butter/lavender), `WaxCoat.FEEL`.
- 시각화: 조각마다 **EditableMesh**(상면 부채꼴 삼각분할 + 옆면 압출 + 파단면 정점 흰색 백화)를 먼저 시도하고(`AssetService:CreateEditableMesh` → `CreateMeshPartAsync`), 권한/API가 없는 환경에서는 **OBB 방향 맞춤 Part**로 자동 대체합니다.

### `OctopusWaxBall.luau`

```lua
local OctopusWaxBall = require(script.Parent.OctopusWaxBall)

local octo = OctopusWaxBall.new(folder, { size = 4, preset = "medium", color = "vanilla" })
-- 터치: 로컬 XY (model:PointToObjectSpace(hit.Position) → Vector2.new(p.X, p.Y))
octo:pressAt(Vector2.new(x, y), force, dt)   -- "wax" | "loose" | "inner" | "none"
octo:dragAt(Vector2.new(x, y), Vector2.new(dx, dy), dt)
octo:release()
octo:step(dt)
octo:getCoverage()
octo:setCoating("thin", "mint")  -- 새로 코팅
octo:destroy()
```

- 몸통·발 8개·윤기 눈(+흰 캐치라이트)·볼터치·'O' 입을 절차적으로 조립합니다.
- `Jelly.luau`와 동일한 `FEEL` 값(SPRING 95 / SPRING_DAMP 7, RISE_TIME 0.85, SLOW_PART 0.7, PULL_SPRING 95 / PULL_DAMP 5.5, WOBBLE 110 / WOBBLE_DAMP 6, DEPTH_MAX 0.52, PULL_MAX 1.5 …)으로 누름·느린 복원·늘어남·출렁임을 계산하고, 몸통 스쿼시에 맞춰 왁스 옆판에 전단(`applyInnerDeform`)을 전달합니다.
- **`main-wwaih2`의 `MeshBody.luau` 연동**: `MeshBody.luau`에서 이 모듈을 require 해 모델을 만들고, 기존 터치/레이캐스트 입력에서 위 4개 호출(`pressAt`/`dragAt`/`release`/`step`)만 연결하면 됩니다. 좌표는 모델 로컬 XY 평면입니다. 기존 `main`의 `Jelly.luau`(도감 말랑이)와도 FEEL 값이 같아 손맛이 일관됩니다.

---

## 검증 상태

- `octopus_cutout.png`: 어두운 배경/민트 배경 합성으로 모서리·눈 캐치라이트·워터마크 제거를 시각 확인.
- `index.html`: 헤드리스 Chromium(Playwright)에서 실제 렌더 스크린샷 `preview_intact.png` / `preview_cracked.png` / `preview_peeled.png` 촬영·육안 점검. 페이지 오류 0건. (이 환경에 `node` 바이너리가 없어 `node --check` 대신 브라우저 실행으로 문법·런타임을 확인했습니다.)
- Luau 두 파일: 이 환경에 `luau`/`rojo`가 없어 **정적 균형 검사**(`tools/check_luau.py`: 주석/문자열 제거 후 괄호·`function/if/for/while/repeat/do/end/until` 균형)만 통과했습니다.
- **Roblox Studio F5 실구동 검증은 아직 하지 않았습니다.** (EditableMesh 경로는 Studio에서 `CreateEditableMesh` 권한·API 지원 여부에 따라 OBB Part 대체로 동작할 수 있습니다.)
- 기존 《Stretch Run Squishy》 코드(`src/`, `build_world.py`, `build_ui.py`, `default.project.json`, `StretchRunSquishy_B.0.24.rbxlx`)와 `assets/octopus-squishy/` 폴더는 **전혀 수정하지 않았습니다.** 이 커밋은 `assets/wax-ball/` 새 파일만 추가하므로 `.github/workflows/publish.yml`(게시)도 트리거하지 않습니다.
