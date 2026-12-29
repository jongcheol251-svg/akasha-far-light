extends TallHero
## 이스카제나 · 영혼의 등불

func room() -> Vector2:
	return Vector2(1.78,2.79)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 ffffff e3dffc a79dd6 58537e 302c51 181634 ffe8e2 f3b5ad b66878 ffe5f2 ffaccf e5699f a53968 69204a ff605d ce153f 80153a 979bc3 615f8c 252038 141024 ffcb9f ff354b".split(" ")
	for i in ink.size():
		colors[i+1] = Color.html(ink[i])
	tones = {"cloth":[5,6,7],"fold":[6,7,22],"black":[6,21,22],"boot":[20,21,22],"silver":[2,19,20],"trim":[2,3,4],"veil":[2,3,4],"skin":[8,8,9],"pink":[11,12,13],"rose":[12,13,14],"curl":[13,14,15],"ruby":[16,17,18],"fire":[23,24,24]}
	deeper = {2:4,3:4,4:20,5:7,6:22,7:1,8:9,9:10,11:13,12:14,13:14,14:15,15:1,16:17,17:18,19:20,20:21,21:1,22:1}
	weights = {2:1.34,8:1.45,11:1.3,16:2.0,17:2.0,23:2.0,24:2.0}

func rest() -> Dictionary:
	return {"body":Vector3(3,-9,0),"head":Vector3(-19,11,-9),"arm_r":Vector3(-6,0,-26),"fore_r":-29.0,"arm_l":Vector3(6,0,34),"fore_l":-39.0,"wrist":Vector3.ZERO}

var move_name := ""
var phase := 0

# 팔을 뻗는 방위와 도끼의 날 방향은 따로 조절한다.
func _swing(yaw:float,lean:float,reach:float,arm:Vector3,bend:float,offhand:Vector3,axe:Vector3) -> Dictionary:
	return {"body":Vector3(lean,yaw,-5*reach),"head":Vector3(-19-.76*lean,-yaw*.67,-5),"arm_r":arm,"fore_r":bend,"arm_l":offhand,"fore_l":-19.0,"axe":axe,
		"leg_r":Vector3(-32*reach,0,-10),"leg_l":Vector3(26*reach,0,13),"shin_r":23*reach,"shin_l":18*reach,
		"lift":-.073*reach,"shift":Vector3(0,0,.186*reach),"wave":phase*1.56,"wind":Vector3(-.011*yaw,.1,-.89*reach),"flare":reach}

