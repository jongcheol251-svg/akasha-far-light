class_name GuardLook
extends Node3D
## 막기의 모습. 모험가마다 제 능력으로 막는다. 겉모습만 맡고 막는 규칙은 Hero가 정한다.
## 앞만 막는 사람은 앞에, 온몸을 막는 사람은 둘레에 그려서, 보이는 곳이 곧 막는 곳이다.
## +Z가 바라보는 쪽이다. 둘레를 막는 모양은 몸을 돌려도 따라 돌지 않는다

const RISE := 0.13
const FALL := 0.12
const FLASH := 0.24
## 막아 냈을 때 튀는 조각의 색
const CHIPS := {
	"lisha": Color(1.0, 0.85, 0.5), "boden": Color(0.8, 0.8, 0.85), "sirius": Color(1.0, 0.8, 0.35), "bryn": Color(0.45, 0.8, 0.35),
	"baekha": Color(0.6, 0.95, 1.0), "onyx": Color(0.45, 0.8, 1.0), "pebbles": Color(0.8, 0.58, 0.34), "louis": Color(0.5, 0.95, 1.0),
	"robin": Color(0.6, 0.95, 0.95), "florain": Color(1.0, 0.95, 0.85),
}

static var _made: Dictionary = {}
static var _paint: ShaderMaterial
static var _rng := RandomNumberGenerator.new()

var kind: String = ""
var around: bool = false
var up: bool = false
var grown: float = 0.0
var flash: float = 0.0
## 둘레를 도는 모양의 각도. 0이 아니면 규칙이 정한 각도를 그대로 따른다
var turn: float = 0.0
var _parts: Array[Dictionary] = []
var _buffer: PackedFloat32Array
var _last: float = 1.0


## kind가 바뀌면(정령 교대 등) 새로 짠다. half는 막는 각도의 절반(라디안)
func shape(next: String, half: float, extra: int = 0) -> void:
	var key := "%s %.2f %d" % [next, half, extra]
	if key == kind:
		return
	kind = key
	around = half >= PI - 0.01
	for part in _parts:
		(part["node"] as Node).queue_free()
	_parts.clear()
	_rng.seed = hash(key)
	match next:
		"lisha": _add("rainbow", half)
		"boden": _add("mosaic", half)
		"sirius": _add("plates", half, {"spin": 0.5})
		"bryn": _add("briar", half)
		"baekha": _add("qi", half, {"arg": extra})
		"onyx": _add("water", half)
		"pebbles": _add("stone", half)
		"louis":
			_add("sparks", half)
			_add("gear", 0.6, {"at": Vector3(-0.12, 0.92, 1.12), "roll": 2.6, "arg": 10})
			_add("gear", 0.36, {"at": Vector3(0.78, 0.5, 0.92), "yaw": 0.6, "roll": -4.3, "arg": 7})
		"robin": _add("ripple", half)
		"florain":
			_add("lid", 0.62, {"at": Vector3(0, 0.82, 1.0)})
			_add("steam", half)
	_apply()


func _add(what: String, size: float, more: Dictionary = {}) -> void:
	var key := "%s %.2f %d" % [what, size, more.get("arg", 0)]
	if not _made.has(key):
		_buffer = PackedFloat32Array()
		if more.has("arg"):
			call("_" + what, size, more["arg"])
		else:
			call("_" + what, size)
		_made[key] = Voxel._pack(_buffer)
		_buffer = PackedFloat32Array()
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://scripts/look/voxel_guard.gdshader")
	var node := MultiMeshInstance3D.new()
	node.multimesh = _made[key]
	node.material_override = _paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 6))
	node.position = more.get("at", Vector3.ZERO)
	node.rotation.y = more.get("yaw", 0.0)
	add_child(node)
	_parts.append({"node": node, "spin": more.get("spin", 0.0), "roll": more.get("roll", 0.0)})


