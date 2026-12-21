extends CharacterBody3D
## One fighter for each seat. Controllers write commands. Only the simulation
## advances peel, rounds, movement, hit tests and respawn state.
const Art := preload("res://src/Art.gd")
const Guns := preload("res://Models/Weapons/Arsenal.gd")
const Brain := preload("res://src/Player/BananaPlayer/Bot.gd")
const MAX_PEEL := 5
const DRAG := [63.0, 36.0, 19.0, 9.0, 3.9]
const STEER := [71.0, 61.0, 49.0, 37.0, 24.0]
const STANDING := 2.58
const LOW := 1.03
const VAULT_LENGTH := 0.32
@onready var game = get_parent()
@onready var rig = $Banana
@onready var camera: Camera3D = $Camera
@onready var hitbox: CollisionShape3D = $Hitbox
var down_target := Area3D.new()
var seat := 0
var callsign := "YOU"
var accent := Color("c34227")
var brain
var kills := 0
var deaths := 0
var slips := 0
var streak := 0
var stage := 0
var respawn_time := 0.0
var killer := ""
var spawn_lock := 0.0
var invincible := 0.0
var hurt_flash := 0.0
var hurt_dir := Vector3.ZERO
var spill_time := 0.0
var spill_length := 1.0
var juice_time := 0.0
var slip_lock := 0.0
var laid_at := Vector3.ZERO
var slick_time := 0.0
var coyote := 0.0
var jump_buffer := 0.0
var slide_time := 0.0
var slide_wait := 0.0
var slide_buffer := 0.0
var landed := false
var vault_time := 0.0
var vault_hand := Vector3.ZERO
var vault_speed := 0.0
var skid_timer := 0.0
var sprint := 0.0
var running_speed := 0.0
var slot := 0
var ammo := Guns.CAPACITY.duplicate()
var reload_time := 0.0
var cooldown := 0.0
var shot_buffer := 0.0
var hitmarker := 0.0
var killmarker := 0.0
var critical := false
var bloom := 0.0
var shot_index := 0
var since_shot := 1.0
var recoil := Vector2.ZERO
var recoil_speed := Vector2.ZERO
var shake := 0.0
var zoom := 0.0
var cam_distance := 5.3
var cam_height := 2.07
var shoulder := 1.43
var side := 1.0
var bank := 0.0
var landing := 0.0
var shadow: Node3D
var pitch := -0.135
var aim_target := Vector3.ZERO
var clock := 0.0
var look_delta := Vector2.ZERO
var fire_ready := false
var pending := {}
var grenades:=2
var bombs:=1
var carrying:=-1
var armed:=false
var utility_wait:=0.0
var shield:=0.0
var vaulted:=false
var pad_wait:=0.0
var release_trigger:=false

func _ready() -> void:
	shadow = Art.shadow(self,0.56)
	add_to_group("fighters")
	# An independent hurt volume follows the length of the fallen fruit.
	# It cannot push the movement capsule through a wall when the torso rolls.
	down_target.collision_layer = 0
	down_target.collision_mask = 0
	down_target.monitoring = false
	add_child(down_target)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.325
	shape.height = 2.09
	var volume := CollisionShape3D.new()
	volume.shape = shape
	down_target.add_child(volume)
	if seat != 0:
		camera.current = false
		brain = Brain.new()

func alive() -> bool:
	return stage < MAX_PEEL

func center() -> Vector3:
	return position+Vector3.UP*hitbox.position.y

func spawn(at: Vector3, weapon: int) -> void:
	position = at + Vector3.UP*0.045
	basis = Basis(Vector3.UP,atan2(at.x,at.z))
	pitch = -0.135
	velocity = Vector3.ZERO
	stage = 0
	grenades=2
	bombs=1
	armed=false
	carrying=-1
	utility_wait=0
	shield=0
	vaulted=false
	release_trigger=false
	received=false
	replica=game.net.online and not game.net.host
	collision_layer = 1
	down_target.collision_layer = 0
	respawn_time = 0
	invincible = 0
	spawn_lock = 1.54
	spill_time = 0
	juice_time = 0
	slip_lock = 0
	slick_time = 0
	slide_time = 0
	slide_wait = 0
	vault_time = 0
	hurt_flash = 0
	landed = false
	coyote = 0
	shot_buffer = 0
	since_shot = 1
	sprint = 0
	shake = 0
	running_speed = 0
	zoom = 0
	cam_height = 2.07
	cam_distance = 5.4
	shoulder = side*1.43
	landing = 0
	bank = 0
	recoil = Vector2.ZERO
	recoil_speed = Vector2.ZERO
	bloom = 0
	hitmarker = 0
	killmarker = 0
	slot = weapon
	ammo = Guns.CAPACITY.duplicate()
	reload_time = 0
	cooldown = 0.18
	hitbox.shape.height = STANDING
	hitbox.position.y = STANDING*0.5
	clear_input()
	if brain:
		brain.reset()
	rig.reset(weapon)
	shadow.show()
	if brain==null:
		follow(1.0)
		camera.reset_physics_interpolation()
	reset_physics_interpolation()

