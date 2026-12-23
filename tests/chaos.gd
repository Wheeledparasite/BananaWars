## Spells, lightning grabs, thrown bananas, rolling cargo, party rules and events.
extends "res://tests/MatchSpec.gd"

func _initialize() -> void:
	run.call_deferred()

func pair() -> void:
	g.cargo.reset()
	g.magic.reset()
	g.party.reset()
	await reset_pair()
	for f in [p,b]:
		f.invincible=0
		f.slip_lock=0

func aim_at(f) -> Dictionary:
	var gap: Vector3=f.center()-p.center()
	return {"move":Vector2.ZERO,"yaw":atan2(-gap.x,-gap.z),"pitch":atan2(gap.y,gap.slide(Vector3.UP).length())}

func run() -> void:
	await create_match()
	await grabs()
	await spells()
	await contact()
	await rules()
	await events()
	await finish()

func grabs() -> void:
	await pair()
	p.position=Vector3(0,.04,18)
	await advance(8)
	var drum: Dictionary={}
	for prop in g.cargo.props:
		if prop.kind==5 or prop.kind==1:
			drum=prop
			break
	g.cargo.place(drum,Vector3(0,drum.r+.03,8.5))
	b.position=Vector3(9,.04,18)
	await advance(3)
	check(drum.node is RigidBody3D and drum.node.position.distance_to(p.position)>8,"cargo is a rigid body")
	var id: int=g.cargo.nearby(p)
	check(id==drum.id,"crosshair picks cargo from ten metres away")
	await advance(1,STILL.merged({"grab":true}))
	check(p.carrying==drum.id and g.vfx.tethers.has("hold0"),"lightning tether attaches")
	await advance(40)
	check(drum.node.position.distance_to(p.center())<2.4,"cargo is yanked to the hands")
	await advance(1,STILL.merged({"grab":true}))
	await advance(60)
	check(p.carrying<0 and not g.vfx.tethers.has("hold0") and drum.node.position.y<1.2,"dropped cargo falls")
	# Pick up a downed rival and use them as ammunition.
	await pair()
	b.position=p.position+Vector3(0,0,-3.4)
	b.take_hit(p,1,Vector3.FORWARD,false)
	b.velocity=Vector3.ZERO
	await advance(6,aim_at(b))
	await advance(1,aim_at(b).merged({"grab":true}))
	check(p.carrying==101 and b.held_by==0,"grab a downed banana")
	await advance(30)
	check(b.center().distance_to(p.center())<2.8 and b.spill_time>0,"carried helplessly")
	await advance(1,STILL.merged({"shoot":true}))
	check(p.carrying<0 and b.held_by<0 and b.velocity.length()>18 and b.flung>0,"thrown hard")
	await advance(150)
	check(b.held_by<0 and b.spill_time<=0 and b.alive(),"and gets back up")
	await pair()
	b.position=p.position+Vector3(0,0,-3)
	b.tumble(Vector3.FORWARD,1.4)
	b.velocity=Vector3.ZERO
	await advance(3)
	await advance(1,aim_at(b).merged({"grab":true}))
	var wriggle:=0
	while b.held_by>=0 and wriggle<120:
		await advance(1,STILL,BOT.merged({"jump":wriggle%6==0}))
		wriggle+=1
	check(p.carrying<0 and wriggle<90,"mash jump to wriggle free in %d ticks"%wriggle)

func spells() -> void:
	var magic=g.magic
	await pair()
	p.position=magic.orbs[0].pos+Vector3.UP*.04
	await advance(1)
	magic.tick(DT)
	check(p.spell_roll>0 and magic.orbs[0].wait>0,"orb starts the roulette")
	for i in 120: magic.tick(DT)
	check(p.spell>=0 and p.spell<magic.NAMES.size(),"roulette lands on a spell")
	await pair()
	b.position=p.position+Vector3(0,0,-9)
	await advance(3)
	p.spell=magic.THUNDER
	await advance(1,aim_at(b).merged({"spell":true}))
	check(b.stage==2 and b.spill_time>0 and p.spell<0,"Thunderpeel hits and knocks down")
	await pair()
	b.position=p.position+Vector3(5,0,-11)
	await advance(3)
	p.spell=magic.VORTEX
	await advance(1,{"move":Vector2.ZERO,"yaw":0.0,"pitch":-.02,"spell":true})
	var gap: float=b.position.distance_to(magic.holes[0].at)
	var close:=gap
	for i in 200:
		await advance(1)
		magic.tick(DT)
		if magic.holes.size(): close=minf(close,b.position.distance_to(magic.holes[0].at))
	check(close<gap-2.0,"black hole pulled a rival %.1f m"%(gap-close))
	for i in 140: magic.tick(DT)
	check(magic.holes.is_empty(),"black hole pops")
	await pair()
	p.spell=magic.GIANT
	await advance(1,STILL.merged({"spell":true}))
	await advance(60)
	check(p.big>0 and p.rig.scale.x>1.5,"Big Banana grows")
	b.position=p.position+Vector3(0,0,-1.8)
	p.velocity=Vector3(0,0,-9)
	b.invincible=0
	b.slip_lock=0
	p.bowl([b])
	check(b.stage==1 and b.spill_time>0,"and tramples")
	await pair()
	p.spell=magic.COMET
	await advance(1,STILL.merged({"spell":true}))
	await advance(50)
	check(p.velocity.length()>18,"Comet Slide reaches %.1f m/s"%p.velocity.length())
	await pair()
	b.position=p.position+Vector3(0,0,-8)
	await advance(3)
	p.spell=magic.WAVE
	await advance(1,{"move":Vector2.ZERO,"yaw":0.0,"pitch":0.0,"spell":true})
	for i in 70:
		await advance(1)
		magic.tick(DT)
	check(b.last_foe==p and b.position.z<-1.5,"Juice Tsunami sweeps a rival away")
	await pair()
	p.spell=magic.MOON
	await advance(1,STILL.merged({"spell":true}))
	var high:=0.0
	for i in 70:
		await advance(1)
		high=maxf(high,p.position.y)
	check(high>3.2,"Moon Juice floats to %.1f m"%high)
	await pair()
	var mine: Vector3=p.position
	var theirs: Vector3=b.position
	p.spell=magic.SWAP
	await advance(1,aim_at(b).merged({"spell":true}))
	check(p.position.distance_to(theirs)<.6 and b.position.distance_to(mine)<.6,"Switcheroo trades places")
	# Weighting: whoever is last should see the big spells more often.
	p.kills=4
	b.kills=0
	var top:=0
	var low:=0
	for i in 900:
		if magic.pick(p)<=2: top+=1
		if magic.pick(b)<=2: low+=1
	p.kills=0
	check(low>top*1.5,"trailing players roll stronger spells (%d vs %d)"%[low,top])

