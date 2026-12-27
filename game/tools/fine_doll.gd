class_name FineDoll
extends Node3D
## 최종 도트를 뽑는 인형의 뼈대와 도구. bake_fine.gd가 네 배로 찍은 뒤 색 표에 맞춰 도트로 줄인다. +Z가 앞, 오른손은 -X다.
## 자세를 먼저 정하고 만들기 때문에 머리카락과 옷자락은 장면마다 새로 늘어뜨린다. 인물은 이 클래스를 이어받는다(fine_lisha.gd)

const INK := 1
## 번호 → 색. 0은 빈 칸, 1은 외곽선. 인물마다 바꾼다
var colors: Array[Color] = []
## 재질 이름 → [밝음, 보통, 어두움]의 번호
var tones: Dictionary = {}
## 한 칸 어두운 색의 번호. 겹친 부위의 경계에 쓴다
var deeper: Dictionary = {}
## 작아도 남아야 하는 색의 무게. 없으면 1
var weights: Dictionary = {}
## 얼굴에 직접 찍을 점: {node, dots: [[가로, 세로, 색 번호], …], side}
var stamps: Array[Dictionary] = []

var joints: Dictionary = {}
var _shader: Shader = load("res://tools/dot_ink.gdshader")
var _part: int = 0


## 새 부위. 부위가 다르고 깊이가 다르면 경계에 어두운 선이 생긴다
func part() -> void:
	_part += 1


func joint(title: String, at: Vector3, parent: Node3D = null) -> Node3D:
	var node := Node3D.new()
	node.position = at
	(parent if parent != null else self).add_child(node)
	joints[title] = node
	return node


func put(mesh: Mesh, tone: String, parent: Node3D, at: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO, bias: float = 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("tones", Vector3(tones[tone][0], tones[tone][1], tones[tone][2]))
	m.set_shader_parameter("part", float(_part % 60 + 1))
	m.set_shader_parameter("bias", bias)
	node.material_override = m
	node.set_meta("tone", tone)
	node.set_meta("part", _part)
	node.set_meta("bias", bias)
	node.position = at
	node.rotation_degrees = turn
	parent.add_child(node)
	return node


static func ball(size: Vector3) -> Mesh:
	var rows: Array = []
	for i in 9:
		var a := PI * i / 8.0
		rows.append([Vector3(0, cos(a) * size.y, 0), Vector2(sin(a) * size.x, sin(a) * size.z)])
	return loft(rows)


## 위아래로 쌓은 타원: [[가운데, 반지름(가로, 앞뒤)], …]. from과 to는 두르는 각도(+Z에서 +X 쪽으로)
static func loft(rows: Array, from: float = 0.0, to: float = 360.0, sides: int = 20) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(row: Array, k: int) -> Vector3:
		var a := deg_to_rad(lerpf(from, to, float(k) / sides))
		return row[0] + Vector3(sin(a) * row[1].x, 0, cos(a) * row[1].y)
	for i in rows.size() - 1:
		for k in sides:
			_quad(st, ring.call(rows[i], k), ring.call(rows[i], k + 1), ring.call(rows[i + 1], k + 1), ring.call(rows[i + 1], k))
	return _smooth(st)


## 길을 따라가는 끈: 길의 점과 각 점의 반지름. flat이면 옆으로 납작하다
static func rope(path: PackedVector3Array, radii: PackedFloat32Array, flat: float = 1.0, side: Vector3 = Vector3.RIGHT) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	for i in path.size():
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var wide := (side - way * side.dot(way))
		wide = wide.normalized() if wide.length() > 0.05 else way.cross(Vector3.FORWARD).normalized()
		var thick := way.cross(wide).normalized()
		var ring := PackedVector3Array()
		for k in 9:
			var a := TAU * k / 8.0
			ring.append(path[i] + wide * cos(a) * radii[i] + thick * sin(a) * radii[i] * flat)
		rings.append(ring)
	for i in rings.size() - 1:
		for k in 8:
			_quad(st, rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k])
	return _smooth(st)


## 납작한 판: 앞(+Z)에서 본 다각형. edge만큼 안쪽이 bulge만큼 솟는다
static func plate(shape: PackedVector2Array, thick: float, edge: float = 0.0, bulge: float = 0.0) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := Vector2.ZERO
	for p in shape:
		middle += p / shape.size()
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var a2 := a.move_toward(middle, edge)
		var b2 := b.move_toward(middle, edge)
		var h := thick * 0.5
		_quad(st, Vector3(a.x, a.y, h), Vector3(b.x, b.y, h), Vector3(b2.x, b2.y, h + bulge), Vector3(a2.x, a2.y, h + bulge))
		_tri(st, Vector3(a2.x, a2.y, h + bulge), Vector3(b2.x, b2.y, h + bulge), Vector3(middle.x, middle.y, h + bulge))
		_quad(st, Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), Vector3(b.x, b.y, h), Vector3(a.x, a.y, h))
		_tri(st, Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), Vector3(middle.x, middle.y, -h))
	st.generate_normals()
	return st.commit()


## 앞(+Z)에서 본 꺾은선을 따라가는 띠
static func line(points: PackedVector2Array, wide: float, high: float = 0.0) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size() - 1:
		var way := (points[i + 1] - points[i]).normalized() * wide * 0.5
		var out := way.orthogonal()
		var a := points[i] - way * 0.5
		var b := points[i + 1] + way * 0.5
		_quad(st, Vector3(a.x + out.x, a.y + out.y, high), Vector3(b.x + out.x, b.y + out.y, high), Vector3(b.x - out.x, b.y - out.y, high), Vector3(a.x - out.x, a.y - out.y, high))
	st.generate_normals()
	return st.commit()


## 원뿔 옷자락 위의 점: a는 +Z에서 잰 각도, t는 위(0)에서 아래(1)
static func cone(a: float, t: float, top: Vector2, low: Vector2, high: float, out: float = 0.0) -> Vector3:
	var r := top.lerp(low, t) + Vector2.ONE * out
	return Vector3(sin(deg_to_rad(a)) * r.x, -high * t, cos(deg_to_rad(a)) * r.y)


## 원뿔 옷자락의 한 조각. 네 모서리의 각도로 정한다
static func gore(a_top: Vector2, a_low: Vector2, top: Vector2, low: Vector2, high: float, t: Vector2 = Vector2(0, 1), out: float = 0.0) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		for k in 8:
			var spot := func(u: float, v: float) -> Vector3:
				var at := lerpf(t.x, t.y, v)
				return cone(lerpf(lerpf(a_top.x, a_low.x, at), lerpf(a_top.y, a_low.y, at), u), at, top, low, high, out)
			_quad(st, spot.call(k / 8.0, i / 6.0), spot.call((k + 1) / 8.0, i / 6.0), spot.call((k + 1) / 8.0, (i + 1) / 6.0), spot.call(k / 8.0, (i + 1) / 6.0))
	return _smooth(st)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).length_squared() < 1e-12:
		return
	for p: Vector3 in [a, b, c]:
		st.set_smooth_group(0)
		st.add_vertex(p)


static func _smooth(st: SurfaceTool) -> Mesh:
	st.index()
	st.generate_normals()
	return st.commit()
