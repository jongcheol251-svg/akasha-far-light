class_name BakeFine
extends RefCounted
## FineDoll을 네 배로 찍어 한 점씩 색 번호를 뽑는다. 점마다 무게가 가장 큰 색 하나만 쓰므로 섞인 색이 생기지 않는다

const ZOOM := 4
const CROWD := 0.42
const GAP := 0.09


static func sheet(root: Window, make: Callable, cell: Vector2i, middle: float, actions: Array, pitch: float, per_meter: float, clean: bool = false) -> Image:
	var count := 0
	for action: Array in actions:
		count += action[1]
	var out := Image.create(cell.x * 8, cell.y * count, false, Image.FORMAT_RGBA8)
	var studio := SubViewport.new()
	studio.size = cell * Vector2i(8, 1) * ZOOM
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = cell.y / per_meter
	cam.far = 200.0
	cam.rotation_degrees.x = -pitch
	cam.position = cam.basis.z * 100.0
	studio.add_child(cam)
	var row := 0
	for action: Array in actions:
		for n: int in action[1]:
			var dolls: Array[FineDoll] = []
			for d in 8:
				var doll: FineDoll = make.call(action[0], n, action[1])
				doll.rotation.y = d * TAU / 8.0
				doll.position = cam.basis.x * ((d - 3.5) * cell.x / per_meter) - Vector3(0, middle, 0)
				studio.add_child(doll)
				dolls.append(doll)
			for i in 3:
				await RenderingServer.frame_post_draw
			var big := studio.get_texture().get_image()
			big.convert(Image.FORMAT_RGBA8)
			_paint(out, big.get_data(), cell, row, dolls, cam, per_meter, clean)
			for doll in dolls:
				doll.queue_free()
			row += 1
	studio.queue_free()
	return out


static func _paint(out: Image, raw: PackedByteArray, cell: Vector2i, row: int, dolls: Array[FineDoll], cam: Camera3D, per_meter: float, clean: bool = false) -> void:
	var wide := cell.x * 8
	var size := wide * cell.y
	var ids := PackedByteArray()
	var parts := PackedByteArray()
	var depths := PackedFloat32Array()
	ids.resize(size)
	parts.resize(size)
	depths.resize(size)
	var weights := PackedFloat32Array()
	for i in 32:
		weights.append(float(dolls[0].weights.get(i, 1.0)))
	for y in cell.y:
		for x in wide:
			var votes := {}
			var filled := 0
			for sy in ZOOM:
				var at := ((y * ZOOM + sy) * wide * ZOOM + x * ZOOM) * 4
				for sx in ZOOM:
					if raw[at + 3] > 127:
						filled += 1
						var id := (raw[at] + 4) / 8
						var vote: Array = votes.get(id, [0.0, 0, 255.0])
						vote[0] += weights[id]
						vote[1] = raw[at + 1]
						vote[2] = minf(vote[2], raw[at + 2])
						votes[id] = vote
					at += 4
			if filled < ZOOM * ZOOM * CROWD:
				continue
			var best := 0
			var most := 0.0
			for id: int in votes:
				if votes[id][0] > most:
					most = votes[id][0]
					best = id
			ids[y * wide + x] = best
			parts[y * wide + x] = votes[best][1]
			depths[y * wide + x] = votes[best][2] / 255.0 * 4.0
	if clean:
		_tidy(ids, parts, weights, wide, cell.y)
	var done := ids.duplicate()
	var ink := FineDoll.INK
	for y in cell.y:
		for x in wide:
			var p := y * wide + x
			var id := ids[p]
			var around: Array[int] = []
			if x % cell.x > 0:
				around.append(p - 1)
			if x % cell.x < cell.x - 1:
				around.append(p + 1)
			if y > 0:
				around.append(p - wide)
			if y < cell.y - 1:
				around.append(p + wide)
			if id == 0:
				for q in around:
					if ids[q] != 0:
						done[p] = ink
						break
				continue
			# 외톨이 점은 둘레의 색을 따른다
			if weights[id] <= 1.0:
				var alone := true
				var tally := {}
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var q: int = p + dy * wide + dx
						if (dx != 0 or dy != 0) and q >= 0 and q < size and ids[q] != 0:
							alone = alone and ids[q] != id
							tally[ids[q]] = int(tally.get(ids[q], 0)) + 1
				if alone and not tally.is_empty():
					for other: int in tally:
						if tally[other] > int(tally.get(id, 0)):
							id = other
					done[p] = id
			for q in around:
				if ids[q] != 0 and parts[q] != parts[p] and depths[p] - depths[q] > GAP:
					done[p] = int(dolls[0].deeper.get(id, id))
					break
	for d in 8:
		for mark in dolls[d].stamps:
			_stamp(done, depths, mark, Vector2i(d * cell.x, 0), cell, wide, cam, per_meter)
	for y in cell.y:
		for x in wide:
			var id := done[y * wide + x]
			if id != 0:
				out.set_pixel(x, row * cell.y + y, dolls[0].colors[id])


