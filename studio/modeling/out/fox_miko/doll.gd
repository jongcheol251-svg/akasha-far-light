extends FineFoe
## 아키츠 · 여우 무녀

func room() -> Vector2:
	return Vector2(2.48,3.28)

func _palette() -> void:
	colors.resize(32)
	var list := ["0d0b18","fff0a7","e6bd63","ac7344","fffefa","e2e5f0","a0a5bf",
		"435f94","243c6b","141f41","454359","232134","14121e","fff1d5","f3d5a8","bf8b67",
		"5df5db","177f8a","f69286","aa4455","634056","945c39","6d3e35","ede3bf"]
	for i in list.size():
		colors[i+1] = Color.html(list[i])
	tones = {"gold":[2,3,4],"silk":[5,6,7],"blue":[8,9,10],"black":[11,12,13],
		"cream":[14,15,16],"rose":[19,20,21],"wood":[3,22,23],"paper":[5,14,24]}
	deeper = {2:4,3:4,4:23,5:7,6:7,7:11,8:9,9:10,10:1,11:12,12:13,13:1,14:16,15:16,19:20,20:21,24:16}
	weights = {17:2.0,18:2.0,5:1.25,2:1.25,20:1.5}

func sweep(parent: Node3D, mat: String, path: Array, widths: Array, flat := 1.0) -> void:
	put(rope(path,widths,flat),mat,parent)

