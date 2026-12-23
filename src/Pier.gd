## Port Plátano. Visible cover, rigid collisions and bot routing use the same footprints.
extends "res://src/Arena.gd"
var crane_load: Node3D

func build() -> void:
	label="PORT PLÁTANO"
	tagline="Banana docks at golden hour"
	mood.merge({"zenith":Color("2a78d6"),"middle":Color("8fd0f0"),"horizon":Color("ffdca6"),"cloud_dim":Color("d3a6b8"),
		"cloud_lit":Color("fff1dc"),"sun_tint":Color("ffd48a"),"sun_color":Color("ffe0ad"),"sun_angle":Vector3(-34,-39,0),"sun_power":1.5,"fog":Color("f3dcc0")},true)
	kill_y=-3.0
	listing()
	deck()
	# A broken central lane and two outer flanks. Short stacks are vaultable.
	container(Vector3(-5.3,0,0.4),false,BLUE,7)
	container(Vector3(5.3,0,-0.4),false,OXIDE,12)
	container(Vector3(11.3,0,5.7),true,Color("8d5bd1"),3)
	container(Vector3(-11.3,0,-5.7),true,Color("2fb58a"),8)
	for sign_x in [-1,1]:
		crate(Vector3(0.92*sign_x,0,0),false)
		crate(Vector3(5.4*sign_x,0,8.22*sign_x),false)
		crate(Vector3(7.06*sign_x,0,8.22*sign_x),true)
		crate(Vector3(11.5*sign_x,0,-6*sign_x),false)
		crate(Vector3(11.5*sign_x,0,-7.66*sign_x),true)
		crate(Vector3(3.4*sign_x,0,-10.77*sign_x),false)
		crate(Vector3(17.67*sign_x,0,2.32*sign_x),false)
		crate(Vector3(16*sign_x,0,2.32*sign_x),false)
		crate(Vector3(13.33*sign_x,0,10.96*sign_x),false)
		for point in [Vector3(-5.35,0,10.4),Vector3(-6.54,0,10.47),Vector3(15.82,0,-6.54)]:
			barrel(point*sign_x)
	districts()
	shoreline()
	for i in 4:
		var edge := Art.group(scenery)
		edge.rotation.y=i*PI/2
		wharf(edge,52 if i%2==0 else 42,42 if i%2==0 else 52,i)
	crane(Vector3(-13,0,-46),0.11,true)
	crane(Vector3(55,0,-14),PI*.7,false)
	crane(Vector3(-6,0,47),PI*.9,false)
	grind()

func listing() -> void:
	for at in [Vector3(0,0,14.6),Vector3(-14.8,0,-11.4),Vector3(14.6,0,-12.6),Vector3(-17.4,0,6.7),Vector3(16.8,0,7.9),
		Vector3(0,0,-15.3),Vector3(-10.3,0,14.5),Vector3(10.3,0,14.5),Vector3(18.0,0,-2.6),Vector3(-18,0,-3.7),
		Vector3(-29,0,16),Vector3(28,0,-14),Vector3(-8,0,-26),Vector3(9,0,26),
		Vector3(34,0,23),Vector3(-34,0,-23),Vector3(-28,0,0),Vector3(29,0,0)]: spawns.append(at)
	var goods:=[Vector3(-2,0,12),Vector3(2.87,0,11.1),Vector3(-8.3,0,8),Vector3(8.4,0,-3.3),
		Vector3(-15.8,0,-1),Vector3(-5.5,0,4.3),Vector3(19,0,15.4),Vector3(21,0,-22.7),
		Vector3(31,0,-8),Vector3(-14,0,31),Vector3(31,0,18),Vector3(3,0,-29),
		Vector3(16,0,1.4),Vector3(-4.6,0,18.84),Vector3(47,0,31),Vector3(-41,0,19)]
	for s in [1,-1]:
		for i in goods.size(): prop_list.append([goods[i]*s,i%4])
		for at in [Vector3(9,0,13),Vector3(-9,0,1),Vector3(23,4.36,0),Vector3(35,0,27),
			Vector3(15,0,-25),Vector3(36,0,-12),Vector3(-16,0,17),Vector3(-2,0,-35)]: supply_list.append(Vector3(at.x*s,at.y,at.z*s))
		for at in [Vector3(0,0,5.4),Vector3(23,4.36,8),Vector3(31,0,31),Vector3(41,0,-24),Vector3(15,0,-6.6)]: orb_list.append(Vector3(at.x*s,at.y,at.z*s))
	for at in [Vector3(13,0,2),Vector3(-13,0,-2),Vector3(25,0,28),Vector3(-26,0,-29),Vector3(2,0,31),Vector3(-3,0,-22)]: prop_list.append([at,6])

