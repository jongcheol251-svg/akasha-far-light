extends FineFoe

func room() -> Vector2:
	return Vector2(1.1,1.5)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fffef6 e1e7ff 999ecb 606999 292955 151533 fff7ac fac859 ad6937 ffffff 98ffff 47c4fc 4074c7 4b4a98 373377 746ada 235395 182c60 ffa744 ffe16c fffad1 6d86ff 97adfa".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"white":[2,3,4],"silk":[3,4,5],"navy":[15,6,7],"night":[6,7,7],"gold":[8,9,10],"sun":[8,8,9],"light":[11,11,2],"cyan":[12,12,13],"blue":[13,14,18],"sky":[24,23,14],"wing":[17,15,16],"deep":[14,18,19],"fire":[22,21,20],"star":[11,8,8]}
	deeper = {2:4,3:5,4:5,5:6,6:7,7:1,8:10,9:10,10:7,13:14,14:19,15:7,16:7,17:16,18:19,19:7,20:10,21:20,23:18,24:14}
	weights = {8:2.0,11:2.0,12:2.0,13:2.0,22:2.0,2:1.25}

func orb(j:Node3D,t:String,p:Vector3,r:Vector3) -> void:
	put(ball(r),t,j,p)

# 양끝이 닫힌 회전체. 관절과 포구 양쪽에서 보아도 빈 면이 없다.
func rod(j:Node3D,t:String,a:Vector3,b:Vector3,r:float,end:float=-1.0,sides:int=12) -> void:
	var y := a.distance_to(b)
	var q := end if end>=0 else r
	var mesh := loft([[Vector3.ZERO,Vector2.ZERO],[Vector3.ZERO,Vector2.ONE*r],[Vector3.UP*y,Vector2.ONE*q],[Vector3.UP*y,Vector2.ZERO]],0,360,sides)
	put(mesh,t,j,a).basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func trail(j:Node3D,t:String,p:Array,r:Array,flat:=1.0,axis:=Vector3.RIGHT) -> void:
	put(rope(p,r,flat,axis),t,j)

func _build(action:String,n:int) -> void:
	var wind:float = [.23,.65,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.54,.14][n] if action=="strike" else 0.0
	var walk := 1.0 if action=="run" else 0.0
	var wave := sin(turn) if action=="idle" or action=="run" else 0.0
	var step := walk*cos(turn)
	var root := joint("base",Vector3.ZERO)
	var b := joint("seed",Vector3(0,.325+.019*wave+.078*walk+.039*absf(step)+.109*wind+.131*hit,.517*hit),root)
	b.rotation_degrees = Vector3(18*walk-24*wind+42*hit,0,13*step)
	put(loft([[Vector3(0,-.31,0),Vector2(.093,.093)],[Vector3(0,-.114,0),Vector2(.307,.307)],[Vector3(0,.134,0),Vector2(.29,.29)],[Vector3(0,.453,0),Vector2(.015,.015)]]),"navy",b)
	for i in 4:
		var j := joint("fissure"+str(i),Vector3.ZERO,b)
		j.rotation_degrees.y = i*90
		trail(j,"sun",[Vector3(0,.426,.021),Vector3(-.093,.126,.273),Vector3(.055,.038,.298),Vector3(-.037,-.216,.21)],[.019,.067+.053*wind,.052+.048*hit,.011])
	for i in 5:
		var u := Vector3(sin(i*TAU/5),0,cos(i*TAU/5))
		rod(b,"wing",u*.173+Vector3.DOWN*.177,u*(.406+.117*wind)+Vector3.UP*(.16+.416*wind-.156*hit),.135,.006,6)
		orb(b,"gold",u*.281+Vector3.DOWN*.208,Vector3(.102,.113,.099))
