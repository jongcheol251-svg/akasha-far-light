class_name BossRewards
extends RefCounted
## 보스를 이긴 보상. 인물과 위험도마다 첫 번째는 귀한 재화, 그 뒤는 기록 조각


static func grant(save: Save, state: RunState, region: int) -> Array[String]:
	var data: Dictionary = Regions.ALL[region]
	var key := "%s:%d:%d" % [state.hero, region, state.heat]
	var out: Array[String] = []
	# 첫 보상은 위험도 0~20까지
	if state.heat <= 20 and not save.data["boss_first"].has(key):
		save.data["boss_first"][key] = true
		save.gain(data["boss_first"], 1)
		out.append("%s 1" % Save.CURRENCIES[data["boss_first"]])
	else:
		save.gain("shard", data["boss_shard"])
		out.append("기록 조각 %d" % data["boss_shard"])
	if save.data["works"].has("boss_parts"):
		save.gain("part", data["boss_part"])
		out.append("부품 %d" % data["boss_part"])
	return out
