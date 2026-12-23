## Everything you can pick up, throw, roll or detonate. Loose cargo is a set of
## real rigid bodies. The host owns every impact and clients mirror the poses.
extends Node3D
const Art:=preload("res://src/Art.gd")
const Guns:=preload("res://Models/Weapons/Arsenal.gd")
const TITLES:=["FUEL DRUM","BANANA BOX","CABLE REEL","JUICE TANK","GIANT CHERRY","MARSHMALLOW","RUBBER DUCK","GOLDEN BUNCH"]
const TYPES:=["rocket","grenade","bomb","juice","shell","fruit"]
const ITEMS:=["FRESH PEEL","ORDNANCE","HARD SHELL"]
const PALETTE:=[Color("b1eb67"),Color("ff773f"),Color("6bdbed")]
const RADIUS:=[.49,.436,.519,.475,.6,.66,.56,.5]
const MASS:=[2.2,1.4,3.2,2.0,1.5,.8,.9,1.6]
const THROW:=[25.0,30.0,23.0,27.0,29.0,27.0,29.0,19.0]
const HURT:=[2,2,3,2,2,1,1,1]
const GOLDEN:=7
const REACH:=14.0
const PLAYER:=100      # carrying ids from here up are fighters
@onready var game=get_parent()
var props:=[]
var supplies:=[]
var mirrors:={}
var serial:=0

func build() -> void:
	for item in props: item.node.queue_free()
	for item in supplies: item.node.queue_free()
	for shot in mirrors.values(): shot.queue_free()
	props.clear()
	supplies.clear()
	mirrors.clear()
	for entry in game.pier.prop_list: make_prop(entry[0],entry[1])
	make_prop(game.pier.heart,GOLDEN)
	for i in game.pier.supply_list.size(): supply(game.pier.supply_list[i],i%3)
	reset()

func outline(kind: int) -> Shape3D:
	var r: float=RADIUS[kind]
	if kind in [4,6]:
		var ball:=SphereShape3D.new()
		ball.radius=r
		return ball
	if kind in [0,2,3,5]:
		var tube:=CylinderShape3D.new()
		tube.radius=[.44,0,.5,.44,0,.62][kind]
		tube.height=[1.03,0,1.0,.98,0,.98][kind]
		return tube
	var cube:=BoxShape3D.new()
	cube.size=Vector3.ONE*r*1.9
	return cube

func make_prop(at:Vector3,kind:int) -> void:
	var node:=RigidBody3D.new()
	node.collision_layer=8
	node.collision_mask=4|8
	node.mass=MASS[kind]
	node.gravity_scale=2.1
	node.linear_damp=.12
	node.angular_damp=.5
	node.freeze_mode=RigidBody3D.FREEZE_MODE_KINEMATIC
	node.freeze=true
	node.physics_material_override=PhysicsMaterial.new()
	node.physics_material_override.bounce=[.12,.1,.12,.12,.55,.82,.7,.3][kind]
	node.physics_material_override.friction=[.6,.8,.6,.6,.45,.8,.5,.6][kind]
	node.set_meta("prop",props.size())
	var hit:=CollisionShape3D.new()
	hit.shape=outline(kind)
	node.add_child(hit)
	var r: float=RADIUS[kind]
	var rest: Vector3=at+Vector3.UP*(r+.03)
	add_child(node)
	node.position=rest
	model(node,kind)
	Art.bake(node,[],"prop%d"%kind)
	props.append({"id":props.size(),"node":node,"home":rest,"at":rest,"turn":Quaternion.IDENTITY,"kind":kind,
		"v":Vector3.ZERO,"holder":-1,"source":-1,"r":r,"air":false,"gone":false,"hp":3,"time":0.0,
		"pull":1.0,"from":rest,"moving":false,"back":0.0,"tag":{}})

