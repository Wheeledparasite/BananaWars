extends Node3D
const Art := preload("res://src/Art.gd")
const Guns := preload("res://Models/Weapons/Arsenal.gd")
const Fighter := preload("res://src/Player/BananaPlayer/BananaPlayer.tscn")
const Hats := preload("res://src/Hats.gd")
const STAGES := ["res://src/maps/Sundae.gd","res://src/maps/Temple.gd","res://src/Pier.gd"]
const STAGE_NAMES := ["SUNDAE SUMMIT","GOLDEN PEEL TEMPLE","PORT PLÁTANO"]
enum Mode { TITLE, PLAY, PAUSE, RESULTS }
const NAMES := ["YOU","BRUISE","CHIP","MUSA","SLIM","NINO","FUDGE","PIP"]
const COLORS := [Color("f0402c"),Color("2394e8"),Color("a64cf0"),Color("18b866"),Color("ff7a1c"),Color("f23f97"),Color("17c4c4"),Color("e8b21a")]
const GOALS := [5,10,15,25]
const LOOKS := ["LOW","MEDIUM","HIGH","ULTRA"]
const COMBOS := ["","","DOUBLE SLIP","TRIPLE PEEL","QUAD SPLIT","BANANARCHY"]
@onready var player = $BananaPlayer
@onready var hud = $Overlay/HUD
@onready var sound = $Sound
@onready var film: ShaderMaterial = $Overlay/Print.material
var pier
var vfx = preload("res://src/Fx.gd").new()
var fighters := []
var mode := Mode.TITLE
var age := 0.0
var winner
var pools := []
var shots := []
var feed := []
var notice := ""
var notice_time := 0.0
var shout := ""
var shout_time := 0.0
var shout_tint := Color("ffd92e")
var grid: AStarGrid2D
var walls := []
var net = preload("res://src/Session.gd").new()
var trails = preload("res://src/Trails.gd").new()
var cargo = preload("res://src/Cargo.gd").new()
var magic = preload("res://src/Magic.gd").new()
var party = preload("res://src/Party.gd").new()
var voice = preload("res://src/Voice.gd").new()
var menu_open := false
var nav_dirty := false
var nav_delay := 0.0
var saves := ConfigFile.new()
var auto_save := true
var built := -1
var victory := 0.0
var rush := 0.0
# Saved options. New names keep old saves from restoring the pixel filter.
var sensitivity := 1.0
var invert := false
var muted := false
var master := 8
var music := 5
var quality := 2
var retro := false
var shaking := true
var fullscreen := false
var bot_count := 5
var skill := 1
var goal_idx := 1
var first_gun := 0
var stage := 0
var rules := 0
var chaos := true
var hat := 0
var chat := true
var internet := true
var options := ["sensitivity","invert","muted","master","music","quality","retro","shaking","fullscreen","bot_count","skill","goal_idx","first_gun","stage","rules","chaos","hat","chat","internet"]

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.use_accumulated_input = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	for child in get_children():
		child.process_mode = Node.PROCESS_MODE_PAUSABLE
	$Overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	saves.load("user://pier.cfg")
	for key in options:
		set(key,saves.get_value("depot",key,get(key)))
	stage=clampi(stage,0,STAGES.size()-1)
	quality=clampi(quality,0,LOOKS.size()-1)
	net.name="Session"
	add_child(net)
	add_child(vfx)
	add_child(trails)
	add_child(cargo)
	add_child(magic)
	add_child(party)
	voice.name="Voice"
	add_child(voice)
	voice.process_mode=Node.PROCESS_MODE_ALWAYS
	net.nickname=saves.get_value("depot","nickname","")
	set_stage(stage)
	apply_options()
	fighters.append(player)
	player.accent = COLORS[0]
	player.rig.set_accent(COLORS[0])
	player.rig.wear(hat)
	player.camera.make_current()
	player.rig.equip(first_gun)
	menu_pose(0.0)
	sound.start_music()

## Swap the whole arena. Everything that reads the map is rebuilt with it.
func set_stage(index: int) -> void:
	stage=posmod(index,STAGES.size())
	if built==stage: return
	built=stage
	if pier:
		remove_child(pier)
		pier.free()
	pier=load(STAGES[stage]).new()
	pier.name="Pier"
	add_child(pier)
	move_child(pier,0)
	pier.process_mode=Node.PROCESS_MODE_PAUSABLE
	pier.set_quality(quality)
	walls.clear()
	for x in range(pier.region.position.x,pier.region.end.x):
		for y in range(pier.region.position.y,pier.region.end.y):
			if not pier.walkable(x*pier.cell,y*pier.cell): walls.append(Vector2i(x,y))
	grid=build_paths()
	trails.clear_marks()
	vfx.reset()
	cargo.build()
	magic.build()
	if mode==Mode.TITLE and fighters.size(): menu_pose(0)

