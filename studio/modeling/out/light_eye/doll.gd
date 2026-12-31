extends FineFoe
## 갈라진 눈 · 아카샤

func room() -> Vector2:
	return Vector2(3.42,3.62)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fffef6 e1e7ff 999ecb 606999 292955 151533 fff7ac fac859 ad6937 ffffff 98ffff 47c4fc 4074c7 4b4a98 373377 746ada 97adfa".split(" ")
	for i in ink.size():
		colors[i+1] = Color.html(ink[i])
	tones = {"white":[2,3,4],"steel":[3,4,5],"dark":[6,7,7],"gold":[8,9,10],"sun":[8,8,9],
		"light":[11,11,2],"accent":[12,13,14],"glow":[12,12,13],"night":[15,6,7],"wing":[17,15,16],"star":[18,18,17]}
	deeper = {2:4,3:5,4:5,5:6,6:7,7:1,8:10,9:10,10:7,12:14,13:14,14:7,15:7,16:7,17:16}
	weights = {8:2.0,11:2.0,12:2.0,13:2.0,2:1.25}

func tube(node: Node3D, mat: String, a: Vector3, b: Vector3, r: float, q: float, sides := 10) -> void:
	var p := Vector3.UP*a.distance_to(b)
	var rings := [[Vector3.ZERO,Vector2.ZERO],[Vector3.ZERO,Vector2.ONE*r],[p,Vector2.ONE*q],[p,Vector2.ZERO]]
	put(loft(rings,0,360,sides),mat,node,a).basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func path(node: Node3D, mat: String, points: Array, widths: Array, flat := 1.0, axis := Vector3.RIGHT) -> void:
	put(rope(points,widths,flat,axis),mat,node)


func jewel(node: Node3D, mat: String, p: Vector3, w: float, h: float, angle := 0.0) -> void:
	put(plate([Vector2(0,h),Vector2(.3*w,.25*h),Vector2(w,0),Vector2(.3*w,-.25*h),
		Vector2(0,-h),Vector2(-.3*w,-.25*h),Vector2(-w,0),Vector2(-.3*w,.25*h)],.057,.018,.018),mat,node,p,Vector3(0,0,angle))

func arc(node: Node3D, radius: float, thick: float, start := 0.0, end := 360.0) -> void:
	var points := []
	var widths := []
	for j in 33:
		var t := deg_to_rad(lerpf(start,end,j/32.0))
		points.append(Vector3(sin(t),cos(t),0)*radius)
		widths.append(thick)
	path(node,"gold",points,widths,1,Vector3.BACK)

