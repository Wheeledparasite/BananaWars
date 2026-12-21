extends Node3D
const Art := preload("res://src/Art.gd")
const Guns := preload("res://Models/Weapons/Arsenal.gd")
const Fighter := preload("res://src/Player/BananaPlayer/BananaPlayer.tscn")
enum Mode { TITLE, PLAY, PAUSE, RESULTS }
const NAMES := ["YOU","BRUISE","CHIP","MUSA","SLIM","NINO"]
const COLORS := [Color("d52d1b"),Color("2084c8"),Color("9c4ad6"),Color("169359"),Color("f26b13"),Color("dc377d")]
const GOALS := [5,10,15,25]
const SIZES := [270,360,540,0]
const SPAWNS := [Vector3(0,0,14.6),Vector3(-14.8,0,-11.4),Vector3(14.6,0,-12.6),
	Vector3(-17.4,0,6.7),Vector3(16.8,0,7.9),Vector3(0,0,-15.3),
	Vector3(-10.3,0,14.5),Vector3(10.3,0,14.5),Vector3(18.0,0,-2.6),Vector3(-18,0,-3.7),
	Vector3(-29,0,16),Vector3(28,0,-14),Vector3(-8,0,-26),Vector3(9,0,26),
	Vector3(34,0,23),Vector3(-34,0,-23),Vector3(-28,0,0),Vector3(29,0,0)]
@onready var player = $BananaPlayer
@onready var pier = $Pier
@onready var fx = $Effects
@onready var hud = $Overlay/HUD
@onready var sound = $Sound
@onready var film: ShaderMaterial = $Overlay/Print.material
var fighters := []
var mode := Mode.TITLE
var age := 0.0
var winner
var pools := []
var shots := []
var feed := []
var notice := ""
var notice_time := 0.0
var grid: AStarGrid2D
var net = preload("res://src/Session.gd").new()
var trails = preload("res://src/Trails.gd").new()
var cargo = preload("res://src/Cargo.gd").new()
var menu_open := false
var nav_dirty := false
var nav_delay := 0.0
var saves := ConfigFile.new()
var auto_save := true
var sensitivity := 1.0
var invert := false
var muted := false
var master := 8
var music := 5
var resolution := 1
var grain := true
var fullscreen := false
var bot_count := 3
var skill := 1
var goal_idx := 1
var first_gun := 0
var options := ["sensitivity","invert","muted","master","music","resolution","grain","fullscreen","bot_count","skill","goal_idx","first_gun"]

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.use_accumulated_input = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	for child in get_children():
		child.process_mode = Node.PROCESS_MODE_PAUSABLE
	$Overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	net.name="Session"
	add_child(net)
	add_child(trails)
	add_child(cargo)
	saves.load("user://pier.cfg")
	for key in options:
		set(key,saves.get_value("depot",key,get(key)))
	net.nickname=saves.get_value("depot","nickname","")
	apply_options()
	grid = build_paths()
	fighters.append(player)
	player.accent = COLORS[0]
	player.camera.make_current()
	player.rig.equip(first_gun)
	menu_pose(0.0)
	sound.start_music()

func apply_options() -> void:
	sound.muted = muted
	sound.volume(master,music)
	film.set_shader_parameter("lines",float(SIZES[resolution]))
	film.set_shader_parameter("grain",grain)
	if DisplayServer.get_name() != "headless":
		var window := get_window()
		if (window.mode == Window.MODE_FULLSCREEN) != fullscreen:
			window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED

func save() -> void:
	if auto_save:
		for key in options:
			if net.online and not net.host and key in ["goal_idx","skill"]: continue
			saves.set_value("depot",key,get(key))
		saves.set_value("depot","nickname",net.nickname)
		saves.save("user://pier.cfg")

func playing() -> bool:
	return mode == Mode.PLAY

