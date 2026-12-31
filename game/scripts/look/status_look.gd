class_name StatusLook
extends Node3D
## 상태 이상과 모험가가 남긴 표식의 겉모습. 하나마다 모양이 달라 무엇에 걸렸는지 멀리서도 안다. 규칙은 건드리지 않는다.
## 매운맛 머리 위를 도는 고추와 비틀거림 / 가시 몸에 박힌 검은 가시 / 정령꼬임 몸을 맴도는 세 빛깔의 정령, 붙들리면 바람과 물의 막 / 매혹 피어오르는 하트 / 채무 도는 금화와 줄어드는 고리
## 약화 가라앉는 보랏빛 화살촉 / 표적 붉은 조준틀 / 노출 등 뒤의 깨진 판 / 감전 몸을 튀는 번개 / 균열 바닥의 금 / 젖음 물방울과 웅덩이 / 독 초록 거품 / 맛 배임 피어오르는 세 가지 맛의 김

const KINDS := ["hangover", "charm", "thorn", "chill", "debt", "weak", "marked", "exposed", "jolt", "rupture", "wet", "sunk", "mire", "venom", "bill", "steeped"]
const TONES := {"hangover": Color(1.0, 0.36, 0.2), "chill": Color(0.5, 0.95, 0.88), "charm": Color(1.0, 0.45, 0.75), "debt": Color(1.0, 0.78, 0.25), "weak": Color(0.82, 0.5, 1.0), "marked": Color(1.0, 0.24, 0.24),
	"exposed": Color(1.0, 0.6, 0.25), "jolt": Color(1.0, 0.92, 0.35), "rupture": Color(0.95, 0.16, 0.2), "wet": Color(0.35, 0.7, 1.0), "venom": Color(0.5, 0.9, 0.3),
	"sunk": Color(0.2, 0.5, 0.95), "mire": Color(1.0, 0.45, 0.1), "steeped": Color(1.0, 0.62, 0.3)}
## 정령꼬임: 샐러맨더, 실프, 운디네
const SPIRITS: Array[Color] = [Color(1.0, 0.52, 0.22), Color(0.6, 1.0, 0.62), Color(0.35, 0.72, 1.0)]
## 비틀거리는 그림의 기울기
const LEAN := 0.05
## 이 사람으로 각성한 모험가가 건 것은 더 화려하다. 상태마다 그 사람
const RICH := {"hangover": "venom", "chill": "frost", "debt": "debt", "charm": "mirage", "weak": "mirage", "jolt": "storm"}
## 화려한 것은 모양의 번호에 이만큼을 더해 가린다
const EXTRA := 100

var actor: Actor
## 종류마다 {node, count}
var _on: Dictionary = {}
var _clock: float = 0.0
var _veil: Node3D = null


## 걸린 것이 있을 때만 만들고, 모두 풀리면 없앤다
static func tend(who: Actor, delta: float) -> void:
	var here: StatusLook = who.get_node_or_null("status_look")
	var want := _wanted(who)
	if here == null:
		if want.is_empty():
			return
		here = StatusLook.new()
		here.name = "status_look"
		here.actor = who
		who.add_child(here)
	here._show(want)
	here._move(delta, want)


static func _wanted(who: Actor) -> Dictionary:
	var out := {}
	if who is Enemy and (who as Enemy).dead:
		return out
	for id: String in who.statuses:
		if id in KINDS:
			out[id] = int(who.statuses[id]["stacks"])
	if who is Enemy:
		if (who as Enemy).charm > 0.0:
			out["charm"] = 1
		var marks: Dictionary = (who as Enemy).marks
		if marks.has("thorn"):
			out["thorn"] = int(marks["thorn"]["count"])
		if marks.has("bill") and float(marks["bill"]["sum"]) >= 1.0:
			out["bill"] = clampi(int(float(marks["bill"]["sum"]) / 25.0) + 1, 1, 4)
		for id: String in out:
			if RICH.has(id) and _by_woken(who as Enemy, id):
				out[id] += EXTRA
	return out


static func _by_woken(foe: Enemy, id: String) -> bool:
	var by: Seat = foe.statuses.get(id, {}).get("by", foe.striker)
	return by != null and not by.mods.find("awaken", RICH[id]).is_empty()


