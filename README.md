# Stretch Run Squishy

말랑이 협동 훔치기 게임

둘이 양끝을 잡고 늘려서 옮기는 로블록스 게임입니다. 혼자면 AI 동료가 반대쪽을 잡습니다.

## 실행
1. `StretchRunSquishy_버전.rbxlx`를 내려받아 로블록스 스튜디오에서 엽니다.
2. F5로 플레이합니다.

| 동작 | 키보드 | 휴대폰 |
|---|---|---|
| 잡기 | E | 화면 안내 누르기 |
| AI와 늘리기 / 붙기 | F (누를 때마다 전환) | 늘려! / 붙어! |
| 놓기 | G | 놓기 |

## 버전 이름
`X.0.00` 형식입니다. `version.py`의 `VERSION`에서만 바꿉니다.
- `X`: `D` 개발 중, `B` 베타(로블록스에 올려 테스트), `A` 정식
- `0`: 큰 업데이트마다 1씩 늘립니다
- `00`: 핫픽스와 작은 업데이트마다 1씩 늘립니다

예전 번호를 이어 씁니다. v13(= D.0.13) 다음이 `D.0.14`입니다.

## 코드 위치
- `src/client/MeshBody.luau`: Blender로 만든 1구역 말랑이 15종의 늘어나는 몸, 도감에서 만지기, 진열대와 도감 그림
- `src/shared/Catalog.luau`: 말랑이 60종(월드1 베이커리 마을은 흔한 스퀴시 15종), 사전 설명, 몬스터 12종(구역별 3종·행동 패턴), 캐릭터 스킨 12종
- `src/shared/Rules.luau`: 늘어남, 속도, 강화 비용 계산식
- `src/shared/Looks.luau`: 말랑이 모양과 장식
- `src/server/Carry.luau`: 잡기, 놓치기, 배달 판정
- `src/server/Monsters.luau`: 몬스터 추격
- `src/server/Shop.luau`: 코인, 강화, 진열
- `src/client/ModelKit.luau`: Blender 모델을 만들어 나눠 주기 / `Models.client.luau`: 모델 배치와 불빛 / `OpenEffect.luau`: 상자 여는 효과
- `src/models/`: Blender 모델 데이터 (`assets/blender/export_to_game.py`가 만듦)
- `src/client/Avatars.luau`: 친구 아바타 불러오기 (AI 동료, 손님)
- `src/client/Portrait.luau`: 도감과 획득 화면의 말랑이 그림
- `src/client/Effects.client.luau`: 화면 효과와 소리
- `src/loading/`: 로딩창. `Toy3D.luau`는 만지면 움푹 들어가는 3D 말랑이(느낌은 맨 위 `FEEL` 값), `Toy2D.luau`는 3D를 못 쓸 때 나오는 2D 말랑이. 진행률은 `Models.client.luau`가 알려 줍니다
- `src/client/HudArt.client.luau`, `src/hudart/`: HUD의 입체 아이콘, 주아 글씨, 움직임. 그림은 `assets/ui/render_icons.py`와 `pack_images.py`로 만듭니다
- `src/client/SoftBody.luau`: 들고 달리는 말랑이의 이어진 피부. 느낌은 맨 위 `FEEL` 값으로 바꿉니다
- `src/server/Save.luau`: 코인, 속도 단계, 모은 말랑이 저장. 스튜디오에서는 게시된 게임을 열고 게임 설정 > 보안의 API 서비스 접근을 켜야 저장됨(실제 게임과 같은 데이터를 쓰니 주의)
- `src/server/Tutorial.luau`, `src/client/Tutorial.client.luau`: 첫 접속 컷신과 3단계 튜토리얼(단계 판정 / 화면). 스튜디오에서는 저장이 꺼져 있으면 F5마다 나옴
- `src/shared/Goals.luau`, `src/server/Goals.luau`, `src/client/Goals.client.luau`: 오늘의 목표(목록 / 판정과 보상 / 화면)
- `src/shared/News.luau`, `src/server/News.luau`, `src/client/News.client.luau`: 마을 소식(내용 / 어디까지 봤는지 / 창). 게시판 물체는 `build_world.py`의 `NoticeBoard`
- `src/shared/Ranks.luau`, `src/client/Nametag.client.luau`: 칭호와 머리 위 이름표
- `src/client/Stand.client.luau`: 가판대 재질 모습과 바꾸기 버튼. 가격과 보너스는 `src/shared/Rules.luau`의 `STANDS`
- `src/client/SquishView.client.luau`, `Jelly.luau`: 도감에서 모은 말랑이를 크게 띄워 만지기
- `src/client/`: 화면과 조작
- `build_ui.py`: 캔디·베이커리 테마 UI v7.6 (gogang04 제작)
- `build_world.py`: 베이커리 마을·과일 정원·동물 협곡·별빛 동굴 테마 월드, 둥지, 몬스터 집 3곳씩, 가게 배치