func model(node: Node3D, kind: int) -> void:
	match kind:
		0:
			Art.finish(Art.disc(node,Vector3.ZERO,.87,1.03,Guns.BROWN),Art.METAL)
			Art.finish(Art.disc(node,Vector3.ZERO,.883,.91,Color("ff4a2b")),Art.METAL)
			for i in [-1,1]:
				Art.finish(Art.disc(node,Vector3.UP*i*.383,.933,.062,Guns.STEEL),Art.METAL)
				Art.disc(node,Vector3.UP*i*.237,.903,.073,Guns.GOLD)
			for i in 4:
				var band:=Art.group(node)
				band.rotation.y=i*PI*.5
				Art.box(band,Vector3(0,0,.438),Vector3(.286,.286,.022),Guns.GOLD).rotation.z=PI*.25
				Art.box(band,Vector3(0,.037,.46),Vector3(.052,.14,.021),Art.INK)
				Art.box(band,Vector3(0,-.09,.46),Vector3(.05,.053,.021),Art.INK)
		1:
			Art.finish(Art.box(node,Vector3.ZERO,Vector3(.84,.77,.84),Color("b0683c")),Art.WOOD)
			for i in 4:
				var band:=Art.group(node)
				band.rotation.y=i*PI*.5
				for j in [-1,1]:
					Art.finish(Art.box(band,Vector3(0,j*.292,.425),Vector3(.889,.114,.049),Color("f0b970")),Art.WOOD)
				game.pier.badge(band,Vector3(0,0,.425),.682)
			Guns.bunch(Art.group(node,Vector3.UP*.39),.72)
		2:
			Art.disc(node,Vector3.ZERO,.747,.86,Color("2e5351"))
			for j in 7:
				Art.disc(node,Vector3(0,(j-3)*.115,0),.836,.081,Color("3f9a92"))
			for side in [-1,1]:
				Art.finish(Art.disc(node,Vector3.UP*.44*side,1.03,.13,Guns.WOOD),Art.WOOD)
				Art.finish(Art.disc(node,Vector3.UP*.494*side,.28,.034,Guns.STEEL),Art.METAL)
		3:
			Art.finish(Art.disc(node,Vector3.ZERO,.83,.85,Color("b8dd3c")),Art.GLOSS)
			Art.finish(Art.disc(node,Vector3.ZERO,.846,.536,Art.GOLD),Art.GLOSS)
			for i in [-1,1]:
				Art.finish(Art.disc(node,Vector3.UP*i*.4,.89,.116,Guns.STEEL),Art.METAL)
			Art.disc(node,Vector3.UP*.5,.212,.124,Guns.WOOD)
			for i in 6:
				var ang:=i*TAU/6.0
				Art.oval(node,Vector3(sin(ang)*.417,0,cos(ang)*.417),Vector3(.127,.31,.127),Guns.IVORY)
		4:
			Art.finish(Art.oval(node,Vector3.ZERO,Vector3(1.2,1.12,1.2),Color("e8173f")),Art.GLOSS)
			Art.oval(node,Vector3.UP*.5,Vector3(.4,.14,.4),Color("a80f2c"))
			var p:=Vector3.UP*.52
			for i in 5:
				var q:=p+Vector3(.05+.03*i,.15-.012*i,0)
				Art.beam(node,p,q,.06,Color("6d8f2f"))
				p=q
			var leaf:=Art.oval(node,p+Vector3(.16,.0,0),Vector3(.42,.05,.2),Color("5fbf45"))
			leaf.rotation.z=.3
		5:
			Art.finish(Art.disc(node,Vector3.ZERO,1.26,.98,Color("fff3f5")),Art.CREAMY)
			Art.finish(Art.disc(node,Vector3.ZERO,1.285,.5,Color("ffb9d2")),Art.CREAMY)
			for s in [-1,1]:
				Art.oval(node,Vector3(s*.2,.12,-.625),Vector3(.12,.18,.05),Art.INK)
				Art.oval(node,Vector3(s*.36,-.05,-.58),Vector3(.18,.1,.05),Color("ff7da8"))
			Art.oval(node,Vector3(0,-.03,-.64),Vector3(.18,.09,.04),Art.INK)
		6:
			Art.finish(Art.oval(node,Vector3(0,-.1,.06),Vector3(1.0,.82,1.18),Color("ffd21f")),Art.GLOSS)
			Art.finish(Art.oval(node,Vector3(0,.42,-.24),Vector3.ONE*.68,Color("ffd21f")),Art.GLOSS)
			Art.finish(Art.oval(node,Vector3(0,.35,-.6),Vector3(.36,.13,.32),Color("ff7a1c")),Art.GLOSS)
			var tail:=Art.oval(node,Vector3(0,.16,.62),Vector3(.34,.18,.42),Color("ffc400"))
			tail.rotation.x=-.7
			for s in [-1,1]:
				Art.oval(node,Vector3(s*.19,.52,-.5),Vector3(.13,.17,.08),Art.INK)
				Art.oval(node,Vector3(s*.2,.56,-.535),Vector3.ONE*.045,Color.WHITE)
				Art.finish(Art.oval(node,Vector3(s*.49,-.06,.12),Vector3(.2,.44,.7),Color("ffbe0a")),Art.GLOSS)
		GOLDEN:
			for i in 5:
				var hand:=Art.group(node,Vector3(0,.34,0))
				hand.rotation.y=(i-2)*.5
				var path:=PackedVector3Array()
				var radii:=PackedFloat32Array()
				for k in 13:
					var f:=k/12.0
					path.append(Vector3(0,-.92*f,-.16-.5*sin(f*2.2)*.9))
					radii.append(.135*(.35+.65*pow(sin(PI*clampf(f*.9+.05,0,1)),.5)))
				Art.finish(Art.part(hand,game.pier.loft(path,radii,12,.05,Vector3.RIGHT),Vector3.ZERO,Vector3.ONE,Color("ffcf2b")),Art.GILT)
			Art.finish(Art.disc(node,Vector3(0,.42,-.12),.24,.26,Color("8a5a17"),.8),Art.WOOD)
			for i in 3: Art.finish(Art.ring(node,Vector3.UP*(-.1+.12*i),.72,.03,Color("fff1a8")),Art.GLOW)

