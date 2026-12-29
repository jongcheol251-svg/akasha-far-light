extends TallHero
## 리샤 · 꽃잎 문장의 기사
func _palette() -> void:
	colors.resize(32)
	var ink := ["0d0b18","fff8f4","c8c3dc","8982a5","605276","403353","261d39",
		"ffe8d9","efaa9d","4b172f","ed244e","ff9a92","e8405a","ab244d","681b42",
		"ff2255","cf8360","92534b","592f40","ff7375","a498bb","fffefd"]
	for i in ink.size():
		colors[i+1] = Color.html(ink[i])
	tones = {"cloth":[5,6,7],"boot":[5,6,7],"trim":[2,2,3],"steel":[2,3,4],"black":[6,7,7],
		"skin":[8,8,9],"belt":[17,18,19],"hair":[13,13,14],"wave":[13,14,15],
		"inside":[14,15,15],"shine":[12,20,13],"red":[16,16,11],"white":[22,22,22]}
	deeper = {2:4,3:4,4:6,5:7,6:7,7:1,8:9,9:10,12:13,13:14,14:15,15:10,16:14,17:18,18:19,20:13}
	weights = {2:1.35,16:1.55,22:1.8,12:1.4}

func rest() -> Dictionary:
	return {"head":Vector3(-22,6,0),"shield":Vector3(0,23,0)}

# 타격 시 허리가 먼저 돌아가고 칼끝이 뒤따라 넘어간다.
func frame(action:String,n:int,count:int) -> Dictionary:
	var p := super(action,n,count)
	if action in ["slash_a","slash_b"] and n==1:
		var d := 1 if action=="slash_a" else -1
		p = _lunge(p,1.25*d)
		p.body = Vector3(15,28*d,-5*d)
		p.head = Vector3(-32,-25*d,0)
		p.arm_r = Vector3(-97,-44*d,-9)
		p.fore_r = -8
		p.wrist = Vector3(6,-7*d,-22*d)
		p.arm_l = Vector3(20,0,29)
		p.fore_l = -36
		p.shield = Vector3(0,57,8)
		p.flare = 15
		p.lift = -.07
	if action=="smash" and n==2:
		p.body = Vector3(29,29,-7)
		p.arm_r = Vector3(-107,-33,-8)
		p.wrist = Vector3(13,0,-13)
		p.head = Vector3(-43,-26,0)
	if action=="leap":
		p.arm_l = Vector3(-99-14*n,-16,8)
		p.fore_l = -18
		p.shield = Vector3(-8,6,0)
		p.arm_r = Vector3(23,0,-35)
		p.fore_r = -18
		p.wrist = Vector3(37,0,0)
	if action=="down" and n<2:
		# 무릎을 꿇을 때 날을 바닥과 나란하게 눕힌다.
		p.wrist = Vector3(-62 if n==0 else -52,0,-47)
	return p

func room() -> Vector2:
	return Vector2(1.97,2.94)

func _dress(variant: Variant) -> void:
	for side: String in ["r", "l"]:
		part()
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.088, 0.1)], [Vector3(0, -0.4, 0), Vector2(0.06, 0.07)]]), "cloth", joints["leg_" + side])
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.062, 0.07)], [Vector3(0, -0.12, -0.005), Vector2(0.066, 0.076)], [Vector3(0, -0.33, 0), Vector2(0.052, 0.058)]]), "boot", joints["shin_" + side])
		put(ball(Vector3(0.066, 0.05, 0.12)), "boot", joints["shin_" + side], Vector3(0, -0.36, 0.035))
		var shin: Node3D = joints['shin_'+side]
		put(loft([[Vector3(0,-.052,0),Vector2(.081,.088)],[Vector3(0,-.093,0),Vector2(.074,.084)]]),'steel',shin)
		put(loft([[Vector3(0,-.265,0),Vector2(.074,.077)],[Vector3(0,-.309,0),Vector2(.067,.069)]]),'steel',shin)
		put(rope([Vector3(0,-.302,.061),Vector3(0,-.333,.138)],[.022,.019]),'red',shin)
	part()
	put(loft([[Vector3(0, -0.06, 0), Vector2(0.148, 0.12)], [Vector3(0, 0.12, 0), Vector2(0.124, 0.1)], [Vector3(0, 0.34, 0), Vector2(0.168, 0.12)], [Vector3(0, 0.45, 0), Vector2(0.15, 0.1)], [Vector3(0, 0.52, 0), Vector2(0.055, 0.055)]]), "cloth", joints["body"])
	_uniform()
	_coat()
	put(loft([[Vector3(0, 0.057, 0), Vector2(0.166, 0.144)], [Vector3(0, -0.02, 0), Vector2(0.17, 0.146)]]), "belt", joints["body"])
	for side: String in ["r", "l"]:
		part()
		_pauldron(side)
		put(loft([[Vector3(0, 0.06, 0), Vector2(0.04, 0.04)], [Vector3(0, 0.0, 0), Vector2(0.074, 0.074)], [Vector3(0, -0.25, 0), Vector2(0.05, 0.054)]]), "cloth", joints["arm_" + side])
		put(loft([[Vector3(0, 0.03, 0), Vector2(0.052, 0.056)], [Vector3(0, -0.15, 0), Vector2(0.056, 0.058)]]), "cloth", joints["fore_" + side])
		put(loft([[Vector3(0, -0.14, 0), Vector2(0.06, 0.062)], [Vector3(0, -0.2, 0), Vector2(0.062, 0.064)]]), "trim", joints["fore_" + side])
		put(ball(Vector3(0.06, 0.068, 0.066)), "boot", joints["hand_" + side], Vector3(0, -0.03, 0), Vector3.ZERO, 0.4)
	part()
	put(ball(Vector3(0.18, 0.198, 0.182)), "skin", joints["head"], Vector3(0, 0.19, 0), Vector3.ZERO, 0.7)
	eyes(10,14,11,Vector3(.059,.142,.15))
	for mark:Dictionary in stamps:
		mark.least = .18
		mark.deep = .18
		if not pose.shut:
			mark.dots[4][2] = 20
			mark.dots[2][2] = 10
			var side:int = mark.dots[1][0]
			mark.dots.append([side*2,-1,10])
			mark.dots.append([side*2,0,2])
			mark.dots.append([0,2,20])

	part()
	_fringe()
	_mane()
	_sword()
	if variant:
		_buckler()

