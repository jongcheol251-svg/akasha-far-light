extends FineFoe

func room() -> Vector2:
	return Vector2(2.75,4.8)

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
	var raise := 0.0
	var slam := 0.0
	var sway := 0.0
	match action:
		"run":
			sway = sin(turn)
			breath = .05*absf(sway)
		"windup":
			raise = [.24,.61,1.0][n]
		"strike":
			slam = [1.0,.84,.32][n]
	var waist := joint("waist",Vector3(0,1.32+breath,0))
	var b := joint("armor",Vector3.ZERO,waist)
	b.rotation_degrees.x = 19*slam-9*raise+6*absf(sway)
	part()
	put(loft([[Vector3(.125*sway,-1.30-breath,-.19*absf(sway)),Vector2(.76,.59)],[Vector3(0,-.32,0),Vector2(.46,.37)],[Vector3.ZERO,Vector2(.36,.30)],[Vector3(0,.76,0),Vector2(.48,.35)],[Vector3(0,.95,0),Vector2(.22,.2)]]),"white",waist)
	tube(b,"navy",Vector3(0,-.08,0),Vector3(0,.095,0),.388)
	part()
	put(loft([[Vector3(0,-.45,-.545-.34*absf(sway)-.36*slam),Vector2(.75,.19)],[Vector3(0,.68,-.28),Vector2(.63,.21)],[Vector3(0,.89,-.2),Vector2(.45,.19)]],90,270),"red",b)
	put(ball(Vector3(.39,.419,.374)),"navy",b,Vector3(0,1.22,.015))
	part()
	var h := joint("hood",Vector3(0,1.22,.015),b)
	h.rotation_degrees.x = -10
	put(ball(Vector3(.326,.343,.227)),"gold",h,Vector3(0,-.04,.17))
	put(ball(Vector3(.338,.164,.244)),"navy",h,Vector3(0,-.058,.217))
	box(h,"gold",Vector3(0,-.21,.32),Vector3(.16,.115,.059))
	for s:int in [-1,1]:
		var eye := joint("eye"+str(s),Vector3(s*.122,-.036,.448),h)
		eye.rotation_degrees.y = s*22
		stamps.append({"node":eye,"least":.27,"deep":.12,"dots":[[0,0,12],[s,0,12],[2*s,0,12]]})
	put(ball(Vector3(.496,.19,.409)),"red",b,Vector3(0,.896,0))
	part()
	box(b,"gold",Vector3(0,.486,.185),Vector3(.473,.326,.211))
	box(b,"white",Vector3(0,.51,.204),Vector3(.416,.267,.216))
	hoop(b,Vector3(0,.521,.449),.15,.037,"gold")
	for s:float in [-1,1]:
		part()
		var pad := joint("guard"+str(s),Vector3(s*.589,.734,0),b)
		pad.rotation_degrees.z = -s*17
		box(pad,"navy",Vector3(0,-.097,0),Vector3(.294,.192,.315))
		box(pad,"gold",Vector3.ZERO,Vector3(.346,.228,.362))
		box(pad,"white",Vector3(0,.055,0),Vector3(.305,.193,.366))
	part()
	box(b,"navy",Vector3(0,.535,-.506),Vector3(.41,.394,.158))
	var center := Vector3(0,1.217,-.515)
	hoop(b,center,.683,.057,"gold")
	for s:float in [-1,1]:
		for y:float in [-1,1]:
			var socket := center+Vector3((.518 if y>0 else .673)*s,(.445 if y>0 else -.133),0)
			box(b,"steel",socket,Vector3(.112,.107,.085))
			tube(b,"lit" if action=="windup" else "blue",socket-Vector3.BACK*.098,socket+Vector3.BACK*.098,.073+raise*.035)
		part()
		var stack := Vector3(.279*s,.247,-.671)
		tube(b,"steel",stack,stack+Vector3.UP*.815,.141)
		tube(b,"gold",stack+Vector3.UP*.16,stack+Vector3.UP*.25,.153)
		tube(b,"blue",stack+Vector3.UP*.59,stack+Vector3.UP*.7,.155)
		tube(b,"navy",stack+Vector3.UP*.7,stack+Vector3.UP*.83,.163)
		tube(b,"lit",stack+Vector3.UP*.82,stack+Vector3.UP*.845,.102)
	var grip := Vector3(-1.148-.16*raise+.333*slam,.308+1.224*raise+.149*slam+.12*absf(sway),.516+.35*slam+.16*raise+.18*sway)
	var elbow := Vector3(-.804-.369*raise,.103+.874*raise+.254*slam,.034+.352*slam+.21*raise)
	part()
	tube(b,"gold",Vector3(-.64,.66,0),elbow,.168)
	put(ball(Vector3.ONE*.193),"steel",b,elbow)
	tube(b,"navy",elbow,grip,.119)
	tube(b,"gold",elbow.lerp(grip,.21),elbow.lerp(grip,.78),.183)
	tube(b,"lit",elbow.lerp(grip,.71),elbow.lerp(grip,.8),.185)
	box(b,"gold",grip,Vector3(.143,.14,.128))
	part()
	var left := Vector3(.782+.195*raise+.286*slam,.085+.199*slam,.312-.624*slam-.21*sway)
	tube(b,"white",Vector3(.61,.665,0),left,.185)
	tube(b,"gold",left,left+Vector3(0,.1,-.047),.206)
	put(ball(Vector3.ONE*.153),"navy",b,left+Vector3(0,-.096,.075))
	part()
	var pole := joint("scepter",grip,b)
	pole.rotation_degrees = Vector3(-43*slam+18*raise,0,12*raise)
	tube(pole,"gold",Vector3(0,-1.593,0),Vector3(0,.897,0),.053)
	tube(pole,"steel",Vector3(0,-1.593,0),Vector3(0,-1.338,0),.075)
	hoop(pole,Vector3(0,1.122,0),.248,.054,"gold")
	tube(pole,"gold",Vector3(0,.8,0),Vector3(0,1.09,0),.078)
	put(ball(Vector3.ONE*.131),"lit",pole,Vector3(0,1.12,0))
	for s:float in [-1,1]:
		part()
		var scroll := joint("seal"+str(s),Vector3(s*.179,.035,.335),waist)
		scroll.rotation_degrees = Vector3(-12+4*sway,0,s*6+6*sway)
		box(scroll,"gold",Vector3(0,-.49,0),Vector3(.104,.528,.027))
		box(scroll,"cloth",Vector3(0,-.489,.027),Vector3(.077,.484,.016))
		tube(scroll,"red",Vector3(0,-.05,.026),Vector3(0,-.05,.101),.099)
