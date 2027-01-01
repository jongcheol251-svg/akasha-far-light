# 트리니티 분리 기체 wing

가슴의 유리 장갑과 금빛 표지, 날개와 분사구, 원본 대검을 옮겼다. 등 뒤로 대검을 비스듬히 얹어 옆에서 보면 날개와 일부 겹친다.

trinity/doll.gd에서 해당 부위와 팔레트를 가져와 FineFoe로 조립했다. Godot preview_fine.gd all로 대기 4장, 이동 6장, 준비 3장, 돌진 3장을 여덟 방향으로 검사했다. 같은 축척 비교는 trinity_wing/trinity_compare.png, 자세 비교는 trinity_wing/poses.png에 있다.

게임 연결 참고 사항

sortie.gd의 Flyer 기본 동작은 windup이다. trine.gd의 합체 돌진에서는 위치와 회전만 갱신하며 strike 전환을 찾지 못했다. 실전에서는 준비 자세로 이동할 수 있다. game은 수정하지 않았다.
