extends FineFoe
## 로렌츠 · 포효 / 변신형

func room() -> Vector2:
	return Vector2(2.6,3.82)

func _palette() -> void:
	colors.resize(32)
	var list := ["0d0b18","49516a","25293e","151626","596890","354166","20253e",
		"fafaff","c7d6ed","838daf","d5c9dd","a094af","665874","ff5360","b22042","611832",
		"ffffff","b5c1d5","7785a2","ff1938","482839","84506a","ffddab"]
	for i in list.size():
		colors[i+1] = Color.html(list[i])
	tones = {"suit":[2,3,4],"navy":[5,6,7],"silver":[17,18,19],"hair":[8,9,10],
		"skin":[11,12,13],"wine":[14,15,16],"blood":[14,20,15],"bone":[17,8,9],
		"wing":[22,21,4],"mouth":[16,4,1],"spark":[17,17,23]}
	deeper = {2:3,3:4,4:1,5:6,6:7,7:1,8:10,9:10,11:13,12:13,14:15,15:16,17:19,18:19,22:21}
	weights = {20:2.0,14:2.0,17:1.5,18:1.2}

func sweep(parent: Node3D, mat: String, path: Array, widths: Array, flat := 1.0) -> void:
	put(rope(path,widths,flat),mat,parent)

