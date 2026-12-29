extends TallHero
## 보든 · 생방송
func _palette() -> void:
	colors.resize(32)
	var inks := "0d0b18 ff7237 d63c22 8d2120 69748b 414962 252538 ffc48e cd845c 512c29 c4ad76 89734e 514235 bc7845 794539 422932 e4edff aab1c6 656780 76faff 129dff 1553bf 593727 ffd040".split(" ")
	for i in inks.size():
		colors[i+1] = Color.html(inks[i])
	tones = {"patch":[19,5,6],"hair":[2,3,4],"light":[2,2,3],"cloth":[5,6,7],"dark":[6,7,7],
		"skin":[8,8,9],"second":[11,12,13],"hide":[14,15,16],"white":[17,17,18],
		"metal":[17,18,19],"accent":[20,21,22],"bright":[20,20,21],"gem":[24,24,24],"ink":[7,1,1]}
	deeper = {2:4,3:4,4:7,5:7,6:7,7:1,8:9,9:10,11:13,12:13,13:16,14:16,15:16,16:1,17:19,18:19,19:7,20:22,21:22,22:7}
	weights = {17:1.35,20:1.6,21:1.6,24:1.5}

# 단면의 높이와 두 반지름
func tube(j:Node3D,t:String,rows:Array,at:=Vector3.ZERO,arc:=Vector2(0,360),bias:=0.0) -> void:
	var rings := []
	for r:Array in rows:
		rings.append([Vector3(0,r[0],0),Vector2(r[1],r[2])])
	put(loft(rings,arc.x,arc.y,16),t,j,at,Vector3.ZERO,bias)

func orb(j:Node3D,t:String,p:Vector3,r:Vector3,bias:=0.0) -> void:
	put(ball(r),t,j,p,Vector3.ZERO,bias)

func box(j:Node3D,t:String,p:Vector3,r:Vector3,rot:=Vector3.ZERO) -> void:
	put(plate([Vector2(-r.x,r.y),Vector2(r.x,r.y),Vector2(r.x,-r.y),Vector2(-r.x,-r.y)],2*r.z,.009,.005),t,j,p,rot)

func rest() -> Dictionary:
	return {"shield":Vector3(0,32,0),"body":Vector3(1,-5,0),"head":Vector3(-23,5,0),"arm_r":Vector3(-14,0,-28),"fore_r":-42,"wrist":Vector3.ZERO,
		"arm_l":Vector3(-9,0,27),"fore_l":-39}

func frame(action:String,n:int,count:int) -> Dictionary:
	if action=="idle":
		return {"lift":.012*sin(TAU*n/count)-.012}
	var p := super(action,n,count)
	match action:
		"slash_a","slash_b","smash":
			var hard := action=="smash"
			var t := n-(2 if hard else 1)
			var recoil := 34 if hard else (21 if action=="slash_b" else 12)
			p = _lunge({},[.3,.57,1.01,.81,.55][t+2])
			p.body = Vector3([10,7,9,-recoil*.43,6][t+2],[4,12,29,21,11][t+2],0)
			p.head = Vector3(-22-p.body.x,-p.body.y,0)
			p.arm_r = Vector3([-27,-49,-90,-83,-42][t+2],-24,-12)
			p.fore_r = [-51,-37,0,-recoil,-36][t+2]
			p.arm_l = Vector3(-15,0,32)
			p.fore_l = -59
			if t==0:
				p.aim = true
			if t==1:
				p.wrist = Vector3(-recoil*.38,0,0)
		"leap":
			p = {"shift":Vector3(0,0,[-.21,-.55][n]),"lift":[.166,.084][n],"body":Vector3(-24,9,8),"head":Vector3(6,-6,0),
				"arm_r":Vector3(-27,0,[-104,-51][n]),"fore_r":-28,"arm_l":Vector3(-22,0,[54,113][n]),"fore_l":-21,"shield":Vector3(0,61,17),
				"leg_r":Vector3([-53,-17][n],0,-12),"shin_r":58,"leg_l":Vector3([-14,-63][n],0,11),"shin_l":44}
		"throw":
			p = _lunge({"arm_l":Vector3([-38,-95,-71][n],-15,16),"fore_l":[-74,-12,-35][n],"arm_r":Vector3(12,0,-26),"fore_r":-42,
				"shield":Vector3(76,0,0),"drone":n+1},.66)
		"burst":
			p = {"body":Vector3([7,-9,-13,-4][n],11,0),"head":Vector3(-26,-10,0),"arm_l":Vector3(-62,-36,6),"fore_l":-89,"shield":Vector3(51,72,20),
				"arm_r":Vector3(-18,0,[-36,-62,-95,-65][n]),"fore_r":-27,"lift":.025*n}
		_:
			p.wrist = Vector3.ZERO
	return p


