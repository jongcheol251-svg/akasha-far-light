extends FineFoe
## 오숀 · 걷는시체
func room() -> Vector2:
	return Vector2(1.67,2.2)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 d5f2f6 8ab6cf 547895 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 8dfaff 22c8fe 1674ae fffff2 adbd5d 68773c 334237 abbaea 7989bf ff75ce".split(" ")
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
	var body := joint("spine",Vector3(0,.754+bob-.099*wind-.124*hit,.131*hit))
	body.rotation_degrees.x = 19+7*walk-29*wind+29*hit
	orb(body,"iron",Vector3(0,.257,0),Vector3(.209,.362,.156))
	orb(body,"ivory",Vector3(0,.419,-.026),Vector3(.24,.231,.167))
	var head := joint("head",Vector3(0,.701,.125),body)
	head.rotation_degrees.x = -24+13*wind-15*hit+3*wave
	orb(head,"shell",Vector3.ZERO,Vector3(.194,.229,.194))
	for s:int in [-1,1]:
		var hip := body.position+Vector3(.109*s,0,0)
		var foot := Vector3(s*(.157+.096*wind),.055+.132*walk*maxf(0,s*wave),s*(.265*step+.166*hit))
		var knee := hip.lerp(foot,.518)+Vector3(.029*s,0,.099+.071*walk)
		part()
		rod(self,"iron",hip,knee,.108,.082)
		rod(self,"shell",knee,foot,.082,.056)
		orb(self,"shell",foot+Vector3(0,0,.058),Vector3(.089,.065,.146))
		var shoulder := Vector3(.202*s,.442,.038)
		var elbow := Vector3(.327*s,.208,.134+.133*s*step).lerp(Vector3(.496*s,.52,-.047),wind).lerp(Vector3(.241*s,.64,.311),hit)
		var hand := Vector3(.369*s,-.057,.318+.238*s*step).lerp(Vector3(.589*s,.688,-.093),wind).lerp(Vector3(.239*s,.844,.569),hit)
		part()
		rod(body,"ivory",shoulder,elbow,.117,.095)
		rod(body,"shell",elbow,hand,.073,.051)
		orb(body,"shell",hand,Vector3(.079,.108,.081))
	part()
	rod(head,"joint",Vector3(0,.129,0),Vector3(0,.218,0),.237,.259)
	rod(head,"iron",Vector3(0,.214,0),Vector3(0,.302,-.014),.271,.183)
	orb(head,"joint",Vector3(0,.148,.112),Vector3(.206,.023,.136))
	orb(head,"black",Vector3(0,-.094,.165),Vector3(.064,.063,.048))
	gaze(head,.067,.005,.212,18)
	rod(head,"gold",Vector3(0,.153,0),Vector3(0,.177,0),.255)
	block(head,"gold",Vector3(0,.234,.243),Vector3(.041,.046,.022),Vector3(0,0,45))
	for s:int in [-1,1]:
		orb(head,"joint",Vector3(.078*s,.004,.164),Vector3(.061,.057,.036))
		trail(head,"joint",[Vector3(.148*s,.147,-.046),Vector3(.189*s,-.051,-.056),Vector3(.183*s,-.262,.016)],[.087,.064,.009])
		trail(body,"accent",[Vector3(.14*s,.558,.083),Vector3(.21*s,.514,-.103),Vector3(.232*s,.263,-.176),Vector3(.181*s,-.118,-.239)],[.068,.079,.052,.006],.634)
		trail(body,"ivory",[Vector3(.118*s,.181,.063),Vector3(.173*s,.033,.111),Vector3(.212*s,-.169,.146)],[.083,.089,.003],.554)
		rod(body,"iron",Vector3(.151*s,.473,.126),Vector3(.089*s,.078,.137),.059,.071)
	rod(body,"joint",Vector3(0,.078,0),Vector3(0,.146,0),.223)
	block(body,"gold",Vector3(0,.118,.219),Vector3(.049,.037,.023))
	link(body,"joint",Vector3(-.152,.491,.178),Vector3(.152,.128,.198),.033,.024)

