## One ENet host owns the round. Peers only submit input for their assigned seat.
extends Node
const PORT := 27880
const MAX_SEATS := 8
const VERSION := 5
const FLAGS := ["walk","focus","fire","vault","crouch","jump","slide","swap_shoulder","reload","shoot","grab","grenade","bomb","spell","emote"]
const HELD := 31
@onready var game = get_parent()
var online := false
var host := false
var waiting := false
var seat := 0
var port := PORT
var stage_id := 0
var status := ""
var address := ""
var nickname := ""
var members := {}
var commands := {}
var frames := 0
var connect_time := 0.0
var snapshots := 0
var latest := {}
var gear_seq := -1
var input_seq := 0
var input_stamp := {}
var roster_dirty:=false
const SHARED := ["goal_idx","skill","stage","rules","chaos"]
var saved_settings:=[]
var rooms = preload("res://src/Rooms.gd").new(self)

func _ready() -> void:
	add_child(rooms)
	multiplayer.connected_to_server.connect(connected)
	multiplayer.connection_failed.connect(lost.bind("NO REPLY FROM HOST"))
	multiplayer.server_disconnected.connect(lost.bind("HOST DISCONNECTED"))
	multiplayer.peer_disconnected.connect(departed)

func _process(dt: float) -> void:
	if waiting:
		connect_time += dt
		if connect_time > 10.0:
			lost("CONNECTION TIMED OUT" if not rooms.seeking else "NO ANSWER / ASK FOR A NEW CODE")

func clean(value: String) -> String:
	var label := ""
	for c in value.strip_edges().to_upper().left(12):
		if c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_- ":
			label += c
	return label.strip_edges()

## With `share` the room gets a code that friends can type in.
func host_game(on_port := PORT, share := false) -> bool:
	if online or waiting:
		return false
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(on_port,MAX_SEATS-1)!=OK:
		status="COULD NOT OPEN UDP PORT %d"%on_port
		return false
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	port=on_port
	multiplayer.server_relay=false
	multiplayer.multiplayer_peer=peer
	host=true
	online=true
	status=""
	address="127.0.0.1"
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and ip.get_slice(".",1).to_int() in range(16,32)):
			address=ip
			if ip.begins_with("192.168."):
				break
	members={1:[0,clean(nickname) if clean(nickname)!="" else "CAPTAIN",game.first_gun,game.hat]}
	if share: rooms.open()
	game.hud.room()
	return true

func join_game(endpoint: String) -> bool:
	if online or waiting:
		return false
	if rooms.is_code(endpoint):
		rooms.seek(endpoint)
		return waiting
	var server := endpoint.get_slice(":",0).strip_edges()
	var gate := PORT if not ":" in endpoint else endpoint.get_slice(":",1).to_int()
	if server.is_empty() or gate<1 or gate>65535 or endpoint.count(":")>1:
		status="ENTER A ROOM CODE OR IP:PORT"
		return false
	return dial(server,gate)

func dial(server: String, gate: int) -> bool:
	port=gate
	var peer:=ENetMultiplayerPeer.new()
	if peer.create_client(server,port)!=OK:
		status="INVALID ADDRESS"
		return false
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer=peer
	saved_settings=settings()
	address=server
	waiting=true
	connect_time=0
	status="CONNECTING..." if not rooms.seeking else "JOINING "+rooms.pretty(rooms.code)
	return true

func connected() -> void:
	if waiting:
		register.rpc_id(1,VERSION,clean(nickname),game.first_gun,game.hat)

func lost(reason: String) -> void:
	if not host and (online or waiting):
		close(reason)

func close(reason:="") -> void:
	var was_match: bool = game.mode!=game.Mode.TITLE
	status=reason
	waiting=false
	online=false
	host=false
	if saved_settings.size():
		adopt(saved_settings)
		saved_settings=[]
	seat=0
	stage_id=0
	members.clear()
	commands.clear()
	input_stamp.clear()
	latest.clear()
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	rooms.shut()
	if was_match:
		game.reset(true)
	else:
		game.hud.home()
		if reason!="":
			game.hud.page=game.hud.Page.NETWORK

func name_at(index: int) -> String:
	for member in members.values():
		if member[0]==index:
			return member[1]
	return ""

func weapon_at(index: int) -> int:
	for member in members.values():
		if member[0]==index:
			return member[2]
	return -1

func hat_at(index: int) -> int:
	for member in members.values():
		if member[0]==index:
			return member[3]
	return 0

func settings() -> Array:
	return SHARED.map(func(key): return game.get(key))

func adopt(values: Array) -> void:
	for i in mini(values.size(),SHARED.size()): game.set(SHARED[i],values[i])
	game.goal_idx=clampi(game.goal_idx,0,game.GOALS.size()-1)
	game.skill=clampi(game.skill,0,2)
	game.rules=clampi(game.rules,0,2)
	if game.mode==game.Mode.TITLE: game.set_stage(game.stage)

