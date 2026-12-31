class_name DotActor
extends MeshInstance3D
## 도형 인물 위에 겹쳐 보이는 도트 그림 한 장. 원래 도형은 그림자만 남긴다.

var actor: Actor
var body: Node3D
var _mat: ShaderMaterial
var _sheet: String = ""
## 한 번 쓴 그림은 이 인물이 사라질 때까지 붙들어 둔다. 놓으면 바뀔 때마다 디스크에서 다시 읽느라 멈춘다
var _held: Dictionary = {}
var _hidden: Array[MeshInstance3D] = []
var _last: Vector3
var _walk: float = 0.0
var _moving: float = 0.0
var _middle: float = 0.0
## 적의 공격 단계가 바뀐 뒤 흐른 시간
var _beat: float = 0.0
var _stage: int = -1
## 쓰러진 뒤 흐른 시간
var _down: float = 0.0


static func sheet_of(enemy: Enemy) -> String:
	# 해룡은 몸이 길어 그림 한 장이 아니라 입체로 그린다
	if enemy is Leviathan:
		return ""
	return sheet_for(enemy.kind, (enemy as Foe).data) if enemy is Foe else (enemy.kind if DotSheets.ALL.has(enemy.kind) else "")


## 새로 그린 그림(redraw)이 들어왔으면 그것을, 제 그림이 아직 없으면 비슷한 그림(stand_in)을 빌려 쓴다. 빌린 그림에는 자료의 tint가 덮인다
static func sheet_for(kind: String, data: Dictionary) -> String:
	if DotSheets.ALL.has(data.get("redraw", "")):
		return data["redraw"]
	var title: String = data.get("sheet", kind)
	if data.get("mid_boss", false) and DotSheets.ALL.has(title + "_mid"):
		title += "_mid"
	if not DotSheets.ALL.has(title):
		title = data.get("stand_in", title)
	return title if DotSheets.ALL.has(title) else ""


## 그 그림에 그 동작이 몇 장인가. 없으면 0
static func frames(sheet: String, action: String) -> int:
	return int(DotSheets.ALL[sheet]["rows"].get(action, [0, 0])[1])


## 서 있는 장면. 장수가 많으면 더 자주 바뀐다
static func idle_frame(sheet: String) -> int:
	var count := frames(sheet, "idle")
	return int(Time.get_ticks_msec() / (550.0 if count <= 2 else 1500.0 / count)) % count


## 걸은 거리로 정하는 달리기 장면
static func run_frame(sheet: String, walked: float) -> int:
	var count := frames(sheet, "run")
	return int(walked / 2.6 * count) % count


func setup(new_actor: Actor, new_body: Node3D, sheet: String) -> void:
	actor = new_actor
	body = new_body
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/look/dot_actor.gdshader")
	_mat.set_shader_parameter("nudge", 0.5 + actor.radius * 0.8)
	material_override = _mat
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	mesh = QuadMesh.new()
	top_level = true
	if actor is Hero:
		for other in (actor as Hero).sheets():
			_picture(other)
	use_sheet(sheet)
	_last = actor.global_position
	for node: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		# 리샤의 막기 표시처럼 바닥 재질을 쓰는 것은 남긴다. 적의 몸에 붙은 고리는 그림에 들어 있다
		if node.material_override is StandardMaterial3D or actor is Enemy:
			_hidden.append(node)
	actor.add_child(self)
	show_dots(true)


## 지금 보이는 그림 그대로의 사본. 쓰러지는 연출이 쓴다(원래 적은 곧 지워진다)
func shot() -> Dictionary:
	return {"sheet": _sheet, "pick": _mat.get_shader_parameter("pick"), "at": actor.global_position, "scale": body.scale, "middle": _middle}


static func ghost(info: Dictionary) -> DotActor:
	var out := DotActor.new()
	out._mat = ShaderMaterial.new()
	out._mat.shader = load("res://scripts/look/dot_actor.gdshader")
	out.material_override = out._mat
	out.cast_shadow = SHADOW_CASTING_SETTING_OFF
	out.mesh = QuadMesh.new()
	out.top_level = true
	out.use_sheet(info["sheet"])
	out._mat.set_shader_parameter("pick", info["pick"])
	out._mat.set_shader_parameter("nudge", 1.2)
	return out


func tune(title: String, value: Variant) -> void:
	_mat.set_shader_parameter(title, value)


## 움직이지 않는 인물 한 명
static func still(sheet: String) -> DotActor:
	var out := DotActor.new()
	out._mat = ShaderMaterial.new()
	out._mat.shader = load("res://scripts/look/dot_actor.gdshader")
	out.material_override = out._mat
	out.cast_shadow = SHADOW_CASTING_SETTING_OFF
	out.mesh = QuadMesh.new()
	out.top_level = true
	out.use_sheet(sheet)
	# 그림자만 만드는 몸
	var shade := Shapes.capsule(0.3, 1.5, Color.WHITE)
	shade.cast_shadow = SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.top_level = true
	out.add_child(shade)
	return out


func stand(at: Vector3, camera: Camera3D) -> void:
	_mat.set_shader_parameter("pick", Vector2(0, idle_frame(_sheet)))
	global_basis = camera.global_basis
	global_position = at + camera.global_basis.y * _middle
	(get_child(0) as Node3D).global_transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.75, 0))


