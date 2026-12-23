extends "res://tests/MatchSpec.gd"
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var args=OS.get_cmdline_user_args()
	var self_id=int(args[0])
	var port=int(args[1])
	var hosting=self_id==0
	g=load("res://scenes/Main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.auto_save=false
	g.net.nickname="P%d"%self_id
	g.first_gun=self_id
	g.rules=0
	g.chaos=false
	g.set_stage(2)
	if hosting:g.net.host_game(port)
	else:g.net.join_game("127.0.0.1:"+str(port))
	var start=Time.get_ticks_msec()
	while g.net.members.size()<8 and Time.get_ticks_msec()-start<18000:
		await physics_frame
	check(g.net.members.size()==8,"eight humans connect")
	if failed:
		await finish()
		return
	if hosting:g.net.launch()
	while not g.playing() and Time.get_ticks_msec()-start<20000:
		await physics_frame
	check(g.player.callsign==g.net.nickname and g.player.camera.current,"independent local seat")
	if failed:
		await finish()
		return
	var idx=g.player.seat
	var switches=false
	var start_seen=false
	var human=true
	var cast=false
	var received=false
	var timer=Time.get_ticks_msec()
	while Time.get_ticks_msec()-timer<4400:
		await physics_frame
		if (g.net.snapshots>4 or hosting) and not cast:
			g.player.pending.weapon=(idx+4)%10
			cast=true
		var count=0
		for f in g.fighters:
			if f.slot==(f.seat+4)%10:count+=1
			if f.brain!=null:human=false
		switches=switches or count==8
		if hosting and switches and not start_seen:
			start_seen=true
			g.player.spawn_lock=0
			g.player.take_hit(g.fighters[1],1,Vector3.FORWARD,false)
		if g.fighters[0].rig.wounds.size()==1 and g.fighters[0].rig.blend>.72:
			received=true
		if switches and received and g.age>1.72:
			break
	check(switches,"eight weapon choices arrive at all seats")
	check(human,"all players have human controllers")
	check(received,"all players see tumble and wound")
	print("Player ",self_id," seat ",idx," updates ",g.net.snapshots)
	if hosting:
		for frame in 90:await physics_frame
	else:
		for frame in 23:await physics_frame
	g.multiplayer.multiplayer_peer.close()
	await finish()
