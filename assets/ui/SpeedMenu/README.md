# 속도와 상점·도감 HUD 시안

[편집 가능한 Figma 원본](https://www.figma.com/design/SRSTCiBep2GQVhvmmikwJU?node-id=5-66) · [비교 이미지](Preview.png)

Preview.png는 게임에 넣는 합본이 아닌 검토용 화면이다. 개별 PNG 내보내기와 Studio 적용 전이다. 베타 b6f0962의 Hud.client.luau와 Rules.luau를 기준으로 구성했다.

- PC 기준 964 × 128. 상단 Stats 964 × 54. 속도 수치와 단위는 기존 Rules.short와 Fonts.hangul을 사용한다. 수치 Fredoka One 30, 단위 나눔고딕 22.
- Track은 (214, 17)부터 535 × 20. 현재 구간 시작과 목표를 기준으로 채운다. 14단계는 속도 156, 4구역 목표 18, 구간 시작 10이므로 절반이다. 200단계는 30.3조, 200/200이다. 얼굴은 막대 끝을 따라가되 0단계에도 보이게 한다.
- [진행 중](https://www.figma.com/design/SRSTCiBep2GQVhvmmikwJU?node-id=5-69)의 새 도감 항목 3개는 예시다. Badge는 fresh가 0이면 감춘다.
- [최고 단계](https://www.figma.com/design/SRSTCiBep2GQVhvmmikwJU?node-id=5-108)의 알림 없는 ShopButton과 IndexButton은 각각 477 × 65, 시작점 (0,63)과 (487,63). 기존 클릭 동작과 모바일 배치를 유지한다.
- 디자인 선택 전이며 실제 게임 코드와 배포 상태는 변경하지 않았다.
