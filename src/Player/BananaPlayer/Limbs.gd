## Two-link inverse kinematics. All targets are in the player's local space.
## Knees follow travel, elbows follow the grips, and feet have their own
## spring velocities during a tumble.
extends Node3D

const Art := preload("res://src/Art.gd")
const INK := Color("211c17")
const CLOTH := Color("322517")
const TRIM := Color("c6a56e")
const SOLE := Color("ffecca")
const RED := Color("d52d1b")
const LACE := Color("edac2d")
const ANKLE := 0.175

var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var feet: Array[Node3D] = []
var palms: Array[Node3D] = []
var loose_feet := [Vector3.ZERO,Vector3.ZERO]
var foot_velocity := [Vector3.ZERO,Vector3.ZERO]
var flailing := false
var lag := 0.0
var plant_amount := 0.0
var plant_point := Vector3.ZERO

var accent := RED

func _ready() -> void:
	build()

## Every rigid piece is one mesh. The accent is painted in, so a new colour
## means a new (cached) bake.
func build() -> void:
	for old in legs+arms+feet+palms: old.free()
	for list in [legs,arms,feet,palms]: list.clear()
	var tag := accent.to_html(false)
	for side in [-1,1]:
		legs.append(make_joint(true,tag))
		arms.append(make_joint(false,tag))
		feet.append(make_shoe(side))
		palms.append(make_glove(side))
		Art.bake(feet[-1],[],"shoe%d%s"%[side,tag])
		Art.bake(palms[-1],[],"glove%d%s"%[side,tag])

func make_joint(leg: bool, tag: String) -> Node3D:
	var joint := Art.group(self)
	var upper := Art.group(joint)
	upper.name = "Upper"
	Art.disc(upper,Vector3.ZERO,1,1,CLOTH if leg else INK,0.84)
	Art.disc(upper,Vector3(0,0.21,0),0.964,0.13,INK if leg else accent)
	var lower := Art.group(joint)
	lower.name = "Lower"
	Art.disc(lower,Vector3.ZERO,1,1,INK,0.83)
	Art.disc(lower,Vector3(0,0.26,0),0.951,0.19,TRIM)
	Art.disc(lower,Vector3(0,0.38,0),0.904,0.077,LACE if leg else accent)
	var socket := Art.group(joint)
	socket.name = "Socket"
	Art.oval(socket,Vector3.ZERO,Vector3.ONE*(0.148 if leg else 0.113),CLOTH)
	Art.bake(upper,[],"upper%s%s"%[leg,tag])
	Art.bake(lower,[],"lower%s%s"%[leg,tag])
	Art.bake(socket,[],"socket%s"%leg)
	if not leg:
		var shoulder := Art.group(joint)
		shoulder.name = "Shoulder"
		Art.oval(shoulder,Vector3.ZERO,Vector3.ONE*0.162,CLOTH)
		Art.bake(shoulder,[],"shoulder")
	return joint

func set_accent(color: Color) -> void:
	if color==accent: return
	accent = color
	build()

## Free arms for emotes. Targets are in the player's local space.
func reach(torso: Node3D, left: Vector3, right: Vector3) -> void:
	for i in 2:
		var side := i*2-1
		var start := torso.transform*Vector3(side*0.249,1.441,0.055)
		var at: Vector3 = start+((left if i==0 else right)-start).limit_length(1.0)
		palms[i].position = at
		palms[i].basis = Basis(Vector3.RIGHT,(at-start).y*.8)
		arms[i].get_node("Shoulder").position = start
		solve(arms[i],start,at,Vector3(side*1.2,-.4,.5),0.508,0.112)

func make_glove(side: int) -> Node3D:
	var hand := Art.group(self)
	Art.bevel(hand,Vector3.ZERO,Vector3(0.162,0.178,0.206),SOLE)
	Art.disc(hand,Vector3(0,-0.059,0.099),0.188,0.087,TRIM).rotation.x = PI/2
	Art.oval(hand,Vector3(side*0.047,0.029,0.026),Vector3(0.131,0.146,0.196),SOLE)
	Art.oval(hand,Vector3(-side*0.068,0.079,-0.03),Vector3(0.1,0.126,0.154),TRIM)
	for i in 4:
		Art.bevel(hand,Vector3(-side*0.038,0.074-i*0.046,-0.091),Vector3(0.176-i*0.008,0.049,0.105),SOLE)
	Art.box(hand,Vector3(side*0.107,0.035,0.024),Vector3(0.016,0.041,0.088),accent)
	return hand

