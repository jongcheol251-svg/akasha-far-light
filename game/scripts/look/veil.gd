class_name Veil
extends RefCounted
## 이펙트의 흐림(설정 화면). 내 이펙트와 동료의 이펙트를 따로 흐리거나 끈다. 겉모습만 바꾸고 규칙은 그대로다.
## 적의 공격 예고, 적의 이펙트, 던진 방패나 정령처럼 자리를 알아야 하는 것은 흐리지 않는다

## 얼마나 또렷한가: 1이면 그대로, 0이면 보이지 않는다
static var own: float = 1.0
static var mates: float = 1.0
## 내가 막는 쪽은 이펙트를 꺼도 이만큼은 보인다
const GUARD_LEAST := 0.35


static func apply(settings: Dictionary) -> void:
	own = _clear(settings["fx_dim"]) if settings["fx"] else 0.0
	mates = _clear(settings["mate_fx_dim"]) if settings["mate_fx"] else 0.0


## 조각이 겹쳐 보이므로 고른 것보다 조금 더 옅게 해야 눈에는 고른 만큼으로 보인다
static func _clear(dim: float) -> float:
	return pow(clampf(1.0 - dim, 0.1, 1.0), 1.5)


## who의 이펙트가 이 화면에서 얼마나 또렷한가. who가 없으면 적과 방의 것이다
static func of(who: Seat, game: Game) -> float:
	return 1.0 if who == null else (own if who == game.me else mates)


## node와 그 아래의 모든 그림을 흐린다. 바뀌었을 때만 훑는다. again이면 아래 그림이 새로 짜였을 수 있어 다시 훑는다
static func put(node: Node3D, clear: float, again: bool = false) -> void:
	if node == null or (float(node.get_meta("clear", 1.0)) == clear and (clear == 1.0 or not again)):
		return
	node.set_meta("clear", clear)
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).transparency = 1.0 - clear
	for child: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		child.transparency = 1.0 - clear


## 모험가의 막기, 결계, 탄과 유물 장판. 화면이 있을 때 Stage가 매번 부른다
static func dress(game: Game) -> void:
	for who in game.seats:
		var clear := of(who, game)
		var hero := who.hero
		put(hero._guard, maxf(clear, GUARD_LEAST) if who == game.me else clear, true)
		put(hero._e_ring, clear)
		put(hero._streak, clear)
		for shot in hero.shots:
			put(shot, clear, true)
		_cover(hero, clear if who != game.me else maxf(clear, GUARD_LEAST))
		if hero.has_meta("aura") and is_instance_valid(hero.get_meta("aura")):
			put(hero.get_meta("aura"), clear, true)
	for zone in game.zones:
		if zone.spec.get("foes", false) and not zone.spec.get("lisha", false) and not zone.spec.get("tags", []).has("trap"):
			put(zone, of(zone.by, game), true)


## 모험가에게 붙어 있는 이펙트(덩굴, 떠다니는 검, 번개, 분신, 드론)도 함께 흐린다. 그때그때 생기므로 이름을 적지 않고 모두 훑는다.
## 모험가의 몸과 그림, 표시는 남긴다
static func _cover(hero: Hero, clear: float) -> void:
	if clear == 1.0 and not hero.has_meta("covered"):
		return
	hero.set_meta("covered", true)
	for child in hero.get_children():
		if child is Node3D and (child as Node3D).visible and not child is DotActor and child != hero._body and child != hero._e_ring:
			put(child, clear, true)
	if clear == 1.0:
		hero.remove_meta("covered")