## 각성한 사람이 건 상태: 발밑에 빛의 고리가 돌고, 몸에서 그 힘이 피어오른다
func _enrich(id: String, node: Node3D, low: Node3D) -> void:
	var tone: Color = TONES[id]
	var wide := _wide()
	var tall := _tall()
	var rise := Plume.cubes(low, 14, 0.8, wide * 0.8, tone, 1.2, 2.4, 0.09)
	rise.gravity = Vector3.ZERO
	match id:
		"hangover":
			Plume.cubes(low, 18, 0.5, wide * 0.9, Color(1.0, 0.45, 0.1), 1.6, 3.0, 0.12).gravity = Vector3.ZERO
		"chill":
			for spirit in SPIRITS:
				Plume.cubes(low, 5, 0.9, wide, spirit, 0.9, 1.9, 0.07).gravity = Vector3.ZERO
			for i in 6:
				var turn := TAU * i / 6.0
				_put(low, "ice", [4 + i % 3 * 2], Vector3(sin(turn), 0, cos(turn)) * (wide + 0.15))
		"debt":
			low.add_child(Voxel.steady("band", [snappedf(wide + 0.45, 0.2), 6], RelicFx.GOLD))
			Plume.cubes(node, 10, 0.7, wide * 0.6, RelicFx.GOLD, 1.0, 1.8, 0.07).position.y = tall
		"charm", "weak":
			low.add_child(Voxel.steady("wreath", [snappedf(wide + 0.4, 0.2)], RelicFx.INK))
			var fall := Plume.cubes(node, 10, 1.4, wide, tone.lightened(0.3), 0.1, 0.4, 0.09)
			fall.position.y = tall + 0.5
			fall.gravity = Vector3(0.4, -1.4, 0)
		"jolt":
			low.add_child(Voxel.steady("crackle", [snappedf(wide + 0.8, 0.4)], tone))


func _show(want: Dictionary) -> void:
	for id: String in _on.keys():
		if not want.has(id) or _shape(id, want[id]) != _on[id]["count"]:
			(_on[id]["node"] as Node3D).queue_free()
			(_on[id]["low"] as Node3D).queue_free()
			_on.erase(id)
	for id: String in want:
		if not _on.has(id):
			var node := Node3D.new()
			var low := Node3D.new()
			add_child(node)
			add_child(low)
			var shape := _shape(id, want[id])
			_on[id] = {"node": node, "low": low, "count": shape}
			_build(id, node, low, shape % EXTRA)
			if shape >= EXTRA:
				_enrich(id, node, low)


## 겹친 수에 따라 달라지는 모양의 번호
static func _shape(id: String, count: int) -> int:
	if count >= EXTRA:
		return EXTRA + _shape(id, count - EXTRA)
	match id:
		"hangover", "thorn", "bill":
			return mini(count, 8)
		"chill":
			return ceili(count / 2.0)
	return 1


func _wide() -> float:
	return clampf(actor.radius, 0.35, 2.4)


func _tall() -> float:
	return (actor as Enemy).bar_height() - 0.35 if actor is Enemy else 1.7


func _put(parent: Node3D, kind: String, args: Array, at: Vector3 = Vector3.ZERO) -> Node3D:
	var out := Voxel.solid(kind, args)
	out.position = at
	parent.add_child(out)
	return out


