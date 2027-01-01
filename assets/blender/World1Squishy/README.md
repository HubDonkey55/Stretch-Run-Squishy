# 월드 1 · 베이커리 말랑이 15종

[첫 15종 비교 시안](Collection.jpg) · [Claude 연동 자료](Integration/README.md)

크루아상, 딸기 도넛, 멜론빵과 푸딩은 아래 수정본이 최신이다. 반광과 잔결은 Blender에서 렌더링한 예시다.

![크루아상](Integration/Croissant.jpg)
![딸기 도넛](Integration/BerryDonut.jpg)
![멜론빵](Integration/Melon.jpg)
![푸딩](Integration/Custard.jpg)

## 모델 목록

파일명은 디자인을 구분하는 이름이다. 저장 ID와 연결하지 않았다. 아래 크기는 FBX의 폭 × 깊이 × 높이이며 단위는 스터드다. 비교 이미지에서만 크기를 일부 조정했다.

|등급|외형|개별 FBX|삼각형|크기|
|---|---|---|---:|---|
|일반|크림빵|[CreamBun](FBX/CreamBun.fbx)|1384|2.84 × 2.256 × 1.55|
|일반|우유 식빵|[MilkToast](FBX/MilkToast.fbx)|1404|2.44 × 1.497 × 2.24|
|일반|크루아상|[Croissant](FBX/Croissant.fbx)|2916|3.899 × 1.934 × 1.806|
|일반|프레첼|[Pretzel](FBX/Pretzel.fbx)|2496|2.97 × 1.226 × 2.245|
|일반|딸기|[Strawberry](FBX/Strawberry.fbx)|1788|2.38 × 1.96 × 2.55|
|희귀|딸기 도넛|[BerryDonut](FBX/BerryDonut.fbx)|2988|3.287 × 3.320 × 1.175|
|희귀|딸기 와플|[BerryWaffle](FBX/BerryWaffle.fbx)|1982|2.52 × 2.135 × 2.181|
|희귀|핑크 마카롱|[Macaron](FBX/Macaron.fbx)|1716|2.68 × 2.418 × 1.799|
|희귀|멜론빵|[MelonBread](FBX/MelonBread.fbx)|3000|2.84 × 2.775 × 1.825|
|초희귀|캐러멜 푸딩|[Pudding](FBX/Pudding.fbx)|2904|2.496 × 2.364 × 2.851|
|초희귀|딸기 생크림 케이크|[BerryCake](FBX/BerryCake.fbx)|1998|2.46 × 2.139 × 2.649|
|초희귀|마카롱 붕어빵|[FishMacaron](FBX/FishMacaron.fbx)|2772|3.228 × 1.589 × 1.779|
|전설|레인보우 케이크|[RainbowCake](FBX/RainbowCake.fbx)|2552|2.44 × 2.036 × 2.324|
|전설|딸기 소프트아이스크림|[SoftServe](FBX/SoftServe.fbx)|2166|2.113 × 1.908 × 3.174|
|신화|버터 브릭바|[Butter](FBX/Butter.fbx)|392|3.88 × 1.408 × 1.053|

## 수정한 세 종류

![식빵, 멜론빵, 붕어빵](Revision.jpg)

식빵과 멜론빵은 얼굴을 제외한 몸체가 각각 한 덩어리로 이어진다. 삼각형으로 분할해 검사한 결과 두 몸체 모두 비인접 면끼리 교차한 곳은 0개다. 마카롱 붕어빵은 얼굴 장식 점을 제거하고 꼬리 쪽에 비늘 7개를 배치했다.

## 표정과 변형

![푸딩과 버터의 여섯 상태](Reactions.jpg)

기본, 집기, 늘림, 한계 직전, 배달 성공, 도감 누르기를 비교한 정지 시안이다. 버터는 청록색 MALLOW BUTTER 문구를 사용한다. 1.82배까지 늘린 예시에서 눈과 입의 가로 간격은 유지했다. 실제 늘림 한도와 경고 UI는 기존 게임 설정을 따른다.

## Claude 인계

- B.0.24 main의 f6640ef에서 시작했다. 게임 코드 및 저장 데이터는 변경하지 않았다.
- FBX 15개는 각각 기본 표정이 포함된 단일 메시다. Blender로 다시 불러와 바닥 중앙 원점, 단일 재질, UV, 내장 팔레트와 비다양체 모서리 0개를 확인했다. Blender 정면은 −Y이고 위는 +Z다.
- 표정 변화는 FBX에 애니메이션으로 포함하지 않았다. 게임에서 기존 눈이 중복되지 않게 확인한다. 버터 글자는 팔레트 상단의 UV 영역을 사용하므로 면당 색 한 개로 변환하면 사라질 수 있다. Studio에서 먼저 확인한다.
- 기존 보유품과 새 외형의 대응은 미확정이다. 예를 들어 macaron은 현재 전설이고 새 핑크 마카롱은 희귀다. cake와 icecream도 새 외형의 등급이 달라 이름으로 자동 연결하지 않는다. 사용자 결정 전 Catalog와 기존 ID, 수입은 유지한다.
