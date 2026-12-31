class_name RunHud
extends RefCounted
## 한 판 동안 전투 화면에 덧그리는 정보. 상태는 읽기만 한다.


static func draw(hud: Hud, run: RunDirector, size: Vector2) -> void:
	var state := run.state
	_draw_route(hud, state)
	for coin in run.coins:
		var fade: float = coin["left"] / RunDirector.COIN_TIME
		hud._text(hud._screen_pos(coin["pos"] + Vector3(0, 1.2 + (1.0 - fade) * 0.8, 0)), "+%d" % coin["amount"], 17, Color(1.0, 0.85, 0.4, minf(fade * 2.0, 1.0)))
	var lines: Array[String] = []
	if state.debt > 0:
		var pledge := run.collateral()
		lines.append("외상 %d 크레딧" % state.debt)
		lines.append("%s의 보스를 쓰러뜨리면 갚습니다" % run.due_name(state.debt_due))
		if state.credits < state.debt and not pledge.is_empty():
			lines.append("모자라면 잃을 유물: %s" % pledge["data"]["name"])
	for pact in state.mods.of_source("pact"):
		lines.append("계약: %s" % Pacts.gain_of(pact["id"])["name"])
		lines.append("대가: %s" % Pacts.cost_of(pact["id"])["name"])
	if state.revives > 0:
		lines.append("긴급 소생 %d번: 쓰러지면 다시 일어섭니다" % state.revives)
	if state.dice > 0:
		lines.append("다시 뽑기 %d" % state.dice)
	var limit := run.game.world_stat("time_limit", 0.0)
	if limit > 0.0:
		var left := int(ceilf(maxf(limit - state.region_time, 0.0)))
		@warning_ignore("integer_division")
		lines.append("남은 시간 %d:%02d" % [left / 60, left % 60])
	# 오른쪽 위: 크레딧과 그 아래의 작은 줄들
	var corner := size.x - 28.0
	var much := hud._text(Vector2(corner, 42), str(state.credits), 23, Chart.TITLE, Chart.strong(), 1)
	Chart.star(hud._canvas, Vector2(corner - much - 17, 34), 10.0)
	hud._text(Vector2(corner - much - 34, 41), "크레딧", 15, Chart.SOFT, null, 1)
	var wide := 170.0
	for i in lines.size():
		wide = maxf(wide, hud._text(Vector2(corner, 68 + i * 23), lines[i], 16, Chart.TITLE, null, 1))
	var end := _draw_curses(hud, state, Vector2(corner, 80 + lines.size() * 23))
	# 문과 물건의 이름표는 네 귀퉁이의 글을 피해 그린다
	run.busy = [Rect2(corner - maxf(wide, 260.0 if end > 81.0 + lines.size() * 23 else 0.0) - 8, 0, 400, end), Rect2(0, 0, 360, 92)]
	run.draw_props(hud)
	# 지원 요청 유물이 없어도 칸은 보여 준다. 나중에 채울 자리가 있다는 것을 처음부터 알 수 있게
	var ready := run.can_call()
	var at := Vector2(size.x * 0.5 + 232, size.y - 112)
	hud.draw_slot(at, "common", {"key": "R", "name": "지원 요청" if ready else "빈 칸", "icon": "call", "left": 0.0, "full": 1.0, "off": state.call < 1.0 or not ready, "empty": not ready, "bright": ready and state.call >= 4.0})
	if ready:
		for i in 4:
			hud._bar(Rect2(at + Vector2(1 + i * 16.5, -13), Vector2(14, 5)), state.call - i, Color(1.0, 0.85, 0.3))
	var row := 0
	var tails := 0
	for enemy: Enemy in run.game.enemies:
		if enemy.targetable:
			hud.edge_arrow(enemy.position, size, Color(1.0, 0.25, 0.25) if enemy.is_boss else Color(1.0, 0.6, 0.25), 18.0 if enemy.is_boss else 9.0)
		if enemy is MidBoss or enemy is PackMate and not enemy.is_boss:
			_draw_mid(hud, enemy as Foe, size, row)
			row += 1
			continue
		if not enemy.is_boss:
			continue
		var boss := enemy as Boss
		# 두 임원은 체력을 함께 쓰므로 막대도 하나다
		if boss is VampMate and not boss.data.get("lead", false):
			continue
		if boss is Source and (boss as Source).absent():
			hud._text(Vector2(size.x * 0.5, 40), boss.bars[boss.bar]["name"], 19, Chart.TITLE, Chart.serif())
			row += 1
			continue
		if boss is Shard:
			# 셋의 막대는 나란히 놓는다. 쓰러진 자리는 비워 둔다
			var place: int = (Bosses.ALL["light_source"]["bars"][2]["trio"] as Array).find(boss.kind)
			var third := Rect2(size.x * 0.5 - 396 + 268 * place, 62, 256, 9)
			hud._bar(third, boss.hp / boss.max_hp, Color(0.95, 0.72, 0.35))
			hud._canvas.draw_rect(third.grow(2.0), Color(Chart.GOLD, 0.7), false, 1.0)
			hud._text(third.position + Vector2(128, 26), boss.data["name"], 14, Chart.TITLE)
			continue
		if boss is LeviathanTail and row > 0:
			# 꼬리는 머리의 막대 아래에 반씩 나란히
			var part := Rect2(size.x * 0.5 - 260 + 268 * (tails % 2), 88 + (row - 1) * 50, 252, 7)
			hud._bar(part, boss.hp / boss.max_hp, Color(0.95, 0.55, 0.3))
			hud._canvas.draw_rect(part.grow(2.0), Color(Chart.GOLD, 0.7), false, 1.0)
			hud._text(part.position + Vector2(126, -7), "꼬리", 14, Chart.TITLE)
			tails += 1
			continue
		var rect := Rect2(size.x * 0.5 - 260, 50 + row * 50, 520, 11)
		hud._bar(rect, boss.hp / boss.max_hp, Color(0.45, 0.45, 0.55) if boss.is_warded() else Color(1.0, 0.8, 0.35) if boss.bars[boss.bar].has("drain") else Color(0.9, 0.24, 0.32))
		if boss.barrier > 0.0:
			# 보호막은 막대 위에 하늘빛으로 덧씌운다
			hud._canvas.draw_rect(Rect2(rect.position - Vector2(0, 1), Vector2(rect.size.x * clampf(boss.barrier / (boss.max_hp * float(boss.bars[boss.bar].get("shield", 1.0))), 0.0, 1.0), rect.size.y + 2)), Color(0.55, 0.92, 1.0, 0.75))
		hud._canvas.draw_rect(rect.grow(3.0), Color(Chart.GOLD, 0.85), false, 1.2)
		for x: float in [rect.position.x - 3, rect.end.x + 3]:
			Chart.star(hud._canvas, Vector2(x, rect.get_center().y), 9.0)
		# 남은 막대가 더 있다는 것은 미리 알려 주지 않는다
		var title: String = boss.bars[boss.bar].get("name", boss.data["name"])
		hud._text(rect.position + Vector2(260, -11), title + ("  (%s)" % boss.data.get("ward_note", "불러낸 적을 먼저 쓰러뜨리세요") if boss.is_warded() else ""), 19, Chart.TITLE, Chart.serif())
		_draw_states(hud, boss, rect)
		row += 1
	for pop in run.pops:
		_draw_hot(hud, pop)
	if not run.blaze.is_empty():
		_draw_blaze(hud, run.blaze, size)
	if run.rival != null:
		run.rival.draw(hud)
	if state.room.get("kind", "") == "sealed" and run.chest.is_empty() and run.game.phase == Game.Phase.FIGHT:
		_draw_sealed(hud, run, size)
	if not run.chest.is_empty():
		hud._text(Vector2(size.x * 0.5, 130), "보급 상자가 닫히기까지 %.1f초" % run.chest["left"], 26, Color(1.0, 0.85, 0.3))
		hud._text(Vector2(size.x * 0.5, 154), "안에 든 것: %s%s" % [Rewards.title(run.chest["prize"]), "   +덤 %d 크레딧" % RunRules.CHEST_EXTRA["amount"] if run.chest["left"] >= run.chest["full"] * RunRules.CHEST_QUICK else ""], 16, Chart.SOFT)


