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
const RUN := 8.4
const SPRINT := 2.3
const JUMP := 9.4
const BOWL := 12.0      # speed at which a slide becomes a bowling ball
const LOOK := 0.0021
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
# Momentum
var points := 0.0
var falls := 0
var combo := 0
var combo_time := 0.0
var last_foe
var foe_time := 0.0
var flung := 0.0         # seconds left as a thrown projectile
var wet := 0.0           # 0 dry ground, 1 pure syrup
var surf := 0.0
var rise := 0.0
var rail := -1
var rail_at := 0.0
var rail_way := 1.0
var rail_speed := 0.0
var rail_wait := 0.0
var fell := false
# Grabbed, enchanted or dancing
var held_by := -1
var held_time := 0.0
var spell := -1
var spell_roll := 0.0
var big := 0.0
var comet := 0.0
var moon := 0.0
var hot := 0.0
var emote_time := 0.0
var dance := 0
var eye_y := INF
var haste := 0.0
var trace := {}

func _ready() -> void:
	shadow = Art.shadow(self,0.56)
	add_to_group("fighters")
	floor_max_angle = .93
	safe_margin = .02
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.far = 620.0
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
	if carrying>=0: game.cargo.drop(self,false)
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
	last_foe = null
	foe_time = 0
	flung = 0
	surf = 0
	rise = 0
	rail = -1
	rail_wait = 0
	fell = false
	held_by = -1
	big = 0
	comet = 0
	moon = 0
	emote_time = 0
	eye_y = INF
	trace.clear()
	slot = weapon
	ammo = Guns.CAPACITY.duplicate()
	reload_time = 0
	cooldown = 0.18
	hitbox.shape.height = STANDING
	hitbox.position.y = STANDING*0.5
	clear_input()
	if brain:
		brain.reset()
	rig.scale=Vector3.ONE
	rig.reset(weapon)
	shadow.show()
	reset_physics_interpolation()
	if self==game.player: render(1.0)

func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		look_delta += event.screen_relative
		return
	for action in ["jump","slide","swap_shoulder","reload","shoot","grenade","bomb","grab","spell","emote"]:
		if event.is_action_pressed(action):
			pending[action] = true
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_0:
			pending.weapon=9
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			pending.weapon = event.keycode - KEY_1
	if event.is_action_pressed("last_gun"):
		pending.weapon = posmod(slot-1,Guns.NAMES.size())
	if event.is_action_pressed("next_gun"):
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
	var gain := look_gain()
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

## Remember who last touched this fighter. They earn the kill if the map wins.
func sound(clip: String, tone := 1.0) -> void:
	game.sound.at(clip,position,game.player.position,tone,self == game.player)

func take_hit(attacker, power: int, travel: Vector3, crit: bool, impact:=Vector3.INF, push:=7.4) -> void:
	if not alive() or spawn_lock > 0 or invincible > 0 or not game.playing():
		return
	blame(attacker)
	if shield>0:
		shield=0
		invincible=.32
		game.vfx.zap_burst(center(),Color("79e5ff"),1.2)
		sound("mag")
		return
	var site:Vector3=rig.wound_site(impact,travel)
	rig.puncture(site,stage)
	game.net.broadcast("wound",[seat,site,stage])
	if carrying>=0: game.cargo.drop(self,false)
	stage = mini(MAX_PEEL,stage+power)
	hurt_flash = 0.47
	invincible = 0.54
	emote_time = 0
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
	var away := (velocity.slide(Vector3.UP)*0.39 - hurt_dir*push).normalized()
	if away.is_zero_approx():
		away = -hurt_dir
	if is_on_floor():
		lay_juice()
	if not alive():
		velocity = away*(push+3.0) + Vector3.UP*2.9
		collision_layer = 0
		down_target.collision_layer = 0
		spill_time = 0
		slide_time = 0
		rail = -1
		respawn_time = 2.0
		game.cargo.free_captive(self)
		rig.collapse(0.0)
		killer = attacker.callsign
		# Weather never scores. Whoever touched this banana last does.
		if attacker.seat<0:
			attacker = last_foe if foe_time>0 else null
		game.knockout(attacker,self,"" if killer!="THE WEATHER" else "FRIED")
		return
	juice_time = 3.15 + stage*0.63
	if big>0:
		velocity+=away*3.0
		return
	tumble(away,0.78+stage*0.12,push)