func _dress(_variant:Variant) -> void:
	# 뼈대 전체를 발바닥 기준으로 맞춘다.
	joints.hip.scale = Vector3.ONE*0.93
	joints.hip.position *= 0.93
	if pose.get("aim",false):
		joints.arm_r.basis = _world(joints.body).basis.orthonormalized().inverse()*Basis(Vector3.RIGHT,-PI/2)
	var body:Node3D = joints.body
	part()
	tube(body,"cloth",[[-.126,.248,.196],[.058,.27,.232],[.22,.257,.203],[.417,.247,.181],[.493,.215,.154],[.55,.104,.096]])
	tube(body,"skin",[[.435,.074,.075],[.61,.066,.065]])
	for s:int in [-1,1]:
		var side := "r" if s<0 else "l"
		var leg:Node3D = joints["leg_"+side]
		var shin:Node3D = joints["shin_"+side]
		var arm:Node3D = joints["arm_"+side]
		var fore:Node3D = joints["fore_"+side]
		var hand:Node3D = joints["hand_"+side]
		part()
		tube(leg,"second",[[.035,.1,.102],[-.23,.123,.133],[-.423,.096,.104]])
		tube(shin,"second",[[.032,.078,.084],[-.12,.075,.079],[-.347,.054,.064]])
		orb(shin,"hide",Vector3(0,-.352,.04),Vector3(.105,.067,.154))
		part()
		tube(arm,"cloth",[[.059,.049,.05],[0,.14,.142],[-.278,.098,.106]])
		tube(fore,"cloth",[[.035,.102,.1],[-.258,.074,.078]])
		orb(arm,"patch",Vector3(.085*s,-.06,-.039),Vector3(.058,.066,.078))
		tube(arm,"second",[[-.112,.13,.129],[-.17,.128,.124]])
		tube(fore,"second",[[-.153,.092,.09],[-.204,.082,.085]])
		box(leg,"second",Vector3(.092*s,-.228,.014),Vector3(.063,.106,.084))
		box(leg,"hide",Vector3(.104*s,-.16,.015),Vector3(.061,.023,.089))
		tube(shin,"hide",[[-.191,.104,.107],[-.362,.094,.113]])
		tube(shin,"second",[[-.205,.11,.111],[-.25,.108,.11]])
		orb(hand,"skin",Vector3(0,-.029,0),Vector3(.066,.078,.061),.4)
	
	part()
	orb(joints.head,"skin",Vector3(0,.194,0),Vector3(.217,.214,.2),.73)
	_face(joints.head)
	_pistol()

