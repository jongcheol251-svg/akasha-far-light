# 트리니티 분리 기체 arm

원본 양 어깨와 팔꿈치를 옮기고 쌍포의 두 포신을 좌우에 나눴다. 작은 머리에는 외눈을 달았다. 정면 돌진에서는 포신이 짧게 보인다.

trinity/doll.gd에서 해당 부위와 팔레트를 가져와 FineFoe로 조립했다. Godot preview_fine.gd all로 대기 4장, 이동 6장, 준비 3장, 돌진 3장을 여덟 방향으로 검사했다. 같은 축척 비교는 trinity_wing/trinity_compare.png, 자세 비교는 trinity_wing/poses.png에 있다.

게임 연결 참고 사항

sortie.gd의 Flyer 기본 동작은 windup이다. trine.gd의 합체 돌진에서는 위치와 회전만 갱신하며 strike 전환을 찾지 못했다. 실전에서는 준비 자세로 이동할 수 있다. game은 수정하지 않았다.