func slip(owner) -> void:
	if owner == self or slip_lock > 0 or not alive() or spawn_lock > 0 or big>0:
		return
	var dir := velocity.slide(Vector3.UP).normalized()
	if dir.is_zero_approx():
		dir = -basis.z
	upend(owner,dir,0.95+stage*0.08,maxf(7.4,velocity.slide(Vector3.UP).length()*.9))

## Knock somebody off their feet and give the credit to the culprit.
func tumble(dir: Vector3, duration: float, push := 7.4) -> void:
	if carrying>=0: game.cargo.drop(self,false)
	var already := spill_time > 0
	vault_time = 0
	slide_time = 0
	coyote = 0
	jump_buffer = 0
	slide_buffer = 0
	rail = -1
	rail_wait = .5
	emote_time = 0
	# Follow-up rounds shove a downed player but do not restart the stun.
	if not already:
		spill_length = duration
		spill_time = duration
		slip_lock = duration+0.85
		velocity = dir*(push+0.35+stage*0.88) + Vector3.UP*maxf(3.6,velocity.y)
		sound("skid",1.12-stage*0.062)
	else:
		velocity = (velocity+dir*push*.45+Vector3.UP*1.2).limit_length(26.0)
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
	if cmd.get("emote",false) and is_on_floor() and spill_time<=0 and carrying<0:
		dance=(dance+1)%3
		emote_time=3.6
		sound("honk",[1.0,1.26,.8][dance])
	elif emote_time>0 and (cmd.move.length()>.3 or cmd.get("fire",false) or jump_buffer>0 or not is_on_floor()):
		emote_time=0
	var focused: bool = cmd.get("focus",false) and reload_time <= 0
	zoom = lerpf(zoom,float(focused),1.0-exp(-17*dt))
	tick_timers(dt)
	move_fighter(dt,cmd)
	if not alive(): return
	if brain==null:
		target_crosshair()
	else:
		aim_target = center()-basis.z.rotated(basis.x,pitch)*cmd.get("range",42.0)
	if held_by<0:
		game.cargo.use(self,cmd)
		if cmd.get("spell",false): game.magic.cast(self)
	present(dt)
	if carrying>=0 or release_trigger or held_by>=0:
		shot_buffer=0
		if carrying<0 and not cmd.get("fire",false):
			release_trigger=false
		return
	tick_weapon(dt,cmd.get("fire",false))

