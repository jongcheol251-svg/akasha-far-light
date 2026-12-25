class_name RunHud
extends RefCounted
## 한 판 동안 전투 화면에 덧그리는 정보. 상태는 읽기만 한다.


static func draw(hud: Hud, run: RunDirector, size: Vector2) -> void:
	var state := run.state
	run.draw_props(hud)
	hud._text(Vector2(size.x * 0.5, 30), "%s  %d번 구역" % [Regions.ALL[state.region]["name"], state.number], 20, Color(0.85, 0.88, 0.95))
	for coin in run.coins:
		var fade: float = coin["left"] / RunDirector.COIN_TIME
		hud._text(hud._screen_pos(coin["pos"] + Vector3(0, 1.2 + (1.0 - fade) * 0.8, 0)), "+%d" % coin["amount"], 17, Color(1.0, 0.85, 0.4, minf(fade * 2.0, 1.0)))
	var lines: Array[String] = ["크레딧 %d" % state.credits]
	if state.debt > 0:
		var pledge := run.collateral()
		lines.append("%s 보스 뒤 갚을 외상 %d" % [Regions.ALL[state.debt_due]["name"], state.debt])
		if state.credits < state.debt and not pledge.is_empty():
			lines.append("담보: %s" % pledge["data"]["name"])
	for pact in state.mods.of_source("pact"):
		# 아래에서 위로 쌓이므로 대가를 먼저 넣는다
		lines.append("대가: %s" % Pacts.cost_of(pact["id"])["name"])
		lines.append("계약: %s" % Pacts.gain_of(pact["id"])["name"])
	if state.revives > 0:
		lines.append("긴급 소생 %d" % state.revives)
	if state.dice > 0:
		lines.append("다시 뽑기 %d" % state.dice)
	var limit := state.mods.stat("time_limit", 0.0)
	if limit > 0.0:
		var left := int(ceilf(maxf(limit - state.region_time, 0.0)))
		@warning_ignore("integer_division")
		lines.append("남은 시간 %d:%02d" % [left / 60, left % 60])
	var wide := 0.0
	for text in lines:
		wide = maxf(wide, hud.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x)
	hud.plate(Rect2(size.x - wide - 44, size.y - 22 - lines.size() * 25, wide + 28, lines.size() * 25 + 10))
	for i in lines.size():
		hud._canvas.draw_string(hud.font, Vector2(size.x - 30 - hud.font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, size.y - 24 - i * 25), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.85, 0.45))
	if run.can_call():
		var at := Vector2(size.x * 0.5 + 220, size.y - 106)
		hud.plate(Rect2(at - Vector2(14, 10), Vector2(94, 104)))
		hud.draw_slot(at, "common", {"key": "R", "name": "지원 요청", "icon": "call", "left": 0.0, "full": 1.0, "off": state.call < 1.0, "bright": state.call >= 4.0})
		for i in 4:
			hud._bar(Rect2(at + Vector2(1 + i * 16.5, -5), Vector2(14, 6)), state.call - i, Color(1.0, 0.85, 0.3))
	var row := 0
	for enemy: Enemy in run.game.enemies:
		if enemy.targetable:
			hud.edge_arrow(enemy.position, size, Color(1.0, 0.25, 0.25) if enemy.is_boss else Color(1.0, 0.6, 0.25), 18.0 if enemy.is_boss else 9.0)
		if not enemy.is_boss:
			continue
		var boss := enemy as Boss
		var rect := Rect2(size.x * 0.5 - 260, 44 + row * 34, 520, 18)
		hud._bar(rect, boss.hp / boss.max_hp, Color(0.45, 0.45, 0.5) if boss.is_warded() else Color(0.9, 0.25, 0.25))
		var title: String = boss.data["name"] + ("  ×%d" % (boss.bars.size() - boss.bar) if boss.bars.size() - boss.bar > 1 else "")
		hud._text(rect.get_center() + Vector2(0, 6), title + ("  (불러낸 적을 먼저 쓰러뜨리세요)" if boss.is_warded() else ""), 15)
		row += 1
	if not run.chest.is_empty():
		hud._text(Vector2(size.x * 0.5, 130), "보급 상자가 닫히기까지 %.1f초" % run.chest["left"], 26, Color(1.0, 0.85, 0.3))
	if run.notice_time > 0.0:
		var parts := run.notice.split("\n")
		for i in parts.size():
			hud._text(Vector2(size.x * 0.5, size.y * 0.3 + i * 34), parts[i], 26, Color(1.0, 0.92, 0.6))
