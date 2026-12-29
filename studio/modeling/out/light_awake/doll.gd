extends FineFoe

func room() -> Vector2:
	return Vector2(5.51,6.45)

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
func rod(j:Node3D,t:String,a:Vector3,b:Vector3,r:float,end:float=-1.0,sides:int=12) -> void:
	var y := a.distance_to(b)
	var q := end if end>=0 else r
	var mesh := loft([[Vector3.ZERO,Vector2.ZERO],[Vector3.ZERO,Vector2.ONE*r],[Vector3.UP*y,Vector2.ONE*q],[Vector3.UP*y,Vector2.ZERO]],0,360,sides)
	put(mesh,t,j,a).basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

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
	root.scale = Vector3.ONE*2.16
	var lift := .018*wave-.075*wind-.071*hit
	var hips := joint("hips",Vector3(0,.804+lift,.21*hit),root)
	var b := joint("body",Vector3.ZERO,hips)
	b.rotation_degrees = Vector3(3+walk*11-13*wind+20*hit,step*6-34*wind+24*hit,0)
	for s:int in [-1,1]:
		var a := hips.position+Vector3(s*.107,0,0)
		var f := Vector3(s*(.119+.085*wind),.066+.145*walk*maxf(0,s*wave),s*(step*.275+.19*wind-.286*hit))
		var k := (a+f)*.5+Vector3(0,.014,.052+.145*maxf(0,-s*step)+.071*wind)
		part()
		rod(root,"white",a,k,.107,.065)
		rod(root,"white",k,f,.085,.051)
		orb(root,"white",f+Vector3(0,0,.043),Vector3(.076,.068,.135))
		rod(root,"gold",f,f.lerp(k,.22),.069,.083)
	part()
	put(loft([[Vector3(0,-.09,0),Vector2(.184,.136)],[Vector3(0,.105,0),Vector2(.127,.11)],[Vector3(0,.361,0),Vector2(.226,.144)],[Vector3(0,.47,0),Vector2(.111,.102)],[Vector3(0,.56,0),Vector2(.077,.075)]]),"white",b)
	var h := joint("head",Vector3(0,.734,.016),b)
	h.rotation_degrees.x = wind*10-hit*13
	part()
	orb(h,"white",Vector3.ZERO,Vector3(.185,.221,.174))
	orb(h,"light",Vector3(0,-.029,.068),Vector3(.155,.173,.128))
	gem(b,"gold",Vector3(0,.336,.152),.152,.206,.059)
	gem(b,"light",Vector3(0,.336,.189),.074,.137,.024)
	for s:int in [-1,1]:
		rod(b,"gold",Vector3(.026*s,.228,.133),Vector3(.319*s,.491,-.02),.029,.054)
		rod(h,"white",Vector3(.119*s,.004,-.052),Vector3(.216*s,.264,-.135),.089,.004)
	for s:int in [-1,1]:
		var a := Vector3(s*.221,.412,0)
		var elbow := Vector3(s*(.289+.134*wind),.145+.21*wind+.131*hit,-.026-.112*walk)
		var palm := Vector3(s*(.352+.254*wind),-.03+.49*wind+.324*hit,.138+.401*hit)
		part()
		orb(b,"gold",a,Vector3(.128,.089,.14))
		rod(b,"white",a,elbow,.09,.061)
		rod(b,"white",elbow,palm,.073,.054)
		orb(b,"gold",palm,Vector3(.069,.079,.074))
		if s<0:
			var sword := joint("sword",palm,b)
			sword.rotation_degrees = Vector3(-21-134*wind-90*hit,0,-31+13*wind+28*hit)
			part()
			rod(sword,"gold",Vector3.UP*.21,Vector3.DOWN*.197,.037)
			rod(sword,"gold",Vector3(-.198,-.148,0),Vector3(.198,-.148,0),.041)
			rod(sword,"white",Vector3.DOWN*.161,Vector3.DOWN*.924,.083,.004,6)
			gem(sword,"sun",Vector3(0,-.149,.04),.103,.159,.064)
	var crown := joint("crown",Vector3(0,.261,0),h)
	crown.rotation_degrees.x = 68
	ring(crown,Vector3.ZERO,.347,.022)
	for s:int in [-1,1]:
		gem(h,"gold",Vector3(s*.252,.291,.087),.123,.159,.089,-s*26)
		gem(h,"sun",Vector3(s*.389,.24,-.07),.048,.089,.051,s*29)
	gem(h,"sun",Vector3(0,.317,.154),.097,.224,.083)
	var cloak := joint("mantle",Vector3(0,.437,-.113),b)
	cloak.rotation_degrees.x = 13+walk*18+wave*4+hit*13
	for s:int in [-1,1]:
		part()
		var wing := joint("wing"+str(s),Vector3.ZERO,cloak)
		wing.rotation_degrees.z = s*(34+wave*3+wind*14-hit*12)
		wing.scale = Vector3.ONE*1.04
		for i in 3:
			var a := Vector3(s*.154,.013,-.052)
			var mid := Vector3(s*(.067+.218*i),-.55+.086*i,-.17)
			var tip := Vector3(s*(.195+.387*i),-1.19+.048*i,-.473-.117*i)
			trail(wing,"navy" if i!=1 else "wing",[a,mid,tip,tip+Vector3(.037*s,-.064,-.048)],[.134,.237,.237,.008],.41)
			trail(wing,"gold",[a,mid+Vector3(.208*s,0,.047),tip+Vector3(.201*s,0,.017)],[.042,.032,.036])
			for j in 2:
				var p := mid.lerp(tip,.28+j*.436)+Vector3(.041*s*(1-2*j),0,.089)
				gem(wing,"sun" if j==i%2 else "sky",p,.071,.112,.091)
		var edge := Vector3(s*.981,-1.094,-.707)
		rod(wing,"gold",edge,edge+Vector3(s*.245,-.046,-.143),.091,.002)
	for s:int in [-1,1]:
		var circle := joint("orbit"+str(s),Vector3(0,.121,0),b)
		circle.rotation_degrees = Vector3(63+wave*6,0,0)
		circle.rotation_degrees.y = 18*s
		circle.rotation_degrees.z = s*(25+wind*38)
		circle.rotate_z(.42*s)
		ring(circle,Vector3.ZERO,.954,.021,"sun")
		gem(circle,"sun",Vector3(s*.954,0,0),.092,.154,.068)
