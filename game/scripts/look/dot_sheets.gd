class_name DotSheets
extends RefCounted
## tools/bake_dots.gd가 만든 파일. 손으로 고치지 않는다.
## cell: 한 칸의 픽셀, middle: 그림의 가운데가 발에서 얼마나 위인가(화면 위쪽으로, m), rows: 동작 → [첫 줄, 장면 수]

const PER_METER := 32.0
const ALL := {
	"lisha": {"cell": Vector2i(92, 108), "middle": 0.749, "rows": {"burst": [23, 1], "dash": [20, 1], "guard": [17, 1], "hurt": [22, 1], "idle": [0, 2], "leap": [21, 1], "run": [2, 6], "slash_a": [8, 3], "slash_b": [11, 3], "smash": [14, 3], "throw": [18, 2]}},
	"lisha_bare": {"cell": Vector2i(92, 108), "middle": 0.749, "rows": {"burst": [23, 1], "dash": [20, 1], "guard": [17, 1], "hurt": [22, 1], "idle": [0, 2], "leap": [21, 1], "run": [2, 6], "slash_a": [8, 3], "slash_b": [11, 3], "smash": [14, 3], "throw": [18, 2]}},
	"robot": {"cell": Vector2i(68, 80), "middle": 0.591, "rows": {"idle": [0, 1], "run": [1, 4], "strike": [6, 1], "windup": [5, 1]}},
	"drone": {"cell": Vector2i(68, 80), "middle": 0.552, "rows": {"idle": [0, 1], "run": [1, 4], "strike": [6, 1], "windup": [5, 1]}},
	"pod": {"cell": Vector2i(76, 108), "middle": 0.906, "rows": {"idle": [0, 1], "run": [1, 4], "strike": [6, 1], "windup": [5, 1]}},
	"sawbug": {"cell": Vector2i(52, 72), "middle": 0.552, "rows": {"idle": [0, 1], "run": [1, 4], "strike": [6, 1], "windup": [5, 1]}},
	"sawbug_mid": {"cell": Vector2i(88, 116), "middle": 0.946, "rows": {"idle": [0, 1], "run": [1, 4], "strike": [6, 1], "windup": [5, 1]}},
	"turret": {"cell": Vector2i(80, 88), "middle": 0.552, "rows": {"idle": [0, 1], "run": [1, 4], "strike": [6, 1], "windup": [5, 1]}},
	"turret_mid": {"cell": Vector2i(120, 128), "middle": 0.827, "rows": {"idle": [0, 1], "run": [1, 4], "strike": [6, 1], "windup": [5, 1]}},
	"sirius": {"cell": Vector2i(44, 76), "middle": 0.709, "rows": {"idle": [0, 2]}},
	"bryn": {"cell": Vector2i(44, 76), "middle": 0.709, "rows": {"idle": [0, 2]}},
	"traveller": {"cell": Vector2i(44, 76), "middle": 0.709, "rows": {"idle": [0, 2]}},
	"raider_red": {"cell": Vector2i(172, 188), "middle": 1.261, "rows": {"idle": [0, 1], "run": [1, 4], "strike": [6, 1], "windup": [5, 1]}},
	"raider_blue": {"cell": Vector2i(148, 180), "middle": 1.340, "rows": {"idle": [0, 1], "run": [1, 4], "strike": [6, 1], "windup": [5, 1]}},
	"raider_green": {"cell": Vector2i(128, 160), "middle": 1.261, "rows": {"idle": [0, 1], "run": [1, 4], "strike": [6, 1], "windup": [5, 1]}},
}
