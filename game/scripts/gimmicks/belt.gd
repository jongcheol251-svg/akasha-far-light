extends Gimmick
## 운반대: 위에 선 것을 한쪽으로 나른다. 가끔 방향이 바뀌며, 바뀌기 전에 깜박인다. at, size(반 크기), dir, flip(방향이 바뀌는 간격)

const SPEED := 2.6
const BLINK := 1.4

var dir: Vector3 = Vector3.RIGHT
var _mat: ShaderMaterial
var _drift: float = 0.0


func build() -> void:
	dir = spec["dir"]
	position = Vector3(spec["at"].x, 0, spec["at"].z)
	if not Look.can_draw():
		return
	var size: Vector2 = spec["size"]
	_mat = Gimmick.paint("belt")
	if spec.has("tone"):
		_mat.set_shader_parameter("tone", spec["tone"])
	var long := size.x if absf(dir.x) > 0.5 else size.y
	var thick := size.y if absf(dir.x) > 0.5 else size.x
	_mat.set_shader_parameter("size", Vector2(long, thick) * 2.0)
	var flat := PlaneMesh.new()
	flat.size = Vector2(long, thick) * 2.0
	var node := Shapes.instance(flat, _mat, Vector3(0, 0.03, 0))
	if absf(dir.x) <= 0.5:
		node.rotation.y = -PI * 0.5
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func holds(p: Vector3) -> bool:
	var size: Vector2 = spec["size"]
	return absf(p.x - position.x) < size.x and absf(p.z - position.z) < size.y


func way() -> Vector3:
	return dir * (1.0 if int(clock / float(spec["flip"])) % 2 == 0 else -1.0)


func run(delta: float, on: bool) -> void:
	var now := way()
	if _mat != null:
		_drift += (now.x + now.z) * SPEED * delta if on else 0.0
		var left := float(spec["flip"]) - fposmod(clock, float(spec["flip"]))
		_mat.set_shader_parameter("drift", _drift)
		_mat.set_shader_parameter("sign", now.x + now.z)
		_mat.set_shader_parameter("on", (1.0 if left > BLINK or int(left * 8.0) % 2 == 0 else 0.25) if on else 0.1)
	if not on:
		return
	game.each(func() -> void:
		if holds(game.hero.position):
			carry_hero(now * SPEED * delta))
	for enemy in foes():
		if holds(enemy.position):
			carry_foe(enemy, now * SPEED * delta)
