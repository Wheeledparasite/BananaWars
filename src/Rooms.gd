## Room codes. A friend types one short code and the game finds the host: first
## on the same Wi-Fi, then through the room server, then through a port that the
## host's router opened. See server/relay.py for the room server.
extends Node

enum { NONE, LOOKING, WIFI, DIRECT, RELAY }
## Five letters without vowels name a room. Eight characters carry an address.
const LETTERS := "BCDFGHJKMNPQRSTVWXYZ"
const DIGITS := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const BEACON := 27881
const SLOTS := 8
const RELAY_PORT := 27890
const LEASE := 43200
const MASK := (1<<40)-1
const STIR := [0x5DEECE66D,0x2545F4914F]
const ASKED := "BWROOM?"
const HERE := "BWROOM!"

var net
var relay := ""
var code := ""
var reach := NONE
var note := ""
var hosting := false
var seeking := false
var clock := 0.0
# Same Wi-Fi
var beacon: PacketPeerUDP
var knock := 0.0
# Room server
var lookup := -1
var wire: StreamPeerTCP
var inbox := PackedByteArray()
var relay_ip := ""
var greeted := false
var patience := 0.0
var beat := 0.0
var redial := -1.0
var legs := []
# Router
var job: Thread
var router_wanted := false
var hole := {}

func _init(session) -> void:
	net=session
	name="Rooms"
	relay=str(ProjectSettings.get_setting("banana_wars/room_server",""))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--room-server="): relay=arg.trim_prefix("--room-server=")

# ------------------------------------------------------------------ the codes

static func tidy(text: String) -> String:
	return text.strip_edges().to_upper().replace("-","").replace(" ","")

static func pretty(text: String) -> String:
	return text if text.length()!=8 else text.left(4)+"-"+text.right(4)

static func is_code(text: String) -> bool:
	if "." in text or ":" in text: return false
	var plain := tidy(text)
	if plain.length()==5:
		for c in plain:
			if not c in LETTERS: return false
		return true
	if plain.length()!=8: return false
	for c in plain:
		if not c in DIGITS+"OIL": return false
	return true

static func invent() -> String:
	var bytes := Crypto.new().generate_random_bytes(5)
	var text := ""
	for b in bytes: text+=LETTERS[b%LETTERS.length()]
	return text

## 32 bits of address, 3 of port and 5 that catch typing mistakes, stirred so
## the code does not read like an address. It is not a secret.
static func encode(ip: String, slot: int) -> String:
	var raw := 0
	for part in ip.split("."): raw=raw<<8|int(part)
	raw=raw<<3|slot
	raw=raw<<5|proof(raw)
	for k in STIR:
		raw=raw*k & MASK
		raw^=raw>>20
	var text := ""
	for i in 8: text=DIGITS[raw>>(5*i) & 31]+text
	return text

static func decode(text: String) -> Dictionary:
	var raw := 0
	for c in tidy(text).replace("O","0").replace("I","1").replace("L","1"):
		var digit := DIGITS.find(c)
		if digit<0: return {}
		raw=raw<<5|digit
	for k in [STIR[1],STIR[0]]:
		raw^=raw>>20
		var undo: int=k
		for i in 6: undo*=2-k*undo
		raw=raw*undo & MASK
	if raw&31!=proof(raw>>5): return {}
	raw>>=5
	var ip := "%d.%d.%d.%d"%[raw>>27&255,raw>>19&255,raw>>11&255,raw>>3&255]
	return {"ip":ip,"port":net_port()+(raw&7)} if public(ip) else {}

static func proof(value: int) -> int:
	return (value*0x9E3779B1>>13 ^ value*0x85EBCA6B>>21) & 31

static func net_port() -> int:
	return 27880

