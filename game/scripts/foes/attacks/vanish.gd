extends "res://scripts/foes/attacks/leap.gd"
## 모습을 감췄다가 표시한 원에서 나타나며 때린다. 감춘 동안은 맞지 않는다. radius

var _hidden: bool = false
## 나타날 자리에 내려오는 빛기둥과 모여드는 조각
var _omen: Node3D
var _pillar: MeshInstance3D


func fire() -> void:
	super.fire()
	_hidden = true
	foe.targetable = false
	foe.body.visible = false
	foe.game.sfx.play("warn")
	if not Look.can_draw():
		return
	foe.game.feedback.burst(foe.position + Vector3(0, 1.2, 0), 1.8, Color(1.0, 0.9, 0.55))
	if _omen == null:
		_omen = Node3D.new()
		foe.game.add_child(_omen)
		var tube := CylinderMesh.new()
		tube.top_radius = 1.0
		tube.bottom_radius = 1.0
		tube.height = 9.0
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(1.0, 0.82, 0.4, 0.5)
		Shapes.keep(mat)
		_pillar = Shapes.instance(tube, mat, Vector3(0, 4.5, 0))
		_omen.add_child(_pillar)
		var fall := Plume.cubes(_omen, 40, 0.5, float(spec["radius"]) * 0.9, Color(1.0, 0.85, 0.45), 1.0, 3.0, 0.16)
		fall.position.y = 3.2
		fall.direction = Vector3.DOWN
		fall.gravity = Vector3(0, -14.0, 0)
	_omen.visible = true
	_omen.position = Vector3(_to.x, 0, _to.z)


func during(_delta: float) -> void:
	# 원이 차오르는 동안이 예고다
	var progress := clampf(foe.attack_time / spec["active"], 0.0, 1.0)
	show_mark(progress)
	if _omen != null:
		_pillar.scale = Vector3(1, 1, 1) * lerpf(0.12, 0.75, progress * progress)
		_pillar.scale.y = 1.0
	if progress >= 1.0 - Balance.EPS:
		foe.position = _to
		_show_body()
		show_mark(1.0)
		foe.game.each(_land)


func stop() -> void:
	super.stop()
	if _omen != null:
		if _omen.visible and foe.attack == Enemy.Attack.ACTIVE and not foe.dead:
			foe.game.feedback.burst(foe.position + Vector3(0, 0.6, 0), 2.4, Color(1.0, 0.85, 0.45))
		_omen.visible = false
		if foe.dead or not foe.is_inside_tree():
			_omen.queue_free()
			_omen = null
	_show_body()


## 자기가 감춘 때에만 되돌린다(단계 전환의 무적은 건드리지 않는다)
func _show_body() -> void:
	if _hidden:
		_hidden = false
		foe.targetable = true
		foe.body.visible = true
