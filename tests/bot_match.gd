## End-to-end check. Leave the local player idle and let normal AI drive the round.
extends "res://tests/MatchSpec.gd"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	seed(48)
	g=load("res://scenes/Main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.auto_save=false
	g.bot_count=5
	g.rules=0
	g.chaos=true
	g.set_stage(2)
	g.skill=1
	g.goal_idx=0
	g.first_gun=0
	g.begin()
	p=g.player
	var attacked:=false
	var bot_duel:=false
	var returned:=false
	var finite:=true
	for frame in 90*120:
		await physics_frame
		attacked = attacked or p.stage>0
		for rival in g.fighters:
			finite = finite and rival.global_transform.is_finite() and rival.velocity.is_finite()
			if rival.seat!=0 and rival.deaths>0:
				bot_duel=true
			if rival.deaths>0 and rival.alive():
				returned=true
		if not g.playing():
			break
	check(attacked,"bots attack the local player")
	check(bot_duel,"bots eliminate other bots")
	check(returned,"fighters return to the match after a knockout")
	check(finite,"all six fighters retain finite transforms")
	check(g.mode==g.Mode.RESULTS and g.winner!=null and g.winner.kills==5 and g.standings()[0]==g.winner,"a bot can win a full free-for-all")
	var kills:=0
	var deaths:=0
	var falls:=0
	for rival in g.fighters:
		kills+=rival.kills
		deaths+=rival.deaths
		falls+=rival.falls
	print("Time %.2fs   Kills %d   Deaths %d   Falls %d"%[g.age,kills,deaths,falls])
	check(kills+falls==deaths,"every death is either one kill or an unassisted fall")
	await finish()
