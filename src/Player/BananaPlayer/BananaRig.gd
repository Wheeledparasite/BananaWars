## The Blender export and UV skin referenced by the Godot 3 player scene.
## Keep every source triangle. Tag the attached eye and brow islands once
## so the shader can expose the pulp without bleaching the expression.
extends Node3D
const Art := preload("res://src/Art.gd")
const Arsenal := preload("res://Models/Weapons/Arsenal.gd")
const Hats := preload("res://src/Hats.gd")
const SOURCE := preload("res://src/Player/BananaPlayer/BananaMan 2.0.obj")
const SKIN := preload("res://src/Player/BananaPlayer/BananaMan 2.0 skin.png")
const RED := Color("d52d1b")
const HIP := Vector3(0,0.865,0)
const CENTER := Vector3(0,1.461,0.036)
static var tagged: ArrayMesh
var body: Node3D
var original: MeshInstance3D
var paint := ShaderMaterial.new()
var wounds:=PackedVector3Array()
var leaks:=[]
var strips: Array[MeshInstance3D] = []
var limbs := preload("res://src/Player/BananaPlayer/Limbs.gd").new()
var hands: Node3D
var guns: Array[Node3D] = []
var muzzle: Node3D
var flattened: Node3D
var peel := 0.0
var stride := 0.0
var kick := 0.0
var recoil_velocity := 0.0
var swap := 0.0
var clock := 0.0
var death_pose := 0.0
var drive := 0.0
var run := 0.0
var air := 0.0
var slide := 0.0
var shoulder_blend := 1.0
var close_up := false
var turn := 0.0
var travel := Vector3.FORWARD
var grip_target := Vector3.ZERO
var slot := 0
var roll := Basis.IDENTITY
var spin := Vector3.ZERO
var blend := 0.0
var tilt_axis := Vector3.RIGHT
var head: Node3D
var hat: Node3D
var hat_id := -1
var accent := RED
var charge := 0.0

static func source_mesh() -> ArrayMesh:
	if tagged:
		return tagged
	var arrays := SOURCE.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tags := PackedColorArray()
	tags.resize(vertices.size())
	tags.fill(Color.BLACK)
	for j in range(0,indices.size(),3):
		var a := vertices[indices[j]]
		if a.y < 0.878 or a.y > 1.075 or a.z < -0.082 or absf(a.x)>0.19:
			continue
		var b := vertices[indices[j+1]]
		var c := vertices[indices[j+2]]
		if maxf(a.distance_to(b),maxf(a.distance_to(c),b.distance_to(c))) < 0.099:
			for k in 3:
				tags[indices[j+k]] = Color.RED
	arrays[Mesh.ARRAY_COLOR] = tags
	# Full detail up close. Distant bananas and shadows use lighter versions.
	var levels := ImporterMesh.new()
	levels.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays)
	levels.generate_lods(25.0,60.0,[])
	tagged = levels.get_mesh()
	return tagged

