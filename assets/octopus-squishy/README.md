# 🐙 문어 말랑이 (복숭아 문어) — 말랑이 물리 데모 · OctopusJelly 모듈

사장님이 보낸 복숭아색 문어 말랑이 사진으로 **늘어나고 만지는 느낌**의 물리 데모(웹)와, 로블록스 《Stretch Run Squishy》에 바로 끼울 수 있는 **`OctopusJelly.luau`** 모듈을 담은 폴더입니다.
기존 게임 코드(`src/`, `build_world.py`, `build_ui.py`, `default.project.json`, `*.rbxlx`)는 **하나도 건드리지 않았고**, `[게시]` 커밋도 만들지 않았습니다. (B.0.24 그대로)

## 들어 있는 파일

| 파일 | 설명 |
| --- | --- |
| `reference.jpg` | 사장님이 보낸 원본 사진 (1024×1024, 복숭아 문어 말랑이 + 민트 배경) |
| `octopus_cutout.png` | 문어만 오려낸 RGBA 컷아웃 (640×640, 부드러운 알파 가장자리, 민트 배경·그림자·우하단 워터마크 제거, 눈의 흰 반짝이는 그대로 유지) |
| `index.html` | **단일 파일** 인터랙티브 데모 (외부 네트워크 없음, 이미지 내장 WebP data URI). PC·휴대폰 브라우저에서 바로 열고, 피클 미니앱으로 그대로 올릴 수 있습니다 |
| `OctopusJelly.luau` | `--!strict` 로블록스 Luau 모듈. 문어 모양 3D `EditableMesh` + 눈/입 장식 + `Jelly.luau` 와 같은 API |
| `README.md` | 이 문서 |
| `preview_*.png` | (로컬 확인용 미리보기 4장: rest / press / stretch / carry — GitHub 에는 올리지 않음) |

## 데모 (`index.html`) 사용법

파일을 브라우저로 열기만 하면 됩니다(서버·인터넷 불필요). 카드뉴스 그대로 예쁘게 보이도록 모바일 세로 화면에 맞췄고, PC 에서는 가운데 560px 기둥으로 보입니다. 상단 `data-wide` 속성이 있어 피클 미니앱 뷰어에서도 그대로 동작합니다.

### 모드 1 · 만지기 · 당기기 (`Jelly.luau` 물리)

| 조작 | 하는 일 |
| --- | --- |
| **톡/꾹 누르기** | 누른 자리가 `DEPTH_START(0.2) → DEPTH_MAX(0.52)` 로 쑥 들어가고, 주변이 `RIM(0.3)` 만큼 둘레처럼 부풀며 몸 전체가 부피를 지키려고 퍼프합니다. 손을 떼면 `SLOW_PART(0.7)` 의 느릿한 복원 + `SPRING(95)` 빠른 복원이 겹쳐 말랑하게 차오릅니다 |
| **끌기 (8px 넘게)** | 톡 누른 채 끌면 `PULL_SIZE(0.44)` 반경이 잡혀 늘어나고, `PULL_MAX(1.5)` 를 넘지 않게 부드럽게 포화됩니다. 놓으면 `PULL_SPRING(95) / PULL_DAMP(5.5)` 로 출렁이며 되돌아오고 `WOBBLE(110)` 로 몸이 좌우로 기웁니다 |
| 모드 알약 **`자동`** | 톡=누름, 끌기=당김 (기본값) |
| **`꾹 누르기`** | 문지르는 동안에도 계속 눌림 (쭉쭉 문질러 누를 수 있음) |
| **`쭈욱 당기기`** | 닿는 순간부터 바로 잡혀 늘어남 |
| **`콕 찌르기`** | 머리·촉수 여러 곳을 번갈아 톡 찌릅니다 |
| **`흔들기`** | 좌우 기울기 + 출렁임 충격을 줍니다 |
| **`원위치`** | 자국·당김·기울기를 모두 초기 상태로 |

* 화면은 WebGL 텍스처 격자(29×29 점, 28×28 칸 = 1568 삼각형)로 그리고, 법선을 계산해 **눌린 자리의 그늘·둘레의 밝은 하이라이트**를 실시간으로 넣습니다. 바닥 그림자는 누르면 넓어지고, 늘어나면 따라 움직입니다.
* WebGL 을 못 쓰는 기기에서는 **Canvas 2D 대비책**으로 같은 격자를 그리고(PNG 이미지를 칸마다 아핀 변환해 이어 붙임, 눌림 그늘은 `source-atop` 그라디언트), 동작은 동일합니다.
* 살아있는 느낌: 아주 느린 숨쉬기 스쿼시 + 촉수 밑단이 살랑 흔들립니다.
* `🔇/🔊` 소리 버튼(기본 끔)을 켜면 Web Audio 로 부드러운 말랑 소리가 납니다(브라우저가 막으면 조용히 넘어감).

