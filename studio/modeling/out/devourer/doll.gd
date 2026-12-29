extends FineFoe

func room() -> Vector2:
	return Vector2(2.1,2.7)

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

func ring(j:Node3D,p:Vector3,r:float,w:float,t:="gold") -> void:
	var pts := []
	var widths := []
	for i in 17:
		pts.append(p+Vector3(sin(i*PI/8),cos(i*PI/8),0)*r)
		widths.append(w)
	trail(j,t,pts,widths,1.0,Vector3.BACK)


func _build(action:String,n:int) -> void:
	var wind:float = [.23,.65,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.54,.14][n] if action=="strike" else 0.0
	var walk := 1.0 if action=="run" else 0.0
	var wave := sin(turn) if action=="idle" or action=="run" else 0.0
	var step := walk*cos(turn)
	var root := joint("base",Vector3.ZERO)
	var b := joint("worm",Vector3(0,.39,0),root)
	var top := Vector3(0,1.033+wave*.044-.382*wind-.23*hit,.124+walk*.19-.32*wind+.896*hit)
	for i in 4:
		var u := i/4.0
		orb(b,"navy",top*u+Vector3(0,0,-.26*sin(PI*u)),Vector3(.413-.125*u,.301,.38-.09*u))
	var h := joint("mouth",top,b)
	h.rotation_degrees.x = -19-41*wind+22*hit
	orb(h,"night",Vector3.ZERO,Vector3(.501,.504,.47))
	part()
	orb(h,"blue",Vector3(0,0,.272),Vector3(.47,.47,.243))
	ring(h,Vector3(0,0,.441),.365,.068,"cyan")
	orb(h,"night",Vector3(0,0,.455),Vector3(.322,.322,.131))
	orb(h,"cyan",Vector3(0,0,.58),Vector3.ONE*(.115+.183*wind+.039*hit))
	for s:int in [-1,1]:
		for i in 3:
			var a := Vector3(.26*s,0,(i-1)*.234)
			var k := a+Vector3(s*(.351-.129*wind),.109+.085*step*s,0)
			var f := Vector3(s*(.686-.149*wind),-.387+.156*walk*maxf(0,s*wave*(1-i%2*2)),(i-1)*.432+.192*step*s+.25*hit)
			part()
			rod(b,"navy",a,k,.116,.086)
			rod(b,"deep",k,f,.118,.032)
			orb(b,"sky",k,Vector3.ONE*.094)
	for i in 10:
		var v := Vector3(sin(i*PI/5),cos(i*PI/5),0)
		rod(h,"white",v*.411+Vector3.BACK*.43,v*(.263+.056*hit)+Vector3.BACK*(.599+.136*hit),.066,.004,6)
	for i in 3:
		var p := top*(i/4.0)+Vector3(0,0,-.26*sin(PI*i/4))
		orb(b,"sky",p+Vector3(0,.054,-.351+.023*i),Vector3(.125,.114,.076))