func make_shoe(side: int) -> Node3D:
	var shoe := Art.group(self)
	Art.oval(shoe,Vector3(0,-0.016,-0.05),Vector3(0.296,0.253,0.507),accent)
	Art.bevel(shoe,Vector3(0,0.025,0.034),Vector3(0.277,0.267,0.251),accent)
	Art.disc(shoe,Vector3(0,0.13,0.023),0.248,0.089,accent,0.89)
	Art.oval(shoe,Vector3(0,-0.038,-0.189),Vector3(0.304,0.196,0.259),SOLE)
	Art.bevel(shoe,Vector3(0,-0.091,-0.068),Vector3(0.30,0.09,0.495),SOLE)
	Art.bevel(shoe,Vector3(0,-0.144,-0.068),Vector3(0.302,0.035,0.488),INK)
	for i in 6:
		Art.bevel(shoe,Vector3(0,-0.161,0.118-i*0.076),Vector3(0.281,0.021,0.034),TRIM)
	for i in 3:
		Art.box(shoe,Vector3(0,0.11-i*0.029,-0.089-i*0.041),Vector3(0.171,0.028,0.024),SOLE).rotation.z = 0.09 if i%2 else -0.09
	Art.bevel(shoe,Vector3(0,0.027,0.166),Vector3(0.107,0.168,0.042),INK)
	Art.bevel(shoe,Vector3(0,0.039,0.19),Vector3(0.076,0.071,0.021),LACE)
	for i in 2:
		Art.bevel(shoe,Vector3(side*0.142,0.01,0.028-0.068*i),Vector3(0.023,0.108,0.042),LACE).rotation.x = 0.53
	return shoe

# Intersection of equal-radius spheres. The pole selects which way the joint
# bends; the projection prevents knees and elbows flipping past the target.
func solve(joint: Node3D, origin: Vector3, end: Vector3, pole: Vector3, length: float, width: float) -> void:
	var reach := end-origin
	var axis := reach.normalized()
	if axis.length_squared() < 0.5:
		axis = Vector3.DOWN
	var bend := pole.slide(axis).normalized()
	var elbow := (origin+end)*0.5 + bend*sqrt(maxf(0.0004,length*length-reach.length_squared()*0.25))
	Art.link(joint.get_node("Upper"),origin,elbow,width,0.056)
	Art.link(joint.get_node("Lower"),elbow,end,width*0.85,0.046)
	var cap := joint.get_node("Socket") as Node3D
	cap.position = elbow
	cap.rotation.y = atan2(-pole.x,-pole.z)

func fling(dir: Vector3, strength: float) -> void:
	flailing = true
	lag = 0.0
	for i in 2:
		var side := i*2-1
		loose_feet[i] = feet[i].position
		foot_velocity[i] = Vector3.UP*(5.6+strength*3.0+side) - dir*3.9 + Vector3.RIGHT*side*2.48

func rebound() -> void:
	for i in 2:
		foot_velocity[i].y += 4.6-i*1.6

func loose_target(dt: float, index: int, pivot: Vector3, dir: Vector3) -> Vector3:
	var side := 2*index-1
	var point: Vector3 = loose_feet[index]
	var speed: Vector3 = foot_velocity[index]
	var kick := sin(22*lag)*side
	var goal := pivot-dir*0.57+Vector3(side*0.31,0.45+0.38*kick,kick*0.18)
	speed += ((goal-point)*101.0 - speed*6.2 + Vector3.DOWN*13.0)*dt
	point += speed*dt
	var delta_pos := point-pivot
	if delta_pos.length() > 0.975:
		point = pivot+delta_pos.normalized()*0.975
		speed -= delta_pos.normalized()*maxf(0,speed.dot(delta_pos.normalized()))
	if point.y < ANKLE:
		point.y = ANKLE
		speed.y = absf(speed.y)*0.35
	loose_feet[index] = point
	foot_velocity[index] = speed
	return point

