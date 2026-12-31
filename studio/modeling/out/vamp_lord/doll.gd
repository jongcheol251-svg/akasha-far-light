extends FineFoe
## 로렌츠 · 법무이사

func room() -> Vector2:
	return Vector2(2.24,3.34)

func _palette() -> void:
	colors.resize(32)
	var list := ["0d0b18","42495f","222638","121422","636d88","38435f","222940",
		"efeff5","b5c1d5","7986a5","fff7ee","f1d6ce","c28f97","ff5966","b22243","651c35",
		"ffffff","ffefad","d39b51","815038","ff1740","dce4f4","515e7a"]
	for i in list.size():
		colors[i+1] = Color.html(list[i])
	tones = {"black":[2,3,4],"pants":[5,6,7],"coat":[8,9,10],"skin":[11,12,13],
		"wine":[14,15,16],"blood":[14,21,15],"white":[17,22,9],"gold":[18,19,20],
		"lining":[10,23,6],"ink":[3,4,4],"spark":[17,17,18]}
	deeper = {2:3,3:4,4:1,5:6,6:7,7:1,8:10,9:10,10:23,11:13,12:13,14:15,15:16,17:9,18:19,19:20,22:10}
	weights = {14:2.0,21:2.0,15:2.0,17:1.35,18:1.7,19:1.5}

func sweep(parent: Node3D, mat: String, path: Array, widths: Array, flat := 1.0) -> void:
	put(rope(path,widths,flat),mat,parent)

