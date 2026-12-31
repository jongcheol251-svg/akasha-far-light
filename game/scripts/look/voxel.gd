class_name Voxel
extends MultiMeshInstance3D
## 정육면체 도트로 쌓은 3D 이펙트. 겉모습만 맡고 규칙은 건드리지 않는다.
## 모양은 만드는 데 드는 시간을 아끼려고 크기별로 한 번만 만들어 돌려쓴다. 그림이 있을 때(Look.can_draw)만 부른다.
## 난수는 여기 것만 쓴다. 게임의 난수를 쓰면 같은 씨앗의 판이 달라진다.

const KEEP := 160

static var _made: Dictionary = {}
static var _paint: ShaderMaterial
static var _solid: ShaderMaterial
static var _rng := RandomNumberGenerator.new()

var _buffer: PackedFloat32Array


static func ready() -> bool:
	return Look.can_draw() and Look.on


## kind: 아래 _build_ 뒤의 이름. args는 크기 등
static func make(kind: String, args: Array, tone: Color) -> Voxel:
	var out := Voxel.new()
	var key := "%s%s" % [kind, args]
	if not _made.has(key):
		if _made.size() >= KEEP:
			_made.erase(_made.keys()[0])
		_rng.seed = hash(key)
		out._buffer = PackedFloat32Array()
		out.callv("_build_" + kind, args)
		_made[key] = _pack(out._buffer)
		out._buffer = PackedFloat32Array()
	out.multimesh = _made[key]
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://scripts/look/voxel.gdshader")
	out.material_override = _paint
	out.cast_shadow = SHADOW_CASTING_SETTING_OFF
	# 조각이 셰이더에서 날아가므로 넉넉한 상자로 화면 밖인지 잰다
	out.custom_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, 8, 28))
	out.set_instance_shader_parameter("tint", Color(tone, 1.0))
	return out


## 사라지지 않고 일렁이는 것
static func steady(kind: String, args: Array, tone: Color) -> Voxel:
	var out := make(kind, args, tone)
	out.set_instance_shader_parameter("idle", 1.0)
	return out


func at_time(ratio: float) -> void:
	set_instance_shader_parameter("progress", ratio)


static func _pack(buffer: PackedFloat32Array) -> MultiMesh:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	var out := MultiMesh.new()
	out.transform_format = MultiMesh.TRANSFORM_3D
	out.use_colors = true
	out.use_custom_data = true
	out.mesh = cube
	out.instance_count = buffer.size() / 20
	if not buffer.is_empty():
		out.buffer = buffer
	return out


func _put(at: Vector3, size: float, heat: float, drift: Vector3 = Vector3.ZERO, birth: float = 0.0, life: float = 1.0, lift: float = 0.0, tag: float = 0.0) -> void:
	_buffer.append_array(PackedFloat32Array([size, 0, 0, at.x, 0, size, 0, at.y, 0, 0, size, at.z, heat, drift.x, drift.y, drift.z, birth, life, lift, tag]))


static func _way(turn: float) -> Vector3:
	return Vector3(sin(turn), 0, cos(turn))


# --- 한 번 나타났다 사라지는 것 ---

## 초승달 베기. 날이 비스듬히 서 있어 첫 번째와 두 번째는 서로 반대로 기울고, 세 번째는 머리 위로 넘어온다
func _build_slash(reach: float, angle: float, step: int) -> void:
	const U := 0.115
	var half := deg_to_rad(angle) * 0.5
	var turn_way := -1.0 if step == 2 else 1.0
	var count := int(reach * half * 2.0 / U)
	for i in count:
		var t := (i + 0.5) / count
		var way := _way((-half + 2.0 * half * t) * turn_way)
		var thick := reach * (0.1 + (0.42 if step < 3 else 0.5) * pow(t, 1.2)) * sqrt(maxf(1.0 - pow(t, 16.0), 0.0))
		var cells := maxi(int(thick / U), 1)
		var high := lerpf(0.3, 1.15, t) if step < 3 else 0.3 + sin(t * PI) * 1.0
		for k in cells:
			var d := float(k) / cells
			if d > 0.4 and _rng.randf() > 1.35 - d:
				continue
			var at := way * (reach - U * (k + 0.5)) + Vector3(0, high + d * 0.3, 0)
			var drift := way * 0.3 * d + way.rotated(Vector3.UP, PI * 0.5 * turn_way) * 0.35 * d
			_put(at, U, 1.14 - d * 0.95, drift, t * 0.34, 0.36 + 0.3 * (1.0 - d))
			if d < 0.3:
				_put(at - Vector3(0, U, 0), U, 0.62 - d, drift, t * 0.34, 0.36 + 0.28 * (1.0 - d))


## 퍼지는 충격파: 벽처럼 선 물결이 가운데에서 반지름까지 밀려 나간다
func _build_wave(radius: float) -> void:
	const U := 0.17
	var count := int(TAU * radius / 0.27)
	for i in count:
		var way := _way(TAU * i / count)
		var tall := 2 + _rng.randi() % 4
		for j in tall:
			_put(way * radius * 0.15 + Vector3(0, U * (j + 0.5), 0), U, 1.1 - 1.0 * j / tall, way * radius * 0.85, 0.0, 0.92, 0.25 * j)
		if i % 2 == 0:
			# 물결 뒤에 남는 파편
			var far := _rng.randf_range(0.3, 0.8)
			_put(way * radius * far * 0.4 + Vector3(0, 0.1, 0), U * _rng.randf_range(0.6, 1.0), _rng.randf_range(0.45, 0.8), way * radius * far * 0.6, 0.08, 0.9, _rng.randf_range(0.3, 1.0))


## 원이나 부채꼴 안을 한 번에 때린다. 둘레는 맞는 범위를 그대로 보여 주고 안에서는 기둥이 솟는다
func _build_blast(radius: float, angle: float) -> void:
	const U := 0.12
	var half := deg_to_rad(angle) * 0.5
	var rim := int(radius * half * 2.0 / 0.17)
	for i in rim:
		var way := _way(-half + 2.0 * half * (i + 0.5) / rim)
		_put(way * (radius - U * 0.5) + Vector3(0, U * 0.5, 0), U, 0.95 if i % 3 else 0.6, Vector3.ZERO, 0.12, 0.8, 0.12 + 0.2 * _rng.randf())
	for i in clampi(int(radius * radius * angle / 360.0 * 9.0), 8, 110):
		var far := sqrt(_rng.randf())
		var way := _way(_rng.randf_range(-half, half))
		var tall := 1 + _rng.randi() % 3
		var lift := _rng.randf_range(0.35, 1.15)
		for j in tall:
			_put(way * radius * far * 0.92 + Vector3(0, U * j, 0), U, 0.95 - 0.28 * j, way * 0.25, far * 0.3, 0.55, lift)


## 두 점을 잇는 번개. +Z로 length만큼. 가늘고 날카롭게 꺾인 줄기에서 더 가는 가지가 갈라진다. 한 번 치고, 조금 비낀 길로 한 번 더 친다
func _build_bolt(length: float, _variety: int) -> void:
	for strike in 2:
		_channel(Vector3.ZERO, Vector3(0, 0, length), 0.062 if strike == 0 else 0.048, 0.3, length, 0.24 * strike, 0.6)


## 번개 한 줄기. 큰 꺾임 안에 작은 꺾임이 있고, 셋에 하나는 앞으로 기운 가지를 낸다
func _channel(from: Vector3, to: Vector3, size: float, sway: float, length: float, late: float, life: float, fork: bool = true) -> void:
	var span := from.distance_to(to)
	var way := (to - from).normalized()
	var joints := maxi(int(span / (0.46 if span > 3.0 else 0.3)), 2)
	var here := from
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	for i in joints:
		var next := from.lerp(to, (i + 1.0) / joints)
		if i < joints - 1:
			side = -side if _rng.randf() < 0.75 else side
			var out := way.rotated(Vector3.UP, PI * 0.5) if absf(way.y) < 0.9 else Vector3.RIGHT
			next += out * side * _rng.randf_range(0.3, 1.0) * sway + out.cross(way) * _rng.randf_range(-0.6, 0.6) * sway
		_strand(here, next, size, length, late, life, 1.0 - 0.45 * i / joints)
		if fork and i > 0 and i < joints - 1 and _rng.randf() < 0.24:
			var tip := next + ((next - here).normalized() + way * 0.4) * _rng.randf_range(0.35, 0.8) + Vector3(0, _rng.randf_range(-0.2, 0.25), 0)
			_channel(next, tip, size * 0.68, sway * 0.42, length, late, life * 0.72, false)
		here = next


## 흰 심과 그 옆에 드문드문 붙은 제 색의 빛. 심은 끝으로 갈수록 가늘다
func _strand(from: Vector3, to: Vector3, size: float, length: float, late: float, life: float, thick: float) -> void:
	var cells := maxi(int(from.distance_to(to) / (size * 0.95)), 1)
	for i in cells:
		var at := from.lerp(to, float(i) / cells)
		var birth := late + clampf(at.z / maxf(length, 0.1), 0.0, 1.0) * 0.12
		_put(at, size * lerpf(0.75, 1.25, thick), 1.7, Vector3.ZERO, birth, life)
		if i % 2 == 0:
			_put(at + Vector3(size * (1 if i % 4 else -1), size * 0.35, 0), size * 0.8, 0.75, Vector3.ZERO, birth, life * 0.8)
		if _rng.randf() < 0.1:
			# 튀는 불똥
			_put(at, size * 0.7, 1.2, Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.2, 0.5), _rng.randf_range(-0.5, 0.5)), birth, life, 0.2)


## 번개가 꽂힌 바닥을 타고 퍼지는 전류
func _build_crackle(radius: float) -> void:
	for i in 7:
		var way := _way(TAU * (i + _rng.randf() * 0.6) / 7.0)
		_channel(way * 0.1 + Vector3(0, 0.12, 0), way * radius * _rng.randf_range(0.7, 1.0) + Vector3(0, 0.12, 0), 0.055, 0.26, radius, 0.04 * (i % 3), 0.65)


