class_name Mates
extends Node3D
## 항구와 탐사선에 함께 서 있는 친구들. 자리는 Link가 알려 준 것을 이어 그리고, 내 자리를 Link에 알린다.
## 보이기만 할 뿐 부딪히거나 규칙에 끼어들지 않는다. 화면이 열려 전투가 멈춘 동안에도 움직인다

var game: Game
var link: Link
var side: String
## 번호 → {node, plain, dot, hero, walk}
var shown: Dictionary = {}


func _init(owner_game: Game, owner_link: Link, place: String) -> void:
	game = owner_game
	link = owner_link
	side = place


func _exit_tree() -> void:
	link.here("", Vector3.ZERO, 0.0)


func _process(delta: float) -> void:
	link.here(side, game.hero.position, Shapes.yaw(game.hero.facing))
	for id: int in shown.keys():
		if link.mates.get(id, {}).get("place", "") != side or link.party.find(id).get("hero", "") != shown[id]["hero"]:
			(shown[id]["node"] as Node3D).queue_free()
			shown.erase(id)
	for member in link.party.members:
		var id: int = member["id"]
		if id == link.me or link.mates.get(id, {}).get("place", "") != side:
			continue
		var at := link.mate_at(id)
		if at.is_empty():
			continue
		if not shown.has(id):
			_make(id, member["hero"])
		_draw_mate(shown[id], at, delta)


func _make(id: int, hero: String) -> void:
	var node := Node3D.new()
	add_child(node)
	var plain := Shapes.capsule(0.4, 1.6, Portraits.color(hero), Vector3(0, 0.8, 0))
	node.add_child(plain)
	shown[id] = {"node": node, "plain": plain, "dot": null, "hero": hero, "walk": 0.0}


func _draw_mate(mate: Dictionary, at: Array, delta: float) -> void:
	var node: Node3D = mate["node"]
	mate["walk"] += node.position.distance_to(at[0])
	node.position = at[0]
	var dots := game.stage != null and game.stage.active
	(mate["plain"] as Node3D).visible = not dots
	if dots and mate["dot"] == null:
		mate["dot"] = DotActor.still("lisha" if mate["hero"] == "lisha" else "hero_" + mate["hero"])
		node.add_child(mate["dot"])
	if mate["dot"] == null:
		return
	var dot: DotActor = mate["dot"]
	dot.visible = dots
	if dots:
		mate["still"] = 0.0 if at[2] else mate.get("still", 1.0) + delta
		var running: bool = mate["still"] < 0.09
		var sheet := "lisha" if mate["hero"] == "lisha" else "hero_%s" % mate["hero"]
		dot.place(at[0], at[1], "run" if running else "idle", DotActor.run_frame(sheet, mate["walk"]) if running else DotActor.idle_frame(sheet), game.camera_rig.camera, 1.0)


## 친구의 이름과 모험가의 색. 화면 밖에 있으면 화살표로 알린다
func draw(hud: Hud, size: Vector2, top: float) -> void:
	for id: int in shown:
		var member := link.party.find(id)
		if member.is_empty():
			continue
		var tone := Portraits.color(member["hero"]).lightened(0.35)
		var spot: Vector3 = (shown[id]["node"] as Node3D).position
		var at := hud._screen_pos(spot + Vector3(0, 2.2, 0))
		if not game.camera_rig.is_on_screen(spot):
			hud.edge_arrow(spot, size, tone, 11.0)
			at = Vector2(clampf(at.x, 120.0, size.x - 120.0), clampf(at.y, top + 20.0, size.y - 210.0))
		hud._text(at, member["name"], 18, tone)
