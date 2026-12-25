class_name Lesson
extends RefCounted
## 조작 배우기. 화면 왼쪽 위에 할 일을 하나씩 보여 주고, 해 보면 다음으로 넘어간다. 싸움을 멈추거나 막지 않는다.
## 배운 것은 저장의 seen에 남아 다시 나오지 않는다: lesson(기본 조작), lesson_모험가(기술 네 가지)

const DONE_TIME := 0.9
const READ_TIME := 8.0
## 저스트 가드와 반격은 한 번 성공할 때까지 기다린다. 못 해도 싸우는 시간이 이만큼 지나면 넘어간다
const CATCH_TIME := 30.0
const WIDTH := 326.0

## 보라색 공격을 준비하는 적 위에 '막을 수 없음'을 띄우는가. PURPLE_RUNS번째 탐사까지만
static var purple_help: bool = false
const PURPLE_RUNS := 5

var game: Game
var save: Save
var steps: Array[Dictionary] = []
var at: int = 0
var _done: float = 0.0
var _read: float = 0.0
var _count: int = 0
var _caught: int = -1
var _last: Vector3 = Vector3.INF
var _walked: float = 0.0


func _init(owner_game: Game, owner_save: Save) -> void:
	game = owner_game
	save = owner_save
	purple_help = int(save.data["stats"]["runs"]) < PURPLE_RUNS
	var seen: Dictionary = save.data["seen"]
	# 이 안내가 생기기 전부터 하던 사람은 이미 안다
	if int(save.data["stats"]["runs"]) > 0 and not seen.has("lesson"):
		seen["lesson"] = true
		seen["lesson_lisha"] = true
	var id := game.hero.id
	var tips := game.hero.guide()
	var first := not seen.has("lesson")
	if first:
		steps.append({"what": "move", "text": "%s %s %s %s로 움직이고, 마우스로 바라볼 곳을 정합니다."})
		steps.append({"what": "dash", "text": "SPACE  대쉬 (움직이는 쪽으로 피하며, 잠시 다치지 않습니다)"})
	if not seen.has("lesson_" + id):
		for i in 4:
			steps.append({"what": ["attack", "guard", "skill_q", "skill_e"][i], "text": tips[i]})
	if first:
		steps.append({"what": "read", "text": "보라색 공격은 막을 수 없습니다. 대쉬로 피하세요."})
	if not seen.has("lesson_" + id):
		if game.hero.counters():
			steps.append({"what": "catch", "text": "반격: 금빛 고리가 몸으로 조여 올 때 우클릭을 누르면, 공격을 흘리고 되받아칩니다. 한 번 해 보세요."})
		steps.append({"what": "catch" if id == "lisha" else "read", "text": Heroes.ALL[id]["timing"]})
	if first:
		steps.append({"what": "reward", "text": "F  보상 받기, 문 열기 (문에 적힌 보상을 보고 갈 곳을 고릅니다)"})


func is_over() -> bool:
	return at >= steps.size()


## 싸움이 끝나 있으면 보상 안내를 먼저 보여 준다
func current() -> Dictionary:
	if is_over():
		return {}
	if _done <= 0.0 and _calm():
		for step in steps.slice(at):
			if step["what"] == "reward":
				return step
	return steps[at]


func _calm() -> bool:
	return game.waves.is_cleared()


func tick(delta: float) -> void:
	if is_over() or game.hero.dead:
		return
	if _done > 0.0:
		_done -= delta
		if _done <= 0.0:
			_next()
		return
	var step := current()
	var input := game.input
	var here := game.hero.position
	var good := false
	match step["what"]:
		"move":
			_walked += Shapes.flat_distance(here, _last) if _last != Vector3.INF else 0.0
			_last = here
			good = _walked >= 4.0
		"attack", "dash":
			_count += int(input.was_pressed(StringName(step["what"])) or (step["what"] == "attack" and game.hero.state == Hero.State.ATTACK and game.hero.state_time <= delta))
			good = _count >= 2
		"guard":
			_read += delta if input.is_held(&"guard") else 0.0
			good = _read >= 0.35 or (game.hero.counters() and input.was_pressed(&"guard"))
		"skill_q", "skill_e":
			good = input.was_pressed(StringName(step["what"]))
		"catch":
			_read += delta if not _calm() else 0.0
			var now := int(game.stats.get("counters" if game.hero.counters() else "perfect", 0))
			good = (now > _caught and _caught >= 0) or _read >= CATCH_TIME
			_caught = now
		"read":
			_read += delta if not _calm() else 0.0
			good = _read >= READ_TIME
		"reward":
			good = input.was_pressed(&"interact") and game.focus_prop != null
	if good:
		# 먼저 해 본 것을 맨 앞으로 옮겨 놓고 넘긴다
		steps.erase(step)
		steps.insert(at, step)
		_done = DONE_TIME


func _next() -> void:
	_done = 0.0
	_read = 0.0
	_count = 0
	_caught = -1
	at += 1
	var seen: Dictionary = save.data["seen"]
	var left := steps.slice(at).map(func(s: Dictionary) -> String: return s["what"])
	if not left.any(func(w: String) -> bool: return w in ["attack", "guard", "skill_q", "skill_e"]):
		seen["lesson_" + game.hero.id] = true
	if left.is_empty():
		seen["lesson"] = true


func draw(hud: Hud) -> void:
	var step := current()
	if step.is_empty():
		return
	var text: String = step["text"]
	if step["what"] == "move":
		text = "왼쪽 스틱으로 움직이고, 오른쪽 스틱으로 바라볼 곳을 정합니다." if Keys.pad else text % ["move_up", "move_left", "move_down", "move_right"].map(func(a: String) -> String: return Keys.label(a))
	else:
		text = Keys.say(text)
	# 위 가운데의 보스 체력과 겹치지 않는 너비로 줄을 나눈다
	var lines: Array[String] = [""]
	var wide := 200.0
	for word in text.split(" "):
		var longer := lines[-1] + (" " if lines[-1] != "" else "") + word
		if hud.font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x > WIDTH and lines[-1] != "":
			lines.append(word)
		else:
			lines[-1] = longer
	for line in lines:
		wide = maxf(wide, hud.font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x)
	var good := _done > 0.0
	var tone := Color(0.5, 1.0, 0.65) if good else Color(1.0, 0.86, 0.45)
	hud.plate(Rect2(16, 100, wide + 32, 48 + lines.size() * 26), Color(0.05, 0.06, 0.11, 0.85), Color(tone, 0.8))
	hud._canvas.draw_string(hud.font, Vector2(32, 126), "잘하셨습니다" if good else "조작 안내  %d / %d" % [at + 1, steps.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tone)
	for i in lines.size():
		hud._canvas.draw_string(hud.font, Vector2(32, 152 + i * 26), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 19)
