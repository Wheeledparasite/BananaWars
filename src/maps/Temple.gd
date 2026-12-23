## Temple of the Golden Peel. Marble islands adrift at dusk, joined by ramps,
## gilded grind rails and rivers of glowing juice that pour into the void.
extends "res://src/Arena.gd"
const MARBLE := Color("fbf3e6")
const WARM := Color("f3dcc0")
const GOLD := Color("f7b733")
const ROCK := Color("7a6a92")
const TURF := Color("57b98a")
const BLOSSOM := Color("ff9ac4")
const TEAL := Color("12b8b0")
const PLAZA := 27.0
const FAR := 64.0
const ISLE := 19.0
const UP := 8.5
const RAMP := Vector2(25.0,FAR-ISLE+1.5)
const RAMP_WIDE := 5.2
const RIVER := Vector2(9.6,13.4)
var plaza: StaticBody3D
var ramps := {}
var idol: Node3D
var halos := []
var juice: ShaderMaterial
var rapids: ShaderMaterial

func build() -> void:
	label="GOLDEN PEEL TEMPLE"
	tagline="Rivers run downhill. So will you."
	fall_word="LOST TO THE VOID"
	splash_tint=Color("ffd98a")
	spray_tint=Color("7dffe9")
	kill_y=-24.0
	cell=1.0
	region=Rect2i(-86,-86,173,173)
	map_scale=.72
	mood.merge({"zenith":Color("28308c"),"middle":Color("9a63c9"),"horizon":Color("ffb27d"),"below":Color("e98aa0"),
		"cloud_lit":Color("ffe2c4"),"cloud_dim":Color("8a63b5"),"sun_tint":Color("ffcf8a"),"sun_color":Color("ffd6a3"),
		"sun_angle":Vector3(-31,-128,0),"sun_power":1.55,"ambient":.95,"cover":.42,"stars":1.0,"aurora":.7,
		"fog":Color("d99ac0"),"fog_depth":.0012,"exposure":.8},true)
	juice=juice_paint(Color("02707d"),Color("3ff0d2"),.35,.3)
	rapids=juice_paint(Color("02707d"),Color("3ff0d2"),.5,.3,Vector2(.055,.011))
	court()
	for i in 4:
		island(i)
		ramp(i)
		slide(i)
	idols()
	for i in 14:
		var a := TAU*i/14.0+random.randf_range(-.2,.2)
		var d := random.randf_range(130,240)
		var at := Vector3(cos(a)*d,random.randf_range(-22,34),sin(a)*d)
		var r := random.randf_range(8,21)
		crag(at,r,r*random.randf_range(1.0,1.8),ROCK,24)
		Art.finish(Art.disc(scenery,at+Vector3.UP*.3,r*2.02,1.2,TURF,.96),Art.GRASS)
		for k in 6: column(at+Vector3(cos(TAU*k/6.0)*r*.55,.8,sin(TAU*k/6.0)*r*.55),r*.75,r*.09,false)
		Art.finish(Art.disc(scenery,at+Vector3.UP*(r*.75+1.4),r*1.5,1.6,MARBLE,.92),Art.MARBLE)
		Art.finish(Art.disc(scenery,at+Vector3.UP*(r*.75+3.6),r*1.2,r*.5,TEAL,.1),Art.GLOSS)
	clouds(52,60,300,-58,-34,Color("ffc9c0"))
	clouds(16,190,360,10,80,Color("ffd9c4"))
	listing()

func way(i: int, turn := 0.0) -> Vector3:
	var a := PI*.5*i+turn
	return Vector3(sin(a),0,cos(a))

