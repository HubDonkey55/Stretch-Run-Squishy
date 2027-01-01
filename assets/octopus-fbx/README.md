# 🐙 문어 말랑이 3D 모델 (`Octopus.fbx`)

《Stretch Run Squishy》 월드 1 말랑이 규격(`assets/blender/World1Squishy/README.md` + `assets/blender/export_to_game.py`, `main-wwaih2` `B.1.04`)에 맞춰 만든 **복숭아색 문어 말랑이** 3D 모델입니다.
얼굴(반짝이는 눈 + 흰 글린트, 발그레한 볼, 오므린 입)을 포함한 **단일 메시**이고, 팔레트 그림이 FBX 안에 **내장**되어 있습니다. 같은 폴더의 `SquishyOctopus.luau`는 이 FBX를 `export_to_game.py`와 같은 규칙으로 미리 변환해 둔 파일이라, Blender 없이도 바로 게임에 넣어 볼 수 있습니다.

![미리보기](preview_sheet.png)

---

## 폴더 구성 (`assets/octopus-fbx/`)

| 파일 | 크기 | 설명 |
|---|---:|---|
| `Octopus.fbx` | 107,505 B | **본체**. FBX 7.4 바이너리(Blender FBX IO 레이아웃), 삼각형 3,150개, 단일 메시 + 단일 재질 + UV + 내장 팔레트 PNG |
| `OctopusWaxShell.fbx` | 93,629 B | **왁스 코팅 껍질**. 문어를 약 0.10스터드 두께로 감싼 크림색 껍질(삼각형 2,576개). 같은 원점·축·재질 구성, 같은 팔레트의 크림 구간(40–47열) 사용 |
| `Octopus.glb` | 77,984 B | glTF 2.0 바이너리(팔레트 내장). 미리보기·범용 뷰어·웹용 |
| `Octopus_palette.png` | 6,769 B | 512×192 RGBA 팔레트 아틀라스(FBX 안에도 같은 바이트가 내장됨) |
| `SquishyOctopus.luau` | 56,075 B | `export_to_game.py` 규칙으로 미리 변환한 모델 데이터(`src/models/SquishyOctopus.luau`로 복사해 바로 사용) |
| `preview_sheet.png` | — | 정면(−Y) · 3/4 · 오른쪽(+X) · 뒤(+Y) 4면 렌더(FBX 실데이터로 렌더) |
| `preview_wax_shell.png` | — | 왁스 껍질 미리보기(문어 단독 / 껍질 반투명 합성 / 껍질 단독) |
| `README.md` | — | 이 문서 |

---

## 규격 요약

| 항목 | `Octopus.fbx` | `OctopusWaxShell.fbx` |
|---|---|---|
| 삼각형 | 3,150 | 2,576 |
| 정점 | 1,591 | 1,290 |
| 크기 (X × Y × Z, stud) | **2.73 × 2.75 × 2.24** | 2.94 × 2.98 × 2.35 |
| 바운드 min | (−1.3649, −1.4832, 0.0000) | (−1.4704, −1.5952, 0.0000) |
| 바운드 max | (+1.3649, +1.2669, +2.2400) | (+1.4704, +1.3823, +2.3450) |
| 원점 | 바닥 한가운데 (min Z = 0) | 같음 |
| 축 | **+Z 위, 정면 −Y** (Blender 기준) | 같음 |
| 재질 | 1개 (`OctopusMat`, Phong) | 1개 (`WaxShellMat`, Phong) |
| 텍스처 | `Octopus_palette.png` 내장(UV 1개 레이어) | 같은 팔레트 내장(크림 40–47열) |
| 위상 | 비다양체 모서리 0 · 경계 모서리 0 · 퇴화 삼각형 0 · 3,150면 모두 바깥면 | 비다양체 0 · 경계 0 · 퇴화 0 · 2,576면 모두 바깥면 |