## 공격을 막아 낸 순간: 하얗게 빛나고 살짝 부풀며 조각이 튄다
func struck(parent: Node3D, at: Vector3, dir: Vector3) -> void:
	flash = 1.0
	if _last < 0.07:
		return
	_last = 0.0
	Plume.scatter(parent, at + dir * 1.1 + Vector3(0, 0.8, 0), 16, 0.22, CHIPS.get(kind.get_slice(" ", 0), Color.WHITE), 5.5, 0.13)


func _process(delta: float) -> void:
	_last += delta
	if not up and grown <= 0.0:
		visible = false
		return
	visible = true
	grown = minf(grown + delta / RISE, 1.0) if up else maxf(grown - delta / FALL, 0.0)
	flash = maxf(flash - delta / FLASH, 0.0)
	if around:
		global_rotation = Vector3(0, turn, 0)
	scale = Vector3.ONE * (1.0 + 0.1 * flash)
	for part in _parts:
		var node: Node3D = part["node"]
		node.rotation.y += part["spin"] * delta
		node.rotation.z += part["roll"] * delta
	_apply()


func _apply() -> void:
	for part in _parts:
		var node: MultiMeshInstance3D = part["node"]
		node.set_instance_shader_parameter("grow", grown)
		node.set_instance_shader_parameter("flash", flash if Actor.flash_enabled else flash * 0.3)


# --- 조각 쌓기 ---

## order: 돋아나는 차례, sway: 흔들리는 폭, beat: 박자, life: 빛의 일렁임(1을 넘으면 떠오르는 조각)
func _dot(at: Vector3, size: float, color: Color, order: float = 0.0, sway: float = 0.0, beat: float = 0.0, life: float = 0.0) -> void:
	_buffer.append_array(PackedFloat32Array([size, 0, 0, at.x, 0, size, 0, at.y, 0, 0, size, at.z, color.r, color.g, color.b, 1, order, sway, beat, life]))


static func _way(turned: float) -> Vector3:
	return Vector3(sin(turned), 0, cos(turned))


## 리샤: 방패에서 번져 나온 무지갯빛 벽
func _rainbow(half: float) -> void:
	const U := 0.105
	var radius := 1.3
	var across := int(radius * half * 2.0 / 0.125)
	for i in across:
		var t := (i + 0.5) / across
		var way := _way(-half + 2.0 * half * t)
		var hue := Color.from_hsv(t * 0.8, 0.62, 1.0)
		for j in 10:
			var border := i == 0 or i == across - 1 or j == 0 or j == 9
			# 안쪽은 마름모 그물만 남겨 적과 몸이 비쳐 보인다
			if not border and (i + j) % 5 != 0 and (i - j + 50) % 5 != 0:
				continue
			_dot(way * (radius - 0.012 * absf(j - 4.5) * absf(j - 4.5)) + Vector3(0, 0.1 + j * 0.13, 0), U, Color(1.0, 0.95, 0.78) if border else hue, absf(t - 0.5) * 1.6, 0.0, i * 0.35 + j * 0.2, 0.7)


## 보든: 드릴 말씀이 없다는 듯 앞을 가리는 모자이크. 위에는 방송 중을 알리는 빨간 줄
func _mosaic(half: float) -> void:
	const U := 0.2
	const TILES := [Color(0.86, 0.72, 0.6), Color(0.62, 0.5, 0.44), Color(0.36, 0.36, 0.42), Color(0.72, 0.74, 0.78), Color(0.22, 0.24, 0.32), Color(0.5, 0.56, 0.66)]
	var radius := 1.3
	var across := int(radius * half * 2.0 / 0.215)
	for i in across:
		var t := (i + 0.5) / across
		var way := _way(-half + 2.0 * half * t)
		for j in 5:
			var edge := i == 0 or i == across - 1
			if _rng.randf() < (0.45 if edge else 0.3):
				continue
			_dot(way * (radius + _rng.randf_range(-0.03, 0.05)) + Vector3(0, 0.13 + j * 0.21, 0), U * _rng.randf_range(0.82, 1.0), TILES[_rng.randi() % TILES.size()], _rng.randf() * 0.8, 0.0, _rng.randf() * 9.0, 1.0)
		_dot(way * radius + Vector3(0, 1.2, 0), 0.11, Color(1.0, 0.2, 0.2) if i % 4 else Color(1.0, 0.95, 0.9), 0.8, 0.0, float(i % 4), 0.9)


