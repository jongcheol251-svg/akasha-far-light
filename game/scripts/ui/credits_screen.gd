class_name CreditsScreen
extends Screen
## 만든 사람들과 쓴 것의 라이선스. 캐릭터 소유자의 이름은 본인이 표기를 정하면 넣는다(studio/ASSETS.md)

const PEOPLE := [["원작 세계관", "kingcrab"], ["아홉 모험가", "AKASHA TRPG 참여자들"], ["인물 그림", "이미지 생성 도구로 제작"],
	["도트, 아이콘, 배경, 소리", "이 게임을 위해 제작 (AI의 도움을 받음)"], ["프로그램", "AI의 도움을 받아 제작"], ["게임 엔진", "Godot Engine"], ["글꼴", "함렛, 프리텐다드 (SIL Open Font License 1.1)"]]
const FONT_LICENSES := ["res://assets/fonts/Hahmlet-OFL.txt", "res://assets/fonts/Pretendard-LICENSE.txt"]


func build() -> void:
	add_title("만든 사람들")
	add_label("《AKASHA : 먼 빛의 항로》는 TRPG 참여자들끼리 즐기려고 만든 외전입니다.", 18, Chart.SOFT)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	for item: Array in PEOPLE:
		add_label(item[0], 18, Chart.DIM, grid).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_label(item[1], 19, Color.WHITE, grid).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_label("Godot Engine과 글꼴의 라이선스", 16, Chart.DIM)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(820, 190)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL
	box.add_child(scroll)
	var texts := PackedStringArray([Engine.get_license_text()])
	for path: String in FONT_LICENSES:
		texts.append(FileAccess.get_file_as_string(path))
	var label := add_label("\n\n──────────\n\n".join(texts), 13, Color(0.7, 0.74, 0.82), scroll)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_button("닫기", close)