func flat_disc(inner: float, outer: float, y: float, mat: Material, sides := 72) -> void:
	var rows := []
	for r in [outer,inner]:
		var row := []
		for i in sides+1: row.append(Vector3(cos(TAU*i/sides)*r,y,sin(TAU*i/sides)*r))
		rows.append(row)
	var node := MeshInstance3D.new()
	node.mesh=Art.surface(rows)
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func column(at: Vector3, h: float, r: float, real := true) -> void:
	var fluted := Art.turned(scenery,[Vector2(0,0),Vector2(r*1.5,0),Vector2(r*1.5,h*.035),Vector2(r*1.2,h*.05),Vector2(r*1.02,h*.075),Vector2(r*1.06,h*.35),Vector2(r*.86,h*.88)],MARBLE,Art.MARBLE,18 if real else 10)
	fluted.position=at
	var crown := Art.turned(scenery,[Vector2(r*.86,h*.86),Vector2(r*.98,h*.89),Vector2(r*.9,h*.91),Vector2(r*1.45,h*.975),Vector2(r*1.5,h),Vector2(0,h)],GOLD,Art.GILT,18 if real else 10)
	crown.position=at
	if real:
		var body := solid(at+Vector3.UP*h*.5,Vector3.ONE)
		var tube := CylinderShape3D.new()
		tube.radius=r*1.1
		tube.height=h
		body.get_child(0).shape=tube
		cover.append(Rect2(at.x-r*1.2,at.z-r*1.2,r*2.4,r*2.4))

# ------------------------------------------------------------ central court

func court() -> void:
	var slab := Art.lathe([Vector2(0,-1.6),Vector2(PLAZA-1.6,-1.6),Vector2(PLAZA-.5,-1.2),Vector2(PLAZA,-.5),Vector2(PLAZA,-.12),Vector2(PLAZA-.12,0),Vector2(0,0)],72)
	shape(slab,WARM,Art.MARBLE)
	plaza=hull(slab)
	crag(Vector3.DOWN*1.5,PLAZA-1.2,30,ROCK,56)
	Art.finish(Art.ring(scenery,Vector3.DOWN*.55,PLAZA+.05,.5,GOLD,false),Art.GILT)
	# Inlaid floor: gilt circles and a sixteen-point compass.
	for r in [RIVER.x-.35,RIVER.y+.35,20.6]:
		shape(Art.lathe([Vector2(r+.22,.0),Vector2(r+.16,.045),Vector2(r-.16,.045),Vector2(r-.22,.0)],72),GOLD,Art.GILT)
	for i in 32:
		var a := TAU*i/32.0
		if absf(fposmod(a+PI*.25,PI*.5)-PI*.5)<.16 or fposmod(a+PI*.25,PI*.5)<.16: continue
		var tile := Art.box(scenery,Vector3(cos(a)*17.3,.012,sin(a)*17.3),Vector3(5.4,.03,1.5 if i%2 else .8),Color("d98a8a") if i%2 else TEAL)
		tile.rotation.y=-a
		Art.finish(tile,Art.MARBLE)
	flat_disc(RIVER.x,RIVER.y,.05,juice)
	# Four channels carry riders from the slides into the ring river.
	for i in 4:
		var out := way(i,PI*.25)
		var side := out.cross(Vector3.UP)
		var strip := MeshInstance3D.new()
		strip.mesh=Art.surface([[out*(RIVER.y-.3)-side*2.0+Vector3.UP*.052,out*(PLAZA-.2)-side*2.0+Vector3.UP*.052],[out*(RIVER.y-.3)+side*2.0+Vector3.UP*.052,out*(PLAZA-.2)+side*2.0+Vector3.UP*.052]])
		strip.material_override=juice
		strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(strip)
		for s in [-1,1]:
			var kerb := Art.beam(scenery,out*(RIVER.y+.1)+side*s*2.15,out*(PLAZA-.6)+side*s*2.15,.26,GOLD)
			Art.finish(kerb,Art.GILT)
	# The colonnade, with a roof ring worth holding.
	for i in 12:
		var a := TAU*(i+.5)/12.0
		column(Vector3(cos(a)*20.6,0,sin(a)*20.6),8.4,.72)
	var ring_beam := Art.lathe([Vector2(18.9,8.4),Vector2(22.3,8.4),Vector2(22.5,8.8),Vector2(22.4,9.5),Vector2(22.9,9.9),Vector2(22.9,10.2),Vector2(18.3,10.2),Vector2(18.3,9.9),Vector2(18.8,9.5),Vector2(18.7,8.8),Vector2(18.9,8.4)],72)
	shape(ring_beam,MARBLE,Art.MARBLE)
	hull(ring_beam)
	for y in [9.0,10.22]: Art.finish(Art.ring(scenery,Vector3.UP*y,22.6 if y<10 else 20.6,.12,GOLD,false),Art.GILT)
	# Gilded balustrades double as grind rails between every gate.
	for i in 8:
		var from := PI*.25*i+(.24 if i%2==0 else .14)
		var to := PI*.25*(i+1)-(.14 if i%2==0 else .24)
		var knots := []
		for k in 6:
			var a := lerpf(from,to,k/5.0)
			knots.append(Vector3(sin(a)*(PLAZA-.8),1.15,cos(a)*(PLAZA-.8)))
		rail(knots,GOLD,Art.GILT,false,2.2)
	for i in 4:
		var out := way(i,PI*.25)
		falls(out*(PLAZA-.3)+out.cross(Vector3.UP)*5.6,out)
		falls(out*(PLAZA-.3)-out.cross(Vector3.UP)*5.6,out)
	for i in 4:
		var out := way(i,PI*.25)
		var side := out.cross(Vector3.UP)
		for s in [-1,1]:
			barrier(out*16.4+side*s*5.0,out,2.4,1.35)
	for i in 4: bouncer(way(i,PI*.125)*23.8+Vector3.DOWN*.1,1.35,17.5,Color("ffe9f2"),false)