## node는 몸에 붙는 것, low는 바닥에 깔리는 것
func _build(id: String, node: Node3D, low: Node3D, count: int) -> void:
	var tone: Color = TONES.get(id, Color.WHITE)
	match id:
		"hangover":
			for i in count + 1:
				_put(node, "pepper", [i % 2])
		"thorn":
			for i in count:
				var turn := i * 2.39996
				var out := _put(node, "thorn", [3 + i % 2], Vector3(sin(turn) * _wide() * 0.7, 0.45 + _tall() * 0.45 * fposmod(i * 0.37, 1.0), cos(turn) * _wide() * 0.7))
				out.rotation = Vector3(-0.5, turn, 0)
		"chill":
			for i in count + 1:
				_put(node, "wisp", [SPIRITS[i % 3]])
		"charm":
			for i in 5:
				_put(node, "heart", [tone if i % 2 == 0 else tone.lightened(0.35)])
		"debt":
			_put(node, "coin", [])
			low.add_child(Voxel.steady("ring", [snappedf(_wide() + 0.5, 0.2)], tone))
		"weak":
			for i in 3:
				_put(node, "chevron", [tone])
		"marked":
			_put(node, "reticle", [snappedf(_wide() + 0.35, 0.1), tone])
		"exposed":
			_put(node, "crack_plate", [tone])
		"jolt":
			for i in 3:
				var bolt := Voxel.steady("bolt", [0.8, i], tone)
				bolt.scale = Vector3.ONE * 0.7
				node.add_child(bolt)
		"rupture":
			_put(low, "crack", [snappedf(_wide() + 0.7, 0.2), tone], Vector3(0, 0.05, 0))
		"wet":
			low.add_child(Shapes.instance(Shapes.sector_mesh(_wide() + 0.35, 360.0), Shapes.material(Color(tone, 0.4), true), Vector3(0, 0.03, 0)))
			for i in 4:
				_put(node, "bubble", [0.07, tone])
		"sunk":
			# 겹이 쌓일수록 물거품이 늘고, 익사하면 몸을 덮는다
			for i in count * 2:
				_put(node, "bubble", [0.07 + 0.02 * (i % 3), tone.lightened(0.15 * (i % 3))])
		"mire":
			low.add_child(Shapes.instance(Shapes.sector_mesh(_wide() + 0.3, 360.0), Shapes.material(Color(tone, 0.6), true), Vector3(0, 0.035, 0)))
			for i in 4:
				_put(node, "bubble", [0.08, tone])
		"venom":
			for i in 5:
				_put(node, "bubble", [0.08 + 0.03 * (i % 2), tone])
		"bill":
			for i in count:
				_put(node, "slip", [])
		"steeped":
			for i in count + 2:
				_put(node, "bubble", [0.08 + 0.03 * (i % 3), Florain.TINTS[Florain.TASTES[i % 3]]])


## 인물 그림은 깊이를 카메라 쪽으로 당겨 그리므로(dot_actor.gdshader의 nudge), 몸에 붙는 것도 그만큼 당겨야 가려지지 않는다
func _toward() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_basis.z * (0.55 + actor.radius * 0.8) if camera != null else Vector3.ZERO


