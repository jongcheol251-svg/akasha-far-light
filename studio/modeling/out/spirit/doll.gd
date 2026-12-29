extends FineFoe
## 오숀 · 스피릿
func room() -> Vector2:
	return Vector2(2.09,2.35)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 c1fff2 6bc6c3 357e95 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 8dfaff 22c8fe 1674ae fffff2 b5ffdc 5affac 20bd92 abbaea 7989bf ff75ce".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"shell":[2,3,4],"edge":[2,2,3],"steel":[22,5,6],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
		"ivory":[9,10,11],"stripe":[9,9,10],"gold":[12,13,14],"amber":[12,12,12],"blue":[15,15,16],"core":[18,18,18],
		"accent":[19,20,21],"ice":[15,16,17],"light":[19,19,20],"glint":[19,19,19],"pink":[24,24,24],"slate":[22,23,6]}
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

func _build(action:String,n:int) -> void:
	var wind:float = [.21,.62,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.62,.19][n] if action=="strike" else 0.0
	var walk := 1.0 if action=="run" else 0.0
	var bob := sin(turn)*(.018+.031*walk) if action=="idle" or action=="run" else 0.0
	var step := walk*cos(turn)
	var wave := sin(turn) if action=="idle" or action=="run" else 0.0
	var body := joint("wisp",Vector3(0,1.184+3*bob+.236*wind-.415*hit,.539*hit))
	body.rotation_degrees.x = 4+12*walk-8*wind+14*hit
	orb(body,"shell",Vector3(0,0,-.052),Vector3(.363,.382,.356))
	part()
	orb(body,"accent",Vector3(0,0,.247),Vector3(.238,.236,.203))
	for i:int in [-1,0,1]:
		var s := float(i)
		var end := Vector3(s*(.557+.481*wind)+.137*wave,-.994+.216*absf(s)+.514*hit+.143*wind,-.526-.287*walk-.693*hit)
		part()
		trail(body,"shell",[Vector3(.126*s,.204,-.069),Vector3(.253*s,-.124,-.111),Vector3(.367*s+.075*wave,-.402+.147*hit,-.182-.437*hit),end*.718+Vector3(.122*wave+-.021*s,0,.015),end],[.167,.179,.164,.117,.006],.391)
	part()
	orb(body,"light",Vector3(0,.014,.395),Vector3(.152,.151,.086))
	orb(body,"core",Vector3(-.031,.04,.466),Vector3(.059,.059,.031))
	for s:int in [-1,1]:
		trail(body,"edge",[Vector3(0,.322,.115),Vector3(.214*s,.235,.238),Vector3(.316*s,.061,.233),Vector3(.37*s,-.204,.069)],[.089,.078,.051,.011],.694)
		trail(body,"edge",[Vector3(.043*s,.365,.012),Vector3(.211*s,.273,-.181),Vector3(.271*s,.071,-.318),Vector3(.143*s+.055*wave,-.206,-.326)],[.046,.056,.041,.002],.54)