func contact() -> void:
	await pair()
	b.position=p.position+Vector3(0,0,-1.1)
	p.velocity=Vector3(0,0,-15)
	var trips: int=p.slips
	p.bowl([p,b])
	check(b.spill_time>0 and p.slips==trips+1 and b.last_foe==p,"a fast slide bowls a rival over")
	await pair()
	b.position=p.position+Vector3(0,0,-1.1)
	p.velocity=Vector3(0,0,-9)
	p.bowl([p,b])
	check(b.spill_time<=0,"running speed does not")
	await pair()
	b.lay_juice()
	p.position=b.position+Vector3(0,.02,0)
	b.position.x+=6
	p.velocity=Vector3(0,0,-10)
	await advance(2,STILL.merged({"slide":true}))
	check(p.slide_time>0 and p.spill_time<=0,"sliding rides over rival juice")
	await pair()
	g.cargo.explode(p,p.position+Vector3(0,.1,.6),4.8,3)
	check(p.stage==0 and p.velocity.y>8,"own blast launches without damage")
	for id in g.Hats.NAMES.size(): p.rig.wear(id)
	check(p.rig.hat!=null,"every hat fits")
	await pair()
	await advance(1,STILL.merged({"emote":true}))
	await advance(20)
	check(p.emote_time>0 and not p.rig.guns[p.slot].visible,"dance hides the gun")
	await advance(3,STILL.merged({"move":Vector2.UP},true))
	check(p.emote_time<=0,"moving ends the dance")

func rules() -> void:
	var party=g.party
	g.rules=party.BUNCH
	await pair()
	var bunch: Dictionary=g.cargo.props[-1]
	check(not bunch.gone and bunch.kind==g.cargo.GOLDEN,"golden bunch appears in its mode")
	g.cargo.seize(p,bunch.id)
	for i in 95: party.tick(DT)
	check(p.points>1.0 and p.points<1.2,"holding it scores a point a second")
	p.points=g.limit()-.005
	party.tick(DT)
	check(g.mode==g.Mode.RESULTS and g.winner==p,"enough seconds win the match")
	g.mode=g.Mode.PLAY
	g.winner=null
	g.rules=party.HOT
	await pair()
	for f in [p,b]: f.points=0
	party.give(p,14.0)
	check(p.hot>0,"somebody gets the hot banana")
	b.position=p.position+Vector3(1.2,0,0)
	party.pass_wait=0
	party.tick(DT)
	check(b.hot>0 and p.hot<=0,"touch passes it on")
	p.position.x-=12
	for i in 90*15:
		party.tick(DT)
		if not b.alive(): break
	check(not b.alive() and p.points>=1,"it goes off and the others score")
	g.rules=party.PEEL
	await advance(200)

func events() -> void:
	var party=g.party
	for id in party.EVENTS.size():
		await pair()
		party.start(id,2.4)
		match id:
			0: check(party.gravity<.5,"moon gravity")
			1:
				for i in 100: party.tick(DT)
				check(g.pier.flooded>.5,"juice flood covers the floor")
			2: check(p.big>0 and b.big>0,"giant bananas")
			3:
				for i in 90: party.tick(DT)
				check(g.shots.size()>2,"fruit rains down")
			4: check(party.pace>1.2,"turbo peel")
			5:
				for i in 90: party.tick(DT)
				check(party.marks.size()>0 or p.stage+b.stage>0,"lightning marks the ground")
		for i in 300: party.tick(DT)
		check(party.current<0 and party.gravity==1.0 and party.pace==1.0 and g.pier.flooded==0.0,"  and it passes")