func _face(h:Node3D) -> void:
	eyes(10,1,23,Vector3(.076,.185,.193))
	for m:Dictionary in stamps:
		m.least = .21
		m.deep = .16
		var s:int = m.dots[1][0]
		if not pose.shut:
			m.dots = [[0,-2,10],[s,-2,10],[2*s,-3,10],[0,0,1],[s,0,1],[0,1,10],[s*2,0,18]]
	orb(h,"hide",Vector3(0,.097,.041),Vector3(.193,.117,.165))
	orb(h,"skin",Vector3(0,.226,.051),Vector3(.205,.154,.158),.35)
	orb(h,"skin",Vector3(0,.161,.202),Vector3(.053,.048,.049),.2)
	box(h,"hide",Vector3(0,.11,.204),Vector3(.09,.021,.019))
	box(h,"skin",Vector3(0,.078,.195),Vector3(.064,.016,.013))
	part()
	orb(h,"hide",Vector3(0,.215,-.081),Vector3(.218,.187,.151))
	tube(h,"hair",[[.296,.235,.222],[.39,.224,.209],[.474,.142,.141],[.494,.001,.001]])
	orb(h,"hair",Vector3(0,.317,.199),Vector3(.217,.038,.173))
	orb(h,"light",Vector3(0,.496,0),Vector3(.035,.024,.035))

	for s in [-1,1]:
		var p := Vector3(.221*s,.193,0)
		orb(h,"ink",p,Vector3(.073,.118,.106))
		orb(h,"metal",p+Vector3(.049*s,0,0),Vector3(.038,.092,.088))
		orb(h,"hair",p+Vector3(.078*s,0,0),Vector3(.022,.057,.056))
		orb(h,"bright",p+Vector3(.062*s,-.072,.039),Vector3(.023,.023,.022))
	put(rope([Vector3(-.24,.238,0),Vector3(-.217,.386,0),Vector3(-.131,.469,0),Vector3(0,.49,0),Vector3(.131,.469,0),Vector3(.217,.386,0),Vector3(.24,.238,0)],[.028,.027,.026,.024,.026,.027,.028],1,Vector3.BACK),"dark",h)
	put(rope([Vector3(.266,.159,.062),Vector3(.207,.078,.157),Vector3(.13,.063,.225)],[.019,.022,.02]),"ink",h)
	orb(h,"ink",Vector3(.105,.079,.247),Vector3(.053,.035,.04))

	var b:Node3D = joints.body
	tube(b,"second",[[.447,.256,.19],[.092,.284,.249],[-.109,.26,.214]],Vector3.ZERO,Vector2(-24,24))
	tube(b,"second",[[.305,.263,.215],[.266,.266,.214]],Vector3.ZERO,Vector2(61,299))
	tube(b,"cloth",[[.499,.236,.116],[.384,.204,.139],[.274,.061,.082]],Vector3(0,0,-.171),Vector2(0,360),.25)
	for s in [-1,1]:
		box(b,"dark",Vector3(.159*s,.019,.166),Vector3(.069,.094,.047))
		box(b,"second",Vector3(.16*s,.079,.208),Vector3(.076,.018,.017))
		box(b,"patch",Vector3(.15*s,.176,-.145),Vector3(.082,.046,.017),Vector3(0,-24*s,28*s))
	# 등판과 팔 윗면의 큰 얼룩
	put(plate([Vector2(-.19,.127),Vector2(-.075,.189),Vector2(.035,.157),Vector2(.128,.214),Vector2(.164,.129),Vector2(-.057,.044)],.039),"patch",b,Vector3(0,0,-.203))
	put(plate([Vector2(-.091,-.04),Vector2(.068,.069),Vector2(.177,.031),Vector2(.068,-.077)],.036),"dark",b,Vector3(0,0,-.216))
	box(b,"dark",Vector3(.168,.395,.173),Vector3(.073,.096,.048))
	orb(b,"hair",Vector3(.168,.426,.223),Vector3(.04,.04,.021))
	box(b,"bright",Vector3(.168,.348,.236),Vector3(.055,.028,.014))
	box(b,"accent",Vector3(-.158,.326,.163),Vector3(.062,.023,.023))

func _pistol() -> void:
	part()
	var h:Node3D = joints.hand_r
	# 총구는 손의 -Y, 탄창은 -Z 쪽
	box(h,"dark",Vector3(0,-.022,.03),Vector3(.041,.069,.105))
	box(h,"cloth",Vector3(0,-.137,.138),Vector3(.061,.247,.07))
	box(h,"metal",Vector3(0,-.156,.195),Vector3(.057,.155,.014))
	tube(h,"ink",[[-.346,.048,.048],[-.475,.048,.048]],Vector3(0,0,.147))
	tube(h,"metal",[[-.428,.052,.052],[-.461,.052,.052]],Vector3(0,0,.147))
	box(h,"dark",Vector3(0,-.229,-.061),Vector3(.047,.052,.163),Vector3(-9,0,0))
	box(h,"second",Vector3(0,-.248,-.212),Vector3(.053,.057,.025))
	box(h,"ink",Vector3(-.072,-.293,.135),Vector3(.052,.068,.047))
	box(h,"bright",Vector3(-.119,-.315,.141),Vector3(.016,.032,.028))

	part()
	var sh:Node3D = joints.shield
	sh.position.y -= .049
	orb(sh,"metal",Vector3(0,0,.086),Vector3(.277,.277,.059))
	orb(sh,"dark",Vector3(0,0,.117),Vector3(.235,.235,.058))
	orb(sh,"patch",Vector3(0,0,.15),Vector3(.189,.189,.049))
	orb(sh,"metal",Vector3(0,0,.177),Vector3(.098,.098,.071))
	if pose.get("drone",0)>0:
		var d := joint("drone",Vector3(.32,1.36+.09*pose.drone,.27+.227*pose.drone))
		box(d,"dark",Vector3.ZERO,Vector3(.114,.059,.069))
		box(d,"accent",Vector3(0,0,.068),Vector3(.058,.031,.016))
		for s in [-1,1]:
			orb(d,"metal",Vector3(.153*s,.044,0),Vector3(.099,.024,.084))
	box(sh,"hide",Vector3(-.04,-.046,.009),Vector3(.052,.107,.048))