func present(dt:float) -> void:
	var size:=lerpf(rig.scale.x,1.75 if big>0 else 1.0,1.0-exp(-dt*9.0))
	rig.scale=Vector3.ONE*size
	if emote_time>0:
		rig.celebrate(dt,dance)
	else:
		rig.update_pose(self,dt)
	rig.guns[slot].visible=carrying<0 and emote_time<=0
	rig.aura(comet>0 or carrying>=0 or held_by>=0,Color("ffb03b") if comet>0 else Color("6fd8ff"),dt)
	if rig.blend > 0.1:
		down_target.transform = rig.body.transform.translated_local(rig.CENTER)
		down_target.collision_layer = 2
	elif down_target.collision_layer != 0:
		down_target.collision_layer = 0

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
	pad_wait -= dt
	if held_by>=0:
		held_time-=dt
		if cmd.get("jump",false): held_time-=.32
		if held_time<=0 and not replica: game.cargo.free_captive(self)
		return
	if rail>=0:
		grind(dt,cmd,dir)
		return
	var pace: float = game.party.pace
	var down := spill_time > 0
	if grounded and not down:
		vaulted=false
		coyote = 0.105
	var normal := get_floor_normal() if grounded else Vector3.UP
	wet = 0.0
	if grounded:
		var under := ray(position+Vector3.UP*.5,position+Vector3.DOWN*.75,4)
		wet = game.pier.slick_at(under.collider,under.position) if under else game.pier.flooded
		if surf>0: wet=maxf(wet,.95)
	var pull := Vector3(normal.x,0,normal.z)*30.0
	var walking: bool = cmd.get("walk",false)
	var rush: bool = move.y < -0.56 and not walking and zoom < 0.25 and since_shot > 0.28 and reload_time <= 0 and not down
	sprint = move_toward(sprint,float(rush),dt*4.2)
	var pressed: bool = slide_buffer>0 or (landed and cmd.get("crouch",false))
	if grounded and not down and slide_time<=0 and pressed and flat.length()>4.2:
		slide_buffer = 0
		slide_time = 0.55
		# A fresh slide is a real burst of speed. Chaining needs a breath.
		if slide_wait<=0:
			var speed := flat.length()
			flat = flat.normalized()*maxf(speed,minf(maxf(speed,RUN)+3.2,15.5*pace))
			slide_wait = 0.95
			sound("slide")
	elif grounded and not down and wet>.5 and flat.length()>8.0 and (pull.dot(flat)>8.0 or cmd.get("crouch",false)):
		slide_time = maxf(slide_time,.14)
	if comet>0 and not down:
		flat = (flat if flat.length()>1 else dir*2.0-basis.z)
		flat = carve(flat.normalized()*move_toward(flat.length(),22.0*pace,dt*60.0),-basis.z,dt*4.4)
		slide_time = maxf(slide_time,.08)
	elif down:
		# Only a weak rolling force is available on the ground. Horizontal
		# momentum decays more slowly at the deeper peel stages.
		flat = flat.move_toward(Vector3.ZERO,dt*(4.4-0.76*stage)*(1.0-.85*wet)*(.25 if flung>0 else 1.0))
		flat = (flat + dir*dt*(7.35 if grounded else 1.2) + pull*dt*(.6+.4*wet)).limit_length(27.0)
	elif slide_time > 0:
		flat += pull*dt
		flat = flat.move_toward(Vector3.ZERO,dt*lerpf(4.9,.8,wet))
		flat = carve(flat,dir,dt*lerpf(2.5,2.0,wet)).limit_length(27.0)
		if flat.length()<3.6: slide_time=0
		elif cmd.get("crouch",false) and grounded: slide_time=maxf(slide_time,.07)
	elif grounded:
		var speed := (RUN + sprint*SPRINT + stage*0.28)*pace
		if carrying>=0: speed*=.92
		if big>0: speed*=1.12
		if walking or zoom > 0.32:
			speed = 3.2 if walking else 4.9*pace
		var rate: float = lerpf(DRAG[stage],1.4,wet) if dir.is_zero_approx() else lerpf(STEER[stage],15.0,wet)
		if wet>.2: flat += pull*dt*wet*.8
		if flat.length()>speed+.4 and not dir.is_zero_approx() and not walking and flat.dot(dir)>0:
			# Speed earned on a slide bleeds off gently instead of vanishing.
			flat = carve(flat,dir,dt*lerpf(6.5,2.4,wet))
			flat = flat.move_toward(flat.normalized()*speed,dt*lerpf(13.0,2.0,wet))
		else:
			flat = flat.move_toward(dir*speed,dt*rate)
	elif not dir.is_zero_approx():
		var top := 8.9*pace
		if flat.length()<top or flat.dot(dir)<0:
			flat = flat.move_toward(dir*maxf(top*move.length(),flat.length()),dt*27.0)
		else:
			flat = carve(flat,dir,dt*2.6)
	var heavy := gravity_scale()
	velocity = flat+Vector3.UP*(velocity.y-dt*(31.0 if velocity.y < 0 else 25.5)*heavy)
	var hop := false
	if not down and jump_buffer > 0 and coyote > 0:
		velocity.y = JUMP+(1.0 if moon>0 else 0.0)
		if slide_time>0 and flat.length()<17.0: velocity+=flat.normalized()*.9
		coyote = 0
		jump_buffer = 0
		slide_time = 0
		hop = true
		sound("jump",randf_range(.94,1.02))
	# Crest a ramp fast and the ground lets go.
	var climb := -(normal.x*flat.x+normal.z*flat.z)/maxf(normal.y,.2) if grounded else rise-dt*25.0
	if grounded and rise>3.2 and climb<rise-2.6 and flat.length()>9.0 and not hop:
		velocity.y = rise*.94
		hop = true
	rise = climb
	if not down and not grounded and move.y < -0.53 and cmd.get("vault",false) and velocity.y > -3:
		if vault_time <= 0 and not vaulted:
			try_vault(dir)
	if vault_time > 0 and move.y < -0.53:
		velocity = dir*vault_speed + Vector3.UP*velocity.y
	if gadgets(grounded,down): hop=true
	if not grounded and not down and rail_wait<=0 and velocity.y<7.0 and held_by<0 and not cmd.get("crouch",false):
		var near: Array=game.pier.rail_near(position+Vector3.UP*.1,1.35)
		if near.size():
			mount_rail(near[0],near[1])
			return
	var incoming := velocity
	floor_snap_length = 0.0 if hop else .3+flat.length()*.024
	move_and_slide()
	if not replica: shove(incoming)
	if is_on_wall():
		var into := -incoming.dot(get_wall_normal())
		if down and into>3.6:
			velocity = incoming.bounce(get_wall_normal())*0.6
			rig.bounce()
			sound("thump")
		elif into>13.5 and comet<=0 and big<=0 and not replica:
			velocity = Vector3.ZERO
			game.vfx.impact(position+Vector3.UP,get_wall_normal())
			sound("bonk",.86)
			if self==game.player: game.event("BONK")
			tumble(get_wall_normal().slide(Vector3.UP).normalized(),.7,6.0)
		elif slide_time>0 and into>4.0:
			velocity = incoming.bounce(get_wall_normal()).slide(Vector3.UP)*.84+Vector3.UP*maxf(velocity.y,1.5)
			sound("bonk",1.35)
	landed = not grounded and is_on_floor()
	if landed and incoming.y < -2.8:
		landing = clampf(-incoming.y/13.0,0.2,1)
		sound("thump" if down else "land")
		game.dust(position,flat.normalized(),4)
		if down:
			rig.bounce()
			shake = 0.032
		if big>0 and incoming.y<-7 and not replica: game.magic.quake(self)
	running_speed = velocity.slide(Vector3.UP).length()
	var goal := LOW if down or slide_time > 0 else STANDING
	var height := move_toward(hitbox.shape.height,goal,dt*14)
	if not is_equal_approx(hitbox.shape.height,height):
		hitbox.shape.height = height
		hitbox.position.y = height*0.5
	shadow.visible = is_on_floor()
	if is_on_floor():
		if (down or slide_time>0) and skid_timer <= 0 and running_speed > 3:
			skid_timer = 0.055
			if wet>.5: game.vfx.spray(position+Vector3.UP*.1,-velocity.normalized()*.5+Vector3.UP*.4,game.pier.spray_tint,2,running_speed*.32)
			else: game.dust(position,flat.normalized(),1)
		if slick_time <= 0 and not replica and (juice_time > 0 or comet>0 or (stage >= 3 and running_speed > 7.5)):
			if position.distance_to(laid_at) > 0.72:
				lay_juice()
	if position.y<game.pier.kill_y and not replica: fall_off()

