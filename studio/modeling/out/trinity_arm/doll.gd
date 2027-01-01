extends FineFoe
## 스타폴 시티 · 트리니티 분리 기체 arm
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
	var chest := joint("chest",Vector3(0,1.39+.064*breath-.13*wind-.25*hit,.71*hit-.21*wind))
	chest.rotation_degrees = Vector3(6*walk,6*step,5*step)
	block(chest,"joint",Vector3.ZERO,Vector3(.53,.42,.41))
	block(chest,"ivory",Vector3(0,-.09,.325),Vector3(.41,.21,.18))
	block(chest,"iron",Vector3(0,0,-.4),Vector3(.35,.32,.16))
	block(chest,"blue",Vector3(0,.035,-.56),Vector3(.206,.18,.062))
	var head := joint("head",Vector3(0,.54,.19),chest)
	head.rotation_degrees.x = -12-12*wind+16*hit
	block(head,"joint",Vector3.ZERO,Vector3(.34,.34,.32))
	block(head,"ivory",Vector3(0,.148,-.057),Vector3(.386,.269,.35))
	block(head,"black",Vector3(0,.005,.286),Vector3(.35,.155,.12))
	orb(head,"light",Vector3(0,.008,.411),Vector3(.17,.141,.10))
	for s:int in [-1,1]:
		part()
		var shoulder := Vector3(s*.812,.069,0)
		var shell := "blue" if s>0 else "red"
		block(chest,shell,shoulder,Vector3(.346,.32,.39),Vector3(0,0,10*s))
		block(chest,"ivory",shoulder+Vector3(s*.295,0,0),Vector3(.09,.24,.32),Vector3(0,0,10*s))
		var elbow := shoulder+Vector3(s*(.11+.23*wind+.14*hit),-.51+.44*wind-.035*hit,-.1-.48*hit+.09*step*s)
		rod(chest,"iron",shoulder,elbow,.196)
		orb(chest,"joint",elbow,Vector3.ONE*.224)
		var rifle := joint("rifle"+str(s),elbow,chest)
		rifle.rotation_degrees = Vector3(13+3*breath-15*wind-17*hit-7*walk,-s*(9*wind-2*hit),-10*s)
		block(rifle,shell,Vector3(0,0,.384),Vector3(.382,.31,.5))
		block(rifle,"iron",Vector3(0,.273,.417),Vector3(.143,.111,.413))
		block(rifle,"light",Vector3(0,.283,.831),Vector3(.092,.061,.032))
		block(rifle,"light",Vector3(.38*s,0,.49),Vector3(.026,.045,.212))
		var base := Vector3.ZERO
		rod(rifle,"joint",base+Vector3(0,0,.78),base+Vector3(0,0,1.36),.158)
		rod(rifle,"iron",base+Vector3(0,0,1.32),base+Vector3(0,0,2.47),.133)
		rod(rifle,shell,base+Vector3(0,0,2.15),base+Vector3(0,0,2.5),.145)
		rod(rifle,"light",base+Vector3(0,0,2.49),base+Vector3(0,0,2.52+.145*wind),.088+.037*wind)
		rod(chest,"joint",Vector3(.264*s,-.24,0),Vector3(.264*s,-.62,-.14),.168,.195)
		rod(chest,"glass",Vector3(.264*s,-.62,-.14),Vector3(.264*s,-.94,-.234-1.06*hit),.166,.012)