func supply(pos:Vector3,kind:int) -> void:
	var root:=Art.group(self,pos)
	var color:Color=PALETTE[kind]
	Art.finish(Art.ring(root,Vector3.UP*.066,.781,.081,color),Art.GLOW)
	Art.disc(root,Vector3.UP*.045,1.29,.12,Art.INK)
	var item:=Art.group(root,Vector3.UP*.79)
	Art.finish(Art.bevel(item,Vector3.ZERO,Vector3(.86,.58,.36),color),Art.GLOSS)
	Art.finish(Art.bevel(item,Vector3.UP*.33,Vector3(.37,.102,.17),Guns.STEEL),Art.METAL)
	for s in [-1,1]:
		for j in [-1,1]:
			Art.box(item,Vector3(j*.37,0,s*.181),Vector3(.066,.551,.036),Art.INK)
		var emblem:=Art.group(item,Vector3(0,0,s*.197))
		match kind:
			0:
				Art.box(emblem,Vector3.ZERO,Vector3(.392,.114,.036),Art.CREAM)
				Art.box(emblem,Vector3.ZERO,Vector3(.112,.39,.037),Art.CREAM)
			1:
				for j in 3: Art.disc(emblem,Vector3((j-1)*.133,0,0),.085,.3,Guns.GOLD,.71)
			2:
				Art.box(emblem,Vector3.ZERO,Vector3(.248,.248,.043),Art.CREAM).rotation.z=.785
	Art.bake(root,[item],"stand%d"%kind)
	Art.bake(item,[],"supply%d"%kind)
	supplies.append({"node":root,"item":item,"kind":kind,"wait":0.0,"pos":pos})

func mine() -> bool:
	return not (game.net.online and not game.net.host)

func place(prop,at:Vector3) -> void:
	prop.node.freeze=true
	prop.node.linear_velocity=Vector3.ZERO
	prop.node.angular_velocity=Vector3.ZERO
	prop.node.transform=Transform3D(Basis(Vector3.UP,prop.id*1.7),at)
	prop.node.reset_physics_interpolation()
	prop.at=at
	prop.turn=prop.node.quaternion
	prop.v=Vector3.ZERO

func reset() -> void:
	for shot in mirrors.values(): shot.queue_free()
	mirrors.clear()
	for prop in props:
		place(prop,prop.home)
		prop.holder=-1
		prop.source=-1
		prop.air=false
		prop.moving=false
		prop.back=0.0
		prop.hp=3
		prop.gone=prop.kind==GOLDEN and game.rules!=game.party.BUNCH
		prop.node.visible=not prop.gone
		prop.node.collision_layer=0 if prop.gone else 8
	for item in supplies:
		item.wait=0.0
		item.node.show()

# ---------------------------------------------------------------- grabbing

## What the crosshair can yank: a prop id, a fighter (100 + seat) or -1.
func nearby(p) -> int:
	var best:=INF
	var choice:=-1
	var eye:Vector3=p.center()
	var look:Vector3=-p.basis.z.rotated(p.basis.x,p.pitch)
	for prop in props:
		if prop.gone or prop.holder!=-1 or prop.air: continue
		var gap:Vector3=prop.node.position-eye
		var length:=gap.length()
		if length>REACH: continue
		var facing:=gap.dot(look)/maxf(length,.01)
		if facing<(.35 if length<4.25 else .955) and length>1.73: continue
		var rank:=length*.35+(1.0-facing)*(6.0 if length>4.25 else 1.8)-(3.0 if prop.kind==GOLDEN else 0.0)
		if rank>=best or p.ray(eye,prop.node.position,4): continue
		best=rank
		choice=prop.id
	for rival in game.fighters:
		if rival==p or not rival.alive() or rival.spill_time<=0 or rival.held_by>=0 or rival.big>0 or rival.spawn_lock>0: continue
		var gap:Vector3=rival.center()-eye
		var length:=gap.length()
		if length>REACH*.75: continue
		var facing:=gap.dot(look)/maxf(length,.01)
		if facing<(.3 if length<4.0 else .94): continue
		# Friends make better ammunition than furniture.
		var rank:=length*.35+(1.0-facing)*3.0-2.2
		if rank>=best or p.ray(eye,rival.center(),4): continue
		best=rank
		choice=PLAYER+rival.seat
	return choice

