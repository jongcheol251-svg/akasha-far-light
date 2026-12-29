extends FineFoe
## 무툴루스 · 파수목
func room() -> Vector2:
	return Vector2(4.29,5.75)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 f3b972 aa673e 5f3540 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 ff7063 b3253e 641f3b fffff2 d9ef67 85b234 35613e ffd17a ec7032 fff985".split(" ")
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
	var body := joint("heart",Vector3(0,1.689+bob*2-.304*wind-.417*hit,.341*hit))
	body.rotation_degrees.x = 5*walk-12*wind+21*hit
	orb(body,"shell",Vector3(0,.512,0),Vector3(.791,.942,.546))
	var head := joint("brow",Vector3(0,1.077,.259),body)
	head.rotation_degrees.x = -4+8*wind-15*hit
	orb(head,"shell",Vector3.ZERO,Vector3(.573,.711,.523))
	for s:int in [-1,1]:
		var foot := Vector3(.794*s,.13+.26*walk*maxf(0,wave*s),.331*step*s)
		var knee := foot.lerp(body.position,.42)+Vector3(.169*s,0,.241)
		part()
		trail(self,"shell",[body.position+Vector3(.205*s,.188,0),knee,foot],[.466,.307,.424])
		for k:int in [-1,0,1]:
			trail(self,"shell",[knee,foot+Vector3(.205*k,.077,.153),foot+Vector3(.562*k,-.106,.747-.254*abs(k))],[.132,.192,.008])
		part()
		trail(self,"edge",[body.position+Vector3(.301*s,.014,.376),knee+Vector3(.088*s,.034,.264),foot+Vector3(.215*s,.049,.286)],[.086,.069,.026])
		leaf(self,knee+Vector3(0,.166,.216),knee+Vector3(.263*s,-.198,.282),.134,.112)
		var shoulder := body.position+Vector3(.734*s,.586,0)
		var elbow := Vector3(1.482*s,1.429,.116+.264*s*step)
		var fist := Vector3(1.692*s,.491+.29*walk*(1+wave*s),.387+.456*step*s)
		elbow = elbow.lerp(Vector3(1.993*s,2.603,-.457),wind).lerp(Vector3(1.291*s,1.284,1.371),hit)
		fist = fist.lerp(Vector3(2.19*s,3.828,-.164),wind).lerp(Vector3(.827*s,.495,2.336),hit)
		trail(self,"shell",[shoulder,elbow,fist],[.433,.264,.347])
		orb(self,"shell",fist,Vector3(.493,.488,.469))
		for k:int in [-1,0,1]:
			orb(self,"shell",fist+Vector3(k*.217,-.062,.309),Vector3(.139,.283,.169))
			leaf(self,shoulder+Vector3(.156*k,.214,.176),shoulder+Vector3(.296*k,-.184,.569),.176,.114)
		orb(self,"accent",elbow.lerp(fist,.47),Vector3(.418,.287,.426))
		trail(self,"edge",[shoulder+Vector3(0,0,.338),elbow+Vector3(0,0,.232),fist+Vector3(.224*s,.074,.256)],[.088,.052,.011])
		orb(self,"accent",shoulder,Vector3(.568,.378,.514))
	part()
	orb(head,"accent",Vector3(0,.918,-.294),Vector3(1.249,.483,.864))
	for s:int in [-1,1]:
		trail(head,"shell",[Vector3(0,-.339,-.311),Vector3(.694*s,.188,-.247),Vector3(1.339*s,.571,-.331)],[.341,.244,.203])
		orb(head,"accent",Vector3(1.196*s,.596,-.307),Vector3(.699,.378,.673))
		orb(head,"black",Vector3(.244*s,.011,.49),Vector3(.166,.104,.068))
		orb(head,"amber",Vector3(.232*s,.009,.551),Vector3(.12,.072,.062))
		trail(head,"edge",[Vector3(.079*s,.031,.498),Vector3(.349*s,.193,.495),Vector3(.659*s,.246,.166)],[.038,.089,.017])
		trail(head,"shell",[Vector3(.27*s,-.176,.422),Vector3(.194*s,-.495,.589),Vector3(.342*s,-.912,.496),Vector3(.186*s,-1.22,.378)],[.171,.136,.084,.012])
		for k in 4:
			var x := (.39+.37*k)*s
			var h := .904-.104*k
			orb(head,"accent",Vector3(x,h,.189),Vector3(.439,.302,.417))
			leaf(head,Vector3(x,h,.212),Vector3(x+.221*s,h-.207,.669),.188,.076,"light")
			leaf(head,Vector3(x,h,-.574),Vector3(x+.255*s,h-.323,-1.006),.201,.069)
		orb(head,"accent",Vector3(.467*s,1.179,-.329),Vector3(.541,.293,.501))
	trail(head,"shell",[Vector3(0,.085,.518),Vector3(0,-.231,.638),Vector3(0,-.584,.672),Vector3(.096,-1.108,.43)],[.064,.187,.159,.007])
	for s:int in [-1,1]:
		trail(head,"edge",[Vector3(.119*s,-.218,.632),Vector3(.116*s,-.471,.714),Vector3(.235*s,-.721,.584),Vector3(.114*s,-1.081,.451)],[.056,.057,.046,.004])
		trail(head,"shell",[Vector3(.113*s,-.411,-.49),Vector3(.719*s,.058,-.61),Vector3(1.196*s,.541,-.724)],[.19,.143,.084])