func _build(action: String, n: int) -> void:
	var charge: float = [.29,.67,1.0][n] if action=="windup" else 0.0
	var hit: float = [1.0,.59,.18][n] if action=="strike" else 0.0
	var run := 1.0 if action=="run" else 0.0
	var wave := sin(turn) if charge+hit==0 else 0.0
	var step := run*cos(turn)
	var root := joint("base",Vector3.ZERO)
	var hip := Vector3(0,1.31+wave*.023,0)
	var lean := 2.0
	var yaw := -9.0
	hip += Vector3(0,.064*run*absf(wave)-.079*run-0.328*charge-0.129*hit,-0.124*hit)
	lean += 14*run+24*charge-17*hit
	yaw += 8*step+25*charge+16*hit
	var body := joint("body",hip,root)
	body.rotation_degrees = Vector3(lean,yaw,0)
	var chest := 0.721
	var span := 0.4
	for s: float in [-1,1]:
		part()
		var a := hip+Vector3(span*.48*s,0,0)
		var f := Vector3(0.259*s,.113,0.14*s)
		f += Vector3(.194*s*charge+.142*s*hit,.253*run*maxf(0,s*wave),-.427*s*step-.206*s*charge-.349*s*hit)
		var knee := a.lerp(f,.51)+Vector3(.03*s,0,.101)
		knee.z += .119*charge+.166*hit+.126*run
		var size := 1.08
		tube(root,"white",a,knee,.155*size,.099*size)
		path(root,"white",[knee+Vector3.UP*.083,knee,knee.lerp(f,.25),f],[.074*size,.135*size,.141*size,.078*size])
		tube(root,"gold",f,f.lerp(knee,.206),.095*size,.123*size)
		put(ball(Vector3(.112*size,.111,.189*size)),"white",root,f+Vector3(0,-.002,.054))
	part()
	path(body,"white",[Vector3(0,-.145,0),Vector3.ZERO,Vector3(0,.166,0),Vector3(0,chest*.77,0),Vector3(0,chest,0),Vector3(0,chest+.166,0)],
		[span*.61,span*.79,span*.58,span*.965,span,.128],.73)
	var head := joint("head",hip+body.basis*Vector3(0,chest+0.45,.04),root)
	part()
	head.rotation_degrees.x = -lean*.39+hit*6
	put(ball(Vector3(.276,.321,.267)),"white",head)
	put(ball(Vector3(.213,.249,.166)),"light",head,Vector3(0,-.048,.135))
	for s: float in [-1,1]:
		tube(head,"white",Vector3(.168*s,.056,-.09),Vector3(.31*s,.361,-.203),.123,.003,6)
		tube(body,"gold",Vector3(.054*s,chest*.45,span*.545),Vector3((span+.055)*s,chest+.076,-.05),.043,.079)
	var crown := joint("crown",Vector3(0,.326,0),head)
	crown.rotation_degrees.x = 69
	arc(crown,.478,.035)
	for s: float in [-1,1]:
		jewel(head,"gold",Vector3(.421*s,.368,.087),.092,.161,-s*28)
	tube(head,"night",Vector3(0,0,.103),Vector3(0,0,.32),.334,.303,16)
	tube(head,"gold",Vector3(0,0,.291),Vector3(0,0,.366),.316,.292,16)
	put(ball(Vector3(.259,.257,.14)),"accent",head,Vector3(0,0,.35))
	put(ball(Vector3(.154,.154,.087)),"glow",head,Vector3(0,0,.429))
	jewel(head,"light",Vector3(0,0,.501),.075,.128)
	jewel(body,"gold",Vector3(0,chest*.71,span*.72),.21,.268)
	jewel(body,"light",Vector3(0,chest*.71,span*.72+.052),.099,.173)
	for s: float in [-1,1]:
		part()
		var shoulder := hip+body.basis*Vector3(span*s,chest-.051,0)
		var elbow := shoulder+Vector3(.127*s,-.382,-.072)
		var hand := elbow+Vector3(.087*s,-.324,.244)
		var bulk := 1.0
		if s<0:
			elbow = hip+Vector3(-.637,.377,.314)
			hand = hip+Vector3(-.56,.632,.575)
		else:
			hand += Vector3(.066,.127,.152)
		elbow.z += .143*step*s
		hand.z += .259*step*s
		if s>0:
			elbow += Vector3(.234*hit,.19*charge,.24*charge)
			hand += Vector3(.538*hit-.397*charge,.482*charge+.245*hit,.326*charge-.381*hit)
		else:
			hand += Vector3(0,.286*charge+.253*hit,.231*charge)
		put(ball(Vector3(.163,.127,.188)*bulk),"gold",root,shoulder)
		tube(root,"white",shoulder,elbow,.137*bulk,.097*bulk)
		tube(root,"white",elbow,hand,.139*bulk,.081*bulk)
		tube(root,"gold",elbow.lerp(hand,.68),elbow.lerp(hand,.826),.117*bulk,.112*bulk)
		put(ball(Vector3(.105,.122,.114)*bulk),"white",root,hand)
		if s<0:
			part()
			var gun := joint("gun%d" % int(s),shoulder+Vector3(.17*s,.241,-.071),root)
			gun.rotation_degrees = Vector3(17-17*charge-28*hit,s*(10-10*charge-8*hit),0)
			var length := 2.117
			var radius := .216
			tube(gun,"gold",Vector3(0,-.271,.072),Vector3.ZERO,.119,.146)
			tube(gun,"steel",Vector3(0,0,-.565),Vector3(0,0,-.42),radius*.67,radius)
			tube(gun,"white",Vector3(0,0,-.42),Vector3(0,0,.364),radius,radius)
			tube(gun,"gold",Vector3(0,0,.313),Vector3(0,0,.449),radius*1.056,radius*.87)
			tube(gun,"night",Vector3(0,0,.439),Vector3(0,0,length),radius*.724,radius*.546)
			tube(gun,"steel",Vector3(0,0,length-.284),Vector3(0,0,length),radius*.835,radius*.834)
			tube(gun,"gold",Vector3(0,0,length-.067),Vector3(0,0,length+.028),radius*.877,radius*.877)
			tube(gun,"dark",Vector3(0,0,length+.025),Vector3(0,0,length+.042),radius*.648,radius*.648)
			if hit>.4:
				var tip := Vector3(0,0,length+.04)
				path(gun,"sun",[tip,tip+Vector3.BACK*.15,tip+Vector3.BACK*.843*hit],[radius*.54,radius*.943,.003])
				put(ball(Vector3.ONE*radius*.832),"light",gun,tip+Vector3.BACK*.155)
				jewel(gun,"light",tip+Vector3.BACK*.15,radius*1.76,radius*1.72,27)
	var mantle := joint("mantle",Vector3(0,chest-.036,-.145),body)
	mantle.rotation_degrees.x = 9+run*16+wave*3+hit*18
	for s: float in [-1,1]:
		part()
		var panel := joint("panel%d" % int(s),Vector3.ZERO,mantle)
		panel.rotation_degrees.z = s*(10+charge*19-hit*8+wave*2)
		for i in 2:
			var a := Vector3(s*span*.61,0,-.064)
			var b := Vector3(s*(.215+i*.292),-.681+i*.133,-.251)
			var end := Vector3(s*(.227+i*.503),-1.45+i*.125,-.43-i*.132)
			path(panel,"wing" if i==1 else "night",[a,b,end,end+Vector3(.072*s,-.162,-.053)],[.202,.296,.256,.005],.423)
			path(panel,"gold",[a,b+Vector3(.229*s,0,.106),end+Vector3(.201*s,0,.081)],[.056,.042,.043])
			var mark := b.lerp(end,.612)
			jewel(panel,"sun" if i!=1 else "star",mark+Vector3(0,0,.119),.082,.137,13*s)
			jewel(panel,"star" if i!=1 else "sun",mark+Vector3(0,0,-.132),.086,.139,13*s)
	for s: float in [-1,1]:
		part()
		var satellite := joint("satellite%d" % int(s),hip+Vector3(s*(1.227-.503*charge+.481*hit),1.023+.145*s*wave+.595*charge-.446*hit,-.623+.414*hit),root)
		satellite.rotation_degrees = Vector3(12,13*s,19*s)
		arc(satellite,.238,.033)
		path(satellite,"gold",[Vector3(0,-.354,0),Vector3.ZERO,Vector3(0,.349,0)],[.003,.156,.004])
		put(ball(Vector3(.131,.131,.081)),"light",satellite,Vector3(0,0,.113))