func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		look_delta += event.screen_relative
		return
	for action in ["jump","slide","swap_shoulder","reload","shoot","grenade","bomb","grab"]:
		if event.is_action_pressed(action):
			pending[action] = true
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_0:
			pending.weapon=9
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			pending.weapon = event.keycode - KEY_1
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			pending.weapon = posmod(slot-1,Guns.NAMES.size())
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			pending.weapon = (slot+1)%Guns.NAMES.size()

func clear_input() -> void:
	pending.clear()
	look_delta = Vector2.ZERO
	fire_ready = false
	shot_buffer = 0
	jump_buffer = 0
	slide_buffer = 0

func local_command() -> Dictionary:
	var cmd := pending
	pending = {}
	var gain: float = 0.0021 * game.sensitivity * (1.0-zoom*(0.66 if slot==Guns.RAIL else 0.38))
	cmd.yaw = rotation.y - look_delta.x*gain
	cmd.pitch = pitch-look_delta.y*gain*(-1 if game.invert else 1)
	look_delta = Vector2.ZERO
	cmd.move = Input.get_vector("move_left","move_right","move_forward","move_back")
	for key in ["walk","focus"]:
		cmd[key] = Input.is_action_pressed(key)
	cmd.vault = Input.is_action_pressed("jump")
	cmd.crouch = Input.is_action_pressed("slide")
	if not Input.is_action_pressed("shoot"):
		fire_ready = true
	cmd.fire = fire_ready and Input.is_action_pressed("shoot")
	return cmd

func sound(clip: String, tone := 1.0) -> void:
	game.sound.at(clip,position,game.player.position,tone,self == game.player)

func take_hit(attacker, power: int, travel: Vector3, crit: bool, impact:=Vector3.INF) -> void:
	if not alive() or spawn_lock > 0 or invincible > 0 or not game.playing():
		return
	if shield>0:
		shield=0
		invincible=.32
		game.burst(center(),Color("79e5b6"),6)
		sound("mag")
		return
	var site:Vector3=rig.wound_site(impact,travel)
	rig.puncture(site,stage)
	game.net.broadcast("wound",[seat,site,stage])
	if carrying>=0: game.cargo.drop(self,false)
	stage = mini(MAX_PEEL,stage+power)
	hurt_flash = 0.47
	invincible = 0.54
	hurt_dir = -travel.slide(Vector3.UP).normalized()
	if hurt_dir.is_zero_approx():
		hurt_dir = basis.z
	shake = 0.059
	attacker.hitmarker = 0.185
	attacker.critical = crit
	if attacker == game.player:
		game.sound.play("crit" if crit else "hit")
	sound("hurt",1.06-stage*0.062)
	game.burst(center(),Art.GOLD,7)
	var away := (velocity.slide(Vector3.UP)*0.39 - hurt_dir*7.4).normalized()
	if away.is_zero_approx():
		away = -hurt_dir
	if is_on_floor():
		lay_juice()
	if not alive():
		velocity = away*10.4 + Vector3.UP*2.9
		collision_layer = 0
		down_target.collision_layer = 0
		spill_time = 0
		respawn_time = 3.0
		rig.collapse(0.0)
		killer = attacker.callsign
		game.knockout(attacker,self)
		return
	juice_time = 3.15 + stage*0.63
	tumble(away,1.03+stage*0.171)

func slip(owner) -> void:
	if owner == self or slip_lock > 0 or not alive() or spawn_lock > 0:
		return
	var dir := velocity.slide(Vector3.UP).normalized()
	if dir.is_zero_approx():
		dir = -basis.z
	owner.slips += 1
	tumble(dir,1.27+stage*0.1)
	game.net.broadcast("trip",[owner.seat,seat])
	if owner == game.player:
		game.event("TRIPPED  "+callsign)

