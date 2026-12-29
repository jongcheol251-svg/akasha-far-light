extends TallHero
## 시리우스 · 금빛 정권
func _palette() -> void:
	colors.resize(32)
	var inks := "0d0b18 fffaff ccd6ed 8a94bb 62677f 42445d 25233a ffe8d9 f2b294 56273a fff5ac ffd04c a75e19 d79527 925137 532f2b fffaff c8d4ee 828cb2 ffdf43 ff8b1a cb491c ffab1d ffffe0".split(" ")
	for i in inks.size():
		colors[i+1] = Color.html(inks[i])
	tones = {"light_gold":[11,12,14],"hair":[2,3,4],"light":[2,2,3],"cloth":[5,6,7],"dark":[6,7,7],
		"skin":[8,8,9],"second":[11,14,13],"hide":[14,15,16],"white":[17,17,18],
		"metal":[17,18,19],"accent":[20,21,22],"bright":[20,20,21],"gem":[24,24,24],"ink":[7,1,1]}
	deeper = {2:4,3:4,4:7,5:7,6:7,7:1,8:9,9:10,11:13,12:13,13:16,14:16,15:16,16:1,17:19,18:19,19:7,20:22,21:22,22:7}
	weights = {17:1.35,20:1.6,21:1.6,24:1.5}

# 단면의 높이와 두 반지름
func tube(j:Node3D,t:String,rows:Array,at:=Vector3.ZERO,arc:=Vector2(0,360),bias:=0.0) -> void:
	var rings := []
	for r:Array in rows:
		rings.append([Vector3(0,r[0],0),Vector2(r[1],r[2])])
	put(loft(rings,arc.x,arc.y,16),t,j,at,Vector3.ZERO,bias)

func orb(j:Node3D,t:String,p:Vector3,r:Vector3,bias:=0.0) -> void:
	put(ball(r),t,j,p,Vector3.ZERO,bias)

func box(j:Node3D,t:String,p:Vector3,r:Vector3,rot:=Vector3.ZERO) -> void:
	put(plate([Vector2(-r.x,r.y),Vector2(r.x,r.y),Vector2(r.x,-r.y),Vector2(-r.x,-r.y)],2*r.z,.009,.005),t,j,p,rot)

func rest() -> Dictionary:
	return {"body":Vector3(1,-5,0),"head":Vector3(-23,5,0),"arm_r":Vector3(-18,4,-24),"fore_r":-95,"wrist":Vector3.ZERO,
		"arm_l":Vector3(-22,-5,24),"fore_l":-95}

func frame(action:String,n:int,count:int) -> Dictionary:
	if action=="idle":
		return {"lift":.012*sin(TAU*n/count)-.012}
	var p := super(action,n,count)
	match action:
		"slash_a","slash_b","smash":
			var heavy := action=="smash"
			var d := -1 if action=="slash_b" else 1
			var hit := 2 if heavy else 1
			var lead := "r" if d>0 else "l"
			var off := "l" if d>0 else "r"
			var t := n-hit
			var power := 1.43 if heavy else 1.14
			var twist := (44 if heavy else 31)*d
			p = _lunge({},d*[-.31,-.68,power,.94,.42][t+2])
			p.body = Vector3([8,15,24 if heavy else 11,14,4][t+2],twist*[-.57,-1.15,1,.71,.28][t+2],0)
			p.head = Vector3(-21-p.body.x,-p.body.y,0)
			p["arm_"+lead] = Vector3([6,33,-90,-65,-24][t+2],0,-d*22)
			p["fore_"+lead] = [-91,-114,0,-39,-82][t+2]
			p["arm_"+off] = Vector3([-24,-46,37,23,-16][t+2],0,d*25)
			p["fore_"+off] = [-95,-74,-109,-103,-98][t+2]
			if t==-1 and heavy:
				p.lift = -.146
			if t==0:
				p.straight = lead
				p.flare = 21 if heavy else 11
				p.wind = Vector3(0,.45,-1)
		"guard":
			p = _lunge({"body":Vector3(8,0,0),"head":Vector3(-20,0,0),
				"arm_r":Vector3([-49,-93,-84][n],[18,23,-41][n],-6),"fore_r":[-79,-47,-21][n],
				"arm_l":Vector3([-54,-66,-84][n],[-19,-22,41][n],6),"fore_l":[-76,-66,-21][n]},[.5,.87,1.04][n])
		"leap":
			p = {"body":Vector3(35,0,0),"head":Vector3(-51,0,0),"lift":.077,"leg_l":Vector3(-39,0,4),"shin_l":71,"leg_r":Vector3(51,0,-8),"shin_r":31,
				"arm_r":Vector3(-116,0,[-36,-12][n]),"arm_l":Vector3(-116,0,[36,12][n]),"fore_r":-11,"fore_l":-11,"open_l":true,"open_r":true,"wind":Vector3(0,.5,-1.4),"flare":18}
		"burst":
			p = {"arm_r":Vector3([-24,-94,-146,-182][n],[12,-23,0,0][n],[-15,-11,-39,-26][n]),"fore_r":[-85,-12,-14,-6][n],"open_r":n in [1,2],
				"arm_l":Vector3(8,0,37),"fore_l":-45,"body":Vector3([15,6,-6,-7][n],[-24,19,0,0][n],0),"lift":[-.08,-.02,.037,.01][n],"wind":Vector3(0,.35*n,-.28*n),"flare":10*n}
		"run":
			var beat := cos(n*TAU/count)
			p.merge({"arm_r":Vector3(-12-44*beat,0,-23),"arm_l":Vector3(-12+44*beat,0,23),
				"fore_r":-69+9*beat,"fore_l":-69-9*beat,"wrist":Vector3.ZERO},true)
		"dash","down","hurt","throw":
			p.wrist = Vector3.ZERO
			p.fore_r = -28
			p.fore_l = -37
	return p


