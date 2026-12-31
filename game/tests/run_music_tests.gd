extends "res://tests/run_flow_tests.gd"
## 보스 전용 곡의 시험: 파일, 단계의 길이, 보스마다의 곡, 중간 보스와 여느 방의 선택, 단계가 바뀔 때의 크기
## 실행: … --headless --fixed-fps 60 --path game --script res://tests/run_music_tests.gd [-- files map choose stage]

const WANT := {"raider_red": "boss_v_starfall", "raider_blue": "boss_v_starfall", "raider_green": "boss_v_starfall", "leviathan": "boss_v_ohsone", "serpent_mystic": "boss_v_ohsone",
	"elder_treant": "boss_v_treant", "grand_inquisitor": "boss_v_inquisitor", "vamp_lady": "boss_v_vampires", "vamp_lord": "boss_v_vampires", "fox_miko": "boss_v_fox", "light_source": "boss_v_final"}


## 정한 단계를 말하는 가짜 보스
class Singer extends Boss:
	var stage := 0

	func music_stage() -> int:
		return stage


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	var only: PackedStringArray = ",".join(OS.get_cmdline_user_args()).split(",", false)
	for test: Callable in [_t_files, _t_map, _t_choose, _t_stage]:
		section = test.get_method().trim_prefix("_t_")
		if not only.is_empty() and not section in only:
			continue
		await test.call()
		await _drop()
		print("[%s] 끝" % section)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder)
	print("검사 %d개, 실패 %d개" % [checks, failures])
	OS.delay_msec(200)
	await process_frame
	quit(1 if failures > 0 else 0)


