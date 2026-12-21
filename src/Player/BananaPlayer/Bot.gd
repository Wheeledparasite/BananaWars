extends RefCounted
## Sight, reaction time and imperfect leading produce the same input packet as
## a human controller. Shots still need a clear path from the weapon itself.
var mark
var sight := 0.0
var think := 0.0
var strafe := 0.0
var swap := 0.0
var trigger := 0.0
var burst := 0.0
var last_seen := Vector3.ZERO
var waypoint := Vector3.ZERO
var error := Vector3.ZERO
var error_wait := 0.0

func reset() -> void:
	mark = null
	sight = 0
	think = 0
	trigger = randf_range(0.71,1.28)
	burst = 0

func decide(p, dt: float) -> Dictionary:
	var game = p.game
	var level: int = game.skill
	think -= dt
	swap -= dt
	trigger -= dt
	burst -= dt
	error_wait -= dt
	var eye: Vector3 = p.center()
	if think <= 0 or not is_instance_valid(mark) or not mark.alive():
		think = randf_range(0.22,0.35)
		var best := INF
		var next
		for rival in game.fighters:
			if rival == p or not rival.alive():
				continue
			var score := eye.distance_to(rival.center())
			if p.ray(eye,rival.center(),4):
				score += 24
			if mark == rival:
				score -= 5.5
			if rival.brain==null:
				score *= 0.77
			if rival.spawn_lock > 0:
				score += 9
			if score < best:
				next = rival
				best = score
		if mark != next:
			sight = 0
			burst = 0
			error_wait = 0
		mark = next
		if mark:
			waypoint = game.next_corner(p.position,mark.position)
	if not mark:
		return {"yaw":p.rotation.y,"pitch":0.0,"move":Vector2.ZERO}
	var target: Vector3 = mark.center()
	var visible: bool = p.ray(eye,target,4).is_empty()
	var distance := eye.distance_to(target)
	if visible:
		sight += dt
		last_seen = target
	else:
		sight = 0
		burst = 0
	if swap <= 0:
		strafe = [-1.0,1.0].pick_random()
		swap = randf_range(0.81,1.86)
	if error_wait <= 0:
		error_wait = randf_range(0.18,0.39)
		error = Vector3(randfn(0,1),randfn(0,0.84),randfn(0,1))*([0.075,0.044,0.023][level]*maxf(distance,5.1))
	var desired := waypoint+Vector3.UP
	if visible:
		desired = last_seen + error
		if p.slot in [p.Guns.ROCKET,p.Guns.MORTAR,p.Guns.GOO]:
			desired += mark.velocity*minf(0.48,distance/34.0)*0.64 - Vector3.UP*0.49
	var aim := desired-eye
	var azimuth := atan2(-aim.x,-aim.z)
	var yaw := rotate_toward(p.rotation.y,azimuth,dt*(3.0+level*0.98))
	var pitch := move_toward(p.pitch,atan2(aim.y,maxf(0.1,aim.slide(Vector3.UP).length())),dt*2.6)
	var move := Vector2(0,-1)
	var weapon: int = p.slot
	if visible:
		var comfort: float = [10.0,5.3,12.5,15.5,1.1,7.3,8.3,7.8,12.1,10.6][p.slot]
		move = Vector2(strafe,clampf((comfort-distance)*0.25,-1.0,0.86))
		if p.slot == p.Guns.KNIFE or distance > comfort+5:
			move.x *= 0.28
		if distance < 3.2 and p.slot in [2,3,8]:
			weapon = 1
		elif distance > 13 and p.slot in [1,4]:
			weapon = 0
		if p.is_on_wall() and swap > 0.28:
			swap = 0.18
			strafe *= -1
	else:
		var toward := (waypoint-Vector3(p.position.x,0,p.position.z)).normalized().rotated(Vector3.UP,-yaw)
		move = Vector2(toward.x,toward.z)
	if visible and trigger <= 0 and sight > [0.55,0.39,0.23][level]:
		burst = randf_range(0.21,0.43)
		trigger = burst+randf_range(0.63,1.31)-level*0.215
	var lined_up := absf(angle_difference(yaw,azimuth)) < 0.14
	var firing: bool = visible and lined_up and burst > 0 and mark.spawn_lock <= 0
	return {"yaw":yaw,"pitch":pitch,"move":move,"fire":firing,
		"grenade":firing and p.grenades>0 and distance>9 and distance<18 and randf()<.0032,"range":aim.length(),"weapon":weapon,"focus":visible and distance > 11,
		"reload":not visible and p.ammo[p.slot] <= p.Guns.CAPACITY[p.slot]/3,
		"jump":p.is_on_wall() and not visible and p.is_on_floor(),"vault":not visible}
