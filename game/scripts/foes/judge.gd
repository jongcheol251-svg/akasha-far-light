class_name Judge
extends Boss
## 대심문관: 황제교의 군대를 거느린 심판관. 칙령(attacks/edict.gd)이 살아 있는 동안에도 스스로 움직일 수 있게, 칙령을 몸이 들고 다닌다

var decree: Decree = null


func tick(delta: float) -> void:
	super.tick(delta)
	if decree == null:
		return
	if dead or shifting > 0.0 or awaken > 0.0:
		end_decree()
		return
	decree.tick(delta)
	if decree != null and decree.over():
		end_decree()


func end_decree() -> void:
	if decree != null:
		decree.close()
		decree = null


func _exit_tree() -> void:
	super()
	end_decree()
