class_name Rival
extends Node3D
## 갈림길의 시험에서 겨루는 동료. 고르지 않은 유물의 주인이 방에 나타나, 그 유물의 힘으로 모험가가 선 자리를 노린다.
## 때릴 수 없고 길을 막지도 않는다. 적을 모두 쓰러뜨리면 물러나며 자기 유물을 건넨다(run_director.gd).
## 싸우는 모험가 가운데 그 사람이 있으면 진짜가 아니라 환영이 나온다

const REACH := 5.2
const SIDES: Array[Vector3] = [Vector3(1, 0, -0.35), Vector3(-1, 0, 0.3), Vector3(0.9, 0, 0.4), Vector3(-1, 0, -0.35)]
const SPEED := 7.0
const TALK := 3.4
## 나타날 때, 한 번도 맞지 않았을 때, 한 번이라도 맞았을 때. 말투는 studio/design/voices.md
const LINES := {
	"louis": ["제 번개, 피할 수 있는지 봐요!", "하나도 안 맞았네요! 자, 가져가요.", "이 정도면 충분해요! 자, 받아요."],
	"rubelia": ["파도를 보낼게요. 발밑을 잘 보세요.", "물결 사이로 잘도 지나갔네요. 받아 주세요.", "잘 버텼어요. 이건 드릴게요."],
	"lisha": ["제가 상대할게요. 봐주지 않아요!", "와, 하나도 못 맞혔어요. 이거 가져가요!", "끝까지 잘 버텼어요. 자, 받아요!"],
	"florain": ["내 걸 안 골랐다 이거지? 피해 봐.", "흥, 제법이네. 가져가.", "맞긴 했어도 버텼네. 자, 가져가."],
	"sirius": ["실력을 확인하겠습니다 휴먼.", "손실이 없군요. 훌륭합니다. 받으십시오.", "합격입니다 휴먼. 받으십시오."],
	"baekha": ["가볍게 겨뤄 보시지요.", "한 번도 닿지 않았군요. 훌륭합니다.", "좋은 승부였습니다. 이건 드리지요."],
	"bryn": ["조금 어지러우실 겁니다. 발밑을 조심하세요.", "한 방울도 안 닿았군요. 가져가시지요.", "잘 견디셨습니다. 원하시면 가져가세요."],
	"robin": ["간다. 발밑 조심해.", "깔끔하네. 가져가.", "버텼으면 됐어. 가져가."],
	"cheshire": ["한 판 할래? 발밑에 깔린 카드 조심하고.", "하나도 안 밟았네. 졌다, 가져가.", "좀 밟긴 했는데, 재밌었으니까 줄게."],
	"iskazena": ["저를 안 골랐네요. …괜찮아요. 붙잡아 볼게요~♡", "한 번도 안 잡혔네요. 조금 서운해요. 가져가요.", "잡았는데도 끝까지 버텼네요~♡ 자, 받아요."],
}

var game: Game
var line: String = ""
var who: String = ""
var phantom: bool = false
## 자리 번호 → 이 사람의 공격에 맞은 횟수
var hits: Dictionary = {}
var words: String = ""
var talk: float = 0.0
var leaving: bool = false
var _wait: float = 0.0
var _count: int = 0
var _goal: Vector3 = Vector3.ZERO
var _face: float = 0.0
var _walk: float = 0.0
var _cast: float = 0.0
var _dot: DotActor
var _plain: MeshInstance3D


func setup(owner_game: Game, line_id: String) -> void:
	game = owner_game
	line = line_id
	who = Relics.LINES[line].get("who", "lisha")
	phantom = game.seats.any(func(s: Seat) -> bool: return s.hero.id == who)
	_wait = RunRules.TRIAL_GAP
	position = _spot(0)
	_goal = position
	_plain = Shapes.capsule(0.4, 1.6, Portraits.color(who), Vector3(0, 0.8, 0))
	add_child(_plain)
	speak(0)
	# 시작을 알리는 띠가 걷힌 뒤에 말한다
	talk += 1.4
	RelicFx.area(game.feedback, line, position, 1.6)


