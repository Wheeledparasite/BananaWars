extends RefCounted
## Sight, reaction time and imperfect leading produce the same input packet as
## a human controller. Shots still need a clear path from the weapon itself.
## Bots also slide, cast, grab downed rivals, play the objective and mind edges.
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
var goal := Vector3.INF
var hustle := 0.0
var cast := 0.0
var throw := 0.0
var stuck := 0.0
var wiggle := 0.0

func reset() -> void:
	mark = null
	sight = 0
	think = 0
	trigger = randf_range(0.71,1.28)
	burst = 0
	goal = Vector3.INF
	hustle = randf_range(1,4)
	cast = randf_range(1,4)
	throw = 0
	stuck = 0
	wiggle = 0

## Somewhere more useful to be than behind the nearest rival.
func errand(p) -> Vector3:
	var game = p.game
	if game.rules==game.party.BUNCH:
		var bunch = game.cargo.props[-1]
		if bunch.holder==p.seat: return Vector3.INF
		if not bunch.gone: return bunch.node.position
	elif game.rules==game.party.HOT and p.hot>0:
		return Vector3.INF
	var best := 26.0
	var found := Vector3.INF
	if p.spell<0 and p.spell_roll<=0:
		for orb in game.magic.orbs:
			var gap: float = p.position.distance_to(orb.pos)
			if orb.wait<=0 and gap<best:
				best = gap
				found = orb.pos
	if p.stage>=2:
		for item in game.cargo.supplies:
			var gap: float = p.position.distance_to(item.pos)
			if item.kind==0 and item.wait<=0 and gap<best:
				best = gap
				found = item.pos
	return found

func decide(p, dt: float) -> Dictionary:
	var game = p.game
	var level: int = game.skill
	think -= dt
	swap -= dt
	trigger -= dt
	burst -= dt
	error_wait -= dt
	hustle -= dt
	cast -= dt
	throw -= dt
	wiggle -= dt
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
			if game.rules==game.party.BUNCH and rival.carrying==game.cargo.props.size()-1:
				score -= 40
			if game.rules==game.party.HOT and rival.hot>0:
				score += 14
			if score < best:
				next = rival
				best = score
		if mark != next:
			sight = 0
			burst = 0
			error_wait = 0
		mark = next
		goal = errand(p)
		if mark:
			waypoint = game.next_corner(p.position,goal if goal.is_finite() else mark.position)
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
	# Being hot or armed with a drum means closing in, not keeping distance.
	var charging: bool = p.hot>0 or p.comet>0 or p.big>0
	var fleeing: bool = game.rules==game.party.HOT and mark.hot>0
	var desired := waypoint+Vector3.UP
	if visible:
		desired = last_seen + error
		if p.slot in [p.Guns.ROCKET,p.Guns.MORTAR,p.Guns.GOO] or p.carrying>=0:
			desired += mark.velocity*minf(0.48,distance/34.0)*0.64 - Vector3.UP*0.49
	var aim := desired-eye
	var azimuth := atan2(-aim.x,-aim.z)
	var yaw := rotate_toward(p.rotation.y,azimuth,dt*(3.0+level*0.98))
	var pitch := move_toward(p.pitch,atan2(aim.y,maxf(0.1,aim.slide(Vector3.UP).length())),dt*2.6)
	var way := Vector3.ZERO
	var weapon: int = p.slot
	var path: Vector3 = (waypoint-p.position).slide(Vector3.UP).normalized()
	if fleeing and distance<16:
		way = -(target-eye).slide(Vector3.UP).normalized()
	elif visible and not goal.is_finite() and not charging:
		var comfort: float = [10.0,5.3,12.5,15.5,1.1,7.3,8.3,7.8,12.1,10.6][p.slot]
		var ahead := (target-eye).slide(Vector3.UP).normalized()
		var near := clampf((distance-comfort)*0.25,-0.86,1.0)
		var sideways := strafe*(0.28 if p.slot==p.Guns.KNIFE or distance>comfort+5 else 1.0)
		way = ahead*near+ahead.cross(Vector3.UP)*sideways
		if distance < 3.2 and p.slot in [2,3,8]:
			weapon = 1
		elif distance > 13 and p.slot in [1,4]:
			weapon = 0
		if p.is_on_wall() and swap > 0.28:
			swap = 0.18
			strafe *= -1
	else:
		way = path
	if wiggle>0: way = way.rotated(Vector3.UP,1.4*signf(strafe))
	way = heed(p,way,path)
	# Pinned against scenery: hop, then try another line.
	var moving: bool = p.velocity.slide(Vector3.UP).length()>1.6
	stuck = 0.0 if moving or way.length()<.4 or p.spill_time>0 else stuck+dt
	if stuck>.55:
		stuck = 0
		wiggle = .5
		strafe = [-1.0,1.0].pick_random()
	var local := way.rotated(Vector3.UP,-yaw)
	var move := Vector2(local.x,local.z).limit_length()
	if visible and trigger <= 0 and sight > [0.55,0.39,0.23][level]:
		burst = randf_range(0.21,0.43)
		trigger = burst+randf_range(0.63,1.31)-level*0.215
	var lined_up := absf(angle_difference(yaw,azimuth)) < 0.14
	var firing: bool = visible and lined_up and burst > 0 and mark.spawn_lock <= 0
	var out := {"yaw":yaw,"pitch":pitch,"move":move,"fire":firing,
		"grenade":firing and p.grenades>0 and distance>9 and distance<18 and randf()<.0032,"range":aim.length(),"weapon":weapon,"focus":visible and distance > 11 and not charging,
		"reload":not visible and p.ammo[p.slot] <= p.Guns.CAPACITY[p.slot]/3,
		"jump":(p.is_on_wall() and p.is_on_floor() and (not visible or stuck>.3)) or (p.held_by>=0 and randf()<.05),"vault":not visible}
	# Slides cover ground and, at full tilt, knock people over.
	if hustle<=0 and p.is_on_floor() and p.velocity.length()>7.0 and way.length()>.5:
		hustle = randf_range(1.6,4.5)-level*.5
		out.slide = true
	out.crouch = p.slide_time>0 and p.wet>.5 and p.velocity.length()>8.0
	tricks(p,out,distance,visible,lined_up,level)
	return out

