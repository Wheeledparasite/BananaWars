## Sundae Summit. A banana split the size of a stadium. Three scoops, syrup
## slides that spiral off every peak, a banked rim and a long way down.
extends "res://src/Arena.gd"
const HALF := Vector2i(98,66)
const ACROSS := HALF.x*2+1
const DEEP := HALF.y*2+1
const DISH := Vector2(94,60)
const PINK := Color("ff86ad")
const VANILLA := Color("ffe9ab")
const MINT := Color("6fe3b4")
const MELT := Color("ffd3dc")
const CHOC := Color("6b3a26")
const CHOC_LIT := Color("8a4f33")
# centre, radius, height, colour
const SCOOPS := [[Vector2(-54,4),33.0,16.5,PINK],[Vector2(0,-6),37.0,23.0,VANILLA],[Vector2(54,4),33.0,16.5,MINT]]
var high := PackedFloat32Array()
var glaze := PackedFloat32Array()
var marks := PackedFloat32Array()
var ground_body: StaticBody3D
var brolly: Node3D

func build() -> void:
	label="SUNDAE SUMMIT"
	tagline="Ride the syrup. Do not go over the rim."
	fall_word="OFF THE SPOON"
	splash_tint=Color("fff2f6")
	spray_tint=Color("ff9d2e")
	kill_y=-16.0
	cell=1.0
	region=Rect2i(-HALF.x,-HALF.y,ACROSS,DEEP)
	map_scale=.72
	mood.merge({"zenith":Color("3f8df2"),"middle":Color("9ad8ff"),"horizon":Color("ffe3ea"),"below":Color("ffeaf2"),
		"cloud_dim":Color("d8c6f2"),"sun_tint":Color("fff0c8"),"sun_color":Color("fff1d8"),"sun_angle":Vector3(-46,-32,0),
		"sun_power":1.35,"fog":Color("f5e4f4"),"fog_depth":.0009,"ambient":.62,"cover":.56},true)
	sculpt()
	ground_mesh()
	dish()
	for s in [-1,1]: banana_wall(s)
	toppings()
	fort()
	sprinkles()
	clouds(34,125,330,-48,-22,Color("ffeef6"))
	clouds(12,230,360,18,70,Color("fff6f0"))
	listing()

# ----------------------------------------------------------------- terrain

func bowl(x: float, z: float) -> float:
	return sqrt(x*x/(DISH.x*DISH.x)+z*z/(DISH.y*DISH.y))

func sculpt() -> void:
	high.resize(ACROSS*DEEP)
	glaze.resize(ACROSS*DEEP)
	for j in DEEP:
		for i in ACROSS:
			var x := float(i-HALF.x)
			var z := float(j-HALF.y)
			var h := .75*sin(x*.085+1.0)*cos(z*.11)+.35*sin(z*.21+x*.05)
			for scoop in SCOOPS:
				var d: float=Vector2(x,z).distance_to(scoop[0])/scoop[1]
				if d>=1.0: continue
				var dome := pow(1.0-d*d,1.55)
				# Flatten the crown into a small plateau to fight over.
				h+=scoop[2]*minf(dome,.86+.14*smoothstep(.8,1.0,dome)*.35)
			var e := bowl(x,z)
			h+=10.0*pow(smoothstep(.8,1.02,e),1.5)
			if e>1.02: h-=70.0*smoothstep(1.02,1.12,e)
			high[j*ACROSS+i]=h
			# The rim is bare glass. It is slick, so speed is the way round.
			glaze[j*ACROSS+i]=.8*smoothstep(.87,.93,e)*(1.0-smoothstep(1.0,1.03,e))
	marks.resize(high.size())
	marks.fill(99.0)
	# Two spirals and two straight drops leave each summit.
	for s in 3:
		var scoop: Array=SCOOPS[s]
		var c: Vector2=scoop[0]
		for arm in 2:
			var start: float=PI*arm+[.5,1.15,2.6][s]
			var turn: float=-1.0 if s==1 else 1.0
			var way := []
			for k in 27:
				var f := k/26.0
				var angle := start+turn*f*TAU*.92
				way.append(c+Vector2.from_angle(angle)*lerpf(scoop[1]*.2,scoop[1]*1.03,pow(f,.8)))
			stamp(way,2.7)
			var fall := start+turn*PI*.55
			stamp([c+Vector2.from_angle(fall)*scoop[1]*.22,c+Vector2.from_angle(fall)*scoop[1]*.6,c+Vector2.from_angle(fall+.12)*scoop[1]*1.08],2.2)
	# A melted lake joins the scoops along each side.
	for side in [-1,1]:
		var way := []
		for k in 25:
			var x := lerpf(-70,70,k/24.0)
			way.append(Vector2(x,side*(37.0+3.5*sin(x*.09+side))))
		stamp(way,3.0)
	for i in marks.size():
		var d := marks[i]
		if d>1.7: continue
		var mask := 1.0-smoothstep(.75,1.05,d)
		glaze[i]=maxf(glaze[i],mask)
		high[i]+=-1.25*(1.0-smoothstep(.0,1.0,d))+.42*exp(-pow((d-1.28)*4.0,2.0))

