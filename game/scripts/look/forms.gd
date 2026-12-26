class_name Forms
extends RefCounted
## 배경에 쓰는 모양을 만드는 곳. 한 번 만든 모양은 계속 쓴다(외부 모델 파일을 쓰지 않는다).
## 상자도 모서리를 깎아 빛이 걸리게 하고, 바위·나무·기둥·지붕·톱니바퀴는 저마다의 모양으로 만든다

static var _made: Dictionary = {}
## 모서리를 깎은 상자의 꼭짓점: 어느 귀퉁이인가, 어느 두 축으로 들여 넣는가, 어느 쪽을 보는가
static var _corner := PackedVector3Array()
static var _inset := PackedVector3Array()
static var _facing := PackedVector3Array()
static var _faces := PackedInt32Array()


# --- 모서리를 깎은 상자 ---

static func _plan_block() -> void:
	var spots := {}
	for axis in 3:
		for way: float in [1.0, -1.0]:
			for a: float in [-1.0, 1.0]:
				for b: float in [-1.0, 1.0]:
					var s := Vector3.ZERO
					s[axis] = way
					s[(axis + 1) % 3] = a
					s[(axis + 2) % 3] = b
					var n := Vector3.ZERO
					n[axis] = way
					spots[[axis, s]] = _corner.size()
					_corner.append(s)
					_inset.append(s - n)
					_facing.append(n)
	for axis in 3:
		for way: float in [1.0, -1.0]:
			var ids: Array[int] = []
			for pair: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var s := Vector3.ZERO
				s[axis] = way
				s[(axis + 1) % 3] = pair[0]
				s[(axis + 2) % 3] = pair[1]
				ids.append(spots[[axis, s]])
			_quad(ids)
	# 모서리 열둘: 이웃한 두 면을 잇는다. 두 면의 방향이 섞여 둥글게 보인다
	for axis in 3:
		var one := (axis + 1) % 3
		var two := (axis + 2) % 3
		for a: float in [-1.0, 1.0]:
			for b: float in [-1.0, 1.0]:
				var s := Vector3.ZERO
				s[one] = a
				s[two] = b
				s[axis] = -1.0
				var e := s
				e[axis] = 1.0
				_quad([spots[[one, s]], spots[[one, e]], spots[[two, e]], spots[[two, s]]])
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var s := Vector3(x, y, z)
				_three(spots[[0, s]], spots[[1, s]], spots[[2, s]])


static func _quad(ids: Array[int]) -> void:
	_three(ids[0], ids[1], ids[2])
	_three(ids[0], ids[2], ids[3])


static func _three(a: int, b: int, c: int) -> void:
	var pa := _corner[a] - _inset[a] * 0.2
	var pb := _corner[b] - _inset[b] * 0.2
	var pc := _corner[c] - _inset[c] * 0.2
	if (pb - pa).cross(pc - pa).dot(pa + pb + pc) > 0.0:
		_faces.append_array([a, c, b])
	else:
		_faces.append_array([a, b, c])


static func _cut_block(half: Vector3, cut: Vector3) -> ArrayMesh:
	if _corner.is_empty():
		_plan_block()
	var points := PackedVector3Array()
	points.resize(24)
	for i in 24:
		points[i] = _corner[i] * half - _inset[i] * cut
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_NORMAL] = _facing
	parts[Mesh.ARRAY_INDEX] = _faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return mesh


## 얼마나 깎는가: 얇은 것은 조금, 큰 것도 손바닥만큼만
static func cut_of(size: Vector3) -> float:
	var thin := minf(size.x, minf(size.y, size.z))
	return clampf(thin * 0.2, minf(thin * 0.4, 0.008), 0.1)


static func block(size: Vector3) -> Mesh:
	var key := "b%.2f_%.2f_%.3f" % [size.x, size.y, size.z]
	if not _made.has(key):
		_made[key] = _cut_block(size * 0.5, Vector3.ONE * cut_of(size))
	return _made[key]


