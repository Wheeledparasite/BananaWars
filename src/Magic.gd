## Spells. Orbs hand out a random one, weighted so whoever is losing gets the
## good stuff. The host resolves every cast; clients replay the visuals.
extends Node3D
const Art:=preload("res://src/Art.gd")
enum { THUNDER, VORTEX, GIANT, COMET, WAVE, MOON, SWAP }
const NAMES:=["THUNDERPEEL","BLACK HOLE SMOOTHIE","BIG BANANA","COMET SLIDE","JUICE TSUNAMI","MOON JUICE","SWITCHEROO"]
const HINTS:=["Chain lightning. Aim near somebody.","Drags everyone in, then pops.","Nine seconds of being the problem.","Rocket slide. Touch people.","A wall of juice. Mind the edge.","Float for ten seconds.","Trade places. Best while falling."]
const TINTS:=[Color("7ad7ff"),Color("b06bff"),Color("ffd92e"),Color("ff8a2a"),Color("5dffb0"),Color("cfd8ff"),Color("ff6fc4")]
const LEADING:=[.5,.5,.3,1.2,1.2,1.6,1.3]
const TRAILING:=[1.8,1.6,1.8,1.1,1.0,.4,1.0]
@onready var game=get_parent()
var orbs:=[]
var holes:=[]
var waves:=[]

func build() -> void:
	for orb in orbs: orb.node.queue_free()
	orbs.clear()
	for at in game.pier.orb_list:
		var root:=Art.group(self,at)
		Art.finish(Art.ring(root,Vector3.UP*.07,.8,.07,Color("d9a6ff")),Art.GLOW)
		var ball:=Art.group(root,Vector3.UP*1.35)
		Art.finish(Art.oval(ball,Vector3.ZERO,Vector3.ONE*.5,Color("fff3a8")),Art.GLOW)
		for i in 3:
			var hoop:=Art.ring(ball,Vector3.ZERO,.62,.075,[Color("7ad7ff"),Color("ff8adf"),Color("ffd92e")][i],false)
			hoop.rotation=Vector3(i*1.05,0,i*.9)
			Art.finish(hoop,Art.GILT)
		for i in 6:
			var a:=TAU*i/6.0
			Art.finish(Art.oval(ball,Vector3(cos(a),sin(i*2.0)*.4,sin(a))*.62,Vector3.ONE*.13,Color.from_hsv(i/6.0,.6,1.0)),Art.GLOW)
		Art.bake(root,[ball],"orbstand")
		Art.bake(ball,[],"orb")
		orbs.append({"node":root,"ball":ball,"pos":at,"wait":0.0})

func reset() -> void:
	for hole in holes: hole.node.queue_free()
	holes.clear()
	for wave in waves: wave.node.queue_free()
	waves.clear()
	for orb in orbs:
		orb.wait=0
		orb.node.show()
	for f in game.fighters:
		f.spell=-1
		f.spell_roll=0
		lose(f)

func lose(f) -> void:
	f.big=0
	f.comet=0
	f.moon=0

func pick(f) -> int:
	var table:Array=game.standings()
	var rank:float=table.find(f)/maxf(1,table.size()-1)
	var total:=0.0
	var odds:=[]
	for i in NAMES.size():
		odds.append(lerpf(LEADING[i],TRAILING[i],rank))
		total+=odds[i]
	var roll:=randf()*total
	for i in NAMES.size():
		roll-=odds[i]
		if roll<=0: return i
	return SWAP

func taken(id:int,seat:int) -> void:
	orbs[id].wait=9.0
	orbs[id].node.hide()
	game.vfx.zap_burst(orbs[id].pos+Vector3.UP*1.3,Color("e2a8ff"),1.4)
	game.vfx.confetti(orbs[id].pos+Vector3.UP*1.3,14)
	game.sound.at("magic",orbs[id].pos,game.player.position,1.0,seat==game.player.seat)