func frame(action:String,n:int,count:int) -> Dictionary:
	move_name = action
	phase = n
	var t := TAU*n/count
	var q := cos(t)
	var left := Vector3(14,0,39)
	match action:
		"idle":
			return {"lift":-.012+.012*sin(t),"wave":t,"head":Vector3(-19,11,-7-3*q),"fore_l":-37+6*sin(t),"axe":Vector3(-29+4*q,9,-21)}
		"run":
			return {"body":Vector3(19,10*q,0),"head":Vector3(-30,-8*q,3),"lift":-.019+.049*absf(sin(t)),"wave":t,"wind":Vector3(.15*q,.12,-1.4),"flare":.86,
				"leg_r":Vector3(36*q,0,-6),"leg_l":Vector3(-36*q,0,6),"shin_r":13+73*maxf(0,sin(t)),"shin_l":13+73*maxf(0,-sin(t)),
				"arm_r":Vector3(27-21*q,0,-28),"fore_r":-23.0,"arm_l":Vector3(-14+29*q,0,21),"fore_l":-63.0,"axe":Vector3(49-13*q,17,-26)}
		"slash_a":
			return [
				_swing(48,-6,.28,Vector3(-87,-106,-26),-38,left,Vector3(-134,-60,-12)),
				_swing(-32,21,1,Vector3(-96,61,2),-4,Vector3(40,0,52),Vector3(-83,41,2)),
				_swing(-61,18,.78,Vector3(-78,115,9),-12,left,Vector3(-52,78,-3)),
				_swing(-28,8,.32,Vector3(-47,55,4),-33,left,Vector3(-36,49,5))][n]
		"slash_b":
			return [
				_swing(-48,6,.28,Vector3(-39,104,16),-66,left,Vector3(-43,84,14)),
				_swing(31,14,1,Vector3(-99,-64,-9),-4,Vector3(32,0,56),Vector3(-106,-38,0)),
				_swing(62,4,.74,Vector3(-113,-126,-16),-9,left,Vector3(-127,-74,-10)),
				_swing(23,6,.29,Vector3(-44,-63,-19),-26,left,Vector3(-57,-36,-9))][n]
		"smash":
			var e:float = [.19,.68,1,.76,.23][n]
			var angle:float = [-144,-72,0,88,216][n]
			var p := _swing(-28,12,e,Vector3(-97,-16,-7),-81+80*e,Vector3(-78,89,13),Vector3(-97,angle-51,-6))
			p.tilt = Vector3(0,angle,0)
			p.flare = e*1.59
			p.wind = Vector3(1.3*e,.51,-1.51*e)
			return p
		"guard":
			if n<2:
				return _swing(-8,9+10*n,.53,Vector3(-32,57,6),-87,Vector3(-17,-57,-4),Vector3(-124,48,34)).merged({"fore_l":-76.0},true)
			return _swing(7,-9,.43,Vector3(-107,-75,-4),-11,Vector3(-109,74,8),Vector3(-121,-67,0))
		"throw":
			return [
				_swing(-42,-15,.27,Vector3(-162,0,-23),-48,left,Vector3(-216,0,-14)),
				_swing(24,26,1,Vector3(-119,-18,0),-4,Vector3(29,0,36),Vector3(-98,0,-8)),
				_swing(38,38,.84,Vector3(-79,-4,0),-9,left,Vector3(-43,0,0))][n]
		"dash":
			return _swing(-21,43-18*n,1,Vector3(49,0,-29),-14,Vector3(-65,0,17),Vector3(57,28,-16)).merged({"wind":Vector3(.15,.54,-2),"lift":-.116+.097*n},true)
		"leap":
			if n==0:
				return _swing(-22,-8,.32,Vector3(-159,0,-24),-23,left,Vector3(-161,14,-24)).merged({"lift":.244,"shin_l":93.0},true)
			return _swing(29,42,1,Vector3(-125,-22,-6),-5,Vector3(47,0,37),Vector3(-63,6,-5))
		"burst":
			if n<2:
				return {"body":Vector3(5,0,0),"head":Vector3(-18-8*n,0,6-12*n),"shut":n==1,"lift":-.028,"axe":Vector3(8,0,-76)}
			return _swing(5,-15,.24,Vector3(-122,-62,-18),-15,Vector3(-122,62,18),Vector3(-135,-47,-14)).merged({"head":Vector3(-31+12*(n-2),-5,-8),"shut":n==2,"flare":1.02,"wind":Vector3(0,.19,-.92)},true)
		"hurt":
			return {"body":Vector3(-24,24,-9),"arm_r":Vector3(8,0,-42),"arm_l":Vector3(22,0,59),"shut":true,"lift":-.071,"axe":Vector3(-12,0,-39)}
		"down":
			return {"lift":[-.084,-.211,-.223][n],"body":Vector3([16,22,63][n],-10,5),"head":Vector3(7,0,11),"leg_r":Vector3(-17,0,-9),"leg_l":Vector3(-11,0,11),"shin_r":54+30*n,"shin_l":38+37*n,"shut":true,"arm_r":Vector3(-26,0,-31),"arm_l":Vector3(-31,0,29),"axe":Vector3(-63-11*n,19,-36)}
	return {}

