class_name PlayerInput
extends RefCounted
## 입력 맵의 동작 이름만 다룬다. 눌림은 다음 물리 틱까지 모아 둔다.

const ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right",
	&"attack", &"guard", &"skill_q", &"skill_e", &"dash", &"interact", &"support", &"reroll"]

var held: Dictionary = {}
var pressed: Dictionary = {}
## 마우스가 가리키는 바닥의 자리. 바닥에 놓거나 그 자리로 옮겨 가는 기술이 쓴다
var cursor: Vector3 = Vector3.ZERO
## 마우스가 가리키는 것이 바닥이 아니라 탄이 나는 높이(AIM_HEIGHT)에 있을 때의 자리와 cursor의 차이
var lift: Vector3 = Vector3.ZERO
## 겨눈 자리. 방향을 정하거나 사람과 적을 고를 때 쓴다. 비스듬히 내려다보는 화면이라 바닥의 자리로 겨누면 탄이 마우스보다 위로 지나간다
var point: Vector3:
	get:
		return cursor + lift
## 시험용: Vector3를 넣으면 마우스 대신 사용
var cursor_override: Variant = null
## 연출이 나오는 동안 손을 떼고 있는 것으로 친다
var mute: bool = false
## 게임패드의 두 스틱. 매 틱 read_pad가 읽는다
var stick: Vector2 = Vector2.ZERO
var aim: Vector2 = Vector2.ZERO
const DEAD := 0.3
## 조준을 도와줄 거리와 각도(도): 오른쪽 스틱을 밀 때와 밀지 않을 때
const PAD_REACH := 11.0
const PAD_NARROW := 16.0
const PAD_WIDE := 60.0
## 바닥의 자리를 고를 때 오른쪽 스틱이 자리를 옮기는 빠르기
const PAD_GLIDE := 15.0


func handle(event: InputEvent) -> void:
	for action in ACTIONS:
		if not event.is_action(action):
			continue
		if event.is_action_pressed(action):
			# 방아쇠는 눌린 채로도 신호가 이어지므로 처음 한 번만 센다
			if event is InputEventJoypadMotion and held.has(action):
				continue
			held[action] = true
			pressed[action] = true
		elif event.is_action_released(action):
			held.erase(action)


func is_held(action: StringName) -> bool:
	return held.has(action) and not mute


func was_pressed(action: StringName) -> bool:
	return pressed.has(action) and not mute


## 누르고 있는 이동 방향(화면 기준, 길이 1 또는 0)
func move_dir() -> Vector3:
	if stick.length() > DEAD and not mute:
		return Vector3(stick.x, 0, stick.y).normalized()
	var x := int(is_held(&"move_right")) - int(is_held(&"move_left"))
	var z := int(is_held(&"move_down")) - int(is_held(&"move_up"))
	return Vector3(x, 0, z).normalized()


func read_pad() -> void:
	stick = Vector2.ZERO
	aim = Vector2.ZERO
	for id in Input.get_connected_joypads():
		var left := Vector2(Input.get_joy_axis(id, JOY_AXIS_LEFT_X), Input.get_joy_axis(id, JOY_AXIS_LEFT_Y))
		var right := Vector2(Input.get_joy_axis(id, JOY_AXIS_RIGHT_X), Input.get_joy_axis(id, JOY_AXIS_RIGHT_Y))
		stick = left if left.length() > stick.length() else stick
		aim = right if right.length() > aim.length() else aim


## 게임패드의 겨눈 자리. 오른쪽 스틱, 걷는 쪽, 보던 쪽 순으로 방향을 정하고 그쪽의 가까운 적에게 붙인다
func pad_cursor(from: Vector3, facing: Vector3, foes: Array[Enemy]) -> Vector3:
	var pushed := aim.length() > DEAD
	var dir := Vector3(aim.x, 0, aim.y).normalized() if pushed else (move_dir() if move_dir() != Vector3.ZERO else facing)
	var limit := cos(deg_to_rad(PAD_NARROW if pushed else PAD_WIDE))
	var best := INF
	var out := from + dir * (2.0 + 5.0 * aim.length() if pushed else 5.0)
	for enemy in foes:
		var away := Shapes.flat_distance(from, enemy.position)
		if not enemy.targetable or enemy.dead or away > PAD_REACH or away >= best or Shapes.flat_dir(from, enemy.position, dir).dot(dir) < limit:
			continue
		best = away
		out = Vector3(enemy.position.x, 0, enemy.position.z)
	return out


## 바닥의 자리를 고르는 동안: 겨누던 자리에서 시작해 오른쪽 스틱을 민 만큼 옮겨 간다. 손을 떼면 그 자리에 머문다
func glide(from: Vector3, reach: float, delta: float) -> Vector3:
	var at := cursor
	if aim.length() > DEAD:
		at += Vector3(aim.x, 0, aim.y) * PAD_GLIDE * delta
	var out := from + ((at - from) * Vector3(1, 0, 1)).limit_length(reach)
	return Vector3(out.x, 0, out.z)


func end_tick() -> void:
	pressed.clear()


## 일시정지를 풀 때 계속 누르고 있던 이동·공격·막기를 이어 간다
func sync_held() -> void:
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"attack", &"guard"]:
		if Input.is_action_pressed(action):
			held[action] = true


# --- 함께하기: 한 틱의 입력을 주고받는 모양(12바이트). 커서는 1cm, 겨눈 높이의 차이는 2cm 단위로 줄인다 ---

const PACKED := 12


func pack() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(PACKED)
	var down := 0
	var hit := 0
	for i in ACTIONS.size():
		down |= int(held.has(ACTIONS[i])) << i
		hit |= int(pressed.has(ACTIONS[i])) << i
	out.encode_u16(0, down)
	out.encode_u16(2, hit)
	out.encode_s8(4, roundi(clampf(stick.x, -1.0, 1.0) * 127.0))
	out.encode_s8(5, roundi(clampf(stick.y, -1.0, 1.0) * 127.0))
	out.encode_s16(6, clampi(roundi(cursor.x * 100.0), -32000, 32000))
	out.encode_s16(8, clampi(roundi(cursor.z * 100.0), -32000, 32000))
	out.encode_s8(10, clampi(roundi(lift.x * 50.0), -127, 127))
	out.encode_s8(11, clampi(roundi(lift.z * 50.0), -127, 127))
	return out


## 남이 보낸 입력. 길이가 다르면 받지 않는다
func unpack(data: PackedByteArray) -> bool:
	if data.size() != PACKED:
		return false
	held.clear()
	pressed.clear()
	for i in ACTIONS.size():
		if data.decode_u16(0) >> i & 1:
			held[ACTIONS[i]] = true
		if data.decode_u16(2) >> i & 1:
			pressed[ACTIONS[i]] = true
	stick = Vector2(data.decode_s8(4), data.decode_s8(5)) / 127.0
	cursor = Vector3(data.decode_s16(6) / 100.0, 0, data.decode_s16(8) / 100.0)
	lift = Vector3(data.decode_s8(10), 0, data.decode_s8(11)) / 50.0
	return true


func release_all() -> void:
	held.clear()
	pressed.clear()
