## Room codes. With no arguments this checks the codes themselves. With
## `-- host PORT` and `-- client PORT` two instances meet through a code typed
## into the menu. Add `--room-server=ADDRESS` to both to go through a relay.
## The host leaves its code in user://room-PORT.txt.
extends "res://tests/MatchSpec.gd"
const Rooms := preload("res://src/Rooms.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args:=Array(OS.get_cmdline_user_args()).filter(func(a): return not a.begins_with("--"))
	if args.size()<2:
		codes()
		await menu()
	else: await meet(args[0]=="host",int(args[1]))
	await finish()

func codes() -> void:
	seed(7)
	var whole:=true
	var seen:={}
	for i in 4000:
		var ip:="%d.%d.%d.%d"%[randi_range(1,223),randi()%256,randi()%256,randi()%256]
		if not Rooms.public(ip): continue
		var slot:=randi()%8
		var code: String=Rooms.encode(ip,slot)
		seen[code]=true
		var back: Dictionary=Rooms.decode(Rooms.pretty(code).to_lower())
		whole=whole and code.length()==8 and Rooms.is_code(Rooms.pretty(code)) and back=={"ip":ip,"port":27880+slot}
	check(whole and seen.size()>3000,"%d addresses survive the trip through a code"%seen.size())
	var missed:=0
	for i in 2000:
		var code: String=Rooms.encode("81.2.69.%d"%(i%256),i%8)
		var at:=i%8
		var wrong: String=Rooms.DIGITS[(Rooms.DIGITS.find(code[at])+1+i%31)%32]
		if Rooms.decode(code.left(at)+wrong+code.substr(at+1)).size(): missed+=1
	check(missed<120,"typing mistakes are caught (%d of 2000 slip through)"%missed)
	var home:=["10.0.0.4","192.168.1.9","172.20.0.1","100.80.1.1","169.254.3.3","127.0.0.1","0.0.0.0","239.1.1.1","","fe80::1"]
	check(home.all(func(ip): return not Rooms.public(ip)) and ["8.8.8.8","172.32.0.1","100.128.0.1","192.169.0.1"].all(func(ip): return Rooms.public(ip)),"private addresses never become a code")
	var fine:=true
	for i in 200: fine=fine and Rooms.is_code(Rooms.invent())
	check(fine and Rooms.is_code("bcdfg") and Rooms.is_code(" 0OIL-1111 "),"codes are recognised however they are typed")
	check(["192.168.1.5","192.168.1.5:27880","example.com","HELLO","BCDF","BCDFGH","", "ABCDEFGU"].all(func(t): return not Rooms.is_code(t)),"addresses are not mistaken for codes")

func menu() -> void:
	open_game()
	var hud=g.hud
	hud.page=hud.Page.NETWORK
	type("ROOM CODE","zzz-zzzzz")
	check(not g.net.waiting and "CHARACTER" in g.net.status,"a mistyped code says so at once")
	hud.selected=0
	type("ROOM CODE","zzzzz")
	check(g.net.waiting and hud.endpoint=="ZZZZZ","Enter on a code starts looking")
	for i in 200: await physics_frame
	check(not g.net.waiting and "NO ROOM" in g.net.status and hud.page==hud.Page.NETWORK,"an unknown room gives up quickly")
	check(g.net.host_game(29000+randi()%900,true) and g.net.rooms.hosting,"hosting asks for a code")
	for i in 20: await process_frame
	check(g.net.rooms.reach==Rooms.WIFI and g.net.rooms.code.length()==5,"internet play off gives a Wi-Fi code")
	g.net.close()
	check(g.net.rooms.code=="" and not g.net.rooms.hosting,"leaving drops the code")

func open_game() -> void:
	g=load("res://scenes/Main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.auto_save=false
	g.internet=false
	g.net.rooms.relay=""

func type(field: String, words: String) -> void:
	var hud=g.hud
	hud.selected=hud.choices().find(field)
	hud.choose()
	for c in words+"\n":
		var key:=InputEventKey.new()
		key.pressed=true
		if c=="\n": key.keycode=KEY_ENTER
		else: key.unicode=c.unicode_at(0)
		hud.edit_text(key)

func meet(hosting: bool, port: int) -> void:
	seed(42)
	g=load("res://scenes/Main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	g.auto_save=false
	g.rules=0
	g.chaos=false
	g.internet=g.net.rooms.relay!="" or OS.get_cmdline_user_args().has("--router")
	g.net.nickname="HOST" if hosting else "GUEST"
	var slip:="user://room-%d.txt"%port
	var start:=Time.get_ticks_msec()
	if hosting:
		check(g.net.host_game(port,true),"open a room")
		while g.net.rooms.code=="" and Time.get_ticks_msec()-start<12000: await physics_frame
		var way: int=g.net.rooms.reach
		print("Room ",g.net.rooms.pretty(g.net.rooms.code)," reach ",way," after ",Time.get_ticks_msec()-start," ms: ",g.net.rooms.note)
		check(g.net.rooms.code!="","room has a code")
		var file:=FileAccess.open(slip,FileAccess.WRITE)
		file.store_string(g.net.rooms.pretty(g.net.rooms.code))
		file.close()
	else:
		while not FileAccess.file_exists(slip) and Time.get_ticks_msec()-start<15000: await physics_frame
		for i in 10: await physics_frame
		start=Time.get_ticks_msec()
		g.hud.page=g.hud.Page.NETWORK
		type("ROOM CODE",FileAccess.get_file_as_string(slip))
	while g.net.members.size()<2 and (g.net.waiting or hosting) and Time.get_ticks_msec()-start<16000: await physics_frame
	print("Joined after ",Time.get_ticks_msec()-start," ms by route ",g.net.rooms.reach,"  ",g.net.status)
	check(g.net.members.size()==2 and g.net.name_at(1)=="GUEST","friend arrives by code")
	if failed: return
	if hosting: g.net.launch()
	while not g.playing() and Time.get_ticks_msec()-start<20000: await physics_frame
	var until:=Time.get_ticks_msec()+4000
	while Time.get_ticks_msec()<until: await physics_frame
	check(g.playing() and g.net.online,"the match runs")
	if not hosting: check(g.net.snapshots>60,"%d snapshots arrive"%g.net.snapshots)
	else:
		check(g.net.input_stamp.get(1,0)>200,"%d inputs arrive"%g.net.input_stamp.get(1,0))
		var wait:=Time.get_ticks_msec()+2500
		while g.net.members.size()>1 and Time.get_ticks_msec()<wait: await physics_frame
		DirAccess.remove_absolute(slip)
	g.net.close()
