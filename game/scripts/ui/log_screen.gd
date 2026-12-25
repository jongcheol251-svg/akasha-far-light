class_name LogScreen
extends Screen
## 지난 대화. 게임을 켠 뒤에 들은 말을 새것부터 보여 준다


func build() -> void:
	add_label("지난 대화", 30, Color(1.0, 0.9, 0.55))
	if screens.spoken.is_empty():
		add_label("아직 나눈 대화가 없습니다.", 19, Color(0.85, 0.88, 0.95))
	else:
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(860, 440)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.focus_mode = Control.FOCUS_ALL
		box.add_child(scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 6)
		scroll.add_child(list)
		for i in range(screens.spoken.size() - 1, -1, -1):
			var line: Dictionary = screens.spoken[i]
			add_label(line["title"], 18, Portraits.color(line["who"]), list).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			var text := add_label(line["text"] + "\n", 18, Color(0.92, 0.94, 1.0), list)
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_button("닫기", close)