## Bridge rails, cargo cables and the quayside all work as grind rails.
func grind() -> void:
	for s in [-1,1]:
		for side in [-1,1]:
			var x: float=23.0*s+2.44*side
			rail([Vector3(x,.75,21.4),Vector3(x,4.95,10.8),Vector3(x,4.95,0),Vector3(x,4.95,-10.8),Vector3(x,.75,-21.4)],LEMON,Art.GILT)
		rail([Vector3(-46,1.1,s*38),Vector3(-20,1.1,s*38.6),Vector3(20,1.1,s*38.6),Vector3(46,1.1,s*38)],Color("35c3d6"),Art.GLOSS,false,6.0)
		rail([Vector3(s*48.5,1.1,-34),Vector3(s*49,1.1,0),Vector3(s*48.5,1.1,34)],Color("ff6f91"),Art.GLOSS,false,6.0)

func slick_at(body: Object, at: Vector3) -> float:
	# Spray keeps the outer planks wet.
	var wet:=.55 if at.y<.4 and (absf(at.x)>47.0 or absf(at.z)>37.0) else 0.0
	return maxf(wet,super(body,at))

func deck() -> void:
	solid(Vector3(0,-0.51,0),Vector3(105,1.02,85))
	for s in [-1,1]:
		solid(Vector3(0,.7,42.5*s),Vector3(105,1.5,.5))
		solid(Vector3(52.5*s,.7,0),Vector3(.5,1.5,85))
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://src/shaders/ground.gdshader")
	mat.set_shader_parameter("noise",Art.noise())
	wet_paints.append(mat)
	var sand := PlaneMesh.new()
	sand.size=Vector2(104,84)
	var base := MeshInstance3D.new()
	base.mesh=sand
	base.material_override=mat
	base.position.y=-.004
	add_child(base)
	Art.box(scenery,Vector3(0,-.52,0),Vector3(104.04,1.0,84.04),Color("a8764a"))
	for s in [-1,1]:
		for i in 11:
			worn(scenery,Vector3(0,-.13,s*(37.3+.449*i)),Vector3(104.3,.26,.442),PLANK if i%3 else WOOD,true)
			worn(scenery,Vector3(s*(47.32+i*.449),-.13,0),Vector3(.439,.26,74.1),PLANK if i%3 else WOOD,true)
	for s in [-1,1]:
		for i in 12:
			worn(scenery,Vector3(0,-0.13,s*(13.22+i*.46)),Vector3(43,.26,.447),PLANK if i%3 else WOOD,true)
		for i in 14:
			worn(scenery,Vector3(s*(15.23+i*.46),-.13,0),Vector3(.449,.26,26),WOOD if i%3 else PLANK,true)
		for j in 21:
			Art.box(scenery,Vector3(-15+j*1.5,.012,s*12.72),Vector3(.99,.02,.125),SALT)
		for j in 16:
			Art.box(scenery,Vector3(s*14.74,.008,-12+j*1.6),Vector3(.125,.01,1.19),SALT)
		for j in [-1,1]:
			Art.box(scenery,Vector3(s*8.39,.008,j*3.8),Vector3(4.69,.008,.065),SALT)
			Art.box(scenery,Vector3(s*6.07,.008,j*4.5),Vector3(.064,.008,1.37),SALT)

func crate(pos: Vector3,tall: bool) -> void:
	var base:=block(pos,1.61,2.56 if tall else 1.28,1.61)
	for i in (2 if tall else 1):
		var box:=Art.group(base,Vector3.UP*(.64+1.28*i))
		worn(box,Vector3.ZERO,Vector3(1.52,1.24,1.52),WOOD,true)
		for k in 4:
			var face:=Art.group(box)
			face.rotation.y=k*PI/2
			for j in 4:
				worn(face,Vector3(0,(j-1.5)*.255,.754),Vector3(1.39,.229,.059),PLANK if j%2 else Color("e0a565"),true)
			for s in [-1,1]:
				Art.box(face,Vector3(.703*s,0,.738),Vector3(.168,1.243,.12),WOOD)
				Art.box(face,Vector3(0,.556*s,.762),Vector3(1.555,.144,.109),PLANK)
				Art.box(face,Vector3(s*.529,0,.793),Vector3(.069,1.27,.049),STEEL)
				for sign_y in [-1,1]:
					Art.box(face,Vector3(.536*s,.562*sign_y,.824),Vector3(.041,.045,.021),SALT)
			if (k+i+roundi(pos.x))%2 == 0:
				badge(face,Vector3(-.08,.08,.803),.768)
			else:
				Art.beam(face,Vector3(-.44,-.426,.794),Vector3(.44,.426,.794),.106,WOOD)
				for y in [.295,.359]:
					Art.box(face,Vector3(-.295,y,.802),Vector3(.233,.039,.019),SALT)
		for x in 6:
			worn(box,Vector3((x-2.5)*.254,.606,0),Vector3(.24,.068,1.512),PLANK,true)

