extends SceneTree
## 임시 인형(tools/doll.gd)과 최종 인형(tools/fine_doll.gd)을 8방향 도트 그림으로 굽는다. 창이 필요하므로 --headless 없이 실행한다.
## 실행: Godot --path game --script res://tools/bake_dots.gd [-- 이름의 앞부분]   → assets/dots/이름.png와 scripts/look/dot_sheets.gd
## 가로 8칸은 방향(+Z에서 45도씩), 세로는 동작

const PER_METER := 32.0
const PITCH := 38.0
const HERO := [["idle", 2], ["run", 6], ["slash_a", 3], ["slash_b", 3], ["smash", 3], ["guard", 1], ["throw", 2], ["dash", 1], ["leap", 1], ["hurt", 1], ["burst", 1]]
## 최종 도트의 장수(art-production.md 5절). 장면이 언제 바뀌는지는 Hero.pose()가 정한다
const FINE := [["idle", 4], ["run", 8], ["slash_a", 4], ["slash_b", 4], ["smash", 5], ["guard", 3], ["throw", 3], ["dash", 2], ["leap", 2], ["burst", 4], ["hurt", 1], ["down", 3]]
const PERSON := [["idle", 2]]
const FOE := [["idle", 1], ["run", 4], ["windup", 1], ["strike", 1]]
## 이름, 만드는 함수, 인자, 동작, 크기, 옆으로 뻗는 반지름, 키
const LIST := [
	["lisha", "fine_lisha", [true], FINE, 1.0, 1.65, 1.9], ["lisha_bare", "fine_lisha", [false], FINE, 1.0, 1.65, 1.9],
	["hero_boden", "make_hero", ["boden"], HERO, 1.0, 1.2, 1.95], ["hero_sirius", "make_hero", ["sirius"], HERO, 1.0, 1.1, 1.9],
	["hero_bryn", "make_hero", ["bryn"], HERO, 1.0, 1.7, 2.1], ["hero_baekha", "make_hero", ["baekha"], HERO, 1.0, 1.4, 2.1],
	["hero_rubelia", "make_hero", ["rubelia"], HERO, 1.0, 1.4, 2.1], ["hero_louis", "make_hero", ["louis"], HERO, 1.0, 1.9, 2.0],
	["hero_robin", "make_hero", ["robin"], HERO, 1.0, 1.2, 2.0], ["hero_florain", "make_hero", ["florain"], HERO, 1.0, 1.35, 2.0],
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
	["mote", "make_mote", [], FOE, 1.0, 0.7, 1.4], ["light_source", "make_light", [], FOE, 1.0, 2.6, 4.0], ["light_awake", "make_light_awake", [], FOE, 1.12, 3.5, 5.4],
	["linker", "make_linker", [], FOE, 1.0, 0.85, 2.0], ["miner", "make_miner", [], FOE, 1.0, 0.95, 1.5], ["satellite", "make_satellite", [], FOE, 1.0, 1.35, 1.9],
	["jelly", "make_jelly", [], FOE, 1.0, 0.95, 1.8], ["harpooner", "make_harpooner", [], FOE, 1.0, 1.75, 2.0],
	["drummer", "make_drummer", [], FOE, 1.0, 1.15, 2.0], ["chakram", "make_chakram", [], FOE, 1.0, 1.0, 1.9],
	["mirror", "make_mirror", [], FOE, 1.0, 1.15, 1.95], ["starfire", "make_starfire", [], FOE, 1.0, 1.05, 1.7], ["star_seed", "make_seed", [], FOE, 1.0, 0.75, 1.0],
	["hornhare", "make_hornhare", [], FOE, 1.0, 0.75, 1.3], ["mandrake", "make_mandrake", [], FOE, 1.0, 0.85, 1.7], ["yateveo", "make_yateveo", [], FOE, 1.0, 1.35, 2.2],
	["cockatrice", "make_cockatrice", [], FOE, 1.0, 1.35, 1.9], ["cockatrice_mid", "make_cockatrice", [], FOE, 1.5, 2.0, 2.8], ["inquisitor", "make_inquisitor", [], FOE, 1.0, 1.3, 2.3],
	["griffin", "make_griffin", [], FOE, 1.0, 2.1, 2.2], ["griffin_mid", "make_griffin", [], FOE, 1.4, 2.9, 3.0], ["sapling", "make_sapling", [], FOE, 1.0, 0.75, 1.4],
	["elder_treant", "make_treant", [], FOE, 1.0, 2.6, 4.7], ["grand_inquisitor", "make_grand_inquisitor", [], FOE, 1.0, 1.7, 3.6],
	["raider_red", "make_raider", [0], FOE, 1.0, 2.6, 3.2], ["raider_blue", "make_raider", [1], FOE, 1.0, 2.2, 3.4], ["raider_green", "make_raider", [2], FOE, 1.0, 1.9, 3.2],
]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := "class_name DotSheets\nextends RefCounted\n## tools/bake_dots.gd가 만든 파일. 손으로 고치지 않는다.\n## cell: 한 칸의 픽셀, middle: 그림의 가운데가 발에서 얼마나 위인가(화면 위쪽으로, m), rows: 동작 → [첫 줄, 장면 수]\n\nconst PER_METER := %.1f\nconst ALL := {\n" % PER_METER
	var only: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	for item: Array in LIST:
		var tall: float = item[6]
		var wide: float = item[5]
		var middle := tall * 0.5
		var lean := deg_to_rad(PITCH)
		var cell := Vector2i(_even(wide * 2.0), _even(tall * cos(lean) + wide * 2.0 * sin(lean)))
		var rows := {}
		var count := 0
		for action: Array in item[3]:
			rows[action[0]] = [count, action[1]]
			count += action[1]
		if only == "" or String(item[0]).begins_with(only):
			var image := await _fine(item, cell, middle) if item[3] == FINE else await _sheet(item, cell, middle, count)
			image.save_png("res://assets/dots/%s.png" % item[0])
			print(item[0], " ", cell, " ", image.get_size())
		out += "\t\"%s\": {\"cell\": Vector2i%s, \"middle\": %.3f, \"rows\": %s},\n" % [item[0], cell, middle * cos(lean), JSON.stringify(rows).replace(":", ": ").replace(",", ", ")]
	var file := FileAccess.open("res://scripts/look/dot_sheets.gd", FileAccess.WRITE)
	file.store_string(out + "}\n")
	file.close()
	quit()


## 최종 인형(fine_이름.gd)
func _fine(item: Array, cell: Vector2i, middle: float) -> Image:
	var kind: GDScript = load("res://tools/%s.gd" % item[1])
	var make := func(action: String, n: int, count: int) -> FineDoll: return kind.make(item[2][0], action, n, count)
	return await BakeFine.sheet(root, make, cell, middle, item[3], PITCH, PER_METER)


func _even(meters: float) -> int:
	return ceili((meters * PER_METER + 4.0) / 4.0) * 4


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
