class_name LightRoad
extends Node3D
## 빛무리가 한 자리에서 다른 자리로 흘러가며 바닥에 빛의 길을 놓는다. 보이기만 하고 규칙에는 손대지 않는다.
## 통로 끝에서 항로 좌표를 찾았을 때(문 쪽으로)와, 신전에서 빛의 근원으로 가는 길이 열릴 때(ui/path_scene.gd) 쓴다

const TONES: Array[Color] = [Color(1.0, 0.9, 0.55), Color(1.0, 1.0, 0.95), Color(0.6, 0.88, 1.0)]
const EACH := 34
const TILE := 0.42
## 꼬리가 머리를 따라오는 데 걸리는 몫
const TAIL := 0.34

var game: Game
var line: Curve3D
## 머리가 끝에 닿는 데 걸리는 시간과, 그 뒤에 길이 남는 시간
var travel: float = 1.6
var stay: float = 1.0
var clock: float = 0.0
## 장면이 시계를 직접 돌릴 때는 스스로 흐르지 않는다
var driven: bool = false
var _motes: Array[MultiMeshInstance3D] = []
var _tiles: MultiMeshInstance3D
var _lamp: OmniLight3D


static func wanted() -> bool:
	return Look.can_draw()


static func make(owner_game: Game, from: Vector3, to: Vector3, bend: float = 0.0) -> LightRoad:
	var out := LightRoad.new()
	out.game = owner_game
	out.line = Curve3D.new()
	out.line.bake_interval = 0.2
	var way := to - from
	var side := Vector3(-way.z, 0, way.x).normalized() * bend
	out.line.add_point(from, Vector3.ZERO, way * 0.3 + side)
	out.line.add_point(to, -way * 0.3 + side, Vector3.ZERO)
	owner_game.add_child(out)
	return out


func _ready() -> void:
	for i in TONES.size():
		_motes.append(_many(TONES[i], EACH, Vector3.ONE, 2.2))
	_tiles = _many(Color(1.0, 0.86, 0.5), maxi(int(line.get_baked_length() / TILE), 2), Vector3(1.0, 0.05, 1.0), 1.5)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.9, 0.62)
	_lamp.omni_range = 6.0
	add_child(_lamp)
	refresh()


func _many(tone: Color, count: int, form: Vector3, power: float) -> MultiMeshInstance3D:
	var cube := BoxMesh.new()
	cube.size = form
	cube.material = StageSet.light(tone, power)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = cube
	many.instance_count = count
	var out := MultiMeshInstance3D.new()
	out.multimesh = many
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(out)
	return out


func _process(delta: float) -> void:
	if driven:
		return
	if not game.paused:
		clock += minf(delta, 0.05)
	refresh()
	if clock >= travel + stay:
		queue_free()


## 머리가 지나온 몫. 천천히 떠올라 빨라졌다가 끝에서 잦아든다
func reach() -> float:
	return smoothstep(0.0, 1.0, clampf(clock / travel, 0.0, 1.0))


func head() -> Vector3:
	return line.sample_baked(line.get_baked_length() * reach())


func refresh() -> void:
	var far := line.get_baked_length()
	var at := reach()
	var fade := 1.0 - smoothstep(travel + stay * 0.45, travel + stay, clock)
	var come := smoothstep(0.0, 0.25, clock)
	for k in _motes.size():
		var many := _motes[k].multimesh
		for i in many.instance_count:
			var seed_value := absi(hash(k * 977 + i * 31))
			var lag := float(seed_value % 1000) / 1000.0
			# 무리는 처음과 끝에서 모이고 가는 동안에는 길게 늘어진다
			var place := line.sample_baked(far * maxf(at - lag * TAIL * sin(PI * at), 0.0))
			var turn := clock * (2.4 + lag * 2.0) + float(seed_value / 1000 % 628) / 100.0
			var wide := 0.25 + 0.75 * float(seed_value / 7 % 100) / 100.0
			place += Vector3(cos(turn) * wide, 0.9 + sin(turn * 1.3) * 0.45 * wide + 0.5 * sin(PI * at), sin(turn) * wide)
			var size := (0.09 + 0.12 * (1.0 - lag)) * come * fade * (0.8 + 0.2 * sin(turn * 3.0))
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * maxf(size, 0.0001)), place))
	var tiles := _tiles.multimesh
	for i in tiles.instance_count:
		var share := (i + 0.5) / tiles.instance_count
		var place := line.sample_baked(far * share)
		var next := line.sample_baked(minf(far * share + 0.1, far))
		# 머리가 지나가면 톡 튀어나와 자리를 잡는다
		var since := clampf((at - share) * 9.0, 0.0, 1.0)
		var pop := since * (1.0 + 0.5 * sin(PI * since)) * fade
		var form := Basis(Vector3.UP, atan2(next.x - place.x, next.z - place.z)).scaled_local(Vector3(0.62 if i % 2 == 0 else 0.4, 1.0, TILE * 0.62) * maxf(pop, 0.0001))
		tiles.set_instance_transform(i, Transform3D(form, Vector3(place.x, 0.05, place.z)))
	_lamp.position = head() + Vector3(0, 1.4, 0)
	_lamp.light_energy = 3.0 * come * fade