func container(pos: Vector3,across: bool,color: Color,index: int) -> void:
	var base:=block(pos,2.34 if across else 5.24,2.89,5.24 if across else 2.34)
	if across:
		base.rotation.y=PI/2
	worn(base,Vector3(0,1.44,0),Vector3(5.18,2.86,2.23),color)
	for s in [-1,1]:
		var face:=Art.group(base,Vector3(0,1.44,1.131*s))
		if s<0:
			face.rotation.y=PI
		for i in 23:
			Art.box(face,Vector3((i-11)*.215,0,0),Vector3(.088,2.63,.08),color.darkened(.145))
		for j in [-1,1]:
			Art.box(face,Vector3(2.535*j,0,0),Vector3(.138,2.86,.119),STEEL)
			Art.box(face,Vector3(0,1.36*j,0),Vector3(5.22,.146,.112),STEEL)
		var cargo: String = {3:"EXPORT",7:"PLÁTANO",8:"CAVENDISH",12:"BANANA"}[index]
		var text := Art.sign_text(face,cargo,Vector3(-.304,.063,.079),minf(.734,4.35/cargo.length()),SALT)
		text.outline_size=0
		Art.sign_text(face,"%02d"%index,Vector3(1.81,.073,.084),.729,LEMON)
		for i in 8:
			Art.box(face,Vector3(-2.238+i*.239,-1.185,.077),Vector3(.12,.205,.025),LEMON).rotation.z=-.393
		var door:=Art.group(base,Vector3(2.587*s,1.44,0))
		door.rotation.y=s*PI*.5
		for j in [-1,1]:
			worn(door,Vector3(.534*j,0,.023),Vector3(1.022,2.51,.053),color.darkened(.161))
			Art.box(door,Vector3(.184*j,0,.096),Vector3(.067,2.54,.055),STEEL)
			if j==1:
				badge(door,Vector3(.63,.63,.109),.654)

func barrel(pos: Vector3) -> void:
	var drum:=block(pos,.98,1.37,.98)
	Art.finish(Art.disc(drum,Vector3.UP*.686,.98,1.344,BLUE),Art.METAL)
	for y in [0.064,.415,.949,1.331]:
		Art.disc(drum,Vector3.UP*y,1.013,.072,STEEL)
	Art.disc(drum,Vector3.UP*.681,.994,.439,YELLOW)
	Art.disc(drum,Vector3(.317,1.37,0),.159,.061,DARK)