## 시리우스: 둘레를 도는 강철판과 바닥의 금화
func _plates(half: float) -> void:
	const U := 0.115
	for n in 6:
		var middle := TAU * n / 6.0
		if absf(wrapf(middle, -PI, PI)) > half + 0.01:
			continue
		for i in range(-3, 4):
			var way := _way(middle + i * 0.112)
			for j in 8:
				# 모서리를 깎은 판
				if absi(i) == 3 and (j == 0 or j == 7):
					continue
				var rim := absi(i) == 3 or j == 0 or j == 7 or (absi(i) == 2 and (j == 1 or j == 6) and false)
				var rivet := absi(i) == 2 and (j == 1 or j == 6)
				if not rim and not rivet and (i + j) % 2 != 0 and j in [3, 4]:
					continue
				var steel := Color(0.5, 0.54, 0.62).darkened(0.08 * (j % 2)) if not rim else Color(0.95, 0.72, 0.28)
				_dot(way * (1.12 - 0.02 * absi(i)) + Vector3(0, 0.2 + j * 0.118, 0), U, Color(1.0, 0.9, 0.55) if rivet else steel, j / 8.0 * 0.7, 0.0, n + i * 0.3, 0.3 if rim else 0.05)
	for i in 28:
		_dot(_way(TAU * i / 28.0) * 1.28 + Vector3(0, 0.06, 0), 0.1, Color(1.0, 0.8, 0.3) if i % 2 else Color(0.8, 0.52, 0.15), 0.1, 0.0, i * 0.6, 0.8)


## 브린: 땅에서 솟아 몸을 감싸는 가시덩굴. 두 방향으로 감겨 그물처럼 얽힌다
func _briar(_half: float) -> void:
	const U := 0.1
	const DARK := Color(0.16, 0.36, 0.17)
	const LEAF := Color(0.34, 0.66, 0.28)
	for n in 8:
		var way_round := 1.0 if n % 2 else -1.0
		var start := TAU * n / 8.0 + _rng.randf() * 0.2
		var tall := _rng.randf_range(1.15, 1.45)
		var steps := 30
		for k in steps:
			var t := float(k) / (steps - 1)
			var a := start + way_round * t * 1.9
			var far := 1.2 - 0.3 * t * t + 0.07 * sin(t * 9.0 + n)
			var at := _way(a) * far + Vector3(0, 0.05 + t * tall, 0)
			var order := t * 0.85
			_dot(at, U * (1.35 - 0.6 * t), DARK if k % 3 else DARK.lightened(0.18), order, 0.012, n + t * 4.0)
			_dot(at + Vector3(0, U * 0.6, 0), U * (0.95 - 0.4 * t), LEAF, order, 0.012, n + t * 4.0, 0.2)
			# 바깥을 향한 가시
			if k % 5 == 2:
				_dot(at + _way(a) * 0.11, 0.075, Color(0.72, 0.62, 0.34), order, 0.012, n + t * 4.0)
				_dot(at + _way(a) * 0.19 + Vector3(0, 0.02, 0), 0.05, Color(1.0, 0.94, 0.7), order, 0.012, n + t * 4.0)
			if k % 9 == 6:
				_dot(at + _way(a + 0.12) * 0.05 + Vector3(0, 0.08, 0), 0.12, LEAF.lightened(0.2), order, 0.03, n * 2.0)
		# 끝에 맺힌 열매
		if n % 2 == 0:
			var tip := _way(start + way_round * 1.9) * 0.92 + Vector3(0, tall, 0)
			for berry: Vector3 in [Vector3.ZERO, Vector3(0.08, -0.06, 0), Vector3(-0.07, -0.07, 0.04), Vector3(0.0, -0.14, 0.02)]:
				_dot(tip + berry, 0.1, Color(0.62, 0.3, 0.85) if berry.y > -0.1 else Color(0.42, 0.16, 0.62), 0.9, 0.02, n, 0.4)
	for i in 30:
		var a := TAU * i / 30.0
		_dot(_way(a) * (1.24 + 0.05 * (i % 2)) + Vector3(0, 0.05, 0), 0.11, DARK if i % 3 else LEAF, 0.0, 0.0, i)