## Record the distance to a syrup run in units of its half width.
func stamp(way: Array, width: float) -> void:
	var reach := ceili(width*1.8)
	for k in way.size()-1:
		var a: Vector2=way[k]
		var b: Vector2=way[k+1]
		var steps := ceili(a.distance_to(b)/1.2)
		for s in steps:
			var p := a.lerp(b,s/float(steps))+Vector2(HALF)
			for j in range(maxi(0,int(p.y)-reach),mini(DEEP,int(p.y)+reach+2)):
				for i in range(maxi(0,int(p.x)-reach),mini(ACROSS,int(p.x)+reach+2)):
					var d := p.distance_to(Vector2(i,j))/width
					if d<marks[j*ACROSS+i]: marks[j*ACROSS+i]=d

func sample(field: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf(x+HALF.x,0,ACROSS-1.001)
	var v := clampf(z+HALF.y,0,DEEP-1.001)
	var i := int(u)
	var j := int(v)
	var k := j*ACROSS+i
	return lerpf(lerpf(field[k],field[k+1],u-i),lerpf(field[k+ACROSS],field[k+ACROSS+1],u-i),v-j)

func ground(x: float, z: float) -> float:
	return sample(high,x,z)

func spot(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x,ground(x,z)+lift,z)

func walkable(x: float, z: float) -> bool:
	return bowl(x,z)<.9

func slick_at(body: Object, at: Vector3) -> float:
	if body==ground_body: return maxf(flooded,smoothstep(.42,.6,sample(glaze,at.x,at.z)))
	return super(body,at)

func ground_mesh() -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tints := PackedColorArray()
	var index := PackedInt32Array()
	for j in DEEP:
		for i in ACROSS:
			var k := j*ACROSS+i
			var x := float(i-HALF.x)
			var z := float(j-HALF.y)
			verts.append(Vector3(x,high[k],z))
			var l := high[k-1] if i>0 else high[k]
			var r := high[k+1] if i<ACROSS-1 else high[k]
			var u := high[k-ACROSS] if j>0 else high[k]
			var d := high[k+ACROSS] if j<DEEP-1 else high[k]
			normals.append(Vector3(l-r,2.0,u-d).normalized())
			var tint := MELT
			for scoop in SCOOPS:
				var gap: float=Vector2(x,z).distance_to(scoop[0])/scoop[1]
				tint=tint.lerp(scoop[3],1.0-smoothstep(.84,1.02,gap+.05*sin(x*.6)*cos(z*.7)))
			tint=tint.lerp(Color("e4e6ff"),smoothstep(.8,.95,bowl(x,z)))
			tints.append(Color(tint,glaze[k]))
	for j in DEEP-1:
		for i in ACROSS-1:
			if bowl(i+.5-HALF.x,j+.5-HALF.y)>1.035: continue
			var a := j*ACROSS+i
			index.append_array(PackedInt32Array([a,a+1,a+ACROSS,a+1,a+ACROSS+1,a+ACROSS]))
	var arrays := Art.blank()
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=tints
	arrays[Mesh.ARRAY_INDEX]=index
	var node := MeshInstance3D.new()
	node.mesh=Art.solid_of(arrays)
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://src/shaders/cream.gdshader")
	mat.set_shader_parameter("noise",Art.noise())
	node.material_override=mat
	var field := Image.create_empty(ACROSS,DEEP,false,Image.FORMAT_RGH)
	for j in DEEP:
		for i in ACROSS:
			var e := bowl(i-HALF.x,j-HALF.y)
			field.set_pixel(i,j,Color(minf(marks[j*ACROSS+i],3.0),smoothstep(.87,.93,e),0))
	mat.set_shader_parameter("runs",ImageTexture.create_from_image(field))
	mat.set_shader_parameter("span",Vector4(-HALF.x,-HALF.y,ACROSS,DEEP))
	wet_paints.append(mat)
	add_child(node)
	ground_body=StaticBody3D.new()
	ground_body.collision_layer=4
	ground_body.collision_mask=0
	var hit := CollisionShape3D.new()
	var shape_map := HeightMapShape3D.new()
	shape_map.map_width=ACROSS
	shape_map.map_depth=DEEP
	shape_map.map_data=high
	hit.shape=shape_map
	ground_body.add_child(hit)
	add_child(ground_body)

func dish() -> void:
	# Cut-glass boat, foot and saucer seen from below when somebody falls past.
	var profile := [Vector2(.18,-46),Vector2(.34,-44),Vector2(.3,-42),Vector2(.1,-39),Vector2(.09,-31),Vector2(.2,-27),Vector2(.55,-18),Vector2(.86,-7),Vector2(1.0,5),Vector2(1.045,11.2),Vector2(1.06,11.6),Vector2(1.045,12.0),Vector2(1.02,11.2),Vector2(1.0,8.2)]
	var glass := Art.finish(Art.part(scenery,Art.solid_of(Art.lathe(profile,72)),Vector3.ZERO,Vector3(DISH.x,1,DISH.y),Color("cfe4ff")),Art.GLOSS)
	glass.position.y=-1.0
	for i in 40:
		var a := TAU*i/40.0
		var rib := Vector3(cos(a)*DISH.x,0,sin(a)*DISH.y)
		Art.finish(Art.beam(scenery,rib*.62+Vector3.DOWN*16.6,rib*1.03+Vector3.UP*9.5,1.2,Color("eef6ff")),Art.GLOSS)

func banana_wall(s: int) -> void:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 41:
		var f := i/40.0
		var x := lerpf(-84,84,f)
		var bend := sqrt(maxf(0.0,1.0-pow(x/104.0,2.0)))
		path.append(Vector3(x,4.0+17.0*pow(absf(f-.5)*2.0,2.6),s*(5.0+61.0*bend)))
		radii.append(8.2*(.3+.7*pow(sin(PI*clampf(f*.94+.03,0,1)),.42)))
	var body := loft(path,radii,30,.045)
	Art.finish(Art.part(scenery,body,Vector3.ZERO,Vector3.ONE,Color("ffd62e")),Art.CREAMY)
	hull(body.surface_get_arrays(0),.3)
	for end in 2:
		var tip: Vector3=path[0] if end==0 else path[40]
		var way: Vector3=(path[0]-path[1]).normalized() if end==0 else (path[40]-path[39]).normalized()
		var stem := Art.disc(scenery,tip+way*1.5,5.0 if end else 4.4,4.2,Color("5a3a1c") if end else Color("a8b83a"),.72)
		stem.quaternion=Quaternion(Vector3.UP,way)
		if end==0:
			var cap := Art.disc(scenery,tip+way*4.4,3.4,2.6,Color("5a3a1c"),.86)
			cap.quaternion=stem.quaternion
	for i in 34:
		var f := random.randf_range(.06,.94)
		var p := path[int(f*40)]
		var a := random.randf_range(.1,PI-.1)
		var fleck := Art.oval(scenery,p+Vector3(0,sin(a),cos(a))*radii[int(f*40)]*.985,Vector3(random.randf_range(.5,2.6),.36,random.randf_range(.3,.9)),Color("7a4a1c"))
		fleck.rotation.x=PI*.5-a

# ---------------------------------------------------------------- toppings

func toppings() -> void:
	# The cherry on top.
	var peak := spot(0,-6)
	Art.finish(Art.oval(scenery,peak+Vector3.UP*3.3,Vector3.ONE*7.6,Color("e0143a")),Art.GLOSS)
	var stalk := Vector3.ZERO
	for i in 9:
		var next := stalk+Vector3(.26+.07*i,.86-.05*i,.1)
		Art.beam(scenery,peak+Vector3.UP*6.9+stalk,peak+Vector3.UP*6.9+next,.34-.012*i,Color("5e7a2c"))
		stalk=next
	var core := StaticBody3D.new()
	core.collision_layer=4
	core.collision_mask=0
	var ball := CollisionShape3D.new()
	ball.shape=SphereShape3D.new()
	ball.shape.radius=3.75
	core.add_child(ball)
	add_child(core)
	core.position=peak+Vector3.UP*3.3
	core.set_meta("slick",.8)
	cover.append(Rect2(-3.2,-9.2,6.4,6.4))
	for i in 12:
		var a := TAU*i/12.0
		Art.finish(Art.oval(scenery,peak+Vector3(cos(a)*4.3,.45,sin(a)*4.3),Vector3(3.1,1.7,3.1),Color("fffaf0")),Art.CREAMY)
	# An upturned cone crowns the mint scoop.
	var mint := spot(54,4)
	var cone := [Vector2(0,-.6),Vector2(5.4,-.6),Vector2(5.5,.5),Vector2(5.2,.9),Vector2(.5,13.4),Vector2(0,13.8)]
	var shell := Art.turned(scenery,cone,Color("eab067"),Art.WAFFLE,32)
	shell.position=mint
	convex(Art.lathe(cone,16)[Mesh.ARRAY_VERTEX],Transform3D(Basis.IDENTITY,mint))
	cover.append(Rect2(49,-1,10,10))
	# A cocktail umbrella shades the strawberry summit.
	var pole := spot(-54,4)
	pillar(pole+Vector3.UP*4.5,Vector3(.5,9.2,.5))
	Art.finish(Art.disc(scenery,pole+Vector3.UP*4.6,.42,9.4,Color("f3d9a0")),Art.WOOD)
	brolly=Art.group(self,pole+Vector3.UP*8.2)
	for i in 16:
		var rows := []
		for j in 6:
			var f := j/5.0
			var row := []
			for k in 4:
				var a := TAU*(i+k/3.0)/16.0
				var r := .2+7.4*f
				row.append(Vector3(cos(a)*r,2.3*(1.0-f*f)-.5*f*pow(absf(k/3.0-.5)*2.0,2.0),sin(a)*r))
			rows.append(row)
		var wedge := Art.part(brolly,Art.surface(rows),Vector3.ZERO,Vector3.ONE,[Color("ff4f7b"),Color("fff3d6"),Color("29b6d8"),Color("fff3d6")][i%4])
		wedge.set_meta("leaf",true)
		Art.beam(brolly,Vector3(0,.6,0),Vector3(cos(TAU*i/16.0)*7.4,-.55,sin(TAU*i/16.0)*7.4),.07,Color("d9a45c"))
	Art.bake(brolly)
	# Rolled wafers planted in the ice cream.
	for entry in [[Vector2(-30,-24),.34,1.2],[Vector2(-25,-20),-.12,.4],[Vector2(29,-27),.3,-1.2],[Vector2(34,-22),-.2,.7],[Vector2(-21,27),.2,2.4],[Vector2(23,29),.26,-2.2],[Vector2(-78,-14),.22,.2],[Vector2(79,-12),.26,3.0]]:
		wafer(entry[0],entry[1],entry[2])
	for at in [Vector2(-27,8),Vector2(27,8),Vector2(-27,-37),Vector2(27,-39),Vector2(0,43),Vector2(-81,8),Vector2(81,8)]:
		bouncer(spot(at.x,at.y,-.25),2.15,19.0,Color("fff8ee"))
	# Candy rails. Two link the summits and one laps the whole dish.
	rail([spot(-46,1,1.5),Vector3(-34,14.5,0),Vector3(-22,16,-3),spot(-9,-6,2.0)],Color("ff3d5e"),Art.STRIPE)
	rail([spot(9,-6,2.0),Vector3(22,16,-3),Vector3(34,14.5,0),spot(46,1,1.5)],Color("21b573"),Art.STRIPE)
	var lap := []
	for i in 28:
		var a := TAU*i/28.0
		var x := cos(a)*DISH.x*.885
		var z := sin(a)*DISH.y*.885
		lap.append(spot(x,z,1.7))
	rail(lap,Color("ff8a2a"),Art.STRIPE,true,11.0)

func wafer(at: Vector2, lean: float, turn: float) -> void:
	var base := spot(at.x,at.y,-1.6)
	var tube := [Vector2(.7,0),Vector2(1.5,0),Vector2(1.5,15),Vector2(1.1,15.1),Vector2(.7,14.6),Vector2(.7,12)]
	var frame := Transform3D(Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,lean),base)
	shape(Art.lathe(tube,22),Color("d99a55"),Art.WAFFLE,frame)
	for y in [2.6,6.2,9.8,13.4]:
		shape(Art.lathe([Vector2(1.5,y-.5),Vector2(1.58,y-.4),Vector2(1.58,y+.4),Vector2(1.5,y+.5)],22),CHOC_LIT,Art.GLOSS,frame)
	convex(Art.lathe([Vector2(0,0),Vector2(1.55,0),Vector2(1.55,15),Vector2(0,15)],12)[Mesh.ARRAY_VERTEX],frame)
	cover.append(Rect2(at.x-1.8,at.y-1.8,3.6,3.6))