## 줄, 덩굴, 사슬: 살짝 늘어진 두 겹의 매듭
func _build_cord(length: float) -> void:
	const U := 0.1
	var cells := maxi(int(length / U), 1)
	for i in cells:
		var t := float(i) / cells
		for s: float in [0.0, PI]:
			var turn := t * length * 5.0 + s
			_put(Vector3(cos(turn) * 0.1, sin(turn) * 0.1 - sin(t * PI) * 0.18, t * length), U, 0.9 if s > 0.0 else 0.4, Vector3.ZERO, t * 0.25, 0.75)


## 터짐: 하얗게 부풀었다가 제 색을 지나 보라 연기로 식는다
func _build_boom(size: float) -> void:
	var count := clampi(int(48 * size), 36, 130)
	for i in count:
		var up := 1.0 - 1.35 * (i + 0.5) / count
		var way := Vector3(0, up, 0) + _way(i * 2.39996) * sqrt(maxf(1.0 - up * up, 0.0))
		var far := size * _rng.randf_range(0.45, 1.1)
		_put(way * size * 0.18 + Vector3(0, 0.5, 0), _rng.randf_range(0.12, 0.21) * clampf(size, 0.8, 1.5), _rng.randf_range(0.6, 1.2), way * far, 0.0, _rng.randf_range(0.55, 1.0), 0.15)


## 맞은 자리: 뾰족한 빛살
func _build_spark(_variety: int) -> void:
	const U := 0.1
	for i in 7:
		var way := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.2, 1.0), _rng.randf_range(-1, 1)).normalized()
		var long := 3 + _rng.randi() % 4
		for k in long:
			_put(way * U * (k + 1), U * (1.0 - 0.1 * k), 1.25 - 0.12 * k, way * (0.45 + 0.12 * k), 0.0, 1.0 - 0.08 * k)


## 공중에 서서 퍼지는 둥근 고리(박자를 맞춘 순간). 카메라를 보게 기울어 있다
func _build_burst_ring(radius: float) -> void:
	for i in 40:
		var turn := TAU * i / 40.0
		var way := Vector3(cos(turn), sin(turn) * 0.72, -sin(turn) * 0.7)
		_put(way * radius * 0.2, 0.11, 1.3 if i % 2 else 0.95, way * radius * 0.8, 0.0, 0.8 + 0.2 * (i % 3) / 2.0)


## 총구와 활시위의 섬광. +Z로 뿜는다
func _build_muzzle(_variety: int) -> void:
	const U := 0.08
	for i in 26:
		var way := Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.25, 0.4), 1.0).normalized()
		_put(way * 0.1, U, _rng.randf_range(0.7, 1.3), way * _rng.randf_range(0.25, 0.95), 0.0, _rng.randf_range(0.5, 1.0))


## 사라지거나 나타난 자리의 연기
func _build_puff(size: float) -> void:
	for i in 34:
		var way := _way(_rng.randf() * TAU)
		_put(way * _rng.randf() * size * 0.5 + Vector3(0, _rng.randf_range(0.1, 1.5), 0), _rng.randf_range(0.1, 0.2), _rng.randf_range(0.3, 1.0), way * size * _rng.randf_range(0.3, 0.9), _rng.randf() * 0.2, 0.75, 0.3)


# --- 기술의 모습 ---

## 한 줄의 칼자국. 가운데가 두껍고 양 끝이 뾰족하며, 한쪽 끝에서 다른 끝으로 그어진다
func _stroke(middle: Vector3, way: Vector3, half: float, thick: float, birth: float, life: float, bend: float = 0.12) -> void:
	const U := 0.085
	var up := way.cross(Vector3.FORWARD if absf(way.z) < 0.9 else Vector3.RIGHT).normalized()
	var cells := maxi(int(half * 2.0 / U), 3)
	for i in cells:
		var t := (i + 0.5) / cells * 2.0 - 1.0
		var body := (1.0 - t * t) * thick
		var at := middle + way * half * t + up * bend * half * (1.0 - t * t)
		var when := birth + (t + 1.0) * 0.05
		_put(at, U * (0.55 + body), 1.3, way * 0.25, when, life)
		if body > 0.35:
			_put(at - up * U, U * 0.9, 0.8, way * 0.3 - up * 0.15, when + 0.02, life * 0.9)
		if body > 0.7:
			_put(at - up * U * 2.0, U * 0.8, 0.45, way * 0.35 - up * 0.3, when + 0.04, life * 0.8)


## 지나간 길을 따라 엇갈려 그어지는 검격. +Z로 length만큼
func _build_cuts(length: float, width: float) -> void:
	var many := maxi(int(length * 1.5), 3)
	for i in many:
		var t := (i + 0.5) / many
		var tilt := _rng.randf_range(0.25, 0.75) * (1.0 if i % 2 else -1.0)
		var way := Vector3(cos(tilt), sin(tilt), _rng.randf_range(-0.5, 0.5)).normalized() * (1.0 if i % 2 else -1.0)
		_stroke(Vector3(_rng.randf_range(-0.2, 0.2) * width, _rng.randf_range(0.6, 1.15), t * length), way, width * _rng.randf_range(1.15, 1.6), 1.0, t * 0.4, 0.42)
	_build_streak(length, width * 0.5)


## 둥근 범위 안을 어지럽게 베는 검격
func _build_storm(radius: float) -> void:
	for i in clampi(int(radius * 5.0), 10, 26):
		var far := radius * sqrt(_rng.randf()) * 0.75
		var tilt := _rng.randf_range(-0.7, 0.7)
		var way := _way(_rng.randf() * TAU) * cos(tilt) + Vector3(0, sin(tilt), 0)
		_stroke(_way(i * 2.39996) * far + Vector3(0, _rng.randf_range(0.5, 1.3), 0), way, _rng.randf_range(0.9, 1.5), 1.1, _rng.randf() * 0.5, 0.4)


## 쏟아지는 주먹: 주먹이 내리꽂힌 자리마다 별 모양으로 터진다
func _build_fists(radius: float) -> void:
	const U := 0.14
	for i in clampi(int(radius * 2.2), 3, 9):
		var spot := _way(i * 2.39996 + _rng.randf()) * radius * sqrt((i + 0.4) / clampi(int(radius * 2.2), 3, 9)) * 0.85
		var birth := i * 0.045
		for x in range(-2, 3):
			for y in 3:
				for z in range(-1, 2):
					if absi(x) + absi(z) < 3 and (y < 2 or absi(x) < 2):
						_put(spot + Vector3(x, y + 6.0, z) * U, U * 1.05, 1.35 if y == 0 else (0.75 if x % 2 else 1.0), Vector3(0, -0.8, 0), birth, 0.42)
		for k in 8:
			var way := _way(TAU * k / 8.0 + i)
			for n in 3:
				_put(spot + way * (0.16 + n * 0.12) + Vector3(0, 0.18, 0), U * (1.2 - n * 0.3), 1.7 - n * 0.35, way * (0.55 if k % 2 else 0.95), birth + 0.12, 0.34, 0.14)


## 빠르게 지나간 자리의 바람 줄기
func _build_streak(length: float, width: float) -> void:
	const U := 0.075
	for i in 9:
		var side := _rng.randf_range(-1.0, 1.0) * width
		var high := _rng.randf_range(0.15, 1.35)
		var from := _rng.randf_range(0.0, 0.45) * length
		var long := _rng.randf_range(0.3, 0.55) * length
		var cells := maxi(int(long / 0.13), 2)
		for k in cells:
			var t := float(k) / cells
			_put(Vector3(side, high, from + t * long), U * lerpf(0.5, 1.25, t), lerpf(0.35, 1.05, t), Vector3(0, 0, 0.35), (from + t * long) / length * 0.32, 0.5)


## 굽이치며 따라가는 띠. turn은 띠마다 다른 시작 각도
func _build_ribbon(length: float, width: float, turn: float) -> void:
	const U := 0.11
	var cells := maxi(int(length / 0.1), 2)
	for i in cells:
		var t := float(i) / cells
		var spin := turn + t * length * 1.1
		var wide := width * (0.35 + 0.65 * sin(t * PI))
		var at := Vector3(cos(spin) * wide, 0.85 + sin(spin) * wide * 0.7, t * length)
		_put(at, U, 1.15 if i % 3 else 0.7, Vector3(cos(spin), sin(spin), 0) * 0.3, t * 0.3, 0.55)
		_put(at - Vector3(0, U, 0), U * 0.85, 0.6, Vector3(cos(spin), sin(spin), 0) * 0.45, t * 0.3 + 0.03, 0.45)


## 땅에서 솟는 뾰족한 가시나 바위 하나. 밖으로 조금 기운다
func _spike(foot: Vector3, lean: Vector3, tall: float, wide: float, birth: float, life: float) -> void:
	const U := 0.11
	var cells := maxi(int(tall / U), 2)
	for j in cells:
		var t := float(j) / cells
		var size := maxf(wide * (1.0 - t), U * 0.7)
		_put(foot + Vector3(0, U * (j + 0.4), 0) + lean * t * t * tall, size, 0.25 + 0.95 * t, Vector3.ZERO, birth + t * 0.08, life, 0.1)


## 바닥에서 둘레로 솟는 가시밭(색에 따라 덩굴 가시, 바위, 얼음)
func _build_briar(radius: float, angle: float = 360.0) -> void:
	var half := deg_to_rad(angle) * 0.5
	for i in clampi(int(radius * radius * angle / 360.0 * 3.4), 8, 46):
		var far := sqrt((i + 0.5) / clampi(int(radius * radius * angle / 360.0 * 3.4), 8, 46))
		var turn := fposmod(i * 2.39996, TAU) - PI if angle >= 360.0 else _rng.randf_range(-half, half)
		var way := _way(turn)
		_spike(way * radius * far, way * 0.45, _rng.randf_range(0.5, 1.25) * (0.7 + 0.5 * far), 0.24, far * 0.28, 0.6)


