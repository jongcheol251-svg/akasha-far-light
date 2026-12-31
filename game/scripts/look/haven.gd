class_name Haven
extends Node3D
## 맵 전체 공격이 올 때 솟아나는 안전지대의 모습과, 바깥이 위험하다는 표시. 지역마다 다르다. 규칙은 공격(attacks/safe.gd 등)이 맡는다.
## 새로 만들 때는 THEMES에 한 줄을 더하면 된다. 그림(assets/map/<지역>/prop_safe_<지역>.glb)이 있으면 원의 가장자리에 세운다

const THEMES := {
	"starfall": {"kind": 0, "tone": Color(0.4, 0.92, 1.0), "word": "방어막"},
	"ohsone": {"kind": 1, "tone": Color(0.62, 0.98, 1.0), "word": "물거품 돔"},
	"mutulus": {"kind": 2, "tone": Color(0.5, 1.0, 0.5), "word": "성역"},
	"akitsu": {"kind": 3, "tone": Color(1.0, 0.95, 0.72), "word": "결계"},
	"outer": {"kind": 4, "tone": Color(1.0, 0.82, 0.32), "word": "빛의 구"},
}
const RISE := 0.35
const PROPS := 5

var theme: Dictionary
var _dome: MeshInstance3D
var _clock: float = 0.0


static func region(game: Game) -> String:
	if game != null and game.host is RunDirector:
		var id: String = Regions.ALL[(game.host as RunDirector).state.region]["id"]
		return id if THEMES.has(id) else "outer"
	return "starfall"


static func tone(game: Game) -> Color:
	return THEMES[region(game)]["tone"]


static func make(game: Game, at: Vector3, radius: float) -> Haven:
	var id := region(game)
	var out := Haven.new()
	out.theme = THEMES[id]
	game.add_child(out)
	out.position = at
	out._build(id, radius)
	return out


func _build(id: String, size: float) -> void:
	var color: Color = theme["tone"]
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size
	ball.is_hemisphere = true
	ball.radial_segments = 48
	ball.rings = 14
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/look/haven.gdshader")
	mat.set_shader_parameter("tone", color)
	mat.set_shader_parameter("kind", theme["kind"])
	_dome = Shapes.instance(ball, mat)
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dome)
	match int(theme["kind"]):
		1:
			# 원의 가장자리를 따라 파도가 부딪혀 물보라가 튄다
			for i in 10:
				var way := Vector3(sin(TAU * i / 10.0), 0, cos(TAU * i / 10.0))
				var splash := Spray.make(self, 9, 0.6, Vector3(0.25, 0.05, 0.25), Color(0.92, 0.99, 1.0, 0.9), 0.17, way * 0.5 + Vector3.UP, 1.6, 3.8)
				splash.position = way * (size + 0.12) + Vector3(0, 0.1, 0)
		4:
			var dust := Spray.make(self, 34, 1.2, Vector3(size * 0.7, 0.2, size * 0.7), Color(1.0, 0.9, 0.55, 0.9), 0.12, Vector3.UP, 0.8, 2.2, 0.4, true)
			dust.position.y = 0.3
		_:
			var dust := Spray.make(self, 22, 1.2, Vector3(size * 0.7, 0.1, size * 0.7), Color(color.lightened(0.3), 0.85), 0.12, Vector3.UP, 0.8, 1.9, 0.3, true)
			dust.position.y = 0.2
	var part := "res://assets/map/%s/prop_safe_%s.glb" % [id, id]
	if ResourceLoader.exists(part):
		for i in PROPS:
			var turn := TAU * (i + 0.5) / PROPS
			add_child(MapParts.node(id, "prop_safe_" + id, Vector3(sin(turn), 0, cos(turn)) * (size + 0.1), 1.0, turn))
	else:
		_stand_in(size, color)
	var word := Label3D.new()
	word.text = "안전"
	word.font = Chart.strong()
	word.font_size = 72
	word.pixel_size = 0.011
	word.outline_size = 20
	word.modulate = color.lightened(0.45)
	word.outline_modulate = Color(0.02, 0.05, 0.1)
	word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	word.no_depth_test = true
	word.render_priority = 12
	word.outline_render_priority = 11
	word.position.y = size + 0.55
	add_child(word)


## 모델이 오기 전까지 서 있을 것: 가장자리의 짧은 기둥 다섯
func _stand_in(size: float, color: Color) -> void:
	for i in PROPS:
		var turn := TAU * (i + 0.5) / PROPS
		var post := Node3D.new()
		post.position = Vector3(sin(turn), 0, cos(turn)) * (size + 0.08)
		post.rotation.y = turn
		var dark := Color(0.2, 0.2, 0.28) if theme["kind"] in [0, 4] else Color(0.2, 0.34, 0.42) if theme["kind"] == 1 else Color(0.24, 0.3, 0.2) if theme["kind"] == 2 else Color(0.62, 0.16, 0.12)
		post.add_child(Shapes.box(Vector3(0.22, 0.75, 0.22), dark, Vector3(0, 0.37, 0)))
		var lamp := Shapes.box(Vector3(0.26, 0.16, 0.26), color.lightened(0.25), Vector3(0, 0.82, 0))
		lamp.material_override = Shapes.material(color.lightened(0.25), true)
		post.add_child(lamp)
		add_child(post)


func _process(delta: float) -> void:
	_clock += delta
	(_dome.material_override as ShaderMaterial).set_shader_parameter("up", clampf(_clock / RISE, 0.0, 1.0))


## 바깥의 위험한 바닥. mesh는 방의 바닥 모양이다
static func doom(game: Game, tint: Color) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = load("res://scripts/look/doom.gdshader")
	out.set_shader_parameter("tint", Color(tint, 1.0))
	out.set_shader_parameter("kind", THEMES[region(game)]["kind"])
	return out


static func dig(mat: ShaderMaterial, spots: Array[Vector3], radius: float) -> void:
	var list := PackedVector2Array()
	for at in spots.slice(0, 6):
		list.append(Vector2(at.x, at.z))
	mat.set_shader_parameter("count", list.size())
	while list.size() < 6:
		list.append(Vector2.ZERO)
	mat.set_shader_parameter("holes", list)
	mat.set_shader_parameter("radius", radius)