func falls(at: Vector3, out: Vector3) -> void:
	var points := smooth_path([at-out*1.2+Vector3.UP*.06,at+out*.4+Vector3.UP*.04,at+out*1.7-Vector3.UP*2.4,at+out*2.5-Vector3.UP*11,at+out*2.9-Vector3.UP*30],1.2)
	var node := MeshInstance3D.new()
	node.mesh=Art.solid_of(sweep(points,PackedVector2Array([Vector2(-1.5,0),Vector2(-.6,.16),Vector2(.6,.16),Vector2(1.5,0)])))
	node.material_override=rapids
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

## Breakable marble screen with gilt trim.
func barrier(at: Vector3, facing: Vector3, wide: float, tall: float) -> void:
	var swap := absf(facing.x)>absf(facing.z)
	var size := Vector3(.9 if swap else wide,tall,wide if swap else .9)
	var y := ground(at.x,at.z)
	var base := block(Vector3(at.x,y,at.z),size.x,size.y,size.z)
	pieces[-1].tints=[MARBLE,GOLD]
	Art.finish(Art.box(base,Vector3(0,tall*.5,0),Vector3(size.x*.88,tall-.1,size.z*.96),MARBLE),Art.MARBLE)
	for h in [.1,tall-.08]: Art.finish(Art.box(base,Vector3(0,h,0),Vector3(size.x+.06,.18,size.z+.06),GOLD),Art.GILT)
	for s in [-1,1]:
		var face := Vector3(s*size.x*.46,tall*.5,0) if swap else Vector3(0,tall*.5,s*size.z*.46)
		Art.finish(Art.oval(base,face,Vector3(.12,tall*.55,wide*.5) if swap else Vector3(wide*.5,tall*.55,.12),TEAL),Art.GLOSS)

# ---------------------------------------------------------------- outskirts

