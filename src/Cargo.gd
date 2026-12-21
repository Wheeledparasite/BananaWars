## Movable cargo, ordnance and dock supplies. The host owns every impact.
extends Node3D
const Art:=preload("res://src/Art.gd")
const Guns:=preload("res://Models/Weapons/Arsenal.gd")
const TITLES:=["FUEL DRUM","BANANA BOX","CABLE REEL","JUICE TANK"]
const TYPES:=["rocket","grenade","bomb","juice","shell"]
const ITEMS:=["FRESH PEEL","ORDNANCE","HARD SHELL"]
const PALETTE:=[Color("b1eb67"),Color("ff773f"),Color("6bdbed")]
@onready var game=get_parent()
var props:=[]
var supplies:=[]
var mirrors:={}
var serial:=0

func _ready() -> void:
	for s in [1,-1]:
		var pts:=[Vector3(-2,0,12),Vector3(2.87,0,11.1),Vector3(-8.3,0,8),Vector3(8.4,0,-3.3),
			Vector3(-15.8,0,-1),Vector3(-5.5,0,4.3),Vector3(19,0,15.4),Vector3(21,0,-22.7),
			Vector3(31,0,-8),Vector3(-14,0,31),Vector3(31,0,18),Vector3(3,0,-29),
			Vector3(16,0,1.4),Vector3(-4.6,0,18.84),Vector3(47,0,31),Vector3(-41,0,19)]
		for i in pts.size(): make_prop(pts[i]*s,i%4)
		for p in [Vector3(9,0,13),Vector3(-9,0,1),Vector3(23,4.36,0),Vector3(35,0,27),
			Vector3(15,0,-25),Vector3(36,0,-12),Vector3(-16,0,17),Vector3(-2,0,-35)]:
			supply(p*s,supplies.size()%3)

func make_prop(at:Vector3,kind:int) -> void:
	var node:=StaticBody3D.new()
	node.collision_layer=8
	node.collision_mask=0
	node.set_meta("prop",props.size())
	var r:float=[.49,.436,.519,.475][kind]
	var hit:=CollisionShape3D.new()
	hit.shape=BoxShape3D.new()
	hit.shape.size=Vector3.ONE*r*1.94
	node.add_child(hit)
	add_child(node)
	node.position=at+Vector3.UP*r
	match kind:
		0:
			Art.disc(node,Vector3.ZERO,.87,1.03,Guns.BROWN)
			Art.disc(node,Vector3.ZERO,.883,.91,Color("ca4124"))
			for i in [-1,1]:
				Art.disc(node,Vector3.UP*i*.383,.933,.062,Guns.STEEL)
				Art.disc(node,Vector3.UP*i*.237,.903,.073,Guns.GOLD)
			for i in 4:
				var band:=Art.group(node)
				band.rotation.y=i*PI*.5
				Art.box(band,Vector3(0,0,.438),Vector3(.286,.286,.022),Guns.GOLD).rotation.z=PI*.25
				Art.box(band,Vector3(0,.037,.46),Vector3(.052,.14,.021),Art.INK)
				Art.box(band,Vector3(0,-.09,.46),Vector3(.05,.053,.021),Art.INK)
		1:
			Art.box(node,Vector3.ZERO,Vector3(.84,.77,.84),Color("995735"))
			for i in 4:
				var band:=Art.group(node)
				band.rotation.y=i*PI*.5
				for j in [-1,1]:
					Art.box(band,Vector3(0,j*.292,.425),Vector3(.889,.114,.049),Color("e6ae68"))
				game.pier.badge(band,Vector3(0,0,.425),.682)
			Guns.bunch(Art.group(node,Vector3.UP*.39),.72)
		2:
			Art.disc(node,Vector3.ZERO,.747,.86,Color("2e5351"))
			for j in 7:
				Art.disc(node,Vector3(0,(j-3)*.115,0),.836,.081,Color("457473"))
			for side in [-1,1]:
				Art.disc(node,Vector3.UP*.44*side,1.03,.13,Guns.WOOD)
				Art.disc(node,Vector3.UP*.494*side,.28,.034,Guns.STEEL)
		3:
			Art.disc(node,Vector3.ZERO,.83,.85,Guns.LIME)
			Art.disc(node,Vector3.ZERO,.846,.536,Art.GOLD)
			for i in [-1,1]:
				Art.disc(node,Vector3.UP*i*.4,.89,.116,Guns.STEEL)
			Art.disc(node,Vector3.UP*.5,.212,.124,Guns.WOOD)
			for i in 6:
				var ang:=i*TAU/6.0
				Art.oval(node,Vector3(sin(ang)*.417,0,cos(ang)*.417),Vector3(.127,.31,.127),Guns.IVORY)
	props.append({"id":props.size(),"node":node,"home":node.position,"at":node.position,"kind":kind,
		"v":Vector3.ZERO,"holder":-1,"source":-1,"r":r,"air":false,"gone":false,"hp":3,"time":0.0})