### 모드 2 · 들고 달리기 (`SoftBody.luau` 물리)

* 화면 양옆의 **✋ 손잡이**를 잡고 좌우로 늘려서 친구와 같이 들고 다니는 느낌을 냅니다.
* `SoftBody.luau` 의 고리 용수철을 그대로 옮겼습니다: `WOBBLE(210)`, `WOBBLE_DAMP(5.5)`, `SPREAD(620)` 로 이웃 고리로 출렁임이 번지고, 손에 쥔 자리는 `GRIP(0.24)` 로 잘록, 손 바깥은 `TIP(0.2)` 로 볼록합니다.
* **`달리기 출렁임`** 을 켜면 발걸음(`STEP 1.5`)이 양쪽 끝(0.15 ↔ 0.85)을 번갈아 때리며 출렁임이 옆으로 퍼집니다.
* **`놓치기 퉁!`** 은 잠깐 바깥으로 잡아 늘렸다가 냅다 놓아 `SNAP(0.55)` 로 몸 가운데부터 크게 출렁이게 합니다.
* 늘어나면 화면이 **살짝 뒤로 빠져**(자동 줌) 문어가 화면 밖으로 잘리지 않습니다. 가운데 얼굴을 지키는 방식(MeshBody 식)은 아니며, 사진 한 장을 가로로 늘리는 2D 방식입니다.

### 접힌 `탄성 조절` 패널

기본은 닫혀 있고, 펼치면 슬라이더 4개가 나옵니다. 바꾼 값은 즉시 데모에 적용됩니다.

| 슬라이더 | `Jelly.luau` 값 | 설명 |
| --- | --- | --- |
| 탄력 | `SPRING` (기본 95) | 빠르게 되돌아오는 힘 |
| 복원 | `SPRING_DAMP` (기본 7) | 출렁임이 잦아드는 정도 |
| 출렁임 | `WOBBLE` (기본 110) | 좌우로 흔들리는 빠르기 |
| 최대 늘어남 | `PULL_MAX` (기본 1.5) | 잡아당길 수 있는 한도 |

**`Luau FEEL 값 복사`** 버튼은 지금 슬라이더 값으로 아래 형식의 Luau 코드를 클립보드에 복사합니다(클립보드가 막히면 예전 방식으로 복사).

```lua
local FEEL = {
	FINGER = 0.4, DEPTH_START = 0.2, DEPTH_MAX = 0.52, DEPTH_TIME = 0.55, RIM = 0.3, PRESS_SPEED = 16.0, RISE_TIME = 0.85,
	SPRING = 95.0, SPRING_DAMP = 7.0, PULL_SIZE = 0.44, PULL_MAX = 1.5, PULL_SPRING = 95.0, PULL_DAMP = 5.5, WOBBLE = 110.0, WOBBLE_DAMP = 6.0,
}
local SLOW_PART = 0.7
```

## 저장소에서 그대로 가져다 쓴 느낌 값

`src/client/Jelly.luau` (한 글자도 바꾸지 않고 그대로):

```lua
FINGER = 0.4, DEPTH_START = 0.2, DEPTH_MAX = 0.52, DEPTH_TIME = 0.55, RIM = 0.3, PRESS_SPEED = 16, RISE_TIME = 0.85,
SPRING = 95, SPRING_DAMP = 7, PULL_SIZE = 0.44, PULL_MAX = 1.5, PULL_SPRING = 95, PULL_DAMP = 5.5, WOBBLE = 110, WOBBLE_DAMP = 6
SLOW_PART = 0.7
```

`src/client/SoftBody.luau` (들고 달리기):

```lua
GRIP = 0.24, TIP = 0.2, WOBBLE = 210, WOBBLE_DAMP = 5.5, SPREAD = 620, STEP = 1.5, SNAP = 0.55, SAG = 0.16
```

`index.html` 과 `OctopusJelly.luau` 모두 이 값과 계산 순서(고정 서브스텝: Jelly 는 1/60초, SoftBody 는 1/120초)를 그대로 씁니다.

## `OctopusJelly.luau` — 로블록스에 끼우는 방법 (Claude 가 이어서 할 일)

### 무엇을 하나