## Launch pads and whipped cream. Returns true when the ground should let go.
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
	# Heavy barrels shove an airborne shooter. Point down and fire to fly.
	if not is_on_floor() and slot in [Guns.SCATTER,Guns.MAGNUM,Guns.RAIL]:
		velocity-=-basis.z.rotated(basis.x,pitch)*[0,8.5,0,5.5,0,0,4.5][slot]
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
	if fell:
		velocity=Vector3.ZERO
	else:
		var incoming := velocity
		velocity.y -= dt*22.0*gravity_scale()
		move_and_slide()
		if is_on_wall():
			velocity = incoming.bounce(get_wall_normal())*0.61
		velocity = velocity.move_toward(Vector3.ZERO,dt*5.73)
		shadow.visible = is_on_floor()
	rig.collapse(dt)
	if respawn_time <= 0 and game.playing():
		game.redeploy(self)

func death_camera(dt:float) -> void:
	if fell:
		# Hold at the rim and watch the splash.
		camera.look_at(camera.global_position.lerp(position+Vector3.UP,.98) if camera.global_position.distance_to(position)>1 else position+Vector3.FORWARD)
		camera.fov=lerpf(camera.fov,50.0,1.0-exp(-dt*3.0))
		return
	var at := get_global_transform_interpolated().origin
	var pivot := at+Vector3.UP*0.25
	# Keep whoever did it in the background of the shot.
	var way := basis.z
	if last_foe!=null and last_foe!=self and last_foe.position.distance_to(at)<40:
		var gap: Vector3 = (at-last_foe.position).slide(Vector3.UP)
		if gap.length()>1.5: way = gap.normalized()
	var offset := way*4.1+Vector3.UP*2.3
	var hit := ray(pivot+Vector3.UP,pivot+offset,4)
	var target := pivot+offset if not hit else pivot+Vector3.UP*4.12+way*0.36
	camera.global_position = camera.global_position.lerp(target,1.0-exp(-7*dt))
	if camera.global_position.distance_to(pivot)>.2: camera.look_at(pivot+Vector3.UP*.55-way*.4)
	camera.fov = lerpf(camera.fov,56.0,1.0-exp(-6*dt))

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
var drift := Vector3.ZERO
var fixes := Vector3.ZERO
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
		vault_hand.x,vault_hand.y,vault_hand.z,landing,shot_index,utility_wait,
		points,spell,spell_roll,big,comet,moon,rail,held_by,emote_time,dance,falls,
		game.net.input_stamp.get(seat,0),hot,wet,flung
	])
	return packet

