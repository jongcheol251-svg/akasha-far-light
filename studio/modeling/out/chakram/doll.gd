extends FineFoe
## 아키츠 콜로니 · 고리칼무희
func room() -> Vector2:
	return Vector2(2.13,2.74)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 ffaaca db518b 833669 78849b 48536c 272d43 161b2b fff0da edbda0 9f6158 fff0a6 d59e52 855435 ff564f b3253e 641f3b fffff2 edfafc a4b5ca 647695 ffb361 ff7937 fff985".split(" ")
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
	base.scale = Vector3.ONE*.932
	var w := .89*1.0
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
	orb(head,"black",Vector3(0,.068,-.068),Vector3(.197,.19,.186))
	orb(head,"joint",Vector3(0,.233,-.121),Vector3(.113,.125,.109))
	rod(head,"gold",Vector3(0,.188,-.109),Vector3(0,.221,-.109),.128)
	gaze(head,.069,.004,.171,8)
	put(loft([[Vector3(0,-.369,-.081-.078*walk),Vector2(.354+.11*wind,.31)],[Vector3(0,.085,0),Vector2(.179,.155)]]),"shell",body)
	rod(body,"gold",Vector3(0,.086,0),Vector3(0,.159,0),.192)
	for s:int in [-1,1]:
		part()
		var shoulder := Vector3(.213*w*s,.438,0)
		var hand := Vector3(.336*w*s,.006,.109+.173*step*s)
		hand = Vector3(.382*s,.206,.126+.113*step*s).lerp(Vector3(.512*s,.772,.163),wind).lerp(Vector3(.531*s,.596,.657),hit)
		var elbow := shoulder.lerp(hand,.499)+Vector3(.057*s,-.081,-.091)
		rod(body,"skin",shoulder,elbow,.097*w,.072*w)
		orb(body,"skin",shoulder,Vector3(.098,.094,.1)*w)
		rod(body,"skin",elbow,hand,.076*w,.064*w)
		orb(body,"skin",hand,Vector3(.072,.083,.077)*w)
		var hoop := joint("ring"+str(s),hand,body)
		hoop.rotation_degrees = Vector3(-4-21*wind,s*(33-28*hit)+19*step,34*s*wind)
		ring(hoop,Vector3(.188*s,-.069+.146*wind,.018),.223,.035,"shine")
		trail(body,"shell",[shoulder,Vector3(.281*s,.252,-.086),Vector3(.464*s,.072+.269*wind,-.282),Vector3(.52*s,-.492+.402*wind,-.491-.341*walk)],[.061,.079,.084,.016],.47)
		rod(body,"gold",elbow.lerp(hand,.52),elbow.lerp(hand,.756),.078)
		trail(head,"black",[Vector3(.104*s,.091,.024),Vector3(.169*s,-.024,.051),Vector3(.161*s,-.211,-.011)],[.059,.044,.006])
		orb(head,"gold",Vector3(.183*s,-.077,.036),Vector3.ONE*.042)
		trail(body,"ivory",[Vector3(.106*s,.462,.129),Vector3(.128*s,.21,.102),Vector3(.102*s,.139,.142)],[.033,.021,.019])
	rod(body,"edge",Vector3(0,-.373,-.081-.078*walk),Vector3(0,-.32,-.076-.071*walk),.354+.11*wind,.322+.11*wind)
	orb(head,"red",Vector3(-.103,.19,-.036),Vector3(.078,.061,.043))

