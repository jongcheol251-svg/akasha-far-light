extends Gimmick
## 아키츠의 용암 분출: 바닥이 달아오르다 용암이 솟아 한동안 고인다. 위에 서면 느려지고 계속 다친다. first(처음까지)
## 한 번에 두 곳. 하나는 사람의 발밑, 하나는 빈자리

const QUIET := 9.0
const WARN := 1.6
const STAY := 4.5
const PERIOD := QUIET + WARN + STAY
const RADIUS := 2.5
const DAMAGE := 3.0
const BEAT := 0.5

var _set: bool = false
var _lakes: Array[MeshInstance3D] = []


func build() -> void:
	clock = QUIET - float(spec.get("first", 3.5))
	if not Look.can_draw():
		return
	for i in 2:
		var mat := Gimmick.paint("melt")
		mat.set_shader_parameter("noise", StageSet.noise())
		if spec.has("tone"):
			mat.set_shader_parameter("tone", spec["tone"])
		var lake := Shapes.instance(Shapes.sector_mesh(RADIUS, 360.0), mat, Vector3.ZERO)
		lake.visible = false
		lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lake)
		_lakes.append(lake)


func run(_delta: float, on: bool) -> void:
	var t := fposmod(clock, PERIOD) - QUIET
	for lake in _lakes:
		# 솟을 때 확 퍼지고 식으면서 오그라든다
		lake.visible = on and _set and t >= WARN
		lake.scale = Vector3(1, 1, 1) * clampf(minf((t - WARN) / 0.15, (PERIOD - QUIET - t) / 0.5), 0.05, 1.0)
	if not on:
		return
	if t < 0.0:
		_set = false
		return
	if _set:
		return
	_set = true
	game.sfx.play("warn")
	var from := target().position
	var spots: Array[Vector3] = [Arena.clamp_walls(Vector3(from.x, 0, from.z), 0.6), game.terrain.free_spot(RADIUS, from)]
	for i in 2:
		var at := spots[i]
		if i < _lakes.size():
			_lakes[i].position = Vector3(at.x, 0.075, at.z)
		var hot := tone(Color(1.0, 0.36, 0.08))
		game.add_zone(at, {"radius": RADIUS, "damage": DAMAGE, "delay": WARN, "warn": WARN, "time": STAY, "interval": BEAT, "lisha": true, "foes": true, "color": hot, "plume": Color(hot.lightened(0.15), 0.85), "bare": true, "hollow": true,
			"status": {"id": "mire", "power": 0.0}, "tags": ["unblockable", "trap", "fire"]})