## Breakable chocolate cover, scored into squares like the real thing.
func slab(x: float, z: float, size: Vector3, white := false) -> void:
	var tint := Color("f7e3c0") if white else CHOC
	var base := block(spot(x,z,-.35),size.x,size.y+.35,size.z)
	pieces[-1].tints=[tint,tint.lightened(.15)]
	Art.finish(Art.box(base,Vector3(0,size.y*.5+.17,0),Vector3(size.x*.96,size.y+.3,size.z*.92),tint),Art.GLOSS)
	var across := maxi(1,roundi(size.x/1.0))
	var tall := maxi(1,roundi(size.y/.9))
	for s in [-1,1]:
		for i in across:
			for j in tall:
				Art.finish(Art.box(base,Vector3((i+.5)/across*size.x*.96-size.x*.48,.35+(j+.5)*size.y/tall,s*size.z*.47),Vector3(size.x/across*.8,size.y/tall*.78,.2),tint.lightened(.09)),Art.GLOSS)
	var deep := maxi(1,roundi(size.z/1.0))
	for i in across:
		for j in deep:
			Art.finish(Art.box(base,Vector3((i+.5)/across*size.x*.96-size.x*.48,size.y+.33,(j+.5)/deep*size.z*.92-size.z*.46),Vector3(size.x/across*.8,.18,size.z/deep*.76),tint.lightened(.12)),Art.GLOSS)