func tumble(dir: Vector3, duration: float) -> void:
	if carrying>=0: game.cargo.drop(self,false)
	var already := spill_time > 0
	vault_time = 0
	slide_time = 0
	coyote = 0
	jump_buffer = 0
	slide_buffer = 0
	# Follow-up rounds shove a downed player but do not restart the stun.
	if not already:
		spill_length = duration
		spill_time = duration
		slip_lock = duration+0.85
		velocity = dir*(7.75+stage*0.88) + Vector3.UP*maxf(3.6,velocity.y)
		sound("skid",1.12-stage*0.062)
	else:
		velocity = (velocity+dir*3.2+Vector3.UP*1.2).limit_length(12.5)
	rig.trip(dir,stage,already)
	game.net.broadcast("spill",[seat,dir,stage,already])

func lay_juice() -> void:
	laid_at = position
	slick_time = 0.072
	game.slick(self,position)

func tick(dt: float, cmd: Dictionary) -> void:
	clock += dt
	utility_wait=maxf(0,utility_wait-dt)
	shield=maxf(0,shield-dt)
	if not alive():
		dead_tick(dt)
		return
	basis = Basis(Vector3.UP,cmd.yaw)
	pitch = clampf(cmd.pitch,-1.18,0.98)
	if cmd.has("weapon"):
		equip(cmd.weapon)
	if cmd.get("swap_shoulder",false):
		side = -side
	if cmd.get("reload",false):
		reload_gun()
	if cmd.get("shoot",false):
		shot_buffer = 0.125
	if spill_time <= 0:
		if cmd.get("jump",false):
			jump_buffer = 0.132
		if cmd.get("slide",false):
			slide_buffer = 0.19
	var focused: bool = cmd.get("focus",false) and reload_time <= 0
	zoom = lerpf(zoom,float(focused),1.0-exp(-17*dt))
	invincible -= dt
	spawn_lock -= dt
	juice_time -= dt
	slip_lock -= dt
	hurt_flash -= dt
	killmarker -= dt
	hitmarker -= dt
	since_shot += dt
	shake = move_toward(shake,0,dt*0.43)
	landing = move_toward(landing,0,dt*5.2)
	move_fighter(dt,cmd)
	if brain==null:
		follow(dt)
		target_crosshair()
	else:
		aim_target = center()-basis.z.rotated(basis.x,pitch)*cmd.get("range",42.0)
	game.cargo.use(self,cmd)
	present(dt)
	if carrying>=0 or release_trigger:
		shot_buffer=0
		if carrying<0 and not cmd.get("fire",false):
			release_trigger=false
		return
	tick_weapon(dt,cmd.get("fire",false))

func present(dt:float) -> void:
	rig.update_pose(self,dt)
	rig.guns[slot].visible=carrying<0
	if rig.blend > 0.1:
		down_target.transform = rig.body.transform.translated_local(rig.CENTER)
		down_target.collision_layer = 2
	elif down_target.collision_layer != 0:
		down_target.collision_layer = 0
	if self == game.player:
		var limit := (2.33 if stage >= 2 else 1.73)-zoom*0.45
		rig.fit_camera(self,cam_distance < limit+(0.3 if rig.close_up else 0.0))

