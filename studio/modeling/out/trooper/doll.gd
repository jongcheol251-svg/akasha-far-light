extends FineFoe

func room() -> Vector2:
	return Vector2(1.85,2.55)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fffff4 ecddc4 b79c88 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 ff7063 b3253e 641f3b b9ffff 57d9ff 226bb2 ffffff".split(" ")
	for i in ink.size():
		colors[i+1] = Color.html(ink[i])
	tones = {"white":[2,3,4],"navy":[6,7,8],"steel":[5,6,7],"cloth":[9,10,11],"gold":[12,13,14],"red":[15,16,17],"blue":[18,19,20],"lit":[18,18,19],"flash":[21,21,21]}
	deeper = {2:4,3:4,4:7,5:7,6:8,7:8,8:1,9:11,10:11,11:7,12:14,13:14,14:8,15:17,16:17,19:20}
	weights = {12:1.65,18:2.0,19:1.9,21:2.1}

func box(j:Node3D,t:String,p:Vector3,r:Vector3,a:=Vector3.ZERO) -> void:
	var x := r.x
	var y := r.y
	var c := minf(x,y)*.36
	put(plate([Vector2(-x,y-c),Vector2(c-x,y),Vector2(x-c,y),Vector2(x,y-c),Vector2(x,c-y),Vector2(x-c,-y),Vector2(c-x,-y),Vector2(-x,c-y)],2*r.z,c*.5,.01),t,j,p,a)

func tube(j:Node3D,t:String,a:Vector3,b:Vector3,r:float) -> void:
	var tip := Vector3.UP*a.distance_to(b)
	var w := Vector2.ONE*r
	put(loft([[Vector3.ZERO,Vector2.ZERO],[Vector3.ZERO,w],[tip,w],[tip,Vector2.ZERO]],0,360,12),t,j,a).basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func hoop(j:Node3D,p:Vector3,r:float,w:float,t:String) -> void:
	var path := []
	var widths := []
	for i in 25:
		path.append(p+Vector3(cos(i*PI/12),sin(i*PI/12),0)*r)
		widths.append(w)
	put(rope(path,widths,1,Vector3.BACK),t,j)

func _build(action:String,n:int) -> void:
	var breath := .016*sin(turn)
	var aim := 0.0
	var kick := 0.0
	var stride := 0.0
	var lift := 0.0
	match action:
		"run":
			stride = .305*cos(turn)
			lift = .23*sin(turn)
			breath = -.076+.051*absf(sin(turn))
		"windup":
			aim = [.28,.69,1.0][n]
		"strike":
			aim = [1.0,.92,.45][n]
			kick = [1.0,.38,0.0][n]
	var drop := aim*.193
	var b := joint("chest",Vector3(0,.85+breath-drop,0))
	for s:float in [-1,1]:
		part()
		var foot := Vector3(s*.17,.11,s*(.09+.142*aim+stride))
		foot.y += maxf(0,s*lift)
		var knee := Vector3(s*.16,.46-drop*.55,.07+drop+s*stride*.57+maxf(0,s*lift)*.72)
		box(b,"white",knee-b.position+Vector3(0,0,.085),Vector3(.097,.105,.06))
		tube(b,"navy",Vector3(s*.12,0,0),knee-b.position,.122)
		tube(b,"white",knee-b.position,foot-b.position,.111)
		box(b,"navy",foot-b.position+Vector3(0,0,.045),Vector3(.125,.104,.17))
	part()
	box(b,"white",Vector3(0,.225,0),Vector3(.221,.24,.126))
	box(b,"navy",Vector3.ZERO,Vector3(.25,.119,.19))
	box(b,"navy",Vector3(0,.288,0),Vector3(.263,.208,.196))
	put(ball(Vector3(.32,.306,.308)),"white",b,Vector3(0,.735,.024))
	part()
	var h := joint("helm",Vector3(0,.735,.024),b)
	put(ball(Vector3(.327,.173,.326)),"navy",h,Vector3(0,-.039,.014))
	put(loft([[Vector3(0,-.098,.015),Vector2(.321,.33)],[Vector3(0,.022,.015),Vector2(.332,.341)]],-73,73),"blue",h)
	box(h,"white",Vector3(0,-.173,.23),Vector3(.139,.081,.063))
	for s:float in [-1,1]:
		tube(h,"steel",Vector3(s*.274,-.04,0),Vector3(s*.34,-.04,0),.11)
	for s:float in [-1,1]:
		part()
		box(b,"white",Vector3(s*.297,.346,0),Vector3(.125,.124,.164),Vector3(0,0,-s*17))
	part()
	box(b,"steel",Vector3(0,.292,-.211),Vector3(.162,.15,.052))
	hoop(b,Vector3(0,.3,-.277),.085,.026,"gold")
	part()
	var gun := joint("rifle",Vector3(-.108-.048*aim,.182+.188*aim,.358+.175*aim-.107*kick),b)
	gun.rotation_degrees = Vector3(7-7*aim-29*kick,57*(1-aim),0)
	box(gun,"navy",Vector3(0,0,.115),Vector3(.102,.123,.375))
	box(gun,"steel",Vector3(0,.019,.16),Vector3(.112,.106,.226))
	box(gun,"white",Vector3(0,.051,.302),Vector3(.118,.078,.144))
	tube(gun,"navy",Vector3(0,0,.469),Vector3(0,0,.649),.082)
	tube(gun,"steel",Vector3(0,0,.558),Vector3(0,0,.651),.102)
	tube(gun,"navy",Vector3(0,0,.65),Vector3(0,0,.66),.056)
	for s:float in [-1,1]:
		part()
		var palm := gun.transform * Vector3(.066*s,-.089,.256 if s>0 else -.04)
		var elbow := Vector3(s*.327,.086+.126*aim,.138+.18*aim)
		tube(b,"navy",Vector3(s*.295,.313,0),elbow,.099)
		tube(b,"white",elbow,palm,.094)
		put(ball(Vector3.ONE*.113),"navy",b,palm)
	if kick>.8:
		part()
		put(ball(Vector3(.146,.143,.23)),"flash",gun,Vector3(0,0,.824))
		box(gun,"flash",Vector3(0,0,.79),Vector3(.227,.042,.038))
		box(gun,"flash",Vector3(0,0,.79),Vector3(.042,.222,.038))