func wharf(edge: Node3D,w: int,d: int,index: int) -> void:
	for x in range(-w,w,3):
		var post := Vector3(x,0,-d-.454)
		Art.disc(edge,post,0.41,3.51,WOOD,.86)
		Art.disc(edge,post+Vector3.UP*1.644,.407,.128,SALT)
		worn(edge,post+Vector3(1.5,.232,0),Vector3(3,.57,.25),WOOD,true)
		for y in [.684,1.287]:
			Art.box(edge,post+Vector3(1.5,y,0),Vector3(3,.144,.115),PLANK)
		if x%2==0:
			var float_ring:=Art.ring(edge,post+Vector3(0,.963,.186),.413,.129,DARK,false)
			float_ring.rotation.x=PI/2
			float_ring.scale.y=1
	for side in [-1,1]:
		for i in 3:
			var x: float = side*(w*.74+random.randf_range(-4.46,4.46))
			palm(edge,Vector3(x,-.34,-d-random.randf_range(1,6)),random.randf_range(5.4,9.7))
		for i in 7:
			var shrub:=Art.group(edge,Vector3(side*random.randf_range(.18,1.0)*w,.06,-d-1.12))
			shrub.scale=Vector3.ONE*random.randf_range(.39,.82)
			for j in 8:
				var leaf:=Art.group(shrub)
				leaf.rotation.y=j*2.4
				leaf.rotation.z=.58+j%3*.33
				var mesh=frond(j%3)
				Art.part(leaf,mesh,Vector3(.0,.3,0),Vector3(.64,.55,.72),LEAF if j%2 else Color("3f9a34")).set_meta("leaf",true)
	for x in [-9.0,7.0]:
		var mast:=Vector3(x,0,-d-1.3)
		Art.disc(edge,mast+Vector3.UP*3.106,.208,6.212,WOOD)
		Art.box(edge,mast+Vector3.UP*5.97,Vector3(1.66,.178,.267),WOOD)
		for offset in [-.61,.61]:
			Art.disc(edge,mast+Vector3(offset,6.16,0),.172,.353,STEEL)
	for offset in [-.61,.61]:
		var prev:=Vector3(-9+offset,6.27,-d-1.29)
		for i in 15:
			var f:=(i+1)/15.0
			var nxt:=Vector3(-9+offset+16*f,6.27-1.349*sin(PI*f),-d-1.29)
			Art.beam(edge,prev,nxt,.04,DARK)
			prev=nxt
	if index%2==1:
		warehouse(edge,Vector3(-5,0,-d-5.75),index)
	elif index==2:
		warehouse(edge,Vector3(8,0,-d-6.9),index)

func warehouse(edge: Node3D,loc: Vector3,index: int) -> void:
	var shed:=Art.group(edge,loc)
	var hue:=OXIDE if index==2 else BLUE
	worn(shed,Vector3(0,2.47,0),Vector3(13.27,6.93,7.59),hue)
	for i in 24:
		Art.box(shed,Vector3((i-11.5)*.541,3,3.81),Vector3(.07,5.9,.169),hue.darkened(.35))
	Art.box(shed,Vector3(0,5.9,0),Vector3(14,.306,8.5),STEEL)
	for side in [-1,1]:
		Art.box(shed,Vector3(4*side,1.92,3.854),Vector3(3.14,4.43,.137),DARK)
		for y in 5:
			Art.box(shed,Vector3(4*side,3.86-.197*y,3.96),Vector3(3.238,.164,.123),STEEL)
	Art.sign_text(shed,"BANANA   FREIGHT",Vector3(0,5.043,4.03),.923,SALT)
	badge(shed,Vector3(0,3.044,3.979),2.65)

func crane(loc: Vector3,angle: float,loaded: bool) -> void:
	var machine:=Art.group(scenery,loc)
	machine.rotation.y=angle
	for x in [-1,1]:
		for z in [-1,1]:
			Art.beam(machine,Vector3(x*2.6,-2,z*1.7),Vector3(x*.86,9,z*1.1),.527,WOOD)
		for i in 4:
			Art.beam(machine,Vector3(x*1.9,2.37*i,x),Vector3(-x*1.5,2.37*(i+1),x),.246,STEEL)
	worn(machine,Vector3(0,9,0),Vector3(5.3,.933,4.2),YELLOW)
	worn(machine,Vector3(-1.38,10.21,0),Vector3(3.2,1.93,3.05),OXIDE)
	Art.box(machine,Vector3(-1.38,10.46,1.54),Vector3(2.6,.69,.093),DARK)
	var root:=Vector3(1,9.44,0)
	var tip:=Vector3(12.35,13.93,0)
	for i in 13:
		var a:=root.lerp(tip,i/13.0)
		var b:=root.lerp(tip,(i+1)/13.0)
		for y in [0,1]:
			Art.beam(machine,a+Vector3.UP*y,b+Vector3.UP*y,.219,YELLOW)
		Art.beam(machine,a+Vector3.UP*(i%2),b+Vector3.UP*((i+1)%2),.163,WOOD)
	Art.beam(machine,Vector3(-.56,9,0),Vector3(-1,15.5,0),.39,STEEL)
	Art.beam(machine,Vector3(-1,15.5,0),tip,.078,DARK)
	Art.beam(machine,tip,tip-Vector3.UP*4.2,.08,DARK)
	var load_root:=Art.group(machine,tip-Vector3.UP*4.1)
	if loaded:
		load_root.reparent(self)
		crane_load=load_root
		for i in [-1,1]:
			Art.beam(load_root,Vector3.ZERO,Vector3(i*.44,-1,0),.09,DARK)
		Guns.bunch(Art.group(load_root,Vector3.DOWN*2.527),5.2)
		Art.bake(load_root)
	else:
		worn(load_root,Vector3.DOWN*1.37,Vector3(3.62,2.071,1.963),OXIDE)
		badge(load_root,Vector3(0,-1.37,1.01),1.9)

