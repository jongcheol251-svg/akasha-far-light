class_name Clutter
extends RefCounted
## 지역마다 다른 장식물. 벽과 난간에 바짝 붙은 것(몸이 닿지 않는 자리)과 바닥에 납작하게 깔린 것뿐이라 싸움의 규칙은 바꾸지 않는다.
## 아래쪽 벽의 것은 낮게 만들어 사람을 가리지 않는다. 문 앞은 비운다

const DOOR := 2.6
const GAP := 0.34
## 바닥 무늬의 수(넓이 100㎡마다)
const MARKS := 5.0

var set_of: StageSet
var rng := RandomNumberGenerator.new()
var at: Vector3
var turn: float
var low: bool


static func fill(owner: StageSet, theme: String) -> void:
	var out := Clutter.new()
	if not out.has_method("_" + theme):
		return
	out.set_of = owner
	out.rng.seed = hash([theme, owner._floor.half, owner._floor.area, owner._floor.outer.size()])
	out._walls(theme)
	out._ground(theme)
	owner._flush()


func _walls(theme: String) -> void:
	var floor := set_of._floor
	for loop: PackedVector2Array in [floor.outer] + floor.holes:
		for i in loop.size():
			var a := loop[i]
			var b := loop[(i + 1) % loop.size()]
			var length := a.distance_to(b)
			var along := (b - a) / length
			var inside := Vector2(-along.y, along.x)
			var middle := (a + b) * 0.5 + inside * 0.4
			if not floor.contains(Vector3(middle.x, 0, middle.y)):
				inside = -inside
			var walk := rng.randf_range(0.9, 2.0)
			while walk < length - 0.9:
				var p := a + along * walk + inside * GAP
				walk += rng.randf_range(1.4, 3.2)
				var spot := Vector3(p.x, 0, p.y)
				if floor.doors.any(func(d: Vector2) -> bool: return d.distance_to(p) < DOOR) or not floor.contains(spot, 0.2) or floor.is_wet(spot, 0.2):
					continue
				at = spot
				turn = atan2(inside.x, inside.y)
				low = inside.y < -0.3
				call("_" + theme, rng.randi_range(0, 5))


func _ground(theme: String) -> void:
	if not has_method("_%s_ground" % theme):
		return
	var floor := set_of._floor
	for i in int(floor.area / 100.0 * MARKS):
		for k in 8:
			at = Vector3(rng.randf_range(-floor.half.x, floor.half.x), 0, rng.randf_range(-floor.half.y, floor.half.y))
			if floor.contains(at, 1.0) and not floor.is_wet(at, 1.0):
				turn = rng.randi_range(0, 3) * PI * 0.5
				call("_%s_ground" % theme, rng.randi_range(0, 3))
				break


## x: 벽을 따라, y: 높이, z: 방 안쪽
func _add(size: Vector3, off: Vector3, m: Material, spin: float = 0.0, lean: float = 0.0) -> void:
	set_of._pile(size, at + off.rotated(Vector3.UP, turn), m, turn + spin, lean)


func _flat(size: Vector2, off: Vector2, color: Color, spin: float = 0.0) -> void:
	_add(Vector3(size.x, 0.012, size.y), Vector3(off.x, 0.014 + rng.randf() * 0.004, off.y), StageSet.flat(color), spin)


# --- 스타폴 시티: 짐 상자, 드럼통, 전선, 쓰레기 봉투 ---

func _starfall(kind: int) -> void:
	var metal := StageSet.flat(Color(0.3, 0.33, 0.44))
	match kind:
		0:
			_add(Vector3(0.75, 0.55, 0.5), Vector3(0, 0.28, 0), StageSet.flat(Color(0.46, 0.34, 0.22)))
			_add(Vector3(0.78, 0.07, 0.53), Vector3(0, 0.3, 0), metal)
			if not low:
				_add(Vector3(0.5, 0.4, 0.42), Vector3(0.1, 0.75, 0), StageSet.flat(Color(0.25, 0.38, 0.5)), 0.2)
		1:
			for i in 2:
				_add(Vector3(0.36, 0.62, 0.36), Vector3(-0.22 + i * 0.44, 0.31, 0), StageSet.flat([Color(0.2, 0.42, 0.5), Color(0.55, 0.3, 0.2)][i]), i * 0.5)
				_add(Vector3(0.38, 0.05, 0.38), Vector3(-0.22 + i * 0.44, 0.44, 0), metal, i * 0.5)
		2:
			for i in 3:
				_add(Vector3(0.34, 0.28 + 0.08 * (i % 2), 0.32), Vector3(-0.3 + i * 0.3, 0.15, 0.04 * (i % 2)), StageSet.flat(Color(0.11, 0.12, 0.17)), i * 0.8, 0.15)
		3:
			# 배전함
			_add(Vector3(0.6, 0.4 if low else 0.95, 0.26), Vector3(0, 0.2 if low else 0.48, -0.08), metal)
			_add(Vector3(0.12, 0.06, 0.04), Vector3(0.16, 0.3 if low else 0.8, 0.07), StageSet.light(Color(0.3, 0.9, 0.95), 1.8))
			_add(Vector3(0.12, 0.06, 0.04), Vector3(-0.02, 0.3 if low else 0.8, 0.07), StageSet.light(Color(1.0, 0.35, 0.6), 1.5))
		4:
			_add(Vector3(0.09, 0.09, 1.5), Vector3(0, 0.05, 0.05), StageSet.flat(Color(0.08, 0.08, 0.12)), PI * 0.5)
			_add(Vector3(0.09, 0.09, 1.2), Vector3(0.1, 0.05, 0.18), StageSet.flat(Color(0.5, 0.2, 0.25)), PI * 0.5)
		_:
			_add(Vector3(0.4, 0.5, 0.36), Vector3(0, 0.25, 0), StageSet.flat(Color(0.2, 0.36, 0.3)))
			_add(Vector3(0.46, 0.07, 0.42), Vector3(0, 0.53, 0), metal)


