extends ModEffect
## 기술의 재사용 대기를 줄인다. slot(q, e, both), amount(초), ratio(지금 남은 것의 비율).
## 둘 다 없으면 다음에 생기는 대기를 통째로 없앤다(한 번 더 쓰기)


func run(_mods: Mods, entry: Dictionary, spec: Dictionary, ctx: Dictionary) -> void:
	var hero: Hero = ctx["game"].hero
	if not spec.has("amount") and not spec.has("ratio"):
		hero.q_again = 6.0
		return
	var amount := num(spec, "amount", entry)
	var ratio := 1.0 - num(spec, "ratio", entry)
	if spec["slot"] != "e":
		hero.q_cooldown = maxf(hero.q_cooldown * ratio - amount, 0.0)
	if spec["slot"] != "q":
		hero.e_cooldown = maxf(hero.e_cooldown * ratio - amount, 0.0)
