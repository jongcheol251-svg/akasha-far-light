extends FineFoe
## 아키츠 콜로니 · 카타나조직원
func room() -> Vector2:
	return Vector2(2.49,3.23)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fffff9 dbe6ef 94a1bf 78849b 48536c 272d43 161b2b fff0da edbda0 9f6158 fff0a6 d59e52 855435 ff564f b3253e 641f3b fffff2 edfafc a4b5ca 647695 ffb361 ff7937 fff985".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"shell":[2,3,4],"edge":[2,2,3],"steel":[22,5,6],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
		"ivory":[9,10,11],"stripe":[9,9,10],"gold":[12,13,14],"amber":[12,12,12],"red":[15,16,17],"ruby":[16,17,8],"flame":[12,22,23],"core":[18,18,18],
		"accent":[19,20,21],"ice":[15,16,17],"light":[19,19,20],"glint":[19,19,19],"shine":[24,24,12],"skin":[9,10,11],"scarlet":[15,15,16],"slate":[22,23,6]}
	deeper = {2:4,3:4,4:7,5:7,6:8,7:8,8:1,9:11,10:11,11:7,12:14,13:14,14:8,15:17,16:17,19:21,20:21,21:8,22:6,23:6}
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
	base.scale = Vector3.ONE*1.03
	var w := .95*1.0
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
		rod(base,"iron",knee.lerp(foot,.114),knee.lerp(foot,.261),.093*w)
	part()
	put(loft([[Vector3(0,-.102,0),Vector2(.206,.159)*w],[Vector3(0,.121,0),Vector2(.164,.122)*w],[Vector3(0,.426,0),Vector2(.231,.149)*w],[Vector3(0,.518,0),Vector2(.141,.115)*w]]),"shell",body)
	rod(body,"joint",Vector3(0,.042,0),Vector3(0,.116,0),.193*w)
	rod(body,"skin",Vector3(0,.472,0),Vector3(0,.634,0),.091)
	var head := joint("head",Vector3(0,.73,.032),body)
	head.rotation_degrees.x = -7+6*wind-15*hit
	orb(head,"skin",Vector3.ZERO,Vector3(.177,.209,.174))
	orb(head,"joint",Vector3(0,.066,-.057),Vector3(.201,.188,.194))
	orb(head,"red",Vector3(.071,.013,.129),Vector3(.112,.149,.071))
	rod(head,"red",Vector3(.125,.081,.137),Vector3(.174,.281,.117),.059,.004,7)
	rod(body,"red",Vector3(0,.471,.156),Vector3(0,.159,.142),.042,.023,6)
	for s:int in [-1,1]:
		part()
		var shoulder := Vector3(.213*w*s,.438,0)
		var hand := Vector3(.336*w*s,.006,.109+.173*step*s)
		if s<0:
			hand = Vector3(-.321,.061,.142).lerp(Vector3(-.454,.868,.157),wind).lerp(Vector3(-.169,.558,.677),hit)
		else:
			hand += Vector3(.188*wind,.273*wind+.199*hit,-.515*hit)
		var elbow := shoulder.lerp(hand,.499)+Vector3(.057*s,-.081,-.091)
		rod(body,"shell",shoulder,elbow,.097*w,.072*w)
		orb(body,"shell",shoulder,Vector3(.098,.094,.1)*w)
		rod(body,"shell",elbow,hand,.076*w,.064*w)
		orb(body,"joint",hand,Vector3(.072,.083,.077)*w)
		if s<0:
			var sword := joint("blade",hand,body)
			sword.rotation_degrees = Vector3(16-95*wind-29*hit,-22+63*hit,0)
			rod(sword,"joint",Vector3(0,0,-.19),Vector3(0,0,.177),.035)
			rod(sword,"gold",Vector3(0,0,.089),Vector3(0,0,.142),.089)
			trail(sword,"stripe",[Vector3(0,0,.136),Vector3(0,0,.662),Vector3(0,.046,1.11),Vector3(0,.103,1.344)],[.055,.05,.04,.002],.648,Vector3.UP)
	part()
	for s:int in [-1,1]:
		rod(head,"joint",Vector3(-.071,.161,.044),Vector3(-.226,.026,.119*s),.097,.004,6)
		link(body,"iron",Vector3(.151*s,.457,.09),Vector3(0,.149,.142),.023,.023)
	orb(head,"black",Vector3(.089,.037,.195),Vector3(.056,.03,.017))
	gaze(head,.076,.02,.184,8)
	orb(head,"amber",Vector3(.093,.037,.21),Vector3(.023,.014,.017))
	rod(hips,"black",Vector3(.204,.101,.126),Vector3(.316,-.189,-.778),.04,.032)
	rod(hips,"red",Vector3(.204,.101,.126),Vector3(.226,.037,-.071),.047)

