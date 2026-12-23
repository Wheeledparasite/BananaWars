extends "res://tests/MatchSpec.gd"
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	await create_match()
	await reset_pair()
	check(g.playing() and g.fighters.size()==2 and b.brain!=null,"one human and one bot")
	check(p.rig.SOURCE.resource_path.ends_with("BananaMan 2.0.obj") and p.rig.original.mesh.get_faces().size()==p.rig.SOURCE.get_faces().size(),"original geometry preserved")
	check(p.rig.SKIN.resource_path.ends_with("BananaMan 2.0 skin.png"),"original UV skin bound")
	check(p.camera.current and not b.camera.current,"one active camera")
	for slot in 5:
		await reset_pair(slot)
		if slot==4:
			b.position=Vector3(0.18,0.041,6.17)
			await advance(5)
		await advance(1,STILL.merged({"shoot":true}))
		await advance(26)
		check(b.stage>0 and p.stage==0,"land a hit with "+p.Guns.NAMES[slot])
		if slot!=4:
			check(p.ammo[slot]==p.Guns.CAPACITY[slot]-1,"spend one round")
			p.reload_gun()
			await advance(48)
			check(p.reload_time>0 and p.rig.guns[slot].get_node("Magazine").position.y<-.12,"animated reload")
			await advance(150)
			check(p.ammo[slot]==p.Guns.CAPACITY[slot],"reload completes")
	await reset_pair()
	b.spawn_lock=1
	b.take_hit(p,2,Vector3.BACK,false)
	check(b.stage==0,"spawn shield")
	b.spawn_lock=0
	b.take_hit(p,1,Vector3.LEFT,false)
	b.take_hit(p,1,Vector3.LEFT,false)
	check(b.stage==1,"grace after hit")
	await advance(39)
	var pt:Vector3=b.down_target.global_position+b.down_target.global_basis.y*.615
	var axis:Vector3=b.down_target.global_basis.x
	var h:Dictionary=p.ray(pt-axis,pt+axis,5,[p.get_rid()] as Array[RID])
	check(not h.is_empty() and h.collider==b,"shots connect at the end of a fallen banana")
	await advance(14)
	var left:float=b.spill_time
	b.take_hit(p,1,Vector3.FORWARD,false)
	check(b.stage==2 and is_equal_approx(left,b.spill_time),"fresh damage does not restart tumble timer")
	b.invincible=0
	b.take_hit(p,3,Vector3.BACK,false)
	await advance(10)
	check(p.kills==1 and b.deaths==1 and b.collision_layer==0 and b.rig.flattened.visible,"elimination and dead peel")
	await advance(270)
	check(b.stage==0 and b.collision_layer==1 and b.spawn_lock>0 and b.rig.original.visible and p.kills==1,"respawn and preserve score")
	g.pause_game()
	check(paused and not g.playing(),"pause")
	g.hud.selected=1
	g.hud.choose()
	var setting:float=g.sensitivity
	g.hud.selected=2
	g.hud.choose(-1 if setting>1 else 1)
	check(g.sensitivity!=setting,"adjust settings from pause")
	g.hud.home()
	g.pause_game()
	check(g.playing() and not paused,"resume")
	p.kills=4
	b.spawn_lock=0
	b.take_hit(p,5,Vector3.FORWARD,false)
	check(g.winner==p and g.mode==g.Mode.RESULTS and g.standings()[0]==p,"first to kill limit wins")
	g.reset(false)
	await scene_changed
	g=current_scene
	check(g.playing() and g.player.kills==0 and not g.auto_save,"clean rematch")
	g.reset(true)
	await scene_changed
	g=current_scene
	check(g.mode==g.Mode.TITLE,"return to menu")
	g.hud.selected=1
	g.hud.choose()
	g.hud.selected=0
	g.hud.choose(1)
	check(g.bot_count>=1 and g.bot_count<=7,"configure lobby")
	await finish()