## 브린의 가시화원: 굵고 휜 가시가 안에서 밖으로 차례로 솟구친다. 끝만 희게 빛난다
func _build_thorns(radius: float) -> void:
	const U := 0.1
	var many := clampi(int(radius * 6.5), 9, 24)
	for i in many:
		var far := sqrt((i + 0.6) / many)
		var way := _way(i * 2.39996)
		var side := way.rotated(Vector3.UP, PI * 0.5) * (0.5 if i % 2 else -0.5)
		var foot := way * radius * far * 0.85
		var tall := _rng.randf_range(0.9, 1.45) * (0.65 + 0.55 * far)
		var cells := int(tall / U)
		for j in cells:
			var t := float(j) / cells
			var at := foot + Vector3(0, U * (j + 0.4), 0) + (way * 0.55 + side * 0.4) * t * t * tall
			_put(at, lerpf(0.36, 0.09, pow(t, 0.8)), 0.45 if t < 0.55 else (0.75 if t < 0.8 else 1.4), Vector3.ZERO, far * 0.22 + t * 0.09, 0.66, 0.08)
			if j % 4 == 2 and t < 0.75:
				_put(at + side.normalized() * 0.22 + Vector3(0, 0.05, 0), 0.11, 1.4, Vector3.ZERO, far * 0.22 + t * 0.09 + 0.03, 0.6, 0.08)
	# 발밑에 번지는 덩굴
	for i in many * 3:
		var way := _way(_rng.randf() * TAU)
		_put(way * radius * sqrt(_rng.randf()) + Vector3(0, 0.07, 0), _rng.randf_range(0.14, 0.26), 0.4, Vector3.ZERO, _rng.randf() * 0.2, 0.75)


## 바닥을 기며 뻗는 가시덩굴. +Z로 length만큼
func _build_vines(length: float, width: float) -> void:
	const U := 0.13
	var cells := maxi(int(length / 0.1), 2)
	for s in 3:
		for i in cells:
			var t := float(i) / cells
			var spin := t * length * 1.7 + TAU * s / 3.0
			var at := Vector3(sin(spin) * width * 0.75, 0.16 + 0.22 * absf(cos(spin * 0.8)), t * length)
			_put(at, U * 1.45, 0.5 if i % 4 else 0.8, Vector3.ZERO, t * 0.32, 0.62)
			_put(at + Vector3(0, U, 0), U * 0.8, 1.2 if i % 3 == 0 else 0.7, Vector3.ZERO, t * 0.32, 0.6)
			if i % 5 == s:
				_spike(at, Vector3(signf(sin(spin)) * 0.5, 0, 0.2), _rng.randf_range(0.35, 0.8), 0.17, t * 0.32 + 0.04, 0.55)


## 왕관처럼 튀어 오르는 물이나 가루
func _build_splash(radius: float) -> void:
	const U := 0.13
	var count := int(TAU * radius / 0.42)
	for i in count:
		var way := _way(TAU * i / count)
		var tall := 3 + (i * 5) % 4
		for j in tall:
			_put(way * radius * 0.25 + Vector3(0, U * j, 0), U * (1.1 - 0.12 * j), 0.45 + 0.16 * j, way * radius * (0.72 - 0.03 * j), 0.015 * j, 0.85, 0.5 + 0.28 * j)
	for i in count * 2:
		var way := _way(_rng.randf() * TAU)
		_put(way * radius * 0.2 + Vector3(0, 0.3, 0), U * _rng.randf_range(0.5, 0.9), _rng.randf_range(0.7, 1.2), way * radius * _rng.randf_range(0.3, 1.0), 0.05, _rng.randf_range(0.6, 0.95), _rng.randf_range(0.8, 1.9))


## 몸 둘레를 감아 오르는 회오리
func _build_swirl(radius: float, high: float = 2.0) -> void:
	const U := 0.1
	for arm in 4:
		for i in 46:
			var t := i / 46.0
			var turn := TAU * arm / 4.0 + t * 4.6
			var wide := radius * lerpf(1.0, 0.45, t)
			var way := _way(turn)
			_put(way * wide + Vector3(0, 0.1 + t * high, 0), U * lerpf(1.2, 0.6, t), 1.15 - 0.6 * absf(t - 0.3), way.rotated(Vector3.UP, PI * 0.5) * 0.7, t * 0.4, 0.5, 0.15)


## 주먹이나 창끝처럼 앞으로 꽂히는 힘. +Z로 reach만큼
func _build_thrust(reach: float, wide: float) -> void:
	const U := 0.1
	for i in 5:
		var ring := reach * (0.45 + 0.14 * i)
		var size := wide * (0.35 + 0.16 * i)
		var count := maxi(int(TAU * size / 0.16), 8)
		for k in count:
			var spin := TAU * k / count
			_put(Vector3(cos(spin) * size * 0.6, 0.9 + sin(spin) * size * 0.45, ring * 0.7), U, 1.2 - 0.16 * i, Vector3(cos(spin) * size * 0.4, sin(spin) * size * 0.3, ring * 0.35), 0.06 * i, 0.55)
	_build_streak(reach, wide * 0.35)


## 곧게 내지르는 강철 주먹. 몸에서 reach까지 뻗어 거기서 멈춘다. hand는 어느 손인가(1 오른손, -1 왼손), unit은 도트 하나의 크기
func _build_fist(reach: float, unit: float, hand: float) -> void:
	const HIGH := 0.95
	const FROM := 0.45
	var go := Vector3(0, 0, maxf(reach - unit * 2.5 - FROM, 0.12))
	for x in range(-2, 3):
		for y in range(-2, 3):
			for z in range(-3, 3):
				# 네 귀퉁이를 깎고, 손목은 주먹보다 가늘다
				if absi(x) == 2 and absi(y) == 2 or z == -3 and (absi(x) == 2 or absi(y) == 2):
					continue
				# 앞면과 윗면에는 손가락 마디가 밝게, 마디 사이는 어둡게 보인다. 손목에는 밝은 띠를 두른다
				var heat := 0.88
				if z >= 1 and y >= 0:
					heat = (1.5 if z == 2 else 0.89) if absi(x) % 2 == 0 else 0.5
				elif z == -3:
					heat = 1.6
				elif y < 0:
					heat = 0.55
				_put(Vector3(x, y, z) * unit + Vector3(0, HIGH, FROM), unit * 1.03, heat, go, 0.0, 0.8)
	for z in 3:
		_put(Vector3(-2.8 * hand, 0.2, z - 0.4) * unit + Vector3(0, HIGH, FROM), unit * 1.1, 0.89, go, 0.0, 0.8)
	# 주먹 뒤로 곧게 끌리는 바람 줄기
	for i in 8:
		var turn := TAU * i / 8.0 + 0.4
		var side := Vector3(cos(turn) * unit * 3.4, HIGH + sin(turn) * unit * 2.9, 0)
		var long := _rng.randf_range(0.4, 0.75) * reach
		for k in int(long / 0.09):
			var t := k * 0.09 / long
			_put(side + Vector3(0, 0, reach * 0.7 - long + k * 0.09), 0.04 + 0.04 * t, 0.7 + 0.8 * t, Vector3(0, 0, 0.25), 0.06, 0.42)


## 주먹이 꽂힌 자리: 화면을 보고 선 굵은 별과 그 둘레의 고리
func _build_impact(wide: float, unit: float) -> void:
	for i in 8:
		var turn := TAU * (i + 0.5) / 8.0 + _rng.randf_range(-0.12, 0.12)
		var way := Vector3(cos(turn), sin(turn) * 0.72, -sin(turn) * 0.7)
		var across := Vector3(-sin(turn), cos(turn) * 0.72, -cos(turn) * 0.7)
		var cells := maxi(int(wide * (1.0 if i % 2 == 0 else 0.62) / unit), 3)
		for k in cells:
			var t := float(k) / cells
			var at := way * unit * (0.6 + k * 0.62)
			_put(at, unit * (1.25 - 0.75 * t), 1.9 - 0.9 * t, way * wide * 0.32, 0.14, 0.5)
			if t < 0.45:
				for edge: float in [-1.0, 1.0]:
					_put(at + across * edge * unit * 0.75, unit * (0.95 - 0.8 * t), 1.1, way * wide * 0.3, 0.14, 0.46)
	for i in 26:
		var turn := TAU * i / 26.0
		var way := Vector3(cos(turn), sin(turn) * 0.72, -sin(turn) * 0.7)
		_put(way * wide * 0.3, unit * 0.6, 1.3 if i % 2 else 0.9, way * wide * 0.75, 0.2, 0.6)


## 몸 둘레를 도는 붙잡은 탄환. 한 번에 잠깐만 그리고, 돌린 채로 이어 그려 도는 것처럼 보인다
func _build_beads(count: int) -> void:
	const U := 0.11
	for i in count:
		var at := _way(TAU * i / count) * 1.05 + Vector3(0, 0.95, 0)
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					if absi(x) + absi(y) + absi(z) < 3:
						_put(at + Vector3(x, y, z) * U, U, 1.5 if y == 1 else 1.0)


## 떨어지거나 흩날리는 꽃잎, 동전, 종잇조각
func _build_petals(radius: float) -> void:
	for i in 44:
		var way := _way(i * 2.39996)
		var far := radius * sqrt(_rng.randf())
		_put(way * far * 0.3 + Vector3(0, _rng.randf_range(0.3, 1.0), 0), _rng.randf_range(0.09, 0.17), _rng.randf_range(0.45, 1.15), way.rotated(Vector3.UP, 0.8) * far * 0.8, _rng.randf() * 0.15, _rng.randf_range(0.6, 0.85), _rng.randf_range(0.5, 1.6))


# --- 유물의 모습 ---

