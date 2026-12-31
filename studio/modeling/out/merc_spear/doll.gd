extends FineFoe
## 무툴루스 고용 용병 · 창잡이
func room() -> Vector2:
	return Vector2(3.58,4.13)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 f8e7bd c19968 785142 78849b 48536c 272d43 161b2b fff0da edbda0 9f6158 fff0a6 d59e52 855435 aec66c 637f39 334b36 fffff2 fffdea fff5d7 dfcda6 ffde9c cf9457 865234".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"hide":[22,23,24],"shell":[2,3,4],"edge":[2,2,3],"steel":[22,5,6],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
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
	base.scale = Vector3.ONE*1.245
	var w := .965*1.0
	var hips := joint("hips",Vector3(0,.809+bob-.125*wind-.119*hit,.176*hit),base)
	var body := joint("body",Vector3.ZERO,hips)
	body.rotation_degrees = Vector3(5+9*walk-12*wind+16*hit,6*step,2*step)
	for s:int in [-1,1]:
		var hip := hips.position+Vector3(.109*w*s,0,0)
		var foot := Vector3((.148*w+.081*wind)*s,.068+walk*.143*maxf(0,wave*s),s*(.249*step+.183*wind-.285*hit))
		var knee := hip.lerp(foot,.513)+Vector3(.027*s,.038,.081+.082*walk+.09*wind)
		part()
		rod(base,"skin",hip,knee,.107*w,.079*w)
		rod(base,"iron",knee,foot,.089*w,.059*w)
		orb(base,"joint",foot+Vector3(0,0,.032),Vector3(.083*w,.074,.142*w))
		rod(base,"shell",knee.lerp(foot,.114),knee.lerp(foot,.261),.093*w)
	part()
	put(loft([[Vector3(0,-.102,0),Vector2(.206,.159)*w],[Vector3(0,.121,0),Vector2(.164,.122)*w],[Vector3(0,.426,0),Vector2(.231,.149)*w],[Vector3(0,.518,0),Vector2(.141,.115)*w]]),"shell",body)
	rod(body,"joint",Vector3(0,.042,0),Vector3(0,.116,0),.193*w)
	rod(body,"skin",Vector3(0,.472,0),Vector3(0,.634,0),.091)
	var head := joint("head",Vector3(0,.73,.032),body)
	head.rotation_degrees.x = -7+6*wind-15*hit
	orb(head,"skin",Vector3.ZERO,Vector3(.177,.209,.174))
	orb(head,"joint",Vector3(0,.058,-.069),Vector3(.211,.193,.199))
	orb(head,"black",Vector3(0,.211,-.123),Vector3(.104,.11,.099))
	rod(head,"gold",Vector3(0,.207,-.138),Vector3(0,.249,-.138),.107)
	gaze(head,.071,.009,.181,8)
	put(loft([[Vector3(0,-.316,-.08),Vector2(.347,.308)*w],[Vector3(0,.085,0),Vector2(.203,.169)*w]],23,337,16),"red",body)
	trail(body,"red",[Vector3(0,.077,.191*w),Vector3(0,-.277,.261*w),Vector3(0,-.533,.216*w)],[.108*w,.115*w,.016],.27)
	block(body,"gold",Vector3(0,.083,.216*w),Vector3(.069,.062,.032))
	for s:int in [-1,1]:
		part()
		var shoulder := Vector3(.234*w*s,.416,0)
		var hand := Vector3(.376*w*s,.014,.135+step*s*.135)
		if s<0:
			hand = Vector3(-.523*w,.256,.239).lerp(Vector3(-.537,.546,-.22),wind).lerp(Vector3(-.246,.568,.644),hit)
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
			weapon.rotation_degrees = Vector3(-4+65*wind+75*hit,-35*wind-13*hit,1)
			rod(weapon,"joint",Vector3(0,-.925,0),Vector3(0,.832,0),.033)
			rod(weapon,"gold",Vector3(0,-.966,0),Vector3(0,-.847,0),.044)
			rod(weapon,"red",Vector3(0,.169,0),Vector3(0,.511,0),.044)
			rod(weapon,"gold",Vector3(0,.537,0),Vector3(0,.717,0),.052)
			rod(weapon,"accent",Vector3(0,.677,0),Vector3(0,.973,0),.097,.003,5)
			trail(weapon,"red",[Vector3(0,.575,0),Vector3(-.102,.468,-.043),Vector3(-.143,.223,-.128)],[.044,.042,.005])

		orb(body,"gold",shoulder,Vector3(.128,.098,.139))
		if s>0:
			var shield := joint("shield",hand+Vector3(0,.079,.101),body)
			shield.rotation_degrees.y = 14+34*wind
			rod(shield,"gold",Vector3(0,0,-.066),Vector3(0,0,.035),.329)
			rod(shield,"iron",Vector3(0,0,.031),Vector3(0,0,.056),.285)
			ring(shield,Vector3(0,0,.063),.202,.019,"gold")
			orb(shield,"gold",Vector3(0,0,.067),Vector3(.093,.093,.058))
			for i in 3:
				var a := TAU*i/3
				rod(shield,"gold",Vector3(.076*cos(a),.076*sin(a),.079),Vector3(.198*cos(a+.77),.198*sin(a+.77),.074),.032,.014,6)
			# 기존 방패 위에 제국 문장판을 얹는다
			rod(shield,"joint",Vector3(0,0,.054),Vector3(0,0,.13),.27)
			ring(shield,Vector3(0,0,.137),.167,.048)
	trail(head,"joint",[Vector3(0,.196,-.119),Vector3(0,.195,-.354),Vector3(.131*wave,-.004,-.506),Vector3(.097,-.416,-.563)],[.073,.113,.093,.005])
	for s:int in [-1,1]:
		trail(head,"joint",[Vector3(.056*s,.183,.037),Vector3(.141*s,.078,.128),Vector3(.171*s,-.119,.122)],[.068,.039,.004])
		link(body,"gold",Vector3(.089*s,.057,.162),Vector3(.177*s,-.284,.171),.021,.028)
		rod(body,"red",Vector3(.153*s,.137,-.108),Vector3(.231*s,-.421,-.269),.071,.005,6)
	# 겹쳐서 어깨를 덮는 잎
	for s:int in [-1,1]:
		trail(body,"red",[Vector3(.086*s,.496,-.027),Vector3(.227*s,.474,.028),Vector3(.397*s,.316,.049)],[.059,.177,.006],.36,Vector3.BACK)
		trail(body,"red",[Vector3(.086*s,.48,-.096),Vector3(.184*s,.309,-.195),Vector3(.335*s,.014,-.308)],[.067,.168,.006],.43)
	trail(body,"red",[Vector3(0,.445,-.15),Vector3(0,.216,-.236),Vector3(0,-.101,-.345)],[.085,.163,.006],.37)
	rod(body,"joint",Vector3(0,.379,.114),Vector3(0,.379,.158),.083)
	ring(body,Vector3(0,.379,.168),.058,.018)