func supply(pos:Vector3,kind:int) -> void:
	var root:=Art.group(self,pos)
	var color:Color=PALETTE[kind]
	Art.ring(root,Vector3.UP*.046,.781,.081,color)
	Art.disc(root,Vector3.UP*.045,1.29,.08,Art.INK)
	var item:=Art.group(root,Vector3.UP*.79)
	Art.bevel(item,Vector3.ZERO,Vector3(.86,.58,.36),color)
	Art.bevel(item,Vector3.UP*.33,Vector3(.37,.102,.17),Guns.STEEL)
	for s in [-1,1]:
		for j in [-1,1]:
			Art.box(item,Vector3(j*.37,0,s*.181),Vector3(.066,.551,.036),Art.INK)
		var emblem:=Art.group(item,Vector3(0,0,s*.197))
		match kind:
			0:
				Art.box(emblem,Vector3.ZERO,Vector3(.392,.114,.036),Art.CREAM,true)
				Art.box(emblem,Vector3.ZERO,Vector3(.112,.39,.037),Art.CREAM,true)
			1:
				for j in 3: Art.disc(emblem,Vector3((j-1)*.133,0,0),.085,.3,Guns.GOLD,.71)
			2:
				Art.box(emblem,Vector3.ZERO,Vector3(.248,.248,.043),Art.CREAM,true).rotation.z=.785
	supplies.append({"node":root,"item":item,"kind":kind,"wait":0.0,"pos":pos})

func reset() -> void:
	for shot in mirrors.values(): shot.queue_free()
	mirrors.clear()
	for prop in props:
		prop.node.position=prop.home
		prop.node.rotation=Vector3.ZERO
		prop.at=prop.home
		prop.node.collision_layer=8
		prop.v=Vector3.ZERO
		prop.holder=-1
		prop.air=false
		prop.gone=false
		prop.hp=3
		prop.node.show()
		prop.node.reset_physics_interpolation()
	for crate_info in supplies:
		crate_info.wait=0.0
		crate_info.node.show()

func nearby(p) -> int:
	var best:=4.7
	var choice:=-1
	for prop in props:
		if prop.gone or prop.holder!=-1 or prop.air: continue
		var gap:Vector3=prop.node.position-p.center()
		if gap.length()>4.25 or p.ray(p.center(),prop.node.position,4): continue
		var alignment:float=gap.normalized().dot(-p.basis.z.rotated(p.basis.x,p.pitch))
		if alignment<.35 and gap.length()>1.73: continue
		var distance:float=gap.length()+(1-alignment)*1.35
		if distance<best:
			choice=prop.id
			best=distance
	return choice

func use(p,cmd:Dictionary) -> void:
	if p.carrying>=0:
		if cmd.get("shoot",false) or cmd.get("grab",false):
			drop(p,cmd.get("shoot",false))
		return
	if cmd.get("grab",false) and p.spill_time<=0:
		var id:=nearby(p)
		if id>=0:
			var obj=props[id]
			obj.holder=p.seat
			obj.node.collision_layer=0
			p.carrying=id
			p.reload_time=0
			p.release_trigger=true
			p.sound("unlatch")
			changed(obj)
		return
	if p.utility_wait>0: return
	var start:Vector3=p.center()+Vector3.UP*.38
	var dir:Vector3=start.direction_to(p.aim_target)
	if cmd.get("grenade",false) and p.grenades>0:
		p.grenades-=1
		launch(p,start,dir*18.7+Vector3.UP*5.3,"grenade")
	elif cmd.get("bomb",false) and p.armed:
		for shot in game.shots.duplicate():
			if shot.kind=="bomb" and shot.owner==p:
				detonate(shot)
				break
		p.armed=false
	elif cmd.get("bomb",false) and p.bombs>0:
		p.bombs-=1
		p.armed=true
		launch(p,start,dir*14.5+Vector3.UP*2.6,"bomb")
	else:
		return
	p.spawn_lock=0
	p.utility_wait=.48
	p.sound("rack",.79)

