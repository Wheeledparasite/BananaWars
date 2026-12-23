extends RefCounted
const Art := preload("res://src/Art.gd")
enum { RIFLE, SCATTER, ROCKET, RAIL, KNIFE, SPRAY, MAGNUM, GOO, MORTAR, BANK }
const NAMES := ["Bananikov","Double Split","Bunch Bomb","Long Peel","Peel Hook","Plantain 9","Big Bruiser","Pulp Hose","Lob Star","Bank Shot"]
const COLORS := [Color("ffbe27"),Color("ffd678"),Color("e5ec45"),Color("ffe9ac"),Color("fbf1ad"),Color("ffd442"),Color("ff9029"),Color("e4e736"),Color("ffae5c"),Color("a8ffee")]
const CAPACITY := [22,2,3,5,1,38,6,9,4,14]
const INTERVAL := [.128,.54,.92,1.02,.56,.066,.45,.32,.78,.208]
const RELOAD := [1.38,1.27,1.92,1.7,0.0,1.47,1.59,1.37,1.91,1.35]
const POWER := [1,1,3,2,3,1,2,1,3,2]
const KICK := [.84,2.28,1.67,1.95,.38,.52,2.09,.48,1.96,1.13]
const SOUNDS := ["rifle","scatter","rocket","rail","slash","rifle","scatter","pop","rocket","rail"]
const TONE := [1.0,1.0,1.0,1.0,1.0,1.38,1.26,1.47,.77,1.51]
const SKIN := Color("f2b01e")
const GOLD := Color("ffdc30")
const LIME := Color("8fae2a")
const BROWN := Color("472617")
const BRASS := Color("ae791d")
const STEEL := Color("4a4f5a")
const BLACK := Color("241e16")
const WOOD := Color("874428")
const IVORY := Color("ffe6a8")

# Coordinates in these side profiles are distance along the barrel and height.
static func cut(parent: Node, path: Array, thickness: float, color: Color) -> MeshInstance3D:
	var points := PackedVector2Array(path)
	var tris := Geometry2D.triangulate_polygon(points)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		for n in range(0,tris.size(),3):
			for j in 3:
				var q := points[tris[n+(j if side<0 else 2-j)]]
				st.add_vertex(Vector3(side*thickness*0.5,q.y,-q.x))
	# Clockwise winding on the front side, even for reversed profiles.
	var rev := Geometry2D.is_polygon_clockwise(points)
	for i in points.size():
		var a := points[i]
		var b := points[(i+1)%points.size()]
		for k in [0,1,2,2,1,3]:
			var q := a if k<2 else b
			st.add_vertex(Vector3((1 if rev else -1)*(k%2-0.5)*thickness,q.y,-q.x))
	st.generate_normals()
	return Art.part(parent,st.commit(),Vector3.ZERO,Vector3.ONE,color)

static func tube(parent: Node, at: Vector3, diameter: float, length: float, color: Color) -> void:
	Art.disc(parent,at,diameter,length,color).rotation.x = PI/2

# Tapered, ridged, curved fruit with a dark blossom and stem.
static func banana(parent: Node, pos: Vector3, length: float, curve: float, radius: float, color: Color) -> Node3D:
	var fruit := Art.group(parent,pos)
	var rows := []
	for i in 12:
		var t := i/11.0
		var y := -length*t
		var z := -curve*t*t
		var r := radius*(0.49+0.57*pow(sin(t*PI),0.45))
		var ring := []
		for j in 7:
			var a := j*TAU/7
			ring.append(Vector3(r*cos(a),y-r*sin(a)*t*curve/length,z+r*sin(a)))
		rows.append(ring)
	Art.part(fruit,Art.surface(rows,true),Vector3.ZERO,Vector3.ONE,color)
	Art.disc(fruit,Vector3.UP*radius*0.14,radius*1.07,radius*0.65,LIME,0.83)
	Art.disc(fruit,Vector3(0,-length,-curve),radius*1.18,radius*0.83,BROWN,0.89).rotation.x = 0.33
	Art.oval(fruit,Vector3(0,-length-radius*0.24,-curve),Vector3.ONE*radius,BLACK)
	for side in [-1,1]:
		for i in 3:
			var t := 0.27+i*0.218
			Art.oval(fruit,Vector3(side*radius*0.935,-length*t,-curve*t*t),Vector3(0.011,0.026,0.017),BROWN)
	return fruit