func _dress(_variant:Variant) -> void:
	# 뼈대 전체를 발바닥 기준으로 맞춘다.
	joints.hip.scale = Vector3.ONE*0.915
	joints.hip.position *= 0.925
	# 맞는 순간 팔의 -Y를 월드 +Z로 보낸다. 허리 회전을 상쇄한다.
	if pose.get("straight","") in ["r","l"]:
		var upper:Node3D = joints["arm_"+pose.straight]
		upper.basis = _world(joints.body).basis.orthonormalized().inverse()*Basis(Vector3.RIGHT,-PI/2)
	var body:Node3D = joints.body
	part()
	tube(body,"cloth",[[-.067,.176,.14],[.13,.149,.125],[.39,.193,.15],[.46,.185,.119],[.54,.083,.08]])
	tube(body,"skin",[[.435,.074,.075],[.61,.066,.065]])
	for s:int in [-1,1]:
		var side := "r" if s<0 else "l"
		var leg:Node3D = joints["leg_"+side]
		var shin:Node3D = joints["shin_"+side]
		var arm:Node3D = joints["arm_"+side]
		var fore:Node3D = joints["fore_"+side]
		var hand:Node3D = joints["hand_"+side]
		part()
		tube(leg,"dark",[[.035,.1,.102],[-.23,.097,.098],[-.423,.078,.082]])
		tube(shin,"dark",[[.032,.078,.084],[-.12,.075,.079],[-.347,.054,.064]])
		orb(shin,"cloth",Vector3(0,-.352,.04),Vector3(.081,.058,.138))
		part()
		tube(arm,"cloth",[[.059,.049,.05],[0,.087,.093],[-.278,.064,.068]])
		tube(fore,"cloth",[[.035,.068,.068],[-.258,.052,.054]])
		tube(arm,"white",[[-.063,.097,.097],[-.145,.093,.094]])
		tube(arm,"accent",[[-.016,.096,.094],[-.053,.097,.096]])
		tube(shin,"metal",[[-.167,.078,.081],[-.207,.078,.081]])
		tube(shin,"accent",[[-.271,.067,.075],[-.313,.074,.076]])
		_fist(hand,fore,s,side)
		orb(hand,"dark",Vector3(0,-.029,0),Vector3(.066,.078,.061),.4)
	_skirt()
	part()
	orb(joints.head,"skin",Vector3(0,.194,0),Vector3(.184,.196,.183),.73)
	_face(joints.head)

func _skirt() -> void:
	part()
	var top := Vector2(.17,.144)
	var low := Vector2(.296,.245)
	for s:int in [-1,1]:
		for back in [true,false]:
			var j:Node3D = joints[("skirt_b" if back else "skirt_f")+("r" if s<0 else "l")]
			var a := Vector2(74,184) if back else Vector2(18,109)
			var b := Vector2(77,183) if back else Vector2(26,107)
			put(gore(a*s,b*s,top,low,.457),"cloth",j)

			put(gore(a*s,b*s,top,low,.457,Vector2(.908,1),.008),"metal",j)
			if not back:
				put(gore(Vector2(34,44)*s,Vector2(38,101)*s,top,low,.457,Vector2(.603,.84),.013),"white",j)
				put(rope([cone(33*s,.305,top,low,.457,.015),cone(60*s,.457,top,low,.457,.015),cone(91*s,.57,top,low,.457,.015)],[.02,.023,.019]),"accent",j)
			else:
				put(gore(Vector2(172,181)*s,Vector2(175,181)*s,top,low,.457,Vector2(0,.42),.009),"accent",j)

