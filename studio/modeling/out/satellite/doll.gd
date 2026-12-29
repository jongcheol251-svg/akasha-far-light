extends FineFoe

func room() -> Vector2:
	return Vector2(1.9,2.3)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fffef6 e1e7ff 999ecb 606999 292955 151533 fff7ac fac859 ad6937 ffffff 98ffff 47c4fc 4074c7 4b4a98 373377 746ada 235395 182c60 ffa744 ffe16c fffad1 6d86ff 97adfa".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"white":[2,3,4],"silk":[3,4,5],"navy":[15,6,7],"night":[6,7,7],"gold":[8,9,10],"sun":[8,8,9],"light":[11,11,2],"cyan":[12,12,13],"blue":[13,14,18],"sky":[24,23,14],"wing":[17,15,16],"deep":[14,18,19],"fire":[22,21,20],"star":[11,8,8]}
	deeper = {2:4,3:5,4:5,5:6,6:7,7:1,8:10,9:10,10:7,13:14,14:19,15:7,16:7,17:16,18:19,19:7,20:10,21:20,23:18,24:14}
	weights = {8:2.0,11:2.0,12:2.0,13:2.0,22:2.0,2:1.25}

func block(j:Node3D,t:String,p:Vector3,r:Vector3,angle:=Vector3.ZERO) -> void:
	var x := r.x
	var y := r.y
	var c := minf(x,y)*.37
	var shape := [Vector2(-x+c,y),Vector2(x-c,y),Vector2(x,y-c),Vector2(x,-y+c),Vector2(x-c,-y),Vector2(-x+c,-y),Vector2(-x,-y+c),Vector2(-x,y-c)]
	put(plate(shape,2*r.z,c*.57,minf(.024,r.z*.26)),t,j,p,angle)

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
	var b := joint("core",Vector3(0,1.086+.068*wave+.128*wind-.121*hit,.69*hit-.18*wind),root)
	b.rotation_degrees = Vector3(-23*wind+13*walk+8*hit,step*9,step*11)
	orb(b,"deep",Vector3.ZERO,Vector3.ONE*0.441)
	orb(b,"silk",Vector3(0,0,.172),Vector3(.435,.414,.321))
	ring(b,Vector3(0,0,.399),.318,.063)
	orb(b,"night",Vector3(0,0,.429),Vector3(.291,.291,.172))
	orb(b,"cyan",Vector3(0,0,.535+.105*hit),Vector3(.228,.228,.138+.146*hit))
	for s:int in [-1,1]:
		var j := joint("panel"+str(s),Vector3(.352*s,0,0),b)
		j.rotation_degrees = Vector3(0,s*(72*wind-14*hit),s*(wave*8+36*wind-9*hit))
		part()
		rod(j,"gold",Vector3.ZERO,Vector3(.355*s,0,0),.087)
		block(j,"night",Vector3(.604*s,0,0),Vector3(.414,.34,.082))
		for l in 2:
			block(j,"sky",Vector3((.429+.35*l)*s,0,0),Vector3(.151,.289,.097))
	orb(b,"light",Vector3(-.068,.063,.646+.275*hit),Vector3.ONE*.084)
	orb(b,"sky",Vector3(0,0,-.32),Vector3(.283,.283,.174))