func _dress(variant:Variant) -> void:
	var hip:Node3D = joints.hip
	hip.scale = Vector3.ONE*.889
	hip.position *= .889
	var b:Node3D = joints.body
	var h:Node3D = joints.head
	if move_name=="burst" and phase<2:
		for s:int in [-1,1]:
			var end := "r" if s<0 else "l"
			var arm:Node3D = joints["arm_"+end]
			var fore:Node3D = joints["fore_"+end]
			var palm:Node3D = joints["hand_"+end]
			var chin := h.transform*Vector3(.138*s,.096,.146)
			var elbow := Vector3(.261*s,.325,.192)
			arm.basis = Basis(Quaternion(Vector3.DOWN,(elbow-arm.position).normalized()))
			fore.position = arm.transform.affine_inverse()*elbow
			fore.basis = arm.basis.inverse()*Basis(Quaternion(Vector3.DOWN,(chin-elbow).normalized()))
			palm.position = (arm.transform*fore.transform).affine_inverse()*chin
	for side: String in ["r", "l"]:
		part()
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.078, 0.081)], [Vector3(0, -0.4, 0), Vector2(0.06, 0.07)]]), "skin", joints["leg_" + side])
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.062, 0.07)], [Vector3(0, -0.12, -0.005), Vector2(0.066, 0.076)], [Vector3(0, -0.33, 0), Vector2(0.052, 0.058)]]), "skin", joints["shin_" + side])
		put(ball(Vector3(0.074, 0.059, 0.122)), "boot", joints["shin_" + side], Vector3(0, -0.36, 0.035))
	part()
	put(loft([[Vector3(0, -0.06, 0), Vector2(0.148, 0.12)], [Vector3(0, 0.12, 0), Vector2(0.124, 0.1)], [Vector3(0, 0.34, 0), Vector2(0.168, 0.12)], [Vector3(0, 0.45, 0), Vector2(0.15, 0.1)], [Vector3(0, 0.52, 0), Vector2(0.055, 0.055)]]), "cloth", joints["body"])
	for side:String in ["r","l"]:
		part()
		var arm:Node3D = joints["arm_"+side]
		var fore:Node3D = joints["fore_"+side]
		put(ball(Vector3(.106,.142,.114)),"cloth",arm,Vector3(0,-.055,0))
		put(loft([[Vector3(0,-.144,0),Vector2.ONE*.087],[Vector3(0,-.21,0),Vector2.ONE*.067]]),"black",arm)
		put(ball(Vector3(.089,.081,.089)),"trim",arm,Vector3(0,-.232,0))
		put(loft([[Vector3(0,.02,0),Vector2.ONE*.062],[Vector3(0,-.249,0),Vector2.ONE*.048]]),"skin",fore)
		put(ball(Vector3(.062,.069,.058)),"skin",joints["hand_"+side],Vector3(0,-.027,0))
		put(loft([[Vector3(0,-.241,0),Vector2.ONE*.062],[Vector3(0,-.297,0),Vector2.ONE*.059]]),"black",joints["shin_"+side])
	part()
	put(loft([[Vector3(0,.121,0),Vector2(.146,.129)],[Vector3(0,.032,0),Vector2(.162,.136)]]),"black",b)
	put(ball(Vector3(.112,.066,.074)),"skin",b,Vector3(0,.449,.058))
	_skirt(hip)
	part()
	put(ball(Vector3(.181,.194,.18)),"skin",h,Vector3(0,.189,0),Vector3.ZERO,.7)
	eyes(1,18,17,Vector3(.066,.147,.165))
	for mark:Dictionary in stamps:
		mark.least = .21
		if not pose.shut:
			var side:int = mark.dots[1][0]
			mark.dots[4][2] = 16
			mark.dots.append([side*2,-1,1])
	part()
	var smile := joint("smile",Vector3(0,.079,.151),h)
	var mouth := [[-1,0,10],[0,0,10],[1,-1,10]]
	if move_name=="burst":
		mouth = [[-1,0,14],[0,0,14],[1,0,14],[0,1,16],[1,-1,10]]
	stamps.append({"node":smile,"least":.52,"deep":.08,"dots":mouth})
	put(ball(Vector3(.218,.207,.206)),"pink",h,Vector3(0,.24,-.052))

	for i in 4:
		var x := (i-1.5)*.084
		var u := .171-absf(x)*.45
		put(rope([Vector3(x*.56,.399,.038),Vector3(x,.307,u),Vector3(x-.022,.229,u+.029),Vector3(x-.071,.191+.025*absf(i-2),u+.025)],[.061,.074,.053,.006],.57),"pink",h)
	for s:int in [-1,1]:
		for i in 3:
			var a := .34+i*.714
			var v := Vector3(sin(a)*s,0,-cos(a))
			var axis := v.cross(Vector3.UP)
			var p := v*.208+Vector3(0,.117,-.023)
			put(rope([v*.099+Vector3(0,.361,-.047),v*.174+Vector3(0,.249,-.029),p,v*.183+Vector3(0,.032,0)],[.105,.106,.103,.081],.76,axis),"pink",h)
			put(rope([p,v*.196+Vector3(0,.043,.024),v*.249+Vector3(0,-.027,.019),v*.216+Vector3(0,-.089,.069),v*.143+Vector3(0,-.084,.147)],[.087,.096,.083,.052,.005],.76,axis),"rose",h)

		var knot := Vector3(.214*s,.273,.113)
		part()
		for direction:int in [-1,1]:
			put(rope([knot,knot+Vector3(.086*s,.049*direction,-.015)],[.019,.053],.65,Vector3.UP),"black",h)
		put(rope([knot,knot+Vector3(.046*s,-.108,-.004),knot+Vector3(.084*s,-.209,-.015)],[.029,.027,.019],.69,Vector3.RIGHT),"black",h)
	var pin := joint("pin",Vector3(.14,.265,.175),h)
	pin.rotation_degrees.y = 34
	stamps.append({"node":pin,"least":.26,"deep":.128,"dots":[[-1,-1,6],[1,-1,6],[0,0,7],[-1,1,6],[1,1,6]]})
	part()
	put(rope([Vector3(0,.102,.148),Vector3(-.041,.136,.146),Vector3(-.067,.089,.14),Vector3(0,.04,.153),Vector3(.067,.089,.14),Vector3(.041,.136,.146),Vector3(0,.102,.148)],[.018,.018,.018,.018,.018,.018,.018]),"silver",b)
	var lamp := joint("lantern",Vector3(.19,.066,.143),b)
	put(loft([[Vector3(0,.012,0),Vector2.ONE*.036],[Vector3(0,-.042,0),Vector2.ONE*.091],[Vector3(0,-.176,0),Vector2.ONE*.077],[Vector3(0,-.213,0),Vector2.ONE*.023]]),"black",lamp)
	put(ball(Vector3(.085,.084,.085)),"ruby",lamp,Vector3(0,-.106,.018))
	put(ball(Vector3(.05,.059,.05)),"fire",lamp,Vector3(0,-.101,.078))

	_veil()
	if variant:
		_axe()