func _build(action: String, n: int) -> void:
	var lift := .35+.065*sin(turn)
	var lean := 2.0
	var ready := 0.0
	var slam := 0.0
	var drift := 0.0
	var advance := 0.0
	match action:
		"run":
			drift = .87+.13*sin(turn)
			lean = 19*drift
			lift = .398+.065*sin(2*turn)
		"windup":
			ready = [.31,.68,1.0][n]
			lift = .35+.19*ready
			lean = 2-16*ready
		"strike":
			slam = [1.0,.73,.24][n]
			lean = 2+44*slam
			lift = .35-.12*slam
			advance = .235*slam
	var hip := joint("hip",Vector3(0,lift+.84,advance))
	var torso := joint("torso",Vector3.ZERO,hip)
	torso.rotation_degrees.x = lean
	part()
	for s: float in [-1,1]:
		var leg := joint("leg%d" % int(s),Vector3(.126*s,0,0),hip)
		leg.rotation_degrees = Vector3(4*s+drift*29+slam*22,8*s,3*s)
		sweep(leg,"blue",[Vector3.ZERO,Vector3(0,-.34,0),Vector3(0,-.664,0),Vector3(0,-.664,0)],[.139,.161,.209,.002],1.18)
		sweep(leg,"silk",[Vector3(0,-.65,0),Vector3(0,-.78,0)],[.073,.067])
		put(ball(Vector3(.083,.075,.145)),"silk",leg,Vector3(0,-.734,.034),Vector3(24,0,0))
		put(ball(Vector3(.089,.031,.154)),"black",leg,Vector3(0,-.774,.023),Vector3(18,0,0))
	part()
	sweep(torso,"silk",[Vector3(0,-.036,0),Vector3(0,.208,0),Vector3(0,.405,0),Vector3(0,.535,0)],[.183,.185,.249,.084],.72)
	sweep(torso,"blue",[Vector3(0,-.096,0),Vector3(0,.029,0),Vector3(0,.185,0)],[.265,.222,.207],.78)
	sweep(torso,"gold",[Vector3(0,.082,0),Vector3(0,.131,0)],[.223,.22],.788)
	var head := joint("head",torso.basis*Vector3(0,.527,.026),hip)
	part()
	put(ball(Vector3(.243,.233,.236)),"gold",head,Vector3(0,.214,.004))
	head.rotation_degrees.x = -6+slam*24-ready*9
	put(ball(Vector3(.185,.109,.168)),"cream",head,Vector3(0,.117,.113))
	put(ball(Vector3(.108,.073,.132)),"cream",head,Vector3(0,.113,.202))
	put(ball(Vector3(.041,.029,.032)),"black",head,Vector3(0,.135,.326))
	for s: float in [-1,1]:
		sweep(head,"cream",[Vector3(.045*s,.09,.136),Vector3(.148*s,.114,.134),Vector3(.302*s,.146,.083)],[.073,.089,.003],.87)
		var eye := joint("eye%d" % int(s),Vector3(.102*s,.193,.219),head)
		eye.rotation_degrees.y = s*22
		var d := int(s)
		stamps.append({"node":eye,"least":.23,"deep":.14,"dots":[[-d,-1,1],[0,-1,1],[d,-1,1],[2*d,-2,1],[-d,0,18],[0,0,18],[d,0,1],[-d,1,17],[0,1,17],[d,1,18]]})
	part()
	put(ball(Vector3(.278,.198,.264)),"gold",head,Vector3(0,.295,-.036))
	sweep(head,"gold",[Vector3(0,.369,-.105),Vector3(0,.243,-.117),Vector3(0,.044,-.123),Vector3(0,-.076,-.136),Vector3(0,-.076,-.136)],[.205,.277,.302,.27,.004],.7)
	for s: float in [-1,1]:
		sweep(head,"gold",[Vector3(.173*s,.37,.076),Vector3(.228*s,.241,.075),Vector3(.248*s,.061,.061),Vector3(.218*s,-.078,.154)],[.071,.077,.072,.012])
		sweep(head,"gold",[Vector3(.089*s,.4,.105),Vector3(.135*s,.32,.166),Vector3(.205*s,.214,.148)],[.083,.082,.003],.75)
		var mid := Vector3(.228*s,.532,-.031)
		sweep(head,"gold",[Vector3(.128*s,.336,-.029),Vector3(.178*s,.429,-.04),mid],[.116,.127,.087],.66)
		sweep(head,"black",[mid,Vector3(.263*s,.633,-.043),Vector3(.295*s,.694,-.067)],[.087,.05,.003],.66)
		sweep(head,"cream",[Vector3(.164*s,.399,.018),Vector3(.201*s,.48,.04),Vector3(.262*s,.609,.001)],[.055,.057,.002],.51)
	sweep(head,"gold",[Vector3(-.039,.416,.153),Vector3(-.009,.33,.224),Vector3(.042,.214,.252)],[.086,.087,.002],.65)
	part()
	var mask := joint("mask",Vector3(.26,.279,.158),head)
	mask.rotation_degrees = Vector3(-8,44,-27)
	sweep(mask,"silk",[Vector3(0,-.166,.071),Vector3(0,-.078,.042),Vector3(0,.034,0),Vector3(0,.102,-.008),Vector3(0,.113,0)],[.018,.112,.145,.101,.006],.59)
	for s: float in [-1,1]:
		sweep(mask,"silk",[Vector3(.074*s,.058,-.007),Vector3(.102*s,.116,-.013),Vector3(.137*s,.222,-.034)],[.061,.052,.002],.65)
		sweep(mask,"rose",[Vector3(.028*s,-.036,.102),Vector3(.068*s,-.007,.087),Vector3(.121*s,.047,.049)],[.009,.026,.005])
	put(ball(Vector3(.029,.026,.027)),"black",mask,Vector3(0,-.116,.101))
	part()
	for s: float in [-1,1]:
		sweep(torso,"blue",[Vector3(.119*s,.49,.069),Vector3(.088*s,.407,.157),Vector3(-.07*s,.213,.142)],[.038,.037,.022],.6)
		sweep(torso,"silk",[Vector3(0,.255,.185),Vector3(.11*s,.296,.189),Vector3(.142*s,.314,.141)],[.043,.061,.008],.74)
	put(ball(Vector3(.061,.067,.053)),"silk",torso,Vector3(0,.259,.211))
	for s: float in [-1,1]:
		var shoulder := torso.basis*Vector3(.194*s,.406,0)
		var hand := Vector3(.733*s,.347-.093*s,.339)
		hand = hand.lerp(Vector3(.886*s,.237,.112),ready)
		hand = hand.lerp(Vector3(-.36,.286,1.087) if s<0 else Vector3(.811,.415,-.085),slam)
		hand += Vector3(0,.035*sin(turn+s),-.33*drift)
		hand = sleeve(hip,shoulder,hand,s,ready,slam,drift)
		if s<0:
			gohei(hip,hand,ready,slam)
		else:
			charms(hip,hand,ready,slam)
	tails(hip,ready,slam,drift)

func gohei(hip: Node3D, hand: Vector3, ready: float, slam: float) -> void:
	part()
	var rod := joint("gohei",hand+Vector3(0,0,.134),hip)
	rod.rotation_degrees = Vector3(8+114*slam-21*ready,-8*slam,32-24*ready-25*slam)
	sweep(rod,"wood",[Vector3(0,-.219,0),Vector3(0,.775,0)],[.037,.035])
	sweep(rod,"gold",[Vector3(0,.543,0),Vector3(0,.647,0)],[.071,.071])
	for s: float in [-1,1]:
		var paper := joint("paper%d" % int(s),Vector3(0,.63,0),rod)
		paper.rotation_degrees.y = s*18
		var strip := [Vector2(0,0),Vector2(.169,.01),Vector2(.169,-.162),Vector2(.262,-.157),Vector2(.262,-.415),Vector2(.141,-.365),Vector2(.141,-.259),Vector2(.048,-.267),Vector2(.048,-.081),Vector2(0,-.08)]
		for k in strip.size():
			strip[k].x *= s
		put(plate(strip,.056),"paper",paper)