- **메시 구성**: 몸통+문어다리 8개가 한 덩어리로 이어진 물결형 셸(2,576 삼각형), 눈 2개(각 120), 눈 글린트 4개(각 28), 입술 토러스(168), 입 안 점(54). 모두 한 메시(`Octopus`)의 한 재질 안에 들어 있습니다. 얼굴 부품은 몸통과 따로 닫힌 셸이지만 서로 겹쳐 박혀 있어 틈·구멍이 보이지 않습니다(기존 베이커리 15종과 같은 방식).
- **색**: `Octopus_palette.png` 아래 띠(세로 가운데 v = 0.16, 기존 `Bakery.png`와 같은 위치)의 64칸(한 칸 8px) 팔레트를 UV로 가리킵니다.
  - 0–39열: 문어 색 램프(연한 복숭아 → `#EFA598` 기준색 → 진한 복숭아 → 장밋빛 볼 `#E37065`). 꼭대기 하이라이트, 아래쪽 그늘, 다리 사이 골의 어두운 정도, 볼 홍조가 모두 이 한 줄 램프로 표현됩니다.
  - 40–47열: 왁스 껍질용 크림 램프(`#E9DCC6` → `#FDFAF4`, 가운데 값이 `#F6EFE4` 부근)
  - 48–50열: 눈(어두운 갈색-black `#2A1714` 계열), 52–53열: 글린트 흰색, 56–57열: 입술 연분홍, 60–61열: 입 안쪽 진분홍
  - 위쪽 영역(행 0–119)은 장식용 라벨("PEACH OCTOPUS")이며 UV는 쓰지 않습니다.
- **FBX 구조**: Blender FBX IO가 쓰는 7.4 바이너리 레이아웃 그대로입니다. `GlobalSettings`는 Y-up(+Y), `Model`에 `Lcl Rotation = (−90°, 0, 0)`, `Lcl Scaling = 100`이 들어 있어, **Blender로 다시 불러오면 +Z 위 · 정면 −Y · 1단위=1스터드 좌표가 그대로 복원**됩니다(기존 15종 FBX와 동일한 방식). 팔레트는 `Video.Content`(PNG 바이트) + `RelativeFilename = Octopus_palette.png`로 내장했습니다.

---

## 사용 방법

### 1) Blender에서 열기 / 내보내기
- `File > Import > FBX`로 `Octopus.fbx`를 불러오면 내장 팔레트가 텍스처로 함께 들어오고, 15종과 같은 축·원점·크기로 섭니다. `Octopus_palette.png`도 같은 폴더에 있으니 필요하면 외부 이미지로 연결해도 됩니다.
- **`export_to_game.py`로 직접 변환하려면**: `Octopus.fbx`를 `assets/blender/World1Squishy/FBX/`에 복사한 뒤
  `blender -b -P assets/blender/export_to_game.py Octopus`
  → `src/models/SquishyOctopus.luau`가 새로 만들어집니다(이 폴더 위치는 `export_to_game.py`의 `FOLDERS`에 `World1Squishy/FBX`로 이미 포함되어 있음). 이 폴더의 `SquishyOctopus.luau`가 바로 그 결과물입니다.

### 2) Roblox Studio에 넣기 (스크립트 없이)
- Studio의 **Import 3D**(또는 Asset Manager > Bulk Import)로 `Octopus.fbx`를 넣으면 임베디드 팔레트가 텍스처로 함께 들어옵니다. MeshPart 크기는 원본 기준 `2.73 × 2.24 × 2.75`(Roblox X·Y·Z)이고, 1스터드 = 1단위입니다.
- 왁스 껍질은 `OctopusWaxShell.fbx`를 같은 방식으로 넣어 원점을 맞춰 겹쳐 두면 됩니다.

### 3) 코드 연결 (`main-wwaih2` `B.1.04` 기준)
`src/client/MeshBody.luau` + `src/client/ModelKit.luau`는 `Catalog`의 `mesh` 이름으로 `ReplicatedStorage.Shared.Models`(= `src/models`)에서 모델 데이터를 찾습니다. (`default.project.json`의 `"Models": { "$path": "src/models" }`)

1. 이 폴더의 `SquishyOctopus.luau`를 **`src/models/SquishyOctopus.luau`**로 복사합니다.
2. `src/shared/Catalog.luau`의 `MESH` 표에 한 줄 추가:
   ```lua
   local MESH: { [string]: string } = {
   	mochi = "SquishyCreamBun", steambun = "SquishyPretzel", dumpling = "SquishyStrawberry", bread = "SquishyMilkToast", croissant = "SquishyCroissant",
   	donut = "SquishyBerryDonut", cake = "SquishyBerryWaffle", egg = "SquishyMelonBread", paw = "SquishyMacaron",
   	icecream = "SquishyFishMacaron", cheesecake = "SquishyBerryCake", pudding = "SquishyPudding",
   	jellybear = "SquishySoftServe", macaron = "SquishyRainbowCake", golddumpling = "SquishyButter",
   	octopus = "SquishyOctopus", -- ← 추가
   }
   ```