func _move(delta: float, want: Dictionary) -> void:
	_clock += delta
	var wide := _wide()
	var tall := _tall()
	var toward := _toward()
	for id: String in _on:
		var node: Node3D = _on[id]["node"]
		node.position = toward
		var parts := node.get_children()
		match id:
			"hangover":
				# 머리 위에서 비틀비틀 도는 고추. 높이가 저마다 달라 어지러워 보인다
				for i in parts.size():
					var turn := _clock * 2.6 + TAU * i / parts.size()
					parts[i].position = Vector3(sin(turn) * wide * 0.95, tall + 0.1 + 0.16 * sin(_clock * 3.4 + i * 1.9), cos(turn) * wide * 0.6)
					parts[i].rotation = Vector3(0, turn, 0.5 + 0.3 * sin(_clock * 5.0 + i))
			"chill":
				# 저마다 다른 높이와 빠르기로 몸을 맴돈다. 많이 꼬일수록 가까이 달라붙는다
				for i in parts.size():
					var turn := _clock * (1.9 + 0.35 * (i % 3)) * (1.0 if i % 2 == 0 else -1.0) + TAU * i / parts.size()
					var far := wide + 0.45 - 0.05 * parts.size()
					parts[i].position = Vector3(sin(turn) * far, 0.35 + tall * (0.2 + 0.6 * fposmod(i * 0.37, 1.0)) + 0.14 * sin(_clock * 3.1 + i * 2.1), cos(turn) * far * 0.7)
					parts[i].scale = Vector3.ONE * (1.0 + 0.18 * sin(_clock * 6.0 + i))
			"charm":
				for i in parts.size():
					var rise := fposmod(_clock * 0.55 + i * 0.2, 1.0)
					parts[i].position = Vector3(sin(i * 2.4 + _clock * 1.2) * wide * 0.8, tall * 0.5 + rise * (tall * 0.5 + 0.5), cos(i * 2.4) * wide * 0.5)
					parts[i].scale = Vector3.ONE * sin(rise * PI) * 1.15
			"thorn":
				var full: bool = int(want.get(id, 0)) >= 5
				for i in parts.size():
					parts[i].scale = Vector3.ONE * (1.25 + 0.2 * sin(_clock * 9.0) if full else 1.0)
			"debt":
				parts[0].position = Vector3(0, tall + 0.35 + 0.06 * sin(_clock * 5.0), 0)
				parts[0].rotation.y = _clock * 5.0
				var left: float = actor.statuses.get("debt", {}).get("time", 0.0)
				(_on[id]["low"] as Node3D).scale = Vector3.ONE * clampf(0.35 + left * 0.6, 0.35, 1.0)
			"weak":
				for i in parts.size():
					var fall := fposmod(_clock * 0.7 + i / 3.0, 1.0)
					parts[i].position = Vector3((i - 1) * wide * 0.85, lerpf(tall, 0.5, fall), wide * 0.6)
					parts[i].scale = Vector3.ONE * sin(fall * PI)
			"marked":
				parts[0].position = Vector3(0, tall * 0.55, 0)
				parts[0].rotation = Vector3(-PI * 0.25, 0, 0)
				parts[0].rotate_object_local(Vector3.BACK, _clock * 1.2)
				parts[0].scale = Vector3.ONE * (1.0 + 0.08 * sin(_clock * 7.0))
			"exposed":
				var back: Vector3 = -(actor as Enemy).heading() if actor is Enemy else Vector3.FORWARD
				parts[0].position = back * (wide + 0.35) + Vector3(0, 0.95, 0)
				parts[0].rotation.y = Shapes.yaw(back)
				parts[0].scale = Vector3.ONE * (1.0 + 0.1 * sin(_clock * 6.0))
			"jolt":
				# 0.1초마다 다른 자리에서 튄다
				var beat := int(_clock * 10.0)
				for i in parts.size():
					var seed_turn := (beat * 7 + i * 13) % 17 / 17.0 * TAU
					parts[i].position = Vector3(sin(seed_turn) * wide, 0.4 + tall * 0.6 * ((beat * 5 + i * 3) % 7 / 7.0), cos(seed_turn) * wide)
					parts[i].rotation = Vector3(((beat + i * 2) % 5 - 2) * 0.5, seed_turn + 1.7, 0)
					parts[i].visible = (beat + i) % 3 != 0
			"wet":
				for i in parts.size():
					var fall := fposmod(_clock * 1.3 + i * 0.27, 1.0)
					parts[i].position = Vector3(sin(i * 2.4) * wide * 0.8, lerpf(tall * 0.8, 0.05, fall * fall), cos(i * 2.4) * wide * 0.8)
			"venom", "sunk", "mire", "steeped":
				for i in parts.size():
					var rise := fposmod(_clock * 0.8 + i * 0.21, 1.0)
					parts[i].position = Vector3(sin(i * 2.4 + _clock) * wide * 0.8, 0.3 + rise * tall, cos(i * 2.4) * wide * 0.7)
					parts[i].scale = Vector3.ONE * sin(rise * PI)
			"bill":
				for i in parts.size():
					var turn := _clock * 1.4 + TAU * i / parts.size()
					parts[i].position = Vector3(sin(turn) * (wide + 0.3), 0.9 + 0.12 * sin(_clock * 3.0 + i), cos(turn) * (wide + 0.3))
					parts[i].rotation = Vector3(-0.5, turn, 0.2 * sin(_clock * 4.0 + i))
	_hold()


## 정령에게 붙들린 동안: 얇은 물빛 막 속에서 세 정령이 빠르게 돈다
func _hold() -> void:
	var held: bool = actor is Enemy and (actor as Enemy).frozen > 0.0 and not (actor as Enemy).dead
	if held and _veil == null:
		_veil = Node3D.new()
		var ball := SphereMesh.new()
		ball.radius = _wide() * 1.1 + 0.25
		ball.height = _tall() * 1.1
		ball.radial_segments = 14
		ball.rings = 7
		_veil.add_child(Shapes.instance(ball, Shapes.material(Color(0.5, 0.95, 0.9, 0.3), true), Vector3(0, _tall() * 0.5, 0)))
		for i in 6:
			_put(_veil, "wisp", [SPIRITS[i % 3]]).scale = Vector3.ONE * 1.5
		add_child(_veil)
		_veil.position = _toward()
	elif not held and _veil != null:
		_veil.queue_free()
		_veil = null
	if _veil != null:
		for i in range(1, _veil.get_child_count()):
			var turn := _clock * 7.0 + TAU * i / 6.0
			(_veil.get_child(i) as Node3D).position = Vector3(sin(turn) * (_wide() + 0.35), _tall() * (0.15 + 0.13 * i), cos(turn) * (_wide() + 0.3))