func island(i: int) -> void:
	var c := way(i)*FAR+Vector3.UP*UP
	var top := Art.lathe([Vector2(0,-1.9),Vector2(ISLE-1.0,-1.9),Vector2(ISLE-.1,-1.1),Vector2(ISLE,-.35),Vector2(ISLE-.35,0),Vector2(0,0)],56)
	shape(top,TURF,Art.GRASS,Transform3D(Basis.IDENTITY,c))
	hull(top,0,Transform3D(Basis.IDENTITY,c))
	crag(c+Vector3.DOWN*1.8,ISLE-.8,23,ROCK)
	var floor_disc := Art.lathe([Vector2(11.2,0),Vector2(11.0,.07),Vector2(0,.07)],48)
	shape(floor_disc,WARM,Art.MARBLE,Transform3D(Basis.IDENTITY,c))
	for r in [11.1,6.2]:
		shape(Art.lathe([Vector2(r+.2,.02),Vector2(r+.14,.11),Vector2(r-.14,.11),Vector2(r-.2,.02)],48),GOLD,Art.GILT,Transform3D(Basis.IDENTITY,c))
	var out := way(i)
	var side := out.cross(Vector3.UP)
	if i%2==0:
		# A moon gate frames the way back to the court.
		var gate := Art.group(scenery,c+out*12.2+Vector3.UP*5.2)
		gate.rotation.y=atan2(out.x,out.z)
		var torus := Art.ring(gate,Vector3.ZERO,4.9,.95,MARBLE,false)
		torus.rotation.x=PI*.5
		Art.finish(torus,Art.MARBLE)
		for r in [4.35,5.45]:
			var trim := Art.ring(gate,Vector3.ZERO,r,.24,GOLD,false)
			trim.rotation.x=PI*.5
			Art.finish(trim,Art.GILT)
		var stone := TorusMesh.new()
		stone.inner_radius=4.4
		stone.outer_radius=5.4
		stone.rings=28
		stone.ring_segments=6
		hull(stone.surface_get_arrays(0),0,Transform3D(gate.basis*Basis(Vector3.RIGHT,PI*.5),gate.position))
	else:
		# A little rotunda with a glazed roof.
		var at := c+out*8.0
		for k in 6: column(at+Vector3(cos(TAU*(k+.5)/6.0)*4.6,.05,sin(TAU*(k+.5)/6.0)*4.6),5.2,.42)
		var roof := Art.lathe([Vector2(4.2,5.2),Vector2(5.5,5.2),Vector2(5.6,5.6),Vector2(5.2,5.9),Vector2(3.6,7.5),Vector2(1.2,8.5),Vector2(0,8.7)],36)
		shape(roof,TEAL,Art.GLOSS,Transform3D(Basis.IDENTITY,at))
		hull(roof,.85,Transform3D(Basis.IDENTITY,at))
		Art.finish(Art.oval(scenery,at+Vector3.UP*9.1,Vector3.ONE*1.3,GOLD),Art.GILT)
	for entry in [[-12,6,5.4],[11,9.5,6.4],[14.5,-3,4.8]]:
		blossom(c+side*entry[0]+out*entry[1],entry[2])
	for entry in [[-6,-6,2.6,1.4],[6,-7,2.6,1.4],[-9,1,2.2,2.3],[8.6,2,2.2,2.3]]:
		barrier(c+side*entry[0]+out*entry[1],out,entry[2],entry[3])
	bouncer(c-side*14.8-out*4.5+Vector3.DOWN*.12,1.4,17.5,Color("ffe9f2"),false)

func blossom(at: Vector3, h: float) -> void:
	var trunk := Vector3.ZERO
	var tint := Color("6b4536")
	for i in 6:
		var next := trunk+Vector3(sin(i*1.3+at.x)*.3,h/6.0,cos(i*1.7+at.z)*.3)
		Art.finish(Art.beam(scenery,at+trunk,at+next,.62-.07*i,tint),Art.WOOD)
		trunk=next
	for i in 13:
		var a := i*2.4
		var r := h*.42*sqrt((i+.5)/13.0)
		var puff := Art.oval(scenery,at+trunk+Vector3(cos(a)*r,random.randf_range(-.4,.9)-r*.22,sin(a)*r),Vector3(1.0,.78,1.0)*h*random.randf_range(.34,.5),BLOSSOM.lerp(Color("fff0f4"),random.randf()*.55))
		puff.set_meta("leaf",true)
	cover.append(Rect2(at.x-.6,at.z-.6,1.2,1.2))
	pillar(at+Vector3.UP*h*.4,Vector3(.7,h*.8,.7))

func ramp(i: int) -> void:
	var out := way(i)
	var path := PackedVector3Array()
	for k in 25:
		var f := k/24.0
		path.append(out*lerpf(RAMP.x,RAMP.y,f)+Vector3.UP*UP*smoothstep(0.0,1.0,f))
	var w := RAMP_WIDE
	var deck := sweep(path,PackedVector2Array([Vector2(w,-.9),Vector2(w,0),Vector2(-w,0),Vector2(-w,-.9),Vector2(-w+.8,-1.5),Vector2(w-.8,-1.5),Vector2(w,-.9)]))
	shape(deck,WARM,Art.MARBLE)
	var body := hull(deck)
	ramps[body]=i
	var lining := MeshInstance3D.new()
	lining.mesh=Art.solid_of(sweep(path,PackedVector2Array([Vector2(1.7,.045),Vector2(-1.7,.045)])))
	lining.material_override=rapids
	lining.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lining)
	for s in [-1,1]:
		var knots := []
		for k in range(0,25,4): knots.append(path[k]+out.cross(Vector3.UP)*s*(w-.35)+Vector3.UP*1.1)
		rail(knots,GOLD,Art.GILT,false,2.6)
		var kerb := sweep(path,PackedVector2Array([Vector2(s*1.85+.14,.0),Vector2(s*1.85+.09,.12),Vector2(s*1.85-.09,.12),Vector2(s*1.85-.14,.0)]))
		shape(kerb,GOLD,Art.GILT)

