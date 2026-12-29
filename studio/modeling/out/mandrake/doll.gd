extends FineFoe
## 무툴루스 · 자귀뿌리
func room() -> Vector2:
	return Vector2(1.48,2.13)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 ffe39e aa673e 5f3540 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 ffb2c0 f05784 963859 fffff2 d9ef67 85b234 35613e ffd17a ec7032 fff985".split(" ")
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
	var body := joint("root",Vector3(0,.649+bob-.117*wind+.117*hit,.211*hit))
	body.rotation_degrees.x = -12*wind+13*hit+9*walk
	orb(body,"shell",Vector3.ZERO,Vector3(.269,.337,.238))
	for s:int in [-1,1]:
		var foot := Vector3(s*(.188+.086*wind),.083+walk*maxf(0,wave*s)*.126,.164*s*step)
		var knee := foot.lerp(body.position,.424)+Vector3(.063*s,0,.071)
		part()
		rod(self,"shell",body.position+Vector3(.126*s,-.123,0),knee,.103,.075)
		rod(self,"shell",knee,foot,.068,.046)
		for k:int in [-1,0,1]:
			rod(self,"shell",foot,foot+Vector3(k*.121,-.073,.141-.074*abs(k)),.052,.004,6)
		var hand := Vector3(s*(.441+.125*wind),-.26+.227*step*s+.634*hit,-.035+.242*hit)
		trail(body,"shell",[Vector3(.187*s,.126,0),Vector3(.318*s,-.011+.211*hit,.021),hand],[.057,.034,.005])
		leaf(body,Vector3(0,.274,0),Vector3(.563*s,.332+.061*wave,.034),.134,.153)
		leaf(body,Vector3(0,.247,0),Vector3(.492*s,.077+.034*wave,-.144),.137,.199)
	part()
	var sac := joint("voice",Vector3(0,-.189,.199+.126*wind),body)
	sac.scale = Vector3.ONE*(1+.834*wind-.31*hit)
	orb(sac,"red",Vector3.ZERO,Vector3(.166,.146,.151))
	orb(sac,"stripe",Vector3(-.062,.064,.102),Vector3(.041,.032,.023))
	orb(body,"black",Vector3(0,.091,.218),Vector3(.092,.121,.049))
	orb(body,"red",Vector3(0,.026,.256),Vector3(.061,.034,.018))
	for s:int in [-1,1]:
		link(body,"black",Vector3(.081*s,.148,.189),Vector3(.173*s,.196,.124),.021,.019)
		rod(body,"edge",Vector3(.138*s,.125,.119),Vector3(.241*s,-.059,.182),.072,.001,6)
		leaf(body,Vector3(0,.257,0),Vector3(.246*s,.434,-.355),.119,.155)
	rod(body,"accent",Vector3(0,.291,0),Vector3(0,.588,0),.033)
	orb(body,"red",Vector3(0,.607,0),Vector3(.125,.133,.119))
	rod(body,"red",Vector3(0,.643,0),Vector3(0,.788,0),.117,.002,7)