func _coat() -> void:
	part()
	var top := Vector2(.158,.135)
	var low := Vector2(.33,.277)
	for s:int in [-1,1]:
		for back in [true,false]:
			var panel:Node3D = joints[("skirt_b" if back else "skirt_f")+("r" if s<0 else "l")]
			var a := Vector2(75,183) if back else Vector2(12,103)
			var b := Vector2(77,178) if back else Vector2(27,107)
			put(gore(a*s,b*s,top,low,.51),"cloth",panel)
			put(gore(a*s,b*s,top,low,.51,Vector2(.91,1),.008),"trim",panel)

			if not back:
				put(gore(Vector2(10,24)*s,Vector2(25,33)*s,top,low,.51,Vector2(0,1),.009),"trim",panel)
			else:
				put(gore(Vector2(167,181)*s,Vector2(171,178)*s,top,low,.51,Vector2(.28,1),.009),"trim",panel)
			var angle := 126 if back else 53
			put(rope([cone(angle*s,.496,top,low,.51,.013),cone(angle*s,.728,top,low,.51,.013),cone(91*s,.865,top,low,.51,.013)],[.019,.023,.018]),"red",panel)

func _fringe() -> void:
	var h:Node3D = joints.head
	var cap := []
	for i in 13:
		var a := deg_to_rad(100*i/12.0)
		cap.append([Vector3(0,.218*cos(a),0),Vector2(.219,.214)*sin(a)])
	put(loft(cap),"hair",h,Vector3(0,.208,-.018),Vector3(-35,0,0))
	for s:int in [-1,1]:
		put(rope([Vector3(.054*s,.362,.074),Vector3(.125*s,.304,.129),Vector3(.18*s,.206,.094),Vector3(.198*s,.124,.046),Vector3(.166*s,.052,.093)],[.071,.068,.048,.035,.005],.67),"hair",h)
		put(rope([Vector3(.114*s,.298,.004),Vector3(.18*s,.2,.009),Vector3(.198*s,.023,.058),Vector3(.159*s,-.13,.14)],[.084,.067,.055,.005],.78),"wave",h)
	put(rope([Vector3(-.024,.385,.082),Vector3(-.031,.311,.172),Vector3(-.008,.223,.19),Vector3(.018,.162,.18)],[.064,.067,.043,.003],.55),"hair",h)

	# 초상화의 활 모양 잔머리와 정수리 윤기
	put(rope([Vector3(-.014,.397,0),Vector3(-.012,.486,.008),Vector3(.049,.531,0),Vector3(.16,.511,-.02),Vector3(.23,.45,-.05),Vector3(.241,.36,-.073)],[.021,.019,.019,.018,.016,.006],1,Vector3.BACK),"hair",h)
	put(rope([Vector3(-.162,.335,.132),Vector3(-.097,.319,.179),Vector3(-.006,.307,.207),Vector3(.094,.324,.18),Vector3(.154,.345,.129)],[.005,.019,.024,.02,.004],.75,Vector3.UP),"shine",h,Vector3.ZERO,Vector3.ZERO,.5)