func _build(action: String, n: int) -> void:
	var base := joint("base",Vector3.ZERO)
	var hip := Vector3(0,1.11+.014*sin(turn),0)
	var raise := 0.0
	var cast := 0.0
	var stride := 0.0
	var air := 0.0
	var gust := 2.0*sin(turn)
	var tilt := -3.0
	var yaw := -8.0
	match action:
		"run":
			stride = cos(turn)
			air = sin(turn)
			hip.y = 1.0+.068*absf(air)
			gust = 32+6*air
			tilt = 14
			yaw = -6+stride*9
		"windup":
			raise = [.32,.71,1.0][n]
			hip.y = 1.11-.09*raise
			gust = 7*raise
			tilt = -3-9*raise
			yaw = -8-13*raise
		"strike":
			cast = [1.0,.77,.26][n]
			hip = Vector3(0,1.11-.245*cast,.165*cast)
			tilt = -3+43*cast
			yaw = -8+35*cast
			gust = 61*cast
	var torso := joint("torso",hip,base)
	torso.rotation_degrees = Vector3(tilt,yaw,0)
	for s: float in [-1,1]:
		part()
		var thigh := hip+Vector3(.137*s,0,.045*s)
		var foot := Vector3(.205*s,.107,.132*s)
		if action == "run":
			foot = Vector3(.157*s,.107+.338*maxf(0,air*s),.455*stride*s-.082)
		else:
			foot += Vector3(.15*s*raise,0,.28*raise*s+.433*cast*s)
		var delta := foot-thigh
		var bend := Vector3(0,delta.z,-delta.y).normalized()
		var knee := thigh.lerp(foot,.51)+bend*sqrt(maxf(.001,.511*.511-delta.length_squared()*.25))
		sweep(base,"pants",[thigh+Vector3.UP*.08,thigh,knee,knee.lerp(foot,.32),foot],[.084,.138,.098,.106,.079])
		sweep(base,"black",[knee.lerp(foot,.52),foot,foot-Vector3.UP*.08],[.105,.084,.068])
		sweep(base,"lining",[knee.lerp(foot,.52),knee.lerp(foot,.63)],[.109,.109])
		put(ball(Vector3(.101,.085,.185)),"black",base,foot+Vector3(0,-.022,.061),Vector3(0,13*s,0))
	part()
	sweep(torso,"black",[Vector3(0,-.09,0),Vector3(0,.18,0),Vector3(0,.54,0),Vector3(0,.66,0),Vector3(0,.75,0),Vector3(0,.83,0)],
		[.29,.234,.337,.355,.156,.101],.69)
	sweep(torso,"white",[Vector3(0,.34,.19),Vector3(0,.57,.207),Vector3(0,.7,.138),Vector3(0,.8,0)],[.004,.154,.171,.119],.61)
	sweep(torso,"wine",[Vector3(0,.32,.207),Vector3(0,.41,.24),Vector3(0,.63,.277),Vector3(0,.717,.214)],[.004,.062,.048,.061],.69)
	part()
	var head := joint("head",hip+torso.basis*Vector3(0,.815,0),base)
	put(ball(Vector3(.258,.277,.251)),"skin",head,Vector3(0,.254,.018),Vector3.ZERO,.17)
	head.rotation_degrees.x = -5-raise*8+cast*14
	for s: float in [-1,1]:
		put(ball(Vector3(.05,.079,.057)),"skin",head,Vector3(.241*s,.189,.001))
		var eye := joint("eye%d" % int(s),Vector3(.104*s,.206,.25),head)
		eye.rotation_degrees.y = s*22
		var d := int(s)
		var dots := [[-d,-1,1],[0,-1,1],[d,-2,1],[d,-1,1],[2*d,-2,1],[-d,0,15],[0,0,21],[d,0,1],
			[-2*d,1,20],[-d,2,19],[0,2,19],[d,2,19],[2*d,1,20]]
		if s>0:
			dots.append_array([[d,1,17],[2*d,1,17]])
		stamps.append({"node":eye,"least":.27,"deep":.13,"dots":dots})
	part()
	put(ball(Vector3(.301,.267,.258)),"black",head,Vector3(0,.279,-.076))
	put(ball(Vector3(.309,.201,.323)),"black",head,Vector3(0,.414,-.047))
	sweep(head,"black",[Vector3(0,.31,.268),Vector3(0,.449,.203),Vector3(0,.513,-.02),Vector3(0,.483,-.267),Vector3(0,.424,-.406)],[.012,.142,.13,.104,.003],.87)
	for s: float in [-1,1]:
		sweep(head,"black",[Vector3(.225*s,.154,.108),Vector3(.217*s,.349,.119),Vector3(.17*s,.447,-.069),Vector3(.221*s,.371,-.353)],[.007,.086,.13,.003])
	sweep(head,"white",[Vector3(-.111,.346,.226),Vector3(-.149,.441,.247),Vector3(-.154,.555,.112),Vector3(-.132,.597,-.079),Vector3(-.135,.536,-.252)],[.008,.042,.046,.037,.005],.67)
	overcoat(base,hip+torso.basis*Vector3(0,.647,0),raise+.13*cast,gust)

	var right := hip+Vector3(-.724,.44,.425)
	right += Vector3(-.21*sin(raise*PI),0,0)
	right = right.lerp(hip+Vector3(-.457,1.414,.12),raise).lerp(hip+Vector3(-.261,.446,1.361),cast)
	var left := hip+Vector3(.564,.293,.506)+Vector3(.421*raise+.168*cast,.29*raise,-.35*raise-.368*cast)
	if action == "run":
		right += Vector3(0,-.127,.183*stride)
		left += Vector3(0,.034,-.087*stride)
	for s: float in [-1,1]:
		part()
		var shoulder := hip+torso.basis*Vector3(.311*s,.602,.054)
		var elbow := hip+Vector3(-.373,.253,.345) if s<0 else hip+Vector3(.355,.238,.309)
		if s<0:
			elbow = elbow.lerp(hip+Vector3(-.658,.983,.158),raise).lerp(hip+Vector3(-.179,.503,.922),cast)
		else:
			elbow = elbow.lerp(hip+Vector3(.624,.444,.103),raise).lerp(hip+Vector3(.618,.284,-.042),cast)
		var hand := right if s<0 else left
		sweep(base,"white",[shoulder,shoulder.lerp(elbow,.38),elbow,elbow.lerp(hand,.65)],[.112,.121,.098,.085])
		sweep(base,"black",[elbow.lerp(hand,.52),elbow.lerp(hand,.83),hand],[.098,.076,.084])
		sweep(base,"gold",[elbow.lerp(hand,.62),elbow.lerp(hand,.72)],[.1,.094])
		put(ball(Vector3(.109,.069,.113)),"black",base,hand)
		if s<0:
			sweep(base,"black",[hand,hand+Vector3(-.076,.013,.059),hand+Vector3(-.117,.094,.086)],[.077,.077,.044],.69)
			put(ball(Vector3(.049,.093,.045)),"black",base,hand+Vector3(.063,.068,.011),Vector3(0,0,-16))

	ledger(base,left)
	part()
	var orb := right+Vector3(-.048,.308+.069*sin(turn)+.245*raise,.044)
	if action == "strike":
		if n==0:
			for s: float in [-1,0,1]:
				globe(base,right+Vector3(.419*s,.11+.216*s,.441-.272*absf(s)))
	elif action=="windup":
		globe(base,orb)
		if n>=1:
			for s: float in [-1,1]:
				globe(base,orb+Vector3(.395*s,-.231+.032*s,-.298*s))
	else:
		globe(base,orb)