## 밀려 나가는 파도. 물마루가 솟으며 말려 넘어지고, 뒤로 물살이 깔린다
func _build_billow(radius: float, angle: float, tall: float) -> void:
	var unit := clampf(radius * 0.045, 0.15, 0.3)
	var half := deg_to_rad(angle) * 0.5
	var from := minf(radius * 0.15, 0.8)
	var count := maxi(int(half * 2.0 * radius / (unit * 1.05)), 5)
	var waves := 2 if tall > 1.5 else 1
	for w in waves:
		var late := 0.24 * w
		var far := radius * (1.0 - 0.3 * w)
		for i in count:
			var way := _way(-half + 2.0 * half * (i + 0.5) / count)
			var crest := tall * (0.84 + 0.13 * sin(i * 0.7 + w * 2.0) + 0.16 * _rng.randf()) * (1.0 - 0.3 * w)
			var cells := maxi(int(crest / unit), 3)
			for j in cells:
				var t := float(j) / (cells - 1)
				var lean := (t * t - 1.0) * tall * 0.6
				var heat := 1.75 if j >= cells - 1 else (1.3 if j == cells - 2 and i % 3 == 0 else lerpf(0.72, 0.98, t))
				_put(way * from + Vector3(0, unit * (j * 0.35 + 0.5), 0), unit * (1.1 if j >= cells - 1 else 1.0), heat, way * maxf(far - from + lean, 0.1), late, 0.97 - late, unit * j * 0.75)
			if i % 2 == 0:
				# 물마루에서 튀는 물방울
				_put(way * (far * 0.45), unit * 0.6, 1.6, way * far * _rng.randf_range(0.4, 0.62), late + 0.18, 0.6, tall * _rng.randf_range(1.0, 1.7))
	for i in clampi(int(radius * radius * angle / 360.0 * 7.0), 10, 260):
		var far := sqrt(_rng.randf())
		_put(_way(_rng.randf_range(-half, half)) * radius * far * 0.92 + Vector3(0, 0.05, 0), unit * _rng.randf_range(0.8, 1.5), 1.35 if i % 6 == 0 else 0.85, Vector3.ZERO, 0.08 + far * 0.3, 0.6)


## 검 한 자루의 조각들. way로 누워 있고 go만큼 날아간다
func _sword(at: Vector3, way: Vector3, go: Vector3, unit: float, birth: float, life: float) -> void:
	var side := way.rotated(Vector3.UP, PI * 0.5)
	for i in range(-3, 12):
		_put(at + way * unit * i, unit, 1.8, go, birth, life)
		if i < 10:
			for s: float in [-1.0, 1.0]:
				_put(at + way * unit * i + side * unit * s, unit, 0.95, go, birth, life)
	for x in range(-4, 5):
		_put(at - way * unit * 4.0 + side * unit * x, unit * 1.1, 0.5, go, birth, life)
	for i in 4:
		_put(at - way * unit * (5.0 + i), unit, 0.32, go, birth, life)


## 날아가 베는 검. +Z로 length만큼
func _build_sword(length: float) -> void:
	_sword(Vector3.ZERO, Vector3.BACK, Vector3(0, 0, maxf(length - 0.7, 0.1)), 0.11, 0.0, 0.62)
	var cells := maxi(int(length / 0.14), 2)
	for i in cells:
		var t := float(i) / cells
		_put(Vector3(0, 0, t * length * 0.92), lerpf(0.05, 0.12, t), 1.0, Vector3.ZERO, 0.06 + t * t * 0.3, 0.42)
	for tilt: float in [0.7, -0.7]:
		_stroke(Vector3(0, 0, length), Vector3(cos(tilt), sin(tilt), 0), 0.95, 1.25, 0.34 + 0.05 * signf(tilt), 0.5)


## 가운데에서 사방으로 찔러 나가는 검 여럿
func _build_blades(radius: float, angle: float) -> void:
	var half := deg_to_rad(angle) * 0.5
	var many := clampi(int(radius * half * 2.0 / 0.95), 3, 16)
	for i in many:
		var way := _way(-half + 2.0 * half * (i + 0.5) / many)
		_sword(way * 0.5 + Vector3(0, 0.75, 0), way, way * maxf(radius - 1.5, 0.2), 0.1, 0.04 * (i % 3), 0.8)
		for k in 7:
			_put(way * radius * (0.2 + 0.1 * k) + Vector3(0, 0.75, 0), 0.05 + 0.01 * k, 0.95, Vector3.ZERO, 0.08 + 0.04 * k, 0.4)


## 카드 한 장의 조각들. 흰 테두리 안에 문양의 색이 있다. right와 up은 카드의 가로와 세로
func _card(at: Vector3, right: Vector3, up: Vector3, go: Vector3, unit: float, birth: float, life: float, lift: float = 0.0) -> void:
	for x in range(-2, 3):
		for y in range(-3, 4):
			var mark := absi(x) + absi(y) <= 1
			var rim := absi(x) == 2 or absi(y) == 3
			_put(at + right * unit * x + up * unit * y, unit, 0.8 if mark else (1.55 if rim else 2.1), go, birth, life, lift)


## 날아가 꽂히는 카드 한 장. +Z로 length만큼
func _build_card(length: float) -> void:
	_card(Vector3(0, 0.9, 0), Vector3(0.9, 0.44, 0), Vector3(0, 0.25, 0.97), Vector3(0, 0, maxf(length - 0.3, 0.1)), 0.085, 0.0, 0.75)
	var cells := maxi(int(length / 0.22), 2)
	for i in cells:
		var t := float(i) / cells
		_put(Vector3(0, 0.9, t * length * 0.9), lerpf(0.04, 0.09, t), 1.0, Vector3.ZERO, 0.05 + t * t * 0.35, 0.4)


## 가운데에서 사방으로 흩어지는 카드 여럿. 저마다 다르게 기울어 있다
func _build_cards(radius: float, angle: float) -> void:
	var half := deg_to_rad(angle) * 0.5
	var many := clampi(int(radius * half * 2.0 / 0.8), 4, 18)
	for i in many:
		var way := _way(-half + 2.0 * half * (i + 0.5) / many)
		var side := way.rotated(Vector3.UP, PI * 0.5)
		var tilt := _rng.randf_range(-0.7, 0.7)
		var spin := _rng.randf_range(-0.6, 0.6)
		var right := side.rotated(way, tilt)
		var up := way.rotated(side, -0.5 - 0.4 * _rng.randf()).rotated(way, tilt)
		var far := maxf(radius - 0.8, 0.3) * (1.0 if i % 2 == 0 else 0.62)
		_card(way * 0.35 + Vector3(0, 0.7 + 0.25 * (i % 3), 0), right.rotated(Vector3.UP, spin), up.rotated(Vector3.UP, spin), way * far, 0.09, 0.03 * (i % 3), 0.85, _rng.randf_range(0.0, 0.5))


## 영혼 하나의 조각들. 눈이 뚫린 둥근 머리 뒤로 넓은 옷자락이 나부끼다 세 갈래로 흩어진다. way를 보고 go만큼 날아간다
func _ghost(at: Vector3, way: Vector3, go: Vector3, unit: float, birth: float, life: float, lift: float = 0.0) -> void:
	var side := way.rotated(Vector3.UP, PI * 0.5)
	# 위에서 내려다보는 화면이라 얼굴이 비스듬히 위를 본다
	var up := Vector3.UP.rotated(side, -0.5)
	var front := way.rotated(side, -0.5)
	for x in range(-2, 3):
		for y in range(-2, 3):
			if absi(x) + absi(y) > 3:
				continue
			var eye := absi(x) == 1 and y in [0, 1]
			_put(at + (side * x + up * y + front) * unit, unit, 0.1 if eye else (1.6 if y > 0 else 1.4), go, birth, life, lift)
			if not eye:
				_put(at + (side * x + up * y) * unit, unit, 1.15, go, birth, life, lift)
	for i in 6:
		var sway := sin(i * 0.8) * unit * 0.7
		for x in range(-2, 3):
			# 끝자락은 가운데와 양쪽만 남아 갈라진다
			if i > 3 and absi(x) == 1:
				continue
			if i > 4 and x == 0:
				continue
			_put(at - way * unit * (1.0 + i) + side * (sway + unit * x) - up * unit * (0.6 + 0.45 * i), unit * (1.0 - 0.09 * i), 1.25 - 0.13 * i, go, birth + 0.012 * i, life - 0.02 * i, lift)


## 달려드는 영혼 하나. +Z로 length만큼
func _build_ghost(length: float) -> void:
	_ghost(Vector3(0, 0.95, 0), Vector3.BACK, Vector3(0, 0, maxf(length - 0.3, 0.1)), 0.1, 0.0, 0.8)


## 터져 나와 둘레를 휩쓰는 영혼 여럿
func _build_ghosts(radius: float, angle: float) -> void:
	var half := deg_to_rad(angle) * 0.5
	var many := clampi(int(radius * half * 2.0 / 1.9), 3, 11)
	for i in many:
		var way := _way(-half + 2.0 * half * (i + 0.5) / many)
		# 곧게 퍼지지 않고 한쪽으로 휘감아 돈다
		var turned := way.rotated(Vector3.UP, 0.55)
		_ghost(way * 0.5 + Vector3(0, 0.7 + 0.3 * (i % 2), 0), turned, turned * maxf(radius - 0.9, 0.3), 0.105, 0.05 * (i % 3), 0.85, 0.35 + 0.3 * (i % 2))


## 둘러서서 밀고 나가는 방패들
func _build_bulwark(radius: float, angle: float) -> void:
	const U := 0.12
	const FACE := ["0111110", "1122211", "1123211", "1122211", "0112110", "0011100", "0001000"]
	var half := deg_to_rad(angle) * 0.5
	var many := clampi(int(radius * half * 2.0 / 1.15), 2, 18)
	for i in many:
		var way := _way(-half + 2.0 * half * (i + 0.5) / many)
		var side := way.rotated(Vector3.UP, PI * 0.5)
		var from := minf(radius * 0.35, 1.2)
		for y in 7:
			for x in 7:
				var mark := int(FACE[y][x])
				if mark > 0:
					_put(way * from + side * (x - 3) * U + Vector3(0, 0.25 + (6 - y) * U, 0), U, [0.0, 0.72, 1.15, 1.8][mark], way * (radius - from), 0.03 * (i % 3), 0.9)
	var rim := int(radius * half * 2.0 / 0.3)
	for i in rim:
		_put(_way(-half + 2.0 * half * (i + 0.5) / rim) * radius + Vector3(0, 0.08, 0), 0.1, 1.2, Vector3.ZERO, 0.3, 0.6)