func drop(p,push:bool) -> void:
	var prop=props[p.carrying]
	prop.holder=-1
	prop.source=p.seat
	prop.time=0
	prop.air=true
	var at:Vector3=prop.node.position
	var speed:float=[21,26,18,23][prop.kind]
	prop.v=at.direction_to(p.aim_target)*speed+Vector3.UP*2.41 if push else p.velocity*.39
	p.carrying=-1
	p.release_trigger=true
	p.cooldown=.18
	p.utility_wait=.48
	if push: p.spawn_lock=0
	p.sound("slash" if push else "click",.76)
	changed(prop)

func changed(prop) -> void:
	game.net.broadcast("crate",[prop.id,prop.node.position,prop.holder,prop.air,prop.gone])

func read_prop(row:Array) -> void:
	var obj=props[row[0]]
	obj.node.position=row[1]
	obj.at=row[1]
	obj.holder=row[2]
	obj.air=row[3]
	obj.gone=row[4]
	obj.node.visible=not obj.gone
	obj.node.collision_layer=0 if obj.air or obj.gone or obj.holder!=-1 else 8
	if not obj.air: obj.node.rotation=Vector3.ZERO

func history() -> Array:
	var rows:=[]
	for obj in props:
		rows.append([obj.id,obj.node.position,obj.holder,obj.air,obj.gone])
	var timers:=[]
	for item in supplies: timers.append(item.wait)
	return [rows,timers]

func restore(data:Array) -> void:
	if data.is_empty():return
	for row in data[0]: read_prop(row)
	for i in supplies.size():
		supplies[i].wait=data[1][i]
		supplies[i].node.visible=supplies[i].wait<=0

func tick_prop(obj,dt:float) -> void:
	var node:StaticBody3D=obj.node
	if obj.holder>=0:
		var p=game.fighters[obj.holder]
		var a:Vector3=p.center()+Vector3.UP*.19
		var forward:Vector3=-p.basis.z.rotated(p.basis.x,p.pitch)
		var offset:Vector3=forward*1.11+p.basis.x*.19*p.side
		var stop:Dictionary=p.ray(a,a+offset+forward*.49,4)
		node.position=a+offset if not stop else a+offset.normalized()*maxf(.06,a.distance_to(stop.position)-.58)
		node.position.y=maxf(node.position.y,p.position.y+.53)
		node.rotation.y=p.rotation.y
		return
	if not obj.air: return
	obj.time+=dt
	obj.v.y-=dt*23.0
	var a:Vector3=node.position
	var b:Vector3=a+obj.v*dt
	var owner=game.fighters[obj.source]
	var skip:Array[RID]=[owner.get_rid()]
	var hit:Dictionary=owner.ray(a,b+obj.v.normalized()*obj.r*.79,5,skip)
	if hit:
		var impact_speed:float=-obj.v.dot(hit.normal)
		if hit.collider.is_in_group("fighters"):
			if obj.v.length()>4.8:
				hit.collider.take_hit(owner,3 if obj.kind==2 else 2,obj.v.normalized(),false,hit.position)
				obj.v*=.46
			else:
				hit={}
		if hit and impact_speed>7:
			hit_cover(owner,hit,6)
			if obj.kind!=2:
				smash(obj,owner)
				return
		if hit:
			obj.v=obj.v.bounce(hit.normal)*.37
			var dist=a.distance_to(hit.position)
			b=hit.position+hit.normal*obj.r if dist<obj.r+.4 else a
			if hit.normal.y>.67 and obj.v.length()<3.6:
				obj.air=false
				node.position=b
				node.rotation=Vector3.ZERO
				node.collision_layer=8
				changed(obj)
				return
	if b.y<-.3 or obj.time>6:
		b=obj.home
		obj.air=false
		node.collision_layer=8
		node.position=b
		node.rotation=Vector3.ZERO
		changed(obj)
		return
	node.position=b
	node.rotation.x+=dt*8

