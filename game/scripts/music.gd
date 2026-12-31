class_name Music
extends Node
## 배경 음악. 지금 어디에 있는지 보고 곡을 고른다. 지역마다 곡이 여러 개라 구역을 옮길 때마다 바뀐다. 지역 곡은 평소와 전투를 함께 틀어 두고 소리 크기만 옮긴다.
## 보스에게는 전용 곡이 있다(data/boss_music.gd). 단계가 여럿인 곡은 모든 단계를 함께 틀어 두고 지금 단계만 들리게 한다. 옛 보스 곡은 중간 보스가 쓴다.
## 곡은 studio/tools/music/이 만든다(bake.sh). 퓨처 베이스풍이고 음원 파일을 쓰지 않는다. 화면이 없는 시험에서는 소리를 내지 않는다

const FOLDER := "res://assets/music/%s.res"
const LOUD := -9.0
## 지역마다 준비된 곡의 수
const SONGS := {"starfall": 3, "ohsone": 3, "mutulus": 2, "akitsu": 3, "outer": 2}
const QUIET := -60.0
## 곡이 바뀌는 시간과 전투로 넘어가는 시간(초)
const SWAP := 1.4
const RISE := 0.9
const CALM := 2.6
## 보스 곡의 단계가 바뀌는 시간
const TURN := 1.2
const DIP := 7.0
const DIP_TIME := 350.0

## 전용 곡마다 파일이 있는지 한 번만 살핀 결과
static var _found: Dictionary = {}

var app: App
## 주크박스에서 골라 듣는 중인 곡 [곡, 갈래]. 비어 있으면 있는 곳에 맞는 곡이 흐른다
var trial: Array = []
var _players: Array[AudioStreamPlayer] = []
var _title: String = ""
var _heat: float = 0.0
## 지금 들리는 단계와, 단계마다의 몫(0~1)
var _stage: int = 0
var _shares: Array[float] = []
## 박자를 맞춘 소리가 또렷하도록 잠깐 줄인 크기(dB)
var _dip: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.volume_db = QUIET
		add_child(player)
		_players.append(player)


## [곡, 전투인가]. 게임의 상태만 보고 정하므로 함께하는 모든 컴퓨터가 같은 곡을 튼다
static func choose(run: RunDirector, game: Game) -> Array:
	if game == null or run == null:
		return ["ship", false]
	var region: String = Regions.ALL[run.state.region]["id"]
	var fighting := game.phase == Game.Phase.FIGHT and not game.waves.is_cleared()
	if fighting or game.phase == Game.Phase.STARTING:
		var old := "boss" if run.state.region == 0 else "boss_" + region
		var title := _boss_song(game)
		if title != "" and has_song(title):
			return [title, true]
		if run.state.room.get("kind", "") == "boss" or _mid_here(game):
			return [old, true]
	var number: int = run.state.visited % int(SONGS[region]) + 1
	return [region if number == 1 else "%s_%d" % [region, number], fighting]


## 이 전투의 보스에게 전용 곡이 있으면 그 이름. 나타나기 전과 쓰러진 뒤에는 이 전투의 차례표에서 찾아 곡이 튀지 않게 한다
static func _boss_song(game: Game) -> String:
	for enemy in game.enemies:
		if enemy is Boss and enemy.is_boss and not enemy.dead and BossMusic.of(enemy.kind) != "":
			return BossMusic.of(enemy.kind)
	for groups: Array in game.waves.plan:
		for spec: Dictionary in groups:
			for kind: String in spec:
				if BossMusic.of(kind) != "":
					return BossMusic.of(kind)
	return ""


## 곡의 파일이 모두 있는가. 하나라도 없으면 그 보스는 지역의 옛 보스 곡을 쓴다
static func has_song(title: String) -> bool:
	if not _found.has(title):
		_found[title] = BossMusic.files(title).all(func(file: String) -> bool: return ResourceLoader.exists(FOLDER % file))
	return _found[title]


## 중간 보스와 싸우는 중인가. 지금 차례에 나오기로 되어 있으면(이름 끝의 *) 나타나기 전에도 그렇게 본다
static func _mid_here(game: Game) -> bool:
	for enemy in game.enemies:
		if enemy is Foe and not enemy.dead and (enemy as Foe).data.get("mid_boss", false):
			return true
	var now := maxi(game.waves.wave - 1, 0)
	if now < game.waves.plan.size():
		for spec: Dictionary in game.waves.plan[now]:
			for kind: String in spec:
				if kind.ends_with("*"):
					return true
	return false