func _ready() -> void:
	body = Art.group(self)
	original = Art.part(body,source_mesh(),Vector3(0,0.603,-0.117),Vector3(1.246,1.105,1.19),Color.WHITE)
	original.rotation.y = PI
	paint.shader = preload("res://src/shaders/BananaMan.gdshader")
	paint.set_shader_parameter("original",SKIN)
	original.material_override = paint
	for i in 4:
		var strip := MeshInstance3D.new()
		strip.material_override = Art.fruit_paint(Color("f9c32d") if i%2 else Color("dfaa13"),true,0.078)
		body.add_child(strip)
		strip.hide()
		strips.append(strip)
	for i in 4:
		var leak:=Art.group(body)
		Art.oval(leak,Vector3.ZERO,Vector3(.146,.136,.032),Color("692f0b"))
		Art.oval(leak,Vector3(.0,.0,.02),Vector3(.116,.11,.03),Color("341a08"))
		for j in 3:
			Art.oval(leak,Vector3.ZERO,Vector3(.054,.095,.054),Art.GOLD,true)
		Art.oval(leak,Vector3.ZERO,Vector3(.048,.18,.048),Art.GOLD,true)
		leaks.append(leak)
	head = Art.group(body,Vector3(0,2.36,-.165))
	head.rotation.x = -.13
	flattened = Art.group(self)
	flattened.hide()
	Art.oval(flattened,Vector3(0,0.101,0),Vector3(0.674,0.187,0.71),Color("e3ac20"))
	for sign_x in [-1,1]:
		for j in [-1,1]:
			Art.box(flattened,Vector3(sign_x*.127,.203,-.041),Vector3(.171,.021,.043),Color("2a190b")).rotation.y=j*.793
	for i in 5:
		var leaf := Art.group(flattened,Vector3.UP*0.083)
		leaf.rotation.y = TAU*i/5.0
		var rows := []
		for j in 12:
			var t := j/11.0
			var height := 0.1*sin(t*TAU+0.161)+t*0.14
			var width := 0.034+0.17*sin(PI*t)
			var pt := Vector3(0,height,t*1.24)
			rows.append([pt+Vector3(-width,0.037,0),pt,pt+Vector3(width,0.037,0)])
		Art.part(leaf,Art.surface(rows),Vector3.ZERO,Vector3.ONE,Art.GOLD).material_override = Art.fruit_paint(Color("f5b31c"),true)
		Art.oval(leaf,Vector3(0,.174,1.24),Vector3(.115,.064,.092),Color("35190b"))
	add_child(limbs)
	hands = Art.group(self)
	for i in Arsenal.NAMES.size():
		guns.append(Arsenal.make_gun(hands,i))
	set_accent(RED)
	reset(0)

func set_accent(color: Color) -> void:
	accent = color
	limbs.set_accent(color)
	paint.set_shader_parameter("team",color)
	if hat_id>0:
		var id := hat_id
		hat_id = -1
		wear(id)

func wear(id: int) -> void:
	id = clampi(id,0,Hats.NAMES.size()-1)
	if id==hat_id: return
	hat_id = id
	if hat: hat.free()
	hat = Hats.make(head,id,accent)
	paint.set_shader_parameter("hatted",id not in [0,7])

## Halfway between the gloves, in world space. Lightning starts here.
func palms_at() -> Vector3:
	return (limbs.palms[0].global_position+limbs.palms[1].global_position)*.5

## Static crawls over a banana that is grabbing, grabbed or enchanted.
func aura(on: bool, color: Color, dt: float) -> void:
	charge = move_toward(charge,1.0 if on else 0.0,dt*5.0)
	paint.set_shader_parameter("charge",charge)
	paint.set_shader_parameter("spark",color)

## Victory dances, also bound to the emote key.
func celebrate(dt: float, dance: int) -> void:
	clock += dt
	expression(clock)
	var beat := clock*TAU*1.9
	var hop := absf(sin(beat*.5))
	var at := Vector3.UP
	var left: Vector3
	var right: Vector3
	match dance:
		0:
			# Two-foot hop, fists pumping overhead.
			body.position = Vector3(0,.16*hop,0)
			body.rotation = Vector3(-.12+.1*hop,.22*sin(beat*.5),.09*sin(beat*.5))
			left = Vector3(-.55,2.05+.3*sin(beat),-.15)
			right = Vector3(.55,2.05-.3*sin(beat),-.15)
		1:
			# Helicopter spin.
			body.position = Vector3(0,.1+.05*hop,0)
			body.rotation = Vector3(.16*sin(clock*3.0),clock*9.0,.16*cos(clock*3.0))
			left = Vector3(-1.1,1.55,0).rotated(Vector3.UP,clock*9.0)
			right = Vector3(1.1,1.55,0).rotated(Vector3.UP,clock*9.0)
		_:
			# The peel floss.
			var sway := sin(beat*.5)
			body.position = Vector3(.17*sway,.03*hop,0)
			body.rotation = Vector3(0,.12*sway,-.26*sway)
			left = Vector3(-.75*sway-.2,1.0,-.35*signf(cos(beat*.5)))
			right = Vector3(-.75*sway+.2,1.0,-.35*signf(cos(beat*.5)))
	at = HIP+body.position
	limbs.gait(dt,at,Vector3.FORWARD,clock*1.9,.42 if dance!=1 else .1,0,0,0,0,Vector3.BACK,0)
	limbs.reach(body,left,right)
	hands.position = Vector3(0,-9,0)
	if hat: twirl(dt,6.0)