func use(p,cmd:Dictionary) -> void:
	if p.carrying>=0:
		if cmd.get("shoot",false) or cmd.get("grab",false):
			drop(p,cmd.get("shoot",false))
		return
	if cmd.get("grab",false) and p.spill_time<=0:
		var id:=nearby(p)
		if id>=0: seize(p,id)
		return
	if p.utility_wait>0: return
	var start:Vector3=p.center()+Vector3.UP*.38
	var dir:Vector3=start.direction_to(p.aim_target)
	if cmd.get("grenade",false) and p.grenades>0:
		p.grenades-=1
		launch(p,start,dir*21.0+Vector3.UP*5.3+p.velocity*.35,"grenade")
	elif cmd.get("bomb",false) and p.armed:
		for shot in game.shots.duplicate():
			if shot.kind=="bomb" and shot.owner==p:
				detonate(shot)
				break
		p.armed=false
	elif cmd.get("bomb",false) and p.bombs>0:
		p.bombs-=1
		p.armed=true
		launch(p,start,dir*17.0+Vector3.UP*2.6+p.velocity*.35,"bomb")
	else:
		return
	p.spawn_lock=0
	p.utility_wait=.42
	p.sound("rack",.79)

func seize(p,id:int) -> void:
	p.carrying=id
	p.reload_time=0
	p.release_trigger=true
	p.emote_time=0
	var at:Vector3
	if id>=PLAYER:
		var victim=game.fighters[id-PLAYER]
		at=victim.center()
		victim.held_by=p.seat
		victim.held_time=2.6
		victim.blame(p)
		victim.velocity=Vector3.ZERO
		if p==game.player: game.event("GOT  "+victim.callsign)
		if victim==game.player: game.event("GRABBED!  MASH JUMP")
	else:
		var obj=props[id]
		at=obj.node.position
		obj.holder=p.seat
		obj.pull=0.0
		obj.from=at
		obj.node.freeze=true
		obj.node.collision_layer=0
		changed(obj)
	yank(p,at)
	game.net.broadcast("yank",[p.seat,at,id])

func yank(p,at:Vector3) -> void:
	var hand:Vector3=p.rig.palms_at()
	for i in 3: game.vfx.bolt(hand,at,Color("6fd8ff"),.1-.02*i,.2+.05*i,.8)
	game.vfx.zap_burst(at,Color("8fe3ff"),1.1)
	p.sound("zap",randf_range(.94,1.08))

func drop(p,push:bool) -> void:
	var id:int=p.carrying
	p.carrying=-1
	p.release_trigger=true
	p.cooldown=.18
	p.utility_wait=.42
	if push:
		p.spawn_lock=0
		p.sound("whoosh",randf_range(.92,1.08))
	else: p.sound("click",.76)
	if id>=PLAYER:
		var victim=game.fighters[id-PLAYER]
		victim.held_by=-1
		if not victim.alive(): return
		if push:
			var way:Vector3=victim.center().direction_to(p.aim_target)
			victim.spill_time=0
			victim.blame(p)
			victim.tumble(way,1.25,24.0)
			victim.velocity+=Vector3.UP*(way.y*24.0+2.0)+p.velocity*.4
			victim.flung=1.3
			game.vfx.zap_burst(victim.center(),Color("8fe3ff"),1.4)
		return
	var prop=props[id]
	prop.holder=-1
	prop.source=p.seat
	prop.time=0
	prop.tag={}
	prop.air=push
	prop.moving=true
	prop.node.collision_layer=8
	prop.node.freeze=false
	prop.node.sleeping=false
	var at:Vector3=prop.node.position
	prop.v=at.direction_to(p.aim_target)*THROW[prop.kind]+Vector3.UP*2.4+p.velocity*.4 if push else p.velocity*.6+Vector3.UP
	prop.node.linear_velocity=prop.v
	prop.node.angular_velocity=p.basis.x*-9.0 if push else Vector3.ZERO
	prop.at=at
	if push:
		game.vfx.zap_burst(at,Color("8fe3ff"),.8)
		if prop.kind==6: p.sound("quack")
	changed(prop)

func free_captive(victim) -> void:
	if victim.held_by<0: return
	var holder=game.fighters[victim.held_by]
	victim.held_by=-1
	victim.held_time=0
	if holder.carrying==PLAYER+victim.seat:
		holder.carrying=-1
		holder.release_trigger=true
	if victim.alive():
		victim.velocity=holder.basis.z*-4.0+Vector3.UP*7.0
		victim.spill_time=minf(victim.spill_time,.15)

func touched(body: RigidBody3D, p) -> void:
	var prop=props[body.get_meta("prop")] if body.has_meta("prop") else null
	if prop==null: return
	prop.source=p.seat
	if prop.kind==6: p.sound("quack",randf_range(.9,1.2))
	elif prop.kind==5: p.sound("boing",1.3)