func shoreline() -> void:
	water(620,-1.25,Color("0a6fb0"),Color("2fd0cf"))
	# Green islets with sandy skirts break up the horizon.
	for i in 17:
		var way:=Vector2.from_angle(i*TAU/17.0+random.randf_range(-.12,.12))*random.randf_range(105,190)
		var at:=Vector3(way.x,-1.6,way.y)
		var size:=random.randf_range(9,24)
		var high:=size*random.randf_range(.5,1.35)
		Art.turned(scenery,[Vector2(size*1.35,0),Vector2(size*1.1,.9),Vector2(size*.9,1.3),Vector2(0,1.4)],Color("ffe6b3"),Art.STONE,20).position=at
		var hill:=Art.turned(scenery,[Vector2(size*.92,0),Vector2(size*.86,high*.35),Vector2(size*.6,high*.72),Vector2(size*.32,high*.94),Vector2(0,high)],Color("4fa53d").lerp(Color("2f8a62"),random.randf()),Art.GRASS,14)
		hill.position=at+Vector3.UP*.8
		hill.rotation.y=random.randf()*TAU
		if i%2==0:
			for j in 3: palm(scenery,at+Vector3(cos(j*2.1)*size,.9,sin(j*2.1)*size),random.randf_range(5,9))
	clouds(15,150,250,34,75,Color("fff4e2"))

func districts() -> void:
	# Two freight bridges, fruit market, cannery, dry docks and tank farm.
	for s in [-1,1]:
		var hue:=BLUE if s>0 else OXIDE
		forklift(Vector3(5,0,29)*s,s)
		forklift(Vector3(43,0,-16)*s,-s)
		forklift(Vector3(30,0,8)*s,s)
		conveyor(s)
		for x in [39,45]:
			var at:=Vector3(s*x,0,-26*s)
			pillar(at+Vector3.UP*1.4,Vector3(4.45,2.8,2.39))
			worn(scenery,at+Vector3.UP*1.4,Vector3(4.45,2.8,2.39),STEEL)
			for j in 6:
				Art.box(scenery,at+Vector3(-1.81*s,.5+j*.33,1.214*s),Vector3(.61,.109,.071),LEMON)
			var rotor:=Art.group(self,at+Vector3(.35*s,1.4,s*1.24))
			fans.append(rotor)
			var rim:=Art.ring(scenery,rotor.position,1.27,.126,BLUE,false)
			rim.rotation.x=PI/2
			for j in 3:
				Art.box(rotor,Vector3.ZERO,Vector3(.229,2.27,.09),SALT).rotation.z=j*PI/3
			Guns.tube(rotor,Vector3.ZERO,.45,.26,YELLOW)
			Art.bake(rotor)
		Art.beam(scenery,Vector3(39*s,2.94,-26*s),Vector3(45*s,2.94,-26*s),.298,OXIDE)
		bridge(s,hue)
		for p in [Vector3(37,0,6),Vector3(36,0,-21),Vector3(19,0,30),Vector3(-12,0,23),Vector3(-23,0,-14)]:
			var at:Vector3=p*s
			container(at,absi(int(p.z))>15,hue,7 if s>0 else 12)
			crate(at+Vector3(3.6,0,1.94)*s,false)
			barrel(at-Vector3(3.71,0,.92)*s)
		for p in [Vector3(43,0,-7),Vector3(46,0,16),Vector3(31,0,30),Vector3(11,0,36),Vector3(6,0,23),Vector3(-24,0,32),Vector3(-28,0,-21)]:
			crate(p*s,true)
			crate((p+Vector3(1.65,0,.1))*s,false)
		for x in [-39,-21,26,45]:
			var loc:=Vector3(x,0,36*s)
			palm(scenery,loc,random.randf_range(6,10))
			pillar(loc+Vector3.UP*2.5,Vector3(.78,5,.78))
			for i in 4:
				Art.disc(scenery,loc+Vector3.UP*(.1+.21*i),1.37,.179,DARK)
		for i in 4:
			silo(Vector3((31.0+i*5.16)*s,0,-33*s),i,hue)
		for z in [-24,0,24]:
			bollard(Vector3(48*s,0,z))
		booster(Vector3(0,.04,20*s),Vector3(0,0,1.0*s))
		booster(Vector3(32*s,.04,-9*s),Vector3(-s,0,0))
		booster(Vector3(43*s,.04,-2*s),Vector3(0,0,1.0*s))
		lift(Vector3(27.23*s,0,9*s))
		for lane in [19,29,39]:
			for i in 12:
				Art.box(scenery,Vector3(s*lane,.011,-34+i*6),Vector3(.12,.015,2.81),Color("fff3d8"))
	for i in 3:
		market(Vector3(-37+7*i,0,27),i)
		market(Vector3(28+7*i,0,23),i+1)
	for s in [-1,1]:
		var a:=Vector3(23*s,7.1,24)
		var b:=Vector3(47*s,7.1,24)
		for pt in [a,b]:
			Art.disc(scenery,Vector3(pt.x,3.5,pt.z),.24,7.1,WOOD)
		for i in 19:
			var q:=a.lerp(b,i/19.0)-Vector3.UP*sin(PI*i/19.0)*1.32
			var end:=a.lerp(b,(i+1)/19.0)-Vector3.UP*sin(PI*(i+1)/19.0)*1.32
			Art.beam(scenery,q,end,.042,STEEL)
			Art.box(scenery,q+Vector3(.35,-.32,0),Vector3(.56,.65,.033),[LEMON,BLUE,OXIDE,SALT][i%4]).rotation.z=.14
	for i in 4:
		var sign_x:=1 if i%2 else -1
		var point:=Vector3(sign_x*14,0,34 if i<2 else -35)
		pillar(point+Vector3.UP*2.65,Vector3(1.2,5.3,1.2))
		worn(scenery,point+Vector3.UP*2.65,Vector3(1.23,5.3,1.23),STEEL)
		var sign_board:=Art.group(scenery,point+Vector3.UP*5.1)
		if i<2: sign_board.rotation.y=PI
		worn(sign_board,Vector3.ZERO,Vector3(9.8,2.44,.44),OXIDE if i<2 else BLUE)
		Art.sign_text(sign_board,"BANANA  MARKET" if i<2 else "PULP   REFINERY",Vector3(0,.0,.24),1.0,LEMON)
		for x in [-4.97,4.97]:
			Art.box(sign_board,Vector3(x,0,0),Vector3(.17,2.67,.55),SALT)
		for j in [-1,0,1]:
			Art.box(sign_board,Vector3(j*3.87,1.42,.42),Vector3(.87,.14,.47),LEMON,true)