func _build(action: String, n: int) -> void:
	var root := joint("root",Vector3.ZERO)
	root.scale = Vector3.ONE*1.25
	var hip := Vector3(0,1.102+.016*sin(turn),0)
	var tilt := 27.0
	var yaw := -6.0
	var load_up := 0.0
	var hit := 0.0
	var stride := 0.0
	var air := 0.0
	match action:
		"run":
			stride = cos(turn)
			air = sin(turn)
			hip.y += -.122+.087*absf(air)
			tilt += 13
			yaw += stride*11
		"windup":
			load_up = [.29,.69,1.0][n]
			hip += Vector3(0,-.043,-.041)*load_up
			tilt += -39*load_up
			yaw *= 1-load_up
		"strike":
			hit = [1.0,.82,.31][n]
			hip += Vector3(0,-.451,.097)*hit
			tilt += 42*hit
			yaw *= 1-hit
	var body := joint("body",hip,root)
	body.rotation_degrees = Vector3(tilt,yaw,0)
	for s: float in [-1,1]:
		part()
		var thigh := hip+Vector3(.157*s,0,-.05*s)
		var foot := Vector3(.38*s,.11,-.204*s)
		if action=="run":
			foot = Vector3(.21*s,.11+.344*maxf(0,s*air),-.449*s*stride-.069)
		else:
			foot += Vector3(.196*s,0,-.084*s)*load_up+Vector3(.105*s,0,-.119)*hit
		var delta := foot-thigh
		var bend := Vector3(.22*s,delta.z,-delta.y).normalized()
		var knee := (thigh+foot)*.5+bend*sqrt(maxf(.002,.284-delta.length_squared()*.25))
		sweep(root,"navy",[thigh+Vector3.UP*.08,thigh,thigh.lerp(knee,.43),knee,knee+Vector3.DOWN*.04],[.066,.15,.142,.104,.067])
		sweep(root,"suit",[knee+Vector3.UP*.04,knee,knee.lerp(foot,.35),foot,foot-Vector3.UP*.06],[.067,.114,.119,.079,.051])
		sweep(root,"navy",[knee,knee.lerp(foot,.17)],[.123,.124])
		put(ball(Vector3(.105,.088,.195)),"suit",root,foot+Vector3(0,-.022,.065),Vector3(0,13*s,0))
	part()
	var chest := .767
	sweep(body,"suit",[Vector3(0,-.123,0),Vector3.ZERO,Vector3(0,.174,0),Vector3(0,chest*.77,.015),Vector3(0,chest,0),Vector3(0,chest+.095,0)],
		[.314,.323,.264,.427,.467,.17],.74)
	sweep(body,"skin",[Vector3(0,chest-.096,0),Vector3(0,chest+.069,.058),Vector3(0,chest+.16,.107)],[.184,.148,.114])
	part()
	var head := joint("head",hip+body.basis*Vector3(0,chest+.096,.09),root)
	head.rotation_degrees.x = -4-load_up*26+hit*21
	head.position.y += .113*hit
	put(ball(Vector3(.257,.267,.248)),"skin",head,Vector3(0,.232,.018),Vector3.ZERO,.12)
	var jaw := .056+load_up*.045
	put(ball(Vector3(.121,jaw,.056)),"mouth",head,Vector3(0,.09,.225))
	for s: float in [-1,1]:
		sweep(head,"bone",[Vector3(.075*s,.119,.227),Vector3(.071*s,.082,.269),Vector3(.06*s,.019,.257)],[.031,.026,.002])
		sweep(head,"skin",[Vector3(.214*s,.174,.018),Vector3(.278*s,.197,-.004),Vector3(.38*s,.291,-.111)],[.074,.06,.002],.64)
		var eye := joint("eye%d" % int(s),Vector3(.105*s,.202,.249),head)
		eye.rotation_degrees.y = 24*s
		var d := int(s)
		stamps.append({"node":eye,"least":.26,"deep":.14,"dots":[[-2*d,-1,1],[-d,-1,1],[0,-1,1],[d,-2,1],[2*d,-2,1],[2*d,-1,15],[d,-1,20],[-2*d,0,15],[-d,0,20],[0,0,14],[d,0,20],[2*d,0,15],[-d,1,15],[0,1,20],[d,1,15]]})
	part()
	put(ball(Vector3(.304,.273,.261)),"suit",head,Vector3(0,.279,-.08))
	put(ball(Vector3(.315,.205,.332)),"suit",head,Vector3(0,.411,-.051))
	sweep(head,"suit",[Vector3(0,.316,.277),Vector3(0,.452,.208),Vector3(0,.517,-.022),Vector3(0,.49,-.266),Vector3(0,.404,-.451)],[.004,.144,.139,.116,.002],.85)
	for s: float in [-1,1]:
		sweep(head,"suit",[Vector3(.226*s,.173,.114),Vector3(.212*s,.357,.123),Vector3(.177*s,.443,-.065),Vector3(.235*s,.401,-.373)],[.003,.091,.135,.003])
	sweep(head,"hair",[Vector3(-.112,.337,.229),Vector3(-.15,.438,.251),Vector3(-.156,.559,.113),Vector3(-.131,.611,-.081),Vector3(-.127,.53,-.276)],[.005,.048,.052,.041,.004],.72)
	var orbit_phase := turn+.32
	for s: float in [-1,1]:
		part()
		var shoulder := hip+body.basis*Vector3(.469*s,chest-.047,.012)
		var elbow := hip+Vector3(.761*s,.225,.185)
		var hand := hip+Vector3(.836*s,-.168,.584)
		hand.z += .243*s*stride
		elbow = elbow.lerp(hip+Vector3(.983*s,.823,-.092),load_up).lerp(hip+Vector3(.753*s,.251,1.104),hit)
		hand = hand.lerp(hip+Vector3(1.469*s,1.063,.153),load_up).lerp(hip+Vector3(.534*s,-.144,1.393),hit)
		var bulk := 1.19
		put(ball(Vector3(.199,.207,.215)*bulk),"skin",root,shoulder)
		sweep(root,"skin",[shoulder,shoulder.lerp(elbow,.49),elbow,elbow.lerp(hand,.36),hand],
			[.157*bulk,.166*bulk,.109*bulk,.159*bulk,.091*bulk])
		var cuff := shoulder.lerp(elbow,.61)
		sweep(root,"suit",[shoulder.lerp(elbow,.39),cuff],[.178*bulk,.166*bulk])
		sweep(root,"suit",[cuff+Vector3(.14*s,0,0),cuff+Vector3(.246*s,-.137,-.112)],[.074,.002],.7)
		put(ball(Vector3(.129,.144,.122)*bulk),"wine",root,hand)
		var claw := joint("claw%d" % int(s),hand,root)
		claw.rotation_degrees = Vector3(-25*load_up,17*s,115*s*load_up)
		claw.scale = Vector3.ONE*bulk
		for f: float in [-1,0,1]:
			var knuckle := Vector3(.088*f,-.055,.045)
			var hook := Vector3(.175*f,-.214+.041*absf(f),.143)
			sweep(claw,"wine",[knuckle,knuckle.lerp(hook,.48)+Vector3(0,0,.042),hook],[.068,.064,.047])
			sweep(claw,"blood",[hook+Vector3(0,.035,.012),hook+Vector3(0,-.063,-.016),hook+Vector3(-.024*f,-.143,-.133)],[.054,.039,.002])
		sweep(claw,"wine",[Vector3(-.083*s,.035,.056),Vector3(-.214*s,-.023,.118),Vector3(-.244*s,-.148,.068)],[.069,.057,.002])
	var wing_angle := 2*sin(turn)+hit*22+absf(air)*9
	part()
	for s: float in [-1,1]:
		var wing := joint("wing%d" % int(s),hip+body.basis*Vector3(.238*s,chest-.08,-.17),root)
		wing.rotation_degrees.x = wing_angle
		wing.scale = Vector3(s*.79,.91,1)
		var high := Vector3(.421,.509,-.47)
		var tip := Vector3(.556,-.558,-.752)
		var fold := Vector3(.27,-.332,-.633)
		sweep(wing,"suit",[Vector3.ZERO,Vector3(.16,.165,-.33),high,Vector3(.523,.643,-.485)],[.101,.108,.081,.002])
		sweep(wing,"suit",[high,Vector3(.556,.236,-.573),Vector3(.61,-.119,-.674),tip],[.082,.075,.057,.005])
		sweep(wing,"navy",[high,Vector3(.374,.164,-.56),fold],[.066,.054,.003])
		sweep(wing,"wing",[Vector3(.43,.455,-.481),Vector3(.485,.139,-.592),Vector3(.49,-.178,-.676),tip],[.018,.117,.115,.003],.44)
		sweep(wing,"wing",[high,Vector3(.266,.149,-.488),Vector3(.222,-.104,-.56),fold],[.03,.131,.142,.003],.49)
	part()
	sweep(body,"hair",[Vector3(0,.35,.19),Vector3(0,.594,.31),Vector3(0,.735,.258),Vector3(0,.833,.125)],[.002,.134,.183,.133],.54)
	sweep(body,"wine",[Vector3(0,.376,.238),Vector3(0,.533,.343),Vector3(0,.701,.358),Vector3(0,.779,.282)],[.003,.068,.051,.062],.62)
	for s: float in [-1,1]:
		var flap := joint("flap%d" % int(s),hip+body.basis*Vector3(.277*s,.766,-.09),root)
		flap.rotation_degrees.x = 8+sin(turn)*3+17*load_up+36*hit+absf(air)*17
		sweep(flap,"silver",[Vector3(-.179*s,.159,0),Vector3(.032*s,.051,0),Vector3(.16*s,-.116,-.123),Vector3(.214*s,-.488,-.298),Vector3(.314*s,-.884,-.449),Vector3(.555*s,-1.225,-.601)],[.07,.235,.254,.257,.224,.003],.57)
		sweep(flap,"silver",[Vector3(.053*s,-.166,-.123),Vector3(.046*s,-.606,-.28),Vector3(.03*s,-1.105,-.481),Vector3(.125*s,-1.4,-.532)],[.165,.206,.167,.002],.57)
		sweep(flap,"silver",[Vector3(.347*s,-.42,-.267),Vector3(.472*s,-.683,-.359),Vector3(.658*s,-.869,-.49)],[.131,.124,.002],.59)
	part()
	for i in 3:
		var side := float(i-1)
		var pulse := sin(orbit_phase+2.094*i)
		var orb := hip+Vector3((1.36+.07*pulse)*side,.49+.115*pulse,.345*side)
		if i==1:
			orb = hip+Vector3(.186*pulse,1.211+.049*pulse,-.855)
		orb = orb.lerp(hip+Vector3(.947*side,-.22+.057*(1-absf(side)),1.492),hit)
		put(ball(Vector3.ONE*.103),"blood",root,orb)
		put(ball(Vector3.ONE*.027),"spark",root,orb+Vector3(-.043,.06,.069))
