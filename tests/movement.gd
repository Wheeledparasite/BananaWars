extends "res://tests/MatchSpec.gd"
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	await create_match()
	await reset_pair()
	check(not InputMap.has_action("dash"),"no dash binding")
	check(InputMap.action_get_events("slide")[1].physical_keycode == KEY_CTRL,"Ctrl slides")
	var cmd:=STILL.duplicate()
	cmd.move=Vector2.UP
	cmd.walk=true
	await advance(15,cmd)
	check(is_equal_approx(p.running_speed,3.2),"walk")
	cmd.walk=false
	await advance(35,cmd)
	check(p.running_speed>10 and p.running_speed<11.2 and p.rig.run>.73,"fast animated run")
	cmd.slide=true
	await advance(13,cmd)
	check(p.slide_time>0 and p.hitbox.shape.height<1.15,"low slide capsule")
	check(p.running_speed>11.5,"slide bursts past running speed")
	await reset_pair()
	await advance(1,STILL.merged({"jump":true}))
	await advance(13)
	check(p.position.y>.7 and not p.is_on_floor(),"jump")
	var before:float=p.velocity.y
	await advance(1,STILL.merged({"jump":true}))
	check(p.velocity.y<before,"no double jump")
	await advance(75)
	check(p.is_on_floor(),"land")
	await advance(1,STILL.merged({"swap_shoulder":true}))
	await advance(24,STILL.merged({"focus":true}))
	check(p.camera.fov<50 and p.rig.hands.position.x<-.29,"left shoulder and glove switch")
	p.side=1
	for stage in 4:
		await reset_pair()
		p.stage=stage
		var push: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK][stage]
		p.take_hit(b,1,push,false)
		var time:float=p.spill_time
		check(p.stage==stage+1 and time>=.85 and time<1.4 and p.juice_time>0,"peel and spill %d"%(stage+1))
		await advance(18)
		check(p.rig.blend>.95 and p.rig.limbs.flailing and absf(p.rig.body.basis.y.y)<.85,"torso and feet tumble %d"%(stage+1))
		check(p.camera.global_basis.y.y>.87,"upright camera %d"%(stage+1))
		check(p.down_target.collision_layer==2,"horizontal damage target %d"%(stage+1))
		var aim:=STILL.duplicate()
		aim.yaw=.62
		aim.pitch=.076
		await advance(6,aim)
		var bore:Vector3=p.rig.muzzle.global_position
		var error:float=(-p.rig.hands.global_basis.z).angle_to(bore.direction_to(p.aim_target))
		check(error<.002,"gun aligned to cursor mid-roll %d"%(stage+1))
		var mag:int=p.ammo[0]
		await advance(1,aim.merged({"shoot":true,"jump":true}))
		check(p.ammo[0]==mag-1 and p.spill_time>0 and p.velocity.y<2,"shoot but cannot jump out %d"%(stage+1))
		await advance(155)
		check(p.rig.blend<.01 and p.hitbox.shape.height>2.5 and not p.rig.limbs.flailing,"recovers on feet %d"%(stage+1))
	await reset_pair()
	var slip_count:int=p.slips
	p.take_hit(b,1,Vector3.RIGHT,false)
	await advance(39)
	check(g.pools.size()>=2 and p.slips==slip_count,"trailing juice ignores its owner")
	var start:Vector3=p.position
	var steer:=STILL.merged({"move":Vector2.UP},true)
	await advance(27,steer)
	check(p.spill_time>0 and p.position.z<start.z-.1 and absf(p.velocity.z)<4.5,"weak roll control")
	await reset_pair()
	p.lay_juice()
	var spill:Vector3=p.position
	p.position=Vector3(-4,0,8)
	b.position=spill
	await advance(3)
	check(b.spill_time>0 and b.stage==0 and p.slips==slip_count+1,"bot slips on human trail without damage")
	await reset_pair()
	b.lay_juice()
	p.position=b.position
	b.position=Vector3(-4,0,9)
	await advance(3)
	check(p.spill_time>0 and p.stage==0 and b.slips==1,"player slips on bot trail")
	await reset_pair()
	p.take_hit(b,1,Vector3.BACK,false)
	b.position.x=1.82
	await advance(43)
	var counter:=STILL.duplicate()
	counter.pitch=-0.021
	counter.shoot=true
	await advance(1,counter)
	check(p.spill_time>0 and b.stage>0,"countershot hits while rolling on ground")
	await reset_pair()
	p.lay_juice()
	g.tick_pools(6.0)
	check(g.pools.is_empty(),"puddles expire")
	await finish()