## 둥글게 둘러선 방패들. 제자리에 서 있어서, 조금씩 돌려 가며 이어 그리면 방벽이 남아 있는 것처럼 보인다
func _build_rampart(radius: float) -> void:
	const U := 0.1
	const FACE := ["0111110", "1122211", "1123211", "1122211", "0112110", "0011100", "0001000"]
	var many := clampi(int(radius * TAU / 1.7), 4, 10)
	for i in many:
		var way := _way(TAU * i / many)
		var side := way.rotated(Vector3.UP, PI * 0.5)
		for y in 7:
			for x in 7:
				var mark := int(FACE[y][x])
				if mark > 0:
					_put(way * radius + side * (x - 3) * U + Vector3(0, 0.2 + (6 - y) * U, 0), U, [0.0, 0.72, 1.15, 1.8][mark])
	var rim := int(radius * TAU / 0.26)
	for i in rim:
		_put(_way(TAU * i / rim) * radius + Vector3(0, 0.06, 0), 0.09, 1.3)


## 머리 위에 뜬 먹구름
func _build_cloud(wide: float) -> void:
	for i in 46:
		var way := _way(_rng.randf() * TAU) * sqrt(_rng.randf())
		var high := (1.0 - way.length()) * 0.45
		_put(way * wide * 0.5 + Vector3(0, 3.1 + _rng.randf_range(-0.1, 1.0) * high, 0), _rng.randf_range(0.2, 0.32), 0.55 + high * 1.4)


## 피어오르는 아지랑이: 물결치며 오르는 가는 줄기들
func _build_shimmer(radius: float, angle: float) -> void:
	const U := 0.15
	var half := deg_to_rad(angle) * 0.5
	var many := clampi(int(radius * radius * angle / 360.0 * 3.0), 7, 70)
	for i in many:
		var far := sqrt((i + 0.5) / many)
		var turn := i * 2.39996 if angle >= 360.0 else _rng.randf_range(-half, half)
		var foot := _way(turn) * radius * far
		var cells := 7 + _rng.randi() % 6
		for j in cells:
			var t := float(j) / cells
			_put(foot + Vector3(sin(j * 0.75 + i) * 0.22, 0.1 + j * U, 0), U * (1.3 - 0.7 * t), 1.45 if j % 5 == 0 else 1.0 - 0.25 * t, Vector3(0, 0.55, 0), far * 0.25 + t * 0.18, 0.55)


## 튀어 오르는 금화
func _build_coins(radius: float, angle: float) -> void:
	const U := 0.085
	var half := deg_to_rad(angle) * 0.5
	for i in clampi(int(4.0 + radius * radius * angle / 360.0 * 1.6), 5, 26):
		var way := _way(_rng.randf_range(-half, half))
		var go := way * radius * _rng.randf_range(0.35, 0.95)
		var high := _rng.randf_range(0.7, 1.8)
		var birth := _rng.randf() * 0.12
		var at := way * 0.2 + Vector3(0, 0.35, 0)
		for x in range(-2, 3):
			for y in range(-2, 3):
				if absi(x) + absi(y) < 4 and Vector2(x, y).length() < 2.3:
					_put(at + Vector3(x, y * 0.8, -y * 0.5) * U, U, 1.7 if x == 0 and absi(y) < 2 else (0.95 if absi(x) + absi(y) < 3 else 0.72), go, birth, 0.85, high)


## 바닥에 펼쳐지는 눈 결정과 솟는 얼음
func _build_crystal(radius: float, angle: float) -> void:
	const U := 0.12
	var half := deg_to_rad(angle) * 0.5
	var arms := 6 if angle >= 360.0 else maxi(int(angle / 40.0), 2)
	for a in arms:
		var way := _way(-half + 2.0 * half * (a + 0.5) / arms)
		var side := way.rotated(Vector3.UP, PI * 0.5)
		var cells := maxi(int(radius / U), 4)
		for i in cells:
			var t := float(i) / cells
			_put(way * U * i + Vector3(0, 0.07, 0), U * 1.2, 1.7, Vector3.ZERO, t * 0.22, 0.72)
			if i > 2 and i % maxi(int(cells / 4.0), 2) == 0:
				for k in range(1, 2 + int(radius * 1.2 * (1.0 - t))):
					for s: float in [-1.0, 1.0]:
						_put(way * U * (i + k * 0.8) + side * U * k * s + Vector3(0, 0.07, 0), U, 0.95, Vector3.ZERO, t * 0.22 + 0.03 * k, 0.65)
		_spike(way * radius * 0.86, way * 0.5, clampf(radius * 0.45, 0.7, 1.7), 0.34, 0.2, 0.7)
		_spike(way * radius * 0.6 + side * 0.25, way * 0.4 + side * 0.3, clampf(radius * 0.32, 0.5, 1.2), 0.26, 0.14, 0.7)


## 몰아치는 눈보라
func _build_blizzard(radius: float) -> void:
	for i in clampi(int(radius * radius * 5.0), 24, 130):
		var far := sqrt(_rng.randf())
		var way := _way(_rng.randf() * TAU)
		var side := way.rotated(Vector3.UP, PI * 0.5)
		var high := _rng.randf_range(0.1, 1.9)
		var size := _rng.randf_range(0.07, 0.17)
		var birth := _rng.randf() * 0.4
		var go := side * _rng.randf_range(1.0, 1.9) + Vector3(0, -0.5, 0)
		for k in 3 if i % 3 == 0 else 1:
			_put(way * radius * far + Vector3(0, high, 0) - side * k * size, size * (1.0 - 0.25 * k), 1.6 - 0.4 * k, go, birth, 0.6)


## 네 갈래로 빛나는 별
func _build_stars(radius: float) -> void:
	const U := 0.13
	for i in clampi(int(radius * 7.0), 7, 36):
		var way := _way(i * 2.39996)
		var at := way * radius * sqrt(_rng.randf()) * 0.6 + Vector3(0, _rng.randf_range(0.2, 0.9), 0)
		var long := 2 + _rng.randi() % 2
		var birth := _rng.randf() * 0.3
		var go := way * radius * 0.35 + Vector3(0, _rng.randf_range(0.5, 1.1), 0)
		_put(at, U * 1.5, 1.8, go, birth, 0.68)
		for k in range(1, long + 1):
			for way4: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT]:
				_put(at + way4 * U * k, U * (1.1 - 0.25 * k), 1.2 if k == 1 else 0.85, go, birth, 0.66)


## 빛의 폭발. 가운데의 빛줄기가 곧게 솟고, 여덟 갈래 빛살이 바닥을 따라 뻗은 뒤 고리로 퍼진다
func _build_radiance(radius: float) -> void:
	const U := 0.15
	var tall := 3.0 + radius * 0.9
	for i in int(tall / U):
		var up := i * U
		var wide := maxf(radius * 0.26 * (1.0 - up / tall), 0.05)
		var birth := 0.16 * up / tall
		for way4: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			_put(way4 * wide + Vector3(0, up, 0), U * 1.25, 1.5 if i % 5 != 0 else 1.0, way4 * wide * 0.4 + Vector3(0, 0.5, 0), birth, 0.62 - 0.2 * up / tall)
		if i % 2 == 0:
			_put(Vector3(0, up, 0), U * 1.9, 1.9, Vector3(0, 0.7, 0), birth, 0.7 - 0.25 * up / tall)
	for ray in 8:
		var way := _way(TAU * ray / 8.0 + 0.2)
		var reach := radius * (1.05 if ray % 2 == 0 else 0.72)
		var count := int(reach / U)
		for k in range(1, count):
			var t := float(k) / count
			_put(way * reach * t + Vector3(0, 0.12, 0), U * (1.7 - 1.1 * t), 1.7 - 0.9 * t, way * reach * 0.22, 0.12 * t, 0.6)
			if t < 0.55:
				for side: float in [-1.0, 1.0]:
					_put(way * reach * t + way.rotated(Vector3.UP, PI * 0.5) * side * U * (1.2 - t) + Vector3(0, 0.1, 0), U * (1.2 - t), 0.95, way * reach * 0.2, 0.12 * t, 0.5)
	# 가슴 높이의 한 점에서 사방으로 터져 나가는 빛살
	var heart := Vector3(0, 0.9, 0)
	for i in 22:
		var lift := 1.0 - (i + 0.5) / 22.0 * 1.1
		var turn := i * 2.39996
		var way := Vector3(cos(turn) * sqrt(maxf(1.0 - lift * lift, 0.0)), lift, sin(turn) * sqrt(maxf(1.0 - lift * lift, 0.0)))
		var reach := radius * _rng.randf_range(0.75, 1.15)
		for k in 6:
			var t := (k + 1) / 6.0
			_put(heart + way * reach * t * 0.45, U * (1.9 - 1.2 * t), 1.9 - 0.9 * t, way * reach * (0.35 + 0.5 * t), 0.05 * t, 0.5 + 0.15 * t)
	for i in 26:
		var way := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.4, 1), _rng.randf_range(-1, 1)).normalized()
		_put(heart + way * radius * 0.2, U * 2.4, 1.9, way * radius * 0.25, 0.0, 0.34)
	var beads := int(TAU * radius / 0.24)
	for i in beads:
		var way := _way(TAU * i / beads)
		_put(way * radius * 0.45 + Vector3(0, 0.1, 0), 0.13 if i % 2 == 0 else 0.09, 1.3 if i % 3 == 0 else 0.8, way * radius * 0.5, 0.1, 0.7, 0.35 if i % 4 == 0 else 0.0)


## 얇은 고리 하나
func _build_hoop(radius: float) -> void:
	var count := int(TAU * radius / 0.26)
	for i in count:
		var way := _way(TAU * i / count)
		_put(way * radius * 0.8 + Vector3(0, 0.45, 0), 0.1, 1.3 if i % 4 == 0 else 0.85, way * radius * 0.2 + way.rotated(Vector3.UP, PI * 0.5) * 0.4, 0.0, 0.9)


# --- 각성이 터질 때의 모습 ---

## 검이나 방패가 꽂힌 자리에서 튀는 돌 부스러기
func _build_chips() -> void:
	for i in 14:
		var way := _way(_rng.randf() * TAU)
		_put(way * 0.1 + Vector3(0, 0.08, 0), _rng.randf_range(0.05, 0.1), _rng.randf_range(0.5, 1.2), way * _rng.randf_range(0.25, 0.7), 0.0, _rng.randf_range(0.6, 1.0), _rng.randf_range(0.2, 0.7))