func twirl(dt: float, speed: float) -> void:
	var spinner := hat.get_node_or_null("Spinner") as Node3D
	if spinner: spinner.rotate_y(dt*speed)

func reset(index: int) -> void:
	visible = true
	wounds.clear()
	paint.set_shader_parameter("holes",0)
	for leak in leaks: leak.hide()
	flattened.hide()
	limbs.show()
	original.show()
	body.show()
	limbs.show()
	hands.show()
	for i in 2:
		limbs.arms[i].show()
		limbs.legs[i].show()
		limbs.feet[i].show()
	close_up = false
	limbs.flailing = false
	limbs.plant_amount = 0
	spin = Vector3.ZERO
	death_pose = 0
	stride = 0
	blend = 0
	turn = 0
	drive = 0
	air = 0
	run = 0
	slide = 0
	body.transform = Transform3D.IDENTITY
	paint.set_shader_parameter("impact",0.0)
	paint.set_shader_parameter("shield",0.0)
	reshape(0.0)
	equip(index)
	swap = 0

func equip(index: int) -> void:
	slot = index
	for i in guns.size():
		guns[i].visible = i == slot
	muzzle = guns[slot].get_node("Action/Muzzle")
	swap = 1.0
	kick = 0.0
	recoil_velocity = 0.0

func discharge() -> void:
	recoil_velocity = minf(80.0,27.0+Arsenal.KICK[slot]*24.0)
	kick = 0.19

func reshape(amount: float) -> void:
	peel = amount
	paint.set_shader_parameter("peel",peel)
	# Four curling flaps follow the curved cross-section of BananaMan.
	var y := 1.93*(1.0-peel)
	var radius := clampf(0.25-0.24*pow(absf(y-.91),2.4),0.075,0.249)
	var middle := Vector3(0,.603+1.105*y,0.107-0.67*pow(y-.92,2.0))
	for i in 4:
		var strip := strips[i]
		strip.visible = peel > 0.024
		if not strip.visible:
			continue
		strip.position = middle
		var direction := Vector3.FORWARD.rotated(Vector3.UP,PI*0.5*i+0.307)
		var cross := direction.cross(Vector3.UP)
		var rows := []
		for j in 14:
			var t := j/13.0
			var d := peel*t
			var arc := minf(PI*0.93,d*7.05)
			var drop := 0.213*sin(arc) - maxf(0,d-0.3)*1.61
			var outward := radius*0.74+0.274*(1.0-cos(arc))
			var pt := direction*outward+Vector3.UP*drop
			if i%2:
				pt.z += smoothstep(0.017,0.348,d)*0.307
			var width := minf(radius*0.77,0.159)*(.18+.82*pow(1-t*t,0.55))
			var row := []
			for k in 5:
				var side := (k-2)*0.5
				row.append(pt+cross*width*side+Vector3.UP*width*side*side*0.41)
			rows.append(row)
		strip.mesh = Art.surface(rows)

func expression(t: float) -> void:
	var blink := maxf(0,1.0-absf(fmod(t,4.2)-3.5)*13.0)
	paint.set_shader_parameter("blink",blink)

func showcase(dt: float) -> void:
	clock += dt
	expression(clock)
	if hat: twirl(dt,5.0)
	var sway := sin(clock*2.5)
	body.position = Vector3(0,0.014*sway,0)
	body.rotation = Vector3(0.026,0.033*sin(clock*1.17),-0.038)
	var rifle := slot != Arsenal.KNIFE
	hands.position = Vector3(0.224,1.266+body.position.y,-0.292)
	hands.rotation = Vector3((0.103 if rifle else 0.84)+sway*0.023,0.074,-0.086)
	grip_target = Arsenal.cycle(guns[slot],slot,0,1.0)
	limbs.gait(dt,HIP,Vector3.FORWARD,0,0,0,0,0,0,Vector3.BACK,0)
	limbs.hold(body,hands,grip_target,not rifle)