func tick(dt:float) -> void:
	for i in orbs.size():
		if orbs[i].wait>0: continue
		for f in game.fighters:
			if not f.alive() or f.spell>=0 or f.spell_roll>0: continue
			if f.center().distance_squared_to(orbs[i].pos+Vector3.UP*1.3)>4.4: continue
			f.spell_roll=1.15
			taken(i,f.seat)
			game.net.broadcast("orb",[i,f.seat])
			break
	for f in game.fighters:
		if f.spell_roll>0:
			f.spell_roll-=dt
			if f.spell_roll<=0:
				f.spell_roll=0
				f.spell=pick(f)
				if f==game.player: game.sound.play("magic",1.5)
	for hole in holes:
		if hole.time>.4: suck(hole,dt)
	for wave in waves: crash(wave)
	render(dt)

func render(dt:float) -> void:
	for orb in orbs:
		if orb.wait>0:
			orb.wait-=dt
			if orb.wait<=0: orb.node.show()
			continue
		orb.ball.rotation=Vector3(game.age*.9,game.age*1.7,0)
		orb.ball.position.y=1.35+.12*sin(game.age*2.3+orb.pos.x)
		if fmod(game.age+orb.pos.x*.13,.9)<dt and orb.pos.distance_squared_to(game.player.position)<1600:
			var a:Vector3=orb.pos+Vector3.UP*1.35
			game.vfx.bolt(a,a+game.vfx.scatter()*randf_range(.7,1.2),Color("c99bff"),.03,.14,.6)
	for hole in holes.duplicate():
		hole.time+=dt
		var fly:=smoothstep(0.0,.4,hole.time)
		var at:Vector3=hole.from.lerp(hole.at,fly)
		hole.node.position=at
		var size:float=1.5*fly*(1.0+.09*sin(hole.time*23.0))*(1.0-smoothstep(3.25,3.45,hole.time))
		hole.node.scale=Vector3.ONE*maxf(size,.01)
		hole.node.rotation.y+=dt*7.0
		if hole.time>.4:
			for i in 2:
				var way:Vector3=game.vfx.scatter()
				way.y*=.4
				game.vfx.emit(at+way*randf_range(4,9),-way*15.0+Vector3.UP.cross(way)*7.0,TINTS[randi()%7],.16,.4,{"stretch":2.2,"glow":1.6,"end":.02})
			if fmod(hole.time,.16)<dt: game.vfx.bolt(at,at+game.vfx.scatter()*randf_range(2,4),Color("b06bff"),.06,.16,.7)
		if hole.time>=3.45:
			holes.erase(hole)
			hole.node.queue_free()
			game.vfx.zap_burst(at,Color("b06bff"),2.6)
			if game.cargo.mine(): game.cargo.explode(hole.owner,at,7.0,2)
	for wave in waves.duplicate():
		wave.time+=dt
		var far:float=wave.time*23.0
		var wide:=2.0+far*.28
		var lift:=PackedFloat32Array()
		var front:Vector3=wave.from+wave.way*far
		var across:Vector3=wave.way.cross(Vector3.UP)
		for i in 5:
			var foot:float=surface(front+across*wide*(i*.5-1.0),wave)
			if i==0: front.y=foot
			lift.append(foot-front.y)
			var side:float=clampf(i*.5-1.0+randf_range(-.25,.25),-1,1)*wide
			var at:=Vector3(front.x+across.x*side,foot+randf_range(.4,2.2)*(1.0-absf(side)/wide),front.z+across.z*side)
			game.vfx.emit(at,wave.way*11.0+Vector3.UP*randf_range(4,9),wave.tint.lightened(randf()*.4),randf_range(.5,1.0),randf_range(.4,.7),{"fall":17.0,"end":.1,"floor":foot-.1})
		wave.node.position=front
		var paint:ShaderMaterial=wave.node.material_override
		paint.set_shader_parameter("lift",lift)
		paint.set_shader_parameter("wide",wide)
		paint.set_shader_parameter("height",2.7*smoothstep(0.0,.16,wave.time)*(1.0-smoothstep(.95,1.15,wave.time)))
		if wave.time>1.15:
			waves.erase(wave)
			wave.node.queue_free()

