## Every map: reachable spawns, supplies on solid ground, launch pads that land,
## and the slippery parts: syrup, rails, bouncers and the long way down.
extends "res://tests/MatchSpec.gd"

func _initialize() -> void:
	run.call_deferred()

func drop(at: Vector3) -> Dictionary:
	# Off by a hair, so no ray runs exactly along a triangle seam.
	at+=Vector3(.07,0,.05)
	return p.ray(at+Vector3.UP*2.0,at+Vector3.DOWN*4.0,4)

func run() -> void:
	# `-- 0`, `-- 1` or `-- 2` limits the run to one map.
	var args:=OS.get_cmdline_user_args()
	for id in ([int(args[0])] if args.size() else [0,1,2]):
		stage=id
		await create_match()
		await survey()
		current_scene.free()
		await process_frame
	await finish()

func settle(at: Vector3) -> void:
	p.spawn(at,0)
	p.spawn_lock=0
	b.spawn(g.pier.spawns[-1],0)
	b.position=g.pier.spawns[-1]
	await advance(3)

func survey() -> void:
	var pier=g.pier
	var tag: String=pier.label+": "
	var solid:=true
	for at in pier.spawns: solid=solid and not drop(at).is_empty() and pier.walkable(at.x,at.z)
	check(pier.spawns.size()>=8 and solid,tag+"%d spawns on solid ground"%pier.spawns.size())
	var linked:=true
	var first: Vector2i=g.nearest(g.grid,Vector2(pier.spawns[0].x,pier.spawns[0].z))
	for at in pier.spawns:
		linked=linked and g.grid.get_id_path(first,g.nearest(g.grid,Vector2(at.x,at.z))).size()>0
	check(linked,tag+"bots can reach every spawn")
	var stocked:=true
	for at in pier.supply_list: stocked=stocked and not drop(at).is_empty()
	for entry in pier.prop_list: stocked=stocked and not drop(entry[0]).is_empty()
	check(stocked and pier.supply_list.size()>=6 and pier.orb_list.size()>=4,tag+"supplies and cargo rest on the map")
	check(not drop(pier.heart).is_empty(),tag+"the golden bunch has a pedestal")
	var landed:=0
	for pad in pier.pads:
		await settle(pad[0])
		var high:=0.0
		for i in 60:
			await advance(6)
			high=maxf(high,p.position.y-pad[0].y)
			if not p.alive() or (high>1.5 and p.is_on_floor()): break
		if p.alive() and high>1.5: landed+=1
		else: print("  pad ",pad," high ",high," at ",p.position," alive ",p.alive())
	check(landed==pier.pads.size(),tag+"%d of %d launch pads land safely"%[landed,pier.pads.size()])
	if pier.bouncers.size():
		var item: Array=pier.bouncers[0]
		await settle(item[0]+Vector3.UP*(item[1]*1.2+2.0))
		var up:=0.0
		for i in 60:
			await advance(1)
			up=maxf(up,p.velocity.y)
		check(up>8,tag+"whipped cream bounces")
	# Drop onto a rail while moving along it.
	var rail: Dictionary=pier.rails[0]
	var mark: float=rail.length*.3
	var spot: Array=pier.rail_point(0,mark)
	await settle(pier.spawns[0])
	p.position=spot[0]+Vector3.UP*.9
	p.velocity=spot[1]*9.0
	var rode:=0.0
	for i in 70:
		await advance(1)
		if p.rail==0: rode=maxf(rode,p.velocity.length())
	check(rode>13,tag+"grind a rail at %.1f m/s"%rode)
	# Off the edge. The last banana to touch you gets the credit.
	await settle(pier.spawns[0])
	var kills: int=b.kills
	p.blame(b)
	p.rail=-1
	p.rail_wait=9
	p.position=Vector3(400,pier.kill_y+3,0)
	p.velocity=Vector3.ZERO
	await advance(60)
	check(not p.alive() and p.fell and b.kills==kills+1,tag+"a shove over the edge counts")
	await advance(190)
	check(p.alive(),tag+"back in the fight")
	var falls: int=p.falls
	p.foe_time=0
	p.position=Vector3(400,pier.kill_y+3,0)
	await advance(60)
	check(p.falls==falls+1 and b.kills==kills+1,tag+"an unassisted fall awards nobody")
	await glide()

## The steepest syrup on the map must turn a slide into real speed.
func glide() -> void:
	var pier=g.pier
	var best:=0.0
	var at:=Vector3.INF
	for x in range(pier.region.position.x,pier.region.end.x,2):
		for y in range(pier.region.position.y,pier.region.end.y,2):
			var q:=Vector3(x*pier.cell,0,y*pier.cell)
			if not pier.walkable(q.x,q.z): continue
			q.y=pier.ground(q.x,q.z)
			var hit:=drop(q)
			if not hit or hit.normal.y<.6 or pier.slick_at(hit.collider,hit.position)<.6: continue
			var steep: float=1.0-hit.normal.y
			if steep>best:
				best=steep
				at=hit.position
	if best<.02:
		# The port is flat. Its juice comes from the players and the flood event.
		pier.flood(1.0)
		check(pier.slick_at(null,Vector3.ZERO)>.5,pier.label+": a juice flood makes the deck slick")
		pier.flood(0.0)
		return
	var normal: Vector3=drop(at).normal
	var way:=Vector3(normal.x,0,normal.z).normalized()
	p.stage=0
	await settle(at)
	p.velocity=way*6.0
	var yaw:=atan2(-way.x,-way.z)
	var top:=0.0
	for i in 150:
		await advance(1,{"move":Vector2.UP,"yaw":yaw,"pitch":0.0,"slide":i==2,"crouch":true})
		if p.alive(): top=maxf(top,p.velocity.length())
	check(top>17,pier.label+": syrup slide reaches %.1f m/s"%top)
