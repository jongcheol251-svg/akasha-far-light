extends FineFoe
## 아키츠 콜로니 · 오니 대두목 슈텐 · 만취의 귀신
func room() -> Vector2:
	return Vector2(4.51,5.14)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 ff7253 c43336 7a2136 78849b 48536c 272d43 161b2b fff0da e3be90 98604d fff0a6 e2a444 96512a ff564f b3253e 641f3b fffff2 e2e2ed b1a4bb 65516a fff985 3d172b a2b4cf".split(" ")
	for i in ink.size():
		colors[i+1] = Color.html(ink[i])
	tones = {"flame":[22,12,13],"ember":[15,15,16],"skin":[2,3,4],"brow":[3,4,23],"iron":[5,6,7],"dark":[6,7,8],"spot":[7,8,8],
		"ivory":[9,10,11],"gold":[12,13,14],"cord":[15,16,17],"hair":[18,19,20],
		"white":[18,18,19],"eye":[22,22,12],"mouth":[23,23,23],"steel":[24,5,6]}
	deeper = {2:4,3:4,4:23,5:7,6:8,7:8,8:1,9:11,10:11,11:23,12:14,13:14,14:23,15:17,16:17,18:20,19:21,20:21,24:6}
	weights = {22:2.0,12:1.4,18:1.35,9:1.35}

func mass(j:Node3D,t:String,p:Vector3,r:Vector3,rot:=Vector3.ZERO) -> void:
	var rings := []
	for k in 8:
		var a := PI*k/7.0-PI*.5
		rings.append([Vector3(0,r.y*sin(a),0),Vector2(r.x,r.z)*cos(a)])
	put(loft(rings,0,360,12),t,j,p,rot)

func arc(j:Node3D,t:String,p:Array,r:Array,axis:=Vector3.RIGHT,flat:=1.0) -> void:
	put(rope(p,r,flat,axis),t,j)