func menu_pose(dt: float) -> void:
	# Warm sidelight against the loading gantry, gun across the frame.
	player.position = Vector3(0,0.015,11.7)
	player.basis = Basis(Vector3.UP,2.34+sin(age*0.55)*0.077)
	player.rig.showcase(dt)
	var cam: Camera3D = player.camera
	cam.global_position = player.position+Vector3(-0.14+0.11*sin(age*0.4),1.227+0.047*sin(age*.61),4.43)
	cam.look_at(player.position+Vector3(-1.846,1.351,0))
	cam.fov = 43.0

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
	age=0
	feed.clear()
	notice_time=0
	shots.clear()
	pools.clear()
	for node in fx.get_children():
		node.queue_free()
	trails.clear_marks()
	pier.reset_cover()
	cargo.reset()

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
		fighter.deaths=0
		fighter.slips=0
		fighter.streak=0
		fighter.side=1.0
		var weapon:int=net.weapon_at(n) if net.online else (first_gun if n==0 else -1)
		fighter.spawn(SPAWNS[n],weapon if weapon>=0 else [0,0,1,3,2,5][n])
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
	tree.scene_changed.connect(func():
		tree.current_scene.auto_save = write
		if not menu:
			tree.current_scene.begin()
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
			KEY_ESCAPE:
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
	if playing() and not menu_open:
		if player.alive():
			player.handle(event)
	else:
		hud.handle(event)

func _physics_process(dt: float) -> void:
	if mode == Mode.PAUSE or mode == Mode.RESULTS:
		return
	age += dt
	if mode == Mode.TITLE:
		menu_pose(dt)
		return
	pier.advance(age)
	notice_time -= dt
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
		net.publish()

func event(text: String) -> void:
	notice = text
	notice_time = 1.42

func knockout(attacker, victim) -> void:
	cargo.disarm(victim)
	attacker.kills += 1
	attacker.streak += 1
	attacker.killmarker = 0.24
	victim.deaths += 1
	victim.streak = 0
	feed.append({"a":attacker,"v":victim,"life":4.6})
	if feed.size() > 4:
		feed.pop_front()
	attacker.sound("pop")
	if attacker == player:
		event("PEELED  "+victim.callsign)
	if victim == player:
		sound.play("lose",1.18)
	net.broadcast("out",[attacker.seat,victim.seat])
	if attacker.kills >= GOALS[goal_idx]:
		if net.host:
			var states:=[]
			for f in fighters: states.append(f.pack_state())
			net.broadcast("over",[attacker.seat,states])
		finish_match(attacker)

func finish_match(attacker) -> void:
	winner = attacker
	mode = Mode.RESULTS
	menu_open=false
	sound.stop_music()
	sound.play("clear" if winner==player else "lose")
	hud.home()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func redeploy(fighter) -> void:
	var best := -1.0
	var spot: Vector3 = SPAWNS[0]
	for point in SPAWNS:
		var safety := 60.0
		for other in fighters:
			if fighter == other or not other.alive():
				continue
			var bonus := 0.0 if not player.ray(point+Vector3.UP,other.center(),4) else 4.0
			safety = minf(safety,point.distance_to(other.position)+bonus)
		for pool in pools:
			if point.distance_to(pool.node.position) < 2.2:
				safety -= 12
		safety = minf(safety,24.0)-maxf(0.0,safety-31.0)*.64+randf()*4.0
		if safety > best:
			spot = point
			best = safety
	var weapon:int=net.weapon_at(fighter.seat) if net.online else (first_gun if fighter==player else -1)
	fighter.spawn(spot,weapon if weapon>=0 else [0,1,2,3,5,6,7,8,9].pick_random())
	fighter.sound("rack")

func standings() -> Array:
	var table := fighters.duplicate()
	table.sort_custom(func(a,b):return a.kills > b.kills if a.kills != b.kills else a.deaths < b.deaths)
	return table

func build_paths() -> AStarGrid2D:
	var paths := AStarGrid2D.new()
	paths.region = Rect2i(-101,-81,203,163)
	paths.cell_size = Vector2(.5,.5)
	paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	paths.update()
	for rect in pier.cover:
		var bounds:Rect2=rect.grow(.59)
		var area:=Rect2i(Vector2i((bounds.position*2).floor()),Vector2i((bounds.size*2).ceil())+Vector2i.ONE)
		paths.fill_solid_region(area.intersection(paths.region))
	return paths

func nearest(paths: AStarGrid2D, point: Vector2) -> Vector2i:
	var cell := Vector2i((point*2).round()).clamp(Vector2i(-101,-81),Vector2i(101,81))
	if not paths.is_point_solid(cell):
		return cell
	for r in range(1,9):
		for offset in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var probe: Vector2i = cell + offset*r
			if paths.is_in_boundsv(probe) and not paths.is_point_solid(probe):
				return probe
	return cell

func next_corner(a: Vector3, b: Vector3) -> Vector3:
	var path := grid.get_point_path(nearest(grid,Vector2(a.x,a.z)),nearest(grid,Vector2(b.x,b.z)))
	if path.size() < 3:
		return Vector3(b.x,0,b.z)
	var waypoint := path[2]
	return Vector3(waypoint.x,0,waypoint.y)

func projectile(owner_fighter, start: Vector3, speed: Vector3) -> void:
	cargo.launch(owner_fighter,start,speed,"rocket")

func tick_shots(dt: float) -> void:
	cargo.tick(dt)

func slick(source, pos: Vector3) -> void:
	var prev:Vector3=trails.add_mark(source,pos,5.3)
	net.broadcast("slick",[source.seat,pos,age+5.3,prev])

func tick_pools(dt: float) -> void:
	trails.tick(dt,true)

func burst(pos: Vector3, color: Color, count: int) -> void:
	for i in count:
		var piece := Art.box(fx,pos,Vector3.ONE*randf_range(0.05,0.21),color,true)
		var end := pos+Vector3(randf_range(-1,1),randf_range(0.06,1.31),randf_range(-1,1))
		var tween := piece.create_tween().set_parallel()
		tween.tween_property(piece,"position",end,0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece,"rotation",end*0.43,0.36)
		tween.tween_property(piece,"scale",Vector3.ONE*0.001,0.31).set_delay(0.055)
		tween.chain().tween_callback(piece.queue_free)

func tracer(a: Vector3, b: Vector3, color: Color, width: float) -> void:
	if a.distance_to(b) < 0.01:
		return
	var line := Art.beam(fx,a,b,width,color,true)
	line.reset_physics_interpolation()
	var tween := line.create_tween()
	tween.tween_property(line,"scale",Vector3(0.001,a.distance_to(b),0.001),0.075)
	tween.tween_callback(line.queue_free)

func pulse(pos: Vector3, color: Color, radius: float) -> void:
	var ring := Art.ring(fx,pos,1,0.12,color)
	ring.scale = Vector3.ONE*0.32
	var tween := ring.create_tween()
	tween.tween_property(ring,"scale",Vector3.ONE*radius,0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(ring.queue_free)

func flash(pos: Vector3, color: Color, size: float) -> void:
	var node := Art.oval(fx,pos,Vector3.ONE*size,color,true)
	var tween := node.create_tween()
	tween.tween_property(node,"scale",Vector3.ONE*0.001,0.126)
	tween.tween_callback(node.queue_free)

func dust(at: Vector3, direction: Vector3, count: int) -> void:
	for i in count:
		var pos := at + Vector3(randf_range(-0.33,0.33),0.08,randf_range(-0.32,0.32))
		var puff := Art.feather(fx,pos,Vector2(0.34,0.26),Color("ffdabcc2"),false)
		puff.reset_physics_interpolation()
		var end := pos - direction*randf_range(0.36,1.16) + Vector3.UP*randf_range(0.07,0.33)
		var tween := puff.create_tween().set_parallel()
		tween.tween_property(puff,"position",end,0.33).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(puff,"scale",Vector3(1.135,0.798,1),0.31)
		tween.tween_property(puff,"modulate:a",0.0,0.33)
		tween.chain().tween_callback(puff.queue_free)

func impact(pos: Vector3, normal: Vector3) -> void:
	var start := pos+normal*0.023
	for i in 5:
		var dir := normal + Vector3(randf_range(-0.86,0.86),randf_range(-0.71,0.98),randf_range(-0.86,0.86))
		var spark := Art.beam(fx,start,start+dir*0.197,0.024,Art.GOLD if i%2 else Art.CREAM,true)
		spark.reset_physics_interpolation()
		var tween := spark.create_tween().set_parallel()
		tween.tween_property(spark,"position",pos+dir*0.733,0.141)
		tween.tween_property(spark,"scale",Vector3.ONE*0.002,0.146)
		tween.chain().tween_callback(spark.queue_free)
	dust(pos,-normal,2)

func muzzle_flash(at: Vector3, dir: Vector3, slot: int) -> void:
	var size: float = [0.22,0.42,0.48,0.33,0,.14,.32,.35,.44,.23][slot]
	var group := Art.group(fx,at)
	var light := OmniLight3D.new()
	light.light_color = Color("ffba62") if slot < 2 else Guns.COLORS[slot]
	light.omni_range = 3.2
	light.light_energy = 2.1 if slot == 0 else 3.3
	group.add_child(light)
	var c: Color = Guns.COLORS[slot]
	Art.oval(group,dir*size*0.4,Vector3.ONE*size*1.37,c,true)
	Art.oval(group,dir*size*0.26,Vector3.ONE*size,Art.CREAM,true)
	for i in 5:
		var angle := TAU*i/5.0 + randf_range(-0.24,0.24)
		var side := dir.cross(Vector3.UP).normalized().rotated(dir,angle)
		Art.beam(group,Vector3.ZERO,(dir*2.15+side*0.47)*size,size*0.143,Art.CREAM,true)
	group.reset_physics_interpolation()
	var tween := group.create_tween()
	tween.tween_property(group,"scale",Vector3.ONE*0.002,0.071)
	tween.parallel().tween_property(light,"light_energy",0.0,0.071)
	tween.tween_callback(group.queue_free)

func casing(at: Vector3, basis_world: Basis, inherited: Vector3, slot: int) -> void:
	var start := at + basis_world*Vector3(0.122,0.124,-0.068)
	var shell := Art.disc(fx,start,0.063,0.157,Art.GOLD if slot==0 else Art.RED)
	Art.disc(shell,Vector3(0,0.41,0),1.08,0.22,Art.GOLD)
	shell.reset_physics_interpolation()
	var velocity := basis_world*Vector3(randf_range(2,3.25),randf_range(1.9,3.2),0.54) + inherited*0.33
	var tween := shell.create_tween()
	tween.tween_method(shell_flight.bind(shell,start,velocity),0.0,0.68,0.68)
	tween.tween_callback(shell.queue_free)

func shell_flight(t: float, shell: Node3D, start: Vector3, speed: Vector3) -> void:
	shell.position = start+speed*t+Vector3.DOWN*12*t*t
	if shell.position.y < 0.06:
		shell.position.y = 0.06 + minf(0.21,absf(shell.position.y)*0.13)
	shell.rotation = Vector3(22,-12,17)*t