## 몸을 감아 하늘로 오르는 한 줄기. phase로 여럿을 엇갈리게 놓는다
func _build_helix(radius: float, high: float, phase: float) -> void:
	for i in 90:
		var t := i / 90.0
		var way := _way(phase + t * TAU * 1.4)
		for k in 2:
			_put(way * radius * lerpf(1.0, 0.35, t) + Vector3(0, 0.1 + t * high - 0.09 * k, 0), lerpf(0.13, 0.05, t), 1.5 - 0.7 * k, way * 0.25, t * 0.42, 0.5, 0.1)


## 물기둥: 바닥에서 솟아 위에서 벌어진다
func _build_geyser(radius: float, high: float) -> void:
	for i in 130:
		var way := _way(_rng.randf() * TAU)
		var far := _rng.randf()
		_put(way * radius * 0.22 * far + Vector3(0, 0.1, 0), _rng.randf_range(0.08, 0.17), _rng.randf_range(0.5, 1.4), way * radius * _rng.randf_range(0.15, 0.95), _rng.randf() * 0.32, 0.66, high * (1.0 - 0.55 * far) * _rng.randf_range(0.6, 1.0))


## 불꽃: 갈래마다 휘며 타오른다
func _build_flame(radius: float) -> void:
	for i in 11:
		var way := _way(i * 2.39996)
		var foot := way * radius * sqrt((i + 0.5) / 11.0) * 0.8
		var tall := _rng.randf_range(0.9, 1.9)
		for j in 13:
			var t := j / 13.0
			_put(foot + Vector3(sin(t * 5.0 + i) * 0.16, t * tall, cos(t * 4.0 + i) * 0.12), lerpf(0.22, 0.06, t), 1.5 - 1.1 * t, Vector3(0, 0.55, 0), 0.03 * (i % 4) + t * 0.18, 0.6)


## 바닥에 찍히는 금화의 인장: 두 겹의 테와 가운데의 네모, 눈금
func _build_seal(radius: float) -> void:
	const U := 0.1
	for ring: Array in [[1.0, 1.3], [0.82, 0.8]]:
		var count := int(TAU * radius * ring[0] / (U * 1.2))
		for i in count:
			_put(_way(TAU * i / count) * radius * ring[0] + Vector3(0, 0.08, 0), U, ring[1], Vector3.ZERO, 0.16 * i / count, 0.8)
	var half := radius * 0.34
	for i in 40:
		var t := (i % 10) / 5.0 - 1.0
		var at: Vector3 = [Vector3(t, 0, -1), Vector3(1, 0, t), Vector3(-t, 0, 1), Vector3(-1, 0, -t)][i / 10]
		_put(at * half + Vector3(0, 0.08, 0), U * 1.2, 1.4, Vector3.ZERO, 0.1, 0.8)
	for i in 16:
		_put(_way(TAU * i / 16.0) * radius * 0.91 + Vector3(0, 0.08, 0), U * 1.3, 1.5, Vector3(0, 0.9, 0) if i % 2 else Vector3.ZERO, 0.12, 0.75)


## 장미: 다섯 겹의 꽃잎이 안에서 밖으로 벌어진다
func _build_rose(radius: float) -> void:
	for ring in 5:
		var many := 5 + ring * 3
		for i in many:
			var turn := TAU * (i + 0.5 * (ring % 2)) / many
			var way := _way(turn)
			var side := way.rotated(Vector3.UP, PI * 0.5)
			var far := radius * (0.14 + 0.19 * ring)
			for x in range(-2, 3):
				for y in 3 - absi(x) / 2:
					_put(way * far * 0.35 + side * x * 0.1 * (1.0 + 0.15 * ring) + Vector3(0, 0.55 - 0.09 * ring + 0.1 * y, 0), 0.12, 1.3 - 0.3 * y - 0.12 * absi(x), way * far * 0.65, 0.07 * ring, 0.72)


## 육각 방패로 짠 벽이 둘레에 솟는다
func _build_hexes(radius: float) -> void:
	const U := 0.08
	var many := maxi(int(TAU * radius / 1.05), 5)
	for row in 2:
		for i in many:
			var way := _way(TAU * (i + 0.5 * row) / many)
			var side := way.rotated(Vector3.UP, PI * 0.5)
			var middle := way * radius + Vector3(0, 0.55 + 0.8 * row, 0)
			for k in 24:
				var turn := TAU * k / 24.0
				var far := 0.42 * cos(PI / 6.0) / cos(fposmod(turn, PI / 3.0) - PI / 6.0)
				_put(middle + side * cos(turn) * far + Vector3(0, sin(turn) * far, 0), U, 1.3 if k % 4 == 0 else 0.9, way * 0.12, 0.12 * row + 0.02 * (i % 4), 0.75)
			_put(middle, U * 1.6, 1.5, way * 0.12, 0.12 * row, 0.75)


## 카드가 회오리처럼 솟는다
func _build_flurry(radius: float) -> void:
	for i in 16:
		var t := i / 16.0
		var way := _way(t * TAU * 2.0)
		var side := way.rotated(Vector3.UP, PI * 0.5)
		_card(way * radius * lerpf(0.75, 0.35, t) + Vector3(0, 0.25 + t * 1.6, 0), side, (Vector3.UP + way * 0.5).normalized(), way * 0.6 + side * 0.9 + Vector3(0, 0.7, 0), 0.07, t * 0.36, 0.56, 0.15)


## 큰 하트가 부풀며 터진다. 카메라를 본다
func _build_passion(size: float) -> void:
	for ring in 3:
		for i in 44:
			var a := TAU * i / 44.0
			var at := Vector3(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a), 0) / 17.0 * size
			_put(at * 0.35 + Vector3(0, 1.2, 0.3), 0.1, 1.4 - 0.35 * ring, at * (0.65 - 0.17 * ring), 0.05 * ring, 0.8)


## 바람의 고리: 여러 줄기가 낮게 돌며 퍼진다
func _build_cyclone(radius: float) -> void:
	for arm in 6:
		for i in 34:
			var t := i / 34.0
			var way := _way(TAU * arm / 6.0 + t * 2.4)
			_put(way * radius * (0.25 + 0.6 * t) + Vector3(0, 0.25 + 0.22 * (arm % 3), 0), lerpf(0.13, 0.04, t), 1.4 - 0.8 * t, way.rotated(Vector3.UP, PI * 0.5) * 1.1, t * 0.3, 0.5)


# --- 이어지는 것 ---

## 막기: 앞에 세운 굽은 벽
func _build_wall(radius: float, angle: float) -> void:
	const U := 0.105
	var half := deg_to_rad(angle) * 0.5
	var across := int(radius * half * 2.0 / 0.125)
	for i in across:
		var way := _way(-half + 2.0 * half * (i + 0.5) / across)
		for j in 9:
			var border := i == 0 or i == across - 1 or j == 0 or j == 8
			# 안쪽은 그물눈만 남겨 적이 비쳐 보인다
			if not border and (i + j) % 4 != 0 and (i - j + 40) % 4 != 0:
				continue
			_put(way * (radius - 0.02 * absf(j - 4)) + Vector3(0, 0.12 + j * 0.125, 0), U, 0.92 if border else 0.5, Vector3.ZERO, 0, 1, 0, i * 0.35 + j * 0.2)


## 바닥을 두르는 낮은 결계
func _build_ring(radius: float) -> void:
	var count := int(TAU * radius / 0.2)
	for i in count:
		var way := _way(TAU * i / count)
		_put(way * radius + Vector3(0, 0.09, 0), 0.12, 0.7 if i % 4 else 1.0, Vector3.ZERO, 0, 1, 0, i * 0.12)
		if i % 8 == 0:
			for j in 3:
				_put(way * radius + Vector3(0, 0.22 + 0.13 * j, 0), 0.1 - 0.02 * j, 0.95 - 0.2 * j, Vector3.ZERO, 0, 1, 0, i * 0.12)


## 몸을 두르는 물결 띠: 높낮이가 출렁이고 마루가 희다
func _build_band(radius: float, waves: int) -> void:
	var count := int(TAU * radius / 0.085)
	for i in count:
		var turn := TAU * i / count
		var rise := sin(turn * waves)
		for k in 2:
			_put(_way(turn) * radius + Vector3(0, 0.1 * rise - 0.08 * k, 0), 0.09 - 0.02 * k, 1.05 + 0.3 * rise - 0.4 * k, Vector3.ZERO, 0, 1, 0, turn * 2.0)


## 발밑을 두르는 가시덩굴
func _build_wreath(radius: float) -> void:
	var count := int(TAU * radius / 0.09)
	for i in count:
		var turn := TAU * i / count
		for s in 2:
			var at := _way(turn) * (radius + 0.09 * sin(turn * 9.0 + PI * s)) + Vector3(0, 0.1 + 0.07 * cos(turn * 9.0 + PI * s), 0)
			_put(at, 0.1, 0.5 if i % 3 else 0.8, Vector3.ZERO, 0, 1, 0, turn)
		if i % 6 == 0:
			for j in 3:
				_put(_way(turn) * (radius + 0.1 + 0.05 * j) + Vector3(0, 0.16 + 0.09 * j, 0), 0.08 - 0.018 * j, 0.7 + 0.35 * j, Vector3.ZERO, 0, 1, 0, turn)


## 발밑에서 도는 바람 줄기 셋
func _build_gale(radius: float) -> void:
	for arm in 3:
		for i in 22:
			var t := i / 22.0
			_put(_way(TAU * arm / 3.0 + t * 1.5) * radius * (1.0 + 0.12 * arm) + Vector3(0, 0.15 + 0.45 * arm, 0), lerpf(0.1, 0.035, t), 1.3 - 0.7 * t, Vector3.ZERO, 0, 1, 0, t)


## 몸을 감싸는 보호막
func _build_dome(radius: float) -> void:
	for j in range(-3, 6):
		var tilt := j * 0.27
		var count := int(TAU * radius * cos(tilt) / 0.24)
		for i in count:
			if (i + j + 9) % 3 != 0:
				_put(_way(TAU * i / count) * radius * cos(tilt) + Vector3(0, radius * sin(tilt), 0), 0.085, 0.6 if (i + j) % 2 else 0.85, Vector3.ZERO, 0, 1, 0, i * 0.4 + j)


