extends ModEffect
## 계약의 적 강화. what: boss(첫 지역부터 show의 a곳의 보스), mid(중간 보스), elite(정예가 특성 단계개를 얻음) # 자체

const PERKS: Array[String] = ["swift", "quick", "strong", "plated"]


func run(mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var game: Game = ctx["game"]
	var target: Enemy = ctx["target"]
	var director := game.host as RunDirector
	match spec["what"]:
		"boss":
			if director == null or not target.is_boss or director.state.region >= int(Mods.value("a", entry)):
				return
			# 두 번째 체력 막대부터는 체력만 다시 올린다
			if not ctx.has("phase"):
				_scale(target, 1.15)
			elif int(ctx["phase"]) != 0:
				return
			target.max_hp *= 1.2
			target.hp = target.max_hp
		"mid":
			if not (target is Foe and (target as Foe).data.get("mid_boss", false)):
				return
			_scale(target, 1.2)
			target.max_hp *= 1.25
			target.hp = target.max_hp
			_plate(target, 0.25)
		"elite":
			if not target.elite:
				return
			var pool := PERKS.duplicate()
			for i in mini(entry["level"], pool.size()):
				match pool.pop_at(mods.rng.randi_range(0, pool.size() - 1)):
					"swift":
						target.speed *= 1.3
					"quick":
						target.pace *= 1.2
					"strong":
						target.power *= 1.25
					"plated":
						_plate(target, 0.5)


func _scale(target: Enemy, amount: float) -> void:
	target.speed *= amount
	target.pace *= amount
	target.power *= amount


## 방어구를 체력의 ratio만큼 더한다
func _plate(target: Enemy, ratio: float) -> void:
	target.armor += target.max_hp * ratio
	target.max_armor += target.max_hp * ratio