* `OctopusJelly.FEEL` — `Jelly.luau` 와 같은 누르기·당기기 값 (+ `OctopusJelly.SLOW_PART = 0.7`)
* `OctopusJelly.CARRY_FEEL` — `SoftBody.luau` 와 같은 들고 달리기 출렁임 값
* `OctopusJelly.COLORS` — 사진에서 뽑은 색: 몸 `#F8A699`, 볼터치 `#EF8479`, 눈 `#3B221D`, 반짝이 `#FFFFFF`, 입 링 `#F6B7AC`, 입 안쪽 `#E99084`
* `OctopusJelly.new(parent, plain?)` — `plain` 이 아니면 `EditableMesh` 로 **문어 몸**을 만듭니다. 격자는 `Jelly.luau` 와 같은 642점(고른 공)이고, 점마다 **`shapeOf`** 로 모양을 바꿉니다: 위쪽은 두툼한 돔 머리, 아래쪽(`y < 0.20`)은 **촉수 8갈래**가 방사형으로 퍼진 넓은 밑단(마디 사이는 오목), 바닥은 평평하게 눌러 앉힘. 정점 색은 `attach` 에서 받은 몸 색에 **양쪽 볼 방향 가우시안**으로 `#EF8479` 볼터치를 섞습니다.
* **얼굴 장식**: 진한 갈색 눈 2개(반사율 살짝, `Reflectance = 0.12`) + 흰 네온 반짝이 2개(눈 왼쪽 위) + 오므린 "O" 입(`SpecialMesh` Torus 링 + 안쪽 작은 오목 공). `step` 안에서 표면의 가장 가까운 점(`nearest`)을 따라 매 프레임 `pos[i] + dirs[i] * lift` 로 붙습니다.
* `plain = true`(또는 `EditableMesh` 생성 실패)이면 `plainBody` 로 **공들로 만든 대신 몸**(머리 공 + 촉수 8공 + 눈·입)이 나옵니다. 움푹한 자국은 없지만 누르고 당기는 느낌은 같습니다(`Jelly.luau` 의 plain 과 같은 철학).
* API 는 `Jelly.luau` 와 1:1 호환: `attach(at, radii, color, material, visible)`, `press(key, from, way, look, pulling)`, `move(key, from, way, look)`, `lift(key)`, `step(dt)`, `hide()`, `nearest(p)`, `moved(i)`, `isQuiet()`. 추가로 `getRadii()` 가 있습니다.

### 배선 순서 (기존 코드는 아직 건드리지 않음 — Claude 가 저장소에서 진행)

1. `OctopusJelly.luau` 를 `src/client/OctopusJelly.luau` 로 복사합니다.
2. `src/shared/Catalog.luau` 에 문어 한 줄을 추가합니다. 예시(숫자는 제안값):

   ```lua
   add(1, 3, "octopus", "문어 말랑이", "bun", "", rgb(248, 166, 153), rgb(239, 132, 121), "wobbly",
       "복숭아색 문어 모양 말랑이예요. 여덟 촉수가 쫄깃하게 늘어나요.",
       "문어는 다리가 여덟 개라 팔(八)이 '여덟 팔' 자예요.")
   ```

   * `shape = "bun"` 은 `Looks.luau` 가 모르는 id 일 때의 기본값입니다. 문어는 `OctopusJelly` 가 그리므로 `Looks` 가 따로 그리지 않게 아래 3번에서 갈라 줍니다.
3. `src/client/SquishView.client.luau` 에서 몸을 만들 때 갈라 줍니다:

   ```lua
   local OctopusJelly = require(script.Parent:WaitForChild("OctopusJelly"))

   local function makeBody(id: string, parent: Instance)
       if id == "octopus" then
           return OctopusJelly.new(parent) or OctopusJelly.new(parent, true)
       end
       return Jelly.new(parent) or Jelly.new(parent, true)
   end
   ```

   이후 `attach` / `press` / `move` / `lift` / `step` / `hide` / `nearest` / `moved` / `isQuiet` 호출은 **그대로** 둡니다(같은 API).
   `attach` 에 넘기는 `at` 은 지금 `Jelly` 에 넘기는 그 자리 그대로, `radii` 는 `Vector3.new(2.9, 2.8, 2.9) * kind.scale` 정도를 권합니다(반지름 1 기준 촉수 밑단이 X·Z 로 1.3배까지 퍼지므로 Y 를 살짝 작게). `color` 는 `kind.color`, `material` 은 `Enum.Material.SmoothPlastic`.