func peer_seat(id: int) -> int:
	if not host or not members.has(id) or id==1:
		return -1
	return members[id][0]

@rpc("any_peer","call_remote","reliable")
func register(version: int,label: String,weapon: int,hat := 0) -> void:
	if not host:
		return
	var id := multiplayer.get_remote_sender_id()
	if members.has(id):
		return
	if version!=VERSION or members.size()>=MAX_SEATS or game.mode==game.Mode.RESULTS:
		refused.rpc_id(id,"MATCH OVER / WAIT FOR REMATCH" if game.mode==game.Mode.RESULTS else "ROOM FULL OR VERSION MISMATCH")
		return
	var n := 1
	while name_at(n)!="":
		n+=1
	var tag := clean(label)
	if tag=="" or tag in game.NAMES:
		tag="PLAYER %d"%(n+1)
	for m in members.values():
		if tag==m[1]:
			tag=tag.left(9)+"_"+str(n+1)
	members[id]=[n,tag,clampi(weapon,0,game.Guns.NAMES.size()-1),clampi(hat,0,game.Hats.NAMES.size()-1)]
	send_roster()
	if game.playing():
		# A late arrival inherits the bot's score and position.
		start_round.rpc_id(id,stage_id,game.age,game.pier.broken_ids(),game.trails.history(),game.cargo.history(),game.party.history())
		for f in game.fighters:
			for i in f.rig.wounds.size():
				change.rpc_id(id,stage_id,"wound",[f.seat,f.rig.wounds[i],i])

@rpc("authority","call_remote","reliable")
func refused(reason: String) -> void:
	lost(reason)

func departed(id: int) -> void:
	var n := peer_seat(id)
	if n<0:
		return
	members.erase(id)
	commands.erase(n)
	input_stamp.erase(n)
	if game.playing() and n<game.fighters.size() and game.fighters[n].carrying>=0:
		game.cargo.drop(game.fighters[n],false)
	game.sync_names()
	# Several players can leave within the same network poll.
	if not roster_dirty:
		roster_dirty=true
		send_roster.call_deferred()
	if game.playing():
		game.event("BOT TOOK OVER  "+game.fighters[n].callsign)

func send_roster() -> void:
	roster_dirty=false
	if not host:
		return
	for id in members:
		if id!=1:
			roster.rpc_id(id,members,settings())
	game.sync_names()

@rpc("authority","call_remote","reliable")
func roster(entries: Dictionary,shared: Array) -> void:
	var id:=multiplayer.get_unique_id()
	if not entries.has(id):
		return
	waiting=false
	online=true
	status=""
	members=entries
	seat=members[id][0]
	adopt(shared)
	if game.mode==game.Mode.TITLE:
		game.hud.room()
	else:
		game.sync_names()

func launch() -> void:
	if not host:
		return
	stage_id+=1
	commands.clear()
	input_stamp.clear()
	frames=0
	send_roster()
	for id in members:
		if id!=1:
			start_round.rpc_id(id,stage_id,0.0,[],[],[],[])
	game.begin()

@rpc("authority","call_remote","reliable")
func start_round(index: int,age: float,broken: Array,pools: Array,objects: Array,weather: Array) -> void:
	if not online:
		return
	stage_id=index
	frames=0
	gear_seq=-1
	latest.clear()
	game.begin()
	game.age=age
	for idx in broken:
		game.pier.remove_cover(idx,false)
	game.trails.restore(pools)
	game.cargo.restore(objects)
	game.party.restore(weather)

func submit(cmd: Dictionary) -> void:
	frames+=1
	var mask:=0
	for bit in FLAGS.size():
		if cmd.get(FLAGS[bit],false):
			mask |= 1<<bit
	if (mask & ~HELD) or cmd.has("weapon"):
		tap.rpc_id(1,stage_id,mask & ~HELD,cmd.get("weapon",-1))
	# One packet per tick, so the host replays exactly what was predicted here.
	input_seq+=1
	motion.rpc_id(1,stage_id,input_seq,cmd.move,Vector2(cmd.yaw,cmd.pitch),mask & HELD)

@rpc("any_peer","call_remote","reliable")
func tap(index:int,mask:int,weapon:int) -> void:
	var n:=peer_seat(multiplayer.get_remote_sender_id())
	if n<0 or stage_id!=index or not game.playing() or not game.fighters[n].alive():
		return
	var cmd:Dictionary=commands.get(n,{})
	for bit in range(5,FLAGS.size()):
		if mask & (1<<bit):
			cmd[FLAGS[bit]]=true
	if weapon>=0 and weapon<game.Guns.NAMES.size():
		cmd.weapon=weapon
	commands[n]=cmd