func smash(obj,owner) -> void:
	if obj.gone:return
	obj.gone=true
	obj.air=false
	obj.node.hide()
	obj.node.collision_layer=0
	changed(obj)
	var at:Vector3=obj.node.position
	if obj.kind==0:
		explode(owner,at,5.9,3)
	elif obj.kind==3:
		splash(owner,at)
	else:
		blast_effect(at,1.05)
		game.net.broadcast("blast",[at,1.05])

func hit_cover(owner,hit:Dictionary,power:int) -> void:
	var obstacle=hit.collider
	if obstacle.has_meta("panel"):
		game.pier.damage(obstacle.get_meta("panel"),power)
	elif obstacle.has_meta("prop"):
		var obj=props[obstacle.get_meta("prop")]
		obj.hp-=power
		if obj.hp<=0:smash(obj,owner)

func ammo_model(kind:String) -> Node3D:
	var shell:=Art.group(self)
	if kind=="rocket":
		Guns.bunch(shell,.76)
	elif kind=="bomb":
		Art.bevel(shell,Vector3.ZERO,Vector3(.44,.242,.45),Guns.STEEL)
		Art.box(shell,Vector3.UP*.128,Vector3(.414,.069,.23),Guns.GOLD)
		Art.oval(shell,Vector3.UP*.164,Vector3.ONE*.116,Color("ff3f14"),true)
	else:
		Art.oval(shell,Vector3.ZERO,Vector3(.295,.394,.295),Guns.GOLD if kind=="juice" else Guns.LIME)
		Art.disc(shell,Vector3.ZERO,.303,.094,Color("ff9429") if kind!="juice" else Art.CREAM,1.0,true)
		Art.disc(shell,Vector3.UP*.209,.098,.153,Guns.BROWN)
		Art.ring(shell,Vector3.UP*.28,.124,.036,Art.CREAM).rotation.x=PI/2
	if kind in ["bomb","grenade","shell"]:
		var beacon:=Art.ring(shell,Vector3.ZERO,.306,.041,Art.RED,true)
		beacon.name="Fuse"
		beacon.scale.y=.36
	return shell

func launch(owner,at:Vector3,v:Vector3,kind:String) -> void:
	serial+=1
	var node:=ammo_model(kind)
	node.position=at
	node.reset_physics_interpolation()
	var timer:float=[3.5,1.72,32,.99,1.26][TYPES.find(kind)]
	game.shots.append({"id":serial,"node":node,"kind":kind,"owner":owner,"speed":v,"time":timer,"stuck":false})

func disarm(fighter) -> void:
	for shot in game.shots.duplicate():
		if shot.owner==fighter and shot.kind=="bomb":
			game.shots.erase(shot)
			shot.node.queue_free()
	fighter.armed=false

func tick_shot(shot,dt:float) -> void:
	shot.time-=dt
	if shot.time<=0:
		detonate(shot)
		return
	if shot.stuck:return
	if shot.kind!="rocket":
		shot.speed.y-=dt*(10.0 if shot.kind=="juice" else 19.0)
	var node:Node3D=shot.node
	var a:=node.position
	var b:Vector3=a+shot.speed*dt
	var skip:Array[RID]=[shot.owner.get_rid()]
	var hit:Dictionary=game.player.ray(a,b,5,skip)
	if hit:
		node.position=hit.position+hit.normal*.073
		if shot.kind=="bomb":
			shot.stuck=true
			return
		if shot.kind=="grenade" and not hit.collider.is_in_group("fighters"):
			shot.speed=shot.speed.bounce(hit.normal)*.54
			if shot.speed.length()<1.66: shot.stuck=true
			return
		if shot.kind=="shell" and hit.normal.y>.68 and shot.speed.length()>16:
			shot.speed=shot.speed.bounce(hit.normal)*.52
			return
		detonate(shot)
		return
	node.position=b
	node.rotation.z+=dt*9.7

func detonate(shot) -> void:
	game.shots.erase(shot)
	var at:Vector3=shot.node.position
	shot.node.queue_free()
	if shot.kind=="bomb": shot.owner.armed=false
	if shot.kind=="juice":
		splash(shot.owner,at)
		return
	var size:float={"rocket":4.6,"bomb":7.3,"grenade":5.7,"shell":5.1}[shot.kind]
	explode(shot.owner,at,size,4 if shot.kind=="bomb" else 3)