func move_fighter(dt: float, cmd: Dictionary) -> void:
	var move: Vector2 = cmd.move.limit_length()
	var dir := basis*Vector3(move.x,0,move.y)
	var grounded := is_on_floor()
	var flat := velocity.slide(Vector3.UP)
	slide_wait -= dt
	slide_time -= dt
	spill_time -= dt
	slide_buffer -= dt
	slick_time -= dt
	skid_timer -= dt
	jump_buffer -= dt
	coyote -= dt
	vault_time -= dt
	var down := spill_time > 0
	if grounded and not down:
		vaulted=false
		coyote = 0.084
	var walking: bool = cmd.get("walk",false)
	var rush: bool = move.y < -0.56 and not walking and zoom < 0.25 and since_shot > 0.28 and reload_time <= 0 and not down
	sprint = move_toward(sprint,float(rush),dt*3.3)
	if grounded and not down and slide_wait <= 0 and flat.length() > 4.7:
		if slide_buffer > 0 or (landed and cmd.get("crouch",false)):
			slide_buffer = 0
			slide_wait = 1.12
			slide_time = 0.59
			flat = flat.normalized()*minf(flat.length()+1.2,9.3)
			sound("slide")
	if down:
		# Only a weak rolling force is available on the ground. Horizontal
		# momentum decays more slowly at the deeper peel stages.
		flat = flat.move_toward(Vector3.ZERO,dt*(4.4-0.76*stage))
		flat = (flat + dir*dt*(7.35 if grounded else 1.2)).limit_length(11.8)
	elif slide_time > 0:
		flat = (flat+dir*dt*3.6).move_toward(Vector3.ZERO,dt*7.5)
	elif grounded:
		var speed := 6.05 + sprint*1.77 + stage*0.24
		if carrying>=0: speed*=.86
		if walking or zoom > 0.32:
			speed = 3.2 if walking else 4.16
		var rate: float = DRAG[stage] if dir.is_zero_approx() else STEER[stage]
		flat = flat.move_toward(dir*speed,dt*rate)
	else:
		if not dir.is_zero_approx():
			flat = flat.move_toward(dir*maxf(6.15,flat.length()),dt*17.4)
		flat = flat.move_toward(Vector3.ZERO,dt*0.64)
	velocity = flat+Vector3.UP*(velocity.y-dt*(29 if velocity.y < 0 else 26))
	if not down and jump_buffer > 0 and coyote > 0:
		velocity.y = 8.65
		coyote = 0
		jump_buffer = 0
		slide_time = 0
		sound("jump",0.96)
	if not down and not grounded and move.y < -0.53 and cmd.get("vault",false) and velocity.y > -3:
		if vault_time <= 0 and not vaulted:
			try_vault(dir)
	if vault_time > 0 and move.y < -0.53:
		velocity = dir*vault_speed + Vector3.UP*velocity.y
	pad_wait-=dt
	if grounded and not down and pad_wait<=0:
		for pad in game.pier.pads:
			if position.distance_squared_to(pad[0])<2.38:
				velocity=pad[1]*15.25+Vector3.UP*13.2
				pad_wait=1.2
				coyote=0
				sound("jump",.75)
	var incoming := velocity
	move_and_slide()
	if down and is_on_wall() and incoming.dot(get_wall_normal()) < -3.6:
		velocity = incoming.bounce(get_wall_normal())*0.56
		rig.bounce()
		sound("thump")
	landed = not grounded and is_on_floor()
	if landed and incoming.y < -2.8:
		landing = clampf(-incoming.y/13.0,0.2,1)
		sound("thump" if down else "land")
		game.dust(position,flat.normalized(),4)
		if down:
			rig.bounce()
			shake = 0.032
	running_speed = velocity.slide(Vector3.UP).length()
	var goal := LOW if down or slide_time > 0 else STANDING
	var height := move_toward(hitbox.shape.height,goal,dt*14)
	if not is_equal_approx(hitbox.shape.height,height):
		hitbox.shape.height = height
		hitbox.position.y = height*0.5
	shadow.visible = is_on_floor()
	if is_on_floor():
		if (down or slide_time>0) and skid_timer <= 0 and running_speed > 3:
			skid_timer = 0.11
			game.dust(position,flat.normalized(),2)
		if slick_time <= 0 and (juice_time > 0 or (stage >= 3 and running_speed > 5.5)):
			if position.distance_to(laid_at) > 0.72:
				lay_juice()

func try_vault(dir: Vector3) -> void:
	var chest := position+Vector3.UP*0.12
	var edge := ray(chest,chest+dir*1.53,4)
	if not edge or edge.normal.dot(dir) > -0.51:
		return
	var lip: Vector3 = edge.position-edge.normal*0.14
	var top := ray(lip+Vector3.UP*1.74,lip,4)
	if not top or top.normal.y < 0.91 or top.collider != edge.collider:
		return
	if ray(top.position+Vector3.UP*.05,top.position+Vector3.UP*(STANDING+.21),4):
		return
	vaulted=true
	vault_hand = top.position - basis.x*0.33*side
	vault_speed = clampf(running_speed,5.5,8.7)
	vault_time = VAULT_LENGTH
	velocity.y = maxf(velocity.y,sqrt(52.0*(vault_hand.y-position.y+0.24)))
	sound("land",1.23)