스튜디오의 `ReplicatedStorage > Shared > MallangiConfig` 속성에서 속도, 화폐 이름 등을 바꿀 수 있습니다.

## 소리 바꾸기
`SoundService > MallangiSounds`의 각 소리에 `SoundId`를 넣습니다. 비어 있으면 소리가 나지 않습니다. 기본 소리는 모두 로블록스 공식 계정이 올린 것입니다. `ChaseMusic`과 `Death`는 비어 있습니다. `LoadReady`는 로딩이 끝났을 때 나는 소리입니다.

## 화면 효과 세기
`MallangiConfig`의 `ScreenShake`, `SpeedLines`, `SpeedView`를 바꿉니다. 0이면 꺼집니다.

## 불빛 세기
`MallangiConfig`의 `LampPower`를 바꿉니다. 0이면 꺼지고 2면 두 배입니다. 등 하나만 바꾸려면 그 등의 `Lux` 속성을 고칩니다.

## UI 꾸미기
스튜디오의 `StarterGui > MallangiUI`에서 색, 크기, 위치, 글꼴을 바꿉니다. 코드가 이름으로 찾으므로 **이름(Name)은 바꾸지 마세요.**

## 박스 리젠
박스를 가져간 둥지에는 `MallangiConfig`의 `NestRespawn`초(기본 6) 뒤에 새 박스가 놓입니다. 아무도 집지 않은 박스는 `NestRegen`초(기본 600 = 10분)가 지나면 다른 박스로 바뀝니다. 시간은 박스마다 따로 세고, 집었다 놓으면 처음부터 다시 셉니다.

## 개발용 설정
도감에는 모은 말랑이만 보입니다. 게임 소유자와 스튜디오에서는 모두 보입니다(`MallangiConfig`의 `OwnerShowAll`). `DevShowAll`을 켜면 모든 사람에게 다 보입니다.

## 함께 작업할 때
1. 시작하기 전에 `git pull`로 최신 버전을 받습니다. 옛 파일로 덮어쓰면 상대가 고친 내용이 사라집니다.
2. `build_world.py`의 `FLOOR_GRID`, `DEV_SHOW_ALL`, `NestRegen`, 몬스터 집 위치는 지우지 마세요.
3. 올리기 전에 스튜디오에서 F5로 한 번 실행해 주세요. 줄 끝에 `--` 주석을 넣을 때는 닫는 괄호나 `end`가 주석에 묻히지 않게 주의하세요.
4. 등급 박스, 안 집은 박스만 10분 뒤 교체, 도감 전체 공개, 바닥 격자무늬 끄기는 유지하기로 한 내용입니다.

## 파일 다시 만들기
아래 명령은 월드와 UI를 처음 상태로 다시 만듭니다. 스튜디오에서 꾸민 내용은 들어가지 않습니다.

    python3 build_world.py
    rojo build default.project.json -o StretchRunSquishy_버전.rbxlx

버전이 들어간 정확한 둘째 명령은 첫 명령을 실행하면 화면에 나옵니다.

## 아직 없는 것
추격 음악, 로비 일부와 2~4구역의 3D 모델
