class_name Reinforce
extends Control
## '적 증원!' 싸우는 도중에 적이 더 나올 때 화면 위에 잠깐 스친다. 겉모습뿐이라 싸움에는 영향이 없다

const TIME := 1.5
## 연달아 나올 때 이보다 자주 알리지 않는다
const REST := 2.5
const TONE := Color(1.0, 0.42, 0.16)

static var _last: int = -100000

var game: Game
var clock: float = 0.0


static func call_out(owner_game: Game) -> void:
	if not FightBanner.wanted() or owner_game.hud == null or owner_game.hud.get_node_or_null("FightBanner") != null:
		return
	var now := Time.get_ticks_msec()
	if now - _last < REST * 1000.0:
		return
	_last = now
	var old := owner_game.hud.get_node_or_null("Reinforce")
	if old != null:
		owner_game.hud.remove_child(old)
		old.queue_free()
	var out := Reinforce.new()
	out.name = "Reinforce"
	out.game = owner_game
	out.set_anchors_preset(Control.PRESET_FULL_RECT)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	owner_game.hud.add_child(out)
	owner_game.sfx.play("reinforce")


func _process(delta: float) -> void:
	if not game.paused:
		clock += minf(delta, 0.05)
	if clock >= TIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var come := 1.0 - pow(1.0 - clampf(clock / 0.18, 0.0, 1.0), 3.0)
	var leave := clampf((clock - (TIME - 0.3)) / 0.3, 0.0, 1.0)
	var alpha := come * (1.0 - leave)
	var y := size.y * 0.2
	var middle := size.x * 0.5
	var reach := size.x * 0.17 * lerpf(0.5, 1.0, come)
	var tall := 25.0
	var dark := Color(0.12, 0.02, 0.01, 0.82 * alpha)
	for side: float in [-1.0, 1.0]:
		var near := middle + side * reach * 0.6
		var far := middle + side * reach
		draw_polygon(PackedVector2Array([Vector2(middle, y - tall), Vector2(near, y - tall), Vector2(far, y), Vector2(near, y + tall), Vector2(middle, y + tall)]), PackedColorArray([dark, dark, Color(dark, 0.3 * alpha), dark, dark]))
		draw_polyline(PackedVector2Array([Vector2(middle, y - tall), Vector2(near, y - tall), Vector2(far, y), Vector2(near, y + tall), Vector2(middle, y + tall)]), Color(TONE, alpha), 2.0, true)
		# 안쪽으로 몰려드는 화살촉 셋
		for i in 3:
			var glow := 0.35 + 0.65 * absf(sin(clock * 9.0 - i * 0.9))
			var x := far + side * (16.0 + i * 15.0 + 26.0 * (1.0 - come))
			draw_polyline(PackedVector2Array([Vector2(x + side * 8.0, y - 11.0), Vector2(x, y), Vector2(x + side * 8.0, y + 11.0)]), Color(TONE.lightened(0.2), alpha * glow), 4.0, true)
	var font := Chart.serif()
	var text := "적 증원!"
	var half := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x * 0.5
	var spot := Vector2(middle - half, y + 12.0)
	draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 9, Color(0.05, 0.0, 0.0, 0.9 * alpha))
	draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(Color(1.0, 0.9, 0.75) if fmod(clock, 0.3) > 0.12 or clock > 0.6 else TONE.lightened(0.5), alpha))
