# Stretch Run Squishy

말랑이 협동 게임, 2단계 시제품

둘이 양끝을 잡고 늘려서 옮기는 로블록스 게임입니다. 혼자면 AI 동료가 반대쪽을 잡습니다.

## 실행
1. `MallangiStage2.rbxlx`를 내려받아 로블록스 스튜디오에서 엽니다.
2. F5로 플레이합니다.

| 동작 | 키보드 | 휴대폰 |
|---|---|---|
| 잡기 | E | 화면 안내 누르기 |
| AI와 늘리기 / 붙기 | F (누를 때마다 전환) | 늘려! / 붙어! |
| 놓기 | G | 놓기 |

## 코드 위치
- `src/shared/Catalog.luau`: 말랑이 종류, 초당 수입, 몬스터 이름과 속도
- `src/shared/Rules.luau`: 늘어남, 속도, 강화 비용 계산식
- `src/server/Carry.luau`: 잡기, 놓치기, 배달 판정
- `src/server/Monsters.luau`: 몬스터 추격
- `src/server/Shop.luau`: 코인, 강화, 진열
- `src/client/Avatars.luau`: 친구 아바타 불러오기 (AI 동료, 손님)
- `src/client/`: 화면과 조작
- `build_ui.py`: UI 기본 틀 (색 없음)
- `build_world.py`: 월드의 바닥, 벽, 둥지, 가게 배치

스튜디오의 `ReplicatedStorage > Shared > MallangiConfig` 속성에서 속도, 화폐 이름 등을 바꿀 수 있습니다.

## UI 꾸미기
스튜디오의 `StarterGui > MallangiUI`에서 색, 크기, 위치, 글꼴을 바꿉니다. 코드가 이름으로 찾으므로 **이름(Name)은 바꾸지 마세요.**

## 파일 다시 만들기
아래 명령은 월드와 UI를 처음 상태로 다시 만듭니다. 스튜디오에서 꾸민 내용은 들어가지 않습니다.

    python3 build_world.py
    rojo build default.project.json -o MallangiStage2.rbxlx

## 아직 없는 것
저장(나가면 코인과 수집이 사라짐), 소리, 정식 3D 모델
