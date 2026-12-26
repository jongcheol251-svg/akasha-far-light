class_name HeroMark
extends Node3D
## 훈장으로 얻은 꾸미기: 발밑의 문양(ring)과 대쉬한 자리에 남는 빛(trail). 규칙은 건드리지 않고 화면에만 그린다. look/stage.gd가 사람마다 하나씩 붙인다

const EACH := 0.32
const STAY := 0.7

var _seat: Seat
var _save: Save = null
var _ring: MeshInstance3D = null
var _worn: String = "-"
var _last: Vector3 = Vector3.ZERO
var _count: int = 0


static func tend(game: Game, who: Seat) -> void:
	if who.hero.has_meta("honor_mark"):
		return
	var out := HeroMark.new()
	out._seat = who
	var app: Variant = game.host.get("app") if game.host != null else null
	out._save = who.kit.save if who.kit != null else ((app as App).save if app is App and who == game.me else null)
	who.hero.set_meta("honor_mark", true)
	game.add_child(out)


func _process(_delta: float) -> void:
	if _seat == null or not is_instance_valid(_seat.hero):
		queue_free()
		return
	if _save == null:
		return
	var hero := _seat.hero
	var ring := Honors.worn(_save, "ring")
	if _worn != ring.get("name", ""):
		_worn = ring.get("name", "")
		_dress(ring)
	if _ring != null:
		_ring.visible = hero.visible and not hero.dead
		_ring.position = Vector3(hero.position.x, 0.05, hero.position.z)
	var trail := Honors.worn(_save, "trail")
	var quick := hero.state == Hero.State.DASH and not trail.is_empty()
	if quick and _last.distance_to(hero.position) > EACH:
		_drop(hero.position, trail["tones"])
		_last = hero.position


func _dress(ring: Dictionary) -> void:
	if _ring != null:
		_ring.queue_free()
		_ring = null
	if ring.is_empty():
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.1
	var look := ShaderMaterial.new()
	look.shader = load("res://scripts/look/hero_mark.gdshader")
	look.set_shader_parameter("look", ring["look"])
	look.set_shader_parameter("tone", ring["tones"][0])
	look.set_shader_parameter("spark", ring["tones"][1])
	_ring = Shapes.instance(plane, look)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)


## 지나간 자리마다 빛 조각 셋이 떠올랐다 작아진다
func _drop(at: Vector3, tones: Array) -> void:
	for i in 3:
		_count += 1
		var tone: Color = tones[_count % tones.size()]
		var bit := Shapes.instance(HeroShot._box(Vector3.ONE * (0.2 - i * 0.045)), Shapes.material(tone, true))
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bit.position = at + Vector3(sin(_count * 2.4) * 0.28, 0.35 + i * 0.32, cos(_count * 1.7) * 0.28)
		bit.rotation = Vector3(0.6, _count, 0.6)
		add_child(bit)
		var fade := bit.create_tween().set_parallel()
		fade.tween_property(bit, "scale", Vector3.ONE * 0.05, STAY).set_ease(Tween.EASE_IN)
		fade.tween_property(bit, "position:y", bit.position.y + 0.5, STAY)
		fade.chain().tween_callback(bit.queue_free)