## 중간 보스의 이름과 체력. 큰 공격이 나오는 때가 눈금으로 보인다
static func _draw_mid(hud: Hud, foe: Foe, size: Vector2, row: int) -> void:
	var rect := Rect2(size.x * 0.5 - 200, 50 + row * 50, 400, 9)
	hud._bar(rect, foe.hp / foe.max_hp, Color(0.6, 0.5, 0.5) if foe is MidBoss and (foe as MidBoss).due >= 0 else Color(0.95, 0.5, 0.25))
	hud._canvas.draw_rect(rect.grow(2.5), Color(Chart.GOLD, 0.7), false, 1.2)
	for at: float in MidBoss.GATES if foe is MidBoss else [0.5]:
		var x := rect.position.x + rect.size.x * at
		hud._canvas.draw_line(Vector2(x, rect.position.y - 4), Vector2(x, rect.end.y + 4), Color(Chart.GOLD, 0.95), 2.0)
	hud._text(rect.position + Vector2(200, -10), foe.data["name"], 18, Chart.TITLE, Chart.serif())


## 봉쇄 구역의 조건과 보상. 싸우는 내내 화면 위에 떠 있고, 피해를 받으면 놓쳤다고 바뀐다
static func _draw_sealed(hud: Hud, run: RunDirector, size: Vector2) -> void:
	var middle := size.x * 0.5
	var prize := Rewards.title(run.state.room["reward"])
	if run.hurt_here:
		hud._text(Vector2(middle, 62), "피해를 받아 보상을 놓쳤습니다", 23, Color(0.78, 0.74, 0.76))
	else:
		hud._text(Vector2(middle, 62), "피해를 받지 않고 이기면 더 좋은 보상을 얻습니다", 23, Color(1.0, 0.85, 0.3))
		hud._text(Vector2(middle, 86), "얻을 보상: " + prize, 17, Chart.TITLE)
	var people := run.people()
	if people.size() > 1:
		var safe: Array = people.filter(func(who: Seat) -> bool: return not who.kit.hurt_here).map(func(who: Seat) -> String: return who.name)
		hud._text(Vector2(middle, 86 if run.hurt_here else 109), "보상을 얻을 수 있는 사람: %s" % (", ".join(safe) if not safe.is_empty() else "없음"), 16, Chart.SOFT)


