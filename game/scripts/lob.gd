class_name Lob
extends Node3D
## 던진 폭탄이 날아와 떨어지는 모습. 규칙은 Zone이 맡고 여기서는 그리기만 한다

const HIGH := 2.6

var _ball: Node3D
var _shade: MeshInstance3D
var _from: Vector3
var _color: Color


## from은 떨어질 자리에서 본 던진 자리
func setup(from: Vector3, radius: float, color: Color) -> void:
	_from = from + Vector3(0, 1.2, 0)
	_color = Color(color, 1.0)
	_shade = Shapes.cylinder(radius * 0.3, 0.01, Color(0, 0, 0, 0.5), Vector3(0, 0.08, 0))
	add_child(_shade)
	_ball = Node3D.new()
	add_child(_ball)
	_ball.add_child(Shapes.sphere(0.36, Color(0.32, 0.3, 0.4)))
	var fuse := Shapes.box(Vector3(0.86, 0.22, 0.22), _color)
	fuse.material_override = Shapes.material(_color.lightened(0.3), true)
	_ball.add_child(fuse)
	var trail := Plume.cubes(_ball, 14, 0.35, 0.08, _color, 0.2, 0.8, 0.24)
	trail.gravity = Vector3.ZERO
	fly(0.0)


func fly(ratio: float) -> void:
	var at := _from.lerp(Vector3(0, 0.2, 0), ratio)
	at.y += HIGH * 4.0 * ratio * (1.0 - ratio)
	_ball.position = at
	_ball.rotation = Vector3(ratio * 9.0, ratio * 5.0, 0)
	_shade.position = Vector3(at.x, 0.08, at.z)
	_shade.scale = Vector3.ONE * lerpf(1.6, 0.8, clampf(at.y / HIGH, 0.0, 1.0))
