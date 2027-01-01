class_name Harm
extends RefCounted
## 한 사람이 잃은 체력의 장부: 지금 비어 있는 체력이 누구의 어느 공격 때문인지 적는다.
## 회복하면 모든 몫이 같은 비율로 줄어들므로, 쓰러졌을 때 남은 몫을 더하면 잃은 체력 전부가 된다.
## 보여 주기만 하고 규칙에는 쓰지 않는다. 저장하지도 않는다

## 공격(foes/attacks/)의 종류마다 화면에 적는 이름. 적의 값에 way가 있으면 그것을 쓴다
const WAYS := {"beam": "광선", "beats": "바닥 치기", "sortie": "삼기 출격", "zigzag": "옆걸음 돌진", "moonlit": "달빛 밖의 어둠", "carouse": "술판", "bells": "방울춤", "bloomfall": "독꽃", "bomb": "폭탄", "brand": "낙인", "burrow": "땅속 습격", "cage": "빛의 감옥", "censer": "향로 돌리기", "charge": "돌진",
	"crumble": "무너지는 제단", "edict": "칙령", "explode": "자폭", "fan": "휘두르기", "lanes": "줄지어 떨어지는 공격", "leap": "뛰어들기", "leash": "사슬", "link": "빛줄기", "logs": "통나무",
	"march": "바닥에서 솟는 공격", "meteors": "빛의 유성우", "mine": "지뢰", "penance": "벌", "pierce": "꿰뚫는 나무 기둥", "planet": "거대한 행성", "pull": "끌어당기는 별", "raise": "떨어지는 바위", "ricochet": "튕기는 도끼",
	"ring": "퍼지는 고리", "sextant": "돌아가는 심판", "safe": "방 전체를 덮는 공격", "shot": "탄", "slam": "내리찍기", "snake": "물뱀", "split": "분신", "tide": "해일", "torii": "도리이 행렬", "twins": "분신", "vanish": "기습", "verdict": "심판의 저울",
	"antler": "솟는 뿔", "maw": "귀면", "boulder": "던진 바위", "rampage": "난동", "stride": "거대한 발자국", "hundred": "도깨비불", "tag": "귀신 술래", "night": "밤의 발톱", "parade": "요괴 행렬",
	"hands": "공허의 손", "orrery": "도는 별", "stasis": "멈춘 어둠", "rewind": "되감기는 발자취", "spiral": "나선 팔", "devour": "빨려 드는 잔해", "tears": "찢어진 틈", "volley": "주고받는 망치", "whirl": "회전 공격"}
const LOOKS := {"spear": "던진 창", "disc": "고리칼"}
## 지형의 장치(gimmicks/)와 함정(TerrainMaker.TRAPS)
const PLACES := {"giant": "지즈 기체의 로켓 주먹", "flood": "밀물", "bombing": "폭격", "planetfall": "떨어지는 행성", "wrath": "가시 기둥", "eruption": "용암 분출", "bloom": "비명꽃", "root": "큰 나무의 뿌리", "well": "중력 우물",
	"belt": "운반대", "drift": "떠도는 바닥", "crumble": "무너지는 제단", "vents": "화염구", "geyser": "물기둥"}
## 스스로 장판을 뿌리는 정예의 특성(affix.gd)
const SPILLS: Array[String] = ["spray", "spore", "ember"]
const OWN := "스스로 쓴 체력"
const OLD := "이전 구역에서 잃은 체력"
const LEAST := 0.05

## "이름\n공격" → 아직 채우지 못한 체력
var parts: Dictionary = {}
var _hp: float = -1.0
## 방금 유물이나 긴급 소생으로 그 자리에서 일어섰다(Hero._check_death가 적는다)
var risen: bool = false
## 마지막으로 쓰러졌을 때의 것: cause [이름, 공격], blow(마지막 공격에 잃은 체력), all, parts [[이름, 공격, 체력], …] 큰 차례로
var ended: Dictionary = {}


# --- 누구의 공격인가 ---

