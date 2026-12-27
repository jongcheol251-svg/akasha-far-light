class_name FineFoe
extends FineDoll
## 적과 보스의 인형. 몸이 저마다 다르므로 정해진 뼈대가 없다. joint()로 관절을 세우고 put()으로 부위를 붙인다.
## 앞은 +Z, 바닥은 y = 0, 단위는 m. 동작: idle 4장, run 6장, windup 3장(셋째 장이 가장 크게 모은 순간), strike 3장(첫 장이 맞는 순간)

const MOVES := [["idle", 4], ["run", 6], ["windup", 3], ["strike", 3]]

## 0에서 1. 그 동작이 얼마나 나아갔는가
var beat: float = 0.0
## 0에서 TAU. 서 있기와 걷기의 되풀이
var turn: float = 0.0


func start(_variant: Variant, action: String, n: int, count: int) -> FineDoll:
	turn = float(n) / count * TAU
	beat = float(n) / maxi(count - 1, 1)
	_palette()
	_build(action, n)
	return self


## 옆으로 뻗는 반지름, 키(m). 무기와 날개를 모두 담는다
func room() -> Vector2:
	return Vector2(1.0, 1.8)


## 색 표: colors, tones, deeper, weights를 채운다
func _palette() -> void:
	pass


## 그 장면의 자세로 관절을 세우고 몸을 붙인다
func _build(_action: String, _n: int) -> void:
	pass
