class_name FallCard
extends RefCounted
## 쓰러졌을 때 전투 화면에 뜨는 것: 쓰러진 까닭과 그 몫(왼쪽), 다른 사람의 화면 보기(가운데)

const WIDE := 318.0
const LINE := 34.0
const MOST := 5
const HOT := Color(1.0, 0.5, 0.45)


## 왼쪽의 판: 마지막 공격과, 잃은 체력을 누가 얼마나 가져갔는지
static func reasons(hud: Hud, canvas: Control, harm: Harm) -> void:
	if harm.ended.is_empty():
		return
	var rows := harm.top(MOST)
	var high := 78.0 + rows.size() * LINE
	var at := Vector2(18, canvas.size.y * 0.5 - high * 0.5 - 20.0)
	hud.plate(Rect2(at, Vector2(WIDE, high)), Color(Chart.NIGHT, 0.86), Color(HOT, 0.45))
	canvas.draw_string(Chart.body(), at + Vector2(14, 22), "마지막 공격", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Chart.DIM)
	canvas.draw_string(Chart.strong(), at + Vector2(14, 44), Harm.words(harm.ended["cause"]), HORIZONTAL_ALIGNMENT_LEFT, WIDE - 28, 18, HOT.lightened(0.3))
	canvas.draw_string(Chart.body(), at + Vector2(14, 66), "잃은 체력의 몫", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Chart.DIM)
	var all := maxf(harm.ended["all"], 1.0)
	var y := at.y + 86.0
	for item: Array in rows:
		var share: float = item[2] / all
		var last: bool = item[0] == harm.ended["cause"][0] and item[1] == harm.ended["cause"][1]
		canvas.draw_string(Chart.strong(), Vector2(at.x + 14, y), Harm.words(item), HORIZONTAL_ALIGNMENT_LEFT, WIDE - 84, 14, Chart.TEXT if last else Chart.SOFT)
		canvas.draw_string(Chart.strong(), Vector2(at.x + WIDE - 64, y), percent(share), HORIZONTAL_ALIGNMENT_RIGHT, 50, 14, Chart.TEXT)
		canvas.draw_rect(Rect2(at.x + 14, y + 6, WIDE - 28, 5), Color(1, 1, 1, 0.08))
		canvas.draw_rect(Rect2(at.x + 14, y + 6, maxf((WIDE - 28) * share, 2.0), 5), HOT if last else Color(0.72, 0.6, 0.78))
		y += LINE


static func percent(share: float) -> String:
	return "%d%%" % roundi(share * 100.0) if share >= 0.01 else "1% 미만"


## 가운데: 내가 쓰러졌다는 말과 누구의 화면을 볼 수 있는지
static func watching(hud: Hud, canvas: Control, game: Game) -> void:
	var size := canvas.size
	# 남의 싸움을 보는 동안에는 가운데를 비우고 위로 올라간다
	var y := size.y * 0.24 if game.eyes == null else 112.0
	if game.eyes == null:
		hud._text(Vector2(size.x * 0.5, y), "쓰러졌습니다", 34, Chart.TITLE, Chart.serif())
		hud._text(Vector2(size.x * 0.5, y + 34), "동료가 곁에서 일으켜 주면 다시 싸울 수 있습니다.", 18, Chart.SOFT)
	else:
		hud._text(Vector2(size.x * 0.5, y), "동료가 나를 일으키고 있습니다" if game.me.raised > 0.0 else "%s 님의 화면" % name_of(game.eyes), 22, Portraits.color(game.eyes.hero.id).lightened(0.45), Chart.serif())
	var list := game.others()
	if list.is_empty():
		return
	var chips: Array = []
	var wide := -10.0
	for i in list.size():
		var text := ("" if Keys.pad else "%d  " % (i + 1)) + name_of(list[i]) + (" (쓰러짐)" if list[i].is_down() else "")
		var long := Chart.strong().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0
		chips.append([text, long, list[i]])
		wide += long + 10.0
	var x := size.x * 0.5 - wide * 0.5
	y += 52.0 if game.eyes == null else 12.0
	for chip: Array in chips:
		var who: Seat = chip[2]
		var tone := Portraits.color(who.hero.id)
		var on := who == game.eyes
		hud.plate(Rect2(x, y, chip[1], 28), Color(tone.darkened(0.55), 0.9) if on else Color(Chart.NIGHT, 0.82), Color(tone, 1.0 if on else 0.5))
		canvas.draw_string(Chart.strong(), Vector2(x + 12, y + 20), chip[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Chart.TEXT if on or not who.is_down() else Chart.DIM)
		x += chip[1] + 10.0
	var keys := "LB와 RB" if Keys.pad else "숫자 키"
	hud._text(Vector2(size.x * 0.5, y + 48), "%s로 다른 사람의 화면을 볼 수 있습니다." % keys if game.eyes == null else ("LB와 RB로 화면을 바꿉니다." if Keys.pad else "같은 번호를 다시 누르면 내 자리로 돌아옵니다."), 14, Chart.SOFT)


static func name_of(who: Seat) -> String:
	return who.name if who.name != "" else String(Texts.NAMES[who.hero.id])
