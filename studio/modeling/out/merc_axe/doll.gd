extends FineFoe
## 무툴루스 고용 용병 · 도끼잡이
func room() -> Vector2:
	return Vector2(3.86,4.95)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 be7952 79402e 44232b 78849b 49464c 272d43 161b2b fff0da edbda0 9f6158 fff0a6 d59e52 855435 aac78c 57745c 2d4541 fffff2 efe5c5 b6ad95 716867 ffe6ad e1ae68 986338".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"stone":[20,21,6],"hide":[22,23,24],"shell":[2,3,4],"edge":[2,2,3],"steel":[22,5,6],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
		"ivory":[9,10,11],"stripe":[9,9,10],"gold":[12,13,14],"amber":[12,12,12],"red":[15,16,17],"ruby":[16,17,8],"flame":[12,22,23],"core":[18,18,18],
		"accent":[19,20,21],"ice":[15,16,17],"light":[19,19,20],"glint":[19,19,19],"shine":[24,24,12],"skin":[9,10,11],"scarlet":[15,15,16],"slate":[22,23,6]}
	deeper = {2:4,3:4,4:7,5:7,6:8,7:8,8:1,9:11,10:11,11:7,12:14,13:14,14:8,15:17,16:17,19:21,20:21,21:8,22:24,23:24,24:8}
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
	var base := joint("root",Vector3.ZERO)
	base.scale = Vector3.ONE*1.386
	var w := 1.39*1.0
	var hips := joint("hips",Vector3(0,.809+bob-.125*wind-.119*hit,.176*hit),base)
	var body := joint("body",Vector3.ZERO,hips)
	body.rotation_degrees = Vector3(5+9*walk-12*wind+16*hit,6*step,2*step)
	for s:int in [-1,1]:
		var hip := hips.position+Vector3(.109*w*s,0,0)
		var foot := Vector3((.148*w+.081*wind)*s,.068+walk*.143*maxf(0,wave*s),s*(.249*step+.183*wind-.285*hit))
		var knee := hip.lerp(foot,.513)+Vector3(.027*s,.038,.081+.082*walk+.09*wind)
		part()
		rod(base,"joint",hip,knee,.107*w,.079*w)
		rod(base,"iron",knee,foot,.089*w,.059*w)
		orb(base,"joint",foot+Vector3(0,0,.032),Vector3(.083*w,.074,.142*w))
		rod(base,"shell",knee.lerp(foot,.114),knee.lerp(foot,.261),.093*w)
	part()
	put(loft([[Vector3(0,-.102,0),Vector2(.206,.159)*w],[Vector3(0,.121,0),Vector2(.164,.122)*w],[Vector3(0,.426,0),Vector2(.231,.149)*w],[Vector3(0,.518,0),Vector2(.141,.115)*w]]),"hide",body)
	rod(body,"joint",Vector3(0,.042,0),Vector3(0,.116,0),.193*w)
	rod(body,"skin",Vector3(0,.472,0),Vector3(0,.634,0),.091)
	var head := joint("head",Vector3(0,.73,.032),body)
	head.rotation_degrees.x = -7+6*wind-15*hit
	orb(head,"skin",Vector3.ZERO,Vector3(.177,.209,.174))
	orb(head,"joint",Vector3(0,.058,-.069),Vector3(.211,.193,.199))
	orb(head,"black",Vector3(0,.211,-.123),Vector3(.104,.11,.099))
	rod(head,"gold",Vector3(0,.207,-.138),Vector3(0,.249,-.138),.107)
	gaze(head,.067,.011,.176,8)
	put(loft([[Vector3(0,-.316,-.08),Vector2(.319,.244)*w],[Vector3(0,.085,0),Vector2(.203,.169)*w]],68,292,16),"joint",body)
	trail(body,"red",[Vector3(0,.077,.191*w),Vector3(0,-.277,.261*w),Vector3(0,-.533,.216*w)],[.108*w,.115*w,.016],.27)
	block(body,"gold",Vector3(0,.083,.216*w),Vector3(.069,.062,.032))
	for s:int in [-1,1]:
		part()
		var shoulder := Vector3(.234*w*s,.416,0)
		var hand := Vector3(.376*w*s,.014,.135+step*s*.135)
		if s<0:
			hand = Vector3(-.461*w,.256,.239).lerp(Vector3(-.583,.953,.093),wind).lerp(Vector3(-.246,.568,.644),hit)
		else:
			hand += Vector3(.153*wind,.214*wind+.094*hit,-.221*hit)
		var elbow := shoulder.lerp(hand,.482)+Vector3(.066*s,-.087,-.117)
		rod(body,"skin",shoulder,elbow,.103*w,.078*w)
		orb(body,"skin",shoulder,Vector3.ONE*.105*w)
		rod(body,"iron",elbow,hand,.092*w,.069*w)
		orb(body,"skin",hand,Vector3.ONE*.082*w)
		rod(body,"gold",elbow.lerp(hand,.754),elbow.lerp(hand,.893),.084*w)
		if s<0:
			part()
			var weapon := joint("weapon",hand,body)
			weapon.rotation_degrees = Vector3(-4-26*wind+101*hit,-13*hit,2+11*wind)
			weapon.rotate_object_local(Vector3.UP,deg_to_rad(56*hit+19*wind))
			rod(weapon,"joint",Vector3(0,-.919,0),Vector3(0,.832,0),.033)
			rod(weapon,"gold",Vector3(0,-.966,0),Vector3(0,-.847,0),.044)
			rod(weapon,"red",Vector3(0,.169,0),Vector3(0,.511,0),.044)
			block(weapon,"gold",Vector3(0,.709,0),Vector3(.062,.181,.074))
			for k:int in [-1,1]:
				var blade := joint("axe"+str(k),Vector3(0,.717,0),weapon)
				blade.rotation_degrees.y = 90-90*k
				put(plate([Vector2(0,.099),Vector2(.163,.149),Vector2(.257,.247),Vector2(.345,0),Vector2(.261,-.246),Vector2(.148,-.124),Vector2(0,-.101)],.085,.039,.022),"stone",blade)
				trail(blade,"accent",[Vector3(.254,.257,0),Vector3(.337,.139,0),Vector3(.368,0,0),Vector3(.337,-.131,0),Vector3(.254,-.258,0)],[.005,.049,.055,.049,.005],.739)

		orb(body,"shell",shoulder+Vector3(0,.086,0),Vector3(.208,.152,.219))
	put(loft([[Vector3(0,-.551,-.396-.164*walk),Vector2(.589,.316)],[Vector3(0,.226,-.118),Vector2(.473,.213)],[Vector3(0,.536,-.052),Vector2(.349,.239)]],75,285,16),"shell",body)
	orb(head,"joint",Vector3(0,-.133,.079),Vector3(.165,.116,.129))
	link(body,"joint",Vector3(.241,.466,.185),Vector3(-.176,.121,.204),.048,.026)
	for s:int in [-1,1]:
		for i in 4:
			var p := Vector3(.232*s,.42-.22*i,-.219-.06*i)
			rod(body,"shell",p,p+Vector3(.334*s,-.287,-.157),.166,.004,6)
		rod(body,"shell",Vector3(.229*s,.524,.052),Vector3(.553*s,.376,.126),.166,.009,7)
		rod(head,"joint",Vector3(.028*s,.056,.163),Vector3(.144*s,.108,.139),.031,.004,6)
	orb(body,"shell",Vector3(.431,.496,.131),Vector3(.136,.133,.143))
	orb(body,"hide",Vector3(.554,.449,.216),Vector3(.128,.079,.091))
	orb(body,"black",Vector3(.46,.523,.266),Vector3(.039,.023,.018))
	rod(body,"stripe",Vector3(.594,.433,.229),Vector3(.591,.355,.238),.027,.002,5)
	# 곰 가죽의 둥근 귀와 주둥이
	for s:int in [-1,1]:
		orb(body,"shell",Vector3(.424+.085*s,.604,.151),Vector3(.071,.082,.065))
	orb(body,"hide",Vector3(.528,.455,.228),Vector3(.117,.091,.088))
	orb(body,"black",Vector3(.602,.487,.278),Vector3(.062,.038,.043))
	# 제국의 고리 휘장
	part()
	rod(body,"joint",Vector3(.068,.334,.17),Vector3(.068,.334,.253),.123)
	ring(body,Vector3(.068,.334,.261),.091,.032)
	# 망토의 등판 표식
	var back := Vector3(0,.04,-.433-.04*walk)
	var normal := Vector3(0,.493+.21*walk,-1).normalized()
	rod(body,"joint",back-normal*.055,back+normal*.025,.18)
	var rim := []
	var widths := []
	for i in 17:
		var a := TAU*i/16
		rim.append(back+normal*.038+(Vector3.RIGHT*cos(a)+Vector3.RIGHT.cross(normal)*sin(a))*.126)
		widths.append(.034)
	trail(body,"gold",rim,widths,1.0,normal)
