class_name Music
extends Node
## 배경 음악. 지금 어디에 있는지 보고 곡을 고른다. 지역마다 곡이 여러 개라 구역을 옮길 때마다 바뀐다. 지역 곡은 평소와 전투를 함께 틀어 두고 소리 크기만 옮긴다.
## 곡은 studio/tools/music/이 만든다(bake.sh). 퓨처 베이스풍 칩튠이고 음원 파일을 쓰지 않는다. 화면이 없는 시험에서는 소리를 내지 않는다

const FOLDER := "res://assets/music/%s.res"
const LOUD := -9.0
## 지역마다 준비된 곡의 수
const SONGS := {"starfall": 3, "ohsone": 3, "mutulus": 2, "akitsu": 3, "outer": 2}
const QUIET := -60.0
## 곡이 바뀌는 시간과 전투로 넘어가는 시간(초)
const SWAP := 1.4
const RISE := 0.9
const CALM := 2.6
const DIP := 7.0
const DIP_TIME := 350.0

var app: App
var _players: Array[AudioStreamPlayer] = []
var _title: String = ""
var _heat: float = 0.0
## 박자를 맞춘 소리가 또렷하도록 잠깐 줄인 크기(dB)
var _dip: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.volume_db = QUIET
		add_child(player)
		_players.append(player)


## [곡, 전투인가]
static func choose(run: RunDirector, game: Game) -> Array:
	if game == null or run == null:
		return ["ship", false]
	var region: String = Regions.ALL[run.state.region]["id"]
	var fighting := game.phase == Game.Phase.FIGHT and not game.waves.is_cleared()
	if run.state.room.get("kind", "") == "boss" and (fighting or game.phase == Game.Phase.STARTING):
		return ["boss" if run.state.region == 0 else "boss_" + region, true]
	var number: int = run.state.visited % int(SONGS[region]) + 1
	return [region if number == 1 else "%s_%d" % [region, number], fighting]


func _process(delta: float) -> void:
	if not Look.can_draw():
		return
	for player in _players:
		player.volume_db += _dip
	var want := choose(app.run, app.game)
	if want[0] != _title:
		_start(want[0])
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
		now.stream.set_sync_stream_volume(0, linear_to_db(maxf(cos(_heat * PI * 0.5), 0.001)))
		now.stream.set_sync_stream_volume(1, linear_to_db(maxf(sin(_heat * PI * 0.5), 0.001)))


func _start(title: String) -> void:
	_title = title
	_players.reverse()
	var player := _players[0]
	player.stop()
	player.bus = &"Music"
	player.stream = stream_of(title)
	player.volume_db = QUIET * 0.5
	if player.stream != null:
		player.play()


static func stream_of(title: String) -> AudioStream:
	if ResourceLoader.exists(FOLDER % title):
		return _loop(title)
	var both := AudioStreamSynchronized.new()
	both.stream_count = 2
	for i in 2:
		both.set_sync_stream(i, _loop(title + ["_calm", "_fight"][i]))
	return both


static func _loop(file: String) -> AudioStreamWAV:
	var wav := load(FOLDER % file) as AudioStreamWAV
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
	return wav
