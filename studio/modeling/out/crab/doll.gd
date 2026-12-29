extends FineFoe
## 오숀 · 변이게
func room() -> Vector2:
	return Vector2(2.11,2.33)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 f18d79 bd525a 6e364e 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 8dfaff 22c8fe 1674ae fffff2 bcc758 718539 385249 abbaea 7989bf ff75ce".split(" ")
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
	var body := joint("shell",Vector3(0,.56+bob-.09*wind,.254*hit))
	body.rotation_degrees.x = -11*wind+9*hit
	orb(body,"iron",Vector3(0,-.089,0),Vector3(.519,.167,.364))
	orb(body,"shell",Vector3(0,.062,0),Vector3(.595,.222,.438))
	for s:int in [-1,1]:
		for i in 3:
			var phase := s*(1-2*(i%2))
			var z := (i-1)*.243
			var knee := Vector3(.729*s,.463+.039*phase*step,z*1.42)
			var tip := Vector3((.931+.106*wind)*s,.018+walk*.119*maxf(0,phase*wave),z*2+.153*step*phase+.119*hit)
			part()
			trail(self,"shell",[body.position+Vector3(.331*s,-.065,z),knee,knee.lerp(tip,.48)+Vector3(.075*s,.034,0),tip],[.086,.094,.063,.003])
		var big := s<0
		var reach := Vector3(.946*s,.545,.621)
		if big:
			reach += Vector3(-.099*wind+.228*hit,.856*wind-.186*hit,.08*wind+.787*hit)
		else:
			reach += Vector3(-.157,.131*wind,.255*hit)
		var elbow := body.position+Vector3(.676*s,.021+.465*wind,.273)
		part()
		trail(self,"shell",[body.position+Vector3(.346*s,0,.173),elbow,reach],[.136,.148,.127])
		var claw := joint("pincer"+str(s),reach)
		claw.rotation_degrees = Vector3(19-82*wind-13*hit,-43*s+27*s*hit,0)
		claw.scale = Vector3.ONE*(1.165 if big else .486)
		orb(claw,"shell",Vector3.ZERO,Vector3(.265,.289,.296))
		for k:int in [-1,1]:
			var tip := Vector3(0,k*(.081+.172*wind-.063*hit),.619)
			trail(claw,"shell" if k<0 else "ivory",[Vector3(0,.109*k,.071),Vector3(0,k*.198,.297),Vector3(0,k*(.163+.061*wind),.492),tip],[.176,.143,.073,.004],.788)
	part()
	for s:int in [-1,1]:
		orb(body,"black",Vector3(s*.229,.017,.35),Vector3(.109,.094,.072))
		orb(body,"amber",Vector3(.218*s,.029,.425),Vector3.ONE*.041)
		orb(body,"ivory",Vector3(.086*s,-.103,.357),Vector3(.079,.073,.067))
		for i in 2:
			rod(body,"shell",Vector3(.436*s,.093,.11-i*.298),Vector3(.684*s,.211,.018-i*.331),.098,.003,6)
		for i in 3:
			var p := Vector3((.239+.094*i)*s,.219-.032*i,.184-i*.161)
			rod(body,"ivory",p,p+Vector3(.03*s,.094,0),.087,.051,7)
	rod(body,"ivory",Vector3(0,.229,0),Vector3(0,.482,0),.129,.087,8)
	rod(body,"black",Vector3(0,.478,0),Vector3(0,.489,0),.054)
	for s:int in [-1,1]:
		trail(body,"accent",[Vector3(0,.31,-.017),Vector3(.141*s,.276,-.136),Vector3(.183*s,.166,-.366),Vector3(.215*s,-.053,-.429)],[.061,.052,.043,.004],.65)

