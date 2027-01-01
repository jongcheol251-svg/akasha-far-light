extends SceneTree
## 임시 인형(tools/doll.gd)과 최종 인형(tools/fine_doll.gd)을 8방향 도트 그림으로 굽는다. 창이 필요하므로 --headless 없이 실행한다.
## 실행: Godot --path game --script res://tools/bake_dots.gd -- 이름의 앞부분(여럿 가능) | all   → assets/dots/이름.png와 scripts/look/dot_sheets.gd
## 새 인형은 studio/modeling/out/<이름>에서 찾는다: hero_boden → boden, lisha와 lisha_bare → lisha, katana_mid → katana(크기만 키움)
## 가로 8칸은 방향(+Z에서 45도씩), 세로는 동작

const PER_METER := 32.0
const PITCH := 38.0
## 4등신 새 그림(2026-12-28 제안 채택): 더 촘촘하고 더 낮은 각도에서 본다
const TALL_PER_METER := 40.0
const TALL_PITCH := 20.0
## 새 인형이 오는 곳. 여기에 이름이 있으면 LIST의 옛 인형 대신 이것을 굽는다
const NEW := "studio/modeling/out"
const HERO := [["idle", 2], ["run", 6], ["slash_a", 3], ["slash_b", 3], ["smash", 3], ["guard", 1], ["throw", 2], ["dash", 1], ["leap", 1], ["hurt", 1], ["burst", 1]]
## 최종 도트의 장수(art-production.md 5절). 장면이 언제 바뀌는지는 Hero.pose()가 정한다
const FINE := [["idle", 4], ["run", 8], ["slash_a", 4], ["slash_b", 4], ["smash", 5], ["guard", 3], ["throw", 3], ["dash", 2], ["leap", 2], ["burst", 4], ["hurt", 1], ["down", 3]]
const PERSON := [["idle", 2]]
const FOE := [["idle", 1], ["run", 4], ["windup", 1], ["strike", 1]]
## 이름, 만드는 함수, 인자, 동작, 크기, 옆으로 뻗는 반지름, 키
const LIST := [
	["lisha", "fine_lisha", [true], FINE, 1.0, 1.65, 1.9], ["lisha_bare", "fine_lisha", [false], FINE, 1.0, 1.65, 1.9],
	["hero_boden", "make_hero", ["boden"], HERO, 1.0, 1.2, 1.95], ["hero_sirius", "studio/modeling/out/sirius", [null], FINE, 1.0, 1.65, 1.9],
	["hero_bryn", "make_hero", ["bryn"], HERO, 1.0, 1.7, 2.1], ["hero_baekha", "make_hero", ["baekha"], HERO, 1.0, 1.4, 2.1],
	["hero_rubelia", "make_hero", ["rubelia"], HERO, 1.0, 1.4, 2.1], ["hero_louis", "make_hero", ["louis"], HERO, 1.0, 1.9, 2.0],
	["hero_robin", "make_hero", ["robin"], HERO, 1.0, 1.2, 2.0], ["hero_florain", "make_hero", ["florain"], HERO, 1.0, 1.35, 2.0],
	["hero_cheshire", "studio/modeling/out/cheshire", [null], FINE, 1.0, 1.65, 1.9],
	["hero_iskazena", "studio/modeling/out/iskazena", [true], FINE, 1.0, 1.65, 1.9], ["hero_iskazena_bare", "studio/modeling/out/iskazena", [false], FINE, 1.0, 1.65, 1.9],
	["spirit_onyx", "make_beast", [Color(0.16, 0.36, 0.72), Color(0.45, 0.85, 1.0), "dog"], FOE, 1.0, 0.95, 1.1],
	["spirit_pebbles", "make_beast", [Color(0.55, 0.4, 0.28), Color(0.95, 0.72, 0.4), "bear"], FOE, 1.0, 1.1, 1.3],
	["spirit_volt", "make_beast", [Color(0.25, 0.7, 1.0), Color(0.75, 1.0, 1.0), "fox"], FOE, 0.8, 0.85, 1.1],
	["robot", "make_robot", [], FOE, 1.0, 0.95, 1.5], ["drone", "make_drone", [], FOE, 1.0, 0.95, 1.4], ["pod", "make_pod", [], FOE, 1.0, 1.1, 2.3],
	["sawbug", "make_sawbug", [], FOE, 1.0, 0.75, 1.4], ["sawbug_mid", "make_sawbug", [], FOE, 1.8, 1.3, 2.4],
	["turret", "make_turret", [], FOE, 1.0, 1.15, 1.4], ["turret_mid", "make_turret", [], FOE, 1.6, 1.8, 2.1],
	["sirius", "make_person", [Color(0.93, 0.95, 1.0), Color(0.26, 0.28, 0.4), Color(1.0, 0.62, 0.15)], PERSON, 1.0, 0.6, 1.8],
	["bryn", "make_person", [Color(0.14, 0.12, 0.18), Color(0.28, 0.13, 0.32), Color(0.72, 0.35, 1.0), "bryn"], PERSON, 1.0, 0.6, 1.8],
	["traveller", "make_person", [Color(0.55, 0.42, 0.3), Color(0.42, 0.44, 0.36), Color(0.9, 0.78, 0.5)], PERSON, 1.0, 0.6, 1.8],
	["cook", "make_person", [Color(0.36, 0.22, 0.16), Color(0.86, 0.84, 0.78), Color(0.95, 0.45, 0.2), "cook"], PERSON, 1.0, 0.6, 1.95],
	["crab", "make_crab", [], FOE, 1.0, 1.35, 1.2], ["crab_mid", "make_crab", [], FOE, 1.5, 2.05, 1.8], ["corpse", "make_corpse", [], FOE, 1.0, 0.95, 1.9],
	["spirit", "make_spirit", [], FOE, 1.0, 0.85, 1.8], ["seeker", "make_seeker", [], FOE, 1.0, 1.0, 2.3], ["seeker_mid", "make_seeker", [], FOE, 1.5, 1.5, 3.4],
	["leviathan", "make_leviathan", [], FOE, 1.0, 3.0, 5.4],
	["serpent_mystic", "make_mystic", [], FOE, 1.0, 2.2, 3.9], ["serpent_head", "make_serpent_head", [], FOE, 1.0, 1.2, 2.5],
	["navigator", "make_person", [Color(0.82, 0.82, 0.84), Color(0.2, 0.3, 0.5), Color(0.92, 0.75, 0.35), "navigator"], PERSON, 1.0, 0.6, 1.95],
	["katana", "make_katana", [], FOE, 1.0, 1.5, 1.9], ["katana_mid", "make_katana", [], FOE, 1.5, 2.2, 2.8],
	["guard", "make_guard", [], FOE, 1.0, 1.3, 2.3], ["guard_mid", "make_guard", [], FOE, 1.5, 1.95, 3.4],
	["sniper", "make_sniper", [], FOE, 1.0, 1.6, 1.8], ["vampire", "make_vampire", [], FOE, 1.0, 1.05, 2.1], ["vamp_bat", "make_bat", [], FOE, 1.0, 0.95, 1.4],
	["pack_spear", "make_spear", [], FOE, 1.0, 2.5, 3.0], ["pack_axe", "make_axe", [], FOE, 1.0, 2.5, 3.2],
	["priest", "make_priest", [], FOE, 1.0, 1.0, 2.6], ["priest_mid", "make_priest", [], FOE, 1.5, 1.5, 3.9],
	["angel", "make_angel", [], FOE, 1.0, 1.6, 2.8], ["angel_mid", "make_angel", [], FOE, 1.5, 2.4, 4.2],
	["devourer", "make_devourer", [], FOE, 1.0, 1.05, 2.3],
	["mote", "make_mote", [], FOE, 1.0, 0.7, 1.4], ["light_source", "make_light", [], FOE, 1.0, 2.6, 4.0], ["light_awake", "make_light_awake", [], FOE, 1.0, 3.5, 5.4],
	["linker", "make_linker", [], FOE, 1.0, 0.85, 2.0], ["miner", "make_miner", [], FOE, 1.0, 0.95, 1.5], ["satellite", "make_satellite", [], FOE, 1.0, 1.35, 1.9],
	["jelly", "make_jelly", [], FOE, 1.0, 0.95, 1.8], ["harpooner", "make_harpooner", [], FOE, 1.0, 1.75, 2.0],
	["drummer", "make_drummer", [], FOE, 1.0, 1.15, 2.0], ["chakram", "make_chakram", [], FOE, 1.0, 1.0, 1.9],
	["mirror", "make_mirror", [], FOE, 1.0, 1.15, 1.95], ["starfire", "make_starfire", [], FOE, 1.0, 1.05, 1.7], ["star_seed", "make_seed", [], FOE, 1.0, 0.75, 1.0],
	["hornhare", "make_hornhare", [], FOE, 1.0, 0.75, 1.3], ["mandrake", "make_mandrake", [], FOE, 1.0, 0.85, 1.7], ["yateveo", "make_yateveo", [], FOE, 1.0, 1.35, 2.2],
	["cockatrice", "make_cockatrice", [], FOE, 1.0, 1.35, 1.9], ["cockatrice_mid", "make_cockatrice", [], FOE, 1.5, 2.0, 2.8], ["inquisitor", "make_inquisitor", [], FOE, 1.0, 1.3, 2.3],
	["griffin", "make_griffin", [], FOE, 1.0, 2.1, 2.2], ["griffin_mid", "make_griffin", [], FOE, 1.4, 2.9, 3.0], ["sapling", "make_sapling", [], FOE, 1.0, 0.75, 1.4],
	["elder_treant", "make_treant", [], FOE, 1.0, 2.6, 4.7], ["grand_inquisitor", "make_grand_inquisitor", [], FOE, 1.0, 1.7, 3.6],
	["raider_red", "make_raider", [0], FOE, 1.0, 2.6, 3.2], ["raider_blue", "make_raider", [1], FOE, 1.0, 2.2, 3.4], ["raider_green", "make_raider", [2], FOE, 1.0, 1.9, 3.2],
	["grand_inquisitor_2", "studio/modeling/out/grand_inquisitor_2", [null], FOE, 1.0, 2.0, 3.0],
	["trooper", "studio/modeling/out/trooper", [null], FOE, 1.0, 2.0, 3.0],
	["merc_spear", "studio/modeling/out/merc_spear", [null], FOE, 1.0, 2.0, 3.0],
	["merc_axe", "studio/modeling/out/merc_axe", [null], FOE, 1.0, 2.0, 3.0],
	["vamp_lady", "studio/modeling/out/vamp_lady", [null], FOE, 1.0, 2.0, 3.0],
	["vamp_lord", "studio/modeling/out/vamp_lord", [null], FOE, 1.0, 2.0, 3.0],
	["vamp_lady_beast", "studio/modeling/out/vamp_lady_beast", [null], FOE, 1.0, 2.0, 3.0],
	["vamp_lord_beast", "studio/modeling/out/vamp_lord_beast", [null], FOE, 1.0, 2.0, 3.0],
	["fox_miko", "studio/modeling/out/fox_miko", [null], FOE, 1.0, 2.0, 3.0],
	["light_blade", "studio/modeling/out/light_blade", [null], FOE, 1.0, 2.0, 3.0],
	["light_eye", "studio/modeling/out/light_eye", [null], FOE, 1.0, 2.0, 3.0],
	["light_core", "studio/modeling/out/light_core", [null], FOE, 1.0, 2.0, 3.0],
	["trinity", "studio/modeling/out/trinity", [null], FOE, 1.0, 2.0, 3.0],
	["trinity_2", "studio/modeling/out/trinity_2", [null], FOE, 1.0, 2.0, 3.0],
	["trinity_core", "studio/modeling/out/trinity_core", [null], FOE, 1.0, 2.0, 3.0],
	["trinity_wing", "studio/modeling/out/trinity_wing", [null], FOE, 1.0, 2.0, 3.0],
	["trinity_arm", "studio/modeling/out/trinity_arm", [null], FOE, 1.0, 2.0, 3.0],
	["trinity_leg", "studio/modeling/out/trinity_leg", [null], FOE, 1.0, 2.0, 3.0],
	["emperor_crab", "studio/modeling/out/emperor_crab", [null], FOE, 1.0, 2.0, 3.0],
	["emperor_crab_2", "studio/modeling/out/emperor_crab_2", [null], FOE, 1.0, 2.0, 3.0],
	["forest_stag", "studio/modeling/out/forest_stag", [null], FOE, 1.0, 2.0, 3.0],
	["forest_stag_2", "studio/modeling/out/forest_stag_2", [null], FOE, 1.0, 2.0, 3.0],
	["oni_boss", "studio/modeling/out/oni_boss", [null], FOE, 1.0, 2.0, 3.0],
	["oni_boss_2", "studio/modeling/out/oni_boss_2", [null], FOE, 1.0, 2.0, 3.0],
	["void_god", "studio/modeling/out/void_god", [null], FOE, 1.0, 2.0, 3.0],
	["void_god_2", "studio/modeling/out/void_god_2", [null], FOE, 1.0, 2.0, 3.0],
	["crab_young", "studio/modeling/out/crab_young", [null], FOE, 1.0, 2.0, 3.0],
	["stag_ghost", "studio/modeling/out/stag_ghost", [null], FOE, 1.0, 2.0, 3.0],
]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := "class_name DotSheets\nextends RefCounted\n## tools/bake_dots.gd가 만든 파일. 손으로 고치지 않는다.\n## cell: 한 칸의 픽셀, middle: 그림의 가운데가 발에서 얼마나 위인가(화면 위쪽으로, m), per: 1m의 픽셀, top: 서 있을 때 발에서 맨 위까지(화면 위쪽으로, m), rows: 동작 → [첫 줄, 장면 수]\n\nconst ALL := {\n"
	var only := OS.get_cmdline_user_args()
	if only.is_empty():
		print("구울 이름을 적는다. 예: -- lisha (모두 굽기는 -- all)")
		quit(1)
		return
	for item: Array in LIST:
		var info: Dictionary = DotSheets.ALL.get(item[0], {})
		if "all" in only or Array(only).any(func(a: String) -> bool: return String(item[0]).begins_with(a)) or info.is_empty():
			info = await _one(item)
		out += "\t\"%s\": {\"cell\": Vector2i%s, \"middle\": %.3f, \"per\": %.1f, \"top\": %.3f, \"rows\": %s},\n" % [item[0], info["cell"], info["middle"], info["per"], info["top"], JSON.stringify(info["rows"]).replace(":", ": ").replace(",", ", ").replace(".0", "")]
	var file := FileAccess.open("res://scripts/look/dot_sheets.gd", FileAccess.WRITE)
	file.store_string(out + "}\n")
	file.close()
	quit()


