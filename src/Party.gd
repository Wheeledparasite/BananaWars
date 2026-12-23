## Party rules and weather. Three ways to win, plus a chaos event every so often
## so no two minutes play the same.
extends Node3D
const Art:=preload("res://src/Art.gd")
enum { PEEL, BUNCH, HOT }
const TITLES:=["PEEL-OUT","GOLDEN BUNCH","HOT BANANA"]
const BRIEFS:=["First to %d peels wins.","Hold the golden bunch for %d seconds.","Pass it on before it pops. First to %d."]
enum { MOON, FLOOD, GIANTS, STORM, TURBO, THUNDER }
const EVENTS:=["MOON GRAVITY","JUICE FLOOD","GIANT BANANAS","FRUIT STORM","TURBO PEEL","THUNDERSTORM"]
const NOTES:=["Everything floats. Aim higher.","The whole floor is slippery.","Everybody is huge.","Look up.","Everything is faster.","Stay out of the circles."]
const TINTS:=[Color("cfd8ff"),Color("5dffd0"),Color("ffd92e"),Color("ff5577"),Color("ff8a2a"),Color("7ad7ff")]

## Stands in as the attacker when the weather does the hitting.
class Nature:
	var seat:=-1
	var callsign:="THE WEATHER"
	var hitmarker:=0.0
	var critical:=false
	var slips:=0
	var accent:=Color("ff5577")

@onready var game=get_parent()
var nature:=Nature.new()
var gravity:=1.0
var pace:=1.0
var flash:=0.0
var flash_tint:=Color("d5f1ff")
var current:=-1
var left:=0.0
var wait:=26.0
var bag:=[]
var drops:=0.0
var marks:=[]
var holder:=-1
var fuse:=0.0
var pass_wait:=0.0
var lull:=0.0
var beacon:Node3D

func _ready() -> void:
	beacon=Art.group(self)
	for i in 3: Art.finish(Art.disc(beacon,Vector3.UP*i*.5,.9-.22*i,.42,Color("ffd92e"),.2),Art.GLOW)
	beacon.rotation.x=PI
	Art.bake(beacon,[],"beacon")
	beacon.hide()

func reset() -> void:
	settle()
	wait=24.0
	bag.clear()
	marks.clear()
	holder=-1
	fuse=0
	lull=3.0
	flash=0
	beacon.hide()
	for f in game.fighters: f.hot=0

func begin() -> void:
	reset()

func brief() -> String:
	return TITLES[game.rules]+"   /   "+BRIEFS[game.rules]%game.limit()

func blink(tint:Color,power:float) -> void:
	if not game.shaking: power*=.35
	flash_tint=tint
	flash=maxf(flash,power)

func settle() -> void:
	current=-1
	left=0
	gravity=1.0
	pace=1.0
	if game.pier: game.pier.flood(0)

func start(id:int,time:float) -> void:
	settle()
	current=id
	left=time
	match id:
		MOON: gravity=.36
		TURBO: pace=1.4
		GIANTS:
			if game.cargo.mine():
				for f in game.fighters:
					if f.alive(): f.big=time
	game.announce(EVENTS[id],NOTES[id],TINTS[id],2.6)
	blink(TINTS[id],.2)
	game.sound.play("fanfare",.8)

func render(dt:float) -> void:
	flash=maxf(0,flash-dt*.9)
	if current>=0:
		left-=dt
		if current==FLOOD: game.pier.flood(clampf(minf((12.0-left)*.8,left*.8),0,1))
		if current==MOON and randf()<.3:
			var at:Vector3=game.player.position+Vector3(randf_range(-14,14),0,randf_range(-14,14))
			game.vfx.emit(at,Vector3.UP*randf_range(.8,2.0),Color("e6ecff"),.09,2.2,{"glow":1.4,"end":.02})
		if left<=0 and game.cargo.mine():
			settle()
			game.net.broadcast("calm",[])
	for mark in marks.duplicate():
		mark.time-=dt
		if fmod(mark.time,.12)<dt: game.vfx.hoop(mark.at+Vector3.UP*.12,Color("ffe14d") if mark.time>.35 else Color("ff4d4d"),3.1,.16)
		if mark.time<=0:
			marks.erase(mark)
			strike(mark.at)
	var target:Vector3
	var shown:=false
	if game.rules==BUNCH and game.cargo.props.size():
		var bunch=game.cargo.props[-1]
		shown=not bunch.gone
		target=bunch.node.position+Vector3.UP*(3.4 if bunch.holder>=0 else 2.6)
	elif game.rules==HOT:
		for f in game.fighters:
			if f.hot>0 and f.alive():
				shown=f!=game.player
				target=f.position+Vector3.UP*4.2
				if fmod(game.age,.05)<dt:
					game.vfx.emit(f.center()+Vector3.UP,Vector3(randf_range(-1.5,1.5),3,randf_range(-1.5,1.5)),Color("ff7a1c"),.3,.4,{"glow":2.0,"end":.03})
				if fmod(f.hot,clampf(f.hot*.12,.09,.8))<dt: game.sound.at("tick",f.position,game.player.position,1.0+.6*float(f.hot<4),f==game.player)
	beacon.visible=shown
	if shown:
		beacon.position=target+Vector3.UP*.25*sin(game.age*5.0)
		beacon.rotation=Vector3(PI,game.age*3.0,0)