func globe(base: Node3D, pos: Vector3) -> void:
	put(ball(Vector3.ONE*.09),"blood",base,pos)
	put(ball(Vector3.ONE*.024),"spark",base,pos+Vector3(-.034,.05,.062))

func ledger(base: Node3D, hand: Vector3) -> void:
	part()
	var book := joint("ledger",hand+Vector3(0,.158,.105),base)
	book.rotation_degrees = Vector3(23,-18,-5)
	for s: float in [-1,1]:
		var leaf := joint("leaf%d" % int(s),Vector3.ZERO,book)
		leaf.rotation_degrees.y = 24*s
		var center := Vector3(s*.17,0,0)
		var cover := [Vector2(-.176,-.202),Vector2(.176,-.202),Vector2(.176,.202),Vector2(-.176,.202)]
		put(plate(cover,.054),"ink",leaf,center)
		var page := [Vector2(-.154,-.181),Vector2(.154,-.181),Vector2(.154,.181),Vector2(-.154,.181)]
		put(plate(page,.072),"white",leaf,center+Vector3(0,0,-.06))
		if s>0:
			var ring := PackedVector3Array()
			var sizes := PackedFloat32Array()
			for i in 17:
				var a := i*TAU/16
				ring.append(center+Vector3(.094*cos(a),.108*sin(a),.039))
				sizes.append(.026)
			put(rope(ring,sizes,1,Vector3.FORWARD),"gold",leaf,Vector3.ZERO,Vector3.ZERO,.21)
	sweep(book,"black",[Vector3(0,-.204,0),Vector3(0,.204,0)],[.047,.047])

func overcoat(base: Node3D, pivot: Vector3, spread: float, gust: float) -> void:
	part()
	var coat := joint("coat",pivot,base)
	coat.rotation_degrees.x = gust
	var rows := []
	for spec: Array in [[.134,.16,.14,0],[.056,.48,.254,0],[-.086,.5,.292,-.013],[-.68,.5,.34,-.096],[-1.31,.565,.408,-.18],[-1.39,.57,.41,-.19]]:
		var t := maxf(0,-spec[0]/1.39)
		rows.append([Vector3(0,spec[0]+spread*t*.91,spec[3]),Vector2(spec[1]+spread*t*.99,spec[2])])
	put(loft(rows.slice(0,5),55,305,28),"coat",coat)
	put(loft([[Vector3(0,.065,-.082),Vector2(.38,.202)],[Vector3(0,-.189,-.117),Vector2(.507,.266)],[Vector3(0,-.314,-.143),Vector2(.51,.283)]],87,273),"coat",coat)
	put(loft(rows.slice(4),55,305,28),"lining",coat)
	for s: float in [-1,1]:
		var seam := []
		for row: Array in rows:
			seam.append(row[0]+Vector3(s*.819*row[1].x,0,.574*row[1].y))
		sweep(coat,"white",seam,[.022,.063,.067,.052,.05,.045])
		sweep(coat,"coat",[Vector3(.114*s,.166,-.073),Vector3(.28*s,.102,.032),Vector3(.455*s,.02,.018),Vector3(.475*s,-.096,.005)],[.08,.151,.139,.072])
		var sleeve := joint("sleeve%d" % int(s),Vector3(.437*s,0,0),coat)
		sleeve.rotation_degrees = Vector3(20,0,s*(6+71*spread))
		sweep(sleeve,"coat",[Vector3(0,.082,0),Vector3.ZERO,Vector3(0,-.41,0),Vector3(0,-.82,0)],[.05,.14,.115,.127])
		sweep(sleeve,"lining",[Vector3(0,-.765,0),Vector3(0,-.85,0),Vector3(0,-.85,0)],[.137,.137,.001])
