extends FineFoe
## 무툴루스 · 뿔토끼
func room() -> Vector2:
	return Vector2(1.61,1.65)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 f5ce89 c68954 86503e 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 ffab90 ef4951 903343 fffff2 d9ef67 85b234 35613e ffd17a ec7032 fff985".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"shell":[2,3,4],"edge":[2,2,3],"steel":[22,5,6],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
		"ivory":[9,10,11],"stripe":[9,9,10],"gold":[12,13,14],"amber":[12,12,12],"red":[15,16,17],"ruby":[16,17,8],"flame":[12,22,23],"core":[18,18,18],
		"accent":[19,20,21],"ice":[15,16,17],"light":[19,19,20],"glint":[19,19,19],"pink":[24,24,24],"slate":[22,23,6]}
	deeper = {2:4,3:4,4:7,5:7,6:8,7:8,8:1,9:11,10:11,11:7,12:14,13:14,14:8,15:17,16:17,19:21,20:21,21:8,22:6,23:6}
	weights = {12:2.0,15:2.0,16:2.0,18:2.0,19:2.0,24:2.0,9:1.3}

# 모서리를 깎은 판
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

func link(j:Node3D,t:String,a:Vector3,b:Vector3,w:float,d:float) -> void:
	block(j,t,(a+b)*.5,Vector3(w,a.distance_to(b)*.5,d),Basis(Quaternion(Vector3.UP,(b-a).normalized())).get_euler()*180.0/PI)

func trail(j:Node3D,t:String,p:Array,r:Array,flat:=1.0,axis:=Vector3.RIGHT) -> void:
	put(rope(p,r,flat,axis),t,j)

func gaze(j:Node3D,x:float,y:float,z:float,c:int) -> void:
	for s:int in [-1,1]:
		var eye := joint("eye"+str(s),Vector3(s*x,y,z),j)
		eye.rotation_degrees.y = s*22
		stamps.append({"node":eye,"least":.28,"deep":.13,"dots":[[0,0,c],[s,0,c]]})

func leaf(j:Node3D,a:Vector3,b:Vector3,w:float,lift:float,shade:="accent") -> void:
	var up := Vector3.UP*lift
	var axis := (b-a).cross(Vector3.BACK)
	if absf(axis.normalized().x)<.28:
		axis = Vector3(0,.72,.69)
	trail(j,shade,[a,a.lerp(b,.31)+up*.81,a.lerp(b,.62)+up,b],[.021,w*.84,w,.003],.36,axis)

func ring(j:Node3D,p:Vector3,r:float,w:float,t:="gold") -> void:
	var pts := []
	var widths := []
	for i in 17:
		pts.append(p+Vector3(sin(i*PI/8),cos(i*PI/8),0)*r)
		widths.append(w)
	trail(j,t,pts,widths,1.0,Vector3.BACK)

func _build(action:String,n:int) -> void:
	var wind:float = [.21,.62,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.62,.19][n] if action=="strike" else 0.0
	var walk := 1.0 if action=="run" else 0.0
	var bob := sin(turn)*(.018+.031*walk) if action=="idle" or action=="run" else 0.0
	var step := walk*cos(turn)
	var wave := sin(turn) if action=="idle" or action=="run" else 0.0
	var body := joint("hop",Vector3(0,.311+bob-.087*wind+.096*hit,.376*hit))
	orb(body,"shell",Vector3(0,0,-.063),Vector3(.243,.221,.32))
	var head := joint("head",Vector3(0,.284-.207*wind-.111*hit,.191+.123*wind+.172*hit),body)
	head.rotation_degrees.x = 4+6*walk+61*wind+55*hit
	orb(body,"ivory",Vector3(0,.096-.107*wind,.174),Vector3(.207,.183,.184))
	orb(head,"shell",Vector3.ZERO,Vector3(.204,.193,.194))
	for s:int in [-1,1]:
		part()
		orb(body,"shell",Vector3(.199*s,-.081+.044*wind,-.15),Vector3(.128,.161,.178))
		var paw := Vector3(.119*s,.043+maxf(0,step*s)*.098+.21*hit,.241+.107*step*s+.211*wind+.631*hit)
		rod(self,"shell",body.position+Vector3(.103*s,.061,.139),paw,.075,.046)
		orb(self,"stripe",paw,Vector3(.062,.046,.088))
		orb(self,"ivory",Vector3(.221*s,.059+maxf(0,-step*s)*.114+.119*hit,-.092-.093*step*s),Vector3(.084,.058,.144))
		rod(self,"shell",body.position+Vector3(.201*s,-.095,-.194),Vector3(.217*s,.075+.119*hit,-.127-.091*step*s),.084,.057)
		var ear := joint("ear"+str(s),Vector3(.097*s,.099,-.043),head)
		ear.rotation_degrees = Vector3(-19-112*wind-117*hit+wave*6,0,-s*(19+19*wind))
		trail(ear,"shell",[Vector3.ZERO,Vector3(0,.183,0),Vector3(0,.347,.012),Vector3(0,.501,.021)],[.047,.083,.071,.003],.552)
		trail(ear,"red",[Vector3(0,.063,.028),Vector3(0,.214,.044),Vector3(0,.441,.047)],[.012,.052,.006],.343)
	part()
	rod(head,"stripe",Vector3(0,.126,.114),Vector3(0,.513,.331),.078,.003,8)
	orb(body,"stripe",Vector3(0,-.011,-.386),Vector3(.139,.132,.138))
	for s:int in [-1,1]:
		orb(head,"stripe",Vector3(.054*s,-.066,.147),Vector3(.09,.067,.066))
		orb(head,"black",Vector3(.099*s,.029,.161),Vector3(.041,.048,.026))
		rod(body,"ivory",Vector3(.147*s,.102,.194),Vector3(.269*s,.133,.233),.071,.003,6)
	orb(head,"joint",Vector3(0,-.027,.217),Vector3(.034,.023,.017))
	gaze(head,.093,.035,.189,15)