## 지금 움직이는 것(Game.cause: 적 하나 또는 [이름, 공격])과 때린 적으로 [이름, 공격]을 정한다
static func label(now: Variant, attacker: Object = null, tags: Array[String] = []) -> Array:
	var out: Array = []
	if now is Array:
		out = now
	elif is_instance_valid(now) and now is Enemy:
		out = [name_of(now), way_of(now)]
	if not out.is_empty():
		return out
	if is_instance_valid(attacker) and attacker is Enemy:
		return [name_of(attacker as Enemy), way_of(attacker as Enemy)]
	if tags.has("fall"):
		return ["추락", ""]
	if tags.has("trap"):
		return ["용암" if tags.has("fire") else "함정", ""]
	return ["적이 남긴 공격", ""]


static func name_of(enemy: Enemy) -> String:
	if enemy is Boss:
		return String((enemy as Boss).data["name"])
	return String(BodenLines.NAMES.get(BodenLines._kind(enemy), "정체를 알 수 없는 적"))


static func way_of(enemy: Enemy) -> String:
	if enemy is Robot:
		return "내려치기"
	if enemy is Drone:
		return "탄"
	if not enemy is Foe or (enemy as Foe).current == null:
		return ""
	var spec := (enemy as Foe).current.spec
	if spec.has("way"):
		return spec["way"]
	return LOOKS.get(spec.get("look", ""), WAYS.get(spec["type"], ""))


## 상태 이상이 준 피해: 건 적의 이름과 상태 이상의 이름
static func ailment(target: Actor, id: String) -> Array:
	var title := String(Status.DEFS[id]["name"]).strip_edges()
	if id == "sunk":
		return ["깊은 물", ""]
	var from: Array = target.statuses.get(id, {}).get("cause", [])
	return [title, ""] if from.is_empty() else [from[0], title]


static func words(cause: Array) -> String:
	return String(cause[0]) if String(cause[1]) == "" else "%s (%s)" % [cause[0], cause[1]]


# --- 장부 ---

## 마지막으로 적은 뒤에 저절로 바뀐 만큼을 맞춘다: 늘었으면 회복, 줄었으면 스스로 쓴 것
func sync(hp: float, most: float) -> void:
	if _hp < 0.0:
		# 이어서 하거나 도중에 합류한 판: 이미 비어 있던 체력
		if most - hp > LEAST:
			_add(OLD + "\n", most - hp)
	elif hp < _hp - LEAST:
		_add(OWN + "\n", _hp - hp)
	elif hp > _hp + LEAST:
		var sum := total()
		var rest := maxf(sum - (hp - _hp), 0.0) if hp < most - LEAST else 0.0
		for key: String in parts.keys():
			parts[key] *= rest / maxf(sum, LEAST)
			if parts[key] < LEAST:
				parts.erase(key)
	_hp = hp


## 공격 하나가 지나갔다. before는 맞기 전의 체력. 이 공격에 쓰러졌으면(되살아났어도) 참
func struck(hero: Hero, cause: Array, before: float) -> bool:
	var fell := hero.dead or risen
	risen = false
	var lost := before if fell else before - hero.hp
	if lost > LEAST:
		_add("%s\n%s" % [cause[0], cause[1]], lost)
	_hp = 0.0 if fell else hero.hp
	if fell:
		_close(cause, lost)
		sync(hero.hp, hero.max_hp())
	elif lost < -LEAST:
		# 막으면서 회복했다
		_hp = before
		sync(hero.hp, hero.max_hp())
	return fell


## 새 구역으로 들어왔다. 앞 구역의 것은 한 줄로 모은다
func next_room(hp: float, most: float) -> void:
	sync(hp, most)
	var sum := total()
	parts.clear()
	if sum > LEAST:
		_add(OLD + "\n", sum)


func total() -> float:
	var out := 0.0
	for key: String in parts:
		out += parts[key]
	return out


func _add(key: String, amount: float) -> void:
	parts[key] = float(parts.get(key, 0.0)) + amount


func _close(cause: Array, blow: float) -> void:
	var list: Array = []
	for key: String in parts:
		list.append([key.get_slice("\n", 0), key.get_slice("\n", 1), parts[key]])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	ended = {"cause": cause, "blow": blow, "all": total(), "parts": list}


## 큰 것부터 most줄. 넘치면 나머지를 '그 밖'으로 모은다
func top(most: int) -> Array:
	var list: Array = ended.get("parts", [])
	if list.size() <= most:
		return list
	var rest := 0.0
	for item: Array in list.slice(most - 1):
		rest += item[2]
	return list.slice(0, most - 1) + [["그 밖", "", rest]]