## The curl shared by every tsunami: up the back, over the lip and down inside.
static var curl:ArrayMesh
func breaker(way:Vector3,tint:Color) -> MeshInstance3D:
	if curl==null:
		var side:=PackedVector2Array([Vector2(1.5,0),Vector2(1.05,.16),Vector2(.68,.42),Vector2(.36,.72),Vector2(.02,.94),Vector2(-.34,1.0),Vector2(-.62,.9),Vector2(-.74,.72),Vector2(-.6,.66),Vector2(-.36,.72),Vector2(-.14,.6),Vector2(-.06,.34),Vector2(-.2,.1),Vector2(-.5,0)])
		var tool:=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 33:
			for k in side.size():
				var run:Vector2=side[mini(k+1,side.size()-1)]-side[maxi(k-1,0)]
				tool.set_normal(Vector3(0,-run.x,run.y).normalized())
				tool.set_uv(Vector2(i/16.0-1.0,float(k)/(side.size()-1)))
				tool.add_vertex(Vector3(i/16.0-1.0,side[k].y,side[k].x))
		var n:=side.size()
		for i in 32:
			for k in n-1:
				for j in [i*n+k,i*n+k+1,i*n+n+k,i*n+n+k,i*n+k+1,i*n+n+k+1]: tool.add_index(j)
		curl=tool.commit()
	var node:=MeshInstance3D.new()
	node.mesh=curl
	node.extra_cull_margin=16
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://src/shaders/wave.gdshader")
	paint.set_shader_parameter("tint",tint)
	paint.set_shader_parameter("height",0.0)
	node.material_override=paint
	game.add_child(node)
	node.basis=Basis.looking_at(way)
	return node

func surface(at:Vector3,wave) -> float:
	var hit:Dictionary=game.player.ray(at+Vector3.UP*7,at+Vector3.DOWN*9,4)
	if hit: wave.y=hit.position.y
	return wave.y

# ----------------------------------------------------------------- casting

## The rival closest to the crosshair, within reach.
func aimed(f,reach:float,width:float) -> Object:
	var eye:Vector3=f.center()
	var look:Vector3=eye.direction_to(f.aim_target)
	var best:=width
	var found=null
	for rival in game.fighters:
		if rival==f or not rival.alive() or rival.spawn_lock>0: continue
		var gap:Vector3=rival.center()-eye
		if gap.length()>reach: continue
		var off:=1.0-gap.normalized().dot(look)
		if off<best and not f.ray(eye,rival.center(),4):
			best=off
			found=rival
	return found