## 백하: 도는 검이 남기는 검기의 고리. 검의 수만큼 꼬리를 끈다
func _qi(_half: float, count: int) -> void:
	var span := TAU / maxi(count, 1) * 0.72
	for n in count:
		var head := TAU * n / count
		var steps := int(span * 1.2 / 0.085)
		for k in steps:
			var t := float(k) / steps
			var a := head - 0.12 - t * span
			var tone := Color(0.94, 1.0, 1.0).lerp(Color(0.2, 0.62, 0.86), minf(t * 1.6, 1.0)).lerp(Color(0.1, 0.14, 0.34), maxf(t - 0.55, 0.0) * 1.8)
			_dot(_way(a) * (1.2 + 0.04 * sin(k * 0.9)) + Vector3(0, 0.88, 0), 0.13 * (1.0 - 0.75 * t), tone, t * 0.6, 0.0, k * 0.2, 0.3)
			if k % 2 == 0:
				_dot(_way(a) * 1.27 + Vector3(0, 0.88 + 0.16 * (1.0 - t), 0), 0.075 * (1.0 - 0.6 * t), tone.lightened(0.15), t * 0.6, 0.015, k * 0.7, 0.4)
				_dot(_way(a) * 1.13 + Vector3(0, 0.88 - 0.16 * (1.0 - t), 0), 0.075 * (1.0 - 0.6 * t), tone, t * 0.6, 0.015, k * 0.5, 0.4)
	for i in 40:
		_dot(_way(TAU * i / 40.0) * 1.3 + Vector3(0, 0.05, 0), 0.07, Color(0.45, 0.9, 1.0), 0.1, 0.0, i * 0.5, 0.9)
	for i in 14:
		_dot(_way(_rng.randf() * TAU) * _rng.randf_range(0.9, 1.35) + Vector3(0, 0.1, 0), 0.07, Color(1.0, 0.75, 0.85), 0.5, 0.05, _rng.randf(), 1.7)


## 루벨리아와 오닉스: 앞으로 넘실대는 물의 벽
func _water(half: float) -> void:
	const U := 0.12
	var across := int(1.3 * half * 2.0 / 0.125)
	for i in across:
		var t := (i + 0.5) / across
		var way := _way(-half + 2.0 * half * t)
		var tall := 1.0 + 0.16 * sin(i * 0.75) - 0.35 * pow(absf(t - 0.5) * 2.0, 3.0)
		var rows := int(tall / 0.12)
		for j in rows:
			var high := float(j) / rows
			# 위로 갈수록 성기게 흘러내려 몸이 비친다
			if j < rows - 2 and j > 1 and (i * 2 + j) % 4 == 0 or (high > 0.35 and high < 0.8 and i % 3 == 1):
				continue
			var deep := Color(0.1, 0.36, 0.78).lerp(Color(0.4, 0.82, 1.0), high)
			var curl := 0.22 * high * high * high
			_dot(way * (1.24 + curl) + Vector3(0, 0.07 + j * 0.12, 0), U, Color(0.95, 1.0, 1.0) if j >= rows - 1 else deep, high * 0.7, 0.028, i * 0.8 - j * 0.6, 0.6)
		if i % 2 == 0:
			_dot(way * 1.52 + Vector3(0, tall * 0.93, 0), 0.09, Color(0.88, 0.98, 1.0), 0.8, 0.05, i * 0.9, 0.5)
	for i in 12:
		_dot(_way(_rng.randf_range(-half, half)) * _rng.randf_range(1.25, 1.55) + Vector3(0, 0.3, 0), 0.07, Color(0.75, 0.95, 1.0), 0.6, 0.02, _rng.randf(), 2.1)


