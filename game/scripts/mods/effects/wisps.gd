extends ModEffect
## 초월(이스카제나): 쓰러뜨린 적의 영혼을 most명까지 곁에 두고(kill, hit은 each번마다), 1초마다 달려들게 하고(tick), 맞을 공격을 하나씩 대신 맞힌다(before_hurt)

const BEAT := 1.0


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var memory: Dictionary = entry["memory"]
	var held := int(memory.get("held", 0))
	var most := int(num(spec, "most", entry, 6.0))
	match String(spec["event"]):
		"kill":
			memory["held"] = mini(held + 1, most)
		"hit":
			memory["count"] = int(memory.get("count", 0)) + 1
			if int(memory["count"]) >= int(spec["each"]):
				memory["count"] = 0
				memory["held"] = mini(held + 1, most)
		"before_hurt":
			if held <= 0 or ctx.get("cancel", false):
				return
			ctx["cancel"] = true
			memory["held"] = held - 1
			game.hero.say("영혼이 막아 주었다", color_of(entry, spec).lightened(0.3), 17)
			RelicFx.area(game.feedback, "soul", game.hero.position, 1.4)
		"tick":
			if held <= 0:
				return
			if game.feedback.calm("beads", 0.12):
				game.feedback.voxel("beads", [held], color_of(entry, spec), game.hero.position + Vector3(0, 0.5, 0), fmod(mods.clock * 2.0, TAU), 0.16)
			if mods.clock < float(memory.get("next", 0.0)) and float(memory["next"]) - mods.clock <= BEAT:
				return
			memory["next"] = mods.clock + BEAT
			if nearest(game, game.hero.position, [], 12.0) != null:
				Mods._effect("arrows").run(mods, entry, {"do": "arrows", "count": held, "hit": spec["hit"]}, {"game": game, "pos": game.hero.position})
