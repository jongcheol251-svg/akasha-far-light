extends SceneTree
## 갈림길 지도의 규칙. 실행: Godot --headless --path game --script res://tests/run_map_tests.gd
## 지역마다 지도 1,000장을 만들어 막힌 길과 규칙 위반, 평균 횟수를 본다

const COUNT := 1000
var checks: int = 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok and failures.size() < 20:
		failures.append(what)


func _initialize() -> void:
	for region in Regions.LAST:
		_region(region)
	print("검사 %d개, 실패 %d개" % [checks, failures.size()])
	for text in failures:
		print("실패: ", text)
	quit(0 if failures.is_empty() else 1)


func _region(region: int) -> void:
	var data: Dictionary = Regions.ALL[region]
	var rows: int = data["rooms"]
	var met := {}
	var doors := {}
	var blue := 0.0
	var fights := 0.0
	for i in COUNT:
		var rng := RandomNumberGenerator.new()
		rng.seed = i + 1
		var wants := {"garden": region > 0, "fountain": i % 2 == 0, "sealed": i % 3 == 0}
		var map := RunMap.make(region, rng, wants)
		var nodes: Array = map["nodes"]
		var tag := "지역 %d 시드 %d " % [region, i + 1]
		var chance := RunMap.chances(map)
		_check(absf(chance[-1] - 1.0) < 0.001, tag + "모든 길이 보스에 닿음")
		_check(RunMap.reach(map, 0).size() == nodes.size(), tag + "모든 방에 갈 수 있음")
		_check(RunMap._fair(map, wants), tag + "중간 보스를 피하는 길과 필요한 방")
		_check(nodes[-1]["kind"] == "boss" and nodes[-1]["row"] == rows and nodes[-2]["kind"] == "shop" and nodes[-2]["width"] == 1, tag + "보스 앞은 상점")
		_check(nodes[0]["kind"] == ("empty" if data["first_empty"] else "fight"), tag + "첫 방")
		var kinds := {}
		for node: Dictionary in nodes:
			var next: Array = node["next"]
			kinds[node["kind"]] = kinds.get(node["kind"], 0) + 1
			_check(next.size() <= RunMap.MAX_DOORS and (next.size() >= 1 or node["kind"] == "boss"), tag + "문 1~3개")
			_check(node["row"] >= 3 or node["kind"] in ["fight", "empty"] and not node["skull"], tag + "처음 두 층은 보통 전투")
			_check(not node["skull"] or node["kind"] == "fight" and node["row"] >= 5, tag + "해골은 5번째부터")
			for id: int in next:
				_check(nodes[id]["row"] == node["row"] + 1, tag + "한 층씩")
				_check(not (node["kind"] in ["shop", "mid"] and nodes[id]["kind"] == node["kind"] and nodes[id]["width"] > 1), tag + "같은 특별한 방이 잇달아 나오지 않음")
			for other: Dictionary in nodes:
				if other["row"] == node["row"] and other["col"] > node["col"] and not next.is_empty():
					_check(next[-1] <= other["next"][0], tag + "선이 엇갈리지 않음")
			var p := chance[node["id"]]
			met[node["kind"]] = met.get(node["kind"], 0.0) + p / COUNT
			if node["skull"]:
				met["skull"] = met.get("skull", 0.0) + p / COUNT
			if node["row"] > 1 and node["row"] < rows - 2:
				doors[next.size()] = doors.get(next.size(), 0.0) + p / COUNT / (rows - 4)
			if node["kind"] == "fight" and node["id"] > 0:
				fights += p
				blue += p if node["blue"] else 0.0
		_check(kinds.get("garden", 0) == int(region > 0) and kinds.get("fountain", 0) == int(i % 2 == 0) and kinds["story"] == 1, tag + "한 번씩 있는 방")
		if i < 20:
			var again := RandomNumberGenerator.new()
			again.seed = i + 1
			_check(RunMap.make(region, again, wants) == map, tag + "같은 시드는 같은 지도")
	_check(absf(met["shop"] - 2.0) < 0.15, "지역 %d 상점 평균 2: %.2f" % [region, met["shop"]])
	# 짧은 무툴루스에는 중간 보스가 들어갈 줄이 적다
	_check(absf(met["mid"] - (1.0 if data["id"] == "mutulus" else RunRules.MAP_MIDS)) < 0.2, "지역 %d 중간 보스 평균: %.2f" % [region, met["mid"]])
	print("지역 %d 한 판 평균 %s\n  문 수 비율 %s, 파란 보상 %.2f" % [region, _round(met), _round(doors), blue / fights])


func _round(from: Dictionary) -> Dictionary:
	var out := {}
	for key: Variant in from:
		out[key] = snappedf(from[key], 0.01)
	return out
