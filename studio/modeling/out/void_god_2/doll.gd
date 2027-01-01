extends FineFoe
## 외우주 · 이름 없는 공허 신 · 뜬 눈
func room() -> Vector2:
	return Vector2(3.52,4.96)

func _palette() -> void:
	colors.resize(32)
	var ink := "0d0b18 fffef6 e1e7ff 999ecb 606999 292955 151533 514d90 383569 191631 ffffff fff0d5 d4bfae 977f95 ebbfff b696ff 7756bb 9386d2 6761a3 413e78 100e21".split(" ")
	for i in ink.size():
		colors[i+1] = Color.html(ink[i])
	tones = {"veil":[8,6,7],"fold":[9,10,21],"rim":[18,19,20],"night":[6,7,21],
		"porcelain":[2,3,4],"light":[11,2,3],"star":[11,11,11],"ivory":[12,13,14],
		"iris":[15,16,17],"pupil":[21,21,21],"stone":[4,5,8]}
	deeper = {2:4,3:4,4:5,5:6,6:7,7:21,8:6,9:7,10:21,12:14,13:14,14:7,15:17,16:17,18:20,19:20,20:7}
	weights = {11:2.0,2:1.4,12:1.5,15:2.0,16:2.0}

func tier(j:Node3D,t:String,rows:Array,sides:=10) -> void:
	var rings := []
	for r:Array in rows:
		rings.append([Vector3(r[0],r[1],r[2]),Vector2(r[3],r[4])])
	put(loft(rings,0,360,sides),t,j)

func slab(j:Node3D,t:String,p:Vector3,x:float,y:float,d:float) -> void:
	put(plate([Vector2(-x,y),Vector2(x,y),Vector2(x,-y),Vector2(-x,-y)],d,.027,.024),t,j,p)