## 서 있는 첫 장면에서 발부터 맨 위까지. 체력 막대를 그 위에 둔다
static func top_of(image: Image, cell: Vector2i, middle: float, per: float, row: int) -> float:
	var used := image.get_region(Rect2i(0, row * cell.y, cell.x * 8, cell.y)).get_used_rect()
	return (cell.y * 0.5 - used.position.y) / per + middle


## 그 그림의 새 인형이 있는 폴더. 없으면 빈 글
static func fresh(title: String) -> String:
	var name := title.trim_prefix("hero_").trim_suffix("_mid").trim_suffix("_bare")
	var where := NEW.path_join(name)
	var full := ProjectSettings.globalize_path("res://").path_join("..").path_join(where).simplify_path()
	for file: String in ["doll.gd", "doll.glb"]:
		if FileAccess.file_exists(full.path_join(file)):
			var doll: Object = FineModel.doll(where)
			# 옛 3등신으로 만든 인형은 새 인형으로 치지 않는다
			var ok: bool = doll is FineFoe or (doll is FineHero and doll.tall)
			if doll != null:
				doll.free()
			return where if ok else ""
	return ""


## 한 이름을 굽고 그 그림의 정보를 돌려준다
func _one(item: Array) -> Dictionary:
	var where := fresh(item[0])
	var moves: Array = item[3]
	var wide: float = item[5]
	var tall: float = item[6]
	var per := PER_METER
	var pitch := PITCH
	if where != "":
		var probe := FineModel.doll(where)
		var room: Vector2 = probe.room() if probe.has_method("room") else Vector2(1.7, 2.3)
		moves = FineFoe.MOVES if probe is FineFoe else FINE
		probe.free()
		wide = room.x * float(item[4])
		tall = room.y * float(item[4])
		per = TALL_PER_METER
		pitch = TALL_PITCH
	var lean := deg_to_rad(pitch)
	var middle := tall * 0.5
	var cell := cell_of(wide, tall, pitch, per)
	var rows := {}
	var count := 0
	for action: Array in moves:
		rows[action[0]] = [count, action[1]]
		count += action[1]
	var image: Image
	if where != "":
		image = final(where, item, cell, count)
		if image == null:
			image = await BakeFine.sheet(root, maker(where, item[2][0] if not item[2].is_empty() else null, float(item[4])), cell, middle, moves, pitch, per, true)
	elif item[3] == FINE:
		image = await _fine(item, cell, middle)
	else:
		image = await _sheet(item, cell, middle, count)
	image.save_png("res://assets/dots/%s.png" % item[0])
	print(item[0], " ", cell, " ", image.get_size(), " 새 인형" if where != "" else "")
	return {"cell": cell, "middle": middle * cos(lean), "per": per, "top": top_of(image, cell, middle * cos(lean), per, rows["idle"][0]), "rows": rows}


