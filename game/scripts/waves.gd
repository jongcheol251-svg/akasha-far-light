class_name Waves
extends RefCounted
## 물결과 조 진행, 등장 표시

## 빠른 전투의 기준: 바탕 시간 + 적의 값마다 + 중간 보스나 보스 # 자체
const PAR_BASE := 7.0
const PAR_COST := 1.0
const PAR_ELITE := 1.7
const PAR_MID := 22.0
## 보스마다 걸리는 시간이 크게 달라 따로 정한다. 없으면 PAR_BOSS
const PAR_BOSS := 45.0
const PAR_BOSSES := {"raider_red": 28.0, "raider_blue": 28.0, "raider_green": 28.0, "leviathan": 54.0, "serpent_mystic": 54.0, "elder_treant": 36.0, "grand_inquisitor": 38.0,
	"vamp_lady": 62.0, "vamp_lord": 62.0, "fox_miko": 54.0, "light_source": 74.0}

var game: Game
var wave: int = 0  # 1부터. 0은 시작 전
var _around: Hero = null
var group: int = 0  # 다음에 낼 조
var pending: Array[Dictionary] = []
var break_time: float = 0.0
var banner: float = 0.0
var rng := RandomNumberGenerator.new()
## 이번에 낼 물결. 훈련실은 Balance.WAVES, 한 판은 EncounterBuilder가 만든다
var plan: Array = Balance.WAVES
var break_length: float = Balance.WAVE_BREAK
## 적이 눈앞에 있던 시간. 첫 등장, 조와 조 사이, 물결 사이를 기다린 시간은 넣지 않는다
var spent: float = 0.0


func _init(owner_game: Game) -> void:
	game = owner_game
	rng.randomize()


## 한 판의 전투 시작
func begin(new_plan: Array, pause: float, seed_value: int) -> void:
	reset()
	# 끝난 뒤에도 얼마나 걸렸는지 물어보므로 다음 전투를 시작할 때만 지운다
	spent = 0.0
	plan = new_plan
	break_length = pause
	rng.seed = seed_value
	start_wave(1)


func reset() -> void:
	for item in pending:
		item["marker"].queue_free()
	pending.clear()
	wave = 0
	group = 0
	break_time = 0.0
	banner = 0.0


## '빠르게' 끝냈다고 칠 기준 시간. 이 전투에 나오는 적의 양으로 정해지므로 증원이 많으면 함께 늘어난다
func par() -> float:
	var weight := 0.0
	var most := 0.0
	for groups: Array in plan:
		for spec: Dictionary in groups:
			for kind: String in spec:
				var plain := kind.trim_suffix("+").trim_suffix("*")
				if kind.ends_with("*"):
					most = maxf(most, PAR_MID)
				elif Bosses.ALL.has(plain):
					most = maxf(most, PAR_BOSSES.get(plain, PAR_BOSS))
				else:
					weight += float(Foes.ALL.get(plain, {}).get("cost", 1.0)) * int(spec[kind]) * (PAR_ELITE if kind.ends_with("+") else 1.0)
	return PAR_BASE + PAR_COST * weight + most


func start_wave(number: int) -> void:
	wave = number
	group = 0
	banner = Balance.WAVE_BANNER
	_spawn_group()


func is_cleared() -> bool:
	return wave == plan.size() and _wave_over()


func _wave_over() -> bool:
	return wave > 0 and group >= plan[wave - 1].size() and pending.is_empty() and game.enemies.is_empty()


func tick(delta: float) -> void:
	banner = maxf(banner - delta, 0.0)
	if wave == 0:
		return
	if game.enemies.any(func(e: Enemy) -> bool: return not e.dead and e.targetable):
		spent += delta
	for item in pending.duplicate():
		item["time"] -= delta
		if item["time"] <= Balance.EPS:
			item["marker"].queue_free()
			pending.erase(item)
			game.spawn_enemy(item["kind"], item["pos"])
			SpawnMark.arrive(game, item["pos"], (item["kind"] as String).ends_with("+"))
		else:
			item["marker"].show_at(1.0 - clampf(item["time"] / Balance.SPAWN_WARN, 0.0, 1.0))
	if break_time > 0.0:
		break_time -= delta
		if break_time <= Balance.EPS:
			break_time = 0.0
			start_wave(wave + 1)
		return
	if _wave_over():
		if wave < plan.size():
			break_time = break_length
	elif group < plan[wave - 1].size() and _group_needed():
		_spawn_group()