## Spells, cargo and passing friends around.
func tricks(p, out: Dictionary, distance: float, visible: bool, lined_up: bool, level: int) -> void:
	var game = p.game
	if p.spell>=0 and cast<=0 and p.spell_roll<=0:
		var ready := false
		match p.spell:
			0,1: ready = visible and lined_up and distance<24
			2,3: ready = visible and distance<18
			4: ready = visible and lined_up and distance<17
			5: ready = distance>12
			6: ready = p.stage>=2 or p.position.y<game.pier.kill_y+6.0
		if ready:
			cast = randf_range(2.0,4.5)
			out.spell = true
	if p.carrying>=0:
		out.fire = false
		if game.rules==game.party.BUNCH and p.carrying==game.cargo.props.size()-1: return
		if throw<=0 and (visible and lined_up or throw<-2.4): out.shoot = true
	elif throw<=0 and p.spill_time<=0 and p.is_on_floor():
		throw = randf_range(.5,1.0)
		var id: int = game.cargo.nearby(p)
		if id<0: return
		var prize: bool = id==game.cargo.props.size()-1 and game.rules==game.party.BUNCH
		if prize or (id>=100 and randf()<.25+.2*level) or (id<100 and visible and distance<20 and randf()<.12):
			out.grab = true
			throw = randf_range(.45,.9)

## Bend a heading away from the edge of the world.
func heed(p, way: Vector3, path: Vector3) -> Vector3:
	if way.length()<.1 or not p.is_on_floor(): return way
	var pace: float = p.velocity.slide(Vector3.UP).length()
	var at: Vector3 = p.position
	var look: float = 1.5+pace*.22
	var here: float = at.y
	if safe(p,at+way.normalized()*look,here) and safe(p,at+p.velocity.slide(Vector3.UP).normalized()*look,here): return way
	for turn in [.6,-.6,1.2,-1.2,1.9,-1.9]:
		var bent := way.rotated(Vector3.UP,turn)
		if safe(p,at+bent.normalized()*look,here): return bent
	return path

func safe(p, at: Vector3, height: float) -> bool:
	var pier = p.game.pier
	if not pier.walkable(at.x,at.z): return false
	return absf(pier.ground(at.x,at.z)-height)<5.0 or height>pier.ground(at.x,at.z)