func follow(dt: float) -> void:
	# Critically damped camera kick, with roll confined to the view axis.
	recoil_speed += (-590.0*recoil - 40.0*recoil_speed)*dt
	recoil += recoil_speed*dt
	var orientation := Basis(Vector3.UP,rotation.y+recoil.x) * Basis(Vector3.RIGHT,pitch+recoil.y)
	var target_bank := -velocity.dot(basis.x)*0.0016*(1.0-zoom)
	bank = lerpf(bank, clampf(target_bank,-0.028,0.028), 1-exp(-11*dt))
	var crouch := slide_time > 0 or spill_time > 0
	var height := (1.24 if crouch else 2.01) - landing*0.21
	cam_height = lerpf(cam_height,height,1-exp(-15*dt))
	var anchor := position + Vector3.UP*cam_height
	var offset_x := 1.32 + minf(stage,2)*0.081 + (0.42 if spill_time>0 else 0.0)
	shoulder = lerpf(shoulder, side*offset_x, 1-exp(-13*dt))
	var offset := orientation*Vector3(shoulder,0.32-zoom*0.21,4.89-1.92*zoom + (0.48 if crouch else 0.0))
	var gap := offset.length()
	var back := offset.normalized()
	# Keep the near plane clear of the sides of crates as well as their tops.
	for sample in [Vector3.ZERO,orientation.x*0.145,-orientation.x*0.145,Vector3.DOWN*(0.49 if spill_time>0 else 0.13)]:
		var hit := ray(anchor+sample,anchor+sample+back*(offset.length()+0.22),4)
		if hit:
			gap = minf(gap, maxf(0.13,(anchor+sample).distance_to(hit.position)-0.22))
	cam_distance = minf(gap,lerpf(cam_distance,gap,1.0-exp(-17*dt)))
	camera.global_basis = orientation * Basis(Vector3.BACK,bank)
	var vibration := Vector3(sin(clock*103),cos(clock*134),0)*shake
	camera.global_position = anchor + back*cam_distance + orientation*vibration
	var fov := 67.0 - zoom*(40 if slot == Guns.RAIL else 20) + minf(7.5,running_speed*0.42)*(1-zoom)
	camera.fov = lerpf(camera.fov,fov,1-exp(-14*dt))

func ray(a: Vector3, b: Vector3, mask: int, skip: Array[RID] = []) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(a,b,mask,skip)
	if mask & 1:
		query.collide_with_areas = true
		query.collision_mask = mask | 2 | 8
		if not skip.is_empty():
			var excluded := skip.duplicate()
			for fighter in game.fighters:
				if skip.has(fighter.get_rid()):
					excluded.append(fighter.down_target.get_rid())
			query.exclude = excluded
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider is Area3D:
		hit.collider = hit.collider.get_parent()
	return hit

func equip(index: int) -> void:
	if index == slot or index < 0 or index >= Guns.NAMES.size():
		return
	slot = index
	rig.equip(index)
	reload_time = 0
	cooldown = 0.185
	bloom = 0
	shot_index = 0
	sound("click")
	if ammo[slot] == 0:
		reload_gun()

func reload_gun() -> void:
	if ammo[slot] < Guns.CAPACITY[slot] and reload_time <= 0:
		reload_time = Guns.RELOAD[slot]
		sound("unlatch",0.96+slot*0.06)

func reload_fraction() -> float:
	return 1.0 - reload_time/Guns.RELOAD[slot] if reload_time > 0 else 0.0

