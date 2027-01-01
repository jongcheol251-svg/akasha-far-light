class_name Songs
extends RefCounted
## 주크박스에 꽂히는 곡의 이름과 어디에서 들을 수 있는지. 곡 이름은 임시다
##
## 새 곡을 넣는 법: 아래에 한 줄을 더한다. region은 지역 번호(탐사선은 -1), kind는 "field"(평소와 전투), "mid"(강적), "boss"(보스), "challenge"(챌린지 보스).
## 게임에서 한 번 들으면 저절로 찾은 것이 된다(Music이 hear를 부른다)

const ALL := {
	"ship": {"name": "별을 건너는 배", "region": -1, "kind": "ship"},
	"starfall": {"name": "네온 아래의 골목", "region": 0, "kind": "field"},
	"starfall_2": {"name": "잠들지 않는 고가도로", "region": 0, "kind": "field"},
	"starfall_3": {"name": "떨어진 별의 도시", "region": 0, "kind": "field"},
	"boss": {"name": "길을 막는 자들", "region": 0, "kind": "mid"},
	"boss_v_starfall": {"name": "역공의 신호", "region": 0, "kind": "boss"},
	"ohsone": {"name": "얕은 바다의 숨", "region": 1, "kind": "field"},
	"ohsone_2": {"name": "가라앉은 회랑", "region": 1, "kind": "field"},
	"ohsone_3": {"name": "물거품이 가는 길", "region": 1, "kind": "field"},
	"boss_ohsone": {"name": "그물에 걸린 그림자", "region": 1, "kind": "mid"},
	"boss_v_ohsone": {"name": "심해의 노래", "region": 1, "kind": "boss"},
	"mutulus": {"name": "숲의 맥박", "region": 2, "kind": "field"},
	"mutulus_2": {"name": "이끼 낀 이정표", "region": 2, "kind": "field"},
	"boss_mutulus": {"name": "나뭇가지 사이의 눈", "region": 2, "kind": "mid"},
	"boss_v_treant": {"name": "오래된 나무의 춤", "region": 2, "kind": "boss"},
	"boss_v_inquisitor": {"name": "심판의 미사", "region": 2, "kind": "boss"},
	"akitsu": {"name": "붉은 문 너머", "region": 3, "kind": "field"},
	"akitsu_2": {"name": "등불이 흐르는 강", "region": 3, "kind": "field"},
	"akitsu_3": {"name": "여우비", "region": 3, "kind": "field"},
	"boss_akitsu": {"name": "칼끝의 침묵", "region": 3, "kind": "mid"},
	"boss_v_vampires": {"name": "붉은 밤의 무도회", "region": 3, "kind": "boss"},
	"boss_v_fox": {"name": "꺼지지 않는 여우불", "region": 3, "kind": "boss"},
	"outer": {"name": "끝에서 부는 바람", "region": 4, "kind": "field"},
	"outer_2": {"name": "별의 무덤", "region": 4, "kind": "field"},
	"boss_outer": {"name": "이름 없는 별자리", "region": 4, "kind": "mid"},
	"boss_v_final": {"name": "먼 빛", "region": 4, "kind": "boss"},
	"boss_c_trinity": {"name": "세 개의 심장", "region": 0, "kind": "challenge"},
	"boss_c_crab": {"name": "심해 황제 행진곡", "region": 1, "kind": "challenge"},
	"boss_c_stag": {"name": "만월의 뿔", "region": 2, "kind": "challenge"},
	"boss_c_oni": {"name": "귀신의 술잔치", "region": 3, "kind": "challenge"},
	"boss_c_void": {"name": "해독되지 않은 노래", "region": 4, "kind": "challenge"},
}
const KINDS := {"ship": "탐사선", "field": "탐사하는 동안", "mid": "강적과의 전투", "boss": "보스와의 전투", "challenge": "챌린지 보스와의 전투"}


static func known(save: Save, title: String) -> bool:
	return title == "ship" or save.data["songs"].has(title)


## 지금 흐르는 곡을 적어 둔다. 처음 듣는 곡이면 true
static func hear(save: Save, title: String) -> bool:
	if not ALL.has(title) or known(save, title):
		return false
	save.data["songs"][title] = true
	return true


## 어느 지역의 곡인가. 가 보지 않은 지역의 이름은 말하지 않는다
static func place(title: String) -> String:
	var region: int = ALL[title]["region"]
	return KINDS[ALL[title]["kind"]] if region < 0 else "%s · %s" % [Regions.ALL[region]["name"], KINDS[ALL[title]["kind"]]]


## 골라 들을 수 있는 갈래의 이름. 하나뿐이면 빈 Array
static func parts(title: String) -> Array:
	if ALL.get(title, {}).get("kind", "") == "field":
		return ["평소", "전투"]
	var count := BossMusic.stages(title)
	if count < 2:
		return []
	return range(1, count + 1).map(func(step: int) -> String: return "%d단계" % step)


## 탐사선에 흐를 곡 [곡, 갈래]
static func lobby(save: Save) -> Array:
	var now: Dictionary = save.data["ship_song"]
	var title := str(now.get("title", "ship"))
	if not ALL.has(title) or not known(save, title):
		return ["ship", 0]
	return [title, clampi(int(now.get("part", 0)), 0, maxi(parts(title).size() - 1, 0))]


static func set_lobby(save: Save, title: String, part: int) -> void:
	if ALL.has(title) and known(save, title):
		save.data["ship_song"] = {"title": title, "part": part}


## 주크박스가 없던 때의 저장: 이미 다녀온 지역과 만난 보스의 곡은 찾은 것으로 친다
static func remember(data: Dictionary) -> void:
	for title: String in ALL:
		var region: int = ALL[title]["region"]
		if region < 0:
			continue
		var been: bool = int(data["stats"]["runs"]) > 0 if region == 0 else data["totals"].has("boss%d" % (region - 1))
		if ALL[title]["kind"] == "boss":
			been = BossMusic.ALL[title]["foes"].any(func(kind: String) -> bool: return data["album"]["foes"].has(kind))
		if been:
			data["songs"][title] = true
