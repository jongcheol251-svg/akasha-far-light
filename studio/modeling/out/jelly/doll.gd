extends FineFoe
## 오숀 · 폭풍해파리
func room() -> Vector2:
	return Vector2(1.97,2.46)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 f5eaff bda4ef 756ab5 78849b 48536c 272d43 161b2b fff6d8 d7c8ad 968277 fff0a6 d59e52 855435 8dfaff 22c8fe 1674ae fffff2 cbf6ff 95ccf8 567bd1 abbaea 7989bf ff75ce".split(" ")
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
	var cap := joint("bell",Vector3(0,1.085+2.4*bob+.184*wind-.248*hit,.335*hit))
	cap.rotation_degrees.x = 8*walk-16*wind+34*hit
	var width := 1.0+.057*wave-.286*wind+.214*hit
	var brim := joint("brim",Vector3.ZERO,cap)
	brim.scale = Vector3(width,1+.25*wind-.185*hit,width)
	put(loft([[Vector3(0,-.135,0),Vector2.ZERO],[Vector3(0,-.098,0),Vector2.ONE*.466],[Vector3(0,.056,0),Vector2.ONE*.48],[Vector3(0,.244,0),Vector2.ONE*.416],[Vector3(0,.389,0),Vector2.ONE*.291],[Vector3(0,.449,0),Vector2.ONE*.166],[Vector3(0,.471,0),Vector2.ZERO]]),"shell",brim)
	rod(brim,"edge",Vector3(0,-.139,0),Vector3(0,-.046,0),.431,.488,16)
	orb(brim,"ice",Vector3(0,-.125,0),Vector3(.283,.177,.283))
	for i in 4:
		var s := (i-1.5)/1.5
		var side := 1.0 if i%2==0 else -1.0
		var a := Vector3(.324*s*width,-.109,.187*side)
		var tip := Vector3(s*(.472+.546*wind)+.062*wave,-.914+.166*absf(s)+.392*wind+.861*hit,.241*side-.202*walk+1.066*hit)
		part()
		trail(cap,"shell",[a,a.lerp(tip,.31)+Vector3(side*.042,0,.077),a.lerp(tip,.728)+Vector3(-.044*side,.041,-.061),tip],[.091,.089,.067,.017])
		var p := a
		for k in range(1,5):
			var next := a.lerp(tip,.25*k)+Vector3(.081*side*(1-2*(k%2)),.028,.069+.091*hit)
			if k==4:
				next = tip
			rod(cap,"blue",p,next,.022+.024*wind+.024*hit)
			p = next
		orb(cap,"core",p,Vector3.ONE*(.031+.036*hit))
	for s:int in [-1,1]:
		orb(brim,"blue",Vector3(.161*s,.028,.451),Vector3(.041,.069,.03))
	orb(brim,"core",Vector3(-.162,.359,.211),Vector3(.093,.052,.065))