func tick_weapon(dt: float, firing: bool) -> void:
	cooldown -= dt
	shot_buffer -= dt
	bloom = move_toward(bloom,0,dt*2.2)
	if reload_time > 0:
		# An early manual reload can be interrupted with a deliberate trigger press.
		if shot_buffer > 0 and ammo[slot] > 0 and reload_fraction() < 0.68:
			reload_time = 0
			rig.equip(slot)
			cooldown = 0.08
		else:
			var prev := reload_fraction()
			reload_time -= dt
			if reload_time <= 0:
				ammo[slot] = Guns.CAPACITY[slot]
				sound("click",1.34)
			elif prev < 0.61 and reload_fraction() >= 0.61:
				sound("mag",1.0-slot*0.057)
			elif prev < 0.82 and reload_fraction() >= 0.82:
				sound("rack",1.0+slot*0.071)
			return
	if cooldown > 0 or not (shot_buffer > 0 or firing):
		return
	shot_buffer = 0
	cooldown = Guns.INTERVAL[slot] + maxf(-dt,cooldown)
	spawn_lock = 0
	if slot != Guns.KNIFE:
		ammo[slot] -= 1
	if since_shot > 0.33:
		shot_index = 0
	since_shot = 0.0
	fire()
	shot_index += 1
	var kick: float = Guns.KICK[slot] * (1.0-0.33*zoom)
	bloom = minf(1, bloom + (0.345 if slot == 0 else 0.92))
	if not brain:
		recoil_speed += Vector2(sin(shot_index*2.43)*0.31,1.0)*kick
	rig.discharge()
	shake = maxf(shake,kick*0.014)
	sound(Guns.SOUNDS[slot],randf_range(.97,1.03)*Guns.TONE[slot])
	if ammo[slot] == 0:
		reload_gun()

func fire() -> void:
	var start: Vector3 = rig.muzzle.global_position
	var forward := -basis.z.rotated(basis.x,pitch)
	if ray(center(),start,4) or (aim_target-start).dot(forward) <= 0.03:
		start = center()
	if slot == Guns.KNIFE:
		game.net.broadcast("shot",[seat,slot,start,forward,start])
		var best := 2.75
		var victim
		for rival in game.fighters:
			if rival == self or not rival.alive():
				continue
			var gap: Vector3 = rival.center()-center()
			if gap.length() < best and forward.dot(gap.normalized()) > 0.57 and not ray(center(),rival.center(),4):
				best = gap.length()
				victim = rival
		if victim:
			victim.take_hit(self,3,forward,false)
		else:
			var strike:=ray(center(),center()+forward*2.8,4|8)
			if strike: game.cargo.hit_cover(self,strike,4)
		return
	var dir := start.direction_to(aim_target)
	var across := dir.cross(Vector3.UP).normalized()
	var up := across.cross(dir)
	if slot in [Guns.RIFLE,Guns.SPRAY,Guns.BANK] and shot_index > 0:
		var spread := (0.044 if slot==Guns.SPRAY else .016)*bloom*(1.0-0.76*zoom)
		dir = (dir + across*randf_range(-spread,spread)+up*randf_range(-spread,spread)).normalized()
	game.muzzle_flash(start,dir,slot)
	if slot in [Guns.ROCKET,Guns.GOO,Guns.MORTAR]:
		game.net.broadcast("shot",[seat,slot,start,dir,start])
		if slot==Guns.ROCKET: game.projectile(self,start,dir*29.5)
		elif slot==Guns.GOO: game.cargo.launch(self,start,dir*34.0,"juice")
		else: game.cargo.launch(self,start,dir*23.0+Vector3.UP*4.3,"shell")
		return
	if slot != Guns.RAIL:
		game.casing(rig.hands.global_position,basis,velocity,slot)
	var contacts := {}
	var points:={}
	var directions:={}
	for i in (9 if slot == Guns.SCATTER else 1):
		var aim := dir
		if i > 0:
			var angle := TAU*i/8.0+shot_index*0.4
			var spread := (0.099-0.041*zoom)*(0.59 if i%2==0 else 1.0)
			aim = (dir+across*cos(angle)*spread+up*sin(angle)*spread).normalized()
		var end := start+aim*118
		var impact := ray(start,end,5,[get_rid()])
		var from:=start
		if slot==Guns.BANK and impact and not impact.collider.is_in_group("fighters"):
			game.tracer(start,impact.position,Guns.COLORS[slot],.024)
			game.net.broadcast("shot",[seat,slot,start,aim,impact.position])
			game.cargo.hit_cover(self,impact,1)
			from=impact.position+impact.normal*.043
			aim=aim.bounce(impact.normal)
			end=from+aim*58
			impact=ray(from,end,5,[get_rid()])
		if impact:
			end = impact.position
			if impact.collider.is_in_group("fighters"):
				var victim = impact.collider
				points[victim]=end
				directions[victim]=aim
				var head: bool = end.y > victim.center().y+0.54 and victim.spill_time <= 0
				var contact: Vector2i = contacts.get(victim,Vector2i.ZERO)
				contacts[victim] = contact+Vector2i(1,int(head))
			else:
				game.cargo.hit_cover(self,impact,Guns.POWER[slot])
				if i==0: game.impact(end,impact.normal)
		if i==0:
			game.net.broadcast("shot",[seat,slot,from,aim,end])
		game.tracer(from,end,Guns.COLORS[slot],0.045 if slot == Guns.RAIL else 0.019)
	for victim in contacts:
		var power: int = Guns.POWER[slot]
		var crit: bool = contacts[victim].y > 0
		if slot == Guns.SCATTER:
			power = 1 + int(contacts[victim].x >= 3) + int(contacts[victim].x >= 6)
		elif crit:
			power += 1
		victim.take_hit(self,power,directions[victim],crit,points[victim])