func _starfall_ground(kind: int) -> void:
	match kind:
		0:
			# 지워져 가는 안내선
			for i in 4:
				_flat(Vector2(0.5, 0.12), Vector2(-1.2 + i * 0.8, 0), Color(0.42, 0.38, 0.2))
		1:
			for i in 5:
				_flat(Vector2(rng.randf_range(0.2, 0.6), rng.randf_range(0.15, 0.4)), Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.4, 0.4)), Color(0.07, 0.08, 0.12))
		2:
			_flat(Vector2(1.1, 0.8), Vector2.ZERO, Color(0.12, 0.13, 0.18))
			for i in 4:
				_flat(Vector2(0.9, 0.06), Vector2(0, -0.27 + i * 0.18), Color(0.28, 0.3, 0.4))
		_:
			for i in 3:
				_flat(Vector2(0.24, 0.17), Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9)), Color(0.42, 0.42, 0.46), rng.randf() * TAU)


# --- 오숀: 항아리, 산호, 물풀, 그물 ---

func _ohsone(kind: int) -> void:
	var clay := Color(0.62, 0.42, 0.3)
	match kind:
		0:
			for i in 2:
				var tall := 0.5 if i == 0 else 0.36
				var x := -0.2 + i * 0.44
				_add(Vector3(0.38, tall, 0.38), Vector3(x, tall * 0.5, 0), StageSet.flat(clay.darkened(i * 0.15)), i * 0.4)
				_add(Vector3(0.22, 0.14, 0.22), Vector3(x, tall + 0.07, 0), StageSet.flat(clay.lightened(0.1)), i * 0.4)
				_add(Vector3(0.4, 0.06, 0.4), Vector3(x, tall * 0.6, 0), StageSet.flat(Color(0.2, 0.5, 0.55)), i * 0.4)
		1, 2:
			var tone := [Color(0.95, 0.45, 0.5), Color(0.98, 0.65, 0.35), Color(0.7, 0.45, 0.85)][rng.randi_range(0, 2)] as Color
			for i in 5:
				var tall := rng.randf_range(0.2, 0.42 if low else 0.7)
				_add(Vector3(0.12, tall, 0.12), Vector3(-0.34 + i * 0.17, tall * 0.5, rng.randf_range(-0.1, 0.1)), StageSet.flat(tone.darkened(0.12 * (i % 2))), 0.3 * i, rng.randf_range(-0.25, 0.25))
				_add(Vector3(0.2, 0.09, 0.2), Vector3(-0.34 + i * 0.17, tall, 0), StageSet.flat(tone.lightened(0.2)), 0.3 * i)
		3, 4:
			for i in 7:
				var tall := rng.randf_range(0.25, 0.55)
				_add(Vector3(0.07, tall, 0.05), Vector3(-0.4 + i * 0.13, tall * 0.5, rng.randf_range(-0.1, 0.16)), StageSet.flat(Color(0.16, 0.45 + 0.1 * (i % 3), 0.34)), rng.randf(), rng.randf_range(-0.3, 0.3))
		_:
			# 부서진 돌기둥 토막과 이끼
			_add(Vector3(0.6, 0.34, 0.42), Vector3(0, 0.17, 0), StageSet.flat(Color(0.5, 0.53, 0.5)), 0.2)
			_add(Vector3(0.5, 0.06, 0.36), Vector3(-0.03, 0.36, 0), StageSet.flat(Color(0.25, 0.48, 0.3)), 0.2)


