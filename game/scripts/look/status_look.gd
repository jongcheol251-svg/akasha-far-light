class_name StatusLook
extends Node3D
## 상태 이상과 모험가가 남긴 표식의 겉모습. 하나마다 모양이 달라 무엇에 걸렸는지 멀리서도 안다. 규칙은 건드리지 않는다.
## 취기 머리 위를 도는 거품과 비틀거림 / 가시 몸에 박힌 검은 가시 / 서리 발밑에서 자라는 얼음, 얼면 얼음덩이 / 채무 도는 금화와 줄어드는 고리
## 약화 가라앉는 화살촉 / 표적 붉은 조준틀 / 노출 등 뒤의 깨진 판 / 감전 몸을 튀는 번개 / 균열 바닥의 금 / 젖음 물방울과 웅덩이 / 독 초록 거품

const KINDS := ["hangover", "thorn", "chill", "debt", "weak", "marked", "exposed", "jolt", "rupture", "wet", "venom", "bill"]
const TONES := {"hangover": Color(0.74, 0.36, 0.95), "chill": Color(0.62, 0.92, 1.0), "debt": Color(1.0, 0.78, 0.25), "weak": Color(1.0, 0.55, 0.8), "marked": Color(1.0, 0.24, 0.24),
	"exposed": Color(1.0, 0.6, 0.25), "jolt": Color(1.0, 0.92, 0.35), "rupture": Color(0.95, 0.16, 0.2), "wet": Color(0.35, 0.7, 1.0), "venom": Color(0.5, 0.9, 0.3)}
## 비틀거리는 그림의 기울기
const LEAN := 0.05

var actor: Actor
## 종류마다 {node, count}
var _on: Dictionary = {}
var _clock: float = 0.0
var _ice: MeshInstance3D = null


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
		var marks: Dictionary = (who as Enemy).marks
		if marks.has("thorn"):
			out["thorn"] = int(marks["thorn"]["count"])
		if marks.has("bill") and float(marks["bill"]["sum"]) >= 1.0:
			out["bill"] = clampi(int(float(marks["bill"]["sum"]) / 25.0) + 1, 1, 4)
	return out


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
			_on[id] = {"node": node, "low": low, "count": _shape(id, want[id])}
			_build(id, node, low, _on[id]["count"])


## 겹친 수에 따라 달라지는 모양의 번호
static func _shape(id: String, count: int) -> int:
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
				_put(node, "bubble", [0.1 + 0.035 * (i % 3), tone])
		"thorn":
			for i in count:
				var turn := i * 2.39996
				var out := _put(node, "thorn", [3 + i % 2], Vector3(sin(turn) * _wide() * 0.7, 0.45 + _tall() * 0.45 * fposmod(i * 0.37, 1.0), cos(turn) * _wide() * 0.7))
				out.rotation = Vector3(-0.5, turn, 0)
		"chill":
			for i in count + 2:
				var turn := TAU * i / (count + 2)
				var out := _put(node, "ice", [3 + (i * 2 + count) % 4], Vector3(sin(turn), 0, cos(turn)) * (_wide() + 0.1))
				out.rotation = Vector3(cos(turn) * 0.3, 0, -sin(turn) * 0.3)
				out.scale = Vector3.ONE * (0.6 + 0.14 * count)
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
		"venom":
			for i in 5:
				_put(node, "bubble", [0.08 + 0.03 * (i % 2), tone])
		"bill":
			for i in count:
				_put(node, "slip", [])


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
				# 머리 위에서 비틀비틀 도는 거품. 높이가 저마다 달라 어지러워 보인다
				for i in parts.size():
					var turn := _clock * 2.6 + TAU * i / parts.size()
					parts[i].position = Vector3(sin(turn) * wide * 0.95, tall + 0.1 + 0.16 * sin(_clock * 3.4 + i * 1.9), cos(turn) * wide * 0.6)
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
			"venom":
				for i in parts.size():
					var rise := fposmod(_clock * 0.8 + i * 0.21, 1.0)
					parts[i].position = Vector3(sin(i * 2.4 + _clock) * wide * 0.8, 0.3 + rise * tall, cos(i * 2.4) * wide * 0.7)
					parts[i].scale = Vector3.ONE * sin(rise * PI)
			"bill":
				for i in parts.size():
					var turn := _clock * 1.4 + TAU * i / parts.size()
					parts[i].position = Vector3(sin(turn) * (wide + 0.3), 0.9 + 0.12 * sin(_clock * 3.0 + i), cos(turn) * (wide + 0.3))
					parts[i].rotation = Vector3(-0.5, turn, 0.2 * sin(_clock * 4.0 + i))
	_freeze()


## 꽁꽁 언 동안 몸을 가두는 얼음덩이
func _freeze() -> void:
	var frozen: bool = actor is Enemy and (actor as Enemy).frozen > 0.0 and not (actor as Enemy).dead
	if frozen and _ice == null:
		var box := BoxMesh.new()
		box.size = Vector3(_wide() * 2.1 + 0.3, _tall() * 0.95, _wide() * 1.7 + 0.3)
		_ice = Shapes.instance(box, Shapes.material(Color(0.62, 0.9, 1.0, 0.42), true), Vector3(0, _tall() * 0.48, 0))
		for i in 6:
			var turn := TAU * i / 6.0
			_put(_ice, "ice", [5 + i % 3], Vector3(sin(turn) * (_wide() + 0.1), -_tall() * 0.48, cos(turn) * (_wide() + 0.05))).scale = Vector3.ONE * 1.3
		add_child(_ice)
		_ice.position += _toward()
	elif not frozen and _ice != null:
		_ice.queue_free()
		_ice = null