## 광선. +Z로 length까지. 꼬리표가 거리라서 clip으로 자른다
func _build_beam(width: float, length: float) -> void:
	const U := 0.17
	for i in int(length / U):
		var z := (i + 0.5) * U
		_put(Vector3(0, 0.8, z), U * 1.5, 1.0, Vector3.ZERO, 0, 1, 0, z)
		for s in 3:
			var turn := z * 3.2 + TAU * s / 3.0
			_put(Vector3(cos(turn) * width * 0.85, 0.8 + sin(turn) * minf(width, 0.6) * 0.85, z), U * 0.85, 0.6 if s else 0.4, Vector3.ZERO, 0, 1, 0, z)


## 규칙이 움직이는 고리의 벽. progress 0이 from, 1이 to. 꼬리표가 각도
func _build_surge(from: float, to: float) -> void:
	const U := 0.17
	var count := int(TAU * to / 0.3)
	for i in count:
		var turn := -PI + TAU * (i + 0.5) / count
		var way := _way(turn)
		for j in 2 + (i * 7 + i / 3) % 3:
			_put(way * from + Vector3(0, U * (j + 0.5), 0), U, 1.0 - 0.24 * j, way * (to - from), 0, 1, 0, turn)


# --- 물건: 조각마다 색이 다르다 ---

static func solid(kind: String, args: Array) -> MultiMeshInstance3D:
	var out := Voxel.new()
	var key := "solid_%s%s" % [kind, args]
	if not _made.has(key):
		if _made.size() >= KEEP:
			_made.erase(_made.keys()[0])
		out._buffer = PackedFloat32Array()
		out.callv("_solid_" + kind, args)
		_made[key] = _pack(out._buffer)
		out._buffer = PackedFloat32Array()
	out.multimesh = _made[key]
	if _solid == null:
		_solid = ShaderMaterial.new()
		_solid.shader = load("res://scripts/look/voxel_solid.gdshader")
	out.material_override = _solid
	out.cast_shadow = SHADOW_CASTING_SETTING_OFF
	return out


func _dot(at: Vector3, size: float, color: Color) -> void:
	_buffer.append_array(PackedFloat32Array([size, 0, 0, at.x, 0, size, 0, at.y, 0, 0, size, at.z, color.r, color.g, color.b, 1, 0, 0, 0, 0]))


## 리샤의 무지개 방패: 둥글고 가운데가 도톰하다
func _solid_shield(radius: float) -> void:
	const U := 0.09
	var wide := int(radius / U)
	for x in range(-wide, wide + 1):
		for z in range(-wide, wide + 1):
			var far := Vector2(x, z).length() * U
			if far > radius:
				continue
			var hue := Color.from_hsv(fposmod(atan2(x, z) / TAU, 1.0), 0.75, 1.0)
			var edge := far > radius - U * 1.2
			var color := Color(1.0, 0.97, 0.85) if edge or far < U * 1.6 else hue
			for y in 1 + int(far < radius * 0.35) + int(edge):
				_dot(Vector3(x, y, z) * U, U, color)


func _solid_arrow(tone: Color) -> void:
	const U := 0.075
	for i in 11:
		_dot(Vector3(0, 0, (i - 6) * U), U, Color(0.93, 0.84, 0.66) if i % 3 else Color(0.72, 0.56, 0.38))
	for item: Array in [[0, 0, 7], [0, 0, 6], [1, 0, 5], [-1, 0, 5], [0, 1, 5], [0, -1, 5], [0, 0, 5], [2, 0, 4], [-2, 0, 4]]:
		_dot(Vector3(item[0], item[1], item[2]) * U, U * 1.15, tone.lightened(0.5) if item[2] >= 6 else tone)
	for k in 3:
		for side: int in [-1, 1]:
			_dot(Vector3(side, 0, -6 - k) * U, U, tone.lightened(0.25))
			_dot(Vector3(0, side, -6 - k) * U, U, tone.darkened(0.15))


## 루이의 번개의 창: 하얀 심과 지그재그로 두른 번개, 넓은 촉
func _solid_spear(tone: Color) -> void:
	const U := 0.1
	for i in range(-14, 10):
		_dot(Vector3(0, 0, i) * U, U * 1.25, Color.WHITE)
		var side := [1, 2, 1, 0, -1, -2, -1, 0][posmod(i, 8)] as int
		_dot(Vector3(side, 0, i) * U, U, tone.lightened(0.35))
		_dot(Vector3(0, -side, i) * U, U, tone)
	for k in 7:
		var wide := 4 - absi(k - 2)
		for x in range(-wide, wide + 1):
			_dot(Vector3(x, 0, 9 + k) * U, U * 1.1, Color.WHITE if absi(x) < wide - 1 else tone)


## 바닥에 새긴 마법진: 두 겹의 테, 눈금, 여섯 갈래 별
func _solid_circle(radius: float, tone: Color) -> void:
	const U := 0.075
	for ring: Array in [[1.0, tone], [0.86, tone.darkened(0.2)], [0.36, tone.lightened(0.4)]]:
		var count := int(TAU * radius * ring[0] / (U * 1.15))
		for i in count:
			_dot(_way(TAU * i / count) * radius * ring[0], U, ring[1])
	for i in 12:
		for k in 2:
			_dot(_way(TAU * i / 12.0) * radius * (0.91 + 0.045 * k), U, tone.lightened(0.5))
	for i in 6:
		var from := _way(TAU * i / 6.0) * radius * 0.86
		var to := _way(TAU * (i + 2) / 6.0) * radius * 0.86
		var many := int(from.distance_to(to) / (U * 1.3))
		for k in many:
			_dot(from.lerp(to, float(k) / many), U * 0.85, tone.lightened(0.15))


func _solid_blade(tone: Color) -> void:
	const U := 0.085
	for i in 13:
		_dot(Vector3(0, 0, (i - 3) * U), U, Color.WHITE if i > 9 else tone.lightened(0.45))
		if i < 11:
			for side: int in [-1, 1]:
				_dot(Vector3(side * U, 0, (i - 3) * U), U, tone)
	for x in range(-3, 4):
		_dot(Vector3(x, 0, -4) * U, U * 1.15, Color(1.0, 0.82, 0.42))
	for i in 3:
		_dot(Vector3(0, 0, -5 - i) * U, U, tone.darkened(0.5))


## 날아가는 카드. 앞면에 문양의 색 점이 있다
func _solid_card(tone: Color) -> void:
	const U := 0.07
	for x in range(-2, 3):
		for z in range(-3, 4):
			var edge := absi(x) == 2 or absi(z) == 3
			var mark := absi(x) + absi(z) <= 1
			_dot(Vector3(x, 0, z) * U, U, tone if mark else (Color(0.8, 0.84, 0.95) if edge else Color(0.99, 0.98, 1.0)))


## 던진 한손 도끼: 자루와 은빛 날, 붉은 테
func _solid_axe(tone: Color) -> void:
	const U := 0.08
	for i in range(-5, 5):
		_dot(Vector3(0, 0, i) * U, U, Color(0.36, 0.22, 0.2) if i % 3 else Color(0.5, 0.32, 0.28))
	for x in range(1, 5):
		for z in range(1, 5):
			if x < 3 and z in [1, 4] and x > 1:
				continue
			_dot(Vector3(x, 0, z) * U, U, tone if x == 4 else Color(0.86, 0.88, 0.95))


## 구슬: 앞쪽이 희고 뒤로 갈수록 제 색
func _solid_orb(radius: float, tone: Color) -> void:
	var u := clampf(radius * 0.34, 0.06, 0.14)
	var wide := ceili(radius / u)
	for x in range(-wide, wide + 1):
		for y in range(-wide, wide + 1):
			for z in range(-wide, wide + 1):
				var far := Vector3(x, y, z).length() * u
				if far > radius or far < radius - u * 1.9:
					continue
				var hot := float(y + z) / wide
				_dot(Vector3(x, y, z) * u, u, tone.lerp(Color.WHITE, 0.75) if hot > 0.7 else (tone.lightened(0.2) if hot > -0.4 else tone.darkened(0.35)))


## 날아가는 초승달 검기
func _solid_crescent(tone: Color) -> void:
	const U := 0.1
	for i in range(-13, 14):
		var turn := i * 0.075
		var thick := 1 + int((1.0 - absf(i) / 13.0) * 3.0)
		for k in thick:
			var far := 1.35 - k * U
			var at := Vector3(sin(turn) * far, 0.0, cos(turn) * far - 0.9)
			_dot(at, U, tone.lerp(Color.WHITE, 0.7) if k == 0 else (tone.lightened(0.15) if k == 1 else tone.darkened(0.25)))


func _solid_shot(tone: Color) -> void:
	const U := 0.075
	for i in 7:
		_dot(Vector3(0, 0, (i - 3) * U), U * (1.3 if i > 3 else 1.0), Color.WHITE if i > 4 else (tone.lightened(0.25) if i > 1 else tone.darkened(0.2)))
	for side: int in [-1, 1]:
		_dot(Vector3(side * U, 0, U), U, tone)


# 상태 이상의 표시(StatusLook)

func _solid_bubble(radius: float, tone: Color) -> void:
	const U := 0.055
	var wide := ceili(radius / U)
	for x in range(-wide, wide + 1):
		for y in range(-wide, wide + 1):
			for z in range(0, wide + 1):
				var far := Vector3(x, y, z).length() * U
				if far <= radius and far > radius - U * 1.4:
					_dot(Vector3(x, y, z) * U, U, Color.WHITE if x < 0 and y > 0 and Vector2(x + wide * 0.4, y - wide * 0.4).length() < 1.1 else tone.lerp(Color.WHITE, 0.15 * z / wide))