func _ohsone_ground(kind: int) -> void:
	match kind:
		0, 1:
			for i in 7:
				_flat(Vector2(rng.randf_range(0.2, 0.5), rng.randf_range(0.2, 0.5)), Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.6, 0.6)), Color(0.2, 0.34 + 0.05 * (i % 3), 0.25))
		2:
			for i in 5:
				_flat(Vector2(rng.randf_range(0.3, 0.8), rng.randf_range(0.15, 0.3)), Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.4, 0.4)), Color(0.52, 0.47, 0.36))
		_:
			for i in 3:
				_flat(Vector2(0.16, 0.12), Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.7, 0.7)), Color(0.8, 0.72, 0.66), rng.randf() * TAU)


# --- 무툴루스: 고사리, 버섯, 뿌리, 쓰러진 비석, 벌목한 통나무 ---

func _mutulus(kind: int) -> void:
	var wood := StageSet.flat(Color(0.36, 0.25, 0.16))
	match kind:
		0, 1:
			for i in 6:
				var tall := rng.randf_range(0.2, 0.4 if low else 0.62)
				_add(Vector3(0.1, tall, 0.26), Vector3(-0.4 + i * 0.16, tall * 0.45, rng.randf_range(-0.08, 0.12)), MutulusSet.leaf(i + kind), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
		2:
			for i in 3:
				var tall := rng.randf_range(0.16, 0.34)
				var x := -0.3 + i * 0.3
				_add(Vector3(0.08, tall, 0.08), Vector3(x, tall * 0.5, 0), StageSet.flat(Color(0.78, 0.78, 0.66)))
				_add(Vector3(0.28, 0.1, 0.28), Vector3(x, tall + 0.04, 0), StageSet.light(MutulusSet.SHROOM.darkened(0.12 * i), 0.8), i * 0.5)
		3:
			for i in 3:
				_add(Vector3(0.24, 0.22, 1.1 - i * 0.2), Vector3(-0.25 + i * 0.25, 0.1, 0.05), wood, PI * 0.5 + rng.randf_range(-0.4, 0.4), 0.12)
		4:
			_add(Vector3(0.62, 0.34 if low else 0.9, 0.2), Vector3(0, 0.17 if low else 0.42, -0.04), MutulusSet.blocks(), 0.1, -0.16)
			_add(Vector3(0.66, 0.08, 0.26), Vector3(0, 0.36 if low else 0.88, -0.1), MutulusSet.leaf(1), 0.1, -0.16)
		_:
			for i in 3:
				_add(Vector3(1.0, 0.26, 0.26), Vector3(0, 0.13 + (0.24 if i == 2 else 0.0), -0.13 + (0.13 if i == 2 else i * 0.27)), wood)
				_add(Vector3(0.03, 0.18, 0.18), Vector3(0.51, 0.13 + (0.24 if i == 2 else 0.0), -0.13 + (0.13 if i == 2 else i * 0.27)), StageSet.flat(Color(0.72, 0.58, 0.38)))


func _mutulus_ground(kind: int) -> void:
	match kind:
		0:
			# 묻힌 옛길의 돌
			for i in 4:
				_flat(Vector2(rng.randf_range(0.5, 0.8), rng.randf_range(0.4, 0.6)), Vector2(-1.1 + i * 0.72, rng.randf_range(-0.2, 0.2)), Color(0.36, 0.38, 0.31), rng.randf_range(-0.2, 0.2))
		1, 2:
			for i in 7:
				_flat(Vector2(0.16, 0.1), Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.8, 0.8)), [Color(0.42, 0.32, 0.14), Color(0.22, 0.36, 0.14), Color(0.46, 0.26, 0.14)][i % 3], rng.randf() * TAU)
		_:
			for i in 5:
				_flat(Vector2(rng.randf_range(0.2, 0.55), rng.randf_range(0.2, 0.45)), Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.5, 0.5)), Color(0.17, 0.27, 0.12))


# --- 아키츠: 기름통, 석탄, 톱니, 공구 ---