func trip(direction: Vector3, stage: int, already: bool) -> void:
	tilt_axis = Vector3.UP.cross(direction).normalized()
	if not already:
		roll = body.global_basis.orthonormalized()
		spin = tilt_axis*(8.5+stage*0.84)+Vector3.UP*3.6+roll.z*1.88
		limbs.fling(global_basis.inverse()*direction,stage/4.0)
	else:
		spin += tilt_axis*3.15
		limbs.rebound()

func bounce() -> void:
	spin -= tilt_axis*3.81
	limbs.rebound()

func ragdoll(p, dt: float) -> void:
	# Integrate in world space so rotating the camera cannot rotate a fallen body.
	# The ground pushes the long axis flat. Lateral slip and the roll controls
	# drive torque around that axis. The two shoes have separate spring velocities.
	var axis := roll.y
	var spin_drag := 2.26
	if p.is_on_floor():
		spin += axis.cross(Vector3.DOWN)*axis.y*147.0*dt
		var wheel: Vector3 = Vector3.UP.cross(p.velocity)
		var torque := axis*clampf(wheel.dot(axis),-7.8,7.8)
		spin += (torque-spin)*dt*6.3
		spin_drag = 1.8
	spin = spin.limit_length(13.0)*exp(-spin_drag*dt)
	if spin.length_squared() > 0.00001:
		roll = (Basis(spin.normalized(),spin.length()*dt)*roll).orthonormalized()