## 루벨리아와 페블스: 땅에서 솟은 바위 기둥
func _stone(half: float) -> void:
	const U := 0.15
	const TONES := [Color(0.55, 0.4, 0.27), Color(0.66, 0.5, 0.34), Color(0.45, 0.33, 0.24), Color(0.74, 0.6, 0.42)]
	var count := maxi(int(half * 2.0 / 0.4), 3)
	for n in count:
		var middle := -half + 2.0 * half * (n + 0.5) / count
		var tall: int = [6, 8, 5, 9, 6, 7, 5][n % 7]
		for i in range(-1, 2):
			var way := _way(middle + i * 0.112)
			for j in tall - absi(i) * (1 + n % 2):
				for depth in (2 if j < 2 else 1):
					_dot(way * (1.26 + depth * 0.14 - 0.012 * j) + Vector3(0, 0.05 + j * 0.142, 0), U * (1.0 - 0.02 * j), TONES[_rng.randi() % 4], float(j) / 9.0 * 0.8, 0.0, 0.0)
		# 틈에서 빛나는 호박색 결정
		var top := _way(middle) * 1.3 + Vector3(0, 0.05 + tall * 0.142, 0)
		_dot(top, 0.12, Color(1.0, 0.72, 0.28), 0.85, 0.0, n, 1.0)
		_dot(top + Vector3(0, 0.1, 0), 0.075, Color(1.0, 0.9, 0.6), 0.9, 0.0, n, 1.0)
	for i in 10:
		_dot(_way(_rng.randf_range(-half, half)) * _rng.randf_range(1.3, 1.6) + Vector3(0, 0.05, 0), 0.09, Color(0.72, 0.58, 0.42), 0.3, 0.02, _rng.randf(), 1.5)


## 루이: 앞에서 맞물려 도는 톱니. size는 반지름, teeth는 이의 수
func _gear(size: float, teeth: int) -> void:
	const U := 0.09
	const BRASS := Color(0.86, 0.6, 0.26)
	var wide := int((size + 0.14) / U)
	for x in range(-wide, wide + 1):
		for y in range(-wide, wide + 1):
			var far := Vector2(x, y).length() * U
			var a := atan2(y, x)
			var tooth := cos(a * teeth) > 0.1
			if far > size + (0.13 if tooth else 0.0):
				continue
			# 테와 살만 남기고 비워서 뒤가 보인다
			var rim := far > size - 0.17
			var hub := far < size * 0.27
			var spoke := absf(sin(a * 2.0)) < 0.2 * size / maxf(far, 0.1) and not rim
			if not (rim or hub or spoke) or far < U * 0.8:
				continue
			_dot(Vector3(x * U, y * U, 0), U, BRASS.lightened(0.25) if far > size - 0.02 or hub else (BRASS if (x + y) % 3 else BRASS.darkened(0.2)), far / (size + 0.14) * 0.7, 0.0, a, 0.15)


## 루이: 큰 검에서 땅으로 흘러 앞을 덮는 번개
func _sparks(half: float) -> void:
	for band in 3:
		var high: float = [0.22, 0.78, 1.3][band]
		var steps := int(1.34 * half * 2.0 / 0.085)
		for k in steps:
			var t := float(k) / steps
			var zig := absf(fposmod(k * 0.21 + band * 0.37, 2.0) - 1.0) - 0.5
			_dot(_way(-half + 2.0 * half * t) * (1.34 - 0.05 * band) + Vector3(0, high + zig * 0.26, 0), 0.075 if k % 7 else 0.12, Color(0.9, 1.0, 1.0) if k % 4 == 0 else Color(0.3, 0.82, 1.0), absf(t - 0.5) * 1.5, 0.045, k * 1.3 + band * 5.0, 0.9)
	for i in 10:
		_dot(_way(_rng.randf_range(-half, half)) * 1.34 + Vector3(0, 0.1, 0), 0.06, Color(0.7, 1.0, 1.0), 0.4, 0.08, _rng.randf(), 2.6)


