## Proximity push-to-talk. The microphone is resampled to 12 kHz mu-law, sent to
## the host, and played back in 3D from the speaker's banana. No audio is
## captured unless the talk key is held in an online match.
extends Node
const RATE := 12000
const CHUNK := 360          # 30 ms
const LIMIT := 480
@onready var game=get_parent()
var mic: AudioStreamPlayer
var tap: AudioEffectCapture
var bus := -1
var pending := PackedFloat32Array()
var phase := 0.0
var speakers := {}
var heard := {}
var talking := false
var failed := false

func _ready() -> void:
	set_process(DisplayServer.get_name()!="headless")

## Open the microphone the first time somebody actually talks.
func open_mic() -> bool:
	if mic: return true
	if failed: return false
	bus=AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus,"Mic")
	AudioServer.set_bus_mute(bus,true)
	tap=AudioEffectCapture.new()
	tap.buffer_length=.25
	AudioServer.add_bus_effect(bus,tap)
	mic=AudioStreamPlayer.new()
	mic.stream=AudioStreamMicrophone.new()
	mic.bus="Mic"
	add_child(mic)
	mic.play()
	failed=not mic.playing
	return not failed

func _exit_tree() -> void:
	var found:=AudioServer.get_bus_index("Mic")
	if found>0: AudioServer.remove_bus(found)

func is_speaking(seat: int) -> bool:
	return Time.get_ticks_msec()-heard.get(seat,-9999)<260

func _process(_dt: float) -> void:
	var want: bool=game.chat and game.net.online and game.mode!=game.Mode.PAUSE and game.hud.edit=="" and Input.is_action_pressed("talk")
	if not want:
		if talking:
			talking=false
			if mic: mic.stop()
			pending.clear()
		return
	if not open_mic(): return
	if not talking:
		talking=true
		if not mic.playing: mic.play()
		tap.clear_buffer()
	var frames: PackedVector2Array=tap.get_buffer(tap.get_frames_available())
	var step:=AudioServer.get_mix_rate()/RATE
	# Box-filter down to 12 kHz so sibilants do not fold back as noise.
	while phase+step<=frames.size():
		var total:=0.0
		var a:=int(phase)
		var b:=maxi(a+1,int(phase+step))
		for i in range(a,b): total+=frames[i].x+frames[i].y
		pending.append(total*.5/(b-a))
		phase+=step
	phase=maxf(0,phase-frames.size())
	while pending.size()>=CHUNK:
		var packet:=squash(pending.slice(0,CHUNK))
		pending=pending.slice(CHUNK)
		if packet.is_empty(): continue
		heard[game.net.seat]=Time.get_ticks_msec()
		if game.net.host: spread(game.net.seat,packet)
		else: up.rpc_id(1,packet)

static func squash(samples: PackedFloat32Array) -> PackedByteArray:
	var peak:=0.0
	for v in samples: peak=maxf(peak,absf(v))
	var out:=PackedByteArray()
	# A quiet room is not worth a packet.
	if peak<.006: return out
	out.resize(samples.size())
	for i in samples.size():
		var v:=clampf(samples[i]*1.6,-1,1)
		var bent:=log(1.0+255.0*absf(v))/log(256.0)
		out[i]=clampi(roundi((bent*signf(v)*.5+.5)*255.0),0,255)
	return out

static func expand(packet: PackedByteArray) -> PackedFloat32Array:
	var out:=PackedFloat32Array()
	out.resize(packet.size())
	for i in packet.size():
		var v:=packet[i]/127.5-1.0
		out[i]=signf(v)*(pow(256.0,absf(v))-1.0)/255.0
	return out

@rpc("any_peer","call_remote","unreliable",3)
func up(packet: PackedByteArray) -> void:
	var seat: int=game.net.peer_seat(multiplayer.get_remote_sender_id())
	if seat<0 or packet.size()>LIMIT: return
	spread(seat,packet)
	play(seat,packet)

func spread(seat: int, packet: PackedByteArray) -> void:
	for id in game.net.members:
		if id!=1 and game.net.members[id][0]!=seat: down.rpc_id(id,seat,packet)

@rpc("authority","call_remote","unreliable",3)
func down(seat: int, packet: PackedByteArray) -> void:
	if packet.size()<=LIMIT: play(seat,packet)

func play(seat: int, packet: PackedByteArray) -> void:
	if not game.chat or seat<0 or packet.is_empty(): return
	heard[seat]=Time.get_ticks_msec()
	if DisplayServer.get_name()=="headless": return
	var owner=game.fighters[seat] if seat<game.fighters.size() and game.mode!=game.Mode.TITLE else null
	var voice=speakers.get(seat)
	if not is_instance_valid(voice):
		voice=AudioStreamPlayer3D.new()
		voice.stream=AudioStreamGenerator.new()
		voice.stream.mix_rate=RATE
		voice.stream.buffer_length=.4
		voice.unit_size=9.0
		voice.max_distance=70.0
		voice.volume_db=5.0
		add_child(voice)
		speakers[seat]=voice
	# In the lobby everybody is in earshot.
	var ear: Vector3=get_viewport().get_camera_3d().global_position
	voice.global_position=owner.center() if owner else ear-get_viewport().get_camera_3d().global_basis.z*2.0
	if not voice.playing: voice.play()
	var line: AudioStreamGeneratorPlayback=voice.get_stream_playback()
	if line==null: return
	for v in expand(packet):
		if not line.can_push_buffer(1): break
		line.push_frame(Vector2(v,v))