func update_pose(p,dt: float) -> void:
	clock += dt
	expression(clock+p.seat*.761)
	if hat: twirl(dt,4.0+p.velocity.length()*2.5)
	var local: Vector3 = p.basis.inverse()*p.velocity
	var speed := local.slide(Vector3.UP).length()
	var grounded: bool = p.ground_contact if p.replica else p.is_on_floor()
	var falling: bool = p.spill_time > 0
	var walking := minf(1.0,speed/3.8)
	var vault: float = sin(PI*clampf(p.vault_time/p.VAULT_LENGTH,0,1))
	shoulder_blend = clampf(p.shoulder/1.26,-1,1)
	if walking > 0.08:
		travel = travel.lerp(local.slide(Vector3.UP).normalized(),1-exp(-20*dt))
	drive = lerpf(drive,walking,1-exp(-23*dt))
	run = lerpf(run,smoothstep(3.0,7.5,speed),1-exp(-13*dt))
	air = lerpf(air,0.0 if grounded else 1.0,1-exp(-20*dt))
	slide = lerpf(slide,.46 if p.rail>=0 else float(p.slide_time>0),1-exp(-19*dt))
	var target: float = p.stage*0.2
	if not is_equal_approx(peel,target):
		reshape(move_toward(peel,target,dt*1.09))
	paint.set_shader_parameter("impact",maxf(0,p.hurt_flash-.31)*4.33)
	paint.set_shader_parameter("shield",maxf(float(p.shield>0),maxf(0.0,p.spawn_lock))*(0.22+0.16*sin(clock*18)))
	if falling and not p.replica:
		ragdoll(p,dt)
	blend = move_toward(blend,1.0 if falling else 0.0,dt*(13.0 if falling else 4.3))
	var tilt := smoothstep(0,1,blend)
	var running := drive*(1.0-air)*(1.0-slide)*(1.0-tilt)
	var previous_step := floori(stride*2)
	var cadence := minf(2.77,speed*lerpf(0.46,0.29,run)/(2.0*lerpf(0.29,0.575,run)))
	stride = fposmod(stride+dt*cadence*(1.0-slide)*(1.0-air)*(1.0-tilt),1.0)
	if floori(stride*2) != previous_step and running > 0.5:
		p.sound("step",randf_range(0.90,1.14)+run*0.11)
	var swish := sin(TAU*stride)*running
	var step := -cos(2*TAU*stride)*running
	var height := 0.865+(0.026+run*0.027)*step+0.013*sin(clock*3.45)
	height -= 0.114*vault+0.117*p.landing+slide*0.397+0.045*p.zoom
	var hip := Vector3(swish*0.048,height,0)-travel*slide*0.163
	var lean := clampf(-local.x*0.029,-0.28,0.28)
	var pitch: float = -0.089*drive-p.sprint*0.192-0.1*p.landing
	pitch = lerpf(pitch,0.4,slide)-air*0.113-0.459*vault
	turn = lerpf(turn,lean+swish*0.026,1.0-exp(-13*dt))
	var yaw := (-0.24+0.34*slide)*shoulder_blend-travel.x*0.143*drive+0.075*swish
	var upright := Basis.from_euler(Vector3(pitch,yaw,turn+slide*0.581*shoulder_blend))
	var fallen := (global_basis.inverse()*roll).orthonormalized()
	var floor_height := 0.38+0.784*absf(fallen.y.y)
	var pivot := Vector3(0,floor_height,0)-fallen*(CENTER-HIP)
	hip = hip.lerp(pivot,tilt)
	body.basis = upright.slerp(fallen,tilt)
	body.position = hip-body.basis*HIP
	for i in 4:
		if strips[i].visible:
			var sway := 0.04+speed*0.011+tilt*0.11
			strips[i].rotation = Vector3(sin(clock*10.3+i)*sway,0,cos(clock*8.2+i)*sway)
	limbs.gait(dt,hip,travel,stride,drive,run,air,slide,tilt,fallen.y,clampf(local.y*0.096,-1,1))
	limbs.plant_amount = 0.0
	if vault > 0 and p.reload_time <= 0 and p.zoom < 0.3:
		var elapsed: float = p.VAULT_LENGTH-p.vault_time
		limbs.plant_amount = smoothstep(0,0.06,elapsed)*(1-smoothstep(0.11,0.205,elapsed))
	limbs.plant_point = to_local(p.vault_hand)
	weapon_pose(p,dt,hip,swish,step,tilt)
	if not wounds.is_empty(): drip(p)

func aim_weapon(p) -> void:
	# Aim from the bore, which sits slightly above the hand pivot. This
	# correction keeps the shot line and the rendered muzzle coincident.
	var delta_pos: Vector3 = p.aim_target-hands.global_position
	if delta_pos.length_squared() < 0.09:
		return
	var axis := delta_pos.normalized()
	if absf(axis.y)>0.9998:
		return
	hands.global_basis = Basis.looking_at(axis)
	hands.rotate_object_local(Vector3.RIGHT,-asin(0.08/delta_pos.length()))

