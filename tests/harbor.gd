extends "res://tests/MatchSpec.gd"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	await create_match()
	var cargo=g.cargo
	for slot in range(5,10):
		await reset_pair(slot)
		await advance(1,STILL.merged({"shoot":true}))
		await advance(45)
		check(b.stage>0 and p.ammo[slot]==p.Guns.CAPACITY[slot]-1,"hit and ammo for "+p.Guns.NAMES[slot])
	await reset_pair()
	p.spawn(Vector3(0,0,14.6),0)
	await advance(21)
	var best:int=cargo.nearby(p)
	check(best>=0,"a loose object can be grabbed near spawn")
	await advance(1,STILL.merged({"grab":true}))
	await advance(11)
	check(p.carrying==best and cargo.props[best].holder==0 and cargo.props[best].node.collision_layer==0,"grab and hold")
	await advance(1,STILL.merged({"shoot":true}))
	check(p.carrying==-1 and cargo.props[best].air and cargo.props[best].v.length()>15 and p.ammo[0]==22,"force throw without firing rifle")
	await advance(90)
	check(cargo.props[best].gone,"drum explodes on impact")
	cargo.reset()
	await reset_pair()
	await advance(1,STILL.merged({"grenade":true}))
	check(p.grenades==1 and g.shots.size()==1 and g.shots[0].kind=="grenade","throw grenade")
	await advance(175)
	check(g.shots.is_empty(),"fuse completes")
	await reset_pair()
	await advance(1,STILL.merged({"bomb":true}))
	await advance(116)
	check(p.armed and p.bombs==0 and g.shots.size()==1 and g.shots[0].stuck,"sticky bomb planted")
	await advance(1,STILL.merged({"bomb":true}))
	check(not p.armed and g.shots.is_empty(),"remote detonation")
	await reset_pair()
	g.pier.reset_cover()
	var panel=g.pier.pieces[0]
	var at:Vector3=panel.wall.position
	cargo.explode(p,at,7.3,4)
	check(panel.hp==0 and panel.wall.collision_layer==0 and not panel.node.visible and not g.pier.cover.has(panel.rect),"blast opens visible cover, collision and bot route")
	g.pier.reset_cover()
	check(panel.hp>0 and panel.wall.collision_layer==4 and panel.node.visible,"new round rebuilds cover")
	await reset_pair()
	p.take_hit(b,1,Vector3.RIGHT,false)
	check(p.rig.wounds.size()==1 and p.rig.leaks[0].visible,"impact opens wound")
	await advance(62)
	var connected:=false
	for pool in g.pools:
		if pool.node.position.distance_squared_to(pool.start)>.1: connected=true
	check(connected and g.trails.surfaces.size()>0 and g.trails.shade(b)!=g.trails.shade(p),"connected trail with owner colors")
	await advance(152)
	p.position=cargo.supplies[0].pos+Vector3.UP*.01
	p.velocity=Vector3.ZERO
	await advance(4)
	check(p.stage==0 and p.rig.wounds.is_empty() and cargo.supplies[0].wait>0,"fresh peel closes wound")
	await reset_pair()
	p.position=cargo.supplies[2].pos+Vector3.UP*.04
	await advance(5)
	p.take_hit(b,3,Vector3.RIGHT,false)
	check(p.stage==0 and p.shield<=0 and cargo.supplies[2].wait>0,"shield blocks one hit")
	await reset_pair()
	p.position=Vector3(.92,.04,2.38)
	b.position=Vector3(-7,.04,8.89)
	await advance(10)
	var high:float=0
	var vault:=false
	for i in 48:
		await advance(1,{"move":Vector2.UP,"yaw":0.,"pitch":0.,"jump":i==0,"vault":true})
		high=maxf(high,p.position.y)
		if p.vault_time>0:vault=true
	check(vault and high>1.28 and p.position.z<.87,"vault over low crate")
	await reset_pair()
	p.position=g.pier.pads[0][0]
	await advance(10)
	check(p.velocity.y>6,"launch strip gives vertical momentum")
	await finish()