func bridge(s:int,hue:Color) -> void:
	var x:=23.0*s
	var high:=4.36
	var at:=Vector3(x,high-.18,0)
	solid(at,Vector3(5,.36,22))
	worn(scenery,at,Vector3(5,.36,22),PLANK,true)
	for side in [-1,1]:
		for z in [-9,0,9]:
			var foot:=Vector3(x+side*2.21,2.06,z)
			pillar(foot,Vector3(.49,4.12,.62))
			Art.box(scenery,foot,Vector3(.49,4.12,.62),STEEL)
			for i in 3:
				Art.box(scenery,foot+Vector3.UP*(-1.54+i*.34),Vector3(.5,.13,.63),YELLOW)
		var rail:=Vector3(x+2.44*side,4.02,0)
		Art.box(scenery,rail,Vector3(.22,.63,22.01),hue)
		for i in 8:
			Art.box(scenery,rail+Vector3(0,.266,-10+2.71*i),Vector3(.24,.138,1.74),LEMON)
		var ramp:=Vector3(x,high*.5-.145,side*16)
		var size:=Vector3(4.96,.31,sqrt(100.0+high*high))
		var angle:float=atan2(high,10)*side
		solid(ramp,size).rotation.x=angle
		var run:=Art.group(scenery,ramp)
		run.rotation.x=angle
		worn(run,Vector3.ZERO,size,WOOD,true)
		for i in 17:
			Art.box(run,Vector3(0,.165,-5.04+.625*i),Vector3(4.9,.038,.061),SALT)
	for z in [-5,5]:
		crate(Vector3(x+1.21*signf(z),high,z),false)
		Art.box(scenery,Vector3(x,high+.008,z),Vector3(4.72,.01,.14),SALT)

