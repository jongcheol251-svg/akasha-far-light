extends ModEffect
## 잠깐 붙는 보정. id와 data(time 초, stats 등)를 붙인다. 값은 이 항목의 등급과 레벨로 미리 읽는다


func run(mods: Mods, entry: Dictionary, spec: Dictionary, _ctx: Dictionary) -> void:
	var data: Dictionary = spec["data"].duplicate(true)
	for stat: Dictionary in data.get("stats", []):
		for key: String in ["add", "flat", "mul"]:
			if stat.has(key):
				stat[key] = Mods.value(stat[key], entry)
	if data.has("time"):
		data["time"] = Mods.value(data["time"], entry)
	var id := "%s.%s" % [entry["id"], spec.get("id", "grant")]
	mods.detach("temp", id)
	mods.attach_data("temp", id, data)