func row(prop) -> Array:
	return [prop.id,prop.node.position,prop.node.quaternion,prop.holder,prop.air,prop.gone]

func changed(prop) -> void:
	game.net.broadcast("crate",row(prop))

func read_prop(data:Array) -> void:
	var obj=props[data[0]]
	var back:bool=obj.gone and not data[5]
	obj.at=data[1]
	obj.turn=data[2]
	if obj.holder<0 and data[3]>=0:
		obj.pull=0.0
		obj.from=obj.node.position
	obj.holder=data[3]
	obj.air=data[4]
	if data[5] and not obj.gone: debris(obj)
	obj.gone=data[5]
	obj.node.visible=not obj.gone
	obj.node.collision_layer=0 if obj.gone or obj.holder>=0 else 8
	if back:
		obj.node.position=obj.at
		obj.node.reset_physics_interpolation()

func history() -> Array:
	var rows:=[]
	for obj in props: rows.append(row(obj))
	var timers:=[]
	for item in supplies: timers.append(item.wait)
	return [rows,timers]

func restore(data:Array) -> void:
	if data.is_empty():return
	for entry in data[0]:
		read_prop(entry)
		props[entry[0]].node.position=entry[1]
	for i in supplies.size():
		supplies[i].wait=data[1][i]
		supplies[i].node.visible=supplies[i].wait<=0

# --------------------------------------------------------------- simulation

## Where a held thing floats in front of its owner.
func grip(p,r:float) -> Vector3:
	var a:Vector3=p.center()+Vector3.UP*.19
	var forward:Vector3=-p.basis.z.rotated(p.basis.x,p.pitch)
	var offset:Vector3=forward*(.66+r)+p.basis.x*.19*p.side
	var stop:Dictionary=p.ray(a,a+offset+forward*r,4)
	var at:Vector3=a+offset if not stop else a+offset.normalized()*maxf(.06,a.distance_to(stop.position)-r-.08)
	at.y=maxf(at.y,p.position.y+r+.05)
	return at

func hold_all(dt:float) -> void:
	for p in game.fighters:
		if p.carrying<0: continue
		if p.carrying>=PLAYER:
			var victim=game.fighters[p.carrying-PLAYER]
			if victim.held_by!=p.seat or not victim.alive():
				p.carrying=-1
				continue
			var goal: Vector3=grip(p,.85)-Vector3.UP*victim.hitbox.position.y
			victim.position=victim.position.lerp(goal,1.0-exp(-dt*22.0))
			victim.velocity=Vector3.ZERO
			victim.spill_time=maxf(victim.spill_time,.22)
			victim.spill_length=maxf(victim.spill_length,.5)
			victim.slip_lock=.9
		else:
			var obj=props[p.carrying]
			obj.pull=minf(1.0,obj.pull+dt*5.2)
			var ease:float=obj.pull*obj.pull*(3.0-2.0*obj.pull)
			var at:=grip(p,obj.r)
			var swirl:Vector3=Vector3.UP*sin(ease*PI)*obj.from.distance_to(at)*.16
			obj.node.position=obj.from.lerp(at,ease)+swirl
			obj.node.rotation=Vector3(0,p.rotation.y+(1.0-ease)*9.0,0)
			obj.at=obj.node.position

func tick_prop(obj,dt:float) -> void:
	var body:RigidBody3D=obj.node
	if obj.gone:
		if obj.back>0:
			obj.back-=dt
			if obj.back<=0:
				obj.gone=false
				obj.hp=3
				obj.source=-1
				place(obj,obj.home)
				body.collision_layer=8
				body.show()
				game.vfx.zap_burst(obj.home,Color("ffe27a"),.8)
				changed(obj)
		return
	if obj.holder>=0: return
	if body.freeze: return
	var at:=body.position
	var v:=body.linear_velocity
	body.gravity_scale=2.1*game.party.gravity
	if at.y<game.pier.kill_y:
		game.vfx.splash(at,game.pier.splash_tint,2.4)
		lose(obj,1.0 if obj.kind==GOLDEN else 6.0)
		return
	var pace:=v.length()
	if obj.air or pace>6.5:
		sweep(obj,obj.at,at,v)
		if obj.gone: return
	if obj.air:
		obj.time+=dt
		var jolt:Vector3=v-obj.v+Vector3.UP*2.1*9.8*dt
		if jolt.length()>6.0: strike(obj,jolt.normalized())
		if obj.gone: return
		if pace<3.4 or obj.time>7:
			obj.air=false
			changed(obj)
	obj.v=body.linear_velocity
	obj.at=at
	var moving:=not body.sleeping and (pace>.12 or body.angular_velocity.length()>.2)
	if obj.moving and not moving:
		obj.moving=false
		changed(obj)
	elif moving: obj.moving=true

