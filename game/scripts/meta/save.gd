class_name Save
extends RefCounted
## 저장. 임시 파일에 다 쓴 뒤 바꾸고, 바로 전 파일은 .bak으로 남긴다. 깨졌으면 .bak으로 되돌린다.

## 2: 오숀과 아키츠 사이에 무툴루스가 생겨 그 뒤 지역의 번호가 하나씩 밀렸다. 3: 네 지역의 길이가 모두 11구역이 되어 구역 번호가 달라졌다
const VERSION := 3
## 지역마다 첫 구역의 번호가 달라진 만큼
const EVENED: Array[int] = [0, -3, -2, 1, 0]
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
		"settings": {"volume": 0.8, "music": 0.8, "sfx": 1.0, "shake": 1.0, "flash": true, "numbers": true, "assist": false, "dots": true, "light": false, "low_camera": true, "easy_timing": false, "open_all": false, "chat": true, "lesson": true, "skip_vs": false, "fx": true, "fx_dim": 0.0, "mate_fx": true, "mate_fx_dim": 0.3, "cry": true, "cry_dim": 0.0, "mouse_lock": true, "name": "", "room_title": "", "room_most": 4, "room_listed": true, "keys": {}, "pads": {}},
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
		"tales": {}, "contracts": {}, "looks": {"trail": "", "ring": ""}, "cafe": {"brew": "", "kit": ""}, "bench": {}, "rush_contracts": {}, "rush": {"runs": 0, "best": {}, "clears": {}, "won": {}, "recent": [], "heat": 0, "heats": {}}, "songs": {}, "ship_song": {"title": "ship", "part": 0}, "works": {}, "bonds": {}, "deeds": {}, "helped": {}, "crew": {}, "requests": {}, "reserve": "", "pinned": "", "early_pact": "", "early_offer": [], "goals": {}, "seen": {}, "album": {"foes": {}, "relics": {}, "links": {}}, "peaks": {}, "voyage": {"seen": 0, "reached": 0, "source": 0},
		# 받은 보스 첫 보상: "인물:지역:위험도"
		"boss_first": {},
		"run": null}


## 판의 규칙이 되는 설정. 함께하는 탐사에서는 떠날 때의 것으로 굳힌다(Online.outgoing).
## 도중에 바꾼 것을 곧바로 따르면 내 컴퓨터의 판만 달라진다
const RULES: Array[String] = ["assist", "easy_timing", "open_all"]
var fixed: Dictionary = {}


func rule(key: String) -> bool:
	return fixed.get(key, data["settings"][key])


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


## 다음 출발이 보스 러시인가. 저장하지 않는다
var rushing: bool = false


## 다음 탐사가 따를 계약
func pledged() -> Dictionary:
	return data["rush_contracts"].merged({Contracts.RUSH: 1}) if rushing else data["contracts"]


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
	if int(found.get("version", 0)) < 2:
		_make_room(found)
	if int(found.get("version", 0)) < 3 and found.get("run") is Dictionary:
		_renumber(found["run"])
	var old: bool = not found.has("songs")
	data = _fill(found, defaults())
	if old:
		Songs.remember(data)
	if not data["totals"].has("hero_heat"):
		# 모험가마다의 기록이 없던 저장: 마지막 보스의 첫 보상에서 되짚는다(위험도 20까지)
		var best := {}
		for key: String in data["boss_first"]:
			var parts := key.split(":")
			if parts.size() == 3 and int(parts[1]) == Regions.LAST:
				best[parts[0]] = maxi(int(best.get(parts[0], 0)), int(parts[2]))
		if not best.is_empty():
			data["totals"]["hero_heat"] = best
	data["version"] = maxi(int(found.get("version", 0)), VERSION)
	return true


## 무툴루스(지역 번호 2)가 없던 저장: 아키츠와 외우주의 번호를 하나씩 뒤로 민다
static func _make_room(found: Dictionary) -> void:
	var totals: Dictionary = found.get("totals", {})
	for old: int in [3, 2]:
		if totals.has("boss%d" % old):
			totals["boss%d" % (old + 1)] = totals["boss%d" % old]
			totals.erase("boss%d" % old)
	var seen: Dictionary = found.get("seen", {})
	for old: int in [3, 2]:
		if seen.has("region_%d" % old):
			seen["region_%d" % (old + 1)] = true
			seen.erase("region_%d" % old)
	var voyage: Dictionary = found.get("voyage", {})
	if int(voyage.get("reached", 0)) >= 2:
		voyage["reached"] = int(voyage["reached"]) + 1
	var firsts := {}
	for key: String in found.get("boss_first", {}):
		var parts := key.split(":")
		if parts.size() == 3 and int(parts[1]) >= 2:
			parts[1] = str(int(parts[1]) + 1)
		firsts[":".join(parts)] = true
	if found.has("boss_first"):
		found["boss_first"] = firsts
	# 아키츠의 치료 장치를 지었으면 그보다 싼 무툴루스의 것도 지은 것으로 친다
	var works: Dictionary = found.get("works", {})
	if works.has("fountain_3"):
		works["fountain_4"] = true
	# 하던 탐사는 지금 있는 곳에서 이어진다
	if found.get("run") is Dictionary:
		_shift_run(found["run"])


## 저장된 탐사 안의 지역 번호와 구역 번호를 민다. 구역(room)과 문(exits)이 겹겹이 들어 있다
static func _shift_run(part: Variant) -> void:
	if part is Array:
		for item: Variant in part:
			_shift_run(item)
		return
	if not part is Dictionary:
		return
	if part.get("region") is int and part["region"] >= 2:
		part["region"] += 1
		if part.get("number") is int:
			part["number"] += 8
	if part.get("debt_due") is int and part["debt_due"] >= 2:
		part["debt_due"] += 1
	if part.get("bosses") is Array:
		part["bosses"] = part["bosses"].map(func(b: Variant) -> Variant: return b + 1 if b is int and b >= 2 else b)
	for key: Variant in part:
		_shift_run(part[key])


## 하던 탐사의 구역 번호. 지도는 저장된 것을 그대로 쓴다
static func _renumber(part: Variant) -> void:
	if part is Array:
		for item: Variant in part:
			_renumber(item)
	elif part is Dictionary:
		if part.get("region") is int and part.get("number") is int:
			part["number"] += EVENED[clampi(part["region"], 0, EVENED.size() - 1)]
		for key: Variant in part:
			_renumber(part[key])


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
