class_name Sfx
extends Node
## 효과음. assets/sounds에 있으면 그 파일을, 없으면 그 자리에서 만든 소리를 쓴다.
## 파일은 studio/tools/make-sounds.py가 만든다. 공격 예고는 뜻이 있는 소리라 만들던 그대로 두고 높낮이도 바꾸지 않는다

const RATE := 22050
const VOICES := 14
const FOLDER := "res://assets/sounds/%s.wav"
## 언제나 똑같이 들려야 하는 소리
const STEADY := ["cue", "warn", "ring", "perfect", "reward", "bell"]
## 같은 소리는 이 시간(밀리초) 안에 한 번만 낸다. 여럿을 한꺼번에 때려도 갑자기 커지지 않는다
const GAP := 35

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
## 시험용: 이름별 재생 횟수
var played: Dictionary = {}
var _last: Dictionary = {}
## 박자를 맞춘 소리가 난 때. 배경 음악이 이때 잠깐 물러난다
var punched: int = -1000
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for key: String in Balance.SOUNDS:
		_streams[key] = load(FOLDER % key) if ResourceLoader.exists(FOLDER % key) else _make(Balance.SOUNDS[key])
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.volume_db = -12.0
		add_child(player)
		_players.append(player)


## soft: 이만큼(dB) 작게. 함께하는 사람이 휘두르는 소리에 쓴다
func play(key: String, soft: float = 0.0) -> void:
	played[key] = played.get(key, 0) + 1
	var now := Time.get_ticks_msec()
	if now - int(_last.get(key, -GAP)) < GAP:
		return
	_last[key] = now
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = _streams[key]
	player.pitch_scale = 1.0 if key in STEADY or key.begins_with("perfect_") or key.begins_with("tick_") else _rng.randf_range(0.93, 1.07)
	player.volume_db = (-8.0 if key.begins_with("perfect_") else -12.0) - soft
	player.play()
	if key.begins_with("perfect_"):
		punched = now


## 방금(0.05초 안) 난 소리인가
func fresh(key: String) -> bool:
	return Time.get_ticks_msec() - int(_last.get(key, -1000)) < 50


func stop_all() -> void:
	for player in _players:
		player.stop()


func _exit_tree() -> void:
	stop_all()


func _make(spec: Array) -> AudioStreamWAV:
	var shape: String = spec[0]
	var count := int(RATE * float(spec[3]))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase = fmod(phase + lerpf(spec[1], spec[2], t) / RATE, 1.0)
		var v := 0.0
		match shape:
			"square":
				v = 0.5 if phase < 0.5 else -0.5
			"sine":
				v = sin(TAU * phase)
			"triangle":
				v = 4.0 * absf(phase - 0.5) - 1.0
			"saw":
				v = 2.0 * phase - 1.0
			"noise":
				v = randf_range(-0.7, 0.7)
			"noise_sine":
				v = randf_range(-0.4, 0.4) + 0.6 * sin(TAU * phase)
		# 끝에서 딱 소리가 나지 않게 줄인다
		data.encode_s16(i * 2, int(clampf(v * (1.0 - t), -1.0, 1.0) * 30000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