## 규칙이 정한 자리와 방향에 세운다(정령, 함께하는 친구). size는 그림자의 크기
func place(at: Vector3, yaw: float, action: String, frame: int, camera: Camera3D, size: float = 0.6) -> void:
	var rows: Array = DotSheets.ALL[_sheet]["rows"][action]
	_mat.set_shader_parameter("pick", Vector2(posmod(roundi(yaw / (TAU / 8.0)), 8), int(rows[0]) + frame % int(rows[1])))
	global_basis = camera.global_basis
	global_position = at + camera.global_basis.y * _middle
	(get_child(0) as Node3D).global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at + Vector3(0, 0.75 * size, 0))


func _picture(sheet: String) -> Texture2D:
	if not _held.has(sheet):
		_held[sheet] = load("res://assets/dots/%s.png" % sheet)
	return _held[sheet]


func use_sheet(sheet: String) -> void:
	if sheet == _sheet:
		return
	_sheet = sheet
	var info: Dictionary = DotSheets.ALL[sheet]
	var texture := _picture(sheet)
	_mat.set_shader_parameter("sheet", texture)
	_mat.set_shader_parameter("cell", Vector2(info["cell"]) / texture.get_size())
	(mesh as QuadMesh).size = Vector2(info["cell"]) / float(info["per"])
	_middle = info["middle"]


func show_dots(value: bool) -> void:
	visible = value
	for node in _hidden:
		node.cast_shadow = SHADOW_CASTING_SETTING_SHADOWS_ONLY if value else SHADOW_CASTING_SETTING_ON


func refresh(delta: float, camera: Camera3D) -> void:
	visible = body.visible
	var step := actor.global_position - _last
	_last = actor.global_position
	step.y = 0.0
	# 그리는 속도가 갱신 속도보다 빠르면 움직이지 않은 화면이 끼므로 잠깐 이어서 걷는다
	_moving = 0.09 if step.length() > 0.002 else maxf(_moving - delta, 0.0)
	_walk += step.length()
	var action := _hero_action() if actor is Hero else _foe_action(delta)
	var rows: Array = DotSheets.ALL[_sheet]["rows"][action[0]]
	var frame := clampi(action[1], 0, int(rows[1]) - 1)
	var turn := posmod(roundi(body.global_rotation.y / (TAU / 8.0)), 8)
	_mat.set_shader_parameter("pick", Vector2(turn, int(rows[0]) + frame))
	var flashing := actor.flash > 0.0 and Actor.flash_enabled
	# 분신은 그 색이 옅게 덮인다
	if not flashing and actor is Foe and (actor as Foe).data.has("tint") and (not (actor as Foe).data.has("stand_in") or _sheet == (actor as Foe).data["stand_in"]):
		_mat.set_shader_parameter("flash", Color((actor as Foe).data["tint"], 0.45))
	else:
		_mat.set_shader_parameter("flash", Color(actor.flash_color, 0.75) if flashing else Color(0, 0, 0, 0))
	if actor is Enemy and (actor as Enemy).elite:
		var glow := EliteAura.tone(actor as Enemy)
		_mat.set_shader_parameter("rim", Color(glow.lightened(0.15 + 0.15 * sin(Time.get_ticks_msec() * 0.006)), 1.0))
		_mat.set_shader_parameter("rim_wide", maxf(DotSheets.ALL[_sheet]["per"] * 0.045, 1.0))
	global_basis = camera.global_basis * Basis.from_scale(body.scale)
	global_position = actor.global_position + Vector3(0, body.position.y, 0) + camera.global_basis.y * _middle * body.scale.y
	# 매운맛을 본 적은 그림이 비틀거린다
	if actor is Enemy and actor.statuses.has("hangover") and (actor as Enemy).stun <= 0.0:
		global_basis *= Basis(Vector3.BACK, Status.sway(actor) * 1.3)
	elif actor is Enemy and (actor as Enemy).stun > 0.0 and actor.statuses.has("hangover") and (actor as Enemy).frozen <= 0.0:
		global_basis *= Basis(Vector3.BACK, 0.5)
	_down = _down + delta if actor is Hero and (actor as Hero).dead else 0.0
	# 동료가 일으켜 주기를 기다리는 동안 누워 있다
	if actor is Hero and (actor as Hero).dead and frames(_sheet, "down") > 0:
		visible = true
	elif actor is Hero and (actor as Hero).dead and (actor as Hero).game.seats.size() > 1:
		visible = true
		global_basis = camera.global_basis * Basis(Vector3.BACK, PI * 0.5)
		global_position = actor.global_position + camera.global_basis.y * 0.35


func _loop(count: int, stride: float) -> int:
	return int(_walk / stride * count) % count


func _hero_action() -> Array:
	var fallen := frames(_sheet, "down")
	if (actor as Hero).dead and fallen > 0:
		return ["down", mini(int(_down / 0.16), fallen - 1)]
	var action := (actor as Hero).pose()
	if not action.is_empty():
		return action
	if _moving > 0.0:
		return ["run", run_frame(_sheet, _walk)]
	return ["idle", idle_frame(_sheet)]


func _foe_action(delta: float) -> Array:
	var enemy := actor as Enemy
	_beat = 0.0 if _stage != enemy.attack else _beat + delta
	_stage = enemy.attack
	match enemy.attack:
		Enemy.Attack.WINDUP:
			# 셋째 장(가장 크게 모은 자세)에서 맞을 때까지 버틴다
			return ["windup", int(_beat / 0.13)]
		Enemy.Attack.ACTIVE:
			return ["strike", int(_beat / 0.07)]
	if _moving > 0.0:
		return ["run", _loop(4, 1.7) if frames(_sheet, "run") <= 4 else run_frame(_sheet, _walk)]
	return ["idle", idle_frame(_sheet)]