## 로빈: 운디네가 펼친 얇은 물막. 가운데에서 물결이 동그랗게 퍼진다
func _ripple(half: float) -> void:
	var middle := Vector3(0, 0.72, 0)
	for ring in 7:
		var open := half * (ring + 0.35) / 6.6
		var count := maxi(int(TAU * sin(minf(open, PI * 0.5)) * 1.3 / 0.12), 5)
		for i in count:
			var a := TAU * i / count
			var way := Vector3(cos(a) * sin(open), sin(a) * sin(open) * 0.82, cos(open))
			var at := middle + way * 1.32
			if at.y < 0.04 or (ring % 2 == 1 and i % 2 == 0):
				continue
			var shine := a > 1.7 and a < 2.7 and ring in [3, 4]
			_dot(at, 0.1 if ring == 6 else (0.085 if ring % 2 == 0 else 0.065), Color(1.0, 1.0, 1.0) if shine else (Color(0.86, 1.0, 0.97) if ring == 6 else Color(0.32, 0.8, 0.86).lerp(Color(0.62, 0.97, 0.95), ring / 6.0)), open / half * 0.8, 0.018, -ring * 1.6, 0.9)
	for i in 14:
		_dot(_way(_rng.randf_range(-half, half)) * _rng.randf_range(1.2, 1.5) + Vector3(0, 0.15, 0), 0.075, Color(0.8, 1.0, 1.0), 0.6, 0.04, _rng.randf(), 1.55)


## 플로레인: 방패처럼 든 큰 냄비 뚜껑
func _lid(size: float) -> void:
	const U := 0.085
	const IRON := Color(0.86, 0.36, 0.28)
	var wide := int(size / U)
	for x in range(-wide, wide + 1):
		for y in range(-wide, wide + 1):
			var far := Vector2(x, y).length() * U
			if far > size:
				continue
			var share := far / size
			var bulge := (1.0 - share * share) * 0.2
			var tone := IRON.lightened(0.12 * float(y) / wide + 0.04 * ((x + y) % 2))
			if share > 0.88:
				tone = Color(0.88, 0.86, 0.82)
			elif share > 0.6 and share < 0.7:
				tone = IRON.darkened(0.25)
			elif x < 0 and y > 0 and share > 0.35 and share < 0.5:
				tone = Color(1.0, 0.86, 0.78)
			_dot(Vector3(x * U, y * U, bulge), U, tone, share * 0.7, 0.0, 0.0)
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in 3:
				if z < 2 and absi(x) + absi(y) > 1:
					continue
				_dot(Vector3(x * U, y * U, 0.26 + z * U), U, Color(0.55, 0.36, 0.22) if z < 2 else Color(0.72, 0.5, 0.32), 0.7)


## 플로레인: 뚜껑 가장자리에서 새는 뜨거운 김. 막는 넓이를 보여 준다
func _steam(half: float) -> void:
	var count := int(half * 2.0 / 0.075)
	for i in count:
		var t := (i + 0.5) / count
		var way := _way(-half + 2.0 * half * t)
		_dot(way * _rng.randf_range(1.2, 1.4) + Vector3(0, 0.08, 0), _rng.randf_range(0.1, 0.17), Color(1.0, 0.97, 0.92) if i % 3 else Color(1.0, 0.82, 0.62), 0.3, 0.04, _rng.randf(), _rng.randf_range(1.5, 2.0))
		if i % 2 == 0:
			_dot(way * 1.32 + Vector3(0, 0.06, 0), 0.09, Color(1.0, 0.62, 0.3), absf(t - 0.5), 0.0, i * 0.7, 1.0)