func apply_options() -> void:
	sound.muted = muted
	sound.volume(master,music)
	film.set_shader_parameter("lines",360.0 if retro else 0.0)
	film.set_shader_parameter("grain",retro)
	vfx.density=[.45,.75,1.0,1.25][quality]
	if pier: pier.set_quality(quality)
	var view := get_viewport()
	view.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_4X][quality]
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if quality==0 else Viewport.SCREEN_SPACE_AA_DISABLED
	view.scaling_3d_scale=.8 if quality==0 else 1.0
	view.use_debanding=true
	RenderingServer.directional_shadow_atlas_set_size([2048,2048,4096,4096][quality],true)
	if DisplayServer.get_name() != "headless":
		var window := get_window()
		if (window.mode == Window.MODE_FULLSCREEN) != fullscreen:
			window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED

func save() -> void:
	if auto_save:
		for key in options:
			if net.online and not net.host and key in ["goal_idx","skill","stage","rules","chaos"]: continue
			saves.set_value("depot",key,get(key))
		saves.set_value("depot","nickname",net.nickname)
		saves.save("user://pier.cfg")

func playing() -> bool:
	return mode == Mode.PLAY

func limit() -> int:
	return GOALS[goal_idx]*(4 if rules==party.BUNCH else 1)

func score(f) -> int:
	return f.kills if rules==party.PEEL else int(f.points)

func menu_pose(dt: float) -> void:
	# The chosen fighter stands on the chosen map, framed to the right.
	player.global_position = pier.booth.origin+Vector3.UP*.015
	player.basis = pier.booth.basis*Basis(Vector3.UP,2.34+sin(age*0.55)*0.077)
	player.rig.showcase(dt)

func menu_camera() -> void:
	var cam: Camera3D = player.camera
	var at: Vector3 = pier.booth.origin
	var frame: Basis = pier.booth.basis
	cam.global_position = at+frame*Vector3(-0.14+0.11*sin(age*0.4),1.327+0.047*sin(age*.61),4.43)
	cam.look_at(at+frame*Vector3(-1.846,1.451,0))
	cam.fov = 46.0

func victory_camera(dt: float) -> void:
	victory+=dt
	var f = winner
	var cam: Camera3D = player.camera
	var turn: float = f.rotation.y+PI*.88+sin(victory*.4)*.5
	var at: Vector3 = f.position+Vector3.UP*1.35
	var goal: Vector3 = at+Vector3(sin(turn+PI),.22,cos(turn+PI))*(5.2-.6*smoothstep(0,3,victory))
	var hit: Dictionary = f.ray(at,goal,4)
	if hit: goal = hit.position+hit.normal*.3
	# The scoreboard takes the left half, so the winner dances on the right.
	var aside: Vector3 = (at-goal).cross(Vector3.UP).normalized()*1.7
	cam.global_position=cam.global_position.lerp(goal-aside,1.0-exp(-dt*5.0)) if victory<1.2 else goal-aside
	cam.look_at(at-aside*smoothstep(0,.8,victory))
	cam.fov=lerpf(cam.fov,50.0,1.0-exp(-dt*5.0))

func sync_names() -> void:
	for f in fighters:
		var tag:String=net.name_at(f.seat)
		var human:bool = tag!="" or f.seat==0
		f.callsign=tag if tag!="" else NAMES[f.seat]
		if human:
			f.brain=null
		elif f.brain==null:
			f.brain=f.Brain.new()
			f.brain.reset()
		f.rig.wear(net.hat_at(f.seat) if net.online and tag!="" else (hat if f.seat==0 else 1+(f.seat*5)%(Hats.NAMES.size()-1)))
		f.visible=mode!=Mode.TITLE or f.seat==0

func return_to_room() -> void:
	if net.host:
		net.broadcast("room",[])
	mode=Mode.TITLE
	menu_open=false
	hud.room()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	player=fighters[0]
	hud.player=player
	player.camera.make_current()
	player.rig.reset(first_gun)
	for f in fighters:
		f.visible=f==player
		f.collision_layer=0
		f.down_target.collision_layer=0
	clear_round()
	menu_pose(0.0)
	sound.start_music()

