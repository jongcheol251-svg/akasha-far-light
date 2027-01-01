class_name MapParts
extends RefCounted
## 지역마다의 맵 부품(assets/map/<지역>/<이름>.glb). 이름의 앞말이 놓이는 곳을 뜻한다(studio/modeling/map.md)
## 원점은 바닥의 가운데, 앞은 +Z. 재질은 부품에 들어 있다

const WALL := {"starfall": ["wall_drum_a", "wall_fan_a", "wall_switchgear_a"], "ohsone": ["wall_anchor_a", "wall_effigy_a", "wall_urn_a"],
	"mutulus": ["wall_lantern_a", "wall_root_a", "wall_votive_a"], "akitsu": ["wall_cart_a", "wall_lantern_a", "wall_tools_a"],
	"outer": ["wall_candles_a", "wall_rune_a", "wall_rune_b"]}
const LOW := {"starfall": ["low_spool_a", "low_stool_a", "low_toolbox_a"], "ohsone": ["low_coral_a", "low_shells_a", "low_urn_a"],
	"mutulus": ["low_caps_a", "low_fern_a", "low_roots_a"], "akitsu": ["low_grass_a", "low_ingots_a", "low_keg_a"],
	"outer": ["low_crystal_a", "low_globe_a", "low_rubble_a"]}
const FLOOR := {"starfall": ["floor_drain_a", "floor_manhole_a", "floor_tread_a", "floor_vent_a"], "ohsone": ["floor_kelp_a", "floor_scallop_a"],
	"mutulus": ["floor_leaves_a", "floor_moss_a", "floor_petals_a"], "akitsu": ["floor_ash_a", "floor_grate_a", "floor_plate_a"],
	"outer": ["floor_chart_a", "floor_chart_b"]}
const PILLAR := {"starfall": ["pillar_cooler_a", "pillar_transformer_a"], "ohsone": ["pillar_column_a", "pillar_column_b", "pillar_reef_a"],
	"mutulus": ["pillar_plinth_a", "pillar_stump_a", "pillar_stump_b"], "akitsu": ["pillar_lamp_a", "pillar_post_a"],
	"outer": ["pillar_crystal_a", "pillar_ruin_a"]}
const DOOR := {"starfall": "door_shutter_a", "ohsone": "door_tide_a", "mutulus": "door_bower_a", "akitsu": "door_gate_a", "outer": "door_orbit_a"}
## 체력을 채우는 장치. 없는 지역은 원래의 침상을 쓴다
const HEALER := {"starfall": "prop_healer_a", "ohsone": "prop_altar_a", "mutulus": "prop_spring_a", "outer": "prop_altar_b"}
## 기둥 부품의 밑동 반지름
const PILLAR_WIDE := 0.8

## 게임의 조명에서 너무 밝은 부품의 색을 누른다
const TONES := {"mutulus/back_ancient_a": Color(0.5, 0.58, 0.52), "mutulus/back_thicket_a": Color(0.5, 0.58, 0.52)}

static var _meshes: Dictionary = {}
static var _scenes: Dictionary = {}


static func scene(region: String, part: String) -> Node3D:
	var key := region + "/" + part
	if not _scenes.has(key):
		_scenes[key] = load("res://assets/map/%s.glb" % key)
	return (_scenes[key] as PackedScene).instantiate() as Node3D


## 보스의 공격에 나오는 물건(studio/modeling/bosses-v26.md). 아직 그림이 없으면 null이고, 부르는 쪽이 간단한 모양으로 대신한다
static func extra(region: String, part: String) -> Node3D:
	return scene(region, part) if ResourceLoader.exists("res://assets/map/%s/%s.glb" % [region, part]) else null


## 조각이 나뉜 물건의 한 조각에 다른 재질을 입힌다
static func wear(whole: Node3D, piece: String, m: Material) -> void:
	(whole.find_child(piece, true, false) as MeshInstance3D).material_override = m


static func mesh(region: String, part: String) -> Mesh:
	var key := region + "/" + part
	if not _meshes.has(key):
		var whole := scene(region, part)
		var found := (whole.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		if TONES.has(key):
			found = found.duplicate()
			for i in found.get_surface_count():
				var m := found.surface_get_material(i).duplicate() as StandardMaterial3D
				m.albedo_color *= TONES[key]
				found.surface_set_material(i, m)
		_meshes[key] = found
		whole.free()
	return _meshes[key]


static func node(region: String, part: String, at: Vector3 = Vector3.ZERO, size: float = 1.0, turn: float = 0.0) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh(region, part)
	out.position = at
	out.scale = Vector3.ONE * size
	out.rotation.y = turn
	return out