## 이 곡에서 지금 들려야 할 단계(0부터). 보스가 없으면 before를 그대로 두어, 쓰러진 순간 첫 단계로 돌아가지 않는다
static func stage_of(title: String, game: Game, before: int = 0) -> int:
	var out := -1
	if game != null:
		for enemy in game.enemies:
			if enemy is Boss and enemy.is_boss and BossMusic.of(enemy.kind) == title:
				out = maxi(out, (enemy as Boss).music_stage())
	return clampi(before if out < 0 else out, 0, BossMusic.stages(title) - 1)


func _process(delta: float) -> void:
	if not Look.can_draw():
		return
	for player in _players:
		player.volume_db += _dip
	var want := _want()
	if want[0] != _title:
		_start(want[0], want[2])
	_heat = move_toward(_heat, 1.0 if want[1] else 0.0, delta / (RISE if want[1] else CALM))
	var now := _players[0]
	now.volume_db = move_toward(now.volume_db, LOUD, delta * (LOUD - QUIET) / SWAP)
	var old := _players[1]
	if old.playing:
		old.volume_db = move_toward(old.volume_db, QUIET, delta * (LOUD - QUIET) / SWAP)
		if old.volume_db <= QUIET:
			old.stop()
	var since := float(Time.get_ticks_msec() - app.game.sfx.punched) if app.game != null else INF
	_dip = DIP * clampf(1.0 - since / DIP_TIME, 0.0, 1.0)
	for player in _players:
		player.volume_db -= _dip
	if now.stream is AudioStreamSynchronized:
		if BossMusic.ALL.has(_title):
			_stage = want[2] if want[2] >= 0 else stage_of(_title, app.game, _stage)
			turn(_shares, _stage, delta)
			mix(now.stream, _shares)
		else:
			mix(now.stream, [1.0 - _heat, _heat])


## [곡, 전투인가, 단계]. 단계가 -1이면 싸움을 따라간다
func _want() -> Array:
	var song := trial
	if song.is_empty() and app.run == null and app.game != null and app.game.host is Ship:
		song = Songs.lobby(app.save)
	if not song.is_empty():
		return [song[0], song[1] == 1 and not BossMusic.ALL.has(song[0]), song[1]]
	return choose(app.run, app.game) + [-1]


func _start(title: String, part: int = -1) -> void:
	_title = title
	# 탐사하며 들은 곡은 주크박스에 꽂힌다
	if app.run != null:
		Songs.hear(app.save, title)
	_stage = part if part >= 0 else stage_of(title, app.game)
	_shares.clear()
	for i in BossMusic.stages(title):
		_shares.append(1.0 if i == _stage else 0.0)
	_players.reverse()
	var player := _players[0]
	player.stop()
	player.bus = &"Music"
	player.stream = stream_of(title)
	if BossMusic.ALL.has(title) and player.stream is AudioStreamSynchronized:
		mix(player.stream, _shares)
	player.volume_db = QUIET * 0.5
	if player.stream != null:
		player.play()


## 단계마다의 몫을 stage 쪽으로 조금 옮긴다
static func turn(shares: Array[float], stage: int, delta: float) -> void:
	for i in shares.size():
		shares[i] = move_toward(shares[i], 1.0 if i == stage else 0.0, delta / TURN)


## 몫대로 소리 크기를 정한다. 두 곡이 겹치는 동안에도 전체의 힘이 같다
static func mix(stream: AudioStreamSynchronized, shares: Array) -> void:
	for i in shares.size():
		stream.set_sync_stream_volume(i, linear_to_db(maxf(sin(shares[i] * PI * 0.5), 0.001)))


static func stream_of(title: String) -> AudioStream:
	if ResourceLoader.exists(FOLDER % title):
		return _loop(title)
	var files: Array[String] = [title + "_calm", title + "_fight"]
	if BossMusic.ALL.has(title):
		files = BossMusic.files(title)
	if not files.all(func(file: String) -> bool: return ResourceLoader.exists(FOLDER % file)):
		return null
	var all := AudioStreamSynchronized.new()
	all.stream_count = files.size()
	for i in files.size():
		all.set_sync_stream(i, _loop(files[i]))
	return all


static func _loop(file: String) -> AudioStreamWAV:
	var wav := load(FOLDER % file) as AudioStreamWAV
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
	return wav
