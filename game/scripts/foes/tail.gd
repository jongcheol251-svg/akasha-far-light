class_name LeviathanTail
extends Leviathan
## 해룡의 꼬리. 머리와 다른 쪽에서 솟아 따로 싸우고 따로 부서진다. 자리를 잡고 움직이는 법은 머리와 같다


func build() -> void:
	super.build()
	_aim.visible = false


func label() -> String:
	return "꼬리"


func _look() -> void:
	# 머리가 남아 있으면 화면은 머리를 따른다
	if not game.enemies.any(func(e: Enemy) -> bool: return e is Leviathan and not e is LeviathanTail and not e.dead):
		super._look()


func _call_tails() -> void:
	pass


func _model() -> void:
	_jaw = Node3D.new()
	body.add_child(_jaw)
	# 갈라진 지느러미와 그 끝의 가시
	_part(_drum(0.62, 0.4, 1.3), SCALE.lightened(0.12), Vector3(0, 0, 0), body).rotation.x = PI * 0.5
	_part(_cube(Vector3(0.42, 0.42, 0.7)), HOT, Vector3(0, 0.28, 0.2), body, 2.4)
	for side: float in [-1.0, 1.0]:
		var fin := _part(_cube(Vector3(1.25, 0.16, 1.5)), FIN, Vector3(0.8 * side, 0.05, 0.95), body)
		fin.rotation_degrees = Vector3(0, 32 * side, 10 * side)
		var tip := _part(_cube(Vector3(0.6, 0.12, 1.1)), FIN.lightened(0.25), Vector3(1.55 * side, 0.12, 1.75), body)
		tip.rotation_degrees = Vector3(0, 44 * side, 14 * side)
		_part(_cube(Vector3(0.16, 0.2, 0.7)), Color(0.95, 0.9, 0.7), Vector3(0.35 * side, 0.1, 1.6), body).rotation_degrees.y = 12 * side
	for i in SEGMENTS:
		var link := Node3D.new()
		link.top_level = true
		add_child(link)
		var wide := lerpf(0.95, 0.42, float(i) / SEGMENTS)
		_part(_drum(wide, wide * 0.92, 1.25), DULL.lightened(0.09) if i % 2 == 0 else DULL.lightened(0.03), Vector3.ZERO, link)
		_part(_cube(Vector3(wide * 1.1, 1.05, 0.22)), BELLY.darkened(0.45), Vector3(0, 0, wide * 0.86), link)
		_part(_cube(Vector3(0.12, 0.8, 0.5)), FIN.darkened(0.35), Vector3(0, 0.1, -wide - 0.12), link).rotation_degrees.x = 18.0
		_links.append(link)
