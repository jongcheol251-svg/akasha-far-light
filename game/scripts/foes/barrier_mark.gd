extends MeshInstance3D
## 보호막이 남아 있는 동안 보이는 하늘색 구

var _owner: Enemy


func setup(enemy: Enemy) -> void:
	_owner = enemy
	var ball := SphereMesh.new()
	ball.radius = enemy.radius + 0.35
	ball.height = ball.radius * 2.0
	if Look.can_draw():
		add_child(Voxel.steady("dome", [snappedf(ball.radius, 0.1)], Color(0.35, 0.8, 1.0)))
	else:
		mesh = ball
	material_override = Shapes.material(Color(0.4, 0.85, 1.0, 0.28), true)
	position = Vector3(0, 0.8, 0)


func _process(_delta: float) -> void:
	if _owner.barrier <= 0.0:
		queue_free()