func market(at:Vector3,i:int) -> void:
	var hue:Color=[OXIDE,BLUE,LEAF][i%3]
	for s in [-1,1]:
		for z in [-1,1]:
			var pole:=at+Vector3(s*2.54,1.79,z*1.34)
			pillar(pole,Vector3(.16,3.58,.16))
			Art.box(scenery,pole,Vector3(.16,3.58,.16),WOOD)
		for j in 9:
			var cloth:=hue if j%2==0 else SALT
			var pos:=at+Vector3((j-4)*.66,3.78,.88*s)
			Art.box(scenery,pos,Vector3(.662,.134,1.91),cloth).rotation.x=.345*s
			Art.box(scenery,pos+Vector3(0,-.43,.88*s),Vector3(.66,.33,.078),cloth)
		solid(at+Vector3(0,3.78,.88*s),Vector3(5.94,.13,1.91)).rotation.x=.345*s
	var stand:=block(at,4.36,1.06,1.16)
	worn(stand,Vector3(0,.485,0),Vector3(4.32,.97,1.13),WOOD,true)
	for j in 6:
		var p:=Vector3((j-2.5)*.698,1.01,0)
		Art.box(stand,p,Vector3(.64,.14,1.16),PLANK)
		Guns.banana(stand,p+Vector3(0,.29,.254),.52,-.153,.12,Guns.GOLD if j%2 else Guns.LIME).rotation.x=1.6
	badge(stand,Vector3(0,.51,.578),1.33)

func silo(at:Vector3,n:int,hue:Color) -> void:
	var height:=7.4+n%2*2.7
	pillar(at+Vector3.UP*(height*.5),Vector3(4.18,height,4.18))
	Art.disc(scenery,at+Vector3.UP*(height*.5),4.64,height,SALT)
	Art.disc(scenery,at+Vector3.UP*(height+.54),4.72,1.1,hue,.23)
	for y in [.3,height-.21,height*.52]:
		Art.disc(scenery,at+Vector3.UP*y,4.75,.34 if y!=height*.52 else 1.94,hue)
	for side in [-1,1]:
		var label:=Art.sign_text(scenery,"B - 0%d"%(n+1),at+Vector3(0,height*.52,side*2.42),.94,LEMON)
		if side<0: label.rotation.y=PI
		Art.disc(scenery,at+Vector3(2.3,height*.5,side*.48),.182,height,STEEL)
	Art.disc(scenery,at+Vector3.UP*(height+1.3),.75,.6,DARK)
	for i in 8:
		Art.beam(scenery,at+Vector3(2.3,i*.64,-.48),at+Vector3(2.3,i*.64,.48),.085,STEEL)

func bollard(at:Vector3) -> void:
	pillar(at+Vector3.UP*.61,Vector3(1.52,1.22,1.52))
	Art.disc(scenery,at+Vector3.UP*.59,1.72,1.2,STEEL)
	Art.disc(scenery,at+Vector3.UP*1.22,2.01,.22,YELLOW)
	for j in 4:
		Art.disc(scenery,at+Vector3.UP*(.31+j*.169),1.88,.144,PLANK)

func lift(at:Vector3) -> void:
	var carrier:=AnimatableBody3D.new()
	carrier.collision_layer=4
	carrier.collision_mask=0
	carrier.sync_to_physics=false
	add_child(carrier)
	var box:=CollisionShape3D.new()
	box.shape=BoxShape3D.new()
	box.shape.size=Vector3(3.37,.28,3.92)
	carrier.add_child(box)
	Art.box(carrier,Vector3.ZERO,box.shape.size,STEEL)
	for i in 7:
		Art.box(carrier,Vector3(.46*(i-3),.15,0),Vector3(.19,.02,3.91),YELLOW)
	Art.bake(carrier)
	lifts.append([carrier,at])
	carrier.position=at-Vector3.UP*.14

func area_name(at: Vector3) -> String:
	if at.z>20: return "MARKET"
	if at.z< -20: return "REFINERY"
	if absf(at.x)>19: return "EAST DOCK" if at.x>0 else "WEST DOCK"
	return "CENTRAL PIER"

func advance(age:float) -> void:
	crane_load.rotation.z = .105*sin(1.33*age)
	crane_load.rotation.y = .52*sin(.843*age)
	for rotor in fans:
		rotor.rotation.z=age*4
	for carriage in bins:
		var leg:=fposmod(age*.062+carriage[1],1.0)
		var crate_node:Node3D=carriage[0]
		crate_node.position.x=lerpf(-30,30,smoothstep(.02,.98,.5-.5*cos(leg*TAU)))
		crate_node.rotation.z=.06*sin(age*2.1+leg*TAU)
	for pair in lifts:
		var h:=smoothstep(.12,.88,.5-.5*cos(age*1.13))
		pair[0].position=pair[1]+Vector3.UP*(4.36*h-.14)