func unpack_state(a:PackedFloat32Array) -> void:
	replica=true
	goal_at=Vector3(a[0],a[1],a[2])
	goal_yaw=a[6]
	goal_pitch=a[7]
	# The local fighter runs ahead of the host. Compare the snapshot with where
	# this client stood when it sent that input, and correct only the difference.
	var predicted:bool=game.player==self and received and alive() and a[8]<MAX_PEEL and a[10]<=0 and spill_time<=0 and a[72]<0 and held_by<0
	var snap:bool=not received or (not alive() and a[8]<MAX_PEEL) or (not predicted and goal_at.distance_squared_to(position)>16)
	var ack:=int(a[76])
	if not predicted: drift=Vector3.ZERO
	if trace.size()>240: trace.clear()
	if predicted and trace.has(ack):
		drift=goal_at-(trace[ack][0]+fixes)
		var slack:Vector3=Vector3(a[3],a[4],a[5])-trace[ack][1]
		if slack.length()>1.5: velocity+=slack*.35
		if drift.length()>3.2: snap=true
		for seq in trace.keys():
			if seq<ack: trace.erase(seq)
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
	if snap:
		trace.clear()
		drift=Vector3.ZERO
	if not predicted or snap:
		velocity=Vector3(a[3],a[4],a[5])
		slide_time=a[12]
		vault_time=a[13]
		running_speed=a[21]
		sprint=a[22]
		vault_hand=Vector3(a[59],a[60],a[61])
		landing=a[62]
		rail=int(a[71])
		wet=a[78]
		hitbox.shape.height=a[34]
		hitbox.position.y=a[34]*.5
		ground_contact=bool(a[35])
		rig.stride=a[36]
		zoom=a[15]
	stage=int(a[8])
	spawn_lock=a[9]
	spill_time=a[10]
	spill_length=a[11]
	side=a[14]
	if slot!=int(a[16]):
		slot=int(a[16])
		rig.equip(slot)
	ammo[slot]=int(a[17])
	if reload_time<=0 and a[18]>0: sound("unlatch")
	if reload_time>0 and a[18]<=0: sound("rack")
	reload_time=a[18]
	since_shot=a[19]
	respawn_time=a[20]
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
	shot_index=int(a[63])
	utility_wait=a[64]
	points=a[65]
	spell=int(a[66])
	spell_roll=a[67]
	big=a[68]
	comet=a[69]
	moon=a[70]
	held_by=int(a[72])
	emote_time=a[73]
	dance=int(a[74])
	falls=int(a[75])
	hot=a[77]
	flung=a[79]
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
	shake=move_toward(shake,0,.43*dt)
	if not alive():
		position=position.lerp(goal_at,weight)
		rig.collapse(dt)
		return
	if own:
		basis=Basis(Vector3.UP,cmd.yaw)
		pitch=clampf(cmd.pitch,-1.18,.98)
	if own and spill_time<=0 and held_by<0:
		# Run the real movement code locally. The host stays in charge of
		# falls, tumbles and damage; its snapshots nudge this copy back in line.
		if cmd.get("jump",false): jump_buffer=.132
		if cmd.get("slide",false): slide_buffer=.19
		zoom=lerpf(zoom,float(cmd.get("focus",false) and reload_time<=0),1.0-exp(-17*dt))
		surf-=dt
		rail_wait-=dt
		since_shot+=dt
		landing=move_toward(landing,0,dt*5.2)
		move_fighter(dt,cmd)
		ground_contact=is_on_floor()
		var nudge:=drift*(1.0-exp(-dt*11.0))
		position+=nudge
		drift-=nudge
		fixes+=nudge
		trace[game.net.input_seq]=[position-fixes,velocity]
	else:
		if extrapolation>0:
			goal_at+=velocity*minf(extrapolation,dt)
			extrapolation-=dt
		position=position.lerp(goal_at,weight)
		shadow.visible=ground_contact
	if not own:
		basis=Basis(Vector3.UP,lerp_angle(rotation.y,goal_yaw,weight))
		pitch=lerpf(pitch,goal_pitch,weight)
	if own:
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
	var view := view_at(position,rotation.y,pitch)
	var forward := -view.basis.z
	aim_target = view.origin+forward*160
	var hit := ray(view.origin+forward*maxf(0,cam_distance-1.4),aim_target,5,[get_rid()])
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