func clear_round() -> void:
	winner=null
	victory=0
	age=0
	feed.clear()
	notice_time=0
	shout_time=0
	for shot in shots: shot.node.queue_free()
	shots.clear()
	trails.clear_marks()
	vfx.reset()
	pier.flood(0)
	pier.reset_cover()
	cargo.reset()
	magic.reset()
	party.reset()

func begin() -> void:
	if mode!=Mode.TITLE and not (net.online and mode==Mode.RESULTS):
		return
	mode=Mode.PLAY
	menu_open=false
	hud.home()
	clear_round()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	var count:int=net.MAX_SEATS if net.online else bot_count+1
	for i in range(fighters.size(),count):
		var bot := Fighter.instantiate()
		bot.name = "Fighter%d" % i
		bot.seat = i
		bot.accent = COLORS[i]
		bot.get_node("Camera").current = false
		add_child(bot)
		bot.get_node("Banana").set_accent(COLORS[i])
		fighters.append(bot)
	sync_names()
	player=fighters[net.seat]
	hud.player=player
	player.camera.make_current()
	for fighter in fighters:
		var n:int=fighter.seat
		fighter.kills=0
		fighter.points=0
		fighter.deaths=0
		fighter.falls=0
		fighter.slips=0
		fighter.streak=0
		fighter.side=1.0
		var weapon:int=net.weapon_at(n) if net.online else (first_gun if n==0 else -1)
		fighter.spawn(pier.spawns[n%pier.spawns.size()],weapon if weapon>=0 else [0,0,1,3,2,5,6,9][n])
	party.begin()
	announce(pier.label,party.brief(),Color("ffd92e"),3.4)
	if not sound.track.playing:
		sound.start_music()
	sound.play("rack")

func pause_game() -> void:
	if mode not in [Mode.PLAY,Mode.PAUSE]:
		return
	if net.online:
		menu_open=not menu_open
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if menu_open else Input.MOUSE_MODE_CAPTURED
		player.clear_input()
		hud.home()
		return
	var freeze := playing()
	mode = Mode.PAUSE if freeze else Mode.PLAY
	get_tree().paused = freeze
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if freeze else Input.MOUSE_MODE_CAPTURED
	player.clear_input()
	hud.home()

func reset(menu: bool) -> void:
	save()
	get_tree().paused = false
	var tree := get_tree()
	var write: bool = auto_save
	var keep := {}
	for key in options: keep[key]=get(key)
	tree.scene_changed.connect(func():
		var fresh=tree.current_scene
		fresh.auto_save = write
		for key in keep: fresh.set(key,keep[key])
		fresh.set_stage(fresh.stage)
		fresh.apply_options()
		if not menu:
			fresh.begin()
	,CONNECT_ONE_SHOT)
	tree.reload_current_scene()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and playing() and not menu_open:
		pause_game()

func _input(event: InputEvent) -> void:
	if not is_node_ready():return
	if hud.edit!="":
		hud.edit_text(event)
		return
	if event.is_action_pressed("pause"):
		if hud.page==hud.Page.ROOM or net.waiting:
			net.close()
		elif hud.page != 0:
			hud.home()
		elif mode==Mode.RESULTS and net.online:
			if net.host: return_to_room()
			else: net.close()
		elif mode == Mode.RESULTS:
			reset(true)
		else:
			pause_game()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F11:
				fullscreen = not fullscreen
				apply_options()
				save()
				return
			KEY_M:
				muted = not muted
				apply_options()
				save()
				return
	if playing() and not menu_open:
		if player.alive():
			player.handle(event)
	else:
		hud.handle(event)

func _process(dt: float) -> void:
	match mode:
		Mode.TITLE: menu_camera()
		Mode.RESULTS: victory_camera(dt)
		Mode.PLAY: player.render(dt)
	var speed: float = player.velocity.length() if mode==Mode.PLAY and player.alive() else 0.0
	rush=lerpf(rush,smoothstep(12.5,23.0,speed)*(1.0-player.zoom),1.0-exp(-dt*6.0))
	film.set_shader_parameter("rush",rush)
	film.set_shader_parameter("grey",move_toward(film.get_shader_parameter("grey") if film.get_shader_parameter("grey")!=null else 0.0,.8 if mode==Mode.PLAY and not player.alive() else 0.0,dt*2.0))
	film.set_shader_parameter("flash",maxf(0,party.flash))
	film.set_shader_parameter("flash_tint",party.flash_tint)