## 같은 색이 셋도 이어지지 않은 얼룩을 가장 많이 맞닿은 색으로 바꾼다. weights가 1을 넘는 색(눈, 장식)은 그대로 둔다
static func _tidy(ids: PackedByteArray, parts: PackedByteArray, weights: PackedFloat32Array, wide: int, high: int) -> void:
	var seen := PackedByteArray()
	seen.resize(ids.size())
	for start in ids.size():
		var id := ids[start]
		if id == 0 or seen[start] == 1 or weights[id] > 1.0:
			continue
		var spot: Array[int] = [start]
		seen[start] = 1
		var tally := {}
		var k := 0
		while k < spot.size():
			var p := spot[k]
			k += 1
			for q: int in [p - 1 if p % wide > 0 else -1, p + 1 if p % wide < wide - 1 else -1, p - wide, p + wide if p + wide < ids.size() else -1]:
				if q < 0:
					continue
				if ids[q] == id:
					if seen[q] == 0:
						seen[q] = 1
						spot.append(q)
				elif ids[q] != 0 and parts[q] == parts[p]:
					tally[ids[q]] = int(tally.get(ids[q], 0)) + 1
		if spot.size() < 3 and not tally.is_empty():
			var best := 0
			for other: int in tally:
				if int(tally[other]) > int(tally.get(best, 0)):
					best = other
			for p in spot:
				ids[p] = best


## 눈과 입: 얼굴의 자리를 화면에 옮겨 정해 둔 점을 그대로 찍는다. 머리카락이나 무기에 가려진 점은 찍지 않는다
static func _stamp(done: PackedByteArray, depths: PackedFloat32Array, mark: Dictionary, corner: Vector2i, cell: Vector2i, wide: int, cam: Camera3D, per_meter: float) -> void:
	var node: Node3D = mark["node"]
	var face := (node.global_basis.z).normalized()
	var look := face.dot(cam.global_basis.z)
	if look < float(mark.get("least", 0.2)):
		return
	var at := cam.global_transform.affine_inverse() * node.global_position
	var spot := Vector2(at.x * per_meter + cell.x * 4.0, -at.y * per_meter + cell.y * 0.5)
	var turn := face.dot(cam.global_basis.x)
	var dots: Array = mark["dots"]
	if mark.has("aside") and absf(turn) > float(mark.get("turned", 0.5)):
		dots = mark["aside"]
	for dot: Array in dots:
		var x := floori(spot.x) + (int(dot[0]) if turn <= 0.15 or not mark.get("mirror", false) else -int(dot[0]))
		var y := floori(spot.y) + int(dot[1])
		if x < corner.x or x >= corner.x + cell.x or y < 0 or y >= cell.y:
			continue
		var p := y * wide + x
		if done[p] == 0 or done[p] == FineDoll.INK or depths[p] < -at.z - 98.0 - float(mark.get("deep", 0.09)):
			continue
		done[p] = int(dot[2])
