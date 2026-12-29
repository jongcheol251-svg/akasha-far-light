extends FineFoe
## 무툴루스 · 대심문관
func room() -> Vector2:
	return Vector2(3.31,4.66)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fffff4 ecddc4 b79c88 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 ff7063 b3253e 641f3b fffff2 d9ef67 85b234 35613e ffd17a ec7032 fff985".split(" ")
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
	var base := joint("base",Vector3.ZERO)
	base.scale = Vector3.ONE*1.637
	var body := joint("robe",Vector3(0,.796+bob-.098*wind-.096*hit,.106*hit),base)
	body.rotation_degrees.x = 4+7*walk-11*wind+16*hit
	part()
	put(loft([[Vector3(0,.023,-.092),Vector2(.434,.331)],[body.position,Vector2(.168,.132)],[body.position+Vector3(0,.422,.052),Vector2(.227,.156)],[body.position+Vector3(0,.526,.059),Vector2(.102,.099)]]),"shell",base)
	var head := joint("head",Vector3(0,.736,.067),body)
	head.rotation_degrees.x = -5-8*hit
	orb(head,"gold",Vector3.ZERO,Vector3(.167,.209,.174))
	orb(head,"joint",Vector3(0,.039,-.077),Vector3(.189,.198,.164))
	part()
	var hem := .043
	var width := .674+.139*wind
	put(loft([[Vector3(0,hem,-.22-.202*walk),Vector2(width,.209)],[body.position+Vector3(0,.019,-.165),Vector2(.324,.144)],[body.position+Vector3(0,.417,-.079),Vector2(.346,.178)],[body.position+Vector3(0,.551,0),Vector2(.149,.129)]],75,285,18),"ruby",base)
	for s:int in [-1,1]:
		trail(base,"ruby",[body.position+Vector3(.104*s,.524,.11),body.position+Vector3(.26*s,.391,.048),body.position+Vector3(.282*s,.014,-.124),Vector3(width*s,hem,-.224-.217*walk)],[.081,.123,.11,.075],.831)
		part()
		var shoulder := Vector3(.213*s,.419,0)
		var hand := Vector3(.495*s,.158+.085*step,.144)
		if s<0:
			hand = Vector3(-.614,.246,.233).lerp(Vector3(-.571,.782,.096),wind).lerp(Vector3(-.331,.546,.643),hit)
		else:
			hand += Vector3(.187*wind,.329*wind+.173*hit,-.262*hit)
		var elbow := hand.lerp(shoulder,.454)+Vector3(.059*s,-.114,-.041)
		rod(body,"shell",shoulder,elbow,.102,.081)
		rod(body,"ivory",elbow,hand,.078,.105)
		rod(body,"gold",elbow.lerp(hand,.661),elbow.lerp(hand,.839),.112)
		orb(body,"joint",hand,Vector3(.079,.089,.081))
		if s>0:
			var censer := joint("censer",hand,body)
			censer.rotation_degrees.x = -4-28*wind+16*hit+6*wave
			for k:int in [-1,1]:
				rod(censer,"gold",Vector3(0,-.027,0),Vector3(.114*k,-.402,0),.015)
			rod(censer,"gold",Vector3(0,-.548,0),Vector3(0,-.396,0),.044,.136)
			rod(censer,"amber",Vector3(0,-.406,0),Vector3(0,-.352,0),.107,.063)
			rod(censer,"gold",Vector3(0,-.356,0),Vector3(0,-.31,0),.086,.019)
		if s<0:
			var pole := joint("staff",hand,body)
			pole.rotation_degrees.x = -5-21*wind+49*hit
			rod(pole,"gold",Vector3(0,-1.026,0),Vector3(0,.618,0),.035)
			ring(pole,Vector3(0,.717,0),.156,.033)
			orb(pole,"amber",Vector3(0,.717,0),Vector3.ONE*.064)
	part()
	rod(body,"joint",Vector3(0,.036,0),Vector3(0,.114,0),.218)
	block(body,"gold",Vector3(0,.079,.219),Vector3(.069,.048,.017))
	rod(body,"ruby",Vector3(0,.44,0),Vector3(0,.537,0),.24,.17)
	ring(body,Vector3(0,.366,.207),.074,.022)
	for s:int in [-1,1]:
		orb(body,"gold",Vector3(.221*s,.474,.032),Vector3(.131,.074,.147))
		trail(base,"gold",[body.position+Vector3(.073*s,.073,.166),Vector3(.104*s,.564,.219+.066*hit),Vector3(.158*s,hem+.037,.262)],[.021,.021,.026])
		trail(head,"joint",[Vector3(.137*s,.141,-.021),Vector3(.147*s,-.061,-.04),Vector3(.113*s,-.254,-.067)],[.077,.042,.006])
	part()
	rod(head,"gold",Vector3(0,.074,0),Vector3(0,.121,0),.198)
	orb(head,"black",Vector3(0,.009,.141),Vector3(.159,.066,.061))
	rod(head,"gold",Vector3(0,-.043,.179),Vector3(0,-.19,.189),.084,.011,6)
	gaze(head,.063,.002,.211,12)
	ring(body,Vector3(0,.753,-.221),.364,.036)
	rod(body,"gold",Vector3(0,.429,-.151),Vector3(0,.429,-.245),.051)
	for s:int in [-1,1]:
		ring(body,Vector3(s*.234,.471,.179),.073,.02)
		trail(base,"gold",[body.position+Vector3(s*.286,.37,.131),body.position+Vector3(s*.329,0,-.041),Vector3(s*width,hem+.054,-.164-.217*walk)],[.021,.023,.026])