func gait(dt: float, hip: Vector3, direction: Vector3, stride: float, drive: float, run: float,
		air: float, low: float, tilt: float, fall_dir: Vector3, rising: float) -> void:
	lag += dt
	var lateral := absf(direction.x)
	var along := direction if drive>0.03 else Vector3.FORWARD
	var lead := Vector3.RIGHT.rotated(Vector3.UP, -direction.x*0.68)
	var contact := lerpf(0.46,0.29,run)
	var reach := lerpf(0.29,0.575,run)
	var knee := Vector3.FORWARD.lerp(along*Vector3(1,0,0.1),0.51*lateral)
	for i in 2:
		var side := i*2-1
		var phase := fposmod(stride + 0.5*i,1.0)
		var swing := clampf((phase-contact)/(1.0-contact),0,1)
		var lift := sin(PI*swing)
		var step := 1.0-2.0*phase/contact if phase<contact else -cos(PI*swing)
		var foot := feet[i]
		var socket := hip + lead*side*0.148
		var at := lead*side*(0.204+0.091*lateral) + Vector3(0,ANKLE,side*0.108*(1-drive))
		at += along*step*reach*drive
		at.y += drive*lift*(0.184+0.26*run) * (1+0.32*cos(PI*swing))
		var angle := Vector3(-lift*(0.28+run*0.94)*drive+smoothstep(0.72,1,swing)*lift*0.89,-0.149*side-direction.x*0.604,0)
		var jump_at := Vector3(side*0.246,0.34+0.22*side*rising,-side*0.367)
		at = at.lerp(jump_at,air)
		angle.x = lerpf(angle.x, -0.49+side*0.68, air)
		var extended := (i==1) == (direction.x>=0.0)
		var skate := hip + along*(0.863 if extended else 0.155)+Vector3(side*0.246,0,0.119*side)
		skate.y = ANKLE+(0.086 if extended else 0.014)
		at = at.lerp(skate,low)
		angle = angle.lerp(Vector3(0.58 if extended else 0.15,-0.27*side-direction.x*0.54,0.18*side),low)
		if flailing:
			at = at.lerp(loose_target(dt,i,socket,fall_dir),tilt)
			angle = angle.lerp(Vector3(1.26+side*sin(18*lag)*0.67,side*0.47,side*0.48),tilt)
		at = socket + (at-socket).limit_length(1.012)
		at.y = maxf(ANKLE,at.y)
		foot.position = at
		foot.rotation = angle
		var pole := knee + Vector3(side*(0.265+low*0.786),0.8*low,0)
		pole = pole.lerp(Vector3.UP+Vector3.RIGHT*side*0.54,tilt)
		solve(legs[i],socket,at,pole,lerpf(0.412,0.488,maxf(drive,air)),0.139)
	if tilt <= 0.001 and lag > 0.15:
		flailing = false

func hold(torso: Node3D, mount: Node3D, grip: Vector3, knife: bool, shoulder := 1.0) -> void:
	for i in 2:
		var side := i*2-1
		var start := torso.transform*Vector3(side*0.249,1.441,0.055)
		var palm := palms[i]
		var trigger := smoothstep(-0.45,0.45,side*shoulder)
		var at := mount.transform*grip.lerp(Vector3(0,-0.093,0.035),trigger)
		if knife and trigger < 0.5:
			at = start+Vector3(side*0.276,-0.22+sin(lag*6)*0.082,-0.524)
			at.y = maxf(0.19,at.y)
		var reach := (plant_point+Vector3.UP*0.072-start).limit_length(1.055)
		at = at.lerp(start+reach,plant_amount*(1.0-trigger))
		palm.position = at
		palm.basis = mount.basis
		if trigger < 0.5 and plant_amount > 0:
			palm.basis = palm.basis.slerp(Basis(Vector3.RIGHT,-PI/2),plant_amount)
		var arm := arms[i]
		arm.get_node("Shoulder").position = start
		var pole := Vector3(side*1.3,-0.84,-0.69).lerp(Vector3(side*0.79,-0.91,0.36),trigger)
		solve(arm,start,at,pole,0.508,0.112)