static func bunch(parent: Node, size: float) -> void:
	var rack := Art.group(parent)
	rack.scale = Vector3.ONE*size
	for j in 5:
		var stem := Art.group(rack)
		stem.rotation.y = TAU*j/5.0
		banana(stem,Vector3(0,0.26,-0.05),0.46,-0.12,0.084,SKIN if j%2 else GOLD).rotation.x = 0.66
	Art.disc(rack,Vector3.UP*0.29,0.13,0.172,BROWN,0.6)

static var moulds := {}

## Each gun is assembled once, folded into five moving pieces and stamped out.
static func make_gun(parent: Node, slot: int) -> Node3D:
	if not moulds.has(slot):
		var root := Node3D.new()
		var gun := assemble(root,slot)
		var moving := []
		for id in ["Action","Magazine","Grip","Bolt"]: moving.append(gun.get_node(id))
		Art.bake(gun,moving)
		for piece in moving:
			if piece.get_child_count(): Art.bake(piece)
		for node in gun.find_children("*","",true,false): node.owner=gun
		var mould := PackedScene.new()
		mould.pack(gun)
		moulds[slot]=mould
		root.free()
	var copy: Node3D = moulds[slot].instantiate()
	parent.add_child(copy)
	return copy

static func assemble(parent: Node, slot: int) -> Node3D:
	var gun := Art.group(parent)
	gun.name = NAMES[slot]
	var barrel := Art.group(gun)
	barrel.name = "Action"
	var feed := Art.group(gun)
	feed.name = "Magazine"
	var grip := Art.group(gun)
	grip.name = "Grip"
	var bolt := Art.group(gun)
	bolt.name = "Bolt"
	var reach := 1.33
	if slot != KNIFE:
		# Curved peel stock, olive heel, warm timber cheek rest.
		if slot not in [SPRAY,MAGNUM]:
			cut(gun,[Vector2(-0.57,-0.16),Vector2(-0.61,0.044),Vector2(-0.44,0.126),Vector2(-0.29,0.135),Vector2(-0.08,0.091),Vector2(0.02,0.045),Vector2(-0.08,-0.052),Vector2(-0.296,-0.04)],0.145,WOOD if slot==RIFLE else LIME)
			Art.bevel(gun,Vector3(0,-0.036,0.588),Vector3(0.154,0.214,0.053),BROWN).rotation.x = 0.147
			Art.bevel(gun,Vector3(0,0.093,0.397),Vector3(0.162,0.068,0.289),SKIN).rotation.x = 0.089
		Art.bevel(gun,Vector3(0,-0.127,0.051),Vector3(0.123,0.318,0.136),BROWN).rotation.x = -0.34
		Art.bevel(gun,Vector3(0,0.053,-0.155),Vector3(0.174,0.189,0.568),SKIN)
		Art.bevel(gun,Vector3(0,0.145,-0.155),Vector3(0.186,0.052,0.57),GOLD)
		Art.bevel(gun,Vector3(0,-0.029,-0.186),Vector3(0.185,0.044,0.479),BRASS)
		for side in [-1,1]:
			Art.box(gun,Vector3(side*0.09,0.084,-0.177),Vector3(0.012,0.047,0.343),STEEL)
			Art.bevel(bolt,Vector3(0.102*side,0.083,-0.199),Vector3(0.052,0.044,0.127),BRASS)
			for d in [-0.04,0.052,0.377]:
				Art.oval(gun,Vector3(side*0.087,0.021,-d),Vector3(0.02,0.025,0.025),BROWN)
		Art.bevel(gun,Vector3(0,0.189,0.029),Vector3(0.083,0.062,0.084),BROWN)
		Art.box(gun,Vector3(0,0.199,0.072),Vector3(0.032,0.013,0.01),GOLD,true)
	match slot:
		RIFLE:
			banana(feed,Vector3.ZERO,0.47,0.193,0.102,GOLD)
			Art.bevel(feed,Vector3(0,0.008,0),Vector3(0.175,0.148,0.226),STEEL)
			tube(barrel,Vector3(0,0.081,-0.881),0.086,0.83,BRASS)
			tube(barrel,Vector3(0,0.144,-0.847),0.067,0.465,STEEL)
			Art.bevel(barrel,Vector3(0,0.043,-0.61),Vector3(0.195,0.176,0.374),WOOD)
			for i in 5:
				Art.bevel(barrel,Vector3(0,0.113,-0.473-0.068*i),Vector3(0.203,0.079,0.041),BROWN)
			Art.bevel(barrel,Vector3(0,0.164,-1.195),Vector3(0.057,0.193,0.042),GOLD)
			Art.beam(barrel,Vector3(0,0.11,-1.085),Vector3(0,0.23,-1.19),0.042,SKIN)
			tube(barrel,Vector3(0,0.08,-1.28),0.133,0.132,LIME)
		SCATTER:
			reach = 1.17
			for x in [-0.077,0.077]:
				tube(barrel,Vector3(x,0.077,-0.766),0.15,0.804,IVORY)
				tube(barrel,Vector3(x,0.077,-1.13),0.164,0.097,BRASS)
				tube(barrel,Vector3(x,0.077,-1.18),0.122,0.018,BLACK)
				Art.disc(feed,Vector3(x,-0.065,0),0.119,0.238,GOLD)
			banana(grip,Vector3(0,0,0.149),0.38,0.072,0.103,LIME).rotation.x=1.34
			for i in 5:
				Art.bevel(grip,Vector3(0,0.024,-0.065*i+0.074),Vector3(0.247,0.12,0.034),SKIN)
		ROCKET:
			reach = 1.02
			tube(barrel,Vector3(0,0.136,-0.504),0.391,1.024,STEEL)
			for d in [0.17,0.38,0.83,0.982]:
				tube(barrel,Vector3(0,0.136,-d),0.426,0.068,SKIN)
			for j in 6:
				var band := Art.group(barrel,Vector3(0,0.136,-0.404))
				band.rotation.z = TAU*j/6
				banana(band,Vector3(0,0.209,0),0.586,0.078,0.079,LIME if j%2 else GOLD).rotation.x = 1.55
			bunch(feed,0.88)
			bunch(Art.group(barrel,Vector3(0,0.146,-1.019)),0.61)
			Art.bevel(gun,Vector3(0,0.359,-0.23),Vector3(0.158,0.125,0.211),LIME)
		RAIL:
			reach = 1.67
			tube(barrel,Vector3(0,0.078,-1.02),0.091,1.299,IVORY)
			tube(barrel,Vector3(0,0.078,-1.551),0.139,0.213,STEEL)
			banana(feed,Vector3.ZERO,0.257,0.055,0.092,LIME)
			cut(gun,[Vector2(0.347,0.152),Vector2(0.948,0.128),Vector2(1.072,0.022),Vector2(0.982,-0.066),Vector2(0.597,-0.001),Vector2(0.397,-0.061)],0.15,LIME)
			tube(gun,Vector3(0,0.289,-0.236),0.124,0.705,STEEL)
			for z in [0.064,-0.52]:
				tube(gun,Vector3(0,0.289,z),0.185,0.126,LIME)
				Art.box(gun,Vector3(0,0.216,z),Vector3(0.087,0.161,0.082),BRASS)
			tube(gun,Vector3(0,0.289,0.132),0.149,0.017,Color("256260"))
			for x in [-1,1]:
				Art.beam(gun,Vector3(0,0.061,-0.966),Vector3(0.163*x,-0.201,-1.105),0.047,BROWN)
		SPRAY:
			reach=.831
			tube(barrel,Vector3(0,.08,-.611),.157,.461,STEEL)
			for i in 4:
				tube(barrel,Vector3(0,.08,-.48-.094*i),.19,.037,LIME)
			banana(feed,Vector3.ZERO,.349,.095,.073,GOLD)
			for s in [-1,1]:
				Art.beam(gun,Vector3(.072*s,.059,.119),Vector3(.08*s,-.048,.427),.035,STEEL)
			Art.bevel(gun,Vector3(0,-.046,.442),Vector3(.149,.238,.058),LIME)
			Art.bevel(grip,Vector3(0,-.043,0),Vector3(.147,.244,.096),BROWN)
		MAGNUM:
			reach=.95
			tube(barrel,Vector3(0,.08,-.68),.2,.57,BRASS)
			Art.bevel(barrel,Vector3(0,.192,-.63),Vector3(.129,.098,.661),IVORY)
			tube(barrel,Vector3(0,.08,-.959),.158,.018,BLACK)
			tube(feed,Vector3(0,.134,.01),.337,.27,STEEL)
			for i in 6:
				var a:=i*PI/3
				tube(feed,Vector3(sin(a)*.142,.136+cos(a)*.142,.017),.085,.276,GOLD)
			banana(gun,Vector3(0,.01,.088),.343,-.11,.094,WOOD)
		GOO:
			reach=1.17
			tube(barrel,Vector3(0,.079,-.753),.287,.658,LIME)
			for j in 4:
				tube(barrel,Vector3(0,.079,-.58-j*.141),.34,.043,IVORY)
			tube(barrel,Vector3(0,.079,-1.124),.176,.166,BRASS)
			Art.disc(feed,Vector3(0,.47,.021),.281,.456,GOLD)
			for y in [.291,.701]: Art.disc(feed,Vector3(0,y,.021),.306,.084,STEEL)
			for i in 3:
				Art.oval(feed,Vector3(.134,.37+i*.103,.019),Vector3.ONE*.054,IVORY,true)
			Art.beam(gun,Vector3(.126,.019,.263),Vector3(.242,-.187,-.422),.057,LIME)
			Art.beam(gun,Vector3(.242,-.187,-.422),Vector3(.118,.079,-.716),.057,LIME)
		MORTAR:
			reach=1.085
			tube(barrel,Vector3(0,.077,-.73),.356,.72,BLACK)
			for z in [.55,.748,1.046]:
				tube(barrel,Vector3(0,.077,-z),.399,.091,SKIN)
			tube(barrel,Vector3(0,.079,-1.108),.277,.035,BLACK)
			tube(feed,Vector3.ZERO,.49,.367,BRASS)
			for j in 6:
				var a:=TAU*j/6.0
				tube(feed,Vector3(sin(a)*.21,cos(a)*.21,.01),.129,.373,LIME)
			Art.ring(gun,Vector3(0,.35,-.674),.119,.024,GOLD).rotation.x=PI/2
		BANK:
			reach=1.42
			var glow:=Color("6adbb8")
			tube(barrel,Vector3(0,.076,-.861),.112,1.079,STEEL)
			for side in [-1,1]:
				Art.bevel(barrel,Vector3(.102*side,.081,-.843),Vector3(.058,.185,.917),LIME)
				Art.box(barrel,Vector3(.139*side,.082,-.84),Vector3(.012,.034,.809),glow,true)
			for z in [.65,.937,1.247,1.395]:
				tube(barrel,Vector3(0,.079,-z),.289,.056,BRASS)
			banana(feed,Vector3.ZERO,.362,.146,.105,LIME)
			tube(gun,Vector3(0,.26,-.227),.129,.263,STEEL)
			tube(gun,Vector3(0,.26,-.093),.104,.011,glow)
		KNIFE:
			reach = 0.83
			Art.bevel(gun,Vector3(0,0,-0.02),Vector3(0.113,0.125,0.499),LIME)
			for j in 3:
				Art.bevel(gun,Vector3(0,-0.052,-j*0.096),Vector3(0.121,0.058,0.041),BRASS)
			var ring := Art.ring(gun,Vector3(0,0,0.273),0.131,0.042,SKIN,false)
			ring.rotation.z = PI/2
			ring.scale.y = 1.28
			cut(gun,[Vector2(0.203,-0.057),Vector2(0.23,0.086),Vector2(0.48,0.068),Vector2(0.644,-0.008),Vector2(0.748,-0.117),Vector2(0.833,-0.341),Vector2(0.692,-0.213),Vector2(0.478,-0.109)],0.064,IVORY)
			cut(gun,[Vector2(0.21,0.065),Vector2(0.247,0.111),Vector2(0.49,0.084),Vector2(0.652,0.002),Vector2(0.755,-0.111),Vector2(0.579,-0.008)],0.074,GOLD)
	if slot in [RIFLE,RAIL]:
		tube(barrel,Vector3(0,0.078,-reach-0.022),0.097,0.018,BLACK)
	varnish(gun)
	Art.group(barrel,Vector3(0,0.08,-reach-0.03)).name = "Muzzle"
	return gun

