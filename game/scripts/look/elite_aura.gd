class_name EliteAura
extends Node3D
## 강화 적을 두르는 기운. 특성마다 색, 바닥의 무늬, 피어오르는 조각이 다르고, 몸의 윤곽이 같은 색으로 빛난다(dot_actor).
## 특성을 새로 더하면 STYLES에 한 줄을 넣는다. 보이기만 한다

const GOLD := Color(1.0, 0.8, 0.3)
## 바닥의 무늬, 조각의 [수, 크기, 솟는 빠르기, 무게(음수면 떨어진다), 네모난가]
const STYLES := {
	"blast": [0, 16, 0.16, 2.6, 0.0, true],
	"swift": [1, 18, 0.1, 3.4, 0.0, false],
	"mend": [2, 12, 0.2, 1.4, 0.3, false],
	"spray": [3, 22, 0.13, 3.2, -7.0, false],
	"spore": [4, 16, 0.19, 0.7, 0.1, false],
	"ember": [5, 26, 0.17, 2.4, 1.6, true],
	"split": [6, 12, 0.13, 1.2, 0.0, false],
	"lure": [7, 18, 0.12, 0.9, -1.2, false],
	"flicker": [8, 14, 0.13, 2.0, 0.0, true],
	"": [9, 12, 0.13, 1.5, 0.0, false],
}


static func tone(enemy: Enemy) -> Color:
	return GOLD if enemy.affix == null else Affixes.ALL[enemy.affix.id]["color"]


## look/stage.gd가 매 장면 부른다
static func tend(enemy: Enemy) -> void:
	if not enemy.elite or enemy.has_meta("elite_aura"):
		return
	enemy.set_meta("elite_aura", true)
	var out := EliteAura.new()
	enemy.add_child(out)
	out._build(tone(enemy), STYLES.get("" if enemy.affix == null else enemy.affix.id, STYLES[""]), enemy.radius)


func _build(color: Color, style: Array, size: float) -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * (size + 0.85) * 2.0
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/look/elite_aura.gdshader")
	mat.set_shader_parameter("tone", color)
	mat.set_shader_parameter("style", style[0])
	var floor_mark := Shapes.instance(flat, mat, Vector3(0, 0.07, 0))
	floor_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mark)
	var wide := size + 0.35
	if style[5]:
		var bits := Plume.cubes(self, style[1], 0.8, wide * 0.8, color, float(style[3]) * 0.6, style[3], style[2])
		bits.gravity = Vector3(0, style[4], 0)
		bits.position.y = 0.3
	else:
		var bits := Spray.make(self, style[1], 0.95, Vector3(wide * 0.7, 0.25, wide * 0.7), Color(color.lightened(0.2), 0.95), float(style[2]) * 1.5, Vector3.UP, float(style[3]) * 0.6, style[3], style[4], true)
		bits.position.y = 0.4
