class_name MapIcons
extends RefCounted
## 지도와 문에 함께 쓰는 그림. 도형으로 그린다. r은 그림의 반지름

const NAMES := {"fight": "전투", "skull": "강한 적", "mid": "중간 보스", "shop": "상점", "fountain": "치료 장치",
	"garden": "가시 정원", "mystery": "알 수 없는 구역", "boss": "보스", "empty": "빈 구역", "hub": "중앙 구역"}
const ABOUT := {"fight": "적을 모두 쓰러뜨리면 보상을 얻습니다.", "skull": "적이 더 강한 대신, 탐사선에 가져갈 보상이 많습니다.", "mid": "쓰러뜨리면 더 좋은 유물을 얻습니다.", "shop": "크레딧으로 물건을 살 수 있습니다.",
	"fountain": "체력을 회복할 수 있습니다.", "garden": "대가를 치르고 힘을 빌릴 수 있습니다.", "mystery": "들어가 봐야 알 수 있습니다.", "boss": "쓰러뜨리면 다음 지역으로 갈 수 있습니다.", "empty": "적이 없는 조용한 구역입니다.",
	"hub": "다섯 개의 통로가 만나는 곳입니다.", "story": "여행길의 사건을 만나고, 고른 답에 따라 얻는 것이 달라집니다.", "rest": "적이 없습니다. 쉬면서 채비를 고칠 수 있습니다.", "next_region": "다음 지역으로 떠납니다."}
## 보상이 적힌 문의 둘째 줄: 그 보상을 얻는 방법
const WITH := {"fight": "적을 모두 쓰러뜨리면 얻습니다.", "mid": "중간 보스를 쓰러뜨리면 얻습니다.", "boss": "보스를 쓰러뜨리면 얻습니다.", "sealed": "피해를 받지 않고 이기면 얻습니다."}


static func draw(on: CanvasItem, kind: String, at: Vector2, r: float, color: Color) -> void:
	var w := maxf(r * 0.2, 1.5)
	match kind:
		"fight", "trial", "sealed":
			on.draw_line(at + Vector2(-0.7, 0.7) * r, at + Vector2(0.7, -0.7) * r, color, w * 1.3)
			on.draw_line(at + Vector2(-0.6, 0.1) * r, at + Vector2(-0.1, 0.6) * r, color, w * 1.3)
		"skull":
			on.draw_circle(at + Vector2(0, -0.15) * r, r * 0.68, color)
			on.draw_rect(Rect2(at + Vector2(-0.35, 0.3) * r, Vector2(0.7, 0.45) * r), color)
			for side: float in [-1.0, 1.0]:
				on.draw_circle(at + Vector2(0.27 * side, -0.1) * r, r * 0.18, Color(0.05, 0.05, 0.08))
		"mid":
			for side: float in [-1.0, 1.0]:
				on.draw_colored_polygon(_points(at, r, [Vector2(0.1 * side, 0.6), Vector2(0.7 * side, 0.1), Vector2(0.85 * side, -0.85), Vector2(0.3 * side, -0.05), Vector2(0.1 * side, 0.0)]), color)
		"shop":
			on.draw_circle(at, r * 0.72, color)
			on.draw_arc(at, r * 0.45, 0.0, TAU, 20, Color(0.05, 0.05, 0.08), w * 0.7)
		"fountain":
			on.draw_circle(at + Vector2(0, 0.25) * r, r * 0.5, color)
			on.draw_colored_polygon(_points(at, r, [Vector2(0, -0.85), Vector2(0.46, 0.08), Vector2(-0.46, 0.08)]), color)
		"garden":
			for p: Vector2 in [Vector2(-0.45, -0.2), Vector2(0.0, -0.25), Vector2(0.45, -0.2), Vector2(-0.23, 0.18), Vector2(0.23, 0.18), Vector2(0, 0.58)]:
				on.draw_circle(at + p * r, r * 0.25, color)
			on.draw_line(at + Vector2(0, -0.4) * r, at + Vector2(0.2, -0.9) * r, color, w)
		"mystery", "story", "link":
			on.draw_arc(at + Vector2(0, -0.32) * r, r * 0.38, -PI, PI * 0.5, 16, color, w * 1.2)
			on.draw_line(at + Vector2(0, 0.06) * r, at + Vector2(0, 0.32) * r, color, w * 1.2)
			on.draw_circle(at + Vector2(0, 0.66) * r, w * 0.75, color)
		"boss":
			on.draw_colored_polygon(_points(at, r, [Vector2(-0.8, 0.55), Vector2(-0.85, -0.5), Vector2(-0.38, 0.0), Vector2(0, -0.75), Vector2(0.38, 0.0), Vector2(0.85, -0.5), Vector2(0.8, 0.55)]), color)
		_:
			on.draw_arc(at, r * 0.5, 0.0, TAU, 20, color, w)


static func _points(at: Vector2, r: float, shape: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in shape:
		out.append(at + p * r)
	return out