func dead_tick(dt: float) -> void:
	respawn_time -= dt
	var incoming := velocity
	velocity.y -= dt*22.0
	move_and_slide()
	if is_on_wall():
		velocity = incoming.bounce(get_wall_normal())*0.61
	velocity = velocity.move_toward(Vector3.ZERO,dt*5.73)
	rig.collapse(dt)
	shadow.visible = is_on_floor()
	if self == game.player:
		death_camera(dt)
	if respawn_time <= 0 and game.playing():
		game.redeploy(self)

func death_camera(dt:float) -> void:
	var pivot := position+Vector3.UP*0.25
	var offset := basis*Vector3(0,3.3,3.7)
	var hit := ray(pivot+Vector3.UP,pivot+offset,4)
	var target := pivot+offset if not hit else pivot+Vector3.UP*4.12+basis.z*0.36
	camera.global_position = camera.global_position.lerp(target,1.0-exp(-7*dt))
	camera.look_at(pivot)
	camera.fov = lerpf(camera.fov,56.0,dt*6)

# The host sends three fighters per datagram. Continuous pose state can lose a
# frame. Discrete changes (shots, holes and world damage) use reliable RPCs.
var replica := false
var ground_contact := false
var goal_at := Vector3.ZERO
var goal_yaw := 0.0
var goal_pitch := 0.0
var goal_roll := Basis.IDENTITY
var received := false
var extrapolation := 0.0
var net_feet := [Vector3.ZERO,Vector3.ZERO]

func pack_state() -> PackedFloat32Array:
	var q:Quaternion=rig.roll.get_rotation_quaternion()
	var packet:=PackedFloat32Array([
		position.x,position.y,position.z,velocity.x,velocity.y,velocity.z,rotation.y,pitch,
		stage,spawn_lock,spill_time,spill_length,slide_time,vault_time,side,zoom,slot,
		ammo[slot],reload_time,since_shot,respawn_time,running_speed,sprint,juice_time,
		hurt_flash,hurt_dir.x,hurt_dir.z,hitmarker,killmarker,bloom,critical,
		kills,deaths,slips,hitbox.shape.height,is_on_floor(),rig.stride,rig.blend,
		q.x,q.y,q.z,q.w,rig.spin.x,rig.spin.y,rig.spin.z,
		aim_target.x,aim_target.y,aim_target.z,grenades,bombs,carrying,armed,shield,
		rig.limbs.feet[0].position.x,rig.limbs.feet[0].position.y,rig.limbs.feet[0].position.z,
		rig.limbs.feet[1].position.x,rig.limbs.feet[1].position.y,rig.limbs.feet[1].position.z,
		vault_hand.x,vault_hand.y,vault_hand.z,landing,shot_index,utility_wait
	])
	return packet