func cast(f) -> void:
	if f.spell<0 or f.spell_roll>0 or not f.alive(): return
	var kind:int=f.spell
	if f.spill_time>0 and kind!=SWAP: return
	var a:Vector3=f.rig.palms_at()
	var b:Vector3=f.aim_target
	var extra:=[]
	match kind:
		THUNDER:
			var struck:=[]
			var next=aimed(f,46.0,.09)
			while next!=null and struck.size()<4:
				struck.append(next)
				extra.append(next.center())
				var from:Vector3=next.center()
				next=null
				var best:=13.0
				for rival in game.fighters:
					if rival==f or struck.has(rival) or not rival.alive(): continue
					var gap:float=from.distance_to(rival.center())
					if gap<best:
						best=gap
						next=rival
			if extra.is_empty(): extra.append(b if a.distance_to(b)<60 else a+a.direction_to(b)*46)
			play(kind,f.seat,a,b,extra)
			for i in struck.size():
				struck[i].take_hit(f,2 if i==0 else 1,a.direction_to(struck[i].center()),i==0,Vector3.INF,12.0)
				if struck[i].alive(): struck[i].velocity.y=maxf(struck[i].velocity.y,8.0)
			if struck.is_empty(): game.cargo.explode(f,extra[0],4.0,2)
		VORTEX:
			var way:=a.direction_to(b)
			b=a+way*minf(a.distance_to(b)-.8,17.0)+Vector3.UP*.6
			play(kind,f.seat,a,b,extra)
		GIANT:
			f.big=9.0
			f.velocity.y=maxf(f.velocity.y,6.0)
			play(kind,f.seat,f.center(),b,extra)
		COMET:
			f.comet=4.2
			play(kind,f.seat,f.center(),b,extra)
		WAVE:
			b=(-f.basis.z).normalized()
			play(kind,f.seat,f.position+b*1.5,b,extra)
		MOON:
			f.moon=10.0
			f.velocity.y=maxf(f.velocity.y,9.0)
			play(kind,f.seat,f.center(),b,extra)
		SWAP:
			var mate=aimed(f,90.0,.12)
			if mate==null:
				# No line of sight needed when you are desperate.
				var best:=INF
				for rival in game.fighters:
					if rival==f or not rival.alive() or rival.spawn_lock>0 or rival.held_by>=0: continue
					var gap:float=f.position.distance_to(rival.position)
					if gap<best and gap<60:
						best=gap
						mate=rival
			if mate==null or mate.held_by>=0: return
			play(kind,f.seat,f.center(),mate.center(),extra)
			a=f.center()
			b=mate.center()
			var spot:Vector3=f.position
			var speed:Vector3=f.velocity
			f.position=mate.position+Vector3.UP*.05
			f.velocity=mate.velocity
			f.rail=-1
			mate.rail=-1
			mate.position=spot+Vector3.UP*.05
			mate.velocity=speed
			mate.blame(f)
			for one in [f,mate]:
				one.eye_y=INF
				one.reset_physics_interpolation()
			if f==game.player: game.event("SWAPPED WITH  "+mate.callsign)
			elif mate==game.player: game.event("SWITCHEROO!  THANKS, "+f.callsign)
	f.spell=-1
	f.spawn_lock=0
	game.net.broadcast("magic",[kind,f.seat,a,b,extra])

## The show. Runs on every machine.
func play(kind:int,seat:int,a:Vector3,b:Vector3,extra:Array) -> void:
	var owner=game.fighters[seat]
	var tint:Color=TINTS[kind]
	match kind:
		THUNDER:
			var from:=a
			for at in extra:
				for i in 3: game.vfx.bolt(from,at,tint,.16-.035*i,.34+.06*i,.9)
				game.vfx.bolt(at+Vector3(randf_range(-5,5),32,randf_range(-5,5)),at,Color("dff5ff"),.3,.42,1.4)
				game.vfx.zap_burst(at,tint,2.2)
				game.vfx.hoop(at-Vector3.UP,tint,5.0,.4)
				from=at
			if extra[0].distance_to(game.player.position)<45: game.party.blink(Color("d5f1ff"),.24)
			game.sound.at("thunder",extra[0],game.player.position,randf_range(.92,1.08))
		VORTEX:
			var node:=Art.group(self,a)
			Art.finish(Art.oval(node,Vector3.ZERO,Vector3.ONE,Color("150a26")),Art.GLOSS)
			for i in 3:
				var hoop:=Art.ring(node,Vector3.ZERO,.78+.26*i,.09,[Color("b06bff"),Color("ff6fc4"),Color("ffd92e")][i])
				hoop.rotation=Vector3(.35*i,0,.25+.3*i)
				Art.finish(hoop,Art.GLOW)
			Art.bake(node,[],"hole")
			holes.append({"node":node,"from":a,"at":b,"time":0.0,"owner":owner})
			game.sound.at("magic",a,game.player.position,.6)
		WAVE:
			waves.append({"from":a,"way":b,"time":0.0,"owner":owner,"tint":game.trails.shade(owner),"y":a.y,"hit":[],"laid":0.0,"node":breaker(b,game.trails.shade(owner))})
			game.sound.at("splash",a,game.player.position,.7)
		SWAP:
			for at in [a,b]:
				game.vfx.zap_burst(at,tint,2.0)
				game.vfx.confetti(at,24)
				game.vfx.hoop(at-Vector3.UP,tint,3.2,.35)
			game.vfx.bolt(a,b,tint,.12,.4,1.2)
			game.sound.at("whoosh",a,game.player.position,1.4,owner==game.player)
			game.sound.at("whoosh",b,game.player.position,.8)
		_:
			game.vfx.zap_burst(a,tint,2.4)
			game.vfx.hoop(a-Vector3.UP,tint,4.0,.4)
			game.sound.at("magic",a,game.player.position,[1,1,.55,1.3,1,1.1][kind])
			if kind==COMET: game.sound.at("whoosh",a,game.player.position,.7)
	owner.sound("zap",.8)

