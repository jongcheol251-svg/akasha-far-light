extends FineFoe
## 아키츠 콜로니 · 박쥐
func room() -> Vector2:
	return Vector2(1.83,1.97)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 f67570 c3344d 6e2039 78849b 48536c 272d43 161b2b fff0da edbda0 9f6158 fff0a6 d59e52 855435 ff564f b3253e 641f3b fffff2 edfafc a4b5ca 647695 ffb361 ff7937 fff985".split(" ")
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
	var body := joint("bat",Vector3(0,.627+2.6*bob+.202*wind-.179*hit,.493*hit))
	body.rotation_degrees.x = 14*walk-19*wind+27*hit
	orb(body,"joint",Vector3.ZERO,Vector3(.127,.198,.123))
	orb(body,"iron",Vector3(0,.097,.089),Vector3(.138,.136,.122))
	for s:int in [-1,1]:
		rod(body,"joint",Vector3(.072*s,.139,.089),Vector3(.184*s,.347,.038),.064,.004,7)
		trail(body,"iron",[Vector3(.066*s,-.117,0),Vector3(.116*s,-.243,.009),Vector3(.08*s,-.312,.086)],[.037,.025,.004])
		var wing := joint("wing"+str(s),Vector3(.083*s,.027,0),body)
		wing.rotation_degrees = Vector3(0,s*(19-54*hit),s*(5+25*wave+46*wind-17*hit))
		trail(wing,"joint",[Vector3.ZERO,Vector3(.311*s,.251,0),Vector3(.561*s,.294,0),Vector3(.818*s,.247,0)],[.069,.052,.036,.004])
		var rim := [Vector2(0,.012),Vector2(.307,.251),Vector2(.56,.294),Vector2(.818,.247),Vector2(.669,.165),Vector2(.623,-.04),Vector2(.464,.004),Vector2(.357,-.239),Vector2(.191,-.142),Vector2(.032,-.202)]
		for i in rim.size():
			var a:Vector2 = rim[i]
			var b:Vector2 = rim[(i+1)%rim.size()]
			var panel := [Vector2(.297*s,.153),Vector2(a.x*s,a.y),Vector2(b.x*s,b.y)]
			if s<0:
				panel.reverse()
			put(plate(panel,.032),"shell",wing)
		for k in [5,7]:
			rod(wing,"joint",Vector3(.311*s,.251,.021),Vector3(rim[k].x*s,rim[k].y,.021),.021,.007,6)
		orb(body,"scarlet",Vector3(.055*s,.119,.21),Vector3(.035,.026,.023))
		rod(body,"ivory",Vector3(.04*s,.067,.199),Vector3(.041*s,.009,.204),.019,.004,5)
		rod(body,"shell",Vector3(.097*s,.196,.113),Vector3(.162*s,.309,.063),.027,.003,6)

