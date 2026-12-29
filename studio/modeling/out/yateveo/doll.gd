extends FineFoe
## 무툴루스 · 야테베오
func room() -> Vector2:
	return Vector2(2.44,2.75)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 d99758 aa673e 5f3540 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 ff7063 b3253e 641f3b fffff2 d9ef67 85b234 35613e ffd17a ec7032 fff985".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"shell":[2,3,4],"edge":[2,2,3],"steel":[22,5,6],"iron":[5,6,7],"joint":[6,7,8],"black":[7,8,8],
		"ivory":[9,10,11],"stripe":[9,9,10],"gold":[12,13,14],"amber":[12,12,12],"red":[15,16,17],"ruby":[16,17,8],"flame":[12,22,23],"core":[18,18,18],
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

func leaf(j:Node3D,a:Vector3,b:Vector3,w:float,lift:float,shade:="accent") -> void:
	var up := Vector3.UP*lift
	var axis := (b-a).cross(Vector3.BACK)
	if absf(axis.normalized().x)<.28:
		axis = Vector3(0,.72,.69)
	trail(j,shade,[a,a.lerp(b,.31)+up*.81,a.lerp(b,.62)+up,b],[.021,w*.84,w,.003],.36,axis)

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
	var head := joint("bloom",Vector3(0,1.305+bob+.194*wind-.518*hit,.151-.202*wind+.782*hit))
	head.rotation_degrees.x = -11-23*wind+28*hit
	trail(self,"shell",[Vector3(0,.008,0),Vector3(0,.303,0),Vector3(.075*step,.731-.211*hit,-.165+.39*hit),head.position],[.516,.284,.173,.226])
	for i in 8:
		var dir := Vector3.BACK.rotated(Vector3.UP,i*PI/4)
		trail(self,"shell",[Vector3(0,.31,0),dir*.42+Vector3(0,.156,0),dir*(.893+.156*wind)+Vector3(0,.014,0)],[.174,.117,.007])
	orb(head,"black",Vector3.ZERO,Vector3(.414,.438,.244))
	for k in 8:
		var petal := joint("petal"+str(k),Vector3.ZERO,head)
		petal.rotation_degrees.z = k*45
		var lobe := joint("cup",Vector3(0,.251,0),petal)
		lobe.rotation_degrees.x = -18*wind+27*hit
		trail(lobe,"red",[Vector3(0,0,-.18),Vector3(0,.162,0),Vector3(0,.292,.054),Vector3(0,.423,-.143)],[.131,.22,.186,.007],.582)
		rod(lobe,"stripe",Vector3(0,.066,.104),Vector3(0,-.093,.324),.076,.006,7)
	for s:int in [-1,1]:
		part()
		var tip := Vector3((.863+.283*wind-.392*hit)*s,.924+.647*wind-.259*hit,.096+1.356*hit)
		trail(self,"accent",[Vector3(0,.383,0),Vector3(.594*s,.741,.083),Vector3(.983*s,.549+.271*wind,.47*hit),Vector3((1.238+.174*wind)*s,.722+.324*wind,.824*hit),tip+Vector3(.244*s,.089,-.076),tip+Vector3(.051*s,.14,0),tip],[.098,.078,.069,.053,.048,.033,.004])
		for i in 3:
			var stem := Vector3(.594*s,.741,.083).lerp(Vector3(.983*s,.549+.271*wind,.47*hit),i*.5)
			rod(self,"accent",stem,stem+Vector3(.071*s,-.16,.01),.043,.003,5)
		leaf(self,Vector3(0,.407,.036),Vector3(.528*s,.442,.367),.136,.109)
		leaf(head,Vector3(0,0,-.09),Vector3(.537*s,.062,-.539),.16,.159)
		leaf(head,Vector3(0,0,-.14),Vector3(.406*s,-.364,-.442),.15,.039)