func splash(owner,at:Vector3) -> void:
	for i in 10:
		var pos:Vector3=at+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/9)*(1.48 if i<9 else 0)
		var h:Dictionary=owner.ray(pos+Vector3.UP*.44,pos+Vector3.DOWN*5.0,4)
		if h and h.normal.y>.89: game.slick(owner,h.position)
	for f in game.fighters:
		if f!=owner and f.center().distance_to(at)<2.35 and not f.ray(at,f.center(),4):
			f.take_hit(owner,1,at.direction_to(f.center()),false)
	game.burst(at,game.trails.shade(owner),15)
	game.net.broadcast("blast",[at,.76])

func explode(owner,at:Vector3,radius:float,power:int) -> void:
	blast_effect(at,radius)
	game.net.broadcast("blast",[at,radius])
	for piece in game.pier.pieces:
		if piece.hp<=0: continue
		var wall:Vector3=piece.wall.position
		var delta:Vector3=(at-wall).abs()-piece.size*.5
		var gap:=delta.max(Vector3.ZERO).length()
		if gap<radius:
			var strength:=ceili((1.0-gap/radius)*power*5.85)
			game.pier.damage(piece.wall.get_meta("panel"),strength)
	for rival in game.fighters:
		if rival==owner or not rival.alive(): continue
		var distance:float=at.distance_to(rival.center())
		if distance<radius and not rival.ray(at,rival.center(),4):
			var dir:Vector3=at.direction_to(rival.center())
			rival.take_hit(owner,ceili(power*(1.0-distance/radius)),dir,false)
	for prop in props:
		if prop.gone or prop.holder>=0 or prop.node.position.distance_to(at)>radius*.79:continue
		smash(prop,owner)

func blast_effect(at:Vector3,radius:float) -> void:
	if radius<2:
		game.burst(at,Art.GOLD,7)
		game.sound.at("pop",at,game.player.position)
		return
	var root:=Art.group(game.fx,at)
	var lamp:=OmniLight3D.new()
	lamp.light_color=Color("ff9a41")
	lamp.light_energy=7.4
	lamp.omni_range=radius*1.62
	root.add_child(lamp)
	var fade:=root.create_tween()
	fade.tween_property(lamp,"light_energy",0,.33).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_interval(1.07)
	fade.tween_callback(root.queue_free)
	var shock:=Art.ring(root,Vector3.UP*.04,1,.084,Color("ffe478"))
	var ring:=root.create_tween().set_parallel()
	ring.tween_property(shock,"scale",Vector3(radius,.01,radius),.238).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ring.tween_property(shock,"visible",false,.01).set_delay(.226)
	# Offset expanding lobes wrap an incandescent core. Soot rises above them.
	for j in 12:
		var axis:=Vector3.RIGHT.rotated(Vector3.UP,j*2.39996)
		axis.y=randf_range(.0,1.36)
		var end:=axis*radius*randf_range(.16,.34)
		var smoke:=j%2==0
		var size:=radius*randf_range(.21,.38)
		var col:Color=[Color("472d23"),Color("ff9720"),Color("2b2422"),Color("ff5919")][j%4]
		var ball:=Art.oval(root,end*.21,Vector3.ONE*.05,col,not smoke)
		var puff:=ball.create_tween().set_parallel()
		var delay:=.084 if smoke else 0.0
		var hang:=.56 if smoke else .138
		puff.tween_property(ball,"position",end+Vector3.UP*(2.4 if smoke else .19),hang+.25).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		puff.tween_property(ball,"scale",Vector3.ONE*size,.163).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		puff.tween_property(ball,"scale",Vector3.ONE*.003,.313).set_delay(hang+delay)
	for j in 3:
		var fire:=Art.oval(root,Vector3.UP*.33*j,Vector3.ONE*.08,Color("fff7bc") if j!=1 else Color("ffdf4c"),true)
		var tween:=fire.create_tween()
		tween.tween_property(fire,"scale",Vector3.ONE*radius*(.48-.044*j),.058+j*.026)
		tween.tween_property(fire,"scale",Vector3.ONE*.001,.157)
	for j in 21:
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		dir.y=randf_range(-.21,1.42)
		dir=dir.normalized()
		var ray:=Art.disc(root,dir*.3,.133,1,Color("fff4b3") if j%2 else Color("ffb620"),.061,true)
		ray.quaternion=Quaternion(Vector3.UP,dir)
		ray.scale.y=radius*.61
		var streak:=ray.create_tween().set_parallel()
		streak.tween_property(ray,"position",dir*radius*randf_range(.55,1.15),.293).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		streak.tween_property(ray,"scale",Vector3.ONE*.001,.182).set_delay(.076)
	root.reset_physics_interpolation()
	game.sound.at("boom",at,game.player.position)
	game.player.shake=maxf(game.player.shake,.088*clampf(1-at.distance_to(game.player.position)/21,0,1))

