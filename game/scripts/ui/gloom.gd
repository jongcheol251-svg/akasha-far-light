class_name Gloom
extends ColorRect
## 전장이 어두워지는 연출. 글과 막대는 그 위에 그려져 언제나 보인다. 공격의 예고는 lit에 넣은 자리만큼 어둠이 걷힌다.
## 보이는 것만 바꾸고 규칙은 건드리지 않는다. 화면이 없으면 만들지 않는다

var game: Game
var goal: float = 0.0
var pace: float = 1.6
## 보이는 자리의 목록을 돌려주는 함수: [[자리(Vector3), 반지름(m)], …]
var lit: Callable
var _dark: float = 0.0


static func of(owner_game: Game) -> Gloom:
	if not Look.can_draw() or owner_game.hud == null:
		return null
	var out := owner_game.hud.get_node_or_null("Gloom") as Gloom
	if out == null:
		out = Gloom.new()
		out.name = "Gloom"
		out.game = owner_game
		out.mouse_filter = Control.MOUSE_FILTER_IGNORE
		out.set_anchors_preset(Control.PRESET_FULL_RECT)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scripts/ui/gloom.gdshader")
		out.material = mat
		owner_game.hud.add_child(out)
		owner_game.hud.move_child(out, 0)
	return out


## how: 어두운 정도(0~1), where: 보이는 자리, time: 어두워지는 시간
static func fall(owner_game: Game, how: float, where: Callable, time: float = 0.8, shade: Color = Color(0.02, 0.01, 0.06)) -> void:
	var out := of(owner_game)
	if out == null:
		return
	out.goal = how
	out.lit = where
	out.pace = how / maxf(time, 0.05)
	(out.material as ShaderMaterial).set_shader_parameter("shade", shade)


static func lift(owner_game: Game, time: float = 0.5) -> void:
	if not is_instance_valid(owner_game) or owner_game.hud == null:
		return
	var out := owner_game.hud.get_node_or_null("Gloom") as Gloom
	if out != null:
		out.goal = 0.0
		out.pace = maxf(out._dark, 0.2) / maxf(time, 0.05)


func _process(delta: float) -> void:
	_dark = move_toward(_dark, goal, pace * delta)
	visible = _dark > 0.002
	if not visible:
		return
	var holes: Array[Vector4] = []
	if lit.is_valid():
		for item: Array in lit.call():
			var at: Vector2 = game.hud._screen_pos(item[0])
			var wide: float = (game.hud._screen_pos((item[0] as Vector3) + Vector3(float(item[1]), 0, 0)) - at).length()
			holes.append(Vector4(at.x, at.y, wide, wide * 0.22 + 6.0))
			if holes.size() == 8:
				break
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("dark", _dark)
	mat.set_shader_parameter("count", holes.size())
	mat.set_shader_parameter("screen", size)
	while holes.size() < 8:
		holes.append(Vector4.ZERO)
	mat.set_shader_parameter("holes", holes)
