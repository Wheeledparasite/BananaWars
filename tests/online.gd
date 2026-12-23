## Launch two headless instances with -- host PORT and -- client PORT.
extends "res://tests/MatchSpec.gd"
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2:
		printerr("Use -- host PORT or -- client PORT")
		quit(2)
		return
	var port:=int(args[1])
	var hosting:=args[0]=="host"
	seed(42)
	g=load("res://scenes/Main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.auto_save=false
	g.goal_idx=0
	g.first_gun=0
	g.rules=0
	g.chaos=false
	g.hat=3 if not hosting else 5
	g.set_stage(2 if hosting else 0)
	g.net.nickname="HOST" if hosting else "GUEST"
	if hosting: check(g.net.host_game(port),"start ENet server")
	else: check(g.net.join_game("127.0.0.1:"+str(port)),"connect to host")
	var start:=Time.get_ticks_msec()
	while g.net.members.size()<2 and Time.get_ticks_msec()-start<9000:
		await physics_frame
	check(g.net.members.size()==2 and g.net.name_at(1)=="GUEST","roster received")
	if failed:
		await finish()
		return
	if hosting:
		g.net.launch()
		for f in g.fighters.slice(2):
			f.spawn_lock=50
			f.brain.trigger=50
		g.fighters[1].spawn(Vector3(0,0,8),0)
		g.player.spawn(Vector3(-6,0,7),0)
	else:
		while not g.playing() and Time.get_ticks_msec()-start<11500:
			await physics_frame
	check(g.playing() and g.fighters.size()==8,"eight seats start")
	if failed:
		await finish()
		return
	check(g.fighters[0].brain==null and g.fighters[1].brain==null and g.fighters[2].brain!=null,"six bots fill the vacant seats")
	check(g.stage==2 and g.pier.label=="PORT PLÁTANO" and g.fighters[1].rig.hat_id==3 and g.fighters[0].rig.hat_id==5,"map and hats agree")
	check(g.player.seat==(0 if hosting else 1) and g.player.camera.current,"local seat owns camera")
	var guest=g.fighters[1]
	var motion_seen:=false
	var fired:=false
	var fell:=false
	var spills:=false
	var wound:=false
	var blast:=false
	var loose:=false
	var flying:=false
	var marked:=false
	var tilted:=false
	var landing:=false
	var acted:=false
	var timer:=Time.get_ticks_msec()
	while Time.get_ticks_msec()-timer<4400 and g.playing():
		await physics_frame
		if not hosting and g.net.snapshots>=2 and not acted:
			guest.pending.weapon=5
			Input.action_press("move_right")
			Input.action_press("shoot")
			acted=true
		if guest.position.x>.54: motion_seen=true
		if guest.slot==5 and guest.ammo[5]<guest.Guns.CAPACITY[5]:
			fired=true
		if hosting and not marked and fired and motion_seen:
			marked=true
			guest.spawn_lock=0
			guest.take_hit(g.player,1,Vector3.RIGHT,false)
			g.pier.damage(0,40)
			g.cargo.smash(g.cargo.props[1],g.player)
			g.cargo.launch(g.player,Vector3(-22,3,6),Vector3(0,2,1),"grenade")
		if guest.stage>0:
			if not hosting:
				Input.action_release("move_right")
				Input.action_release("shoot")
			if guest.spill_time>.1:
				fell=true
				tilted=tilted or absf(guest.rig.body.global_basis.y.y)<.6
			if fell and guest.spill_time<=0: landing=true
			wound=wound or guest.rig.wounds.size()==1
		for pool in g.pools:
			if pool.owner==guest:
				spills=true
		blast=blast or g.pier.pieces[0].hp<=0
		loose=loose or g.cargo.props[1].gone
		flying=flying or (g.shots.size()>0 if hosting else g.cargo.mirrors.size()>0)
		if landing and ((not hosting and g.net.snapshots>52) or (hosting and g.net.members.size()==1)):
			break
	check(motion_seen and fired,"client movement and weapon input reach host")
	check(fell and tilted and landing,"tumble, tilt and recovery")
	check(spills and wound,"wound and correctly attributed juice")
	check(blast and loose,"matching map and cargo damage")
	check(flying,"grenade in flight")
	if hosting:
		check(g.net.members.size()==1 and guest.brain!=null,"bot backfills a disconnected guest")
	else:
		check(g.net.snapshots>50,"sustained pose updates")
	print("Guest state ",guest.position," ammo ",guest.ammo[5]," snapshots ",g.net.snapshots)
	g.multiplayer.multiplayer_peer.close()
	await finish()