func _build(action:String,n:int) -> void:
	var breath := sin(turn) if action=="idle" else 0.0
	var run := 1.0 if action=="run" else 0.0
	var step := run*cos(turn)
	var wind:float = [.22,.63,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.78,.3][n] if action=="strike" else 0.0
	var hip := joint("hip",Vector3(.23*wind,1.21+.08*wind-.31*hit-.075*absf(step),.245*hit))
	var body := joint("body",Vector3.ZERO,hip)
	body.rotation_degrees = Vector3(3+9*run-16*wind+30*hit,-23*wind+23*hit+8*step,-7*wind+4*step)
	mass(body,"skin",Vector3(0,1.017,0),Vector3(1.043,.668,.636))
	mass(body,"skin",Vector3(0,.563+.06*breath,.138),Vector3(.907,.825,.851+.027*breath))
	for s:int in [-1,1]:
		mass(body,"skin",Vector3(s*.986,1.15,0),Vector3(.547,.514,.566))
		part()
		var thigh := hip.position+Vector3(.456*s,0,0)
		var up := wind if s<0 else 0.0
		var foot := Vector3(s*(.732+.144*hit),.148+.678*up+.325*run*maxf(0,s*sin(turn)),s*(.48*step-.541*hit)+.671*up)
		var knee := thigh.lerp(foot,.49)+Vector3(.123*s,.074+.122*up,.158+.475*up+.23*hit+.11*run)
		arc(self,"skin",[thigh,knee,foot],[.373,.31,.211])
		arc(self,"dark",[knee.lerp(foot,.244),foot],[.308,.254])
		mass(self,"skin",foot+Vector3(0,0,.116),Vector3(.308,.159,.421))
		mass(self,"gold",knee.lerp(foot,.315),Vector3(.318,.109,.319))
	part()
	var wrap := joint("wrap",Vector3(0,-.138,.045),hip)
	wrap.rotation_degrees = Vector3(4,0,-15)
	put(loft([[Vector3(0,-.43,.065),Vector2.ZERO],[Vector3(0,-.427,.065),Vector2(.948,.755)],[Vector3(0,-.281,.065),Vector2(1.032,.851)],[Vector3(0,.127,.065),Vector2(.937,.802)],[Vector3(0,.164,.065),Vector2.ZERO]],0,360,20),"gold",wrap)
	for i in 13:
		var a := TAU*i/13.0
		var h := -.153+.093*cos(i*2.84)
		mass(wrap,"spot",Vector3(.985*sin(a),h,.065+.821*cos(a)),Vector3(.161,.11+.03*sin(i),.052),Vector3(0,rad_to_deg(a),31*cos(i*3.14)))
	part()
	arc(body,"ivory",[Vector3(-1.17,1.149,-.372),Vector3(-.852,1.557,.033),Vector3(-.675,1.391,.485),Vector3(-.45,1.034,.792),Vector3(-.122,.73,.998),Vector3(.347,.417,.916),Vector3(.78,.142,.61),Vector3(.971,.085,.056)],[.146,.151,.158,.149,.148,.148,.157,.144],Vector3.BACK)
	arc(body,"ivory",[Vector3(-1.141,1.2,-.315),Vector3(-.632,1.083,-.545),Vector3(-.161,.784,-.663),Vector3(.353,.441,-.548),Vector3(.799,.183,-.37),Vector3(.971,.085,.056)],[.143,.149,.148,.148,.148,.143],Vector3.BACK)
	var head := joint("head",Vector3(0,1.817,.286),body)
	head.rotation_degrees = Vector3(-5+12*wind-17*hit,17*wind-19*hit,0)
	part()
	mass(head,"skin",Vector3.ZERO,Vector3(.588,.541,.473))
	mass(head,"skin",Vector3(0,-.211,.138),Vector3(.488,.351,.436))
	mass(head,"skin",Vector3(0,-.085,.5),Vector3(.162,.127,.16))
	var smile := [Vector3(-.409,-.122,.397),Vector3(-.263,-.223,.538),Vector3(0,-.278,.568),Vector3(.263,-.223,.538),Vector3(.409,-.122,.397)]
	arc(head,"mouth",smile,[.021,.111,.128,.111,.021],Vector3.UP,.59)
	arc(head,"ivory",[Vector3(-.319,-.172,.539),Vector3(-.18,-.223,.63),Vector3(0,-.234,.651),Vector3(.18,-.223,.63),Vector3(.319,-.172,.539)],[.014,.041,.039,.041,.014],Vector3.UP)
	for s:int in [-1,1]:
		arc(head,"skin",[Vector3(.42*s,-.066,.013),Vector3(.603*s,-.024,.012),Vector3(.806*s,.137,-.109)],[.126,.159,.009],Vector3.UP)
		mass(head,"mouth",Vector3(.231*s,.071,.414),Vector3(.186,.109,.069),Vector3(0,26*s,18*s))
		mass(head,"eye",Vector3(.233*s,.065,.463),Vector3(.115,.058,.052),Vector3(0,26*s,18*s))
		arc(head,"hair",[Vector3(.044*s,.105,.509),Vector3(.266*s,.228,.442),Vector3(.538*s,.262,.29)],[.041,.092,.011],Vector3.UP)
		arc(head,"white",[Vector3(.265*s,-.304,.512),Vector3(.307*s,-.197,.575),Vector3(.351*s,.004,.594)],[.095,.073,.007])
		arc(head,"ivory",[Vector3(.266*s,.312,.261),Vector3(.381*s,.644,.366),Vector3(.423*s,.984,.285)],[.148,.106,.008])
	part()
	mass(head,"hair",Vector3(0,.171,-.211),Vector3(.647,.55,.601))
	arc(head,"white",[Vector3(0,.395,.169),Vector3(0,.56,-.209),Vector3(0,.545,-.625),Vector3(0,.692,-1.42)],[.19,.281,.18,.008],Vector3.RIGHT,.81)
	for s:int in [-1,1]:
		arc(head,"hair",[Vector3(.287*s,.363,.09),Vector3(.48*s,.369,-.249),Vector3(.68*s,.41,-.582),Vector3(.964*s,.704+.099*breath,-1.35)],[.202,.266,.15,.011])
		arc(head,"hair",[Vector3(.38*s,.118,-.19),Vector3(.519*s,.01,-.552),Vector3(.721*s,-.124,-1.048),Vector3(1.006*s,.126+.18*breath,-1.636)],[.193,.284,.209,.014])
		arc(head,"hair",[Vector3(.277*s,.11,-.438),Vector3(.284*s,-.09,-.945),Vector3(.605*s,-.61+.16*breath,-1.62)],[.228,.274,.009])
		arc(head,"hair",[Vector3(.496*s,.217,.163),Vector3(.512*s,-.109,.265),Vector3(.435*s,-.423,.332)],[.11,.142,.012])
	# 술병이 깨진 자리에는 매듭만 남는다.
	part()
	var knot := joint("knot",Vector3(.916,-.033,.62),hip)
	knot.rotation_degrees.z = 9*breath+14*step-28*hit
	mass(knot,"cord",Vector3.ZERO,Vector3(.17,.138,.165))
	for s:int in [-1,1]:
		arc(knot,"cord",[Vector3.ZERO,Vector3(.146+.09*s,-.195,.17),Vector3(.205+.138*s,-.479,.194),Vector3(.268+.176*s,-.696-.101*s,.084)],[.067,.082,.067,.045])
	for u:Vector3 in [Vector3(-.61,1.292,.612),Vector3(-.378,.953,.867),Vector3(-.029,.663,.986),Vector3(.391,.39,.898),Vector3(.76,.171,.635),Vector3(-.36,.907,-.61),Vector3(.035,.65,-.616),Vector3(.46,.369,-.498)]:
		mass(body,"ivory",u,Vector3(.19,.155,.175),Vector3(0,0,37))
	for s:int in [-1,1]:
		part()
		var shoulder := body.transform*Vector3(s*1.039,1.115,0)
		var elbow := shoulder+Vector3(.405*s,-.592,-.035-.28*step*s)
		var hand := Vector3(-1.546,.554+.039*breath,.778+.29*step)
		if s<0:
			elbow = elbow.lerp(Vector3(-1.855,1.601,-.476),wind).lerp(Vector3(-1.127,.494,1.482),hit)
			hand = hand.lerp(Vector3(-1.583,2.252,-.357),wind).lerp(Vector3(-.578,.134,2.044),hit)
		else:
			hand = Vector3(1.444,.715+.19*breath,.674)
			elbow = elbow.lerp(Vector3(1.666,.975,.514),wind).lerp(Vector3(1.478,.796,-.492),hit)
			hand = hand.lerp(Vector3(1.232,1.287,1.187),wind).lerp(Vector3(1.853,.185,-.31),hit)
		arc(hip,"skin",[shoulder,elbow,hand],[.409,.336,.24],Vector3.BACK)
		mass(hip,"skin",elbow,Vector3.ONE*.341)
		var dir := (hand-elbow).normalized()
		var axis := Vector3.UP if absf(dir.y)<.88 else Vector3.RIGHT
		arc(hip,"iron",[elbow.lerp(hand,.16),elbow.lerp(hand,.76)],[.376,.295],axis)
		arc(hip,"gold",[elbow.lerp(hand,.706),elbow.lerp(hand,.822)],[.325,.314],axis)
		mass(hip,"skin",hand,Vector3(.32,.298,.318))
		mass(hip,"skin",hand+Vector3(-s*.196,.084,.112),Vector3(.153,.176,.17))
		if s<0:
			_club(hip.position+hand,wind,hit,n,step)

	# 어깨 뒤에서 말려 올라가는 김
	for s:int in [-1,1]:
		var w := sin(turn+s)*.097
		part()
		arc(body,"hair",[Vector3(s*1.106,1.389,-.089),Vector3(s*1.392,1.658,-.102),Vector3(s*(1.318+w),1.928,-.161),Vector3(s*1.505,2.146+w,-.221),Vector3(s*1.451,2.441+w,-.316)],[.042,.123,.102,.082,.007],Vector3.BACK,.62)

		var blaze := .052*cos(turn+s)
		arc(head,"ember",[Vector3(s*.311,-.172,.502),Vector3(s*.502,-.232,.553),Vector3(s*.735,-.115,.628),Vector3(s*.874,.169+blaze,.55)],[.061,.13,.087,.005],Vector3.UP)
		arc(head,"flame",[Vector3(s*.367,-.202,.551),Vector3(s*.545,-.194,.681),Vector3(s*.796,.055+blaze,.69)],[.045,.105,.009],Vector3.UP)