func weapon_pose(p,dt: float,hip: Vector3,swish: float,bob: float,tilt: float) -> void:
	var t: float = p.reload_fraction()
	var ready: float = maxf(p.zoom,1.0-smoothstep(0.07,0.32,p.since_shot))
	var reload_pose := smoothstep(0.0,0.17,t)-smoothstep(0.8,1.0,t)
	var snap := sin(PI*smoothstep(0.50,0.72,t))
	var carry: float = (1-ready)*(1-reload_pose)*(1-slide)*p.sprint
	recoil_velocity += (-1320*kick-47*recoil_velocity)*dt
	kick = clampf(kick+recoil_velocity*dt,-0.051,1.2)
	swap = move_toward(swap,0,dt*5.51)
	var grip := hip+Vector3(0.37,0.44,-0.30)
	grip += Vector3(0.066*swish,-0.103*carry+0.034*bob,0.14*swish*carry)*(1.0-0.8*ready)
	grip += Vector3(0.0,0.114*ready-0.16*swap,0.125*kick)
	grip += Vector3(0.121,0.103+0.068*snap,0.048)*reload_pose
	grip += Vector3(0.031,0.146,0.024)*slide
	grip += Vector3(0.096,0.118,0.165)*limbs.plant_amount
	# The torso can spin freely while the arm targets stay in aiming space.
	var guard := body.transform*CENTER
	guard += Vector3(0.328,0.424,-0.316)
	guard.y = clampf(guard.y,0.65,1.11)
	grip = grip.lerp(guard+Vector3.BACK*kick*.125,tilt)
	grip.x *= shoulder_blend
	grip.z -= 0.456*(1.0-absf(shoulder_blend))
	hands.position = grip
	aim_weapon(p)
	var pitch := 0.237*kick-swap*0.55-0.179*carry+0.33*reload_pose+0.084*snap
	var yaw := (0.48*carry+0.08*swish*(1-ready)+0.113*reload_pose)*shoulder_blend
	var bank := (-0.087+reload_pose*1.14+slide*0.233)*shoulder_blend
	if slot == Arsenal.KNIFE:
		var cut := sin(PI*clampf(p.since_shot/.29,0,1))
		pitch += .94-1.31*cut
		yaw += shoulder_blend*(cut*1.31-.25)
		grip.z -= cut*.45
		hands.position = grip
	var free := 1.0-tilt if slot!=Arsenal.KNIFE else 1.0
	hands.basis = hands.basis*Basis.from_euler(Vector3(pitch,yaw,bank)*free)
	grip_target = Arsenal.cycle(guns[slot],slot,t,p.since_shot)
	if p.carrying>=0:
		# The load floats on lightning, so the gloves only have to look the part.
		var load_at:Vector3=p.game.fighters[p.carrying-100].center() if p.carrying>=100 else p.game.cargo.props[p.carrying].node.global_position
		var chest:=Vector3(0,1.32,0)
		var box:Vector3=chest+(to_local(load_at)-chest).limit_length(.82)
		hands.basis=Basis.IDENTITY
		var hand:float=signf(p.side)
		hands.position=box+Vector3(hand*.34,-.054,.329)
		limbs.hold(body,hands,Vector3(-.68*hand,-.093,.035),false,hand)
		return
	if p.utility_wait>0 and tilt<.02:
		var fling:float=smoothstep(.0,.19,p.utility_wait)
		hands.position+=Vector3(.04,-.234,.22)*fling
		hands.rotate_object_local(Vector3.RIGHT,-fling*.67)
		grip_target=grip_target.lerp(Vector3(-.628,.368,-.89),fling)
	grip_target.x *= shoulder_blend
	limbs.hold(body,hands,grip_target,slot==Arsenal.KNIFE,shoulder_blend)

func fit_camera(p, close: bool) -> void:
	var changed := close != close_up
	if changed:
		close_up = close
		# In close-up the gun is locked to the camera, which moves every frame.
		var mode := Node.PHYSICS_INTERPOLATION_MODE_OFF if close else Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		hands.physics_interpolation_mode = mode
		for palm in limbs.palms: palm.physics_interpolation_mode = mode
		body.visible = not close
		for i in 2:
			limbs.arms[i].visible = not close
			limbs.legs[i].visible = not close
			limbs.feet[i].visible = not close
	if close:
		if p.carrying>=0: return
		var zoom: float = p.zoom
		var lean := shoulder_blend
		var reload_motion := sin(PI*p.reload_fraction())
		var offset := Vector3(lean*(0.34-0.15*zoom), -0.351+0.042*zoom, -0.797)
		if slot == Arsenal.ROCKET or slot == Arsenal.RAIL:
			offset.y -= 0.174
			offset.x += 0.12*lean
		offset.y += 0.016*drive*sin(stride*TAU*2)-0.117*slide
		offset.z += kick*0.118
		var pitch := 0.052 + kick*0.088 - swap*0.51 + reload_motion*0.24
		var rotation_offset := Vector3(pitch,0.12*lean,hands.rotation.z)
		var view: Transform3D = p.camera.global_transform*Transform3D(Basis.from_euler(rotation_offset),offset)
		hands.transform = get_global_transform_interpolated().affine_inverse()*view
		if p.spill_time > 0 and p.reload_time <= 0 and slot != Arsenal.KNIFE:
			aim_weapon(p)
		if slot == Arsenal.KNIFE:
			hands.rotate_object_local(Vector3.RIGHT,0.76)
		for i in 2:
			var trigger := smoothstep(-0.45,0.45,(i*2-1)*lean)
			var grip := grip_target.lerp(Vector3(0,-0.093,0.035),trigger)
			limbs.palms[i].transform = hands.transform.translated_local(grip)
	if changed:
		reset_physics_interpolation()