func title() -> String:
	return Texts.NAMES[who] + ("의 환영" if phantom else "")


func speak(index: int) -> void:
	words = LINES[who][index] if LINES.has(who) else ""
	talk = TALK


## 모험가의 둘레를 돌며 선다. 바닥이 있는 쪽을 고른다
func _spot(turn: int) -> Vector3:
	var best := position
	var worst := INF
	for i in SIDES.size():
		var want: Vector3 = game.me.hero.position if game.net == null and game.seats.size() == 1 else game.seats[turn % game.seats.size()].hero.position
		want += SIDES[(turn + i) % SIDES.size()] * REACH
		var stand := Arena.clamp_point(want, 0.8)
		var off := want.distance_to(stand)
		if off < worst - 0.3:
			worst = off
			best = stand
	return best


## 싸우는 동안. 고르지 않은 유물의 힘으로 한 사람마다 한 자리씩 노린다
func tick(delta: float) -> void:
	position = position.move_toward(_goal, SPEED * delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait += RunRules.TRIAL_GAP
	_count += 1
	_cast = 0.5
	game.each(func() -> void:
		var at := game.hero.position
		_face = Shapes.yaw(at - position) if Shapes.flat_distance(at, position) > 0.1 else _face
		RelicFx.dart(game.feedback, line, position + Vector3(0, 1.0, 0), at + Vector3(0, 0.3, 0))
		game.add_zone(at, {"radius": 1.8, "damage": RunRules.TRIAL_DAMAGE, "delay": 1.0, "lisha": true, "color": RelicFx.tone(line), "line": line, "struck": _struck}))
	_goal = _spot(_count)


func _struck() -> void:
	hits[game.seat.index] = int(hits.get(game.seat.index, 0)) + 1


func clean(seat: Seat) -> bool:
	return int(hits.get(seat.index, 0)) == 0


## 겨루기가 끝났다. 가장 잘 피한 사람에게 맞춰 말한다
func finish() -> void:
	leaving = true
	speak(1 if clean(game.me) else 2)


func _process(delta: float) -> void:
	talk = maxf(talk - delta, 0.0)
	_cast = maxf(_cast - delta, 0.0)
	var dots := game.stage != null and game.stage.active
	_plain.visible = not dots
	if dots and _dot == null:
		_dot = DotActor.still("lisha" if who == "lisha" else "hero_" + who)
		add_child(_dot)
	if _dot == null:
		return
	_dot.visible = dots
	if not dots:
		return
	_dot.transparency = 0.45 if phantom else 0.0
	var moving := not leaving and position.distance_to(_goal) > 0.05 and _cast <= 0.0
	if moving:
		_face = Shapes.yaw(_goal - position)
		_walk += delta * SPEED
	_dot.place(position, _face, "run" if moving else "idle", int(_walk / 2.6 * 6.0) if moving else int(Time.get_ticks_msec() / 550.0), game.camera_rig.camera, 1.0)


## 이름과 말. 적과 헷갈리지 않게 그 사람의 색으로 쓴다
func draw(hud: Hud) -> void:
	var at := hud._screen_pos(position + Vector3(0, 2.3, 0))
	var tone := RelicFx.tone(line)
	if not game.camera_rig.is_on_screen(position):
		hud.edge_arrow(position, hud._canvas.size, tone, 11.0)
	hud._text(at, title(), 17, tone.lightened(0.3))
	if talk <= 0.0 or talk > TALK or words == "":
		return
	var wide := hud.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var box := Rect2(at.x - wide * 0.5 - 12, at.y - 48, wide + 24, 28)
	box.position.x = clampf(box.position.x, 8.0, hud._canvas.size.x - box.size.x - 8.0)
	hud.plate(box, Color(0.04, 0.05, 0.12, 0.88), Color(tone, 0.9))
	hud._text(Vector2(box.get_center().x, box.position.y + 20), words, 17, Color.WHITE)