func look_gain() -> float:
	return LOOK*game.sensitivity*(1.0-zoom*(0.66 if slot==Guns.RAIL else 0.38))

func blame(rival) -> void:
	if rival!=null and rival!=self and rival.seat>=0:
		last_foe=rival
		foe_time=6.0

func upend(owner, dir: Vector3, time: float, push: float) -> void:
	blame(owner)
	owner.slips += 1
	tumble(dir,time,push)
	game.net.broadcast("trip",[owner.seat,seat])
	if owner == game.player:
		game.event("TRIPPED  "+callsign)
		game.sound.play("bonk",1.2)

func tick_timers(dt: float) -> void:
	invincible -= dt
	spawn_lock -= dt
	juice_time -= dt
	slip_lock -= dt
	hurt_flash -= dt
	killmarker -= dt
	hitmarker -= dt
	since_shot += dt
	combo_time -= dt
	foe_time -= dt
	flung -= dt
	surf -= dt
	rail_wait -= dt
	emote_time -= dt
	big = maxf(0,big-dt)
	comet = maxf(0,comet-dt)
	moon = maxf(0,moon-dt)
	shake = move_toward(shake,0,dt*0.43)
	landing = move_toward(landing,0,dt*5.2)

func gravity_scale() -> float:
	return game.party.gravity*(.42 if moon>0 else 1.0)

## Turn a velocity toward the stick without spending any of its speed.

func carve(flat: Vector3, dir: Vector3, rate: float) -> Vector3:
	if dir.is_zero_approx() or flat.length_squared()<.01: return flat
	var angle := flat.signed_angle_to(dir,Vector3.UP)
	if absf(angle)>2.3: return flat.move_toward(Vector3.ZERO,rate*4.0)
	return flat.rotated(Vector3.UP,clampf(angle,-rate,rate))

func gadgets(grounded: bool, down: bool) -> bool:
	if pad_wait>0: return false
	if grounded and not down:
		for pad in game.pier.pads:
			if position.distance_squared_to(pad[0])<3.2:
				velocity=pad[1]*maxf(pad[2],velocity.dot(pad[1]))+Vector3.UP*pad[3]
				pad_wait=.6
				coyote=0
				slide_time=0
				sound("whoosh",1.1)
				game.vfx.hoop(position+Vector3.UP*.2,Color("ffe14d"),2.6)
				return true
	for item in game.pier.bouncers:
		var gap: Vector3=position-item[0]
		if gap.y<-1.0 or gap.y>item[1]*2.5: continue
		var reach: float=item[1]*(1.12-gap.y/item[1]*.3)+.46
		if gap.x*gap.x+gap.z*gap.z<reach*reach:
			velocity=velocity.slide(Vector3.UP)*1.08+Vector3.UP*item[2]
			pad_wait=.3
			coyote=0
			slide_time=0
			vaulted=false
			sound("boing",randf_range(.92,1.08))
			game.vfx.splash(position,Color("fff4e6"),1.6)
			return true
	return false

## Loose cargo rolls away from whoever runs into it.

func shove(incoming: Vector3) -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as RigidBody3D
		if body and not body.freeze:
			var force := clampf(-incoming.dot(hit.get_normal()),0,18)
			body.apply_central_impulse((-hit.get_normal()*force+Vector3.UP*force*.12)*body.mass*.55)
			if force>4: game.cargo.touched(body,self)

func mount_rail(id: int, mark: float) -> void:
	rail=id
	rail_at=mark
	var line: Array=game.pier.rail_point(id,mark)
	var along: float=velocity.dot(line[1])
	rail_way=1.0 if along>=0 else -1.0
	if absf(along)<2.0: rail_way=1.0 if (-basis.z).dot(line[1])>=0 else -1.0
	rail_speed=maxf(10.0,absf(along)*1.04+1.0)
	vaulted=false
	emote_time=0
	sound("grind")

