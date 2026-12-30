class_name Drill
extends RefCounted
## 훈련장에서 고른 것: 모험가, 장비 형태, 유물, 개조 부품, 허수아비. 게임을 끌 때까지 기억하고 파일에는 적지 않는다.
## 이미 연 장비 형태를 고르면 탐사에도 그 장비로 나간다. 아직 열지 않은 형태는 여기서만 1단계로 써 본다

var hero: String = ""
## 유물 id → {rarity, level}
var relics: Dictionary = {}
## 모험가 → 고른 부품들
var parts: Dictionary = {}
## 아직 열지 않은 형태를 써 보는 중이면 모험가 → 형태
var trial: Dictionary = {}
## 허수아비가 공격하는가, 쓰러지는가. 내 체력이 저절로 차는가
var strikes: bool = false
var falls: bool = false
var mend: bool = true
## 고르는 화면을 한 번이라도 보았는가
var greeted: bool = false


static func found(save: Save, id: String) -> bool:
	return save.data["album"]["relics"].has(id)


static func parts_of(who: String) -> Array:
	return Upgrades.ALL.keys().filter(func(id: String) -> bool: return Upgrades.ALL[id]["hero"] == who)


# --- 장비 형태 ---

static func opened(save: Save, form: String) -> bool:
	return MetaRules.form_level(save, form) > 0 or form == Heroes.ALL[Heroes.FORMS[form]["hero"]]["forms"][0]


func form(save: Save) -> String:
	return trial.get(hero, MetaRules.form_of(save, hero))


## 바꾼 것을 저장에도 적어야 하면 참
func wear(save: Save, form: String) -> bool:
	if not opened(save, form):
		trial[hero] = form
		return false
	trial.erase(hero)
	MetaRules.open_first(save, hero)
	return MetaRules.equip_form(save, form)


# --- 유물 ---

func fits(id: String) -> bool:
	return Offers.fits(hero, Relics.ALL[id])


## 지금의 모험가에게 듣는 것만
func held() -> Array:
	return relics.keys().filter(fits)


func toggle(id: String, rarity: int, level: int) -> void:
	if relics.has(id):
		relics.erase(id)
	else:
		relics[id] = {"rarity": rarity, "level": level}


# --- 개조 부품 ---

func worn() -> Array:
	return parts.get(hero, [])


## 함께 쓸 수 없는 부품은 빠진다. 빠진 것을 돌려준다
func toggle_part(id: String) -> Array:
	var list: Array = parts.get_or_add(hero, [])
	if id in list:
		list.erase(id)
		return []
	var out := list.filter(func(other: String) -> bool: return other in Upgrades.ALL[id].get("excludes", []) or id in Upgrades.ALL[other].get("excludes", []))
	for other: String in out:
		list.erase(other)
	list.append(id)
	return out


# --- 붙이기 ---

## 고른 것을 모두 새로 붙인다
func dress(save: Save, mods: Mods) -> void:
	for source: String in ["form", "upgrade", "relic"]:
		mods.detach_source(source)
	mods.lit.clear()
	mods.fresh.clear()
	var worn_form := form(save)
	mods.attach("form", worn_form, {"level": maxi(MetaRules.form_level(save, worn_form), maxi(int(Heroes.FORMS[worn_form]["base"]), 1))})
	for id: String in worn():
		mods.attach("upgrade", id)
	for id: String in held():
		mods.attach("relic", id, {"rarity": relics[id]["rarity"], "level": relics[id]["level"]})