func _physics_process(dt: float) -> void:
	if mode == Mode.PAUSE:
		return
	if mode == Mode.RESULTS:
		age += dt
		pier.advance(age)
		winner.rig.celebrate(dt,winner.dance)
		if fmod(age,.55)<dt: vfx.confetti(winner.position+Vector3(randf_range(-2,2),.4,randf_range(-2,2)),34)
		return
	age += dt
	pier.advance(age)
	if mode == Mode.TITLE:
		menu_pose(dt)
		return
	notice_time -= dt
	shout_time -= dt
	for entry in feed:
		entry.life -= dt
	if feed.size() and feed[0].life < 0:
		feed.pop_front()
	var my_input:Dictionary=player.local_command() if not menu_open and player.alive() else {"move":Vector2.ZERO,"yaw":player.rotation.y,"pitch":player.pitch}
	if net.online and not net.host:
		net.submit(my_input)
		for fighter in fighters:
			fighter.replica_tick(dt,my_input)
		trails.tick(dt,false)
		cargo.render(dt)
		magic.render(dt)
		party.render(dt)
		return
	if nav_dirty:
		nav_delay-=dt
		if nav_delay<=0:
			grid=build_paths()
			nav_dirty=false
			nav_delay=.22
	var commands := []
	for fighter in fighters:
		if fighter==player:
			commands.append(my_input)
		elif fighter.brain!=null:
			commands.append(fighter.brain.decide(fighter,dt))
		else:
			commands.append(net.remote_command(fighter))
	for fighter in fighters:
		fighter.tick(dt,commands[fighter.seat])
		if not playing():
			return
	tick_shots(dt)
	if playing():
		tick_pools(dt)
		tick_rules(dt)
	if playing():
		net.publish()

## Spells, party rules and full-speed collisions between fighters.
func tick_rules(dt: float) -> void:
	magic.tick(dt)
	if not playing(): return
	party.tick(dt)
	if not playing(): return
	for f in fighters:
		if f.alive(): f.bowl(fighters)
		if not playing(): return

func event(text: String) -> void:
	notice = text
	notice_time = 1.7

## Big centre-screen callout. The second line goes to the notice slot.
func announce(text: String, more := "", tint := Color("ffd92e"), time := 1.9) -> void:
	shout=text
	shout_time=time
	shout_tint=tint
	if more!="":
		notice=more
		notice_time=time

func knockout(attacker, victim, how := "") -> void:
	cargo.disarm(victim)
	magic.lose(victim)
	victim.deaths += 1
	victim.streak = 0
	if attacker==null or attacker==victim:
		victim.falls += 1
		feed.append({"a":null,"v":victim,"life":4.6,"how":how})
		if victim==player: sound.play("lose",1.18)
		net.broadcast("out",[-1,victim.seat,how,0])
	else:
		attacker.kills += 1
		attacker.streak += 1
		attacker.combo = attacker.combo+1 if attacker.combo_time>0 else 1
		attacker.combo_time = 4.6
		attacker.killmarker = 0.24
		feed.append({"a":attacker,"v":victim,"life":4.6,"how":how})
		attacker.sound("pop")
		if attacker.alive() and attacker.stage>0:
			attacker.stage-=1
			attacker.rig.heal(attacker.stage)
			net.broadcast("heal",[attacker.seat,attacker.stage])
		credit(attacker,victim,how,attacker.combo)
		net.broadcast("out",[attacker.seat,victim.seat,how,attacker.combo])
	if feed.size() > 5:
		feed.pop_front()
	party.fallen(attacker,victim)
	if rules==party.PEEL and attacker!=null and attacker!=victim and attacker.kills >= limit():
		conclude(attacker)

func credit(attacker, victim, how: String, combo: int) -> void:
	vfx.confetti(victim.center(),26)
	if victim==player:
		sound.play("lose",1.18)
	if attacker!=player: return
	event((how if how!="" else "PEELED")+"  "+victim.callsign)
	if combo>=2:
		announce(COMBOS[mini(combo,COMBOS.size()-1)],"",Color("ff7ac8") if combo>2 else Color("ffd92e"))
		sound.play("fanfare",.9+.12*combo)

func conclude(best) -> void:
	if not playing(): return
	if net.host:
		var states:=[]
		for f in fighters: states.append(f.pack_state())
		net.broadcast("over",[best.seat,states])
	finish_match(best)

