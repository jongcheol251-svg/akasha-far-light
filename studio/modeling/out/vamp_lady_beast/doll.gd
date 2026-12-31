extends FineFoe
## 카밀라 · 혈검 / 변신형

func room() -> Vector2:
	return Vector2(3.98,3.14)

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
	var hip := Vector3(0,1.01+.016*sin(turn),0)
	var tilt := 34.0
	var yaw := 12.0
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
			hip += Vector3(0,-.48,-.206)*load_up
			tilt += 33*load_up
			yaw *= 1-load_up
		"strike":
			hit = [1.0,.82,.31][n]
			hip += Vector3(0,-.319,.249)*hit
			tilt += 40*hit
			yaw *= 1-hit
	var body := joint("body",hip,root)
	body.rotation_degrees = Vector3(tilt,yaw,0)
	for s: float in [-1,1]:
		part()
		var thigh := hip+Vector3(.12*s,0,-.05*s)
		var foot := Vector3(.29*s,.11,-.283*s)
		if action=="run":
			foot = Vector3(.21*s,.11+.344*maxf(0,s*air),-.449*s*stride-.069)
		else:
			foot += Vector3(.196*s,0,-.38)*load_up+Vector3(.105*s,0,(.46 if s<0 else -.203))*hit
		var delta := foot-thigh
		var bend := Vector3(.22*s,delta.z,-delta.y).normalized()
		var knee := (thigh+foot)*.5+bend*sqrt(maxf(.002,.246-delta.length_squared()*.25))
		sweep(root,"navy",[thigh+Vector3.UP*.08,thigh,thigh.lerp(knee,.43),knee,knee+Vector3.DOWN*.04],[.066,.15,.142,.104,.067])
		sweep(root,"suit",[knee+Vector3.UP*.04,knee,knee.lerp(foot,.35),foot,foot-Vector3.UP*.06],[.067,.114,.119,.079,.051])
		sweep(root,"silver",[knee,knee.lerp(foot,.17)],[.123,.124])
		put(ball(Vector3(.105,.088,.195)),"suit",root,foot+Vector3(0,-.022,.065),Vector3(0,13*s,0))
	part()
	var chest := .655
	sweep(body,"suit",[Vector3(0,-.123,0),Vector3.ZERO,Vector3(0,.174,0),Vector3(0,chest*.77,.015),Vector3(0,chest,0),Vector3(0,chest+.095,0)],
		[.235,.256,.167,.319,.346,.125],.74)
	sweep(body,"skin",[Vector3(0,chest-.096,0),Vector3(0,chest+.069,.058),Vector3(0,chest+.16,.107)],[.184,.148,.114])
	part()
	var head := joint("head",hip+body.basis*Vector3(0,chest+.096,.09),root)
	head.rotation_degrees.x = -4+load_up*9+hit*11
	head.position.y += .115*hit+.06*load_up
	put(ball(Vector3(.257,.267,.248)),"skin",head,Vector3(0,.232,.018),Vector3.ZERO,.12)
	var jaw := .043
	put(ball(Vector3(.121,jaw,.056)),"mouth",head,Vector3(0,.09,.225))
	for s: float in [-1,1]:
		sweep(head,"bone",[Vector3(.075*s,.119,.227),Vector3(.071*s,.082,.269),Vector3(.06*s,.019,.257)],[.031,.026,.002])
		sweep(head,"skin",[Vector3(.214*s,.174,.018),Vector3(.278*s,.197,-.004),Vector3(.38*s,.291,-.111)],[.074,.06,.002],.64)
		var eye := joint("eye%d" % int(s),Vector3(.105*s,.202,.249),head)
		eye.rotation_degrees.y = 24*s
		var d := int(s)
		stamps.append({"node":eye,"least":.26,"deep":.14,"dots":[[-2*d,-1,1],[-d,-1,1],[0,-1,1],[d,-2,1],[2*d,-2,1],[2*d,-1,15],[d,-1,20],[-2*d,0,15],[-d,0,20],[0,0,14],[d,0,20],[2*d,0,15],[-d,1,15],[0,1,20],[d,1,15]]})
	part()
	put(ball(Vector3(.285,.217,.275)),"hair",head,Vector3(0,.339,-.027))
	put(ball(Vector3(.265,.225,.202)),"hair",head,Vector3(0,.239,-.092))
	for s: float in [-1,1]:
		sweep(head,"hair",[Vector3(.119*s,.46,.081),Vector3(.224*s,.334,.11),Vector3(.239*s,.16,.13),Vector3(.218*s,-.016,.195)],[.095,.086,.052,.003])
	sweep(head,"hair",[Vector3(-.109,.478,.11),Vector3(-.045,.412,.206),Vector3(.041,.357,.251),Vector3(.172,.259,.221)],[.088,.104,.068,.002],.65)
	sweep(head,"hair",[Vector3(-.058,.458,.17),Vector3(-.113,.37,.216),Vector3(-.198,.244,.185)],[.089,.073,.003],.73)
	var knot := Vector3(0,.43,-.248)
	put(ball(Vector3(.129,.117,.153)),"wine",head,knot)
	var pony := joint("pony",knot,head)
	pony.rotation_degrees.x = 7+sin(turn)*4+load_up*17+hit*48+absf(air)*19
	sweep(pony,"hair",[Vector3(0,0,-.065),Vector3(0,.027,-.203),Vector3(0,-.067,-.364),Vector3(0,-.359,-.439),Vector3(0,-.661,-.46),Vector3(0,-.851,-.568),Vector3(0,-1.036,-.674)],[.09,.172,.194,.175,.165,.102,.004],.85)
	for s: float in [-1,1]:
		sweep(pony,"hair",[Vector3(.078*s,-.43,-.436),Vector3(.092*s,-.696,-.484),Vector3(.205*s,-.895+.042*s,-.634)],[.085,.079,.003])
	var grip := hip+Vector3(-.688,.055,.727+.136*stride)
	for s: float in [-1,1]:
		part()
		var shoulder := hip+body.basis*Vector3(.352*s,chest-.047,.012)
		var elbow := hip+Vector3(.586*s,.225,.185)
		var hand := hip+Vector3(.688*s,-.145,.584)
		if s<0:
			elbow = elbow.lerp(hip+Vector3(-.663,.174,.193),load_up).lerp(hip+Vector3(-.422,.233,1.072),hit)
			grip = grip.lerp(hip+Vector3(-.661,-.26,.567),load_up).lerp(hip+Vector3(-.393,.242,1.556),hit)
			hand = grip
		else:
			elbow = elbow.lerp(hip+Vector3(.719,.154,.716),load_up).lerp(hip+Vector3(.697,.153,.862),hit)
			hand.z -= .19*stride
			hand = hand.lerp(hip+Vector3(.606,-.158,1.043),load_up).lerp(hip+Vector3(.49,.066,1.284),hit)
		var bulk := 1.0
		put(ball(Vector3(.199,.207,.215)*bulk),"skin",root,shoulder)
		sweep(root,"skin",[shoulder,shoulder.lerp(elbow,.49),elbow,elbow.lerp(hand,.36),hand],
			[.157*bulk,.166*bulk,.109*bulk,.159*bulk,.091*bulk])
		var cuff := shoulder.lerp(elbow,.61)
		sweep(root,"suit",[shoulder.lerp(elbow,.39),cuff],[.178*bulk,.166*bulk])
		sweep(root,"suit",[cuff+Vector3(.14*s,0,0),cuff+Vector3(.246*s,-.137,-.112)],[.074,.002],.7)
		put(ball(Vector3(.129,.144,.122)*bulk),"skin",root,hand)
		if s<0:
			continue
		var claw := joint("claw%d" % int(s),hand,root)
		claw.rotation_degrees = Vector3(-104*hit,17*s,0)
		claw.scale = Vector3.ONE*bulk
		for f: float in [-1,0,1]:
			var knuckle := Vector3(.088*f,-.055,.045)
			var hook := Vector3(.175*f,-.214+.041*absf(f),.143)
			sweep(claw,"skin",[knuckle,knuckle.lerp(hook,.48)+Vector3(0,0,.042),hook],[.068,.064,.047])
			sweep(claw,"bone",[hook+Vector3(0,.035,.012),hook+Vector3(0,-.063,-.016),hook+Vector3(-.024*f,-.143,-.133)],[.054,.039,.002])
		sweep(claw,"bone",[Vector3(-.083*s,.035,.056),Vector3(-.214*s,-.023,.118),Vector3(-.244*s,-.148,.068)],[.069,.057,.002])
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
	for s: float in [-1,1]:
		sweep(body,"silver",[Vector3(.203*s,.665,.093),Vector3(.165*s,.547,.224),Vector3(.084*s,.422,.246),Vector3(.102*s,.281,.159)],[.063,.078,.058,.002],.52)
		var tail := joint("tail%d" % int(s),hip+Vector3(.125*s,.071,-.096),root)
		tail.rotation_degrees.x = 12+sin(turn)*3+load_up*27+hit*44+absf(air)*27
		sweep(tail,"suit",[Vector3.ZERO,Vector3(.044*s,-.207,-.116),Vector3(.135*s,-.443,-.267),Vector3(.298*s,-.734,-.433)],[.126,.157,.145,.002],.38)
		sweep(tail,"wine",[Vector3.ZERO,Vector3(.057*s,-.215,-.083),Vector3(.146*s,-.457,-.232),Vector3(.298*s,-.734,-.402)],[.08,.128,.106,.002],.31)
		sweep(tail,"suit",[Vector3(.053*s,-.286,-.187),Vector3(.036*s,-.411,-.261),Vector3(-.036*s,-.603,-.343)],[.093,.073,.003],.42)
	var aim := Vector3(-18+sin(turn)*3,-34,0).lerp(Vector3(4,-11,0),load_up).lerp(Vector3(-2,0,0),hit)
	part()
	var blade := joint("rapier",grip,root)
	blade.rotation_degrees = aim
	sweep(blade,"suit",[Vector3(0,0,-.22),Vector3(0,0,.16)],[.039,.04])
	put(ball(Vector3.ONE*.06),"silver",blade,Vector3(0,0,-.213))
	sweep(blade,"silver",[Vector3(0,0,.059),Vector3(0,0,.09),Vector3(0,0,.165),Vector3(0,0,.206)],[.15,.163,.119,.054])
	for s: float in [-1,1]:
		sweep(blade,"bone",[Vector3(0,0,-.182),Vector3(.127*s,-.089,-.096),Vector3(.132*s,-.086,.034),Vector3(.084*s,-.073,.122)],[.025,.029,.028,.021])
	sweep(blade,"wine",[Vector3(0,0,.18),Vector3(0,0,.323),Vector3(0,0,1.08),Vector3(0,0,1.244)],[.052,.058,.043,.003])
	sweep(blade,"blood",[Vector3(0,.038,.223),Vector3(0,.036,.356),Vector3(0,.031,1.08),Vector3(0,0,1.244)],[.014,.026,.016,.002])
