## Shared harness. The real physics server and hit tests run at 90 Hz.
extends SceneTree
const DT := 1.0/90
const STILL := {"move": Vector2.ZERO, "yaw":0.0, "pitch":-0.098}
const BOT := {"move": Vector2.ZERO, "yaw":PI, "pitch":0.0}
var g
var p
var b
var failed := 0
var stage := 2

func check(ok:bool,label:String) -> void:
	if ok:
		print("PASS  ",label)
	else:
		failed += 1
		printerr("FAIL  ",label)

func create_match() -> void:
	seed(901)
	g=load("res://scenes/Main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.auto_save=false
	g.set_physics_process(false)
	g.bot_count=1
	g.first_gun=0
	g.skill=1
	g.goal_idx=0
	g.rules=0
	g.chaos=false
	# Positions in these tests refer to the port.
	g.set_stage(stage)
	g.begin()
	p=g.player
	b=g.fighters[1]
	await physics_frame

func reset_pair(weapon:=0) -> void:
	for item in g.pools+g.shots:
		item.node.queue_free()
	g.pools.clear()
	g.shots.clear()
	for f in [p,b]:
		f.spell=-1
		f.spell_roll=0
	p.spawn(Vector3(0,0,8),weapon)
	b.spawn(Vector3(1.324,0,1.94),0)
	p.spawn_lock=0
	b.spawn_lock=0
	await advance(21)

func advance(n:int, cmd:=STILL, rival:=BOT) -> void:
	for i in n:
		await physics_frame
		p.tick(DT,cmd)
		b.tick(DT,rival)
		g.tick_shots(DT)
		g.tick_pools(DT)

func finish() -> void:
	if current_scene:
		current_scene.free()
	for i in 5:
		await process_frame
	print("Failures ",failed)
	quit(int(failed>0))