func finish_match(attacker) -> void:
	winner = attacker
	mode = Mode.RESULTS
	menu_open=false
	victory=0
	for f in fighters:
		if not f.alive():
			f.rig.reset(f.slot)
			f.stage=0
		f.shadow.hide()
	winner.rig.reset(winner.slot)
	winner.global_position.y=maxf(winner.position.y,pier.kill_y+3)
	magic.reset()
	sound.stop_music()
	sound.play("clear" if winner==player else "lose")
	hud.home()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func redeploy(fighter) -> void:
	var best := -INF
	var spot: Vector3 = pier.spawns[0]
	for point in pier.spawns:
		var safety := 60.0
		for other in fighters:
			if fighter == other or not other.alive():
				continue
			var bonus := 0.0 if not player.ray(point+Vector3.UP,other.center(),4) else 4.0
			safety = minf(safety,point.distance_to(other.position)+bonus)
		for pool in pools:
			if point.distance_to(pool.node.position) < 2.2:
				safety -= 12
		safety = minf(safety,24.0)-maxf(0.0,safety-34.0)*.64+randf()*4.0
		if safety > best:
			spot = point
			best = safety
	var weapon:int=net.weapon_at(fighter.seat) if net.online else (first_gun if fighter==player else -1)
	fighter.spawn(spot,weapon if weapon>=0 else [0,1,2,3,5,6,7,8,9].pick_random())
	fighter.sound("rack")

func standings() -> Array:
	var table := fighters.duplicate()
	table.sort_custom(func(a,b):
		if score(a)!=score(b): return score(a)>score(b)
		return a.deaths < b.deaths if a.deaths!=b.deaths else a.seat<b.seat)
	return table

func build_paths() -> AStarGrid2D:
	var paths := AStarGrid2D.new()
	paths.region = pier.region
	paths.cell_size = Vector2.ONE*pier.cell
	paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	paths.update()
	for rect in pier.cover:
		var bounds:Rect2=rect.grow(.59)
		var area:=Rect2i(Vector2i((bounds.position/pier.cell).ceil()),Vector2i.ZERO).expand(Vector2i((bounds.end/pier.cell).floor()))
		area.size+=Vector2i.ONE
		paths.fill_solid_region(area.intersection(paths.region))
	for id in walls: paths.set_point_solid(id)
	return paths

func nearest(paths: AStarGrid2D, point: Vector2) -> Vector2i:
	var cell := Vector2i((point/pier.cell).round()).clamp(paths.region.position,paths.region.end-Vector2i.ONE)
	if not paths.is_point_solid(cell):
		return cell
	for r in range(1,9):
		for offset in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
			var probe: Vector2i = cell + offset*r
			if paths.is_in_boundsv(probe) and not paths.is_point_solid(probe):
				return probe
	return cell

func next_corner(a: Vector3, b: Vector3) -> Vector3:
	var path := grid.get_point_path(nearest(grid,Vector2(a.x,a.z)),nearest(grid,Vector2(b.x,b.z)),true)
	if path.size() < 3:
		return b
	var waypoint := path[mini(path.size()-1,ceili(3.0/pier.cell))]
	return Vector3(waypoint.x,maxf(pier.ground(waypoint.x,waypoint.y),a.y-3.0),waypoint.y)

func projectile(owner_fighter, start: Vector3, speed: Vector3) -> void:
	cargo.launch(owner_fighter,start,speed,"rocket")

func tick_shots(dt: float) -> void:
	cargo.tick(dt)

func slick(source, pos: Vector3, life := 5.3) -> void:
	var prev:Vector3=trails.add_mark(source,pos,life)
	net.broadcast("slick",[source.seat,pos,age+life,prev])

func tick_pools(dt: float) -> void:
	trails.tick(dt,true)

func burst(pos: Vector3, color: Color, count: int) -> void:
	vfx.burst(pos,color,count)

func tracer(a: Vector3, b: Vector3, color: Color, width: float) -> void:
	vfx.tracer(a,b,color,width)

func dust(at: Vector3, direction: Vector3, count: int) -> void:
	vfx.dust(at,direction,count)

func impact(pos: Vector3, normal: Vector3) -> void:
	vfx.impact(pos,normal)

func muzzle_flash(at: Vector3, dir: Vector3, slot: int) -> void:
	vfx.muzzle(at,dir,Color("ffba62") if slot<2 else Guns.COLORS[slot],[.3,.55,.6,.42,0,.2,.42,.44,.55,.3][slot])

func casing(at: Vector3, basis_world: Basis, inherited: Vector3, slot: int) -> void:
	vfx.casing(at,basis_world,inherited,Art.GOLD if slot in [0,5,9] else Art.RED)
