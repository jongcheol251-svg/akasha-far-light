extends FineFoe
## 무툴루스 · 그리폰
func room() -> Vector2:
	return Vector2(2.44,2.97)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 ffdd79 e19a36 894627 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 ff7063 b3253e 641f3b fffff2 d9ef67 85b234 35613e ffd17a ec7032 fff985".split(" ")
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
	var body := joint("breast",Vector3(0,.848+bob-.062*wind+.061*hit,.33*hit))
	body.rotation_degrees.x = 6*walk-6*wind+22*hit
	orb(body,"shell",Vector3(0,0,-.116),Vector3(.36,.315,.543))
	orb(body,"ivory",Vector3(0,.153,.167),Vector3(.294,.311,.261))
	rod(body,"ivory",Vector3(0,.223,.183),Vector3(0,.559,.283),.21,.136)
	var head := joint("head",Vector3(0,.564,.29+.141*hit),body)
	head.rotation_degrees.x = -6-9*wind+14*hit
	orb(head,"stripe",Vector3.ZERO,Vector3(.203,.212,.227))
	for s:int in [-1,1]:
		part()
		var foot := Vector3(.176*s,.064+walk*maxf(0,s*wave)*.156+.094*hit,.204*s*step+.122+.369*hit)
		var knee := body.position+Vector3(.191*s,-.259,-.061)
		rod(self,"shell",body.position+Vector3(.123*s,0,0),knee,.161,.098)
		rod(self,"gold",knee,foot,.078,.043)
		orb(self,"gold",foot,Vector3(.092,.073,.132))
		var rear := Vector3(.241*s,.073+walk*maxf(0,-s*wave)*.163+.133*hit,-.518-.118*step*s)
		orb(body,"shell",Vector3(.213*s,-.089,-.426),Vector3(.193,.229,.233))
		trail(self,"shell",[body.position+Vector3(.239*s,-.081,-.427),rear.lerp(body.position,.369)+Vector3(.044*s,0,-.269),rear],[.146,.084,.067])
		orb(self,"gold",rear,Vector3(.091,.077,.141))
		for k:int in [-1,0,1]:
			rod(self,"gold",foot,foot+Vector3(.108*k,-.045,.22-.051*abs(k)),.044,.006,6)
		part()
		var wing := joint("wing"+str(s),Vector3(.235*s,.133,-.047),body)
		wing.rotation_degrees = Vector3(0,s*(22-51*hit),s*(19+74*wind-34*hit+12*wave*walk))
		wing.scale = Vector3.ONE*1.118
		for k in 4:
			var tip := Vector3(s*(.842-.143*k),-.371-.046*k,-.349+.123*k)
			trail(wing,"ivory",[Vector3.ZERO,Vector3(.275*s,.274-.065*k,.011*k),Vector3(s*(.541-.069*k),.053-.112*k,-.123+.065*k),tip],[.109,.146,.128,.008],.709)
		orb(wing,"stripe",Vector3(.271*s,.115,.064),Vector3(.21,.173,.116))
	part()
	trail(head,"gold",[Vector3(0,.011,.144),Vector3(0,-.011,.291),Vector3(0,-.14,.364)],[.114,.079,.004])
	gaze(head,.092,.044,.215,8)
	trail(body,"shell",[Vector3(0,0,-.449),Vector3(0,-.388,-.671),Vector3(.194,-.456,-.841),Vector3(.242,-.295,-1.046)],[.066,.043,.036,.057])
	orb(body,"gold",Vector3(.242,-.304,-1.047),Vector3(.111,.104,.124))
	for s:int in [-1,1]:
		orb(head,"black",Vector3(.11*s,.042,.176),Vector3(.049,.041,.038))
		orb(head,"amber",Vector3(.107*s,.04,.206),Vector3(.023,.023,.018))
		rod(head,"stripe",Vector3(.052*s,.083,.196),Vector3(.218*s,.164,.096),.044,.004,6)
		for i in 2:
			rod(body,"stripe",Vector3(.164*s,.342-.147*i,.303),Vector3(.25*s,.164-.164*i,.371),.099,.004,7)
	rod(body,"stripe",Vector3(0,.283,.359),Vector3(0,-.081,.436),.135,.006,7)
	rod(head,"ivory",Vector3(0,.084,.071),Vector3(0,.298,-.314),.137,.006,7)
	for s:int in [-1,1]:
		rod(head,"ivory",Vector3(.104*s,.068,-.081),Vector3(.232*s,.25,-.195),.096,.005,7)

