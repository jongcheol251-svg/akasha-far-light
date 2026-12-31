class_name SwordFall
extends Node3D
## 하늘에서 검들이 떨어져 한 자리의 주변에 둘러 박힌다. 겉모습만 그리고 규칙은 건드리지 않는다

const DROP := 0.17
const HIGH := 6.5
const GAP := 0.045
const STAY := 0.55
const FADE := 0.16

var _blades: Array[Node3D] = []
var _spots: Array[Vector3] = []
var _hit: Array[bool] = []
var _age: float = 0.0
var _fb: Feedback
var _tone: Color


static func rain(fb: Feedback, at: Vector3, radius: float, count: int, tone: Color) -> void:
	var clear := Veil.of(fb.by, fb.game)
	if not Voxel.ready() or clear <= 0.0:
		return
	var out := SwordFall.new()
	out._fb = fb
	out._tone = tone
	out.position = Vector3(at.x, 0, at.z)
	var turn := fb.spin()
	for i in count:
		var way := Vector3.BACK.rotated(Vector3.UP, turn + TAU * i / count)
		var blade := Voxel.solid("blade", [tone])
		blade.scale = Vector3.ONE * 1.25
		# 끝이 아래로 가고 자루는 바깥으로 조금 눕는다
		blade.rotation = Vector3(PI * 0.5 - 0.22, Shapes.yaw(-way), 0)
		blade.visible = false
		Veil.put(blade, clear)
		out.add_child(blade)
		out._blades.append(blade)
		out._spots.append(way * radius * (0.72 if i % 2 == 0 else 0.95))
		out._hit.append(false)
	fb.add_child(out)


func _process(delta: float) -> void:
	_age += delta
	var last := 0.0
	for i in _blades.size():
		var blade := _blades[i]
		var age := _age - i * GAP
		last = maxf(last, i * GAP + DROP + STAY + FADE)
		if age < 0.0:
			continue
		blade.visible = true
		var ratio := clampf(age / DROP, 0.0, 1.0)
		blade.position = _spots[i] + _spots[i].normalized() * (1.0 - ratio) * 1.4 + Vector3(0, 0.62 + HIGH * (1.0 - ratio), 0)
		if ratio >= 1.0 and not _hit[i]:
			_hit[i] = true
			_fb.spark(global_position + _spots[i] + Vector3(0, 0.25, 0), _tone)
			_fb.voxel("chips", [], _tone, global_position + _spots[i], i * 1.7, 0.4)
		var gone := age - DROP - STAY
		if gone > 0.0:
			blade.scale = Vector3.ONE * 1.25 * maxf(1.0 - gone / FADE, 0.01)
	if _age > last:
		queue_free()