func suck(hole,dt:float) -> void:
	for f in game.fighters:
		if not f.alive() or f.big>0 or f.spawn_lock>0: continue
		var gap:Vector3=hole.at-f.center()
		var far:=gap.length()
		if far>13.0 or far<.4: continue
		var force:=(1.0-far/14.0)*(26.0 if f==hole.owner else 74.0)
		f.surf=.12
		f.velocity+=(gap/far*force+Vector3.UP.cross(gap/far)*force*.35)*dt
		if f!=hole.owner: f.blame(hole.owner)
		if far<2.2: f.velocity*=1.0-dt*5.0
	for prop in game.cargo.props:
		if prop.gone or prop.holder>=0: continue
		var gap:Vector3=hole.at-prop.node.position
		if gap.length()<14.0:
			prop.source=hole.owner.seat
			game.cargo.kick(prop,(gap.normalized()*58.0+Vector3.UP*18.0)*dt)

func crash(wave) -> void:
	var far:float=wave.time*23.0
	var wide:=2.4+far*.28
	var side:Vector3=wave.way.cross(Vector3.UP)
	if far-wave.laid>1.5:
		wave.laid=far
		for i in range(-2,3):
			var at:Vector3=wave.from+wave.way*far+side*i*wide*.42
			var hit:Dictionary=game.player.ray(at+Vector3.UP*7,at+Vector3.DOWN*9,4)
			if hit and hit.normal.y>.6: game.slick(wave.owner,hit.position,6.0)
	for f in game.fighters:
		if f==wave.owner or not f.alive() or f.spawn_lock>0 or wave.hit.has(f) or f.big>0: continue
		var gap:Vector3=f.position-wave.from
		if absf(gap.dot(wave.way)-far)<1.9 and absf(gap.dot(side))<wide and absf(f.position.y-wave.y)<4.0:
			wave.hit.append(f)
			f.upend(wave.owner,wave.way,1.2,20.0)
			f.velocity.y=maxf(f.velocity.y,7.0)
	for prop in game.cargo.props:
		if prop.gone or prop.holder>=0 or wave.hit.has(prop.id): continue
		var gap:Vector3=prop.node.position-wave.from
		if absf(gap.dot(wave.way)-far)<1.8 and absf(gap.dot(side))<wide:
			wave.hit.append(prop.id)
			prop.source=wave.owner.seat
			game.cargo.kick(prop,wave.way*17.0+Vector3.UP*6.0)

## A giant coming down hard.
func quake(f) -> void:
	game.vfx.hoop(f.position+Vector3.UP*.1,Color("ffe27a"),8.0,.45)
	game.vfx.dust(f.position,Vector3.ZERO,16)
	f.sound("boom",.8)
	game.net.broadcast("blast",[f.position,3.0,Color("ffe27a")])
	for rival in game.fighters:
		if rival==f or not rival.alive() or rival.slip_lock>0 or rival.spawn_lock>0 or rival.big>0: continue
		var gap:Vector3=rival.position-f.position
		if gap.length()<7.5 and rival.is_on_floor():
			rival.upend(f,gap.slide(Vector3.UP).normalized(),.9,12.0)
			rival.velocity.y=maxf(rival.velocity.y,8.0)
	for prop in game.cargo.props:
		if not prop.gone and prop.node.position.distance_to(f.position)<8.0: game.cargo.kick(prop,Vector3.UP*8.0)
