## Every spark, splash, bolt and explosion. Particles are written once and then
## animated in the shader, so a busy fight costs one draw call and no loop.
extends Node3D
const Art := preload("res://src/Art.gd")
const Guns := preload("res://Models/Weapons/Arsenal.gd")
const LIMIT := 1400
enum { PUFF, DOT, SHRED }
@onready var game=get_parent()
var dots := MultiMesh.new()
var ink := ShaderMaterial.new()
var cursor := 0
var clock := 0.0
var lamps := []
var bolts := []
var tethers := {}
var chunks := []
var rings := []
var density := 1.0

func _ready() -> void:
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	var quad := QuadMesh.new()
	dots.transform_format=MultiMesh.TRANSFORM_3D
	dots.use_colors=true
	dots.use_custom_data=true
	dots.mesh=quad
	dots.instance_count=LIMIT
	RenderingServer.multimesh_set_physics_interpolated(dots.get_rid(),false)
	for i in LIMIT: dots.set_instance_transform(i,Transform3D(Vector3.ZERO,Vector3.ZERO,Vector3(-99,.01,1),Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh=dots
	ink.shader=preload("res://src/shaders/spark.gdshader")
	ink.set_shader_parameter("soft",Art.soft())
	node.material_override=ink
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb=AABB(Vector3(-400,-200,-400),Vector3(800,500,800))
	add_child(node)
	for i in 9:
		var lamp := OmniLight3D.new()
		lamp.visible=false
		lamp.shadow_enabled=false
		lamp.omni_attenuation=1.4
		add_child(lamp)
		lamps.append({"node":lamp,"time":0.0,"life":1.0,"power":0.0})
	for i in 26: bolts.append(make_bolt())
	for i in 10:
		var hoop := Art.ring(self,Vector3.ZERO,1,.1,Color.WHITE)
		hoop.material_override=StandardMaterial3D.new()
		hoop.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		hoop.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		hoop.visible=false
		rings.append({"node":hoop,"time":0.0,"life":1.0,"radius":1.0,"color":Color.WHITE})

static func strip() -> ArrayMesh:
	if Art.shapes.has("bolt"): return Art.shapes.bolt
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for strand in 5:
		var parts := 34 if strand==0 else 9
		st.set_color(Color(strand/8.0,0,0))
		for i in parts+1:
			for side in 2:
				st.set_color(Color(strand/8.0,0,0))
				st.set_uv(Vector2(i/float(parts),side))
				st.add_vertex(Vector3(i/float(parts),side-.5,0))
			if i<parts:
				for k in [0,1,2,1,3,2]: st.add_index(n+k)
			n+=2
	Art.shapes.bolt=st.commit()
	return Art.shapes.bolt

func make_bolt() -> Dictionary:
	var node := MeshInstance3D.new()
	node.mesh=strip()
	node.custom_aabb=AABB(Vector3(-300,-100,-300),Vector3(600,300,600))
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://src/shaders/bolt.gdshader")
	node.material_override=mat
	node.visible=false
	add_child(node)
	return {"node":node,"mat":mat,"time":0.0,"life":1.0}

func reset() -> void:
	for lamp in lamps:
		lamp.time=0
		lamp.node.visible=false
	for bolt in bolts:
		bolt.time=0
		bolt.node.visible=false
	for hoop in rings:
		hoop.time=0
		hoop.node.visible=false
	for key in tethers.keys(): drop_tether(key)
	for chunk in chunks: chunk.queue_free()
	chunks.clear()

func _process(dt: float) -> void:
	clock+=dt
	ink.set_shader_parameter("clock",clock)
	for lamp in lamps:
		if lamp.time<=0: continue
		lamp.time-=dt
		lamp.node.visible=lamp.time>0
		lamp.node.light_energy=lamp.power*pow(maxf(0,lamp.time/lamp.life),1.6)
	for bolt in bolts:
		if bolt.time<=0: continue
		bolt.time-=dt
		bolt.node.visible=bolt.time>0
		bolt.mat.set_shader_parameter("fade",clampf(bolt.time/bolt.life*1.8,0,1))
	for hoop in rings:
		if hoop.time<=0: continue
		hoop.time-=dt
		var t: float=1.0-clampf(hoop.time/hoop.life,0,1)
		hoop.node.visible=hoop.time>0
		var r: float=hoop.radius*(1.0-pow(1.0-t,3.0))
		hoop.node.scale=Vector3(r,r*.25,r)
		hoop.node.material_override.albedo_color=Color(hoop.color,(1.0-t)*.9)

func emit(at: Vector3, v: Vector3, color: Color, size: float, life: float, opts := {}) -> void:
	var spot := Transform3D(v,Vector3(size,opts.get("end",0.0),opts.get("fall",0.0)),Vector3(clock+opts.get("wait",0.0),life,opts.get("drag",.6)),at)
	dots.set_instance_transform(cursor,spot)
	dots.set_instance_color(cursor,color)
	dots.set_instance_custom_data(cursor,Color(opts.get("floor",-999.0),opts.get("stretch",0.0),opts.get("shape",DOT),opts.get("glow",0.0)))
	cursor=(cursor+1)%LIMIT

func scatter() -> Vector3:
	return Vector3(randfn(0,1),randfn(0,1),randfn(0,1)).normalized()

func amount(n: int) -> int:
	return maxi(1,roundi(n*density))

func lamp(at: Vector3, color: Color, power: float, reach: float, life: float) -> void:
	var pick: Dictionary=lamps[0]
	for item in lamps:
		if item.time<pick.time: pick=item
	pick.node.global_position=at
	pick.node.light_color=color
	pick.node.omni_range=reach
	pick.node.light_energy=power
	pick.node.visible=true
	pick.power=power
	pick.time=life
	pick.life=life

func hoop(at: Vector3, color: Color, radius: float, life := .35) -> void:
	var pick: Dictionary=rings[0]
	for item in rings:
		if item.time<pick.time: pick=item
	pick.node.global_position=at
	pick.node.visible=true
	pick.color=color
	pick.radius=radius
	pick.time=life
	pick.life=life

## Lightning between two points. Forks and jitter are generated in the shader.
func bolt(a: Vector3, b: Vector3, tint := Color("59c8ff"), width := .09, life := .22, jag := .5) -> void:
	var pick: Dictionary=bolts[0]
	for item in bolts:
		if item.time<pick.time: pick=item
	set_bolt(pick.mat,a,b,tint,width,jag)
	pick.mat.set_shader_parameter("fade",1.0)
	pick.node.visible=true
	pick.time=life
	pick.life=life

func set_bolt(mat: ShaderMaterial, a: Vector3, b: Vector3, tint: Color, width: float, jag: float) -> void:
	mat.set_shader_parameter("from",a)
	mat.set_shader_parameter("to",b)
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("width",width)
	mat.set_shader_parameter("jag",jag)
	mat.set_shader_parameter("seed",randf()*50.0)

## A live arc that follows moving hands and cargo until it is dropped.
func tether(key: String, a: Vector3, b: Vector3, tint: Color, width := .055, jag := .34) -> void:
	if not tethers.has(key):
		tethers[key]=make_bolt()
		set_bolt(tethers[key].mat,a,b,tint,width,jag)
	var item: Dictionary=tethers[key]
	item.node.visible=true
	item.mat.set_shader_parameter("from",a)
	item.mat.set_shader_parameter("to",b)
	item.mat.set_shader_parameter("tint",tint)
	item.mat.set_shader_parameter("width",width)

func drop_tether(key: String) -> void:
	if tethers.has(key):
		tethers[key].node.queue_free()
		tethers.erase(key)

func zap_burst(at: Vector3, tint: Color, size := 1.0) -> void:
	for i in amount(roundi(9*size)):
		emit(at,scatter()*randf_range(3,8)*size,tint.lightened(.3),.09*size,randf_range(.18,.42),{"stretch":4.0,"drag":3.0,"glow":2.2,"fall":6.0})
	for i in 3:
		bolt(at,at+scatter()*randf_range(.7,1.5)*size,tint,.04,.13,.5)
	emit(at,Vector3.ZERO,Color(tint,.7),1.5*size,.16,{"shape":PUFF,"glow":1.4,"end":.4})
	lamp(at,tint,3.5*size,6.0*size,.22)

func burst(at: Vector3, color: Color, count: int) -> void:
	for i in amount(count*2):
		emit(at,scatter()*randf_range(1.6,6.4)+Vector3.UP*2.2,color.lightened(randf()*.25),randf_range(.08,.24),randf_range(.45,.95),{"fall":15.0,"floor":at.y-1.2,"end":.03})

func confetti(at: Vector3, count := 60) -> void:
	for i in amount(count):
		var hue := Color.from_hsv(randf(),.75,1.0)
		emit(at+scatter()*.4,Vector3(randf_range(-5,5),randf_range(5,12),randf_range(-5,5)),hue,.16,randf_range(1.4,2.8),{"fall":7.0,"drag":1.2,"shape":SHRED,"floor":at.y-1.0,"end":.12})

func dust(at: Vector3, way: Vector3, count: int, tint := Color("fff3dfb0")) -> void:
	for i in amount(count):
		var v := -way*randf_range(.7,2.6)+Vector3(randf_range(-1,1),randf_range(.4,1.5),randf_range(-1,1))
		emit(at+Vector3(randf_range(-.3,.3),.1,randf_range(-.3,.3)),v,tint,randf_range(.28,.5),randf_range(.35,.7),{"end":1.1,"shape":PUFF,"drag":2.5})

func spray(at: Vector3, way: Vector3, color: Color, count: int, speed := 4.0) -> void:
	for i in amount(count):
		var v := (way+scatter()*.55)*speed*randf_range(.4,1.2)+Vector3.UP*randf_range(.6,2.6)
		emit(at,v,color.lightened(randf()*.3),randf_range(.07,.19),randf_range(.3,.65),{"fall":17.0,"floor":at.y-.05,"stretch":.8,"end":.04})

func impact(at: Vector3, normal: Vector3) -> void:
	for i in amount(7):
		emit(at+normal*.03,(normal+scatter()*.8)*randf_range(2.5,8),Color("ffd35c") if i%2 else Color("fff4d6"),.05,randf_range(.12,.3),{"stretch":5.0,"fall":12.0,"glow":2.0,"drag":2.0})
	emit(at+normal*.1,normal*1.6,Color("fff1d999"),.25,.4,{"shape":PUFF,"end":.9,"drag":3.0})

func tracer(a: Vector3, b: Vector3, color: Color, width: float) -> void:
	var length := a.distance_to(b)
	if length<.05: return
	var way := (b-a)/length
	var size := width*3.0
	emit((a+b)*.5,way*.001,Color(color.lightened(.35),.85),size,.09,{"stretch":length/size-1.0,"glow":2.4,"shape":SHRED,"drag":0.0})

func casing(at: Vector3, frame: Basis, inherited: Vector3, tint: Color) -> void:
	var v := frame*Vector3(randf_range(2,3.3),randf_range(2.4,3.8),.5)+inherited*.4
	emit(at+frame*Vector3(.12,.12,-.07),v,tint,.075,.9,{"fall":17.0,"floor":at.y-1.15,"stretch":1.1,"end":.07,"drag":.2})

func muzzle(at: Vector3, way: Vector3, tint: Color, size: float) -> void:
	lamp(at,tint,2.6,5.0,.08)
	emit(at+way*size*.5,way*.01,tint,size*1.3,.06,{"stretch":1.1,"glow":2.6})
	emit(at+way*size*.4,way*.01,Color("fffbe8"),size*.7,.05,{"stretch":1.4,"glow":3.0})
	for i in amount(4):
		emit(at,(way+scatter()*.35)*randf_range(5,13),tint.lightened(.4),.05,randf_range(.06,.14),{"stretch":4.0,"glow":2.0,"drag":4.0})
	emit(at+way*.2,way*2.0+Vector3.UP*.5,Color("fff6e64d"),size*.6,.35,{"shape":PUFF,"end":size*2.4,"drag":4.0})

func explode(at: Vector3, radius: float, tint := Color("ff9a35")) -> void:
	lamp(at+Vector3.UP,tint,9.0,radius*2.4,.42)
	hoop(at+Vector3.UP*.15,Color("fff0c2"),radius*1.15,.38)
	emit(at,Vector3.ZERO,Color("fffae0"),radius*1.5,.13,{"shape":PUFF,"glow":3.0,"end":radius*.7})
	for i in amount(16):
		var way := scatter()
		way.y=absf(way.y)*.8
		emit(at+way*radius*.1,way*radius*randf_range(1.6,3.6),[Color("ffcf4a"),Color("ff8a2a"),Color("ff5a2e")][i%3],radius*randf_range(.18,.36),randf_range(.24,.46),{"drag":5.0,"glow":1.5,"end":.05})
	for i in amount(12):
		var way := scatter()
		way.y=absf(way.y)+.4
		emit(at+way*radius*.16,way*radius*randf_range(.7,1.7),Color(Color("6b5a63") if i%2 else Color("a08c86"),.75),radius*.3,randf_range(.7,1.5),{"shape":PUFF,"drag":2.6,"end":radius*.72,"fall":-1.4,"wait":.05})
	for i in amount(22):
		var way := scatter()
		way.y=absf(way.y)+.15
		emit(at,way*randf_range(8,21),Color("ffe28a"),.09,randf_range(.35,.8),{"stretch":4.0,"fall":17.0,"glow":2.2,"drag":1.1,"floor":at.y-.6})

func splash(at: Vector3, tint: Color, radius: float) -> void:
	hoop(at+Vector3.UP*.1,tint.lightened(.3),radius,.3)
	for i in amount(26):
		var way := scatter()
		way.y=absf(way.y)*1.6+.5
		emit(at,way*randf_range(2.4,8.5),tint.lightened(randf()*.35),randf_range(.1,.32),randf_range(.5,1.0),{"fall":17.0,"floor":at.y-.2,"stretch":.5,"end":.05})

## Broken cover becomes real rigid bodies that tumble, slide and pile up.
func rubble(at: Vector3, size: Vector3, tints: Array, count: int, push := Vector3.ZERO) -> void:
	for i in amount(count):
		if chunks.size()>=54:
			var old: Node=chunks.pop_front()
			if is_instance_valid(old): old.queue_free()
		var body := RigidBody3D.new()
		var extent := Vector3(randf_range(.12,.3),randf_range(.12,.26),randf_range(.35,1.05))*clampf(size.length()*.3,.7,1.7)
		body.collision_layer=0
		body.collision_mask=4
		body.mass=.6
		body.continuous_cd=false
		var shape := CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=extent
		body.add_child(shape)
		Art.bevel(body,Vector3.ZERO,extent,tints[i%tints.size()])
		body.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_ON
		add_child(body)
		body.global_position=at+Vector3(randf_range(-.5,.5)*size.x,randf_range(-.4,.5)*size.y,randf_range(-.5,.5)*size.z)*.8
		body.rotation=Vector3(randf(),randf(),randf())*TAU
		body.linear_velocity=push+(body.global_position-at).normalized()*randf_range(2,7)+Vector3.UP*randf_range(2,6)
		body.angular_velocity=scatter()*9.0
		body.reset_physics_interpolation()
		chunks.append(body)
		var fade := body.create_tween()
		fade.tween_interval(randf_range(2.6,4.2))
		fade.tween_property(body.get_child(1),"scale",Vector3.ONE*.001,.35)
		fade.tween_callback(func():
			chunks.erase(body)
			body.queue_free())
