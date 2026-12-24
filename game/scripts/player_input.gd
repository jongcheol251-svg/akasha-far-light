class_name PlayerInput
extends RefCounted
## 입력 맵의 동작 이름만 다룬다. 눌림은 다음 물리 틱까지 모아 둔다.

const ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right",
	&"attack", &"guard", &"skill_q", &"skill_e", &"dash", &"interact", &"support", &"reroll"]

var held: Dictionary = {}
var pressed: Dictionary = {}
## 바닥 커서 위치
var cursor: Vector3 = Vector3.ZERO
## 시험용: Vector3를 넣으면 마우스 대신 사용
var cursor_override: Variant = null


func handle(event: InputEvent) -> void:
	for action in ACTIONS:
		if not event.is_action(action):
			continue
		if event.is_action_pressed(action):
			held[action] = true
			pressed[action] = true
		elif event.is_action_released(action):
			held.erase(action)


func is_held(action: StringName) -> bool:
	return held.has(action)


func was_pressed(action: StringName) -> bool:
	return pressed.has(action)


## 누르고 있는 이동 방향(화면 기준, 길이 1 또는 0)
func move_dir() -> Vector3:
	var x := int(is_held(&"move_right")) - int(is_held(&"move_left"))
	var z := int(is_held(&"move_down")) - int(is_held(&"move_up"))
	return Vector3(x, 0, z).normalized()


func end_tick() -> void:
	pressed.clear()


## 일시정지를 풀 때 계속 누르고 있던 이동·공격·막기를 이어 간다
func sync_held() -> void:
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"attack", &"guard"]:
		if Input.is_action_pressed(action):
			held[action] = true


func release_all() -> void:
	held.clear()
	pressed.clear()