3. 말랑이 등록 (`Catalog.luau`의 `add(구역, 등급, id, 이름, 모양, 장식, 몸 색, 포인트 색, 느낌, 설명?, 공부?)`). 예:
   ```lua
   add(1, 3, "octopus", "문어 말랑이", "bun", "cap", rgb(239, 165, 152), rgb(232, 124, 114), "wobbly",
   	"여덟 다리를 폴짝이며 기어 다니는 복숭아색 문어 말랑이예요.",
   	"문어는 팔마다 흡반이 두 줄씩 있어요.")
   ```
   - 모양(`shape`)·장식(`deco`)은 모델을 못 그릴 때의 대체 도형(`Looks.luau`)에만 쓰이므로 아무 값이나 괜찮습니다. 얼굴이 이미 모델에 있으니 `deco`는 붙이지 않는 것을 권합니다.
   - 저장 데이터 호환을 위해 `id`는 다른 말랑이와 겹치지 않는 새 이름(`octopus`)을 썼습니다.
4. `MeshBody.luau`가 `Catalog`의 `mesh`를 보고 자동으로 `ModelKit.get("SquishyOctopus")` / `ModelKit.live(...)`로 그립니다. 얼굴이 가운데(±X 대칭)에 있어 `CORES` 보정은 필요 없습니다.
   - `ModelKit.luau` 주석대로, 정식 출시 때는 게임 설정에서 **Mesh / Image API**를 켜거나 업로드한 MeshPart로 바꿔야 합니다.

---

## 검증 노트 (이 환경에서 한 것 / 못 한 것)

**확인한 것**
- FBX를 직접 다시 파싱해 왕복 대조: 정점 1,591 · 삼각형 3,150 · 코너 법선(단위 길이) · UV · 내장 PNG 바이트가 원본 데이터와 **모두 일치**.
- 위상 검사: 비다양체 모서리 0 · 경계 모서리 0 · 퇴화 삼각형 0 · 모든 삼각형이 법선 방향(바깥면)과 일치. 왁스 껍질도 동일 검사 통과, 문어 표면과의 최소 여유 ≈ 0.10스터드(바닥 z=0 접점 제외).
- `SquishyOctopus.luau`: 56,075바이트(< 199,000), `]==]` 5번, `ModelKit.luau`와 같은 방식으로 디코드해 1,612정점 · 3,192면 · 1,455법선 · 35색 모두 유효, 퇴화 면 0, 면 색과 저장 법선 일치. 크기 `(2.7298, 2.24, 2.7501)`, 중심 `(0, 1.12, −0.1081)`(Roblox Y-up 기준).
- `Octopus.glb`: 구조 파서 + `trimesh`로 로드 확인(watertight, winding 일관, 텍스처 512×192 내장).
- **독립 FBX 로더 `assimp`로도 로드 확인**: `Octopus.fbx` = 1메시/1재질/3,150면/1,591정점/UV 1세트, `OctopusWaxShell.fbx` = 1메시/1재질/2,576면, `Octopus.glb` = 3,150면. 크기 272.98 × 224 × 275.01(FBX 단위, Y-up)으로 기존 `CreamBun.fbx`(284 × 155.04 × 225.6)와 같은 축·스케일 규약입니다.
- 미리보기 그림들은 **실제 `Octopus.fbx` / `OctopusWaxShell.fbx`를 다시 읽어** 만든 삼각형·법선·UV·팔레트로 렌더했습니다. `SquishyOctopus.luau`도 디코드한 데이터로 따로 렌더해 색·방향을 확인했습니다.

**이 환경에서 못 한 것 (직접 확인 필요)**
- **Blender GUI/명령줄 import 실물 확인**: 이 작업 환경에는 Blender(`bpy`)가 설치되지 않아(파이썬 3.12용 wheel 없음) Blender로 직접 불러오는 것은 실행하지 못했습니다. FBX 레이아웃은 `World1Squishy/FBX/CreamBun.fbx`·`Butter.fbx`·`MelonBread.fbx`를 그대로 본떠 만들었고, 같은 파서로 왕복이 맞는 것까지 확인했습니다.
- **Roblox Studio `F5` 실행 확인**: Studio Import 3D / `ModelKit` 실기동은 이 환경에서 돌려보지 못했습니다. `SquishyOctopus.luau`를 `src/models`에 넣고 Studio에서 한 번 확인해 주세요.
- 색은 사진(`#EFA598` 계열 복숭아, 볼 `#E87C72`, 눈 `#2A1714`)을 기준으로 팔레트로 재현한 것이며, 조명에 따른 명암은 게임 조명이 담당합니다.
