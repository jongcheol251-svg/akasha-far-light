extends FineFoe
## 스타폴 시티 · 트리니티 분리 기체 wing
func room() -> Vector2:
	return Vector2(3.65,3.65)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 f67862 b93936 75283e 78849b 48536c 272d43 161b2b fff4d9 d8caae 998569 fff47a f7bd36 a56223 8dfaff 22c8fe 1674ae b3c474 728847 414f30 79adff 3a63b8 213771 ff832e".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"red":[2,3,4],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
		"ivory":[9,10,11],"gold":[12,13,14],"light":[15,15,16],"glass":[15,16,17],
		"green":[18,19,20],"blue":[21,22,23],"fire":[24,24,24],"core":[9,12,12]}
	deeper = {2:4,3:4,4:7,5:7,6:8,7:8,8:1,9:11,10:11,11:7,12:14,13:14,14:8,15:17,16:17,18:20,19:20,21:23,22:23}
	weights = {12:2.0,15:2.0,16:2.0,24:2.0,9:1.3}

func block(j:Node3D,t:String,p:Vector3,r:Vector3,angle:=Vector3.ZERO) -> void:
	var x := r.x
	var y := r.y
	var c := minf(x,y)*.37
	var shape := [Vector2(-x+c,y),Vector2(x-c,y),Vector2(x,y-c),Vector2(x,-y+c),Vector2(x-c,-y),Vector2(-x+c,-y),Vector2(-x,-y+c),Vector2(-x,y-c)]
	put(plate(shape,2*r.z,c*.57,minf(.024,r.z*.26)),t,j,p,angle)

func orb(j:Node3D,t:String,p:Vector3,r:Vector3) -> void:
	put(ball(r),t,j,p)


func rod(j:Node3D,t:String,a:Vector3,b:Vector3,r:float,end:float=-1.0,sides:int=12) -> void:
	var y := a.distance_to(b)
	var q := end if end>=0 else r
	var mesh := loft([[Vector3.ZERO,Vector2.ZERO],[Vector3.ZERO,Vector2.ONE*r],[Vector3.UP*y,Vector2.ONE*q],[Vector3.UP*y,Vector2.ZERO]],0,360,sides)
	put(mesh,t,j,a).basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func link(j:Node3D,t:String,a:Vector3,b:Vector3,w:float,d:float) -> void:
	block(j,t,(a+b)*.5,Vector3(w,a.distance_to(b)*.5,d),Basis(Quaternion(Vector3.UP,(b-a).normalized())).get_euler()*180.0/PI)


func _build(action:String,n:int) -> void:
	var wind:float = [.25,.66,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.76,.29][n] if action=="strike" else 0.0
	var walk := 1.0 if action=="run" else 0.0
	var step := walk*cos(turn)
	var breath := sin(turn) if action=="idle" else 0.0
	var chest := joint("chest",Vector3(0,1.56+.08*breath-.15*wind-.28*hit,.83*hit-.19*wind))
	chest.rotation_degrees = Vector3(-6+12*walk-12*wind+28*hit,4*step,12*step)
	block(chest,"joint",Vector3.ZERO,Vector3(.76,.46,.42))
	block(chest,"red",Vector3(0,.06,.08),Vector3(.84,.37,.46))
	block(chest,"iron",Vector3(0,-.04,.5),Vector3(.36,.37,.14),Vector3(-16,0,0))
	block(chest,"glass",Vector3(0,.06,.57),Vector3(.292,.267,.15),Vector3(-24,0,0))
	for s:int in [-1,1]:
		link(chest,"gold",Vector3(0,-.337,.815),Vector3(s*.665,-.005,.585),.081,.07)
	part()
	for s:int in [-1,1]:
		part()
		block(chest,"iron",Vector3(.31*s,0,-.46),Vector3(.224,.41,.21),Vector3(0,0,11*s))
		rod(chest,"joint",Vector3(.31*s,0,-.52),Vector3(.31*s,-.32,-.78),.16,.205)
		rod(chest,"glass",Vector3(.31*s,-.3,-.77),Vector3(.31*s,-.34,-.8),.143)
		var wing := joint("wing"+str(s),Vector3(.35*s,-.18,-.51),chest)
		wing.rotation_degrees = Vector3(-12-38*hit-9*walk,18*wind*s,-s*(56-25*wind+25*hit+5*breath))
		block(wing,"iron",Vector3(0,.52,0),Vector3(.254,.17,.17))
		var panel := [Vector2(-.19,0),Vector2(.19,0),Vector2(.28,1.41),Vector2(.138,1.74),Vector2(-.138,1.74),Vector2(-.28,1.41)]
		put(plate(panel,.24,.055,.035),"red",wing)
		put(plate([Vector2(-.15,1.72),Vector2(.15,1.72),Vector2(0,2.11)],.225),"ivory",wing)
		rod(chest,"joint",Vector3(.45*s,-.22,0),Vector3(.45*s,-.64,-.08),.155,.234,8)
		rod(chest,"glass",Vector3(.45*s,-.63,-.08),Vector3(.45*s,-.76,-.13),.174,.138,8)
		rod(chest,"light",Vector3(.45*s,-.7,-.11),Vector3(.45*s,-.99-.07*breath-.18*walk,-.18-1.21*hit),.123,.008,6)
		block(wing,"gold",Vector3(0,1.40,.142),Vector3(.211,.056,.038))
	part()
	if wind>0:
		orb(chest,"light",Vector3(0,.102,.693),Vector3(.181,.155,.088)*wind)
	var sword := joint("sabre",Vector3(-.65,.16,-.72),chest)
	sword.rotation_degrees = Vector3(-12,-235,0)
	sword.scale = Vector3.ONE*.79
	rod(sword,"iron",Vector3(0,0,-.43),Vector3(0,0,.53),.108)
	block(sword,"iron",Vector3(0,0,.338),Vector3(.184,.52,.105),Vector3(13,0,0))
	block(sword,"gold",Vector3(0,0,.396),Vector3(.198,.164,.122))
	rod(sword,"fire",Vector3(0,0,.45),Vector3(0,0,3.39),.294,.01,6)
	rod(sword,"core",Vector3(0,.161,.463),Vector3(0,0,3.38),.202,.005,5)