## Hit test against fighters along the path travelled this tick.
func sweep(obj,a:Vector3,b:Vector3,v:Vector3) -> void:
	for f in game.fighters:
		if not f.alive() or f.spawn_lock>0: continue
		if f.seat==obj.source and obj.time<.45: continue
		if game.age-obj.tag.get(f.seat,-9.0)<.7: continue
		var spine:Vector3=f.center()
		var near:Vector3=Geometry3D.get_closest_point_to_segment(spine,a,b) if a!=b else b
		var gap:=near-spine
		if absf(gap.y)>obj.r+f.hitbox.shape.height*.5 or Vector2(gap.x,gap.z).length()>obj.r+.42: continue
		var relative:Vector3=v-f.velocity
		if relative.length()<5.5 or relative.dot(near.direction_to(spine))<1.0: continue
		obj.tag[f.seat]=game.age
		var owner=game.fighters[obj.source] if obj.source>=0 and obj.source<game.fighters.size() else game.party.nature
		var way:=v.slide(Vector3.UP).normalized()
		f.sound("bonk",randf_range(.86,1.1))
		if obj.kind==6: f.sound("quack")
		if obj.air and obj.kind!=5:
			f.take_hit(owner,HURT[obj.kind],way,false,near,clampf(v.length()*.55,7.4,16.0))
		elif f.slip_lock<=0 and f.big<=0:
			f.upend(owner,way,.95,clampf(v.length()*.8,8.0,20.0))
			if obj.kind==5: f.velocity.y=maxf(f.velocity.y,8.5)
		obj.node.linear_velocity=v*.45+Vector3.UP*2.0
		obj.v=obj.node.linear_velocity
		if obj.air and obj.kind in [0,1,3]:
			smash(obj,owner)
			return