func _t_files() -> void:
	for title: String in BossMusic.ALL:
		var files := BossMusic.files(title)
		var long := -1.0
		for file in files:
			_check(ResourceLoader.exists(Music.FOLDER % file), "파일이 있음: " + file)
			var wav := load(Music.FOLDER % file) as AudioStreamWAV
			_check(wav != null and wav.stereo and wav.get_length() >= 45.0 and wav.get_length() <= 100.0, "길이가 알맞음: %s %.1f" % [file, wav.get_length()])
			_check(long < 0.0 or is_equal_approx(long, wav.get_length()), "단계의 길이가 같음: " + file)
			long = wav.get_length()
		var stream := Music.stream_of(title)
		if files.size() == 1:
			_check(stream is AudioStreamWAV and (stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "되풀이: " + title)
		else:
			_check(stream is AudioStreamSynchronized and (stream as AudioStreamSynchronized).stream_count == files.size(), "단계를 함께 틂: " + title)
			for i in files.size():
				_check(((stream as AudioStreamSynchronized).get_sync_stream(i) as AudioStreamWAV).loop_end > 22050 * 45, "되풀이: %s %d" % [title, i])

	# 지역 곡과 옛 보스 곡도 그대로 나온다
	for title: String in ["starfall", "ohsone_2", "outer"]:
		var both := Music.stream_of(title) as AudioStreamSynchronized
		_check(both != null and both.stream_count == 2, "평소와 전투를 함께 틂: " + title)
	for title: String in ["ship", "boss", "boss_ohsone", "boss_mutulus", "boss_akitsu", "boss_outer"]:
		_check(Music.stream_of(title) is AudioStreamWAV, "옛 곡: " + title)
	_check(Music.stream_of("없는 곡") == null, "파일이 없으면 오류 없이 비움")


func _t_map() -> void:
	for kind: String in WANT:
		_check(BossMusic.of(kind) == WANT[kind], "보스의 곡: " + kind)
	_check(BossMusic.of("robot") == "" and BossMusic.of("leviathan_tail") == "", "보스가 아니면 없음")
	_check(BossMusic.stages("boss_v_vampires") == 2 and BossMusic.stages("boss_v_final") == 4 and BossMusic.stages("boss_v_fox") == 1, "단계의 수")
	# 지금 지역마다 나오는 보스에게 모두 전용 곡이 있다
	for region: Dictionary in Regions.ALL:
		for group: Array in region["bosses"]:
			if not group.any(func(kind: String) -> bool: return BossMusic.of(kind) != ""):
				print("  전용 곡이 없는 보스: %s" % str(group))
	var seen := {}
	for title: String in BossMusic.ALL:
		for kind: String in BossMusic.ALL[title]["foes"]:
			_check(not seen.has(kind), "한 보스에 한 곡: " + kind)
			seen[kind] = true


func _t_choose() -> void:
	await _lab()
	game.waves.plan = [[], []]
	game.waves.wave = 1
	run.state.room["kind"] = "fight"
	game.phase = Game.Phase.FIGHT
	_check(Music.choose(run, game) == ["starfall", true], "여느 방: %s" % str(Music.choose(run, game)))
	# 중간 보스: 나타나기 전부터 쓰러진 뒤 차례가 끝날 때까지 옛 보스 곡
	run.state.room["kind"] = "mid"
	game.waves.plan = [[{"sawbug*": 1}]]
	game.phase = Game.Phase.STARTING
	_check(Music.choose(run, game) == ["boss", true], "중간 보스가 나타나기 전")
	game.phase = Game.Phase.FIGHT
	game.waves.plan = [[], []]
	var mid := _dummy("sawbug*", Vector3(0, 0, 4))
	_check(Music.choose(run, game) == ["boss", true], "중간 보스와 싸우는 동안")
	run.state.region = 1
	_check(Music.choose(run, game) == ["boss_ohsone", true], "지역의 옛 보스 곡")
	run.state.region = 0
	mid.dead = true
	_check(Music.choose(run, game) == ["starfall", true], "중간 보스가 없는 차례")
	game.enemies.erase(mid)
	mid.queue_free()
	# 보스: 나타나기 전, 싸우는 동안, 쓰러진 직후가 같은 곡
	run.state.room["kind"] = "boss"
	for kind: String in WANT:
		game.waves.plan = [[{kind: 1}]]
		game.waves.wave = 0
		game.phase = Game.Phase.STARTING
		_check(Music.choose(run, game) == [WANT[kind], true], "시작하는 중: " + kind)
		game.waves.wave = 1
		game.waves.group = 0
		game.phase = Game.Phase.FIGHT
		_check(Music.choose(run, game) == [WANT[kind], true], "나타나기 전과 쓰러진 직후: " + kind)
		game.waves.group = 1
		_check(Music.choose(run, game) == ["starfall", false], "모두 끝나면 평소로: " + kind)
	game.waves.plan = [[], []]
	game.waves.group = 0
	_check(Music.choose(run, game) == ["boss", true], "목록에 없는 보스는 지역의 옛 곡")
	var boss := _dummy("light_source", Vector3(0, 0, 4))
	_check(boss is Boss and Music.choose(run, game) == ["boss_v_final", true], "살아 있는 보스의 곡")
	Music._found["boss_v_final"] = false
	_check(Music.choose(run, game) == ["boss", true], "전용 곡의 파일이 없으면 옛 보스 곡")
	Music._found.erase("boss_v_final")
	_check(Music.choose(run, game) == Music.choose(run, game), "같은 상태면 같은 곡")


func _t_stage() -> void:
	await _lab()
	var boss := _dummy("light_source", Vector3(0, 0, 4)) as Boss
	_check(Music.stage_of("boss_v_final", game) == clampi(boss.music_stage(), 0, 3), "보스가 말한 단계")
	game.enemies.erase(boss)
	boss.queue_free()
	var singer := Singer.new()
	singer.kind = "light_source"
	singer.is_boss = true
	game.enemies.append(singer)
	for pair: Array in [[0, 0], [2, 2], [3, 3], [9, 3], [-4, 0]]:
		singer.stage = pair[0]
		_check(Music.stage_of("boss_v_final", game) == pair[1], "단계를 범위로 자름: %s" % str(pair))
	singer.kind = "vamp_lord"
	singer.stage = 3
	_check(Music.stage_of("boss_v_vampires", game) == 1, "부부의 둘째 단계")
	game.enemies.erase(singer)
	singer.free()
	_check(Music.stage_of("boss_v_final", game, 2) == 2, "보스가 사라져도 단계가 그대로")
	# 단계가 옮겨 가는 동안 두 곡의 힘을 더하면 늘 같고, 1.2초에 끝난다
	var shares: Array[float] = [1.0, 0.0, 0.0, 0.0]
	var stream := Music.stream_of("boss_v_final") as AudioStreamSynchronized
	var worst := 0.0
	for i in 72:
		Music.turn(shares, 2, 1.0 / 60.0)
		Music.mix(stream, shares)
		var power := 0.0
		for k in 4:
			power += pow(db_to_linear(stream.get_sync_stream_volume(k)), 2.0)
		worst = maxf(worst, absf(power - 1.0))
	_check(worst < 0.01, "겹치는 동안의 힘: %.3f" % worst)
	_check(is_equal_approx(shares[2], 1.0) and is_zero_approx(shares[0]), "1.2초에 끝남: %s" % str(shares))
