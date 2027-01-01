class_name Omens
extends Node3D
## 맵 전체 공격의 조짐과 폭발. 외우주는 터지기 직전의 행성과 별, 오숀은 솟구치는 물기둥, 나머지는 지역의 빛깔로 터진다. 보이기만 한다

const PLANETS := 9
## 행성은 여덟 조각(shard_1…)으로 되어 있어, 터지기 전에는 틈이 벌어지고 터지면 조각이 날아간다. 그림이 없으면 셰이더로 그린 공을 쓴다
const PART := "prop_planet"
const CORE := Vector3(0, 0.8, 0)
const GAP := 0.3

var game: Game
var _balls: Array[Dictionary] = []
var _mat: ShaderMaterial
var _clock: float = 0.0
var heat: float = 0.0


## 안전지대를 피해 흩어 놓는다. 모습일 뿐이므로 규칙의 무작위를 쓰지 않는다
static func make(owner_game: Game, spots: Array[Vector3], radius: float) -> Omens:
	var out := Omens.new()
	out.game = owner_game
	owner_game.add_child(out)
	if Haven.region(owner_game) != "outer":
		return out
	out._mat = ShaderMaterial.new()
	out._mat.shader = load("res://scripts/look/omen.gdshader")
	for n in 60:
		if out._balls.size() >= PLANETS:
			break
		var at := Vector3(randf_range(-1, 1) * Arena.half.x, 0, randf_range(-1, 1) * Arena.half.y)
		var big := randf_range(0.4, 0.95)
		if spots.any(func(p: Vector3) -> bool: return Shapes.flat_distance(p, at) < radius + big + 0.5) or out._balls.any(func(b: Dictionary) -> bool: return Shapes.flat_distance(b["at"], at) < 2.6):
			continue
		var ball := planet(out._mat)
		out.add_child(ball)
		at.y = randf_range(1.1, 2.0)
		out._balls.append({"node": ball, "at": at, "big": big, "turn": randf() * TAU})
	return out


## 반지름 1m의 행성 하나
static func planet(mat: ShaderMaterial) -> Node3D:
	if not ResourceLoader.exists("res://assets/map/outer/%s.glb" % PART):
		var ball := Shapes.sphere(1.0, Color.WHITE)
		ball.material_override = mat
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return ball
	var out := Node3D.new()
	var whole := MapParts.scene("outer", PART)
	# 지름 1.6m의 그림을 반지름 1m에 맞춘다
	whole.scale = Vector3.ONE * 1.25
	whole.position = -CORE * 1.25
	out.add_child(whole)
	var shards: Array[MeshInstance3D] = []
	for part: MeshInstance3D in whole.find_children("shard_*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.set_meta("home", part.position)
		part.set_meta("way", (part.position + part.transform.basis * part.mesh.get_aabb().get_center() - CORE).normalized())
		shards.append(part)
	out.set_meta("shards", shards)
	return out


func _process(delta: float) -> void:
	_clock += delta
	if _mat == null:
		return
	_mat.set_shader_parameter("heat", heat)
	for ball in _balls:
		var node: Node3D = ball["node"]
		for part: MeshInstance3D in node.get_meta("shards", []):
			part.position = part.get_meta("home") + part.get_meta("way") * GAP * heat
		var grown := smoothstep(0.0, 0.35, _clock) * (float(ball["big"]) * (0.85 + 0.35 * heat))
		var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.07 * heat * Feedback.shake_scale
		node.transform = Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), ball["turn"] + _clock * 0.6).scaled(Vector3.ONE * maxf(grown, 0.01)), ball["at"] + shake + Vector3(0, 0.12 * sin(_clock * 2.0 + ball["turn"]), 0))


## 한꺼번에 터진다
func burst(spots: Array[Vector3], radius: float, tint: Color) -> void:
	StrikeLine.flood(game, spots, radius, StrikeLine.OF_REGION.get(Haven.region(game), "light"))
	match Haven.region(game):
		"outer":
			for ball in _balls:
				break_up(game, ball["node"])
				game.feedback.burst(ball["at"], float(ball["big"]) * 2.2, Color(1.0, 0.8, 0.35))
				Spray.gush(game, ball["at"], ball["big"], Color(1.0, 0.86, 0.5, 0.95), 26, true)
			game.feedback.flare(Vector3(0, 2.0, 0), Color(1.0, 0.9, 0.7), 16.0, 4.0)
		"ohsone":
			_scatter(spots, radius, 16, func(at: Vector3) -> void: Spray.gush(game, at, randf_range(0.8, 1.4), Color(0.85, 0.97, 1.0, 0.95)))
		_:
			_scatter(spots, radius, 12, func(at: Vector3) -> void: game.feedback.puff(at, 1.8, tint))
	queue_free()


## 조각이 돌면서 사방으로 날아가며 작아진다. 스스로 사라진다
static func break_up(game: Game, ball: Node3D) -> void:
	var shards: Array = ball.get_meta("shards", [])
	if shards.is_empty():
		ball.queue_free()
		return
	ball.reparent(game)
	var tween := ball.create_tween().set_parallel()
	for part: MeshInstance3D in shards:
		var way: Vector3 = part.get_meta("way")
		tween.tween_property(part, "position", part.position + (way + Vector3(0, 0.3, 0)) * randf_range(2.2, 3.6), 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(part, "rotation", part.rotation + Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3)), 0.75)
		tween.tween_property(part, "scale", Vector3.ONE * 0.01, 0.4).set_delay(0.35)
	tween.chain().tween_callback(ball.queue_free)


func _scatter(spots: Array[Vector3], radius: float, count: int, work: Callable) -> void:
	for i in count * 3:
		if count <= 0:
			return
		var at := Vector3(randf_range(-1, 1) * (Arena.half.x - 1), 0, randf_range(-1, 1) * (Arena.half.y - 1))
		if not spots.any(func(p: Vector3) -> bool: return Shapes.flat_distance(p, at) < radius + 0.6):
			work.call(at)
			count -= 1