4. 문어 얼굴은 **-Z(LookVector) 쪽**을 봅니다. 도감의 `SquishView` 가 카메라 쪽으로 모델을 돌려 세우는 그 자리 그대로 두면 얼굴이 보입니다.
5. `SquishView` 의 눌림/당김 판정(`Jelly.aim`)은 몸을 반지름 1인 공으로 보므로, 문어의 촉수 밑단(반지름 1.0~1.3)을 아주 바깥쪽에서 누르면 살짝 빗나갈 수 있습니다. 밑단까지 잡히게 하고 싶으면 `Jelly.aim` 대신 `OctopusJelly.aim` 에 `radii.X * 1.15` 정도를 넘기거나 `margin` 을 조금 늘리세요.

### 아직 확인하지 않은 것 (로블록스 스튜디오 F5 대기)

* 이 서버 환경에는 로블록스 스튜디오가 없어 **F5 실행으로는 확인하지 못했습니다.** Python 감사로는 문법/블록 균형(`function`/`if`/`for`/`while`/`do` ↔ `end`, 괄호·중괄호, `if … then … else` 표현식 11개 처리, 끝에 `--` 로 삼켜진 `end` 없음)만 통과했습니다.
* 스튜디오에서 봐야 할 것: (1) `EditableMesh` 생성·`CreateMeshPartAsync` 성공 여부, (2) 입의 `SpecialMesh` Torus `Scale` 이 링 모양으로 잘 보이는지, (3) 눈·반짝이의 `CFrame.lookAt` 방향(반짝이가 눈 위 왼쪽 위에 오는지), (4) 촉수 밑단이 바닥에 평평하게 앉는지, (5) F5 에서 누르기·당김 시 얼굴 장식이 표면을 따라오는지.

## 참고: 다른 브랜치 `main-wwaih2` (B.1.04) 의 `MeshBody.luau`

같은 저장소의 다른 브랜치 `main-wwaih2`(친구분들 작업, 최신 `66a75e6`, `B.1.04`)에는 **Blender 모델용 `src/client/MeshBody.luau`** 가 새로 추가되어 있고, `src/shared/Catalog.luau` 에 모델 이름을 적는 `MESH` 표(`mochi = "SquishyCreamBun"` 처럼)와 함께 `assets/blender/World1Squishy/`, `src/models/Squishy*.luau` 를 씁니다. `MeshBody` 는 들고 달릴 때 얼굴(가운데)은 모양을 지키고 양옆만 늘리며, 도감에서 만질 때는 모델 점들이 `Jelly` 의 눌림·당김을 따라가게 합니다.

이 폴더의 `OctopusJelly.luau` 는 **Blender 없이 코드로 문어를 빚는 절차적 버전**입니다. 나중에 문어도 Blender 로 모델을 만들어 `assets/blender/World1Squishy/` 에 FBX 로 넣고 `MESH.octopus = "SquishyOctopus"` 처럼 `Catalog.MESH` 에 올리면, 절차적 `OctopusJelly.luau` 대신 **`MeshBody.luau` + `Catalog.MESH` 길로 바로 붙일 수 있습니다**(그 브랜치가 `main` 으로 합쳐진 뒤에).
이 작업은 `main` 브랜치의 `assets/octopus-squishy/` 에만 올렸고 `main-wwaih2` 는 건드리지 않았습니다.

## 검증한 것 / 못 한 것

**확인함**
* `octopus_cutout.png`: 어두운 배경·민트 배경·체커보드 합성본과 확대 컷으로 가장자리 확인 (민트 헤일로·구멍·눈 반짝이 손실 없음, 촉수 사이 그늘 정리, 워터마크 제외).
* `index.html`: JS 문법 검사(esprima) 통과, 헤드리스 Chromium(Playwright)에서 — WebGL 경로와 WebGL 끈 Canvas 2D 대비책 경로 모두 — 콘솔 오류 0건으로: 누르기(자국·스쿼시), 톡 치기, 촉수 당기기(늘어남·자동 줌·놓고 복원), `콕 찌르기`/`흔들기`/`원위치`, 알약 3종, 소리 버튼, 슬라이더·`Luau FEEL 값 복사`(클립보드+대체 복사), `들고 달리기` 손잡이 드래그·`달리기 출렁임`·`놓치기 퉁!`·`원위치`, 탄성 패널 접기/펼치기, 모바일 세로(390×844)와 PC(1100×760) 화면을 실제로 조작하며 확인.
* `OctopusJelly.luau`: Python 감사(블록 스택·괄호 균형) 통과.

**확인 못 함**
* 로블록스 스튜디오 F5 실행(위 항목), 실제 로블록스 클라이언트 메모리에서 `CreateEditableMesh` 성공 여부, 실기기 터치 감도.
