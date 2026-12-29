extends FineFoe

func room() -> Vector2:
	return Vector2(1.2,1.6)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fffef6 e1e7ff 999ecb 606999 292955 151533 fff7ac fac859 ad6937 ffffff 98ffff 47c4fc 4074c7 4b4a98 373377 746ada 235395 182c60 ffa744 ffe16c fffad1 6d86ff 97adfa".split(" ")
	for k in ink.size():
		colors[k+1] = Color.html(ink[k])
	tones = {"white":[2,3,4],"silk":[3,4,5],"navy":[15,6,7],"night":[6,7,7],"gold":[8,9,10],"sun":[8,8,9],"light":[11,11,2],"cyan":[12,12,13],"blue":[13,14,18],"sky":[24,23,14],"wing":[17,15,16],"deep":[14,18,19],"fire":[22,21,20],"star":[11,8,8]}
	deeper = {2:4,3:5,4:5,5:6,6:7,7:1,8:10,9:10,10:7,13:14,14:19,15:7,16:7,17:16,18:19,19:7,20:10,21:20,23:18,24:14}
	weights = {8:2.0,11:2.0,12:2.0,13:2.0,22:2.0,2:1.25}

func orb(j:Node3D,t:String,p:Vector3,r:Vector3) -> void:
	put(ball(r),t,j,p)

# 양끝이 닫힌 회전체. 관절과 포구 양쪽에서 보아도 빈 면이 없다.
func trail(j:Node3D,t:String,p:Array,r:Array,flat:=1.0,axis:=Vector3.RIGHT) -> void:
	put(rope(p,r,flat,axis),t,j)

func ring(j:Node3D,p:Vector3,r:float,w:float,t:="gold") -> void:
	var pts := []
	var widths := []
	for i in 17:
		pts.append(p+Vector3(sin(i*PI/8),cos(i*PI/8),0)*r)
		widths.append(w)
	trail(j,t,pts,widths,1.0,Vector3.BACK)


func gem(j:Node3D,t:String,p:Vector3,x:float,y:float,d:float,angle:=0.0) -> void:
	put(plate([Vector2(0,y),Vector2(.24*x,.21*y),Vector2(x,0),Vector2(.24*x,-.21*y),Vector2(0,-y),Vector2(-.24*x,-.21*y),Vector2(-x,0),Vector2(-.24*x,.21*y)],d,.018,.008),t,j,p,Vector3(0,0,angle))

func _build(action:String,n:int) -> void:
	var wind:float = [.23,.65,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.54,.14][n] if action=="strike" else 0.0
	var walk := 1.0 if action=="run" else 0.0
	var wave := sin(turn) if action=="idle" or action=="run" else 0.0
	var step := walk*cos(turn)
	var root := joint("base",Vector3.ZERO)
	var b := joint("core",Vector3(0,0.605+.068*wave+.086*wind-.063*hit,.69*hit-.18*wind),root)
	b.rotation_degrees = Vector3(-23*wind+13*walk+8*hit,step*9,step*11)
	orb(b,"sun",Vector3.ZERO,Vector3.ONE*.149)
	gem(b,"white",Vector3.ZERO,.31,.402,.146,step*19+36*wind)
	gem(b,"light",Vector3(0,0,.087),.195,.309,.129,step*19)
	var orbit := joint("orbit",Vector3.ZERO,b)
	orbit.rotation_degrees = Vector3(39+wave*15-47*wind+24*hit,0,rad_to_deg(turn)+56*wind)
	ring(orbit,Vector3.ZERO,.404+.152*wind,.032)
	for s:int in [-1,1]:
		gem(orbit,"sun",Vector3(s*(.404+.152*wind),0,0),.109,.127,.088)
