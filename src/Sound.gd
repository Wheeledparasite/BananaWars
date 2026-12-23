extends Node

const MIX := {
	"rifle": -6.8, "scatter": -4.0, "rocket": -5.0, "rail": -6.0,
	"jump": -12.5, "slash": -6.0, "click": -14.0,
	"hit": -11.5, "crit": -10.0, "hurt": -7.0, "pop": -8.0, "thump": -7.5,
	"boom": -6.0, "clear": -10.0, "lose": -10.0,
	"step": -18.5, "slide": -11.0, "land": -13.0, "skid": -8.0,
	"unlatch": -11.0, "mag": -9.0, "rack": -10.0,
	"zap": -9.0, "thunder": -4.0, "whoosh": -9.5, "splash": -7.5, "boing": -9.0, "smash": -7.0,
	"bonk": -7.0, "quack": -10.0, "honk": -12.0, "magic": -10.0, "fanfare": -10.0, "tick": -13.0, "grind": -15.0
}
var muted := false:
	set(value):
		muted = value
		AudioServer.set_bus_mute(0,value)

var clips := {}
var players: Array[AudioStreamPlayer] = []
@onready var track := AudioStreamPlayer.new()
var channel := 0

func _ready() -> void:
	for clip in MIX:
		clips[clip] = load("res://sounds/arcade/"+clip+".wav")
	for i in 32:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		players.append(voice)
	track.stream = preload("res://sounds/arcade/surf.wav")
	track.volume_db = -14.0
	add_child(track)

func _exit_tree() -> void:
	track.stop()
	for voice in players:
		voice.stop()

func start_music() -> void:
	if DisplayServer.get_name() != "headless":
		track.play()

func stop_music() -> void:
	track.stop()

func play(clip: String, pitch := 1.0, db := 0.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var voice := players[channel]
	channel = (channel+1)%players.size()
	voice.stream = clips[clip]
	voice.volume_db = MIX[clip]+db
	voice.pitch_scale = pitch
	voice.play()

func at(clip: String, pos: Vector3, ear: Vector3, pitch := 1.0, own := false) -> void:
	var attenuation := 0.0 if own else -6.5-minf(27,0.56*pos.distance_to(ear))
	play(clip,pitch,attenuation)

func volume(master: int, music: int) -> void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(master*0.1,0.0001)))
	track.volume_db = linear_to_db(maxf(music*0.1,0.0001))-9.0