func conveyor(side:int) -> void:
	var z:=side*27.91
	for x in [-31,31]:
		var pt:=Vector3(x,0,z)
		pillar(pt+Vector3.UP*5.0,Vector3(.42,10,.42))
		Art.box(scenery,pt+Vector3.UP*5,Vector3(.42,10,.42),STEEL)
		for i in 7:
			Art.box(scenery,pt+Vector3.UP*(.37+i*.71),Vector3(.49,.237,.49),YELLOW)
	for i in [-1,1]:
		Art.beam(scenery,Vector3(-31,9.9,z+i*1.42),Vector3(31,9.9,z+i*1.42),.094,DARK)
		for x in [-31,31]:
			Art.beam(scenery,Vector3(x,9.9,z),Vector3(x,9.9,z+i*1.79),.234,STEEL)
		var carriage:=Art.group(self,Vector3(i*29,9.9,z+i*1.42))
		bins.append([carriage,.5 if i>0 else 0.0])
		Art.box(carriage,Vector3.ZERO,Vector3(1.38,.33,.56),LEMON)
		for s in [-1,1]:
			Art.beam(carriage,Vector3(s*.47,0,0),Vector3(s*1.07,-1.97,0),.076,STEEL)
		if i>0:
			worn(carriage,Vector3(0,-2.74,0),Vector3(2.97,1.67,1.52),OXIDE)
			for s in [-1,1]:
				var label:=Art.group(carriage,Vector3(0,-2.74,s*.79))
				if s<0: label.rotation.y=PI
				badge(label,Vector3.ZERO,1.88)
		else:
			Art.box(carriage,Vector3(0,-1.97,0),Vector3(2.63,.139,1.37),WOOD)
			Guns.bunch(Art.group(carriage,Vector3(0,-2.91,0)),3.24)
		Art.bake(carriage)

func forklift(at:Vector3,side:int) -> void:
	var base:=block(at,2.41,2.52,3.59)
	if side<0: base.rotation.y=PI
	Art.box(base,Vector3(0,.477,.18),Vector3(2.29,.62,2.87),DARK)
	worn(base,Vector3(0,.867,.23),Vector3(2.21,.61,2.73),YELLOW)
	worn(base,Vector3(0,1.37,1.015),Vector3(2.26,.549,1.29),YELLOW)
	badge(base,Vector3(0,1.28,1.68),.841)
	Art.box(base,Vector3(0,2.53,.133),Vector3(2.23,.184,2.58),YELLOW)
	Art.disc(base,Vector3(.807,2.73,.972),.267,.31,OXIDE)
	for x in [-1,1]:
		for z in [-.846,1.06]:
			var tire:=Art.group(base,Vector3(x*1.063,.536,z))
			tire.rotation.z=PI*.5
			Art.disc(tire,Vector3.ZERO,1.07,.46,DARK)
			Art.disc(tire,Vector3.ZERO,.615,.478,STEEL)
			Art.disc(tire,Vector3.ZERO,.238,.524,LEMON)
			Art.box(base,Vector3(x*.939,1.86,z),Vector3(.137,1.32,.163),STEEL)
		Art.box(base,Vector3(x*.67,1.77,-1.482),Vector3(.193,3.41,.23),STEEL)
		Art.box(base,Vector3(x*.67,.235,-2.27),Vector3(.24,.139,1.82),DARK)
		Art.box(base,Vector3(x*.791,1.41,1.674),Vector3(.29,.144,.082),OXIDE)
		Art.box(base,Vector3(x*.791,1.27,1.674),Vector3(.29,.11,.082),SALT)
	for y in [1.29,1.55,3.31]:
		Art.box(base,Vector3(0,y,-1.48),Vector3(1.427,.146,.174),STEEL)
	Art.box(base,Vector3(0,1.375,.39),Vector3(.844,.75,.141),DARK)
	Art.box(base,Vector3(0,1.167,-.024),Vector3(.84,.186,.81),DARK)
	Art.beam(base,Vector3(0,1,-.94),Vector3(0,1.51,-.54),.091,DARK)
	var wheel:=Art.ring(base,Vector3(0,1.52,-.54),.412,.066,DARK,false)
	wheel.rotation.x=.618