func _build(action:String,n:int) -> void:
	var wave := sin(turn) if action in ["idle","run"] else 0.0
	var run := 1.0 if action=="run" else 0.0
	var wind:float = [.27,.68,1.0][n] if action=="windup" else 0.0
	var hit:float = [1.0,.7,.23][n] if action=="strike" else 0.0
	var body := joint("mantle",Vector3(0,.067*wave-.147*wind+.217*hit,.223*hit))
	var trail := -.65*run-.252*hit
	var flare := .58*hit-.145*wind
	tier(body,"fold",[[0,.64,trail,0,0],[0,1.33,trail*.45,.421,.374],[0,2.18,0,.734,.451],[0,2.55,0,.552,.352],[0,2.732,0,0,0]])
	for s:int in [-1,1]:
		var edge := .984+flare+.067*s*wave
		tier(body,"veil",[[s*edge,.372,trail-.48,0,0],[s*(edge-.233),.832,trail-.23,.253,.255],[s*(.432+.26*flare),1.67,0,.304,.362],[s*.588,2.27,0,.324,.387],[s*.346,2.619,0,0,0]],8)
		tier(body,"fold",[[s*(.403+flare*.74),.272,trail+.16,0,0],[s*(.318+flare*.48),.93,trail*.61+.19,.27,.235],[s*.294,1.891,.188,.331,.263],[s*.56,2.295,.081,.262,.28],[s*.308,2.62,0,0,0]],8)
		tier(body,"porcelain",[[s*(edge-.187),.47,trail-.015,0,0],[s*(edge-.366-.148*hit),.96,trail*.74+.045,.104,.19],[s*(.474+.25*flare),1.52,.11,.085,.173],[s*.505,2.071,.065,0,0]],6)
		tier(body,"light",[[s*(.41+flare*.58),.655,trail-.38,0,0],[s*.283,1.172,trail*.53-.267,.122,.159],[s*.226,1.876,-.316,0,0]],6)
	tier(body,"light",[[0,.689,trail+.188,0,0],[0,1.116,trail*.62+.16,.142,.229],[0,1.813,.351,.102,.16],[0,2.302,.444,0,0]],8)
	tier(body,"veil",[[0,1.355,trail*.36+.218,0,0],[0,2.148,.057,.686,.496],[0,2.399,0,.916,.462],[0,2.635,0,.407,.329],[0,2.688,0,0,0]],8)
	part()
	var frame := joint("frame",Vector3(0,3.116,.025),body)
	frame.rotation_degrees.x = -7+11*wind-6*hit
	for s:int in [-1,1]:
		for k:int in [-1,1]:
			var corner := joint("shard%d_%d" % [s,k],Vector3(s*(.582+.097*hit),k*(.565+.053*hit),0),frame)
			corner.rotation_degrees = Vector3(k*11,s*16,s*k*(9+9*hit))
			slab(corner,"veil",Vector3(-.139*s,0,0),.249,.088,.334)
			slab(corner,"veil",Vector3(0,-.17*k,0),.088,.262,.334)
			slab(corner,"porcelain",Vector3.ZERO,.087,.087,.406)
			slab(corner,"stone",Vector3(0,-.405*k,0),.092,.037,.353)
	slab(frame,"night",Vector3(0,0,-.109),.474,.458,.213)
	# 세로로 선 눈이라 양쪽에서 중심선을 향해 닫힌다.
	var open := 1.0-.99*wind+.54*hit
	if action=="idle":
		open = [1.0,.85,.48,.82][n]
	var eye := joint("eye",Vector3(0,0,.656),frame)
	eye.scale = Vector3(1.405*open,1.302,1.36)
	if open>.05:
		tier(eye,"light",[[0,-.431,0,0,0],[0,-.227,0,.183,.127],[0,0,0,.239,.191],[0,.225,0,.183,.127],[0,.431,0,0,0]],16)
		put(ball(Vector3(.135,.19,.089)),"iris",eye,Vector3(0,0,.147))
		put(ball(Vector3(.041,.135,.029)),"pupil",eye,Vector3(0,0,.224))
		put(ball(Vector3.ONE*.047),"star",eye,Vector3(-.05,.081,.241))
	else:
		slab(frame,"rim",Vector3(0,0,.656),.017,.58,.069)
	# 끊어진 세 기둥. 양옆 둘은 중심에서 조금씩 기울어진다.
	for s:int in [-1,0,1]:
		part()
		var pillar := joint("pillar"+str(s),Vector3(.5*s,3.94+.026*s*wave,-.156*abs(s)+.032*s),body)
		pillar.rotation_degrees.z = -s*(12+13*hit-7*wind)
		var h := .386-.111*absf(s)
		var shape := [Vector2(-.118,.075),Vector2(.015,0),Vector2(.116,.069),Vector2(.116,h-.096),Vector2(-.021,h-.177),Vector2(-.118,h-.131)]
		put(plate(shape,.208,.022,.024),"porcelain",pillar)
		var cap := [Vector2(-.118,h-.036),Vector2(-.019,h-.078),Vector2(.116,h+.013),Vector2(.116,h+.073),Vector2(-.118,h+.073)]
		put(plate(cap,.208,.014,.017),"light",pillar)
	part()
	for p:Vector3 in [Vector3(-.386,2.221,.431),Vector3(.254,2.037,.497),Vector3(.47,1.419,.353+.31*trail),Vector3(-.326,1.487,-.35+.39*trail),Vector3(.392,2.09,-.381),Vector3(.752,2.288,.226)]:
		put(ball(Vector3.ONE*.043),"star",body,p)
	for s:int in [-1,1]:
		part()
		var little := joint("watcher"+str(s),Vector3((.563+.285*hit)*s,1.179,.243+trail*.49),body)
		little.rotation_degrees.y = s*26
		_watch(little,hit,wind)
		var drift := sin(turn+s*1.29) if action in ["idle","run"] else 0.0
		var pos := Vector3(s*(1.526+.032*wave),1.321+.167*drift,.791+.104*s-.133*run)
		pos = pos.lerp(Vector3(.364*s,3.37,1.428),wind).lerp(Vector3(2.38*s,1.665,.656),hit)
		var palm := joint("hand"+str(s),pos,body)
		palm.rotation_degrees = Vector3(16+7*drift-14*wind-17*hit,-s*(19+127*wind-21*hit),s*(17+5*drift-17*wind-120*hit))
		_hand(palm,s,wind,hit)

		part()
		var high := Vector3(s*(1.366-.062*wave),3.015-.165*drift,-.657)
		high = high.lerp(Vector3(.972*s,3.52,.688),wind).lerp(Vector3(2.415*s,3.581,-.214),hit)
		var other := joint("upper"+str(s),high,body)
		other.rotation_degrees = Vector3(8,-s*27,s*(-17-24*hit+61*wind))
		other.scale = Vector3.ONE*.866
		_hand(other,s,wind,hit)

	var center := joint("center",Vector3(0,1.55,.493+.22*trail),body)
	center.scale = Vector3.ONE*1.22
	_watch(center,hit,wind)

func _watch(j:Node3D,hit:float,wind:float) -> void:
	j.scale.x *= 1.0+.31*hit-.35*wind
	put(ball(Vector3(.149,.223,.121)),"night",j)
	put(ball(Vector3(.112,.185,.094)),"light",j,Vector3(0,0,.055))
	put(ball(Vector3(.064,.096,.041)),"iris",j,Vector3(0,0,.133))
	put(ball(Vector3(.027,.068,.019)),"pupil",j,Vector3(0,0,.167))

func _hand(j:Node3D,s:int,wind:float,hit:float) -> void:
	tier(j,"rim",[[0,-.415,0,0,0],[0,-.284,0,.239,.162],[0,.042,0,.357,.206],[0,.227,0,.308,.141],[0,.29,0,0,0]],8)
	for k:int in [-1,0,1]:
		var x := .207*k
		var length := .696-.117*absf(k)
		var a := Vector3(x,.131,.018)
		var b := Vector3(x*1.19,.391,.062)
		var c := Vector3(x*(1.48+.35*hit-.21*wind),length,.145-.092*hit)
		_digit(j,a,b,c,.097)
	_digit(j,Vector3(-s*.188,-.105,.046),Vector3(-s*.417,.04,.094),Vector3(-s*(.515+.123*hit),.31,.175),.112)

func _digit(j:Node3D,a:Vector3,b:Vector3,c:Vector3,r:float) -> void:
	put(rope([a,b,b.lerp(c,.365)],[r,r*.9,r*.8],1.0,Vector3.BACK),"rim",j)
	put(rope([b.lerp(c,.21),b.lerp(c,.74),c],[r*.947,r*.807,.016],1.0,Vector3.BACK),"ivory",j)
