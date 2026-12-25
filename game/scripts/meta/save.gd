class_name Save
extends RefCounted
## 저장. 임시 파일에 다 쓴 뒤 바꾸고, 바로 전 파일은 .bak으로 남긴다. 깨졌으면 .bak으로 되돌린다.

const VERSION := 1
const CURRENCIES := {"shard": "기록 조각", "part": "부품", "card": "인증 카드", "beans": "원두", "fine_beans": "특급 원두",
	"antimatter": "반전 물질", "floatstone": "부양석"}

var path: String
var data: Dictionary = {}
## 더 새로운 버전의 파일이면 덮어쓰지 않는다
var locked: bool = false
## 불러올 때 사본으로 되돌렸는가
var restored: bool = false


func _init(file_path: String = "user://save.json") -> void:
	path = file_path
	data = defaults()


## 새 항목은 여기에 더한다. 옛 파일에 없는 항목은 이 값으로 채워진다
static func defaults() -> Dictionary:
	var money := {}
	for id: String in CURRENCIES:
		money[id] = 0
	return {"version": VERSION, "money": money,
		"settings": {"volume": 0.8, "music": 0.8, "sfx": 1.0, "shake": 1.0, "flash": true, "assist": false, "dots": true, "light": false, "low_camera": true, "easy_timing": false, "open_all": false, "chat": true, "lesson": true, "skip_vs": false, "fx": true, "fx_dim": 0.0, "mate_fx": true, "mate_fx_dim": 0.3, "name": "", "keys": {}},
		"stats": {"runs": 0, "wins": 0, "deaths": 0, "last": {}},
		# 목표를 재는 누적값(shard는 지금까지 모은 기록 조각), 도움 모드를 켠 채 쓰러진 수
		"totals": {}, "assist_deaths": 0,
		# 항해 기록기: 이름 → 단계, 줄마다 켠 쪽은 recorder_side, 연 줄 묶음은 recorder_rows
		"recorder": {}, "recorder_side": {}, "recorder_rows": {},
		# 물건: 이름 → {battles, level}
		"keepsakes": {}, "keepsake": "",
		# 장비 형태의 단계, 지금 쓰는 형태, 다른 모험가가 마지막에 쓰던 형태(모험가 → 형태)
		"forms": {"lisha_basic": 1}, "form": "lisha_basic", "form_by": {},
		# 다음에 출발할 모험가, 이야기 구역마다 마지막에 고른 것
		"hero": "lisha", "choices": {},
		"contracts": {}, "works": {}, "bonds": {}, "deeds": {}, "helped": {}, "crew": {}, "requests": {}, "reserve": "", "early_pact": "", "early_offer": [], "goals": {}, "seen": {}, "album": {"foes": {}, "relics": {}}, "voyage": {"seen": 0, "reached": 0, "source": 0},
		# 받은 보스 첫 보상: "인물:지역:위험도"
		"boss_first": {},
		"run": null}


func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


func has_run() -> bool:
	return data["run"] is Dictionary


func gain(id: String, amount: int) -> void:
	if not CURRENCIES.has(id) or amount < 0:
		push_error("줄 수 없는 재화: %s %d" % [id, amount])
		return
	data["money"][id] += amount
	if id == "shard":
		data["totals"]["shard"] = int(data["totals"].get("shard", 0)) + amount


## 모자라면 쓰지 않고 false
func spend(id: String, amount: int) -> bool:
	if amount < 0 or data["money"].get(id, 0) < amount:
		return false
	data["money"][id] -= amount
	return true


func read() -> bool:
	restored = false
	var found: Variant = _parse(path)
	if found == null:
		found = _parse(path + ".bak")
		restored = found != null
	if found == null:
		data = defaults()
		return false
	locked = int(found.get("version", 0)) > VERSION
	data = _fill(found, defaults())
	data["version"] = maxi(int(found.get("version", 0)), VERSION)
	return true


## 옛 파일에 없는 항목을 채운다
static func _fill(found: Dictionary, base: Dictionary) -> Dictionary:
	for key: Variant in base:
		if not found.has(key):
			found[key] = base[key]
		elif base[key] is Dictionary and found[key] is Dictionary:
			_fill(found[key], base[key])
	return found


static func _parse(file_path: String) -> Variant:
	if not FileAccess.file_exists(file_path):
		return null
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(file_path)) != OK or not parser.data is Dictionary:
		return null
	# 정수와 벡터의 자료형을 지키는 형식
	var out: Variant = JSON.to_native(parser.data)
	return out if out is Dictionary and out.has("version") and out.has("money") else null


func write() -> bool:
	if locked:
		return false
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("저장할 수 없음: " + path)
		return false
	file.store_string(JSON.stringify(JSON.from_native(data)))
	file.close()
	if _parse(temp) == null:
		push_error("저장 내용을 확인하지 못함: " + path)
		return false
	# 깨진 파일로 멀쩡한 사본을 덮지 않는다
	if _parse(path) != null:
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(temp, path) == OK


## 새로 시작. 지금 파일은 .old로 남긴다. 설정은 이어받는다
func wipe() -> void:
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".old")
	var settings: Dictionary = data["settings"]
	data = defaults()
	data["settings"] = settings
	locked = false
	write()
