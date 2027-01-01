class_name Portraits
extends RefCounted
## 대화창의 얼굴 그림. 파일은 assets/portraits/인물/표정.png. 그림이 없는 인물은 글만 나온다.
## 새 인물은 폴더를 넣고 COLORS에 색을 더하면 된다.

const FOLDER := "res://assets/portraits/%s/%s.png"
## 보스의 초상화. 대결 장면의 오른쪽에 선다. 명세는 studio/art/codex/boss-portraits.md
const BOSS := "res://assets/portraits/boss/%s.png"
## 모두에게 있는 표정과 인물마다 하나씩 있는 표정
const MOODS: Array[String] = ["neutral", "happy", "sad", "angry", "surprised", "concerned"]
const OWN := {"lisha": "determined", "boden": "broadcast_grin", "baekha": "sly_smile", "sirius": "sales_pitch", "rubelia": "gentle_smile", "louis": "curious",
	"bryn": "offer", "robin": "focused", "florain": "huffy", "cheshire": "mischievous", "iskazena": "madlove"}
## 이름과 창 테두리의 색
const COLORS := {"lisha": Color(1.0, 0.45, 0.5), "boden": Color(1.0, 0.62, 0.3), "baekha": Color(0.45, 0.7, 1.0), "sirius": Color(1.0, 0.78, 0.35),
	"rubelia": Color(0.95, 0.4, 0.65), "louis": Color(0.5, 0.85, 1.0), "trader": Color(0.72, 0.6, 0.95), "bryn": Color(0.75, 0.5, 0.95),
	"robin": Color(0.62, 0.8, 0.45), "florain": Color(1.0, 0.66, 0.25), "cheshire": Color(0.5, 0.62, 1.0), "iskazena": Color(1.0, 0.45, 0.62)}


## 그림마다 얼굴이 놓인 자리가 달라, 얼굴의 가운데(가로)를 적어 둔다. 둥근 틀에 넣을 때 쓴다
const MIDDLE := {"lisha": 515, "boden": 484, "baekha": 490, "sirius": 496, "rubelia": 518, "louis": 480, "bryn": 509, "robin": 503, "florain": 517, "cheshire": 610, "iskazena": 516}


## 얼굴을 가운데에 둔 정사각형. wide는 한 변
static func crop(who: String, wide: float = 600.0, top: float = 40.0) -> Rect2:
	return Rect2(float(MIDDLE.get(who, 512)) - wide * 0.5, top, wide, wide)


## 그림 너비 안에서 얼굴의 가운데 (0~1)
static func middle(who: String) -> float:
	return float(MIDDLE.get(who, 512)) / 1024.0


## 작은 칸에 넣을 얼굴: 가운데를 맞춰 정사각형으로 자른 그림
static func small(who: String, wide: float = 820.0) -> Texture2D:
	var art := face(who)
	if art == null:
		return null
	var out := AtlasTexture.new()
	out.atlas = art
	out.region = Rect2(clampf(float(MIDDLE.get(who, 512)) - wide * 0.5, 0.0, 1024.0 - wide), 0.0, wide, wide)
	return out


static func color(who: String) -> Color:
	return COLORS.get(who, Color(1.0, 0.9, 0.55))


## 보스의 초상화. 아직 없으면 null
static func boss(kind: String) -> Texture2D:
	var path := BOSS % kind
	return load(path) if ResourceLoader.exists(path) else null


## 그 표정이 없으면 기본 표정, 인물의 그림이 없으면 null
static func face(who: String, mood: String = "neutral") -> Texture2D:
	for title: String in [mood, "neutral"]:
		var path := FOLDER % [who, title]
		if ResourceLoader.exists(path):
			return load(path)
	return null
