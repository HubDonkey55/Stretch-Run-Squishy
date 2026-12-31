# 다음 대화용 프롬프트 (2026-12-31 작성)

새 대화를 `C:\Users\Hicom\Stretch-Run-Squishy` 폴더에서 열고 아래 전체를 붙여 넣으세요.

---

Stretch Run Squishy의 1구역 베이커리 작업(v13)을 이어서 해줘. 먼저 `CLAUDE.md`를 읽고 `git fetch`, `git status`, `git diff --stat`으로 상태를 확인해. **v13 작업은 아직 커밋되지 않았고 이 컴퓨터에만 있으니 되돌리거나 덮어쓰지 마.**

## 내가 요청한 것
- 베이커리 월드(1구역)의 모든 물체를 Blender로 만들기. 바닥은 만들지 않기(이미 만든 타일 그림이 있음)
- 가로등 같은 광원 안에 불빛을 넣고 광량을 조절할 수 있게 하기
- 경비원 몬스터 새로 만들기, 상자 모양과 말랑이 오픈 이펙트 새로 만들기
- 게임에서 렉이 심하지 않게 하기
- 몬스터 집은 통과되지 않게 하기
- 결과를 열려 있는 Blender에 띄워 두기

## 끝난 것
- **새 모델 15개** (`assets/blender/`의 `.blend`, `.fbx`, 게임 데이터는 `src/models/`): BakeryAwning, BakeryNest, NestRing, MallangiBox, MallangiLid, CandyLamp, BerryPlanter, BakeryGate, MenuBoard, DenMole, DenCat, DenDog, MonsterDog, MonsterMole, MonsterCat
- **제작 스크립트:** `kit.py`(공용 도구), `make_bakery_set.py`(15개 전부), `show_bakery_world.py`(1구역을 게임 배치대로 Blender에 띄움)
- **게임 코드:**
  - `src/client/ModelKit.luau`(새 파일): 모델을 한 번만 만들어 복제. 등급 색 칠하기
  - `src/client/OpenEffect.luau`(새 파일): 상자 오픈 이펙트
  - `src/client/Models.client.luau`: 모델 배치, 불빛 세기
  - `src/client/Visuals.client.luau`, `src/client/Avatars.luau`, `src/shared/Looks.luau`: 경비원 몬스터, 새 상자
  - `build_world.py`: 1구역 배치, 로비 가로등과 베이커리 소품 교체, 조명, 몬스터 집의 벽
- **불빛:** 가로등 10개와 오븐 2개. 등마다 `Lux` 속성(400 = 밝기 1, 실제 럭스 단위는 아님), 전체 세기는 `MallangiConfig`의 `LampPower`
- **몬스터 집:** 옆벽, 뒷벽, 지붕은 부딪히고 출구 쪽 앞면만 트여 있음. 경비원 머리가 가려지지 않게 높이를 1.2배로 함
- **바닥 타일:** 원본은 `C:\Users\Hicom\OneDrive\Documents\카카오톡 받은 파일\26.12.30\world1_seamless_tile.webp`. 2x2로 반복된 그림이고 오른쪽 아래에 워터마크가 있어서, 깨끗한 한 칸(512x512)만 `assets/textures/world1_seamless_tile.png`로 저장함
- **게임 파일:** `rojo` 7.8.1을 `C:\Users\Hicom\.local\bin`에 설치하고 `MallangiStage2.rbxlx`를 새로 만들었음

## 확인한 것과 확인하지 못한 것
- 확인함: 모델 15개에 구멍 없음, Blender에서 겉모습, 모델끼리 겹침 없음, `rojo build` 성공, Luau의 `end`와 괄호 짝
- **확인하지 못함: 게임 실행.** 스튜디오에서 한 번도 열어보지 않았고 Luau 문법 검사기도 돌리지 않았음

## 남은 일 (순서대로)
1. **스튜디오에서 `MallangiStage2.rbxlx`를 열고 F5로 확인.** 화면 조작 권한을 요청하면 내가 승인할게. 볼 것:
   - 출력 창에 빨간 오류나 `[모델] ... 그리지 못했습니다` 경고가 없는지
   - 상자가 등급 색(일반 흰색, 희귀 연두, 초희귀 파랑, 전설 보라, 신화 노랑)으로 나오고, 둥지에 파묻히거나 뜨지 않는지
   - 상자를 열 때 뚜껑, 반짝이, 스프링클, 고리가 제대로 나오는지
   - 경비원 3종이 앞을 보고 걷고, 잘 때 눈을 감고, 화나면 눈이 빨개지는지
   - 몬스터 집 벽에 막히는지, 몬스터가 집에서 문제없이 나오는지
   - 가로등 불빛과 전체 밝기가 눈부시거나 어둡지 않은지
   - 입구 문과 메뉴판 글씨가 간판 위치에 맞는지, 렉이 없는지
2. 오류를 고치고 다시 확인
3. **바닥 타일 넣기:** 로블록스에 그림을 올려야 하니 올리는 방법을 나한테 알려줘. 번호를 받으면 `build_world.py`의 `FLOOR_TEXTURE`에 넣고 다시 빌드
4. `CLAUDE.md`와 `README.md`를 v13에 맞게 고치기 (예전 문구 "차양은 아직 모델이 없어 1구역에서 뺐다"도 수정)
5. 커밋하고 올리기 전에 나한테 물어보기. 이 파일(`NEXT_PROMPT.md`)은 커밋하지 않기

## 명령 (이 컴퓨터에는 일반 Python이 없어 Blender에 든 것을 씀, Git Bash 기준)
```bash
# 월드 다시 만들기 + 게임 파일
PYTHONUTF8=1 "/c/Program Files/Blender Foundation/Blender 5.3/5.3/python/bin/python.exe" build_world.py
~/.local/bin/rojo.exe build default.project.json -o MallangiStage2.rbxlx

# 모델을 고쳤을 때: 저장 -> 게임 데이터로 변환 (save 뒤에 이름을 적으면 그것만 저장)
"/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b -P assets/blender/make_bakery_set.py -- save
"/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b -P assets/blender/export_to_game.py
```
변환하면 예전 모델 7개(BakeryOven, BakeryPillar, BakeryWall, CakeStand, CupcakeTree, DisplayCase, FlourSacks)의 `src/models/*.luau`도 조금 바뀐다. 지난번에는 반올림 차이로 보고 `git checkout`으로 되돌렸다. 그 모델을 직접 고친 게 아니면 똑같이 되돌리면 된다.

Blender 화면을 다시 띄우려면 Blender MCP로 실행:
```python
D = r"C:/Users/Hicom/Stretch-Run-Squishy/assets/blender"
exec(compile(open(D + "/show_bakery_world.py", encoding="utf-8").read(), "show_bakery_world.py", "exec"), {"KIT_DIR": D, "__name__": "show"})
```
`BakeryWorld` 컬렉션만 새로 만든다. 내 `Cube`, `Light`, `Camera`는 지우지 마.

## 지킬 것
- 답은 한국어로, 결론부터 쉽게. 확인하지 않은 것은 확인했다고 하지 않기
- `CLAUDE.md`의 "사용자가 정한 것"과 "월드 규격" 유지
- 색은 차분한 파스텔. 모델에 형광색이나 Neon을 새로 쓰지 않기
- `default.project.json`과 `MallangiStage2.rbxlx`는 직접 고치지 않고 빌드로 만들기