static func maker(where: String, variant: Variant, size: float = 1.0) -> Callable:
	return func(action: String, n: int, count: int) -> FineDoll:
		var doll := FineModel.doll(where)
		doll.start(variant, action, n, count)
		doll.scale = Vector3.ONE * size
		return doll


## 손으로 다듬은 그림(final.png, 방패 없는 리샤는 final_bare.png)이 있으면 인형을 굽지 않고 그것을 쓴다
static func final(where: String, item: Array, cell: Vector2i, count: int) -> Image:
	var title := "final_bare.png" if String(item[0]).ends_with("_bare") else "final.png"
	var path := ProjectSettings.globalize_path("res://").path_join("..").path_join(where).path_join(title).simplify_path()
	if float(item[4]) != 1.0 or not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	image.convert(Image.FORMAT_RGBA8)
	if image.get_size() != Vector2i(cell.x * 8, cell.y * count):
		push_error("%s의 크기가 %s이어야 한다" % [title, Vector2i(cell.x * 8, cell.y * count)])
		return null
	return image


static func cell_of(wide: float, tall: float, pitch: float, per: float) -> Vector2i:
	var lean := deg_to_rad(pitch)
	return Vector2i(ceili((wide * 2.0 * per + 4.0) / 4.0) * 4, ceili(((tall * cos(lean) + wide * 2.0 * sin(lean)) * per + 4.0) / 4.0) * 4)


