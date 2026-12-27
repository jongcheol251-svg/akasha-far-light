class_name TallHero
extends FineHero
## 4등신 모험가의 뼈대. 2026-12-28부터 만드는 doll.gd는 이것을 이어받는다. 키는 신발부터 머리끝까지 1.8m 안팎


func _init() -> void:
	tall = true


## 그림 한 칸에 들어갈 크기(m): 옆으로 뻗는 반지름, 발에서 머리 위 무기까지. 잘린다는 검사가 나오면 넓힌다
func room() -> Vector2:
	return Vector2(1.7, 2.3)


## 이 머리 크기에 맞는 머리 위의 한 점. yaw는 앞에서 왼쪽으로 돈 각도, down은 정수리에서 내려온 각도
static func skull(yaw: float, down: float, r: float = 0.215) -> Vector3:
	return _skull(yaw, down, r, 0.205)
