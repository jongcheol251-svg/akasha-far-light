extends ModEffect
## 초월(체셔): 패를 한 장 뒤집어 넷 가운데 하나가 일어난다. heal(하트), hit(다이아), spade(스페이드), 클로버는 대기시간. 같은 무늬가 잇달아 나오지 않는다

const SUITS := ["하트!", "다이아!", "클로버!", "스페이드!"]
const CLOVER := 4.0


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var memory: Dictionary = entry["memory"]
	var suit := (int(memory.get("suit", -1)) + mods.rng.randi_range(1, 3)) % 4 if memory.has("suit") else mods.rng.randi_range(0, 3)
	memory["suit"] = suit
	var here := {"game": game, "pos": game.hero.position}
	game.hero.say(SUITS[suit], Color(1.0, 0.45, 0.5) if suit < 2 else Color(0.8, 0.8, 1.0), 22)
	match suit:
		0:
			game.hero.heal(num(spec, "heal", entry))
		1:
			Mods._effect("arrows").run(mods, entry, {"do": "arrows", "count": 8, "hit": spec["hit"]}, here)
		2:
			Mods._effect("refund").run(mods, entry, {"do": "refund", "slot": "both", "amount": CLOVER}, here)
		3:
			Mods._effect("area").run(mods, entry, {"do": "area", "radius": 5.0, "hit": spec["spade"]}, here)