## 육각 방패 한 장. +Z를 본다
func _solid_hexagon(tone: Color) -> void:
	const U := 0.062
	for x in range(-6, 7):
		for y in range(-6, 7):
			var at := Vector2(x + 0.5 * (y % 2), y * 0.9)
			var far := maxf(absf(at.y), absf(at.y) * 0.5 + absf(at.x) * 0.866)
			if far > 5.2:
				continue
			if far > 4.1:
				_dot(Vector3(at.x, at.y, 0) * U, U * 1.1, tone.lerp(Color.WHITE, 0.55))
			elif far < 1.3 or (x + y) % 3 == 0:
				_dot(Vector3(at.x, at.y, 0) * U, U * 0.9, tone if far >= 1.3 else Color.WHITE)


## 작은 고추. variety 1은 뒤집힌 모양
func _solid_pepper(variety: int) -> void:
	const U := 0.06
	var red := Color(0.95, 0.2, 0.12)
	for item: Array in [[0, 3, 2], [0, 2, 2], [0, 1, 2], [1, 0, 1], [1, -1, 1], [2, -2, 1], [3, -3, 0]]:
		var side: int = item[0] * (1 if variety == 0 else -1)
		for k in range(0, int(item[2]) + 1):
			_dot(Vector3((side + k * 0.7) * U, item[1] * U, 0), U * 1.15, red.lightened(0.45) if k == 0 and item[1] > 0 else red.darkened(0.12 * k))
			if item[2] == 2:
				_dot(Vector3((side + k * 0.7) * U, item[1] * U, U), U, red.lightened(0.15))
	for k in 3:
		_dot(Vector3((0.5 + k * 0.3) * U, (4 + k) * U, 0), U, Color(0.35, 0.75, 0.25))


## 쌉쌀한 풀잎 한 장
func _solid_leaf(variety: int) -> void:
	const U := 0.06
	var green := Color(0.38, 0.72, 0.36) if variety == 0 else Color(0.5, 0.8, 0.42)
	for y in range(-4, 5):
		var wide := [0, 1, 2, 3, 3, 2, 2, 1, 0][y + 4] as int
		for x in range(-wide, wide + 1):
			_dot(Vector3(x, y, 0) * U, U * 1.1, green.lightened(0.4) if x == 0 else green.darkened(0.1 * absi(x)))


## 꼬리를 끄는 작은 정령: 밝은 알맹이와 흐려지는 꼬리
func _solid_wisp(tone: Color) -> void:
	const U := 0.075
	for item: Vector3 in [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(0, 0, 1), Vector3(1, 1, 1), Vector3(1, 0, 1), Vector3(0, 1, 1)]:
		_dot(item * U, U * 1.15, tone.lerp(Color.WHITE, 0.6))
	for item: Vector3 in [Vector3(-1, 0, 0), Vector3(2, 1, 0), Vector3(0, 2, 0), Vector3(1, -1, 0), Vector3(0, 1, 2)]:
		_dot(item * U, U, tone)
	for k in 3:
		_dot(Vector3(0.4 - 0.35 * k, 2.8 + k * 0.9, 0) * U, U * (0.9 - 0.22 * k), tone.lerp(Color.WHITE, 0.25))


func _solid_heart(tone: Color) -> void:
	const U := 0.065
	for item: Array in [[2, [-2, -1, 1, 2]], [1, [-3, -2, -1, 0, 1, 2, 3]], [0, [-3, -2, -1, 0, 1, 2, 3]], [-1, [-2, -1, 0, 1, 2]], [-2, [-1, 0, 1]], [-3, [0]]]:
		for x: int in item[1]:
			_dot(Vector3(x, item[0], 0) * U, U * 1.05, Color.WHITE if x == -2 and item[0] == 1 else (tone if item[0] > -1 else tone.darkened(0.12)))


## 몸에서 삐죽 나온 검은 가시. 끝이 핏빛이다. +Z로 뻗는다
func _solid_thorn(long: int) -> void:
	const U := 0.09
	for i in long + 3:
		var t := float(i) / (long + 2)
		var size := U * lerpf(1.9, 0.75, t)
		_dot(Vector3(0, U * 0.35 * i * t, i * U), size, Color(0.13, 0.1, 0.16) if t < 0.6 else Color(0.85, 0.14, 0.26).lerp(Color(1.0, 0.75, 0.75), maxf(t - 0.8, 0.0) * 4.0))


## 가시덩굴로 엮은 사슬의 고리 하나. 가시 끝은 핏빛, 셋에 하나는 포도알이 달린다
func _solid_vine_link(variety: int) -> void:
	const U := 0.076
	var bark := [Color(0.16, 0.13, 0.2), Color(0.13, 0.17, 0.13), Color(0.2, 0.13, 0.22)][variety] as Color
	for z in range(-3, 4):
		var wide := 2 if absi(z) < 3 else 1
		for x in range(-wide, wide + 1):
			if absi(x) == wide or absi(z) == 3:
				_dot(Vector3(x, 0, z) * U, U * 1.25, bark.lightened(0.16 if z > 0 else 0.0))
	for side: int in [-1, 1]:
		_dot(Vector3(side * 3, 0.6, side) * U, U, Color(0.5, 0.1, 0.2))
		_dot(Vector3(side * 4, 1.1, side) * U, U * 0.75, Color(0.92, 0.2, 0.32))
	if variety == 0:
		for i in 3:
			_dot(Vector3([-1, 1, 0][i], -1.4 - (1.2 if i == 2 else 0.0), 0) * U, U * 1.6, Color(0.5, 0.24, 0.72) if i < 2 else Color(0.68, 0.4, 0.9))


## 사슬 낫의 날: 크게 굽은 갈고리. +Z로 나아가며 날끝은 손에 든 낫처럼 희고 그 뒤가 핏빛이다
func _solid_hook(tone: Color) -> void:
	const U := 0.075
	for i in 15:
		var a := lerpf(-0.5, 2.5, i / 14.0)
		var middle := Vector3(cos(a) * 0.4 - 0.28, 0, sin(a) * 0.42 + 0.08)
		var inward := Vector3(-cos(a), 0, -sin(a))
		var thick := lerpf(3.4, 0.6, i / 14.0)
		for k in ceili(thick):
			_dot(middle + inward * k * U * 0.9, U * 1.1, Color(0.95, 0.9, 1.0) if k == ceili(thick) - 1 else (tone if k == ceili(thick) - 2 else Color(0.2, 0.17, 0.26)))
		if i % 4 == 1:
			_dot(middle - inward * U * 1.3, U * 0.9, Color(0.13, 0.1, 0.16))
	for i in 4:
		_dot(Vector3(0.02, 0, -0.12 - i * U), U * 1.2, Color(0.16, 0.13, 0.2))
	for side: int in [-1, 1]:
		_dot(Vector3(side * U * 1.4, 0, -0.1), U * 1.1, tone)


func _solid_ice(tall: int) -> void:
	const U := 0.1
	for i in tall:
		var t := float(i) / tall
		_dot(Vector3(0, (i + 0.5) * U, 0), U * lerpf(1.9, 0.8, t), Color(0.42, 0.74, 0.98).lerp(Color(0.95, 1.0, 1.0), t))


func _solid_coin() -> void:
	const U := 0.07
	for x in range(-3, 4):
		for y in range(-3, 4):
			var far := Vector2(x, y).length()
			if far < 3.4:
				_dot(Vector3(x, y, 0) * U, U * 1.15, Color(1.0, 0.95, 0.6) if far > 2.5 else (Color(0.86, 0.16, 0.16) if x == 0 or absi(y) == 1 and absi(x) == 1 else Color(1.0, 0.74, 0.2)))


func _solid_chevron(tone: Color) -> void:
	const U := 0.075
	for i in range(-3, 4):
		for k in 2:
			_dot(Vector3(i * U, (absi(i) + k) * U, 0), U * 1.05, tone if k == 0 else tone.lightened(0.45))


## 네 모서리와 네 눈금으로 된 조준틀
func _solid_reticle(radius: float, tone: Color) -> void:
	const U := 0.075
	var count := int(TAU * radius / U)
	for i in count:
		var turn := TAU * i / count
		if absf(sin(turn * 2.0)) > 0.45:
			_dot(Vector3(cos(turn), sin(turn), 0) * radius, U * 1.1, tone)
	for i in 4:
		var way := Vector3(cos(PI * 0.5 * i), sin(PI * 0.5 * i), 0)
		for k in 4:
			_dot(way * (radius + U * (1.5 - k)), U * 1.1, Color(1.0, 0.85, 0.8) if k == 3 else tone.lightened(0.15))


## 두 쪽으로 쪼개진 갑옷 판
func _solid_crack_plate(tone: Color) -> void:
	const U := 0.085
	const FACE := ["11.111", "111.11", "11.111", "111.11", ".1.11.", "..1.1."]
	for y in 6:
		for x in 6:
			if FACE[y][x] == "1":
				var side := -1.0 if x < FACE[y].find(".", 2) else 1.0
				_dot(Vector3((x - 2.5) * U + side * 0.03, (3 - y) * U, 0), U, tone.lightened(0.35) if y == 0 else tone.darkened(0.12 * ((x + y) % 2)))


## 발밑에서 갈라져 나간 금
func _solid_crack(radius: float, tone: Color) -> void:
	const U := 0.085
	for arm in 5:
		var turn := TAU * arm / 5.0 + 0.3
		var at := Vector3.ZERO
		for i in int(radius / U):
			turn += [0.35, -0.5, 0.25, -0.1][(i / 2 + arm) % 4] * 0.5
			at += _way(turn) * U
			_dot(at, U * lerpf(1.5, 0.6, i * U / radius), tone.lightened(0.4) if i % 4 == 0 else tone.darkened(0.25))


## 외상 쪽지
func _solid_slip() -> void:
	const U := 0.07
	for x in range(-2, 3):
		for y in range(-3, 4):
			_dot(Vector3(x, y, 0) * U, U, Color(0.86, 0.2, 0.2) if y == -2 and x > 0 else (Color(0.45, 0.4, 0.38) if y in [2, 0] and absi(x) < 2 else Color(0.98, 0.95, 0.85)))


## 뒤에 남는 조각
static func trail(parent: Node3D, tone: Color, size: float = 0.1, count: int = 12, life: float = 0.28) -> CPUParticles3D:
	var out := Plume.cubes(parent, count, life, size * 0.6, Color(tone, 1.0), 0.05, 0.5, size)
	out.gravity = Vector3.ZERO
	out.spread = 180.0
	return out