# 뒷머리 다섯 덩어리가 하나의 축을 따라 휘고 끝만 벌어진다.
func _mane() -> void:
	var h:Node3D = joints.hair
	var sway := sin(float(pose.wave))*.035
	for k in range(-2,3):
		var u := k*.5
		var a := absf(u)
		var path := PackedVector3Array([
			Vector3(.121*u,.081,-.012+.06*a),
			Vector3(.162*u,-.085,-.09+.092*a),
			Vector3(.214*u,-.285,-.168+.128*a),
			Vector3(.208*u+.032+sway,-.465,-.201+.105*a),
			Vector3(.141*u+.017+sway,-.645+.036*a,-.16+.067*a),
			Vector3(.13*u-.045+sway,-.826+.127*a,-.235+.044*a),
			Vector3(.205*u+.033+sway,-.935+.145*a,-.258+.05*a)])
		put(rope(path,[.082,.113,.126,.126,.111,.069,.003],.88),"hair" if k==0 else "wave",h)

func _uniform() -> void:
	var b:Node3D = joints.body
	put(loft([[Vector3(0,.545,0),Vector2(.089,.086)],[Vector3(0,.46,0),Vector2(.102,.104)]]),"trim",b)
	put(rope([Vector3(-.14,.455,.062),Vector3(-.116,.353,.11),Vector3(0,.231,.138),Vector3(.126,.126,.061)],[.038,.04,.041,.037],.5,Vector3(.7,.7,0)),"belt",b,Vector3.ZERO,Vector3.ZERO,.32)
	put(plate([Vector2(0,.441),Vector2(.037,.35),Vector2(0,.265),Vector2(-.037,.35)],.023),"trim",b,Vector3(0,0,.137))
	put(line([Vector2(-.061,.35),Vector2(.061,.35)],.037),"white",b,Vector3(0,0,.153))
	put(plate([Vector2(-.046,.054),Vector2(.046,.054),Vector2(.046,-.018),Vector2(-.046,-.018)],.035,.018,.012),"steel",b,Vector3(0,0,.137))

func _pauldron(side:String) -> void:
	var s := -1 if side=="r" else 1
	var arm:Node3D = joints["arm_"+side]
	put(loft([[Vector3(0,.081,0),Vector2(.03,.032)],[Vector3(s*.019,.011,0),Vector2(.098,.105)],[Vector3(s*.032,-.075,0),Vector2(.117,.11)]],0,360,6),"cloth",arm)
	put(loft([[Vector3(s*.032,-.075,0),Vector2(.118,.11)],[Vector3(s*.029,-.109,0),Vector2(.107,.1)]],0,360,6),"steel",arm)
	put(rope([Vector3(s*.066,.014,.087),Vector3(s*.061,-.051,.104),Vector3(s*.131,-.053,.041)],[.016,.022,.018]),"red",arm)

func _sword() -> void:
	part()
	var h:Node3D = joints.hand_r
	# 4개의 면을 가진 날, 앞뒤로 이어지는 붉은 홈
	put(rope([Vector3(0,.154,0),Vector3(0,-.137,0)],[.028,.03]),"black",h)
	put(ball(Vector3(.047,.052,.047)),"steel",h,Vector3(0,.136,0))
	put(plate([Vector2(-.158,-.173),Vector2(-.124,-.093),Vector2(0,-.074),Vector2(.124,-.093),Vector2(.158,-.173),Vector2(0,-.13)],.068,.022,.014),"steel",h)
	put(loft([[Vector3(0,-.105,0),Vector2(.061,.038)],[Vector3(0,-.241,0),Vector2(.067,.037)],[Vector3(0,-.931,0),Vector2(.045,.031)],[Vector3(0,-1.073,0),Vector2(.001,.001)]],0,360,4),"steel",h,Vector3.ZERO,Vector3.ZERO,.36)
	for s in [-1,1]:
		put(plate([Vector2(0,-.09),Vector2(.022,-.18),Vector2(.013,-.69),Vector2(0,-.87),Vector2(-.013,-.69),Vector2(-.022,-.18)],.012),"red",h,Vector3(0,0,.04*s))

func _buckler() -> void:
	part()
	var h:Node3D = joints.shield
	var shape := PackedVector2Array([Vector2(0,.317),Vector2(.246,.153),Vector2(.194,-.171),Vector2(0,-.315),Vector2(-.194,-.171),Vector2(-.246,.153)])
	put(plate(shape,.068,.026,.021),"steel",h,Vector3(0,0,.044))
	put(plate(_shrink(shape,.06),.026,.016,.007),"black",h,Vector3(0,0,.1))
	for s in [-1,1]:
		put(line([Vector2(.12*s,.154),Vector2(.105*s,-.112)],.036),"red",h,Vector3(0,0,.123))
	put(line([Vector2(0,.235),Vector2(0,.079)],.036),"red",h,Vector3(0,0,.124))
	for i in 4:
		var petal := PackedVector2Array()
		for p in [Vector2(0,.019),Vector2(-.038,.08),Vector2(0,.145),Vector2(.038,.08)]:
			petal.append(p.rotated(i*PI/2))
		put(plate(petal,.014),"white",h,Vector3(0,-.042,.135))
	put(ball(Vector3(.025,.025,.018)),"red",h,Vector3(0,-.042,.149))
	put(rope([Vector3(-.084,-.122,.002),Vector3(0,-.075,.032)],[.041,.046]),"boot",h)

