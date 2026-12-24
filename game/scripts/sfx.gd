class_name Sfx
extends Node
## 코드로 만든 효과음

const RATE := 22050
const VOICES := 10

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
## 시험용: 이름별 재생 횟수
var played: Dictionary = {}


func _ready() -> void:
	for key: String in Balance.SOUNDS:
		_streams[key] = _make(Balance.SOUNDS[key])
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.volume_db = -12.0
		add_child(player)
		_players.append(player)


func play(key: String) -> void:
	played[key] = played.get(key, 0) + 1
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = _streams[key]
	player.play()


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