func strike(obj,normal:Vector3) -> void:
	var owner=game.fighters[obj.source] if obj.source>=0 else game.party.nature
	var from:Vector3=obj.at
	var query:=PhysicsRayQueryParameters3D.create(from,from+obj.v.normalized()*2.2,4|8,[obj.node.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if hit: hit_cover(owner,hit,6)
	if obj.kind in [0,1,3]:
		smash(obj,owner)
		return
	game.vfx.dust(obj.node.position-normal*obj.r,normal,4)
	game.sound.at(["","","thump","","boing","boing","quack","thump"][obj.kind],from,game.player.position)
	if obj.kind==4:
		obj.hp-=1
		if obj.hp<=0: smash(obj,owner)

func lose(obj,time:float) -> void:
	obj.gone=true
	obj.air=false
	obj.back=time
	obj.node.hide()
	obj.node.freeze=true
	obj.node.collision_layer=0
	changed(obj)

func smash(obj,owner) -> void:
	if obj.gone or obj.kind==GOLDEN:return
	var at:Vector3=obj.node.position
	debris(obj)
	lose(obj,17.0)
	if obj.kind==0: explode(owner,at,5.9,3)
	elif obj.kind==3: splash(owner,at)

func debris(obj) -> void:
	var at:Vector3=obj.node.position
	if obj.kind==1:
		game.vfx.rubble(at,Vector3.ONE*.8,[Color("b0683c"),Color("f0b970"),Color("ffd92e")],8,obj.v*.3)
		game.sound.at("smash",at,game.player.position,1.2)
	elif obj.kind==4:
		game.vfx.splash(at,Color("ff2b52"),2.6)
		game.sound.at("splash",at,game.player.position,1.4)
	elif obj.kind!=GOLDEN: game.burst(at,Art.GOLD,6)

func hit_cover(owner,hit:Dictionary,power:int) -> void:
	var obstacle=hit.collider
	if obstacle.has_meta("panel"):
		game.pier.damage(obstacle.get_meta("panel"),power,-hit.normal*3.0)
	elif obstacle.has_meta("prop"):
		var obj=props[obstacle.get_meta("prop")]
		if obj.gone or obj.holder>=0: return
		kick(obj,-hit.normal*(3.0+2.0*power)+Vector3.UP*1.4)
		obj.source=owner.seat
		obj.hp-=power
		if obj.hp<=0 and obj.kind in [0,1,3,4]:smash(obj,owner)

## Shove a prop awake.
func kick(obj,v:Vector3) -> void:
	if obj.gone or obj.holder>=0: return
	obj.node.freeze=false
	obj.node.sleeping=false
	obj.node.linear_velocity+=v
	obj.node.angular_velocity+=Vector3(v.z,0,-v.x)*.8
	obj.moving=true

# ---------------------------------------------------------------- ordnance

func ammo_model(kind:String) -> Node3D:
	var shell:=Art.group(self)
	if kind=="rocket":
		Guns.bunch(shell,.76)
	elif kind=="bomb":
		Art.finish(Art.bevel(shell,Vector3.ZERO,Vector3(.44,.242,.45),Guns.STEEL),Art.METAL)
		Art.box(shell,Vector3.UP*.128,Vector3(.414,.069,.23),Guns.GOLD)
		Art.finish(Art.oval(shell,Vector3.UP*.164,Vector3.ONE*.116,Color("ff3f14")),Art.GLOW)
	elif kind=="fruit":
		Art.finish(Art.oval(shell,Vector3.ZERO,Vector3.ONE*1.25,Color("ff3158")),Art.GLOSS)
		Art.disc(shell,Vector3.UP*.62,.3,.34,Color("5fbf45"),.2)
	else:
		Art.finish(Art.oval(shell,Vector3.ZERO,Vector3(.295,.394,.295),Guns.GOLD if kind=="juice" else Color("a9d62f")),Art.GLOSS)
		Art.disc(shell,Vector3.ZERO,.303,.094,Color("ff9429") if kind!="juice" else Art.CREAM)
		Art.disc(shell,Vector3.UP*.209,.098,.153,Guns.BROWN)
		Art.ring(shell,Vector3.UP*.28,.124,.036,Art.CREAM).rotation.x=PI/2
	Art.bake(shell,[],"ammo"+kind)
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
	var timer:float=[3.5,1.72,32,.99,1.26,6.0][TYPES.find(kind)]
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
		shot.speed.y-=dt*(10.0 if shot.kind=="juice" else 19.0)*game.party.gravity
	var node:Node3D=shot.node
	var a:=node.position
	var b:Vector3=a+shot.speed*dt
	var skip:Array[RID]=[]
	if shot.owner is CollisionObject3D: skip.append(shot.owner.get_rid())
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
	if b.y<game.pier.kill_y-4:
		game.shots.erase(shot)
		node.queue_free()
		if shot.kind=="bomb": shot.owner.armed=false

func detonate(shot) -> void:
	game.shots.erase(shot)
	var at:Vector3=shot.node.position
	shot.node.queue_free()
	if shot.kind=="bomb": shot.owner.armed=false
	if shot.kind=="juice":
		splash(shot.owner,at)
		return
	var size:float={"rocket":4.8,"bomb":7.3,"grenade":5.7,"shell":5.1,"fruit":3.6}[shot.kind]
	explode(shot.owner,at,size,{"bomb":4,"fruit":1}.get(shot.kind,3))

func splash(owner,at:Vector3) -> void:
	for i in 10:
		var pos:Vector3=at+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/9)*(1.48 if i<9 else 0)
		var h:Dictionary=game.player.ray(pos+Vector3.UP*.44,pos+Vector3.DOWN*5.0,4)
		if h and h.normal.y>.6 and owner.seat>=0: game.slick(owner,h.position)
	for f in game.fighters:
		if f!=owner and f.center().distance_to(at)<2.35 and not f.ray(at,f.center(),4):
			f.take_hit(owner,1,at.direction_to(f.center()),false)
	blast_effect(at,.76,game.trails.shade(owner))
	game.net.broadcast("blast",[at,.76,game.trails.shade(owner)])

func explode(owner,at:Vector3,radius:float,power:int) -> void:
	blast_effect(at,radius)
	game.net.broadcast("blast",[at,radius,Color("ff9a35")])
	for piece in game.pier.pieces:
		if piece.hp<=0: continue
		var wall:Vector3=piece.wall.position
		var delta:Vector3=(at-wall).abs()-piece.size*.5
		var gap:=delta.max(Vector3.ZERO).length()
		if gap<radius:
			var strength:=ceili((1.0-gap/radius)*power*5.85)
			game.pier.damage(piece.wall.get_meta("panel"),strength,at.direction_to(wall)*7.0)
	for rival in game.fighters:
		if not rival.alive(): continue
		var distance:float=at.distance_to(rival.center())
		if distance>=radius or rival.ray(at,rival.center(),4): continue
		var dir:Vector3=at.direction_to(rival.center())
		var near:=1.0-distance/radius
		if rival==owner:
			# Your own blast is a trampoline, not a punishment.
			rival.velocity+=dir*(5.0+13.0*near)
			rival.velocity.y=maxf(rival.velocity.y,8.0+6.0*near)
			rival.floor_snap_length=0
			rival.coyote=0
			continue
		rival.take_hit(owner,ceili(power*near),dir,false,Vector3.INF,7.4+9.0*near)
		if rival.alive() and rival.spill_time>0: rival.velocity.y=maxf(rival.velocity.y,4.0+7.0*near)
	for prop in props:
		if prop.gone or prop.holder>=0: continue
		var distance:float=prop.node.position.distance_to(at)
		if distance>radius*1.5: continue
		prop.source=owner.seat
		if distance<radius*.79 and prop.kind in [0,3] or distance<radius*.4 and prop.kind==1: smash(prop,owner)
		else: kick(prop,at.direction_to(prop.node.position)*(20.0*(1.0-distance/(radius*1.5)))+Vector3.UP*6.0)

func blast_effect(at:Vector3,radius:float,tint:=Color("ff9a35")) -> void:
	if radius<2:
		game.vfx.splash(at,tint,2.4)
		game.sound.at("splash",at,game.player.position,1.25)
		return
	game.vfx.explode(at,radius,tint)
	game.sound.at("boom",at,game.player.position,randf_range(.92,1.08))
	game.player.shake=maxf(game.player.shake,.11*clampf(1-at.distance_to(game.player.position)/24,0,1))

func collected(id:int,seat:int) -> void:
	var item=supplies[id]
	item.wait=14.0
	item.node.hide()
	game.vfx.zap_burst(item.pos+Vector3.UP,PALETTE[item.kind],.8)
	if game.player.seat==seat:
		game.event(ITEMS[item.kind])
		game.sound.play("magic",1.25)

func tick(dt:float) -> void:
	hold_all(dt)
	for obj in props: tick_prop(obj,dt)
	for shot in game.shots.duplicate():
		if not game.playing(): return
		tick_shot(shot,dt)
	for i in supplies.size():
		var item=supplies[i]
		if item.wait>0: continue
		for f in game.fighters:
			if not f.alive() or f.position.distance_squared_to(item.pos)>2.2: continue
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
	var own:=mine()
	var models:Array=game.shots.map(func(shot):return shot.node) if own else mirrors.values()
	for node in models:
		var ring=node.get_node_or_null("Fuse")
		if ring:
			ring.scale=Vector3(glow,.42,glow)
			ring.global_basis=Basis.IDENTITY.scaled(ring.scale)
		elif fmod(game.age,.034)<dt:
			game.vfx.emit(node.position,Vector3(randf_range(-.5,.5),.4,randf_range(-.5,.5)),Color("fff0d8a0"),.3,.55,{"shape":0,"end":.9,"drag":2.0})
			game.vfx.emit(node.position,Vector3.ZERO,Color("ffb347"),.34,.16,{"glow":2.0,"end":.05})
	for item in supplies:
		if item.wait>0:
			item.wait-=dt
			if item.wait<=0: item.node.show()
		item.item.rotation.y=game.age*1.84
		item.item.position.y=.86+.09*sin(game.age*3.07)
	if not own:
		for obj in props:
			if obj.gone: continue
			var node:RigidBody3D=obj.node
			if node.position.distance_squared_to(obj.at)>.0001 or not node.quaternion.is_equal_approx(obj.turn):
				node.position=node.position.lerp(obj.at,1.0-exp(-dt*30))
				node.quaternion=node.quaternion.slerp(obj.turn,1.0-exp(-dt*30)).normalized()
	# Live arcs run from the glove to whatever it is holding.
	for p in game.fighters:
		var id:String="hold%d"%p.seat
		if p.carrying>=0 and p.alive():
			var target:Vector3=game.fighters[p.carrying-PLAYER].center() if p.carrying>=PLAYER else props[p.carrying].node.position
			game.vfx.tether(id,p.rig.palms_at(),target,Color("ffd34d") if p.carrying<PLAYER and props[p.carrying].kind==GOLDEN else Color("6fd8ff"),.05,.3)
		else: game.vfx.drop_tether(id)

# Projectiles are transient and identified by serial. Reliable crate updates
# handle pickups, breaks and final resting poses even if the last frame drops.
func pack_motion() -> PackedFloat32Array:
	var state:=PackedFloat32Array()
	for shot in game.shots:
		var pos:Vector3=shot.node.position
		state.append_array(PackedFloat32Array([shot.id,TYPES.find(shot.kind),pos.x,pos.y,pos.z,0,0,0,1]))
	for prop in props:
		if state.size()>=270: break
		if not prop.gone and (prop.moving or prop.holder>=0):
			var at:Vector3=prop.node.position
			var q:Quaternion=prop.node.quaternion
			state.append_array(PackedFloat32Array([-1-prop.id,0,at.x,at.y,at.z,q.x,q.y,q.z,q.w]))
	return state

func unpack_motion(state:PackedFloat32Array) -> void:
	var seen:={}
	for i in range(0,state.size()-8,9):
		var id:=int(state[i])
		var pos:=Vector3(state[i+2],state[i+3],state[i+4])
		if id<0:
			props[-id-1].at=pos
			props[-id-1].turn=Quaternion(state[i+5],state[i+6],state[i+7],state[i+8]).normalized()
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