## False for the private ranges, including the ones providers use to share one
## address between many homes.
static func public(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ":" in ip: return false
	var a := ip.get_slice(".",0).to_int()
	var b := ip.get_slice(".",1).to_int()
	return not (a in [0,10,127] or a>=224 or (a==172 and b in range(16,32)) or (a==192 and b==168) or (a==169 and b==254) or (a==100 and b in range(64,128)))

# ---------------------------------------------------------------- open a room

func open() -> void:
	shut()
	hosting=true
	reach=LOOKING
	note="Setting up your room..."
	beacon=PacketPeerUDP.new()
	var heard := false
	for i in 4:
		if not heard: heard=beacon.bind(BEACON+i,"0.0.0.0")==OK
	if not heard: beacon=null
	if not net.game.internet: settle("Internet play is off. Same Wi-Fi only.")
	elif relay!="": dial_relay()
	else: router_wanted=true

func settle(why: String) -> void:
	code=invent()
	reach=WIFI
	note=why

func shut() -> void:
	hosting=false
	seeking=false
	code=""
	note=""
	reach=NONE
	legs.clear()
	router_wanted=false
	redial=-1
	if beacon: beacon.close()
	beacon=null
	hang_up()
	if hole: close_port()

func hang_up() -> void:
	if lookup>=0: IP.erase_resolve_item(lookup)
	lookup=-1
	if wire: wire.disconnect_from_host()
	wire=null
	inbox.clear()

func _process(dt: float) -> void:
	tend_router()
	if not hosting and not seeking: return
	clock+=dt
	tend_beacon(dt)
	tend_relay(dt)
	tend_legs(dt)

func _exit_tree() -> void:
	hosting=false
	if job:
		var last=job.wait_to_finish()
		job=null
		if last is Dictionary and last.has("router"): hole=last
	if hole: hole.router.delete_port_mapping(hole.port)
	hole={}

# ----------------------------------------------------------------- find a room

## Shouting on the local network comes first. It is instant and never leaves
## the house, whatever kind of code it is.
func seek(text: String) -> void:
	shut()
	code=tidy(text)
	if code.length()==8 and decode(code).is_empty():
		code=""
		net.status="CHECK THAT CODE / ONE CHARACTER IS WRONG"
		return
	seeking=true
	reach=LOOKING
	clock=0
	knock=0
	net.waiting=true
	net.connect_time=0
	net.status="LOOKING FOR ROOM "+pretty(code)
	beacon=PacketPeerUDP.new()
	if beacon.bind(0,"0.0.0.0")==OK: beacon.set_broadcast_enabled(true)
	else: beacon=null

func tend_beacon(dt: float) -> void:
	if beacon:
		while beacon.get_available_packet_count()>0:
			var said := beacon.get_packet().get_string_from_ascii()
			var from := beacon.get_packet_ip()
			if hosting and code!="" and said==ASKED+code:
				beacon.set_dest_address(from,beacon.get_packet_port())
				beacon.put_packet((HERE+code+" "+str(net.port)).to_ascii_buffer())
			elif seeking and said.begins_with(HERE+code+" "):
				var port := said.get_slice(" ",1).to_int()
				reach=WIFI
				arrive(from,port)
				return
	if not seeking or reach!=LOOKING: return
	knock-=dt
	if beacon and knock<=0:
		knock=.2
		for place in neighbours():
			for i in 4:
				beacon.set_dest_address(place,BEACON+i)
				beacon.put_packet((ASKED+code).to_ascii_buffer())
	if clock<.9: return
	if beacon: beacon.close()
	beacon=null
	if code.length()==8:
		var spot := decode(code)
		reach=DIRECT
		arrive(spot.ip,spot.port)
	elif relay!="":
		if lookup<0 and wire==null: dial_relay()
	else: net.lost("NO ROOM "+code+" ON THIS WI-FI")

func arrive(ip: String, port: int) -> void:
	if beacon: beacon.close()
	beacon=null
	if not net.dial(ip,port): net.lost("COULD NOT REACH THAT ROOM")

static func neighbours() -> Array:
	var places := ["127.0.0.1"]
	for ip in IP.get_local_addresses():
		if ":" in ip or ip.begins_with("127.") or ip.begins_with("169.254."): continue
		places.append(ip.left(ip.rfind("."))+".255")
	return places

# ---------------------------------------------------------------- room server

func dial_relay() -> void:
	hang_up()
	greeted=false
	patience=6.0
	beat=0
	lookup=IP.resolve_hostname_queue_item(relay.get_slice(":",0),IP.TYPE_IPV4)
	if lookup<0: relay_failed()

func say(message: Dictionary) -> void:
	message.v=net.VERSION
	wire.put_data((JSON.stringify(message)+"\n").to_utf8_buffer())

func tend_relay(dt: float) -> void:
	if redial>0:
		redial-=dt
		if redial<=0: dial_relay()
	if lookup>=0:
		patience-=dt
		var state := IP.get_resolve_item_status(lookup)
		if state==IP.RESOLVER_STATUS_WAITING and patience>0: return
		relay_ip=IP.get_resolve_item_address(lookup)
		IP.erase_resolve_item(lookup)
		lookup=-1
		wire=StreamPeerTCP.new()
		if state!=IP.RESOLVER_STATUS_DONE or wire.connect_to_host(relay_ip,int(relay.get_slice(":",1)) if ":" in relay else RELAY_PORT)!=OK:
			relay_failed()
		return
	if wire==null: return
	wire.poll()
	if wire.get_status()==StreamPeerTCP.STATUS_CONNECTED:
		if not greeted:
			greeted=true
			wire.set_no_delay(true)
			say({"do":"host","want":code} if hosting else {"do":"join","code":code})
		beat+=dt
		if beat>12:
			beat=0
			say({"do":"ping"})
		var size := wire.get_available_bytes()
		if size>0: inbox.append_array(wire.get_data(size)[1])
		while wire and inbox.has(10):
			var end := inbox.find(10)
			var said = JSON.parse_string(inbox.slice(0,end).get_string_from_utf8())
			inbox=inbox.slice(end+1)
			patience=30
			if said is Dictionary: heard(said)
	elif wire.get_status()!=StreamPeerTCP.STATUS_CONNECTING:
		relay_failed()
		return
	patience-=dt
	if patience<=0: relay_failed()

func heard(said: Dictionary) -> void:
	if said.has("no"):
		if seeking:
			net.lost(str(said.no).left(40))
		else:
			hang_up()
			relay_failed()
	elif hosting and said.has("code"):
		code=tidy(str(said.code)).left(5)
		reach=RELAY
		note="Works from anywhere."
	elif hosting and said.has("guest"):
		legs.append(pass_for(said.guest,said.get("key")))
	elif seeking and said.has("leg"):
		legs.append(pass_for(said.leg,said.get("key")))
		reach=RELAY
		arrive(relay_ip,int(said.leg))

func pass_for(port, key) -> Dictionary:
	return {"port":clampi(int(port),1,65535),"hello":"BW".to_ascii_buffer()+str(key).hex_decode(),"left":8.0,"wait":0.0}

## The game's own socket has to say hello, so the router at this end lets the
## answers back in and the room server learns which address to use.
func tend_legs(dt: float) -> void:
	for leg in legs.duplicate():
		leg.left-=dt
		leg.wait-=dt
		if leg.left<=0: legs.erase(leg)
		elif leg.wait<=0 and net.multiplayer.multiplayer_peer is ENetMultiplayerPeer:
			leg.wait=.2
			var line: ENetConnection=net.multiplayer.multiplayer_peer.host
			if line: line.socket_send(relay_ip,leg.port,leg.hello)

func relay_failed() -> void:
	hang_up()
	if seeking:
		if reach!=RELAY: net.lost("ROOM SERVER DID NOT ANSWER")
	elif reach==RELAY:
		# Everybody already in the match stays connected through their port.
		note="Room server dropped out. Trying again..."
		redial=4
	else: router_wanted=true

# ---------------------------------------------------------------- home router

func tend_router() -> void:
	if job:
		if job.is_alive(): return
		var found=job.wait_to_finish()
		job=null
		if found is Dictionary:
			if not hosting or not router_wanted:
				if found.has("router"):
					hole=found
					close_port()
			elif found.has("router"):
				router_wanted=false
				hole=found
				code=encode(found.ip,found.port-net_port())
				reach=DIRECT
				note="Works online. The code holds your IP, so friends only."
			else:
				router_wanted=false
				settle(found.why)
	if router_wanted and job==null and hole.is_empty():
		note="Asking your router to open a port..."
		# Made here, because these classes may not be first used on a thread.
		UPNPDevice.new()
		job=Thread.new()
		job.start(ask_router.bind(UPNP.new(),net.port))

func close_port() -> void:
	var old := hole
	hole={}
	if job: return
	job=Thread.new()
	job.start(func():
		old.router.delete_port_mapping(old.port)
		return null)

## Runs on its own thread, because routers can take seconds to answer.
static func ask_router(router: UPNP, inside: int) -> Dictionary:
	if router.discover(700)!=UPNP.UPNP_RESULT_SUCCESS or router.get_gateway()==null or not router.get_gateway().is_valid_gateway():
		return {"why":"Your router will not open a port. Same Wi-Fi only."}
	var ip := router.query_external_address()
	if not public(ip):
		return {"why":"Your provider shares one address. Same Wi-Fi only."}
	for i in SLOTS:
		var port := net_port()+i
		var answer := router.add_port_mapping(port,inside,"Banana Wars","UDP",LEASE)
		if answer==UPNP.UPNP_RESULT_ONLY_PERMANENT_LEASE_SUPPORTED:
			answer=router.add_port_mapping(port,inside,"Banana Wars","UDP",0)
		if answer==UPNP.UPNP_RESULT_SUCCESS: return {"router":router,"ip":ip,"port":port}
	return {"why":"Your router will not open a port. Same Wi-Fi only."}