func grind(dt: float, cmd: Dictionary, dir: Vector3) -> void:
	var item: Dictionary=game.pier.rails[rail]
	var line: Array=game.pier.rail_point(rail,rail_at)
	var way: Vector3=line[1]*rail_way
	rail_speed+=-way.y*26.0*dt
	if rail_speed<16.5: rail_speed=minf(16.5,rail_speed+dt*9.0)
	rail_speed=clampf(rail_speed,7.0,27.0)
	rail_at+=rail_speed*rail_way*dt
	var ended: bool=not item.closed and (rail_at<0 or rail_at>item.length)
	line=game.pier.rail_point(rail,rail_at)
	way=line[1]*rail_way
	velocity=way*rail_speed
	position=position.lerp(line[0]+Vector3.UP*.17,1.0-exp(-dt*34.0))
	slide_time=.1
	wet=0
	coyote=0
	running_speed=rail_speed
	hitbox.shape.height=move_toward(hitbox.shape.height,LOW,dt*14)
	hitbox.position.y=hitbox.shape.height*.5
	shadow.hide()
	if skid_timer<=0:
		skid_timer=.035
		game.vfx.emit(line[0]+Vector3.UP*.1,-way*4.0+Vector3(randf_range(-2,2),randf_range(1,4),randf_range(-2,2)),Color("ffd76a"),.07,.35,{"stretch":4.0,"glow":2.4,"fall":14.0})
	if fmod(clock,.42)<dt: sound("grind",randf_range(.96,1.06))
	if ended or jump_buffer>0 or cmd.get("slide",false):
		velocity=way*rail_speed+Vector3.UP*(JUMP if jump_buffer>0 else 3.4)+dir*1.5
		if jump_buffer>0: sound("jump",1.1)
		rail=-1
		rail_wait=.34
		jump_buffer=0
		slide_buffer=0
		slide_time=0

## Full-speed contact. Slide, get thrown or go giant and rivals become pins.

func bowl(others: Array) -> void:
	var pace := velocity.length()
	var need := 5.0 if comet>0 else (2.2 if big>0 else (6.5 if flung>0 else BOWL))
	if held_by>=0 or pace<need: return
	var reach := 1.18*(1.75 if big>0 else 1.0)
	for rival in others:
		if rival==self or not rival.alive() or rival.spawn_lock>0 or rival.invincible>0 or rival.held_by>=0: continue
		if rival.slip_lock>0 and comet<=0 and big<=0: continue
		if rival.seat==carrying-100 or (flung>0 and last_foe==rival and flung>.75): continue
		var gap: Vector3=rival.center()-center()
		if absf(gap.y)>1.7*(1.6 if big>0 else 1.0) or gap.slide(Vector3.UP).length()>reach: continue
		var way := gap.slide(Vector3.UP).normalized()
		if (velocity-rival.velocity).dot(way)<need*.55: continue
		if rival.big>0 and big<=0:
			tumble(-way,.8,11.0)
			sound("bonk",.7)
			return
		var push := clampf(pace*1.05,9.0,24.0)
		var aim := (velocity.slide(Vector3.UP).normalized()+way*.7).normalized()
		var owner = last_foe if flung>0 and last_foe!=null else self
		game.vfx.impact(rival.center(),-way)
		game.vfx.hoop(rival.center(),Color("fff1b0"),2.4,.25)
		rival.sound("bonk",randf_range(.9,1.1))
		if comet>0 or big>0:
			rival.take_hit(owner,2 if comet>0 else 1,aim,false,Vector3.INF,push)
			if rival.alive(): rival.velocity.y=maxf(rival.velocity.y,7.5)
			else: continue
		elif owner!=rival:
			rival.upend(owner,aim,1.0+rival.stage*.08,push)
			velocity=velocity*.86+Vector3.UP*2.0
			if flung<=0: shake=maxf(shake,.05)

func fall_off() -> void:
	var culprit=last_foe if foe_time>0 and last_foe!=null else null
	fell=true
	stage=MAX_PEEL
	if carrying>=0: game.cargo.drop(self,false)
	game.cargo.free_captive(self)
	collision_layer=0
	down_target.collision_layer=0
	spill_time=0
	slide_time=0
	respawn_time=1.7
	velocity=Vector3.ZERO
	game.vfx.splash(position+Vector3.UP,game.pier.splash_tint,5.0)
	sound("splash")
	game.net.broadcast("splash",[position])
	rig.collapse(0.0)
	killer=culprit.callsign if culprit else game.pier.fall_word
	game.knockout(culprit,self,game.pier.fall_word)