func unpack_state(a:PackedFloat32Array) -> void:
	replica=true
	goal_at=Vector3(a[0],a[1],a[2])
	goal_yaw=a[6]
	goal_pitch=a[7]
	var snap:bool=not received or (not alive() and a[8]<MAX_PEEL) or goal_at.distance_squared_to(position)>16
	if not alive() and a[8]<MAX_PEEL:
		spawn(goal_at-Vector3.UP*.045,int(a[16]))
	if snap:
		position=goal_at
		basis=Basis(Vector3.UP,goal_yaw)
		pitch=goal_pitch
		reset_physics_interpolation()
		camera.reset_physics_interpolation()
	received=true
	extrapolation=.064
	velocity=Vector3(a[3],a[4],a[5])
	stage=int(a[8])
	spawn_lock=a[9]
	spill_time=a[10]
	spill_length=a[11]
	slide_time=a[12]
	vault_time=a[13]
	side=a[14]
	zoom=a[15]
	if slot!=int(a[16]):
		slot=int(a[16])
		rig.equip(slot)
	ammo[slot]=int(a[17])
	if reload_time<=0 and a[18]>0: sound("unlatch")
	if reload_time>0 and a[18]<=0: sound("rack")
	reload_time=a[18]
	since_shot=a[19]
	respawn_time=a[20]
	running_speed=a[21]
	sprint=a[22]
	juice_time=a[23]
	hurt_flash=a[24]
	hurt_dir=Vector3(a[25],0,a[26])
	if a[27]>hitmarker+.08 and game.player==self: sound("crit" if a[30] else "hit")
	hitmarker=a[27]
	killmarker=a[28]
	bloom=a[29]
	critical=bool(a[30])
	kills=int(a[31])
	deaths=int(a[32])
	slips=int(a[33])
	hitbox.shape.height=a[34]
	hitbox.position.y=a[34]*.5
	ground_contact=bool(a[35])
	rig.stride=a[36]
	rig.blend=a[37]
	goal_roll=Basis(Quaternion(a[38],a[39],a[40],a[41]).normalized())
	rig.spin=Vector3(a[42],a[43],a[44])
	if snap or rig.blend<=.12:
		rig.roll=goal_roll
	aim_target=Vector3(a[45],a[46],a[47])
	grenades=int(a[48])
	bombs=int(a[49])
	carrying=int(a[50])
	armed=bool(a[51])
	shield=a[52]
	net_feet=[Vector3(a[53],a[54],a[55]),Vector3(a[56],a[57],a[58])]
	vault_hand=Vector3(a[59],a[60],a[61])
	landing=a[62]
	shot_index=int(a[63])
	utility_wait=a[64]
	collision_layer=1 if alive() else 0
	if not alive():
		down_target.collision_layer=0
		rig.collapse(0)

func replica_tick(dt:float,cmd:Dictionary) -> void:
	if not received:
		return
	clock+=dt
	var own:bool=game.player==self
	var weight:=1.0-exp(-dt*28)
	if extrapolation>0:
		goal_at+=velocity*minf(extrapolation,dt)
		extrapolation-=dt
	# Integrate a small amount of local movement immediately. Authoritative
	# contacts and impulses correct the prediction on the next snapshot.
	if alive() and own and ground_contact and spill_time<=0 and slide_time<=0:
		var drive:Vector2=cmd.move
		var wish:=basis*Vector3(drive.x,0,drive.y)*(3.2 if cmd.get("walk",false) else 6.05+sprint*1.77)
		var delta_motion:=velocity.slide(Vector3.UP).move_toward(wish,STEER[stage]*dt)
		var step:=delta_motion*dt
		if step.length_squared()>.000001 and not test_move(global_transform,step):
			position+=step
	position=position.lerp(goal_at,weight)
	shadow.visible=ground_contact
	if not alive():
		rig.collapse(dt)
		if own: death_camera(dt)
		return
	basis=Basis(Vector3.UP,cmd.yaw if own else lerp_angle(rotation.y,goal_yaw,weight))
	pitch=clampf(cmd.pitch,-1.18,.98) if own else lerpf(pitch,goal_pitch,weight)
	shake=move_toward(shake,0,.43*dt)
	if own:
		follow(dt)
		target_crosshair()
	elif brain==null:
		shoulder=side*1.32
	rig.roll=rig.roll.slerp(goal_roll,weight).orthonormalized()
	if rig.blend>.05:
		rig.limbs.flailing=true
		for i in 2:
			rig.limbs.loose_feet[i]=net_feet[i]
			rig.limbs.foot_velocity[i]=Vector3.ZERO
	present(dt)

func target_crosshair() -> void:
	var eye := camera.global_position
	aim_target = eye-camera.global_basis.z*118
	var hit := ray(eye,aim_target,5,[get_rid()])
	if hit:
		aim_target = hit.position

func shot_fx(index:int,start:Vector3,dir:Vector3,end:Vector3) -> void:
	rig.discharge()
	sound(Guns.SOUNDS[index],randf_range(.97,1.03))
	if self==game.player:
		recoil_speed.y+=Guns.KICK[index]*(1-.33*zoom)
		shake=.019*Guns.KICK[index]
	if index!=Guns.KNIFE:
		game.muzzle_flash(start,dir,index)
		if end!=start:
			game.tracer(start,end,Guns.COLORS[index],.028)