func fort() -> void:
	for s in [-1,1]:
		for entry in [[-34,33,3.2,1.5],[-12,31,2.2,2.6],[12,32,4.2,1.4],[36,30,2.2,2.7],[-70,22,3.4,1.5],[70,20,2.4,2.6],[-8,51,4.2,1.4],[-44,46,2.2,2.5],[45,45,3.4,1.5]]:
			slab(entry[0],entry[1]*s if s>0 else -entry[1]-2,Vector3(entry[2],entry[3],1.5),(int(entry[0])+s)%3==0)
	for scoop in SCOOPS:
		var c: Vector2=scoop[0]
		for i in 3:
			var a := TAU*i/3.0+c.x*.02+.3
			var at := c+Vector2.from_angle(a)*(9.2 if c.x!=0 else 10.4)
			slab(at.x,at.y,Vector3(2.3,1.45,1.3),i==1)

func sprinkles() -> void:
	var multi := MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_colors=true
	var pill := CapsuleMesh.new()
	pill.radius=.09
	pill.height=.62
	pill.radial_segments=8
	pill.rings=2
	multi.mesh=pill
	var spots := []
	for i in 2600:
		var x := random.randf_range(-DISH.x,DISH.x)*.86
		var z := random.randf_range(-DISH.y,DISH.y)*.86
		if bowl(x,z)<.86 and sample(glaze,x,z)<.1: spots.append(Vector2(x,z))
	multi.instance_count=spots.size()
	for i in spots.size():
		var p: Vector2=spots[i]
		var turn := Basis.from_euler(Vector3(PI*.5+random.randf_range(-.35,.35),random.randf()*TAU,0))
		multi.set_instance_transform(i,Transform3D(turn,spot(p.x,p.y,.05)))
		multi.set_instance_color(i,Color([Color("ff4d74"),Color("34c5e8"),Color("ffcf33"),Color("8f5bea"),Color("4fd67c"),Color("ffffff")][i%6],Art.code(Art.GLOSS)))
	var node := MultiMeshInstance3D.new()
	node.multimesh=multi
	node.material_override=Art.toy()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end=70
	add_child(node)