## Pick a finish from the paint: steel shines, wood has grain, peel is glossy.
static func varnish(gun: Node) -> void:
	for node in gun.find_children("*","MeshInstance3D",true,false):
		if node.has_meta("kind"): continue
		var tint: Color = node.get_meta("tint",Color.WHITE)
		if tint in [STEEL,BLACK,BRASS]: Art.finish(node,Art.METAL)
		elif tint in [WOOD,BROWN]: Art.finish(node,Art.WOOD)
		else: Art.finish(node,Art.GLOSS)

static func cycle(gun: Node3D, slot: int, t: float, since_shot: float) -> Vector3:
	var mag := gun.get_node("Magazine") as Node3D
	var bolt := gun.get_node("Bolt") as Node3D
	var grip := gun.get_node("Grip") as Node3D
	var release := smoothstep(0.15,0.36,t)
	var seat := smoothstep(0.43,0.61,t)
	var pull := release - seat
	var rack := smoothstep(0.72,0.818,t) - smoothstep(0.818,0.855,t)
	var cycle_time := clampf(since_shot/0.086,0,1)
	bolt.position.z = 0.153*rack + 0.135*sin(PI*cycle_time)
	mag.position = Vector3(-0.18*pull,-0.092-0.45*pull,-0.253+0.11*pull)
	mag.rotation = Vector3(0.27*pull,0.136*pull,-0.47*pull)
	mag.visible = t < 0.345 or t > 0.435
	var pump := 0.0
	if slot == SCATTER:
		pump = 0.164*(smoothstep(0.07,0.22,since_shot) - smoothstep(0.22,0.33,since_shot))
	grip.position = Vector3(0,-0.076,-0.516+pump)
	var palm := grip.position+Vector3(-0.065,-0.068,0)
	if slot==MAGNUM:
		mag.rotation.z=TAU/6*smoothstep(.0,.31,since_shot)
		palm=Vector3(-.093,-.186,-.056)
	if slot==MORTAR: mag.rotation.z=PI*.5*smoothstep(.0,.45,since_shot)
	var grab := smoothstep(0.015,0.15,t)-smoothstep(0.62,0.746,t)
	palm = palm.lerp(mag.position+Vector3(-0.095,-0.104,0),grab)
	var charge := smoothstep(0.63,0.747,t)-smoothstep(0.845,0.986,t)
	return palm.lerp(Vector3(-0.081,0.16,-0.101+bolt.position.z),charge)