## 최종 인형(fine_이름.gd)
func _fine(item: Array, cell: Vector2i, middle: float) -> Image:
	var make := func(action: String, n: int, count: int) -> FineDoll: return FineModel.doll(item[1]).start(item[2][0], action, n, count)
	return await BakeFine.sheet(root, make, cell, middle, item[3], PITCH, PER_METER)


func _sheet(item: Array, cell: Vector2i, middle: float, count: int) -> Image:
	var studio := SubViewport.new()
	studio.size = Vector2i(cell.x * 8, cell.y * count)
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = studio.size.y / PER_METER
	cam.far = 200.0
	cam.rotation_degrees.x = -PITCH
	cam.position = cam.basis.z * 100.0
	studio.add_child(cam)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-52, -38, 0)
	studio.add_child(key)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0, 0, 0, 0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.72, 0.7, 0.95)
	world.environment.ambient_light_energy = 0.7
	studio.add_child(world)
	var row := 0
	for action: Array in item[3]:
		for n in action[1]:
			for d in 8:
				var doll := Doll.new()
				doll.callv(item[1], item[2])
				doll.call("pose_hero" if item[3] == HERO else ("pose_person" if item[3] == PERSON else "pose_foe"), action[0], n, action[1])
				doll.scale *= float(item[4])
				doll.rotation.y = d * TAU / 8.0
				doll.position = cam.basis.x * ((d - 3.5) * cell.x / PER_METER) - cam.basis.y * ((row - (count - 1) * 0.5) * cell.y / PER_METER) - Vector3(0, middle, 0)
				studio.add_child(doll)
			row += 1
	for i in 3:
		await RenderingServer.frame_post_draw
	var flat := SubViewport.new()
	flat.size = studio.size
	flat.transparent_bg = true
	flat.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(flat)
	var rect := TextureRect.new()
	rect.texture = ImageTexture.create_from_image(studio.get_texture().get_image())
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.material = ShaderMaterial.new()
	(rect.material as ShaderMaterial).shader = load("res://scripts/look/pixelize.gdshader")
	flat.add_child(rect)
	for i in 3:
		await RenderingServer.frame_post_draw
	var image := flat.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	studio.queue_free()
	flat.queue_free()
	return image