func tick(dt:float) -> void:
	if game.rules==BUNCH: guard(dt)
	elif game.rules==HOT: juggle(dt)
	if not game.playing(): return
	if game.chaos and current<0:
		wait-=dt
		if wait<=0:
			if bag.is_empty():
				bag=range(EVENTS.size())
				bag.shuffle()
			var id:int=bag.pop_back()
			wait=randf_range(24,32)
			start(id,12.0)
			game.net.broadcast("chaos",[id,12.0])
	elif current==STORM and left>1.0:
		drops-=dt
		if drops<=0:
			drops=.17
			var near=game.fighters.pick_random()
			var at:Vector3=near.position+Vector3(randf_range(-9,9),randf_range(26,34),randf_range(-9,9))
			game.cargo.launch(nature,at,Vector3(randf_range(-3,3),-14,randf_range(-3,3)),"fruit")
	elif current==THUNDER and left>1.0:
		drops-=dt
		if drops<=0:
			drops=.42
			var near=game.fighters.pick_random()
			var at:Vector3=near.position+near.velocity.slide(Vector3.UP)*.7+Vector3(randf_range(-3,3),0,randf_range(-3,3))
			var hit:Dictionary=game.player.ray(at+Vector3.UP*20,at+Vector3.DOWN*20,4)
			if hit:
				mark(hit.position)
				game.net.broadcast("mark",[hit.position])
	render(dt)

func mark(at:Vector3) -> void:
	marks.append({"at":at,"time":.85})

func strike(at:Vector3) -> void:
	for i in 2: game.vfx.bolt(at+Vector3(randf_range(-6,6),36,randf_range(-6,6)),at,Color("bfeaff"),.34-.1*i,.4,1.6)
	game.vfx.zap_burst(at+Vector3.UP*.3,Color("7ad7ff"),2.4)
	if at.distance_to(game.player.position)<30: blink(Color("d5f1ff"),.16)
	game.sound.at("thunder",at,game.player.position,randf_range(.95,1.2))
	if not game.cargo.mine(): return
	for f in game.fighters:
		if f.alive() and f.position.distance_to(at)<3.1:
			f.take_hit(nature,1,at.direction_to(f.center()),false,Vector3.INF,12.0)
	for prop in game.cargo.props:
		if not prop.gone and prop.node.position.distance_to(at)<4.0:
			prop.source=-1
			game.cargo.kick(prop,at.direction_to(prop.node.position)*8.0+Vector3.UP*7.0)

func guard(dt:float) -> void:
	var bunch=game.cargo.props[-1]
	if bunch.holder<0: return
	var f=game.fighters[bunch.holder]
	var before:=int(f.points)
	f.points+=dt
	if int(f.points)!=before:
		if f==game.player: game.sound.play("tick",1.4)
		if f.points>=game.limit(): game.conclude(f)

func juggle(dt:float) -> void:
	lull-=dt
	pass_wait-=dt
	if holder<0:
		if lull>0: return
		var pool:Array=game.fighters.filter(func(f):return f.alive() and f.spawn_lock<=0)
		if pool.size()<2: return
		give(pool.pick_random(),14.0)
		return
	var f=game.fighters[holder]
	if not f.alive():
		f.hot=0
		holder=-1
		lull=1.2
		return
	fuse-=dt
	f.hot=fuse
	if fuse<=0:
		var at:Vector3=f.center()
		f.hot=0
		holder=-1
		lull=2.4
		for other in game.fighters:
			if other!=f and other.alive(): other.points+=1
		f.spawn_lock=0
		f.invincible=0
		f.shield=0
		f.take_hit(nature,5,-f.basis.z,false)
		game.cargo.explode(nature,at,4.0,1)
		var best=game.standings()[0]
		if best.points>=game.limit(): game.conclude(best)
		return
	if pass_wait>0: return
	for rival in game.fighters:
		if rival==f or not rival.alive() or rival.spawn_lock>0: continue
		if rival.center().distance_to(f.center())<2.3:
			f.hot=0
			if f==game.player: game.event("GAVE IT TO  "+rival.callsign)
			give(rival,maxf(fuse,3.2))
			return

func give(f,time:float) -> void:
	holder=f.seat
	fuse=time
	f.hot=time
	pass_wait=.7
	game.vfx.zap_burst(f.center(),Color("ff8a2a"),1.8)
	f.sound("zap",.7)
	if f==game.player: game.announce("YOU HAVE IT!","TOUCH SOMEBODY",Color("ff6a2a"),1.4)
	game.net.broadcast("hot",[f.seat])

## State a late arrival needs.
func history() -> Array:
	return [current,left]

func restore(data: Array) -> void:
	if data.size()==2 and data[0]>=0: start(data[0],data[1])

func fallen(_attacker,victim) -> void:
	if holder==victim.seat:
		victim.hot=0
		holder=-1
		lull=1.2
