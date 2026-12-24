class_name Zone
extends Node3D
## 바닥 장판, 폭탄, 함정. 예고(delay) 뒤 time 동안 interval마다 원 안을 때린다.
## spec: radius, damage, delay, time(0이면 한 번), interval, cycle(>0이면 그만큼 쉬고 되풀이),
##       roam(터질 때마다 다른 자리로 옮김), foes(적을 때림), lisha(리샤를 때림), tags, status{id,power}, color, attacker, then(끝날 때 생기는 다음 장판 spec)

var game: Game
var spec: Dictionary = {}
var radius: float = 1.0
var delay: float = 0.0
var left: float = 0.0
var beat: float = 0.0
var done: bool = false
var _outline: MeshInstance3D
var _fill: MeshInstance3D
## 터질 때 솟는 불길이나 물기둥(spec의 plume이 색)
var _plume: MeshInstance3D
var _plume_time: float = 0.0
var _leaving: bool = false


func setup(owner_game: Game, at: Vector3, new_spec: Dictionary) -> void:
	game = owner_game
	spec = new_spec
	position = Vector3(at.x, 0, at.z)
	radius = spec.get("radius", 1.5)
	delay = spec.get("delay", 0.0)
	left = spec.get("time", 0.0)
	var color: Color = spec.get("color", Color(0.7, 0.2, 1.0))
	_outline = Shapes.sector(radius, 360.0, Color(color, 0.22))
	_fill = Shapes.sector(radius, 360.0, Color(color, 0.5))
	_fill.position.y = 0.05
	add_child(_outline)
	add_child(_fill)
	if spec.has("plume"):
		_plume = Shapes.cylinder(radius * 0.6, 2.4, spec["plume"], Vector3(0, 1.2, 0))
		_plume.visible = false
		add_child(_plume)
	_show()


func tick(delta: float) -> void:
	if _plume != null:
		_plume_time = maxf(_plume_time - delta, 0.0)
		_plume.visible = _plume_time > 0.0
		_plume.scale = Vector3(1, maxf(_plume_time / 0.35, 0.05), 1)
	if _leaving and _plume_time <= 0.0:
		# 다음에 터질 자리를 미리 보여 준다
		_leaving = false
		position = game.terrain.free_spot(radius, position, [], not spec.get("wet", false))
	if delay > Balance.EPS:
		delay -= delta
		_show()
		if delay > Balance.EPS:
			return
		delta = 0.0
		beat = 0.0
	left -= delta
	beat -= delta
	if beat <= Balance.EPS:
		beat += spec.get("interval", 0.5)
		_pulse()
	if left > Balance.EPS:
		return
	if spec.get("cycle", 0.0) > 0.0:
		delay = spec["cycle"]
		_leaving = spec.get("roam", false)
		left = spec.get("time", 0.0)
	else:
		done = true
		if spec.has("then"):
			game.add_zone(position, spec["then"])


func _show() -> void:
	# 함정은 터지기 0.8초 전부터 차오른다
	var warn: float = minf(spec.get("warn", 0.8), maxf(spec.get("cycle", spec.get("delay", 0.8)), 0.01))
	var ratio := 1.0 if delay <= 0.0 else 1.0 - clampf(delay / warn, 0.0, 1.0)
	_fill.visible = ratio > 0.0
	# 막을 수 없는 공격과 같은 신호: 터지기 직전에 하얗게 빛난다
	_fill.material_overlay = FoeAttack.glow() if spec.get("lisha", false) and delay > 0.0 and delay <= FoeAttack.PURPLE_CUE else null
	_fill.scale = Vector3(maxf(ratio, 0.01), 1, maxf(ratio, 0.01))


func _pulse() -> void:
	_plume_time = 0.35
	var tags: Array[String] = []
	tags.assign(spec.get("tags", ["unblockable"]))
	var damage: float = spec.get("damage", 0.0)
	var status: Dictionary = spec.get("status", {})
	var attacker: Variant = spec.get("attacker")
	var from: Object = attacker if is_instance_valid(attacker) else null
	if spec.get("lisha", false) and Shapes.flat_distance(position, game.lisha.position) <= radius + game.lisha.radius:
		if game.combat.apply(game.lisha, damage, "hurt", position, from, tags) != "ignored" and not status.is_empty():
			Status.add(game, game.lisha, status["id"], status["power"])
		if spec.get("wet", false):
			Status.soak(game.lisha)
	if not spec.get("foes", false):
		return
	var hurt := damage
	if tags.has("trap"):
		hurt = game.mods.stat("trap_damage", damage)
	for enemy: Enemy in game.enemies.duplicate():
		if enemy.targetable and Shapes.flat_distance(position, enemy.position) <= radius + enemy.radius:
			var hit_tags: Array[String] = ["effect"]
			hit_tags.append_array(tags)
			game.combat.apply(enemy, hurt, "effect", position, null, hit_tags)
			if not status.is_empty():
				Status.add(game, enemy, status["id"], status["power"])
			if spec.get("wet", false) and not enemy.dead:
				Status.soak(enemy)