func collected(id:int,seat:int) -> void:
	var item=supplies[id]
	item.wait=16.0
	item.node.hide()
	if game.player.seat==seat:
		game.event(ITEMS[item.kind])
		game.sound.play("click",1.32)

func tick(dt:float) -> void:
	for obj in props:
		if not obj.gone: tick_prop(obj,dt)
	for shot in game.shots.duplicate():
		if not game.playing(): return
		tick_shot(shot,dt)
	for i in supplies.size():
		var item=supplies[i]
		if item.wait>0: continue
		for f in game.fighters:
			if not f.alive() or f.position.distance_squared_to(item.pos)>1.45: continue
			match item.kind:
				0:
					if f.stage==0:continue
					f.stage-=1
					f.rig.heal(f.stage)
					game.net.broadcast("heal",[f.seat,f.stage])
				1:
					if f.grenades>=3 and f.bombs>=2:continue
					f.grenades=3
					f.bombs=2
				2:
					if f.shield>0:continue
					f.shield=19
			collected(i,f.seat)
			game.net.broadcast("item",[i,f.seat])
			break
	render(dt)

func render(dt:float) -> void:
	var glow:=.88+.34*sin(game.age*18)
	var models:Array=mirrors.values() if game.net.online and not game.net.host else game.shots.map(func(shot):return shot.node)
	for node in models:
		var ring=node.get_node_or_null("Fuse")
		if ring:
			ring.scale=Vector3(glow,.42,glow)
			ring.global_basis=Basis.IDENTITY.scaled(ring.scale)
	for item in supplies:
		if item.wait>0:
			item.wait-=dt
			if item.wait<=0: item.node.show()
		item.item.rotation.y=game.age*1.84
		item.item.position.y=.86+.09*sin(game.age*3.07)
	if game.net.online and not game.net.host:
		for obj in props:
			if not obj.gone and (obj.air or obj.holder>=0):
				obj.node.position=obj.node.position.lerp(obj.at,1.0-exp(-dt*42))
				if obj.air: obj.node.rotation.x+=dt*8

# Projectiles are transient and identified by serial. Reliable crate updates
# handle pickups, breaks and final resting positions even if the last frame drops.
func pack_motion() -> PackedFloat32Array:
	var state:=PackedFloat32Array()
	for prop in props:
		if not prop.gone and (prop.air or prop.holder>=0):
			var at:Vector3=prop.node.position
			state.append_array(PackedFloat32Array([-1-prop.id,0,at.x,at.y,at.z]))
	for shot in game.shots:
		var pos:Vector3=shot.node.position
		state.append_array(PackedFloat32Array([shot.id,TYPES.find(shot.kind),pos.x,pos.y,pos.z]))
	return state

func unpack_motion(state:PackedFloat32Array) -> void:
	var seen:={}
	for i in range(0,state.size(),5):
		var id:=int(state[i])
		var pos:=Vector3(state[i+2],state[i+3],state[i+4])
		if id<0:
			props[-id-1].at=pos
			continue
		if not mirrors.has(id):
			mirrors[id]=ammo_model(TYPES[int(state[i+1])])
			mirrors[id].position=pos
			mirrors[id].reset_physics_interpolation()
		mirrors[id].position=pos
		mirrors[id].rotation.z=game.age*9.7
		seen[id]=true
	for key in mirrors.keys():
		if not seen.has(key):
			mirrors[key].queue_free()
			mirrors.erase(key)