func _akitsu(kind: int) -> void:
	var iron := StageSet.flat(Color(0.3, 0.27, 0.3))
	match kind:
		0:
			for i in 2:
				_add(Vector3(0.4, 0.66, 0.4), Vector3(-0.24 + i * 0.48, 0.33, 0), StageSet.flat(Color(0.55, 0.2, 0.14) if i == 0 else Color(0.36, 0.32, 0.3)), i * 0.4)
				for y: float in [0.18, 0.5]:
					_add(Vector3(0.43, 0.05, 0.43), Vector3(-0.24 + i * 0.48, y, 0), iron, i * 0.4)
		1, 2:
			# 석탄 더미. 틈에서 불씨가 비친다
			for i in 9:
				_add(Vector3.ONE * rng.randf_range(0.16, 0.3), Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(0.06, 0.3), rng.randf_range(-0.14, 0.18)), StageSet.flat(Color(0.1, 0.09, 0.11)), rng.randf() * TAU, rng.randf())
			for i in 2:
				_add(Vector3.ONE * 0.09, Vector3(rng.randf_range(-0.3, 0.3), 0.22, 0.2), StageSet.light(Color(1.0, 0.4, 0.1), 2.0), 0.5)
		3:
			for i in 2:
				for k in 3:
					_add(Vector3(0.62, 0.11, 0.2), Vector3(0.08 * i, 0.07 + i * 0.12, 0), StageSet.flat(Color(0.45, 0.36, 0.28)), k * PI / 3.0 + i * 0.3)
				_add(Vector3(0.2, 0.16, 0.2), Vector3(0.08 * i, 0.1 + i * 0.12, 0), iron)
		4:
			_add(Vector3(0.7, 0.26, 0.34), Vector3(0, 0.13, 0), StageSet.flat(Color(0.6, 0.18, 0.16)))
			_add(Vector3(0.5, 0.06, 0.07), Vector3(0, 0.33, 0), iron)
			_add(Vector3(0.5, 0.05, 0.08), Vector3(0.1, 0.03, 0.26), StageSet.flat(Color(0.62, 0.62, 0.68)), 0.5)
		_:
			for i in 4:
				_add(Vector3(1.1, 0.14, 0.14), Vector3(0, 0.07 + (0.13 if i == 3 else 0.0), -0.12 + (i % 3) * 0.16), StageSet.flat(Color(0.42, 0.38, 0.4)))


func _akitsu_ground(kind: int) -> void:
	match kind:
		0, 1:
			for i in 6:
				_flat(Vector2(rng.randf_range(0.2, 0.7), rng.randf_range(0.2, 0.5)), Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.5, 0.5)), Color(0.08, 0.065, 0.075))
		2:
			for i in 4:
				_flat(Vector2(0.34, 0.12), Vector2(-0.7 + i * 0.46, 0), Color(0.42, 0.32, 0.12), 0.7)
		_:
			for i in 5:
				_flat(Vector2(0.1, 0.1), Vector2(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.7, 0.7)), Color(0.48, 0.4, 0.34), rng.randf() * TAU)


# --- 외우주: 수정, 부서진 석판, 별을 담은 등 ---

func _outer(kind: int) -> void:
	var stone := StageSet.flat(Color(0.34, 0.32, 0.5))
	match kind:
		0, 1, 2:
			var tone := Color(0.62, 0.5, 1.0) if kind < 2 else Color(0.45, 0.85, 1.0)
			for i in 5:
				var tall := rng.randf_range(0.22, 0.42 if low else 0.85)
				_add(Vector3(0.15, tall, 0.15), Vector3(-0.32 + i * 0.16, tall * 0.45, rng.randf_range(-0.08, 0.1)), StageSet.light(tone.darkened(0.12 * (i % 3)), 0.55), 0.6 * i, rng.randf_range(-0.35, 0.35))
		3:
			_add(Vector3(0.7, 0.3 if low else 0.8, 0.16), Vector3(0, 0.15 if low else 0.38, -0.04), stone, 0.0, -0.14)
			for i in 1 if low else 3:
				_add(Vector3(0.42 - 0.1 * i, 0.04, 0.05), Vector3(0, 0.2 + i * 0.16, 0.08), StageSet.light(Color(0.75, 0.7, 1.0), 1.0), 0.0, -0.14)
		4:
			for i in 5:
				_add(Vector3.ONE * rng.randf_range(0.14, 0.32), Vector3(rng.randf_range(-0.45, 0.45), 0.09, rng.randf_range(-0.12, 0.16)), stone, rng.randf() * TAU, rng.randf() * 0.6)
		_:
			_add(Vector3(0.3, 0.12, 0.3), Vector3(0, 0.06, 0), stone)
			_add(Vector3(0.1, 0.34, 0.1), Vector3(0, 0.28, 0), stone)
			_add(Vector3(0.2, 0.2, 0.2), Vector3(0, 0.54, 0), StageSet.light(Color(1.0, 0.92, 0.65), 1.6), PI * 0.25)


func _outer_ground(kind: int) -> void:
	match kind:
		0, 1:
			# 바닥에 새긴 별자리
			var last := Vector2(-0.9, rng.randf_range(-0.4, 0.4))
			for i in 4:
				var next := last + Vector2(0.55, rng.randf_range(-0.5, 0.5))
				var line := next - last
				_flat(Vector2(line.length(), 0.045), (last + next) * 0.5, Color(0.36, 0.34, 0.58), -line.angle())
				_flat(Vector2(0.13, 0.13), next, Color(0.62, 0.6, 0.9), PI * 0.25)
				last = next
		_:
			for i in 4:
				_flat(Vector2(rng.randf_range(0.2, 0.6), 0.05), Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)), Color(0.12, 0.1, 0.22), rng.randf() * TAU)