func slide(i: int) -> void:
	var a := way(i)
	var b := way(i,PI*.5)
	var mid := way(i,PI*.25)
	var side := a.cross(Vector3.UP)
	# Leave the island sideways, swing wide over the void, dive for the court.
	var toward: float=signf(side.dot(b))
	var start := a*(FAR-3.0)+side*toward*(ISLE-2.2)+Vector3.UP*(UP+.05)
	chute([start,start+side*toward*7.0+Vector3.UP*-1.0,a*(FAR-10.0)+side*toward*32.0+Vector3.UP*4.4,mid*58+Vector3.UP*3.2,mid*44+Vector3.UP*1.5,mid*34+Vector3.UP*.3,mid*(PLAZA-.8)+Vector3.UP*-.02],4.6,1.25,MARBLE,Art.MARBLE,rapids)
	# Stepping stones on the far side of the slide, home to the best loot.
	var stone := mid*47.0+Vector3.UP*11.5+(b-a)*4.0
	var cap := Art.lathe([Vector2(0,-.9),Vector2(3.9,-.9),Vector2(4.5,-.3),Vector2(4.3,0),Vector2(0,0)],28)
	shape(cap,TURF,Art.GRASS,Transform3D(Basis.IDENTITY,stone))
	hull(cap,0,Transform3D(Basis.IDENTITY,stone))
	crag(stone+Vector3.DOWN*.8,3.9,7,ROCK,20)
	Art.finish(Art.ring(scenery,stone+Vector3.UP*.04,2.5,.18,GOLD),Art.GILT)
	orb_list.append(stone)

func idols() -> void:
	var plinth := Art.lathe([Vector2(5.4,0),Vector2(5.4,.45),Vector2(4.9,.5),Vector2(4.9,.95),Vector2(4.4,1.0),Vector2(3.6,1.25),Vector2(3.3,2.6),Vector2(3.9,2.9),Vector2(3.9,3.2),Vector2(0,3.2)],40)
	shape(plinth,MARBLE,Art.MARBLE)
	hull(plinth)
	cover.append(Rect2(-4.4,-4.4,8.8,8.8))
	for y in [.47,.97,3.05]: Art.finish(Art.ring(scenery,Vector3.UP*y,5.3 if y<.6 else (4.8 if y<1.1 else 3.85),.13,GOLD,false),Art.GILT)
	idol=Art.group(self,Vector3.UP*8.6)
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for k in 25:
		var f := k/24.0
		var bend := lerpf(-1.12,1.12,f)
		path.append(Vector3(cos(bend)*5.4-4.2,sin(bend)*5.0,0))
		radii.append(1.15*(.24+.76*pow(sin(PI*clampf(f*.93+.035,0,1)),.5)))
	Art.finish(Art.part(idol,loft(path,radii,24,.06,Vector3.BACK),Vector3.ZERO,Vector3.ONE,Color("ffc62e")),Art.GILT)
	var stem := Art.disc(idol,path[24]+(path[24]-path[23]).normalized()*.4,.75,1.1,Color("9a6a1e"),.8)
	stem.quaternion=Quaternion(Vector3.UP,(path[24]-path[23]).normalized())
	Art.bake(idol)
	for k in 3:
		var halo := Art.group(self,Vector3.UP*8.6)
		Art.finish(Art.ring(halo,Vector3.ZERO,6.1+k*.9,.16,GOLD,false),Art.GILT)
		for m in 6: Art.finish(Art.oval(halo,Vector3(cos(TAU*m/6.0),0,sin(TAU*m/6.0))*(6.1+k*.9),Vector3.ONE*.55,Color("7dffe6")),Art.GLOW)
		Art.bake(halo)
		halos.append(halo)
	var lamp := OmniLight3D.new()
	lamp.position=Vector3.UP*8
	lamp.light_color=Color("ffc56b")
	lamp.light_energy=3.2
	lamp.omni_range=26
	add_child(lamp)
	# One long gilded loop runs past every island.
	var loop := []
	for k in 24:
		var a := TAU*k/24.0
		var at_isle := pow(absf(cos(a*2.0)),3.0)
		loop.append(Vector3(sin(a),0,cos(a))*(FAR+6.0*at_isle-9.0*(1.0-at_isle))+Vector3.UP*(UP+1.6+4.6*(1.0-at_isle)))
	rail(loop,GOLD,Art.GILT,true)