func charms(hip: Node3D, hand: Vector3, ready: float, slam: float) -> void:
	part()
	for i in range(-1,2):
		var slip := joint("talisman%d" % i,hand+Vector3(.041,.019,.16+i*.04),hip)
		slip.rotation_degrees = Vector3(5+18*slam,9,-24+i*41-31*ready)
		put(plate([Vector2(-.067,0),Vector2(.067,0),Vector2(.064,.512),Vector2(-.064,.512)],.032),"paper",slip)
		put(ball(Vector3(.043,.069,.024)),"rose",slip,Vector3(0,.382,.018))

func sleeve(hip: Node3D, shoulder: Vector3, hand: Vector3, s: float, ready: float, slam: float, drift: float) -> Vector3:
	part()
	var delta := hand-shoulder
	var pivot := joint("sleeve%d" % int(s),shoulder,hip)
	pivot.rotation.y = -atan2(delta.z,absf(delta.x))*s
	var width := Vector2(delta.x,delta.z).length()
	var down := 1.36
	var spin := deg_to_rad(s*(56*ready+29*drift+slam*(9 if s<0 else 37)))
	pivot.basis = pivot.basis.rotated(Vector3.BACK,spin)
	pivot.basis = pivot.basis.rotated(Vector3.RIGHT,deg_to_rad(34*drift+slam*(39 if s<0 else 51)))
	hand = shoulder+pivot.basis*Vector3(width*s,delta.y,0)
	var end := width+.051
	var edge := [Vector2(-.059*s,.061),Vector2(s*end,delta.y+.115),Vector2(s*(end+.063),-down),Vector2(s*.184,-down+.017),Vector2(-.043*s,-.18)]
	if s<0:
		edge.reverse()
	put(plate(edge,.211,.072,.048),"silk",pivot,Vector3.ZERO,Vector3.ZERO,.114)
	sweep(pivot,"silk",[Vector3(-.035*s,0,0),Vector3(.081*s,.018,0),Vector3(width*s,delta.y,0)],[.084,.129,.134])
	sweep(pivot,"blue",[Vector3(end*s,delta.y+.112,0),Vector3((end+.063)*s,-down+.008,0)],[.042,.042],2.78)
	put(plate([Vector2(.175*s,-down+.077),Vector2((end+.064)*s,-down+.077),
		Vector2((end+.064)*s,-down),Vector2(.175*s,-down+.014)],.283),"blue",pivot)
	put(ball(Vector3(.079,.082,.078)),"cream",hip,hand+Vector3(0,0,.099))
	return hand

func ray(angle: float) -> Vector3:
	return Vector3(sin(angle),cos(angle),0)

func tails(hip: Node3D, ready: float, slam: float, drift: float) -> void:
	part()
	var fan := joint("fan",Vector3(0,-.294,-.138),hip)
	fan.scale = Vector3(1+.314*ready-.198*slam-.25*drift,.79+.274*ready-.12*slam,1)
	fan.rotation_degrees.x = -19*drift-14*slam
	# 다섯 뿌리에서 가운데 하나, 나머지에서 둘씩 갈라진다.
	for i in range(-2,3):
		var center := 0.0 if i==0 else signf(i)*(absf(i)*52-13)
		var wave := sin(turn+i*.87)
		var angle := deg_to_rad(center*(1+.118*ready-.121*slam)+wave*3)
		var r := ray(angle)
		var tangent := ray(angle+PI/2)
		var length := 1.45+.048*wave-(.052 if i==0 else 0.0)
		var split := r*length*.606+Vector3(0,0,-.564)
		var wide := .298 if i else .23
		put(rope([Vector3.ZERO,r*.36+Vector3(0,0,-.321),r*.647+Vector3(0,0,-.462),split,r*length*.736+Vector3(0,0,-.628)],
			[.129,.205,wide,wide*1.17,.074],.84,tangent),"gold",fan,Vector3.ZERO,Vector3.ZERO,-.17)
		for fork: float in ([0] if i==0 else [-1,1]):
			var tip_angle := angle+deg_to_rad(fork*13)
			var d := ray(tip_angle)
			var edge := ray(tip_angle+PI/2)
			var seam := d*length*.82+Vector3(0,0,-.599)
			var start := split+tangent*fork*.092
			put(rope([start-r*.25,start,d*length*.734+Vector3(0,0,-.605),seam],
				[.116,.192,.217,.177],.95,edge),"gold",fan,Vector3.ZERO,Vector3.ZERO,-.20)
			put(rope([seam,d*length*.931+Vector3(0,0,-.568),d*length*1.036+Vector3(0,0,-.516+.115*absf(i))],
				[.177,.108,.004],.95,edge),"black",fan)