## 이번 탐사의 가장 큰 한 방: 불붙은 숫자
static func _draw_hot(hud: Hud, pop: Dictionary) -> void:
	var life := RunDirector.CRIT_POP * 1.9
	var spent: float = 1.0 - pop["left"] / life
	var ink := minf((1.0 - spent) * 4.0, 1.0)
	var spot := hud._screen_pos((pop["at"] as Vector3) + Vector3(0, spent * 0.7, 0))
	var text := ResultScreen.comma(pop["dealt"])
	var high := roundi(lerpf(58.0, 42.0, minf(spent * 7.0, 1.0)))
	var wide := Chart.strong().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
	flames(hud._canvas, Rect2(spot.x - wide * 0.5 - 8, spot.y - high * 0.9, wide + 16, high), ink)
	hud._text(spot, text, high, Color(1.0, 0.95, 0.7, ink), Chart.strong())
	hud._text(spot + Vector2(0, 21), "이번 탐사의 최고 한 방", 15, Color(1.0, 0.72, 0.4, ink))


## 5초 동안의 피해와 이은 타격의 새 기록. 싸움을 가리지 않게 오른쪽 가장자리에 뜬다
static func _draw_blaze(hud: Hud, blaze: Dictionary, size: Vector2) -> void:
	var spent: float = 1.0 - blaze["left"] / RunDirector.BLAZE
	var ink := minf((1.0 - spent) * 4.0, 1.0)
	var text := ResultScreen.comma(blaze["value"]) + ("번" if blaze["kind"] == "chain" else "")
	var at := Vector2(size.x - 34 + 60.0 * pow(1.0 - minf(spent * 8.0, 1.0), 2.0), size.y * 0.46)
	var wide := Chart.strong().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	flames(hud._canvas, Rect2(at.x - wide - 8, at.y - 34, wide + 16, 36), ink)
	hud._text(at, text, 38, Color(1.0, 0.95, 0.7, ink), Chart.strong(), 1)
	hud._text(at + Vector2(0, -42), Peak.NAMES[blaze["kind"]] + "  새 기록", 16, Color(1.0, 0.72, 0.4, ink), null, 1)


