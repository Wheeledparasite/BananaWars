## Live join, final score, lobby and second round over the same connection.
extends "res://tests/MatchSpec.gd"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2:
		quit(2)
		return
	var host:=args[0]=="host"
	var port:=int(args[1])
	g=load("res://scenes/Main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.auto_save=false
	g.goal_idx=0
	g.rules=0
	g.chaos=false
	g.set_stage(2)
	var start:=Time.get_ticks_msec()
	if host:
		g.net.host_game(port)
		g.net.launch()
		for f in g.fighters.slice(1):
			f.brain.trigger=60
			f.spawn_lock=45
		g.pier.damage(4,99)
		g.cargo.smash(g.cargo.props[1],g.player)
		g.slick(g.player,g.player.position)
		g.player.spawn_lock=0
		g.player.take_hit(g.fighters[2],1,Vector3.RIGHT,false)
	else:
		g.net.join_game("127.0.0.1:"+str(port))
	while (g.net.members.size()!=2 or not g.playing()) and Time.get_ticks_msec()-start<9500:
		await physics_frame
	check(g.net.members.size()==2 and g.playing(),"join a live game")
	if failed:
		await finish()
		return
	for i in 26:await physics_frame
	check(g.pier.pieces[4].hp<=0 and g.cargo.props[1].gone,"late join receives existing destruction")
	check(g.fighters[0].rig.wounds.size()==1 and not g.pools.is_empty(),"late join receives wounds and live juice")
	if host:
		for i in 70: await physics_frame
		g.player.kills=4
		g.fighters[3].spawn_lock=0
		g.fighters[3].take_hit(g.player,5,Vector3.LEFT,false)
	while g.mode!=g.Mode.RESULTS and Time.get_ticks_msec()-start<10000:await physics_frame
	check(g.mode==g.Mode.RESULTS and g.winner==g.fighters[0] and g.fighters[0].kills==5,"winner and score agree")
	if host:
		for i in 40:await physics_frame
		g.return_to_room()
	while g.mode!=g.Mode.TITLE and Time.get_ticks_msec()-start<12000:await physics_frame
	check(g.mode==g.Mode.TITLE and g.net.members.size()==2 and g.hud.page==g.hud.Page.ROOM,"room persists after round")
	if host:
		for i in 54:await physics_frame
		g.net.launch()
	while not g.playing() and Time.get_ticks_msec()-start<13000: await physics_frame
	for i in 12:await physics_frame
	check(g.pier.pieces[4].hp>0 and not g.cargo.props[1].gone and g.fighters[0].kills==0 and g.pools.is_empty(),"fresh destructibles, cargo and scores")
	check(g.net.stage_id==2 and g.playing() and g.player.seat==(0 if host else 1),"same connection plays second match")
	if not host:
		g.pause_game()
		var age:float=g.age
		for i in 15:await physics_frame
		check(g.age>age and not paused,"client menu keeps match running")
		g.pause_game()
	else:
		for i in 50:await physics_frame
	g.multiplayer.multiplayer_peer.close()
	await finish()