func _club(hand:Vector3,wind:float,hit:float,n:int,step:float) -> void:
	part()
	var club := joint("kanabo",hand)
	var pitch := 29.0+step*4
	var yaw := -11.0
	if wind>0:
		pitch = [-27,-89,-148][n]
		yaw = [-32,-25,26][n]
	if hit>0:
		pitch = [19.35,25,26][n]
		yaw = [-12,-18,-22][n]
	club.rotation_degrees = Vector3(90+pitch,yaw,0)
	var y := Vector3.UP
	arc(club,"dark",[-.32*y,.71*y],[.105,.129])
	mass(club,"gold",-.305*y,Vector3(.146,.073,.146))
	arc(club,"gold",[.356*y,.445*y],[.211,.205])
	put(loft([[.508*y,Vector2.ZERO],[.552*y,Vector2.ONE*.199],[.77*y,Vector2.ONE*.297],
		[1.898*y,Vector2.ONE*.36],[2.0*y,Vector2.ONE*.305],[2.0*y,Vector2.ZERO]],0,360,10),"dark",club)
	arc(club,"iron",[.67*y,.791*y],[.307,.337])
	arc(club,"iron",[1.81*y,1.918*y],[.384,.372])
	mass(club,"iron",2.0*y,Vector3(.155,.024,.155))
	for i in 3:
		for k in 6:
			var a := TAU*k/6.0
			var d := Vector3(sin(a),0,cos(a))
			var p := y*(.952+.36*i)+d*(.262+.025*i)
			arc(club,"steel",[p,p+.077*d,p+.188*d],[.103,.088,.012],Vector3.UP)