func listing() -> void:
	for at in [Vector2(0,20),Vector2(-14,-46),Vector2(14,46),Vector2(-40,36),Vector2(40,-40),Vector2(-20,14),Vector2(20,14),Vector2(-68,-20),
		Vector2(68,-24),Vector2(-60,30),Vector2(60,30),Vector2(-54,12),Vector2(54,-6),Vector2(-8,-14),Vector2(9,4),Vector2(0,-46),Vector2(-28,-8),Vector2(28,-8)]:
		spawns.append(spot(at.x,at.y))
	for s in [1,-1]:
		for entry in [[8,-2,4],[52,-6,4],[-52,13,4],[17,24,0],[-15,38,5],[31,36,1],[44,-30,5],[62,34,0],[30,2,5],[7,30,3],[74,4,5],[-34,-30,0],[20,-44,3],[-6,8,5]]:
			prop_list.append([spot(entry[0]*s,entry[1]*(1 if s>0 else .93)),entry[2]])
	for at in [Vector2(0,30),Vector2(-27,20),Vector2(27,20),Vector2(-60,-24),Vector2(60,-28),Vector2(0,-52),Vector2(-62,10),Vector2(62,10),Vector2(-38,-40),Vector2(38,42),Vector2(-10,2),Vector2(8,-15)]:
		supply_list.append(spot(at.x,at.y))
	for at in [Vector2(-27,-6),Vector2(27,-6),Vector2(0,24),Vector2(0,-46),Vector2(-47,8),Vector2(47,8),Vector2(-7,-9),Vector2(7,-3),Vector2(-74,18),Vector2(74,18),Vector2(-30,44),Vector2(30,-46)]:
		orb_list.append(spot(at.x,at.y))
	booster(spot(-20,45,.05),Vector3.RIGHT,20.0,9.0)
	booster(spot(20,-47,.05),Vector3.LEFT,20.0,9.0)
	heart=spot(0,18)
	booth=Transform3D(Basis(Vector3.UP,.42),spot(16,33))

func area_name(at: Vector3) -> String:
	for i in 3:
		if Vector2(at.x,at.z).distance_to(SCOOPS[i][0])<SCOOPS[i][1]*.8: return ["STRAWBERRY PEAK","CHERRY PEAK","MINT PEAK"][i]
	if bowl(at.x,at.z)>.84: return "THE RIM"
	return "MELT VALLEY"

func advance(age: float) -> void:
	brolly.rotation.y=age*.25
