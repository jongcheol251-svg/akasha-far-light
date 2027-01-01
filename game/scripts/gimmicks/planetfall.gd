extends "res://scripts/gimmicks/bombing.gd"
## 떨어지는 행성: 빛의 근원의 두 번째 막대부터 작은 행성이 때때로 떨어진다. 짜임은 폭격과 같다.
## 거대한 행성(foes/attacks/planet.gd)이 박혀 있거나 보스가 각성하는 동안에는 쉰다


func run(delta: float, on: bool) -> void:
	if on and _dropped == 0 and game.enemies.any(_busy):
		# 끝나고 1.5초 뒤부터 다시 떨어진다
		clock = minf(clock, floorf(clock / _whole()) * _whole() + quiet - 1.5)
	super(delta, on)


static func _busy(who: Enemy) -> bool:
	if who is Boss and (who as Boss).awaken > 0.0:
		return true
	return who is Foe and (who as Foe).current != null and (who as Foe).current.spec["type"] == "planet" and who.attack != Enemy.Attack.NONE


func _whole() -> float:
	return quiet + count * GAP + FUSE


func shout() -> void:
	HazardCry.shout(game, "떨어지는 행성", Color(0.78, 0.6, 1.0))
	game.sfx.play("warn")


func shell() -> Node3D:
	var heat := ShaderMaterial.new()
	heat.shader = load("res://scripts/look/omen.gdshader")
	heat.set_shader_parameter("heat", 0.35)
	var node := Node3D.new()
	var ball := Omens.planet(heat)
	ball.scale = Vector3.ONE * radius * 0.55
	node.add_child(ball)
	var tail := Plume.cubes(node, 18, 0.5, 0.5, Color(0.8, 0.6, 1.0), 0.5, 1.5, 0.2)
	tail.position.y = -0.9
	return node