func _face(h:Node3D) -> void:
	eyes(10,13,23,Vector3(.061,.148,.155))
	for m:Dictionary in stamps:
		m.least = .21
		m.deep = .16
		var s:int = m.dots[1][0]
		if not pose.shut:
			m.dots.append([s,-3,5])
			m.dots.append([0,-3,5])
	part()
	var cap := []
	for k in 12:
		var a := deg_to_rad(k*8.9)
		cap.append([Vector3(0,.222*cos(a),0),Vector2(.221,.214)*sin(a)])
	put(loft(cap),"hair",h,Vector3(0,.21,-.02),Vector3(-36,0,0))
	for s in [-1,1]:
		put(rope([Vector3(.07*s,.352,.08),Vector3(.146*s,.292,.125),Vector3(.18*s,.171,.089),Vector3(.151*s,.077,.117)],[.066,.066,.042,.004],.68),"light",h)
	put(rope([Vector3(-.035,.384,.092),Vector3(-.068,.31,.158),Vector3(-.045,.232,.19),Vector3(.035,.151,.181)],[.065,.058,.039,.003],.66),"light",h)
	for s in [-1,1]:
		orb(h,"hair",Vector3(.135*s,.2,-.057),Vector3(.103,.145,.146))
		put(rope([Vector3(.178*s,.21,.03),Vector3(.18*s,.102,.044),Vector3(.14*s,.007,.073)],[.062,.057,.01]),"bright",h)
	var curl := PackedVector3Array()
	var widths := PackedFloat32Array()
	for k in 13:
		var a := PI*k/12
		curl.append(Vector3(.022-.101*cos(a),.404+.14*sin(a),.035*cos(a)))
		widths.append(.019)
	put(rope(curl,widths,1,Vector3.BACK),"light",h)

	for s in [-1,1]:
		put(rope([Vector3(.131*s,.176,-.111),Vector3(.164*s,.096,-.133),Vector3(.115*s,.001,-.108)],[.063,.065,.013]),"bright",h)
		put(rope([Vector3(.169*s,.29,-.014),Vector3(.22*s,.186,-.037),Vector3(.268*s,.122,-.065),Vector3(.254*s,.067,-.08)],[.071,.052,.032,.003]),"hair",h)
	for s in [-1,0,1]:
		put(rope([Vector3(.096*s,.24,-.137),Vector3(.105*s,.154,-.183),Vector3(.073*s,.029,-.143)],[.084,.089,.006]),"hair",h)
	var b:Node3D = joints.body
	tube(b,"dark",[[.573,.182,.159],[.447,.168,.15]])
	tube(b,"cloth",[[.58,.186,.161],[.536,.182,.159]])
	tube(b,"bright",[[.531,.184,.162],[.479,.18,.16]],Vector3.ZERO,Vector2(-6,11))
	tube(b,"metal",[[.425,.197,.157],[-.087,.179,.153]],Vector3.ZERO,Vector2(-25,25))
	put(rope([Vector3(-.084,.346,.139),Vector3(.079,.176,.15)],[.02,.022]),"accent",b)

	box(b,"bright",Vector3(.116,.504,.13),Vector3(.024,.024,.023))
	tube(b,"accent",[[.37,.198,.16],[0,.199,.159]],Vector3.ZERO,Vector2(172,188))
	tube(b,"cloth",[[.471,.21,.092],[.325,.184,.119],[.181,.018,.045]],Vector3(0,0,-.157),Vector2(0,360),.22)
	put(rope([Vector3(-.157,.434,-.21),Vector3(0,.385,-.259),Vector3(.157,.434,-.21)],[.018,.023,.018]),"accent",b)

func _fist(hand:Node3D,fore:Node3D,s:int,side:String) -> void:
	tube(fore,"dark",[[-.035,.082,.085],[-.254,.085,.086]])
	tube(fore,"second",[[-.04,.082,.084],[-.058,.139,.136],[-.108,.136,.133],[-.168,.098,.1]])
	tube(fore,"light_gold",[[-.06,.143,.141],[-.096,.142,.138]])
	tube(fore,"second",[[-.213,.112,.112],[-.251,.105,.106]])
	orb(fore,"light_gold",Vector3(.104*s,-.222,0),Vector3(.033,.052,.05))
	tube(hand,"second",[[.012,.103,.102],[-.094,.126,.13],[-.122,.096,.105]])
	tube(hand,"dark",[[-.108,.112,.12],[-.15,.107,.109]])
	var opened:bool = pose.get("open_"+side,false)
	for i in 4:
		var z := (i-1.5)*.053
		var tip := Vector3(.031*s,-.267,z*1.6) if opened else Vector3(-.074*s,-.143,z)
		put(rope([Vector3(.084*s,-.092,z),Vector3(.046*s,-.166,z),tip],[.036,.046,.029],1,Vector3.BACK),"second" if i%2 else "light_gold",hand)
	orb(hand,"light_gold",Vector3(-.094*s,-.086,.068),Vector3(.056,.078,.049))

