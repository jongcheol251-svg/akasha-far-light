extends SceneTree
## 자동 플레이를 여러 판 돌려 판마다 JSON 한 줄을 출력 파일에 적는다. 화면 갱신을 기다리지 않아 실제보다 훨씬 빠르다.
## 실행: ... --headless --path game --script res://tests/sim.gd -- <수준> <첫 시드> <판 수> <출력 파일> [enemy_hp=1.1] [enemy_damage=0.9]

const DELTA := 1.0 / 60.0
const LIMIT := 600.0

var game: Game
var dealt: Dictionary = {}
var taken: Dictionary = {}
var hits: Dictionary = {}


class Recorder extends Combat:
	var sim: SceneTree
	## 조정값을 찾을 때만 1이 아니다
	var enemy_hp: float = 1.0
	var enemy_damage: float = 1.0

	func apply(target: Actor, amount: float, kind: String, source: Vector3, attacker: Object = null, tags: Array[String] = [], after: Callable = Callable()) -> String:
		var mine := target == game.lisha
		amount = amount * enemy_damage if mine else amount / enemy_hp
		var before: float = game.stats["taken"] if mine else (target as Enemy).hp
		var result := super.apply(target, amount, kind, source, attacker, tags, after)
		if mine:
			var from := "melee"
			if tags.has("projectile"):
				from = "shot"
			elif tags.has("unblockable"):
				from = "ring" if attacker == null else "fall"
			sim.hits[from + "_" + result] = sim.hits.get(from + "_" + result, 0) + 1
			sim.taken[from] = sim.taken.get(from, 0.0) + float(game.stats["taken"]) - before
		else:
			var by := "attack"
			if attacker is Shield:
				by = "shield"
			elif kind == "shock":
				by = "e"
			elif game.lisha.state == Lisha.State.LEAP:
				by = "leap"
			sim.dealt[by] = sim.dealt.get(by, 0.0) + before - (target as Enemy).hp
		return result


func _initialize() -> void:
	_go()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_size = Vector2i(1280, 720)
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	var recorder := Recorder.new(game)
	recorder.sim = self
	game.combat = recorder
	for arg in args.slice(4):
		var pair := arg.split("=")
		recorder.set(pair[0], float(pair[1]))
	var out := FileAccess.open(args[3], FileAccess.WRITE)
	var bot_script: GDScript = load(get_script().resource_path.get_base_dir().path_join("bot.gd"))
	for i in int(args[2]):
		out.store_line(JSON.stringify(await _play(bot_script, args[0], int(args[1]) + i)))
		out.flush()
	out.close()
	game.sfx.stop_all()
	OS.delay_msec(200)
	game.queue_free()
	await process_frame
	await process_frame
	quit()


func _play(bot_script: GDScript, profile: String, seed_value: int) -> Dictionary:
	seed(seed_value)
	game.restart()
	game.waves.rng.seed = seed_value
	dealt.clear()
	taken.clear()
	hits.clear()
	game.phase = Game.Phase.FIGHT
	game.waves.start_wave(1)
	var bot: Object = bot_script.new(game, profile, seed_value)
	var ticks := 0
	var lowest := Balance.HP_MAX
	var danger := 0.0
	var wave_end: Array[float] = []
	var wave := 1
	while game.phase != Game.Phase.RESULT and game.stats["time"] < LIMIT:
		if game.phase == Game.Phase.FIGHT:
			bot.tick(DELTA)
		game._physics_process(DELTA)
		ticks += 1
		lowest = minf(lowest, game.lisha.hp)
		if game.phase == Game.Phase.FIGHT and game.lisha.hp < 30.0:
			danger += DELTA
		if game.waves.wave != wave:
			wave = game.waves.wave
			wave_end.append(snappedf(game.stats["time"], 0.1))
		# 지워진 노드를 정리할 틈
		if ticks % 120 == 0:
			await process_frame
	return {"profile": profile, "seed": seed_value, "won": game.won, "timeout": game.phase != Game.Phase.RESULT,
		"time": snappedf(game.stats["time"], 0.01), "wave": game.waves.wave, "wave_start": wave_end,
		"hp_left": game.lisha.hp, "hp_lowest": lowest, "danger_time": snappedf(danger, 0.01),
		"taken_total": game.stats["taken"], "blocked": game.stats["blocked"],
		"taken": taken.duplicate(), "dealt": dealt.duplicate(), "hits": hits.duplicate(), "actions": bot.actions.duplicate()}