## 네모난 불티로 된 불꽃. 모양은 시계로만 정하므로 게임의 난수를 쓰지 않는다
static func flames(canvas: CanvasItem, area: Rect2, ink: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	var count := int(area.size.x / 5.0)
	for i in count:
		var seed_value := float(absi(hash(i * 13)) % 97) / 97.0
		for k in 4:
			var rise := fposmod(now * (1.3 + seed_value * 0.9) + k * 0.25 + seed_value, 1.0)
			var tall := area.size.y * (0.9 + 0.7 * seed_value) * (1.0 - absf(float(i) / count - 0.5) * 0.7)
			var side := (1.0 - rise) * 7.0 + 2.0
			var spot := Vector2(area.position.x + area.size.x * i / count + sin(now * 7.0 + i) * 3.0 * rise, area.end.y - rise * tall)
			var tone := Color(1.0, 0.85, 0.35).lerp(Color(0.95, 0.25, 0.1), rise)
			canvas.draw_rect(Rect2(spot - Vector2.ONE * side * 0.5, Vector2.ONE * side), Color(tone, ink * (1.0 - rise) * 0.62))


## 보스가 걸린 상태 이상과 모험가의 표식. 체력 막대 바로 아래에 빛깔 있는 표로 나란히 놓고, 남은 시간은 밑줄로 보인다
static func _draw_states(hud: Hud, boss: Enemy, bar: Rect2) -> void:
	var items := states_of(boss, hud.game.hero)
	if items.is_empty():
		return
	const SIZE := 14
	var wide := -6.0
	for item: Dictionary in items:
		item["wide"] = hud.font.get_string_size(item["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x + 20.0
		wide += item["wide"] + 6.0
	var at := Vector2(bar.get_center().x - wide * 0.5, bar.end.y + 5)
	for item: Dictionary in items:
		var rect := Rect2(at, Vector2(item["wide"], 18))
		var tone: Color = item["color"]
		hud.plate(rect, Color(tone.darkened(0.78), 0.9), Color(tone, 0.85))
		hud._text(rect.position + Vector2(10, 14), item["text"], SIZE, tone.lightened(0.45), null, -1)
		if item["left"] > 0.0:
			hud._canvas.draw_rect(Rect2(rect.position + Vector2(0, 16), Vector2(rect.size.x * item["left"], 2)), tone.lightened(0.2))
		at.x += item["wide"] + 6.0


## [{text, color, left(남은 시간의 비율. 0이면 밑줄 없음)}]
static func states_of(enemy: Enemy, hero: Hero) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in enemy.statuses:
		var item: Dictionary = enemy.statuses[id]
		var count: int = item["stacks"]
		out.append({"text": Status.DEFS[id]["name"] + (" %d" % count if count > 1 else ""), "color": StatusLook.TONES.get(id, Color(0.8, 0.7, 1.0)), "left": clampf(float(item["time"]) / float(Status.DEFS[id]["time"]), 0.0, 1.0)})
	for mark: Array in hero.mark_list(enemy):
		out.append({"text": mark[0], "color": mark[1], "left": 0.0})
	return out


## 먼 빛의 저주: 무엇을 견디는 중인지, 전투가 몇 번 남았는지, 끝나면 무엇이 되는지
static func _draw_curses(hud: Hud, state: RunState, at: Vector2) -> float:
	for entry in state.mods.of_source("relic"):
		if entry["data"]["line"] != "far" or entry["left"] <= 0:
			continue
		var tone: Color = Relics.LINES["far"]["color"]
		var what := Mods.fill(entry["data"]["desc"])
		what = what.substr(what.find("동안 ") + 3)
		var then: Dictionary = Relics.ALL.get(entry.get("then", entry["data"].get("then", "")), {})
		var rows: Array = [["저주  " + String(entry["data"]["name"]), 17, tone.lightened(0.3)], [what, 14, Color.WHITE],
			["전투 %d번 뒤 축복 '%s'(으)로" % [entry["left"], then.get("name", "")], 14, Chart.SOFT]]
		var wide := 0.0
		for row: Array in rows:
			wide = maxf(wide, hud.font.get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, row[1]).x)
		hud.plate(Rect2(at.x - wide - 14, at.y - 6, wide + 24, 86), Color(0.09, 0.05, 0.2, 0.82), Color(tone, 0.8))
		for i in rows.size():
			hud._text(Vector2(at.x, at.y + 15 + i * 21), Words.josa(rows[i][0]), rows[i][1], rows[i][2], null, 1)
		# 남은 전투마다 별 하나. 견딘 것은 빈 자리로 남는다
		for i in int(entry["data"]["encounters"]):
			var spot := Vector2(at.x - 6 - i * 17, at.y + 70)
			if i < entry["left"]:
				Chart.star(hud._canvas, spot, 7.0)
			else:
				hud._canvas.draw_arc(spot, 4.0, 0.0, TAU, 12, Color(tone, 0.5), 1.2, true)
		at.y += 98
	return at.y


## 왼쪽 위: 지역 이름과 지나온 구역. 지역의 층마다 별 하나, 마지막 붉은 별이 보스다
static func _draw_route(hud: Hud, state: RunState) -> void:
	if Rush.on(state):
		Rush.draw_route(hud, state)
		return
	hud._text(Vector2(28, 42), Regions.ALL[state.region]["name"], 23, Chart.TITLE, Chart.serif(), -1)
	if state.region == Regions.LAST or state.map.is_empty():
		hud._text(Vector2(28, 68), "%d번 구역" % state.number, 16, Chart.SOFT, null, -1)
		return
	var nodes: Array = state.map["nodes"]
	var last: int = nodes[-1]["row"]
	var now: int = nodes[state.node]["row"] if state.node >= 0 else 0
	var points := PackedVector2Array()
	for row in range(1, last + 1):
		points.append(Vector2(36 + (row - 1) * minf(30.0, 290.0 / last), 70 + (absi(hash([state.region, row])) % 17 - 8)))
	hud._canvas.draw_polyline(points, Color(0.01, 0.015, 0.06, 0.6), 4.0, true)
	hud._canvas.draw_polyline(points, Color(Chart.GOLD, 0.75), 1.4, true)
	for i in points.size():
		if i + 1 == now:
			hud._canvas.draw_circle(points[i], 10.0, Color(Chart.NIGHT, 0.85))
			hud._canvas.draw_arc(points[i], 10.0, 0.0, TAU, 28, Color.WHITE, 1.4, true)
			Chart.star(hud._canvas, points[i], 9.0, Color.WHITE)
		elif i == points.size() - 1:
			Chart.star(hud._canvas, points[i], 10.0, Color(1.0, 0.42, 0.48))
		else:
			hud._canvas.draw_circle(points[i], 4.5, Chart.GOLD if i + 1 < now else Chart.DUSK)
			hud._canvas.draw_arc(points[i], 4.5, 0.0, TAU, 20, Chart.GOLD, 1.2, true)
