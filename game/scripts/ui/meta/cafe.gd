extends MetaScreen
## 탐사선 카페: 다음 탐사에 가져갈 커피와 보급품 하나씩, 그리고 재화 바꾸기


func title_text() -> String:
	return "탐사선 카페"


func money_ids() -> Array:
	return ["beans", "fine_beans", "part", "floatstone", "shard", "antimatter"]


func note_text() -> String:
	return "커피와 보급품은 다음 탐사 한 번에만 듣습니다. 하나씩 준비할 수 있고, 준비한 것은 바꿀 수 없습니다."


func fill() -> void:
	heading("커피 내리기")
	_menu("brew")
	heading("보급품 꾸리기")
	_menu("kit")
	heading("재화 바꾸기")
	for i in Cafe.TRADES.size():
		var pay: Dictionary = Cafe.TRADES[i][0]
		row("%s  →  %s" % [cost_text(pay), cost_text(Cafe.TRADES[i][1])], "", [["바꾸기", Cafe.can_pay(save, pay), func() -> void:
			Cafe.trade(save, i)
			changed()]])


func _menu(kind: String) -> void:
	var now: String = save.data["cafe"].get(kind, "")
	for id: String in Cafe.table(kind):
		var data: Dictionary = Cafe.table(kind)[id]
		row(data["name"], Mods.fill(data["desc"]), [["준비됨" if id == now else cost_text(data["cost"]), now == "" and Cafe.can_pay(save, data["cost"]), func() -> void:
			Cafe.order(save, kind, id)
			changed()]], Color(0.65, 0.95, 0.7) if id == now else Color.WHITE)