## 현재 조가 다 나온 뒤, 포드를 뺀 남은 적이 1 이하. 새로 떨어진 포드는 부수거나 잠시 지날 때까지 기다린다
func _group_needed() -> bool:
	if not pending.is_empty():
		return false
	var remaining := 0
	for enemy: Enemy in game.enemies:
		if enemy is Pod:
			if (enemy as Pod).landed_time < Balance.POD["solo_time"] - Balance.EPS:
				return false
		else:
			remaining += 1
	return remaining <= Balance.NEXT_GROUP_REMAINING * int(game.crowd("left"))


func _spawn_group() -> void:
	var spec: Dictionary = plan[wave - 1][group]
	group += 1
	# 처음 나오는 적은 '돌입'이 알린다
	if wave > 1 or group > 1:
		Reinforce.call_out(game)
	_choose()
	var points := _free_points()
	var used := 0
	for kind: String in spec:
		for i in spec[kind]:
			var pos := points[used % points.size()]
			used += 1
			# 포드는 낙하 예고(1.5)가 등장 표시를 겸한다
			if kind.begins_with("pod"):
				game.spawn_enemy(kind, _pod_point())
				continue
			var marker := SpawnMark.new()
			game.add_child(marker)
			marker.setup(pos, kind.ends_with("+"))
			pending.append({"kind": kind, "pos": pos, "time": Balance.SPAWN_WARN, "marker": marker})


## 이번 조가 둘러쌀 사람. 함께면 서 있는 사람 가운데 하나를 고른다
func _who() -> Hero:
	return _around if is_instance_valid(_around) else game.hero


func _choose() -> void:
	var up := game.standing()
	_around = up[rng.randi_range(0, up.size() - 1)].hero if up.size() > 1 else null


## 일행의 코앞에는 나타나지 않는다
func _clear_of_all(points: Array[Vector3]) -> Array[Vector3]:
	if game.seats.size() == 1:
		return points
	var out := points.filter(func(p: Vector3) -> bool:
		return game.standing().all(func(s: Seat) -> bool: return Shapes.flat_distance(p, s.hero.position) >= Balance.SPAWN_MIN_DISTANCE))
	return points if out.is_empty() else out


## 포드는 리샤가 서 있는 곳으로 떨어진다. 다른 포드와 겹치지 않고, 벽과의 사이에 리샤가 설 틈을 남긴다
func _pod_point() -> Vector3:
	var radius: float = Balance.POD["wall_gap"]
	var point := Shapes.clamp_room(_who().position, radius)
	for enemy: Enemy in game.enemies:
		if enemy is Pod and Shapes.flat_distance(point, enemy.position) < Balance.POD["gap"]:
			var away := Shapes.flat_dir(enemy.position, point, Shapes.flat_dir(enemy.position, Vector3.ZERO, Vector3.BACK))
			var moved := Shapes.clamp_room(enemy.position + away * Balance.POD["gap"], radius)
			if Shapes.flat_distance(moved, enemy.position) < Balance.POD["gap"] - Balance.EPS:
				moved = enemy.position + Shapes.flat_dir(enemy.position, Vector3.ZERO, Vector3.BACK) * Balance.POD["gap"]
			point = moved
	return point


func _free_points() -> Array[Vector3]:
	if Arena.floor != null:
		var near := Arena.floor.spawn_points(_who().position, Balance.SPAWN_MIN_DISTANCE, RunRules.SPAWN_REACH, rng)
		if not near.is_empty():
			return _clear_of_all(near)
	var points: Array[Vector3] = []
	for point in Arena.spawn_points():
		if Shapes.flat_distance(point, _who().position) >= Balance.SPAWN_MIN_DISTANCE:
			points.append(point)
	if points.is_empty():
		points.append(Shapes.clamp_room(-_who().position, 1.0))
	for i in range(points.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := points[i]
		points[i] = points[j]
		points[j] = swap
	return _clear_of_all(points)