## Camera pose for a body position and look. The simulation uses it to aim and
## the renderer uses it every frame, so what you see is what you hit.

func view_at(at: Vector3, yaw: float, tilt: float) -> Transform3D:
	var orientation := Basis(Vector3.UP,yaw+recoil.x) * Basis(Vector3.RIGHT,tilt+recoil.y)
	var anchor := at + Vector3.UP*cam_height
	var back := (orientation*Vector3(shoulder,0.32-zoom*0.21,boom())).normalized()
	return Transform3D(orientation*Basis(Vector3.BACK,bank),anchor+back*cam_distance)

func boom() -> float:
	return (5.5-2.4*zoom+(0.55 if slide_time>0 or spill_time>0 else 0.0)+minf(1.1,running_speed*.035)*(1.0-zoom))*(1.55 if big>0 else 1.0)

## Runs every rendered frame. Mouse look is applied at once, movement is
## interpolated between simulation ticks.

func render(dt: float) -> void:
	dt=minf(dt,.05) if dt<1 else dt
	if not alive():
		death_camera(dt)
		return
	var stick := Input.get_vector("look_left","look_right","look_up","look_down") if game.playing() and not game.menu_open and self==game.player else Vector2.ZERO
	if stick!=Vector2.ZERO: look_delta+=stick*stick.length()*dt*1500.0*(.55 if zoom>.4 else 1.0)
	var at := get_global_transform_interpolated().origin if is_inside_tree() and dt<1 else position
	if absf(eye_y-at.y)>1.6 or dt>=1: eye_y=at.y
	eye_y=lerpf(eye_y,at.y,1.0-exp(-dt*(32.0 if is_on_floor() else 60.0)))
	at.y=eye_y
	# Critically damped camera kick, with roll confined to the view axis.
	for i in 2:
		recoil_speed += (-590.0*recoil - 40.0*recoil_speed)*minf(dt,.05)*.5
		recoil += recoil_speed*minf(dt,.05)*.5
	var target_bank := -velocity.dot(basis.x)*0.0016*(1.0-zoom)*(2.6 if slide_time>0 else 1.0)
	bank = lerpf(bank, clampf(target_bank,-0.075,0.075), 1-exp(-9*dt))
	var low := slide_time > 0 or spill_time > 0
	var height := ((1.34 if low else 2.01) - landing*0.21)*(1.7 if big>0 else 1.0)
	cam_height = lerpf(cam_height,height,1-exp(-13*dt))
	var offset_x := 1.32 + minf(stage,2)*0.081 + (0.42 if spill_time>0 else 0.0)
	shoulder = lerpf(shoulder, side*offset_x, 1-exp(-13*dt))
	var gain := look_gain()
	var yaw := rotation.y-look_delta.x*gain
	var tilt := clampf(pitch-look_delta.y*gain*(-1 if game.invert else 1),-1.18,.98)
	var orientation := Basis(Vector3.UP,yaw+recoil.x) * Basis(Vector3.RIGHT,tilt+recoil.y)
	var anchor := at+Vector3.UP*cam_height
	var offset := orientation*Vector3(shoulder,0.32-zoom*0.21,boom())
	var gap := offset.length()
	var back := offset.normalized()
	# Keep the near plane clear of the sides of crates as well as their tops.
	for sample in [Vector3.ZERO,orientation.x*0.145,-orientation.x*0.145,Vector3.DOWN*(0.49 if spill_time>0 else 0.13)]:
		var hit := ray(anchor+sample,anchor+sample+back*(offset.length()+0.22),4)
		if hit:
			gap = minf(gap, maxf(0.13,(anchor+sample).distance_to(hit.position)-0.22))
	cam_distance = minf(gap,lerpf(cam_distance,gap,1.0-exp(-9*dt)))
	var view := view_at(at,yaw,tilt)
	if game.shaking: view.origin+=view.basis*Vector3(sin(clock*103),cos(clock*134),0)*shake
	camera.global_transform=view
	haste = lerpf(haste,smoothstep(6.0,25.0,velocity.length()),1-exp(-8*dt))
	camera.fov = 72.0 - zoom*(43 if slot == Guns.RAIL else 25) + 17.0*haste*(1-zoom)
	var limit := (2.33 if stage >= 2 else 1.73)-zoom*0.45
	rig.fit_camera(self,cam_distance < limit+(0.3 if rig.close_up else 0.0) and emote_time<=0)