func collapse(dt: float) -> void:
	death_pose = minf(1,death_pose+dt*1.43)
	hands.hide()
	limbs.hide()
	body.hide()
	flattened.show()
	flattened.scale = Vector3.ONE*minf(1.0,0.42+death_pose*2.7)
	flattened.rotation.y = death_pose*TAU*1.17
	charge = 0

# Project hits from the broad physics capsule onto the curved OBJ surface.
# The mark is stored in undeformed mesh coordinates, so it rotates with the peel.
func heal(remaining:int) -> void:
	if wounds.size()<=remaining:return
	wounds.resize(remaining)
	paint.set_shader_parameter("holes",remaining)
	for i in range(remaining,4):leaks[i].hide()

func wound_site(hit:Vector3, travel_dir:Vector3) -> Vector3:
	var dir:Vector3=original.global_basis.inverse()*(-travel_dir)
	var local_hit:=original.to_local(hit) if hit.is_finite() else Vector3(0,.84+.127*wounds.size(),0)
	var y:=clampf(local_hit.y,.26,1.57)
	var middle:=-.182+.515*pow(y-.92,2)
	var n:=Vector2(dir.x,dir.z).normalized()
	if n.length_squared()<.01: n=Vector2.RIGHT
	if hit.is_finite():
		var radial:=Vector2(local_hit.x,local_hit.z-middle).normalized()
		if radial.dot(n)>.18: n=radial
	var radius:=.234-.07*pow(absf(y-.93),2)
	return Vector3(n.x*radius,y,middle+n.y*radius)

func puncture(site:Vector3,index:int) -> void:
	if index>=4: return
	if index==0: wounds.clear()
	while wounds.size()<=index: wounds.append(site)
	wounds[index]=site
	var marks:=wounds.duplicate()
	marks.resize(4)
	paint.set_shader_parameter("marks",marks)
	paint.set_shader_parameter("holes",wounds.size())
	var leaf:Node3D=leaks[index]
	var dir:=Vector3(site.x,0,site.z+.182-.515*pow(site.y-.92,2)).normalized()
	leaf.position=original.transform*(site-dir*.037)
	leaf.basis=Basis.looking_at(-(original.basis*dir))
	leaf.show()

func drip(p) -> void:
	var col:Color=p.game.trails.shade(p)
	for i in wounds.size():
		var hole:Node3D=leaks[i]
		var strand:MeshInstance3D=hole.get_child(5)
		strand.visible=p.juice_time>0
		var origin:=hole.global_position+hole.global_basis.z*.047
		var flow:=Vector3.DOWN*(.124+.083*absf(sin(10*clock+i)))+hole.global_basis.z*.056
		strand.global_position=origin+flow*.5
		strand.global_basis=Basis(Quaternion(Vector3.UP,flow.normalized())).scaled_local(Vector3(.057,flow.length()+.061,.057))
		strand.material_override=Art.paint(col,true)
		for j in 3:
			var bead:MeshInstance3D=hole.get_child(j+2)
			var phase:=fmod(clock*1.92+.43*i+j/3.0,1.0)
			var fall:Vector3=Vector3.DOWN*(.013+.88*phase*phase)-p.velocity*.026*phase
			var pt:Vector3=hole.global_position+hole.global_basis.z*(.071+.059*phase)+fall
			bead.global_position=pt
			bead.visible=p.juice_time>0 and pt.y>p.position.y+.04 and phase<.94
			bead.material_override=Art.paint(col,true)
