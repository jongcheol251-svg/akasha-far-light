extends FineFoe
## 갈라진 심장 · 아카샤

func room() -> Vector2:
	return Vector2(2.79,3.49)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fffef6 e1e7ff 999ecb 606999 292955 151533 fff7ac fac859 ad6937 ffffff a8ffdc 32dfb1 128381 4b4a98 373377 746ada 97adfa".split(" ")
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
	var hip := Vector3(0,1.1+wave*.023,0)
	var lean := 8.0
	var yaw := 0.0
	hip += Vector3(0,.064*run*absf(wave)-.079*run-0.138*charge-0.34*hit,0.18*hit)
	lean += 14*run-18*charge+24*hit
	yaw += 8*step+0*charge+0*hit
	var body := joint("body",hip,root)
	body.rotation_degrees = Vector3(lean,yaw,0)
	var chest := 0.756
	var span := 0.584
	for s: float in [-1,1]:
		part()
		var a := hip+Vector3(span*.48*s,0,0)
		var f := Vector3(0.44*s,.113,-0.09*s)
		f += Vector3(.194*s*charge+.142*s*hit,.253*run*maxf(0,s*wave),-.427*s*step-.206*s*charge-.349*s*hit)
		var knee := a.lerp(f,.51)+Vector3(.067*s,0,.164)
		knee.z += .119*charge+.166*hit+.126*run
		var size := 1.46
		tube(root,"white",a,knee,.155*size,.099*size)
		path(root,"white",[knee+Vector3.UP*.083,knee,knee.lerp(f,.25),f],[.074*size,.135*size,.141*size,.078*size])
		tube(root,"gold",f,f.lerp(knee,.206),.095*size,.123*size)
		put(ball(Vector3(.112*size,.111,.189*size)),"white",root,f+Vector3(0,-.002,.054))
	part()
	path(body,"white",[Vector3(0,-.145,0),Vector3.ZERO,Vector3(0,.166,0),Vector3(0,chest*.77,0),Vector3(0,chest,0),Vector3(0,chest+.166,0)],
		[span*.61,span*.79,span*.58,span*.965,span,.128],.73)
	var head := joint("head",hip+body.basis*Vector3(0,chest+0.386,.04),root)
	part()
	head.rotation_degrees.x = -lean*.39+hit*6
	put(ball(Vector3(.276,.321,.267)),"white",head)
	put(ball(Vector3(.213,.249,.166)),"light",head,Vector3(0,-.048,.135))
	for s: float in [-1,1]:
		tube(head,"white",Vector3(.168*s,.056,-.09),Vector3(.31*s,.361,-.203),.123,.003,6)
		tube(body,"gold",Vector3(.054*s,chest*.45,span*.545),Vector3((span+.055)*s,chest+.076,-.05),.043,.079)
	var crown := joint("crown",Vector3(0,.326,0),head)
	crown.rotation_degrees.x = 64
	arc(crown,.448,.042)
	for s: float in [-1,1]:
		jewel(head,"gold",Vector3(.421*s,.368,.087),.092,.161,-s*28)
	jewel(head,"sun",Vector3(0,.321,.223),.129,.221)
	tube(body,"night",Vector3(0,.52,.293),Vector3(0,.52,.454),.34,.305,8)
	for s: float in [-1,1]:
		path(body,"steel",[Vector3(s*.037,.134,.229),Vector3(s*.274,.44,.403),Vector3(s*.22,.69,.391),Vector3(s*.083,.882,.167)],[.02,.109,.086,.006])
	put(ball(Vector3(.203,.253,.146)),"accent",body,Vector3(0,.52,.456))
	jewel(body,"glow",Vector3(0,.536,.577),.192,.29)
	jewel(body,"light",Vector3(0,.536,.614),.087,.146)
	for s: float in [-1,1]:
		part()
		var shoulder := hip+body.basis*Vector3(span*s,chest-.051,0)
		var elbow := shoulder+Vector3(.127*s,-.382,-.072)
		var hand := elbow+Vector3(.087*s,-.324,.244)
		var bulk := 1.45
		elbow += Vector3(.145*s,.004,.088)
		hand += Vector3(.147*s,-.025,.163)
		elbow.z += .143*step*s
		hand.z += .259*step*s
		elbow += Vector3(.247*s*charge,.388*charge,-.291*charge+.168*hit)
		hand += Vector3((.515*charge-.296*hit)*s,.765*charge+.112*hit,-.563*charge+.562*hit)
		put(ball(Vector3(.163,.127,.188)*bulk),"gold",root,shoulder)
		tube(root,"white",shoulder,elbow,.137*bulk,.097*bulk)
		tube(root,"white",elbow,hand,.139*bulk,.081*bulk)
		tube(root,"gold",elbow.lerp(hand,.68),elbow.lerp(hand,.826),.117*bulk,.112*bulk)
		put(ball(Vector3(.105,.122,.114)*bulk),"white",root,hand)
		
		part()
		var gun := joint("gun%d" % int(s),shoulder+Vector3(.184*s,.238,-.071),root)
		gun.rotation_degrees = Vector3(9-48*charge+12*hit,s*(13+18*charge-11*hit),0)
		var length := 1.107
		var radius := .26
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
			path(gun,"sun",[tip,tip+Vector3.BACK*.15,tip+Vector3.BACK*.638*hit],[radius*.54,radius*.943,.003])
			put(ball(Vector3.ONE*radius*.832),"light",gun,tip+Vector3.BACK*.155)
			jewel(gun,"light",tip+Vector3.BACK*.15,radius*1.76,radius*1.72,27)
	var mantle := joint("mantle",Vector3(0,chest-.036,-.145),body)
	mantle.rotation_degrees.x = 9+run*16+wave*3+hit*18
	for s: float in [-1,1]:
		part()
		var panel := joint("panel%d" % int(s),Vector3.ZERO,mantle)
		panel.rotation_degrees.z = s*(26+charge*19-hit*8+wave*2)
		for i in 2:
			var a := Vector3(s*span*.61,0,-.064)
			var b := Vector3(s*(.215+i*.292),-.681+i*.133,-.251)
			var end := Vector3(s*(.227+i*.503),-1.448+i*.125,-.43-i*.132)
			path(panel,"wing" if i==1 else "night",[a,b,end,end+Vector3(.072*s,-.162,-.053)],[.202,.296,.256,.005],.423)
			path(panel,"gold",[a,b+Vector3(.229*s,0,.106),end+Vector3(.201*s,0,.081)],[.056,.042,.043])
			var mark := b.lerp(end,.612)
			jewel(panel,"sun" if i!=1 else "star",mark+Vector3(0,0,.119),.082,.137,13*s)
			jewel(panel,"star" if i!=1 else "sun",mark+Vector3(0,0,-.132),.086,.139,13*s)
	part()
	var orbit := joint("orbit",hip+Vector3(0,-.138+.12*charge,0),root)
	orbit.rotation_degrees = Vector3(79+wave*5-29*charge+8*hit,0,-12)
	orbit.rotate_z(.33)
	arc(orbit,1.218,.037)
	for s: float in [-1,1]:
		jewel(orbit,"sun",Vector3(s*1.218,0,0),.104,.17)
