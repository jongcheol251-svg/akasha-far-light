extends Gimmick
## 스툴루손의 분노: 방 밖의 나무가 크게 흔들린 뒤, 한동안 가시 기둥이 사람을 뒤쫓으며 솟는다. first(처음까지)
## 멈춰 서면 맞고 계속 움직이면 비켜 간다. 적도 다친다

const Root := preload("res://scripts/gimmicks/root.gd")
const QUIET := 11.0
const SHAKE := 1.5
const CHASE := 5.0
const BEAT := 0.5
const FUSE := 0.8
const RADIUS := 1.1
const DAMAGE := 10.0
const STAND := 0.8
const PERIOD := QUIET + SHAKE + CHASE + FUSE

var _beats: int = -1
## 솟을 기둥: {node, left}
var _thorns: Array[Dictionary] = []


func build() -> void:
	clock = QUIET - float(spec.get("first", 5.0))


func run(delta: float, on: bool) -> void:
	for thorn in _thorns.duplicate():
		thorn["left"] -= delta
		var up: float = -float(thorn["left"])
		var node: Node3D = thorn["node"]
		node.visible = up > 0.0
		node.scale = Vector3(1, clampf(minf(up / 0.08, (STAND - up) / 0.3), 0.03, 1.0), 1)
		if up >= STAND or not on:
			node.queue_free()
			_thorns.erase(thorn)
	var t := fposmod(clock, PERIOD) - QUIET
	if not on or t < 0.0:
		_beats = -1
		_sway(0.0)
		return
	if _beats < 0:
		_beats = 0
		cry("스툴루손의 분노!", "분노의 기억!", Color(0.55, 1.0, 0.4))
		game.sfx.play("shock")
		game.feedback.shake(0.25, 0.8)
	_sway(clampf(t / 0.3, 0.0, 1.0) * clampf((SHAKE + CHASE - t) / 0.8, 0.0, 1.0))
	while t >= SHAKE + _beats * BEAT and _beats * BEAT < CHASE:
		_beats += 1
		for who in game.standing():
			_rise(who.hero.position)


func _sway(power: float) -> void:
	if game.stage != null and game.stage.active:
		game.stage.sway(power)


func _rise(from: Vector3) -> void:
	var at := Arena.clamp_walls(Vector3(from.x, 0, from.z), 0.3)
	game.add_zone(at, {"radius": RADIUS, "damage": DAMAGE, "delay": FUSE, "warn": FUSE, "lisha": true, "foes": true, "color": PURPLE, "tags": ["unblockable", "trap"]})
	if not Look.can_draw():
		return
	var thorn := Node3D.new()
	add_child(thorn)
	thorn.position = at
	thorn.rotation.y = randf() * TAU
	thorn.visible = false
	for i in 3:
		var part: Node3D = Root.thorn(i, tone(Color(0.4, 0.28, 0.17)))
		part.position = Vector3(sin(i * TAU / 3.0), 0, cos(i * TAU / 3.0)) * 0.4
		part.rotation.y = i * TAU / 3.0
		part.scale = Vector3(0.8, 1.1, 0.8)
		thorn.add_child(part)
	_thorns.append({"node": thorn, "left": FUSE})