func _axe() -> void:
	part()
	var hand:Node3D = joints.hand_r
	var axe := joint("axe",Vector3(0,-.021,0),hand)
	var turn:Vector3 = pose.get("axe",Vector3(-32,18,-24))
	axe.basis = _world(hand).basis.orthonormalized().inverse()*Basis.from_euler(turn*PI/180)
	put(loft([[Vector3.UP*.12,Vector2.ONE*.037],[Vector3.DOWN*.553,Vector2.ONE*.041]]),"boot",axe)
	for y in [.096,-.278,-.525]:
		put(ball(Vector3(.054,.046,.054)),"silver",axe,Vector3(0,y,0))
	var head := joint("blade",Vector3.ZERO,axe)
	if move_name in ["smash","slash_a","slash_b"]:
		head.rotation_degrees.y = 53
	var blade := [Vector2(.092,-.316),Vector2(.076,-.507),Vector2(-.126,-.547),Vector2(-.258,-.592),Vector2(-.312,-.418),Vector2(-.274,-.245),Vector2(-.13,-.317)]
	put(plate(blade,.077,.047,.027),"silver",head)
	for z in [-.043,.043]:
		put(plate([Vector2(-.26,-.587),Vector2(-.315,-.418),Vector2(-.277,-.251),Vector2(-.212,-.299),Vector2(-.25,-.417),Vector2(-.205,-.565)],.016),"ruby",head,Vector3(0,0,z))
	put(ball(Vector3(.048,.052,.074)),"ruby",axe,Vector3(0,-.419,0))

func _veil() -> void:
	var hair:Node3D = joints.hair
	if move_name=="down":
		hair.rotation_degrees.x = -phase*23.0
	if move_name=="smash":
		hair.rotation_degrees = Vector3(42*pose.flare,-52,16)
	for s:int in [-1,1]:
		part()
		var panel := joint("veil"+str(s),Vector3(s*.092,.093,-.051),hair)
		panel.rotation_degrees = Vector3(20+sin(pose.wave+s*.62)*7,-8*s,s*(5+cos(pose.wave)*3+pose.flare*9))
		var shape := [Vector2(-.099*s,.024),Vector2(.098*s,.026),Vector2(.169*s,-.383),Vector2(.253*s,-.726),Vector2(.37*s,-.896),Vector2(.265*s,-.929),Vector2(.197*s,-.913),Vector2(.092*s,-1.018),Vector2(-.003*s,-.671)]
		put(plate(shape,.035,.071,.032),"veil",panel)
		put(rope([Vector3(.083*s,.004,0),Vector3(.162*s,-.383,0),Vector3(.251*s,-.726,0),Vector3(.36*s,-.888,0)],[.026,.032,.028,.012]),"trim",panel)

func _skirt(hip:Node3D) -> void:
	part()
	var skirt := joint("dress",Vector3(0,.097,0),hip)
	var top := Vector2(.149,.122)
	var hem := Vector2(.372,.322)+Vector2(.161,.185)*float(pose.flare)
	var length := .519-.084*float(pose.flare)
	if move_name=="down":
		length -= phase*.048
	put(gore(Vector2(0,360),Vector2(0,360),top,hem,length),"cloth",skirt)
	put(gore(Vector2(0,360),Vector2(0,360),top,hem,length,Vector2(.917,.993),.006),"trim",skirt)

