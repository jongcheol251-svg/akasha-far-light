class_name EncounterBuilder
extends RefCounted
## 예산으로 물결을 짠다. 결과는 Waves가 읽는 모양: 물결[조[{적 이름: 수}]]. 이름 끝의 +는 정예, *는 중간 보스


static func budget(region: int, index: int, scale: float) -> float:
	return (RunRules.BUDGET + RunRules.BUDGET_STEP * index) * float(Regions.ALL[region]["budget"]) * scale


static func wave_count(amount: float) -> int:
	return 1 if amount < 7.0 else (2 if amount < 13.0 else 3)


## 이 구역에 나올 수 있는 적. 지역의 적이 아직 없으면 모든 적
static func pool(region: int, index: int) -> Array[String]:
	var out: Array[String] = []
	for kind: String in Foes.ALL:
		if (Foes.ALL[kind]["regions"] as Array).has(region + 1) and index >= Foes.ALL[kind].get("from", 1):
			out.append(kind)
	if out.is_empty():
		for kind: String in Foes.ALL:
			if Foes.ALL[kind].has("cost"):
				out.append(kind)
	return out


## wide: 한꺼번에 나오는 수의 배율, elites: 정예 확률에 더하는 값. 함께할 때 커진다(Party.SCALE)
static func build(region: int, index: int, scale: float, elite_min: int, rng: RandomNumberGenerator, wide: float = 1.0, elites: float = 0.0) -> Array:
	var total := budget(region, index, scale)
	var waves := wave_count(total)
	var kinds := pool(region, index)
	var data: Dictionary = Regions.ALL[region]
	var chance: float = data["elite"] + elites if index >= data["elite_from"] else 0.0
	var plan: Array = []
	for w in waves:
		var left := total / waves
		var picked: Array[String] = []
		var counts := {}
		while picked.size() < int(14 * wide):
			var fits := kinds.filter(func(k: String) -> bool:
				return Foes.ALL[k]["cost"] <= left + 0.001 and counts.get(k, 0) < ceili(Foes.ALL[k].get("max", 99) * wide))
			if fits.is_empty():
				break
			var kind: String = fits[rng.randi_range(0, fits.size() - 1)]
			var cost: float = Foes.ALL[kind]["cost"]
			counts[kind] = counts.get(kind, 0) + 1
			left -= cost
			var forced := elite_min > 0 and w == waves - 1
			if kind != "pod" and (forced or (rng.randf() < chance and left >= cost * (RunRules.ELITE_COST - 1.0))):
				left -= cost * (RunRules.ELITE_COST - 1.0)
				elite_min -= 1
				kind += "+"
			picked.append(kind)
		if picked.is_empty():
			picked.append(kinds[0])
		plan.append(group(picked, wide))
	return plan


## 한 번에 다 나오지 않게 조로 나눈다
static func group(picked: Array[String], wide: float = 1.0) -> Array:
	var groups: Array = [{}]
	var sum := 0.0
	for kind in picked:
		var cost: float = Foes.ALL[kind.trim_suffix("+")]["cost"]
		if sum > 0.0 and sum + cost > RunRules.GROUP_COST * wide + 0.001:
			groups.append({})
			sum = 0.0
		sum += cost
		groups[-1][kind] = groups[-1].get(kind, 0) + 1
	return groups


static func mid(region: int, rng: RandomNumberGenerator) -> Array:
	var mids: Array = Regions.ALL[region]["mids"]
	var picked: Variant = mids[rng.randi_range(0, mids.size() - 1)]
	var spec := {}
	for kind: String in picked if picked is Array else [picked]:
		spec[kind + "*"] = 1
	return [[spec]]


## pick: 지도에 정해 둔 조합 번호. 없으면 여기서 고른다
static func boss(region: int, rng: RandomNumberGenerator, pick: int = -1) -> Array:
	var sets: Array = Regions.ALL[region]["bosses"]
	var spec := {}
	for kind: String in sets[pick if pick >= 0 else rng.randi_range(0, sets.size() - 1)]:
		spec[kind] = 1
	return [[spec]]
