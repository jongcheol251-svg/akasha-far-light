extends MetaScreen
## 지금까지 본 본편을 다시 본다


func title_text() -> String:
	return "항로 이야기"


func fill() -> void:
	for i in Voyage.CHAPTERS.size():
		if i < Voyage.seen(save):
			row("%d편  %s" % [i + 1, Voyage.CHAPTERS[i]["name"]], "", [["다시 보기", true, _play.bind(app, i)]])
		else:
			row("%d편  ???" % (i + 1), "", [], DIM)


## 이 화면이 닫힌 뒤에도 불리므로 static
static func _play(to: App, index: int) -> void:
	Voyage.play(to.save, index, to.screens.ask, to.open_station.bind("voyage", {}))
