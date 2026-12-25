class_name Tear
extends Node3D
## 외우주의 움직이는 틈의 모습: 별이 비치는 찢어진 구멍, 빨려 드는 조각, 그리고 오가는 길.
## 판정은 terrain.gd의 네모(size) 그대로이고, 여기는 보이는 것만 맡는다

const RIM := Color(0.75, 0.5, 1.0)

var _lane: Node3D


## size는 반 크기. 오가는 길은 제자리에 남는다
func setup(size: Vector2, home: Vector3, axis: Vector3, travel: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([home, size])
	var loop: PackedVector2Array = []
	var count := 22
	for i in count:
		var a := TAU * i / count
		var way := Vector2(cos(a), sin(a))
		# 모서리가 둥근 네모를 들쭉날쭉하게 찢는다
		var reach := 1.0 / maxf(absf(way.x) / size.x, absf(way.y) / size.y)
		loop.append(way * minf(reach, size.length() * 0.9) * rng.randf_range(0.93, 1.1))
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/look/tear.gdshader")
	var glow := Shapes.material(Color(RIM, 0.95), true)
	var halo := Shapes.material(Color(RIM, 0.2), true)
	add_child(_fan(loop, 1.26, halo, 0.004))
	add_child(_fan(loop, 1.13, glow, 0.008))
	add_child(_fan(loop, 1.0, m, 0.012))
	# 가장자리에 들뜬 돌조각
	for i in range(0, count, 2):
		var p := loop[i] * 1.16
		var stone := Shapes.box(Vector3(rng.randf_range(0.18, 0.36), 0.16, rng.randf_range(0.14, 0.26)), Color(0.3, 0.29, 0.42), Vector3(p.x, 0.07, p.y))
		stone.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0, TAU), rng.randf_range(-0.4, 0.4))
		add_child(stone)
	var dust := Plume.cubes(self, 16, 0.9, 0.5, RIM, 0.1, 0.5, 0.1)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_height = 0.2
	dust.emission_ring_radius = size.length() * 1.2
	dust.emission_ring_inner_radius = size.length()
	dust.radial_accel_min = -4.0
	dust.radial_accel_max = -2.5
	dust.gravity = Vector3(0, -0.6, 0)
	# 오가는 길: 발밑에 깔린 두 줄과 화살표
	_lane = Node3D.new()
	_lane.top_level = true
	add_child(_lane)
	_lane.global_position = Vector3(home.x, 0.012, home.z)
	var along := travel + absf(axis.x) * size.x + absf(axis.z) * size.y
	var across := absf(axis.z) * size.x + absf(axis.x) * size.y
	var side := axis.cross(Vector3.UP)
	var faint := Shapes.material(Color(RIM, 0.32), true)
	for s: float in [-1.0, 1.0]:
		for i in 9:
			var dash := BoxMesh.new()
			dash.size = Vector3(0.07, 0.01, 0.07) + axis.abs() * along * 0.12
			_lane.add_child(Shapes.instance(dash, faint, axis * lerpf(-along, along, i / 8.0) + side * across * s))
		for i in 2:
			var tip := BoxMesh.new()
			tip.size = Vector3(0.5, 0.01, 0.09)
			var mark := Shapes.instance(tip, faint, axis * (along + 0.34) * s + side * (0.16 if i == 0 else -0.16))
			mark.rotation.y = Shapes.yaw(axis * s) + (-0.85 if i == 0 else 0.85)
			_lane.add_child(mark)


static func _fan(loop: PackedVector2Array, grow: float, m: Material, high: float) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in loop.size():
		var a := loop[i] * grow
		var b := loop[(i + 1) % loop.size()] * grow
		for point: Array in [[Vector2.ZERO, 0.0, i], [a, 1.0, i], [b, 1.0, i + 1]]:
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(point[1], float(point[2]) / loop.size()))
			tool.add_vertex(Vector3(point[0].x, high, point[0].y))
	return Shapes.instance(tool.commit(), m)