## 크기를 늘려 쓰는 한 칸짜리 상자. 늘렸을 때 깎인 폭이 비슷하도록 축마다 따로 깎는다
static func unit_block(size: Vector3) -> Mesh:
	var cut := cut_of(size)
	var part := Vector3.ZERO
	for i in 3:
		part[i] = pow(2.0, roundf(log(clampf(cut / maxf(size[i], 0.001), 0.004, 0.3)) / log(2.0)))
	var key := "u%s" % part
	if not _made.has(key):
		_made[key] = _cut_block(Vector3.ONE * 0.5, part.min(Vector3.ONE * 0.4))
	return _made[key]


# --- 돌려 깎은 것 ---

## 옆모습(반지름, 높이)을 한 바퀴 돌린다. 꺾이는 곳은 각이 서고 완만한 곳은 둥글다. flutes는 세로 홈의 수(fluted 구간의 높이에만)
static func lathe(key: String, line: PackedVector2Array, sides: int = 20, flutes: int = 0, depth: float = 0.0, fluted: Vector2 = Vector2.ZERO) -> Mesh:
	if _made.has(key):
		return _made[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var group := 0
	for i in line.size() - 1:
		var low := line[i]
		var high := line[i + 1]
		if i > 0 and absf((low - line[i - 1]).angle_to(high - low)) > 0.6:
			group += 1
		st.set_smooth_group(group)
		for s in sides:
			var spots: Array[Vector3] = []
			for pair: Array in [[low, s], [high, s], [high, s + 1], [low, s + 1]]:
				var a := TAU * float(pair[1]) / sides
				var p: Vector2 = pair[0]
				var r := p.x
				if flutes > 0 and p.y >= fluted.x and p.y <= fluted.y:
					r *= 1.0 - depth * absf(sin(a * flutes * 0.5))
				spots.append(Vector3(sin(a) * r, p.y, cos(a) * r))
			_patch(st, spots, low.x <= 0.0001, high.x <= 0.0001)
	return _close(key, st)


## 네 점의 조각. 한쪽이 뾰족하면 세모 하나만 만든다
static func _patch(st: SurfaceTool, p: Array[Vector3], low_shut: bool = false, high_shut: bool = false) -> void:
	if not high_shut:
		for i: int in [0, 2, 1]:
			st.add_vertex(p[i])
	if not low_shut:
		for i: int in [0, 3, 2]:
			st.add_vertex(p[i])


static func _close(key: String, st: SurfaceTool) -> Mesh:
	st.generate_normals()
	st.index()
	# 겉과 안이 뒤집혔으면 바로잡는다: 겉이 시계 방향이면 부피가 음수로 나온다
	var parts := st.commit_to_arrays()
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = parts[Mesh.ARRAY_INDEX]
	var bulk := 0.0
	for i in range(0, ids.size(), 3):
		bulk += points[ids[i]].dot(points[ids[i + 1]].cross(points[ids[i + 2]]))
	if bulk > 0.0:
		var normals: PackedVector3Array = parts[Mesh.ARRAY_NORMAL]
		for i in range(0, ids.size(), 3):
			var last := ids[i + 2]
			ids[i + 2] = ids[i + 1]
			ids[i + 1] = last
		for i in normals.size():
			normals[i] = -normals[i]
		parts[Mesh.ARRAY_INDEX] = ids
		parts[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	_made[key] = mesh
	return mesh


## 원기둥. 위아래 테두리를 살짝 깎는다
static func drum(low: float, high: float, tall: float, sides: int) -> Mesh:
	var cut := minf(minf(maxf(low, high), tall) * 0.16, 0.07)
	return lathe("d%.3f_%.3f_%.3f_%d" % [low, high, tall, sides], PackedVector2Array([Vector2(0, -tall * 0.5), Vector2(maxf(low - cut, 0.0), -tall * 0.5), Vector2(low, -tall * 0.5 + cut),
		Vector2(high, tall * 0.5 - cut), Vector2(maxf(high - cut, 0.0), tall * 0.5), Vector2(0, tall * 0.5)]), sides)


## 세로 홈이 난 신전 기둥. 아래 반지름 1, 높이 1. 받침과 머리는 따로 만든다
static func column() -> Mesh:
	return lathe("column", PackedVector2Array([Vector2(1.06, 0.0), Vector2(1.0, 0.03), Vector2(0.99, 0.3), Vector2(0.95, 0.6), Vector2(0.86, 0.97), Vector2(0.9, 1.0), Vector2(0, 1.0)]), 48, 16, 0.12, Vector2(0.02, 0.98))


## 부러진 기둥: 윗면이 비스듬하고 들쭉날쭉하다
static func stump() -> Mesh:
	if _made.has("stump"):
		return _made["stump"]
	var mesh := column()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	st.set_smooth_group(-1)
	for i: int in parts[Mesh.ARRAY_INDEX]:
		var p := points[i]
		if p.y > 0.9:
			p.y = 0.82 + p.x * 0.2 + 0.035 * sin(p.x * 5.0 + p.z * 4.0)
		st.add_vertex(p)
	return _close("stump", st)


## 기둥의 받침(밑)과 머리(위): 둥근 테 위에 네모판
static func cushion() -> Mesh:
	return lathe("cushion", PackedVector2Array([Vector2(0, 0), Vector2(1.3, 0), Vector2(1.42, 0.12), Vector2(1.42, 0.3), Vector2(1.3, 0.42), Vector2(1.14, 0.46), Vector2(1.14, 0.62), Vector2(1.24, 0.74), Vector2(1.2, 0.9), Vector2(1.02, 1.0), Vector2(0, 1.0)]), 24)


# --- 자연물 ---

static func _noise(number: int, often: float) -> FastNoiseLite:
	var out := FastNoiseLite.new()
	out.seed = number
	out.frequency = often
	out.fractal_octaves = 3
	return out


## 울퉁불퉁한 덩어리(반지름 1). 돌, 이끼, 구름에 쓴다
static func blob(number: int, rough: float = 0.25, sides: int = 14) -> Mesh:
	var key := "blob%d_%.2f_%d" % [number, rough, sides]
	if _made.has(key):
		return _made[key]
	var maker := _noise(number, 0.75)
	var at := func(ring: int, side: int) -> Vector3:
		var up := PI * ring / (sides / 2.0)
		var a := TAU * (side % sides) / sides
		var d := Vector3(sin(up) * sin(a), cos(up), sin(up) * cos(a))
		return d * (1.0 + maker.get_noise_3dv(d) * rough * 2.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	@warning_ignore("integer_division")
	for ring in sides / 2:
		for side in sides:
			var p: Array[Vector3] = [at.call(ring + 1, side), at.call(ring, side), at.call(ring, side + 1), at.call(ring + 1, side + 1)]
			@warning_ignore("integer_division")
			_patch(st, p, ring + 1 == sides / 2, ring == 0)
	return _close(key, st)


## 층이 진 바위. 윗면이 y=0, 아래로 1만큼 내려간다. 폭은 1. taper가 1보다 작으면 아래로 갈수록 좁아져 떠 있는 섬이 된다
static func crag(number: int, taper: float = 1.15) -> Mesh:
	var key := "crag%d_%.2f" % [number, taper]
	if _made.has(key):
		return _made[key]
	var maker := _noise(number + 50, 0.55)
	var rng := RandomNumberGenerator.new()
	rng.seed = number * 77 + 5
	var sides := 22
	# 켜마다 튀어나오거나 들어간다. 같은 높이에 두 반지름을 두어 턱을 만든다
	var line := PackedVector2Array([Vector2(0.0, 0.03), Vector2(0.62, 0.02), Vector2(0.9, -0.005), Vector2(1.0, -0.05)])
	var y := -0.05
	while y > -0.97:
		var next := maxf(y - rng.randf_range(0.1, 0.24), -1.0)
		var wide := lerpf(1.0, taper, -next)
		line.append(Vector2(wide * rng.randf_range(0.94, 1.04), next + 0.02))
		line.append(Vector2(wide * rng.randf_range(0.82, 0.93) if taper >= 1.0 else wide * rng.randf_range(0.8, 0.94), next))
		y = next
	line.append(Vector2(0.0, -1.0 if taper >= 1.0 else -1.12))
	var at := func(i: int, side: int) -> Vector3:
		var a := TAU * (side % sides) / sides
		var d := Vector3(sin(a), 0, cos(a))
		var square := 1.0 / pow(pow(absf(d.x), 3.4) + pow(absf(d.z), 3.4), 1.0 / 3.4)
		var p := d * line[i].x * 0.5 * lerpf(1.0, square, 0.75)
		p.y = line[i].y
		var push := maker.get_noise_3d(p.x * 1.6, p.y * 1.2, p.z * 1.6)
		p += d * push * 0.26 * minf(line[i].x, 1.0)
		if i < 3:
			p.y += maker.get_noise_2d(p.x * 2.0 + 9.0, p.z * 2.0) * 0.05
		return p
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var group := 0
	for i in line.size() - 1:
		if i > 0 and absf((line[i] - line[i - 1]).angle_to(line[i + 1] - line[i])) > 0.7:
			group += 1
		st.set_smooth_group(group)
		for side in sides:
			var p: Array[Vector3] = [at.call(i + 1, side), at.call(i, side), at.call(i, side + 1), at.call(i + 1, side + 1)]
			_patch(st, p, line[i + 1].x <= 0.0, line[i].x <= 0.0)
	return _close(key, st)


## 뿌리가 퍼진 나무줄기. 반지름 1, 높이 1
static func trunk(number: int) -> Mesh:
	var key := "trunk%d" % number
	if _made.has(key):
		return _made[key]
	var maker := _noise(number + 90, 0.8)
	var sides := 26
	var levels := [0.0, 0.03, 0.08, 0.16, 0.3, 0.55, 0.8, 1.0]
	var roots := 5 + number % 2
	var at := func(i: int, side: int) -> Vector3:
		var a := TAU * (side % sides) / sides
		var y: float = levels[i]
		var spread := exp(-y * 14.0)
		# 뿌리는 갈래마다 길이가 다르다
		var ridge := pow(maxf(cos(a * roots + number), 0.0), 1.6) * (0.8 + 0.5 * sin(a * 2.0 + number * 1.7))
		var r := 1.0 - 0.2 * y + spread * (0.28 + 1.15 * ridge) + 0.07 * sin(a * 9.0 + y * 3.0)
		r += maker.get_noise_3d(sin(a), y * 5.0, cos(a)) * 0.24
		var sway := Vector2(sin(y * 3.0 + number), cos(y * 2.4 + number * 2.0)) * 0.22 * y
		return Vector3(sin(a) * r + sway.x, y - spread * 0.02 * ridge, cos(a) * r + sway.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in levels.size() - 1:
		for side in sides:
			var p: Array[Vector3] = [at.call(i, side), at.call(i + 1, side), at.call(i + 1, side + 1), at.call(i, side + 1)]
			_patch(st, p)
	st.set_smooth_group(1)
	for side in sides:
		for v: Vector3 in [at.call(levels.size() - 1, side), at.call(levels.size() - 1, side + 1), Vector3(0, 1.0, 0)]:
			st.add_vertex(v)
	return _close(key, st)


## 구불구불한 뿌리나 덩굴. x를 따라 길이 1, 반지름 1
static func limb(number: int) -> Mesh:
	var key := "limb%d" % number
	if _made.has(key):
		return _made[key]
	var count := 9
	var sides := 9
	var at := func(i: int, side: int) -> Vector3:
		var t := float(i) / count
		var a := TAU * (side % sides) / sides
		var r := (0.72 + 0.28 * sin(t * PI)) * (1.0 + 0.16 * sin(t * 17.0 + number * 2.0) + 0.1 * sin(a * 3.0 + t * 8.0))
		if i == 0 or i == count:
			r *= 0.55
		return Vector3(t - 0.5, sin(a) * r + 0.45 * sin(t * 6.0 + number), cos(a) * r + 0.55 * cos(t * 7.5 + number * 1.4))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		for side in sides:
			var p: Array[Vector3] = [at.call(i, side), at.call(i, side + 1), at.call(i + 1, side + 1), at.call(i + 1, side)]
			_patch(st, p)
	for i: int in [0, count]:
		var middle: Vector3 = (at.call(i, 0) + at.call(i, 3) + at.call(i, 6)) / 3.0
		for side in sides:
			for v: Vector3 in [at.call(i, side + (0 if i == 0 else 1)), middle, at.call(i, side + (1 if i == 0 else 0))]:
				st.add_vertex(v)
	return _close(key, st)


## 잎사귀 덩이(반지름 1): 잎 그림을 붙인 작은 판을 둥글게 두른다. 빛은 공처럼 받게 해 부드럽다
static func leaves(number: int, count: int, card: float) -> Mesh:
	var key := "leaves%d_%d_%.2f" % [number, count, card]
	if _made.has(key):
		return _made[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = number * 31 + 7
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tones := PackedColorArray()
	var ids := PackedInt32Array()
	for i in count:
		var y := 1.0 - 1.75 * (i + 0.5) / count
		var a := i * 2.39996 + rng.randf_range(-0.3, 0.3)
		var d := Vector3(sin(a) * sqrt(1.0 - y * y), y, cos(a) * sqrt(1.0 - y * y))
		var out := (d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.8), rng.randf_range(-1, 1)) * 0.45).normalized()
		var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized().rotated(out, rng.randf() * TAU)
		var up := out.cross(side)
		var at := d * rng.randf_range(0.7, 0.98)
		var size := card * rng.randf_range(0.8, 1.25)
		var tone := (0.6 + 0.4 * (d.y * 0.5 + 0.5)) * rng.randf_range(0.86, 1.12)
		var first := points.size()
		for c: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			points.append(at + (side * float(c[0]) + up * float(c[1])) * size)
			normals.append((d + Vector3(0, 0.25, 0)).normalized())
			uvs.append(Vector2(c[0] * 0.5 + 0.5, c[1] * 0.5 + 0.5))
			# 알파는 바람에 흔들리는 정도
			tones.append(Color(tone, tone, tone, clampf(0.4 + d.y * 0.5, 0.1, 1.0)))
		ids.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	return _raw(key, points, normals, uvs, tones, ids)


static func _raw(key: String, points: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, tones: PackedColorArray, ids: PackedInt32Array) -> Mesh:
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_TEX_UV] = uvs
	parts[Mesh.ARRAY_COLOR] = tones
	parts[Mesh.ARRAY_INDEX] = ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	_made[key] = mesh
	return mesh


## 휘어진 긴 잎 한 다발(반지름 1, 바닥이 y=0). 고사리, 야자, 붉은 풀에 쓴다. droop이 크면 많이 처진다
static func fronds(number: int, count: int, wide: float, droop: float) -> Mesh:
	var key := "fronds%d_%d_%.2f_%.2f" % [number, count, wide, droop]
	if _made.has(key):
		return _made[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = number * 13 + 3
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tones := PackedColorArray()
	var ids := PackedInt32Array()
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.3, 0.3)
		var d := Vector3(sin(a), 0, cos(a))
		var side := Vector3(d.z, 0, -d.x)
		var far := rng.randf_range(0.7, 1.05)
		var tall := rng.randf_range(0.7, 1.1)
		var tone := rng.randf_range(0.8, 1.1)
		for step in 6:
			var t := step / 5.0
			var p := d * far * (t * 0.35 + t * t * 0.65) + Vector3(0, tall * (t * 1.5 - t * t * droop), 0)
			var half := wide * sin(minf(t + 0.12, 1.0) * PI) * 0.5
			for way: float in [-1.0, 1.0]:
				points.append(p + side * way * half - Vector3(0, absf(half) * 0.25, 0))
				normals.append((Vector3.UP + d * 0.5 + side * way * 0.35).normalized())
				uvs.append(Vector2(0.5, 0.5))
				var shade := tone * (0.55 + 0.45 * t)
				tones.append(Color(shade, shade, shade, t))
			if step > 0:
				var n := points.size()
				ids.append_array([n - 4, n - 3, n - 1, n - 4, n - 1, n - 2])
	return _raw(key, points, normals, uvs, tones, ids)


# --- 만든 것 ---

## 평면 도형에 두께를 준다. 앞뒤의 모서리를 조금 깎는다. 도형은 xy, 두께는 z
static func extrude(key: String, outline: PackedVector2Array, deep: float, cut: float = 0.03) -> Mesh:
	if _made.has(key):
		return _made[key]
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var shrunk := Geometry2D.offset_polygon(outline, -cut)
	var face: PackedVector2Array = shrunk[0] if not shrunk.is_empty() and shrunk[0].size() == outline.size() else outline
	if Geometry2D.is_polygon_clockwise(face):
		face.reverse()
	# 줄어든 도형의 첫 점을 원래 도형의 첫 점에 맞춘다
	var first := 0
	for i in face.size():
		if face[i].distance_to(outline[0]) < face[first].distance_to(outline[0]):
			first = i
	var lined := PackedVector2Array()
	for i in face.size():
		lined.append(face[(i + first) % face.size()])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var z := deep * 0.5
	var flat := Geometry2D.triangulate_polygon(lined)
	for i in range(0, flat.size(), 3):
		for way: float in [1.0, -1.0]:
			var p: Array[Vector3] = []
			for k in 3:
				p.append(Vector3(lined[flat[i + k]].x, lined[flat[i + k]].y, z * way))
			if (p[1] - p[0]).cross(p[2] - p[0]).z * way > 0.0:
				p.reverse()
			for v in p:
				st.add_vertex(v)
	for i in outline.size():
		var n := (i + 1) % outline.size()
		var a := outline[i]
		var b := outline[n]
		var rows := [[lined[i], lined[n], z], [a, b, z - cut], [a, b, -z + cut], [lined[i], lined[n], -z]]
		for r in 3:
			var one: Array = rows[r]
			var two: Array = rows[r + 1]
			var p: Array[Vector3] = [Vector3(one[0].x, one[0].y, one[2]), Vector3(two[0].x, two[0].y, two[2]), Vector3(two[1].x, two[1].y, two[2]), Vector3(one[1].x, one[1].y, one[2])]
			_patch(st, p)
	return _close(key, st)


## 이가 사다리꼴인 톱니바퀴. 반지름 1
static func gear(teeth: int, deep: float) -> Mesh:
	var line := PackedVector2Array()
	for i in teeth:
		for part: Array in [[-0.36, 0.84], [-0.2, 1.0], [0.2, 1.0], [0.36, 0.84]]:
			var a := TAU * (i + float(part[0])) / teeth
			line.append(Vector2(cos(a), sin(a)) * float(part[1]))
	return extrude("gear%d_%.2f" % [teeth, deep], line, deep, 0.02)


## 고리의 한 토막. 반지름 1(가운데), 폭 wide, 가운데 각이 위(+y)를 본다
static func arc(span: float, wide: float, deep: float) -> Mesh:
	var line := PackedVector2Array()
	var steps := maxi(ceili(span / 0.16), 2)
	for way: float in [1.0, -1.0]:
		for i in steps + 1:
			var a := PI * 0.5 + (float(i) / steps - 0.5) * span * way
			line.append(Vector2(cos(a), sin(a)) * (1.0 + wide * 0.5 * way))
	return extrude("arc%.3f_%.3f_%.3f" % [span, wide, deep], line, deep, 0.02)


## 끝이 뾰족한 아치. 안쪽 너비 wide, 두께 thick. 바닥이 y=0
static func gothic(wide: float, thick: float, deep: float) -> Mesh:
	var line := PackedVector2Array()
	var half := wide * 0.5
	for side: float in [-1.0, 1.0]:
		for i in 7:
			var t := i / 6.0 if side < 0.0 else 1.0 - i / 6.0
			# 반대쪽 발을 중심으로 그린 활
			var a := t * PI / 3.0
			line.append(Vector2(-side * half + side * cos(a) * (wide + thick), sin(a) * (wide + thick)))
	for side: float in [1.0, -1.0]:
		for i in 7:
			var t := i / 6.0 if side > 0.0 else 1.0 - i / 6.0
			var a := t * PI / 3.0
			line.append(Vector2(-side * half + side * cos(a) * wide, sin(a) * wide))
	var clean := PackedVector2Array()
	for p in line:
		if clean.is_empty() or clean[-1].distance_to(p) > 0.01:
			clean.append(p)
	return extrude("gothic%.2f_%.2f_%.2f" % [wide, thick, deep], clean, deep, 0.0)


## 귀가 들린 기와지붕. 폭 1, 깊이 1, 높이 1(처마가 y=0)
static func roof(lift: float = 0.22) -> Mesh:
	var key := "roof%.2f" % lift
	if _made.has(key):
		return _made[key]
	var n := 12
	var at := func(i: int, j: int) -> Vector3:
		var u := i * 2.0 / n - 1.0
		var v := j * 2.0 / n - 1.0
		var m := maxf(absf(u), absf(v))
		return Vector3(u * 0.5, pow(1.0 - m, 1.5) + lift * pow(absf(u * v), 3.0) + (0.02 if (i + j) % 2 == 0 else 0.0), v * 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		for j in n:
			var p: Array[Vector3] = [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
			for k: int in ([0, 1, 2, 0, 2, 3] if (i < n / 2.0) == (j < n / 2.0) else [0, 1, 3, 1, 2, 3]):
				st.add_vertex(p[k])
	# 처마 밑
	st.set_smooth_group(1)
	for i in n:
		for side: Array in [[i, 0, i + 1, 0], [i + 1, n, i, n], [0, i + 1, 0, i], [n, i, n, i + 1]]:
			var a: Vector3 = at.call(side[0], side[1])
			var b: Vector3 = at.call(side[2], side[3])
			var down := Vector3(0, -0.12, 0)
			for v: Vector3 in [a, b + down, b, a, a + down, b + down]:
				st.add_vertex(v)
	return _close(key, st)


# --- 잎의 재질 ---

static var _leaf_art: ImageTexture


## 작은 잎 여러 장을 그린 도트 그림
static func leaf_art() -> ImageTexture:
	if _leaf_art != null:
		return _leaf_art
	var size := 32
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.7, 0.7, 0.7, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 9:
		var turn := i * 2.39996
		var root := Vector2(16, 16) + Vector2(cos(turn), sin(turn)) * (2.0 + i * 0.7)
		var way := Vector2(cos(turn + rng.randf_range(-0.6, 0.6)), sin(turn + rng.randf_range(-0.6, 0.6)))
		var long := rng.randf_range(8.0, 11.0)
		var tone := rng.randf_range(0.78, 1.0)
		for y in size:
			for x in size:
				var p := Vector2(x + 0.5, y + 0.5) - root
				var along := p.dot(way) / long
				var off := absf(p.cross(way))
				if along < 0.0 or along > 1.0 or off > sin(along * PI) * long * 0.3:
					continue
				var c := tone * (0.82 if off < 0.6 else 1.0) * (0.85 + 0.15 * along)
				image.set_pixel(x, y, Color(c, c, c, 1.0))
	_leaf_art = ImageTexture.create_from_image(image)
	return _leaf_art


## 잎과 풀의 재질. cards면 잎 그림을 붙이고, 아니면 판 그대로 쓴다. sway는 바람에 흔들리는 폭
static func foliage(color: Color, cards: bool = true, sway: float = 0.05, glow: float = 0.0) -> ShaderMaterial:
	var key := "foliage%s%s%.2f%.2f" % [color, cards, sway, glow]
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/look/foliage.gdshader")
		m.set_shader_parameter("tone", color)
		m.set_shader_parameter("leaf", leaf_art())
		m.set_shader_parameter("cards", 1.0 if cards else 0.0)
		m.set_shader_parameter("sway", sway)
		m.set_shader_parameter("glow", glow)
		_made[key] = m
	return _made[key]


## 바닥에 번진 얼룩(반지름 1쯤, 높이 0). 가장자리가 느리게 구불거린다
static func splat(number: int) -> Mesh:
	var key := "splat%d" % number
	if not _made.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim := PackedVector3Array()
		for i in 28:
			var a := TAU * i / 28.0
			var r := 0.8 + 0.14 * sin(a * 2.0 + number * 1.7) + 0.09 * sin(a * 3.0 + number * 2.9) + 0.05 * sin(a * 5.0 + number)
			rim.append(Vector3(cos(a) * r, 0, sin(a) * r))
		for i in 28:
			for p: Vector3 in [Vector3.ZERO, rim[i], rim[(i + 1) % 28]]:
				tool.set_normal(Vector3.UP)
				tool.add_vertex(p)
		_made[key] = tool.commit()
	return _made[key]
