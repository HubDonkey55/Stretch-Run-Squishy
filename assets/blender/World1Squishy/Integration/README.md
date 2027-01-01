# 말랑이 연동 자료

검사 기준은 main-wwaih2의 f37b04d10c8b43ff1e7aeb3aa47c4d581e3cb935이다. 아래 데이터는 Claude가 기존 표시 로직에 연결할 때 쓰는 자료다. 실행 코드가 아니며, 현재 게임은 이 파일들을 자동으로 읽지 않는다.

## 변환 확인

원본 assets/blender/export_to_game.py의 FOLDERS에 World1Squishy/FBX가 없다. 이번 검사는 격리된 사본의 assets/blender 바로 아래에 15개 FBX를 넣고 원본 변환기를 실행했다. 모델 데이터 15개가 생성됐다. 실제 통합 시 검색 경로 추가 또는 임시 복사 절차가 필요하다. 모델 폴더의 .blend 파일은 필요하지 않다.

## 좌표와 기준점

- parts.json은 변환된 모델별 정점 수, 몸 중심 및 반지름(스터드), 얼굴과 장식 정점 범위를 기록한다. 좌표는 Roblox 로컬 (-x, z, y), 원점은 바닥 중앙이다. 인덱스는 변환 후 vertices 배열의 1부터 시작하는 순서로 양끝을 포함한다. EditableMesh의 실제 ID와 같다고 가정하지 않는다. 파일을 재수출하고 순서가 바뀌면 재생성한다.
- Pudding, Butter, MelonBread의 JSON은 모델별 정점 순서대로 [u, i, j, k, wi, wj, wk]다. u는 몸 길이 방향의 정규화 위치다. i,j,k는 Jelly의 DETAIL=8 구형 격자 642점 중 해당 방향을 둘러싼 삼각형의 세 점이다. 가중치 합의 오차는 최대 약 0.000001이었다.
- 도감에서 Jelly를 변형 계산용으로 유지하고 원래 모델의 정점에 wi × jelly.moved(i) + wj × jelly.moved(j) + wk × jelly.moved(k)를 같은 로컬 단위로 더하는 방식의 제안이다. 무변형에서는 원형으로 돌아온다. 모델 전체 크기 대신 bodyCenter와 radii를 사용한다. Pudding은 크림과 체리를 윗점에 함께 고정하고 Butter는 얼굴 전체를 앞면 한 지점에 고정한다. 도넛 등 나머지 12종의 변형표는 아직 없다.
- 운반은 별도다. Visuals의 nodes와 SoftBody.draw가 정하는 축, 길이, 떨림, 바닥 제한을 유지한다. u는 기준 길이 위치일 뿐이다. SoftBody의 굽힘·단면 계산은 별도로 연결해야 한다. 버터 얼굴에 길이 배율을 주지 않고 동일 변위를 적용한다. 서버 Carry, Rules.stretch, slipAt 및 경고 UI는 변경하지 않는다.
- 진열은 Looks.display와 Shop, 도감은 SquishView와 Jelly를 확인한다. 기본 얼굴이 이미 있으므로 기존 눈·볼·토핑을 중복 노출하지 않는다. EditableMesh 생성 실패 시 기존 단순 외형으로 복귀하고 모바일 풀 한도를 유지한다.

## 검증이 남은 부분

현재 변환기는 삼각형당 UV 중심의 색을 읽는다. 버터 윗면 문구와 Blender의 미세 요철·반광은 자동 보존되지 않는다. 재질과 문구를 Studio에서 별도 확인한다. 실제 운반·늘림·놓침·배달·도감 누르기·복원·저사양 대체 동작은 Studio에서 아직 실행하지 않았다. 기존 저장 ID 대응은 미확정이다.