func listing() -> void:
	for i in 4:
		var out := way(i)
		var side := out.cross(Vector3.UP)
		var c := out*FAR+Vector3.UP*UP
		spawns.append_array([c-out*2.0,c-side*10.5-out*2.0,c+side*5.5-out*11.0,out*23.4+side*3.6,way(i,PI*.25)*21.0+way(i,-PI*.25)*3.8])
		supply_list.append_array([c-out*9.0,way(i,PI*.125)*15.2,out*7.4])
		orb_list.append_array([c+out*(12.2 if i%2==0 else 8.0),out*15.6])
		for entry in [[c+side*3.0-out*3.0,4],[c-side*7.5+out*8.0,0 if i%2 else 1],[c+side*13.0-out*8.5,5],[out*17.6-side*4.6,5 if i%2 else 3],[way(i,PI*.25)*23.5+way(i,-PI*.25)*4.6,4 if i%2 else 0]]:
			prop_list.append(entry)
	for i in 4: booster(way(i)*(RAMP.x-1.2)-way(i).cross(Vector3.UP)*3.4+Vector3.UP*.06,way(i),21.0,9.5)
	heart=Vector3(0,0,15.6)
	booth=Transform3D(Basis(Vector3.UP,.1),Vector3(.6,0,16.0))

# ------------------------------------------------------------------ queries

func ground(x: float, z: float) -> float:
	var r := Vector2(x,z).length()
	if r<PLAZA: return 0.0
	for i in 4:
		var out := way(i)
		var along := x*out.x+z*out.z
		if along<20: continue
		if Vector2(x-out.x*FAR,z-out.z*FAR).length()<ISLE: return UP
		if along<=RAMP.y and absf(x*out.z-z*out.x)<RAMP_WIDE: return UP*smoothstep(0.0,1.0,(along-RAMP.x)/(RAMP.y-RAMP.x))
	return -80.0

func walkable(x: float, z: float) -> bool:
	for off in [Vector2(.9,0),Vector2(-.9,0),Vector2(0,.9),Vector2(0,-.9)]:
		if ground(x+off.x,z+off.y)<-50: return false
	return true

func slick_at(body: Object, at: Vector3) -> float:
	if body==plaza:
		var r := Vector2(at.x,at.z).length()
		if r>RIVER.x and r<RIVER.y: return 1.0
		if r>=RIVER.y and absf(absf(at.x)-absf(at.z))<2.0*sqrt(2.0): return 1.0
		return flooded
	if ramps.has(body):
		var out := way(ramps[body])
		return maxf(flooded,1.0 if absf(at.x*out.z-at.z*out.x)<1.75 else 0.0)
	return super(body,at)

func area_name(at: Vector3) -> String:
	if Vector2(at.x,at.z).length()<PLAZA: return "ROOF RING" if at.y>9 else "IDOL COURT"
	for i in 4:
		if Vector2(at.x,at.z).distance_to(Vector2(way(i).x,way(i).z)*FAR)<ISLE+2: return ["MOON GATE","SUN ROTUNDA","STAR GATE","TIDE ROTUNDA"][i]
	return "THE LONG WAY DOWN" if at.y<-3 else "JUICE FALLS"

func advance(age: float) -> void:
	idol.rotation.y=age*.5
	idol.position.y=8.6+sin(age*1.1)*.35
	for k in 3: halos[k].rotation=Vector3(age*(.21+.07*k),age*(.3-.05*k),k*1.1+age*.17)