@rpc("any_peer","call_remote","unreliable_ordered",1)
func motion(index:int,seq:int,move:Vector2,look:Vector2,mask:int) -> void:
	var n:=peer_seat(multiplayer.get_remote_sender_id())
	if n<0 or stage_id!=index or not game.playing() or not move.is_finite() or not look.is_finite():
		return
	if seq<=input_stamp.get(n,0) or move.length_squared()>1.1 or absf(look.x)>10000:
		return
	input_stamp[n]=seq
	var cmd:Dictionary=commands.get(n,{})
	cmd.move=move.limit_length()
	cmd.yaw=wrapf(look.x,-PI,PI)
	cmd.pitch=clampf(look.y,-1.18,.98)
	cmd.stamp=game.age
	for bit in 5:
		cmd[FLAGS[bit]]=bool(mask & (1<<bit))
	commands[n]=cmd

func remote_command(f) -> Dictionary:
	var cmd:Dictionary=commands.get(f.seat,{})
	if game.age-cmd.get("stamp",-1.0)>.35:
		cmd={"move":Vector2.ZERO,"yaw":f.rotation.y,"pitch":f.pitch}
	var out:=cmd.duplicate()
	for bit in range(5,FLAGS.size()):
		cmd.erase(FLAGS[bit])
	cmd.erase("weapon")
	return out

func publish(force:=false) -> void:
	frames+=1
	if not host or members.size()<2 or (frames%3 and not force):
		return
	var state:=[]
	for f in game.fighters:
		state.append(f.pack_state())
	for i in range(0,state.size(),3):
		var batch:=state.slice(i,i+3)
		for id in members:
			if id!=1:
				pose.rpc_id(id,stage_id,frames,i,game.age,batch)
	var stuff:PackedFloat32Array=game.cargo.pack_motion()
	for id in members:
		if id!=1:
			equipment.rpc_id(id,stage_id,frames,stuff)

@rpc("authority","call_remote","unreliable",2)
func pose(index:int,seq:int,start:int,age:float,batch:Array) -> void:
	if index!=stage_id or not game.playing() or seq<=latest.get(start,-1):
		return
	latest[start]=seq
	snapshots+=1
	if start==0: game.age=lerpf(game.age,age,.32)
	for j in batch.size():
		game.fighters[start+j].unpack_state(batch[j])

@rpc("authority","call_remote","unreliable",2)
func equipment(index:int,seq:int,stuff:PackedFloat32Array) -> void:
	if index==stage_id and seq>gear_seq and game.playing():
		gear_seq=seq
		game.cargo.unpack_motion(stuff)

func broadcast(kind:String,data:Array) -> void:
	if host:
		for id in members:
			if id!=1:
				change.rpc_id(id,stage_id,kind,data)

@rpc("authority","call_remote","reliable")
func change(index:int,kind:String,data:Array) -> void:
	if index!=stage_id or not online:
		return
	match kind:
		"slick": game.trails.add_mark(game.fighters[data[0]],data[1],clampf(data[2]-game.age,.01,6.5),data[3])
		"spill": game.fighters[data[0]].rig.trip(data[1],data[2],data[3])
		"break": game.pier.remove_cover(data[0])
		"blast": game.cargo.blast_effect(data[0],data[1],data[2])
		"splash":
			game.vfx.splash(data[0]+Vector3.UP,game.pier.splash_tint,5.0)
			game.sound.at("splash",data[0],game.player.position)
		"crate": game.cargo.read_prop(data)
		"yank":
			game.cargo.yank(game.fighters[data[0]],data[1])
			if data[2]==100+seat: game.event("GRABBED!  MASH JUMP")
		"item": game.cargo.collected(data[0],data[1])
		"orb": game.magic.taken(data[0],data[1])
		"magic": game.magic.play(data[0],data[1],data[2],data[3],data[4])
		"chaos": game.party.start(data[0],data[1])
		"calm": game.party.settle()
		"mark": game.party.mark(data[0])
		"hot":
			game.sound.at("zap",game.fighters[data[0]].position,game.player.position,.7)
			if data[0]==seat: game.announce("YOU HAVE IT!","TOUCH SOMEBODY",Color("ff6a2a"),1.4)
		"heal": game.fighters[data[0]].rig.heal(data[1])
		"wound": game.fighters[data[0]].rig.puncture(data[1],data[2])
		"shot": game.fighters[data[0]].shot_fx(data[1],data[2],data[3],data[4])
		"out":
			var victim=game.fighters[data[1]]
			var attacker=game.fighters[data[0]] if data[0]>=0 else null
			victim.killer=attacker.callsign if attacker else data[2]
			victim.fell=data[2]==game.pier.fall_word
			game.feed.append({"a":attacker,"v":victim,"life":4.6,"how":data[2]})
			if game.feed.size()>5: game.feed.pop_front()
			if attacker: game.credit(attacker,victim,data[2],data[3])
			elif victim==game.player: game.sound.play("lose",1.18)
		"trip":
			if data[0]==seat: game.event("TRIPPED  "+game.fighters[data[1]].callsign)
		"over":
			for i in game.fighters.size():
				game.fighters[i].unpack_state(data[1][i])
			game.finish_match(game.fighters[data[0]])
		"room": game.return_to_room()
