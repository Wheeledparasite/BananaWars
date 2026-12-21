extends Control
const Art := preload("res://src/Art.gd")
const Brand := preload("res://src/Brand.gd")
const Guns := preload("res://Models/Weapons/Arsenal.gd")
const FONT := preload("res://gfx/fonts/Barlow-Bold.ttf")
const LANDING := preload("res://gfx/references/Landing.png")
const ICONS := [null,preload("res://gfx/references/Split.png"),null,preload("res://gfx/references/Rifle.png"),preload("res://gfx/references/Knife.png")]
const INK := Color("17140f")
const BLACK := Color("110f0c")
const PAPER := Color("ffefc8")
const GOLD := Color("ffc42a")
const DIM := Color("c2af8f")
const RED := Color("ef4c2c")
const SMOKE := Color("16120ff0")
const MID := Vector2(640,360)
enum Page { HOME, SETUP, SETTINGS, NETWORK, ROOM }
var edit:=""
var draft:=""
var endpoint:=""
var overwrite:=false
var page := Page.HOME
var selected := 0
var rows: Array[Rect2] = []
var unit := 1.0
var base := Vector2.ZERO
var time := 0.0
var icon := TextureRect.new()
var pointer := Vector2.ZERO
var marker_cache := []
var marker_wait := 0.0
@onready var game = get_parent().get_parent()
@onready var player = game.get_node("BananaPlayer")

func _ready() -> void:
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://src/shaders/Icon.gdshader")
	icon.material=mat
	add_child(icon)
	icon.hide()

func home() -> void:
	edit=""
	page = Page.HOME
	selected = 0
	rows.clear()

func _process(dt: float) -> void:
	time += dt
	queue_redraw()

func _physics_process(dt: float) -> void:
	if not game.playing():
		return
	marker_wait -= dt
	if marker_wait <= 0:
		marker_wait = .065
		marker_cache.clear()
		for other in game.fighters:
			if other != player and other.alive() and not player.ray(player.camera.global_position,other.center(),4):
				marker_cache.append(other)

func choices() -> Array:
	if page==Page.NETWORK: return ["CALLSIGN","HOST LOBBY","ADDRESS","JOIN LOBBY","BACK"]
	if page==Page.ROOM:
		return ["START MATCH","BOT SKILL","KILL LIMIT","COPY LAN IP","LEAVE"] if game.net.host else ["LEAVE"]
	if page == Page.SETUP:
		return ["BOTS","BOT SKILL","KILL LIMIT","STARTING WEAPON","PLAY","BACK"]
	if page == Page.SETTINGS:
		return ["VOLUME","MUSIC","MOUSE SPEED","INVERT Y","FULLSCREEN","RESOLUTION","FILM GRAIN","BACK"]
	if game.menu_open: return ["RESUME","SETTINGS","LEAVE"]
	if game.mode == game.Mode.PAUSE:
		return ["RESUME","SETTINGS","RESTART MATCH","MAIN MENU"]
	if game.mode == game.Mode.RESULTS:
		if game.net.online: return ["LOBBY","LEAVE"] if game.net.host else ["LEAVE"]
		return ["REMATCH","MAIN MENU"]
	return ["PLAY","MATCH SETUP","MULTIPLAYER","SETTINGS","QUIT"]

func value(label: String) -> String:
	match label:
		"CALLSIGN":return game.net.nickname if game.net.nickname!="" else "AUTO"
		"ADDRESS":return endpoint if endpoint!="" else "ENTER IP"
		"BOTS": return str(game.bot_count)
		"BOT SKILL": return ["MILD","REGULAR","BRUTAL"][game.skill]
		"KILL LIMIT": return str(game.GOALS[game.goal_idx])
		"STARTING WEAPON": return Guns.NAMES[game.first_gun].to_upper()
		"VOLUME": return "MUTED" if game.muted else str(game.master*10)+"%"
		"MUSIC": return str(game.music*10)+"%"
		"MOUSE SPEED": return "%.1f" % game.sensitivity
		"INVERT Y": return "ON" if game.invert else "OFF"
		"FULLSCREEN": return "ON" if game.fullscreen else "OFF"
		"RESOLUTION": return ["270p","360p","540p","NATIVE"][game.resolution]
		"FILM GRAIN": return "ON" if game.grain else "OFF"
	return ""

func cycle_weapon(direction: int) -> void:
	game.first_gun = posmod(game.first_gun+direction,Guns.NAMES.size())
	player.rig.equip(game.first_gun)
	game.sound.play("rack",1.06)
	game.save()

func choose(direction := 0) -> void:
	if selected>=choices().size(): return
	var action: String = choices()[selected]
	if game.net.waiting:
		if action=="BACK": game.net.close()
		return
	var step := 1 if direction==0 else direction
	if direction and value(action)=="":
		if game.mode == game.Mode.TITLE and page == Page.HOME:
			cycle_weapon(step)
		return
	game.sound.play("click",.87)
	match action:
		"MULTIPLAYER":
			home()
			game.net.status=""
			page=Page.NETWORK
			selected=1
		"CALLSIGN","ADDRESS":
			edit=action
			draft=game.net.nickname if edit=="CALLSIGN" else endpoint
			overwrite=true
		"HOST LOBBY": game.net.host_game()
		"JOIN LOBBY":
			if endpoint.is_empty():
				selected=2
				draft=""
				edit="ADDRESS"
			else:
				game.net.join_game(endpoint)
		"START MATCH":game.net.launch()
		"LOBBY":game.return_to_room()
		"COPY LAN IP":
			DisplayServer.clipboard_set(game.net.address+":"+str(game.net.port))
			game.net.status="LAN ADDRESS COPIED"
		"LEAVE":
			game.net.close()
			return
		"PLAY":
			home()
			game.begin()
		"MATCH SETUP","SETTINGS":
			home()
			page = Page.SETUP if action=="MATCH SETUP" else Page.SETTINGS
		"RESUME": game.pause_game()
		"RESTART MATCH","REMATCH": game.reset(false)
		"MAIN MENU": game.reset(true)
		"QUIT": get_tree().quit()
		"BACK": home()
		"BOTS": game.bot_count=wrapi(game.bot_count+step,1,6)
		"BOT SKILL": game.skill=posmod(game.skill+step,3)
		"KILL LIMIT": game.goal_idx=posmod(game.goal_idx+step,game.GOALS.size())
		"STARTING WEAPON": cycle_weapon(step)
		"VOLUME":
			game.muted=false
			game.master=clampi(game.master+step,0,10)
		"MUSIC": game.music=clampi(game.music+step,0,10)
		"MOUSE SPEED": game.sensitivity=clampf(game.sensitivity+step*.1,.2,3.0)
		"INVERT Y": game.invert=not game.invert
		"FULLSCREEN": game.fullscreen=not game.fullscreen
		"RESOLUTION": game.resolution=posmod(game.resolution+step,4)
		"FILM GRAIN": game.grain=not game.grain
	if page==Page.ROOM and game.net.host:
		game.net.send_roster()
	if page != Page.HOME:
		game.apply_options()
		game.save()

func room() -> void:
	home()
	page=Page.ROOM

func edit_text(ev:InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		finish_edit()
		handle(ev)
		return
	if not ev is InputEventKey or not ev.pressed: return
	if ev.keycode==KEY_ESCAPE:
		edit=""
		return
	if ev.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_TAB]:
		finish_edit()
		selected+=1
		return
	if ev.keycode==KEY_BACKSPACE:
		draft="" if overwrite else draft.left(-1)
		overwrite=false
		return
	if ev.keycode==KEY_A and ev.ctrl_pressed:
		overwrite=true
		return
	var more:=""
	if ev.keycode==KEY_V and ev.ctrl_pressed:
		more=DisplayServer.clipboard_get().strip_edges().left(80)
	elif ev.unicode>=32:
		more=String.chr(ev.unicode)
	for c in more:
		if edit=="CALLSIGN" or c.to_lower() in "0123456789abcdefghijklmnopqrstuvwxyz.-:":
			if overwrite: draft=""
			overwrite=false
			draft+=c
	draft=draft.left(12 if edit=="CALLSIGN" else 64)

func finish_edit() -> void:
	if edit=="CALLSIGN": game.net.nickname=game.net.clean(draft)
	else: endpoint=draft.strip_edges()
	edit=""
	game.save()

func handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_DOWN,KEY_S,KEY_UP,KEY_W:
				var step:=1 if event.keycode in [KEY_DOWN,KEY_S] else -1
				selected=posmod(selected+step,choices().size())
				game.sound.play("click",1.44)
			KEY_LEFT,KEY_A: choose(-1)
			KEY_RIGHT,KEY_D: choose(1)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: choose()
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		pointer=(get_local_mouse_position()-base)/unit
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
		if page==Page.HOME and game.mode==game.Mode.TITLE and Rect2(508,579,399,78).has_point(pointer):
			if click:
				cycle_weapon(-1 if pointer.x<682 else 1)
			return
		for i in rows.size():
			if rows[i].has_point(pointer) and i<choices().size():
				if selected!=i:
					selected=i
					game.sound.play("click",1.46)
				if click:
					if value(choices()[i])!="":
						choose(-1 if pointer.x<rows[i].end.x-131 else 1)
					else:
						choose()
				return

func _draw() -> void:
	if not is_instance_valid(game.player):
		return
	unit=minf(size.x/1280.0,size.y/720.0)
	base=(size-Vector2(1280,720)*unit)*0.5
	basis2()
	rows.clear()
	icon.hide()
	if page in [Page.NETWORK,Page.ROOM]:
		lobby()
		return
	if game.menu_open:
		panel()
		return
	match game.mode:
		game.Mode.PLAY:
			if Input.is_key_pressed(KEY_TAB):
				board(false)
			else:
				gameplay()
		game.Mode.RESULTS: board(true)
		_:
			if page==Page.HOME and game.mode==game.Mode.TITLE:
				title()
			else:
				panel()

func basis2(pos:=Vector2.ZERO,angle:=0.0,scale2:=Vector2.ONE) -> void:
	draw_set_transform(base+pos*unit,angle,scale2*unit)

func text(s:String,x:float,y:float,h:int,col:=PAPER,align:=0.0,border:=0) -> void:
	var extent := FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,h)
	var pt := Vector2(x-align*extent.x,y+(FONT.get_ascent(h)-FONT.get_descent(h))*.5).round()
	if border>0:
		draw_string_outline(FONT,pt,s,HORIZONTAL_ALIGNMENT_LEFT,-1,h,border,BLACK)
	draw_string(FONT,pt,s,HORIZONTAL_ALIGNMENT_LEFT,-1,h,col)

func box(x:float,y:float,w:float,h:float,col:Color) -> void:
	draw_rect(Rect2(x,y,w,h),col)

func arrow(x:float,y:float,dir:int,size_px:float,col:Color) -> void:
	var tip := Vector2(x+dir*size_px,y)
	draw_colored_polygon(PackedVector2Array([Vector2(x,y-size_px),tip,Vector2(x,y+size_px)]),col)

func key(s:String,x:float,y:float,label:String) -> void:
	var w := 14+FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	box(x,y-11,w,22,PAPER)
	text(s,x+w*.5,y-1,14,INK,.5)
	text(label,x+w+9,y-1,16,PAPER,0,2)

func title() -> void:
	# Torn edge on a canvas banner, with hand-painted sign lettering.
	var brush := RandomNumberGenerator.new()
	brush.seed=502
	var shape := PackedVector2Array([Vector2(-4,-2)])
	for i in 122:
		var y := i*6
		shape.append(Vector2(626-y*.246+sin(i*.45)*4+brush.randf_range(-8,12),y-2))
	shape.append(Vector2(-5,728))
	draw_colored_polygon(shape,Color("13120ef8"))
	for i in 340:
		var y := brush.randf_range(0,720)
		var x := 621-y*.246+brush.randf_range(-10,63)
		draw_line(Vector2(x-25,y+6),Vector2(x+brush.randf_range(-22,23),y),Color(INK,brush.randf_range(.28,.97)),brush.randf_range(1,5))
	for i in 1600:
		var x := brush.randf_range(0,560)
		var y := brush.randf_range(0,720)
		box(x,y,brush.randf_range(.75,2.43),1.9,Color("dbac6120"))
	basis2(Vector2(55,56),-.055)
	for i in 3:
		draw_line(Vector2(i*9.0,0),Vector2(i*9.0+6,-13),GOLD,5)
	text("P O R T    P L Á T A N O",41,-6,16,GOLD)
	text("07",492,-6,19,GOLD,1)
	box(244,-8,215,2,Color("926525"))
	basis2(Vector2(52,86),-.055)
	Brand.logo(self)
	basis2()
	list_rows(Vector2(55,368),389,56,30)
	box(0,665,1280,55,Color("13120ff5"))
	key("W S",54,693,"SELECT")
	key("ENTER",204,693,"CONFIRM")
	key("A D",387,693,"WEAPON")
	text("FREE FOR ALL     /     %d BOT%s     /     FIRST TO %d" % [game.bot_count,"S" if game.bot_count!=1 else "",game.GOALS[game.goal_idx]],1225,693,18,GOLD,1)
	basis2(Vector2(505,596),-.029)
	Brand.swipe(self,Rect2(0,0,421,49),SMOKE)
	arrow(40,24,-1,9,GOLD)
	arrow(373,24,1,9,GOLD)
	text("%02d" % (game.first_gun+1),77,23,23,GOLD)
	text(Guns.NAMES[game.first_gun].to_upper(),223,22,27,PAPER,.5)
	basis2()

func list_rows(start:Vector2,w:float,spacing:float,font_size:int) -> void:
	var labels:=choices()
	for i in labels.size():
		var rect := Rect2(start+Vector2(0,spacing*i),Vector2(w,spacing-3))
		rows.append(rect)
		var hot := i==selected
		var color := BLACK if hot else PAPER
		var x := rect.position.x
		var y := rect.get_center().y
		var val := value(labels[i])
		if hot:
			Brand.swipe(self,rect,GOLD)
			arrow(x+20+2*sin(time*6),y,1,10,BLACK)
		else:
			box(x+21,y-2,6,5,Color("967d56"))
		text(labels[i],x+44,y-2,font_size,color)
		if not val.is_empty():
			if labels[i] in ["ADDRESS","CALLSIGN"]:
				if edit==labels[i]:
					val=draft+("|" if sin(time*10)>0 else " ")
				text(val.right(28),x+w-23,y,18,color,1)
				continue
			text(val,x+w-134,y-1,20,color,.5)
			if hot:
				arrow(x+w-223,y,-1,7,INK)
				arrow(x+w-48,y,1,7,INK)

func panel() -> void:
	box(0,0,1280,720,Color("120d0975"))
	box(0,0,670,720,Color("17130ff7"))
	box(664,0,6,720,GOLD)
	var label: String = "MATCH SETUP" if page==Page.SETUP else ("SETTINGS" if page==Page.SETTINGS else "PAUSED")
	text("B A N A N A    W A R S      /      0 7",61,60,16,GOLD)
	text(label,57,119,60,PAPER)
	box(61,162,535,3,GOLD)
	list_rows(Vector2(51,190),562,53,23)
	key("ESC",61,662,"BACK")
	key("A D",180,662,"CHANGE")
	key("M",349,662,"UNMUTE" if game.muted else "MUTE")
	key("F11",479,662,"FULLSCREEN")
	if page==Page.SETUP:
		basis2(Vector2(706,159),-.057)
		box(7,9,525,362,Color("140e0dc7"))
		box(0,0,525,362,PAPER)
		draw_texture_rect(LANDING,Rect2(11,11,503,265),false)
		text("PORT PLÁTANO",20,308,30,INK)
		text("FREE FOR ALL     /     LOCAL BOT MATCH",21,339,16,INK)
		text("07",498,316,55,INK,1)
		box(208,-15,117,42,Color("cba668bc"))
		basis2()
	elif page==Page.HOME:
		box(730,141,481,454,SMOKE)
		text("FIELD NOTES",765,179,27,GOLD)
		var lines := [["WASD  /  ALT","Run  /  walk"],["SPACE","Jump  /  hold to vault"],["C  /  CTRL","Slide"],["LMB  /  RMB","Fire  /  aim"],["Q  /  R","Switch shoulder  /  reload"],["1 – 0  /  WHEEL","Change weapon"],["E  /  LMB","Grab or drop  /  throw"],["G  /  B","Grenade  /  plant or detonate"],["TAB","Standings"]]
		for i in lines.size():
			text(lines[i][0],766,218+34*i,19,GOLD)
			text(lines[i][1],1179,218+34*i,19,PAPER,1)
		text("Shoot while down. Steer with WASD.",764,536,20,PAPER)
		text("Your gold juice is safe. Avoid rival colors.",764,562,20,DIM)

func board(over: bool) -> void:
	box(0,0,1280,720,Color("130f0bc7"))
	box(243,58,794,608,SMOKE)
	box(243,58,794,6,GOLD)
	var label: String = "STANDINGS"
	if over:
		label = "YOU WIN" if game.winner == player else game.winner.callsign+" WINS"
	text(label,291,116,55,GOLD)
	text("FIRST TO  %d"%game.GOALS[game.goal_idx],990,119,20,PAPER,1)
	var table: Array = game.standings()
	for i in 4:
		text(["FIGHTER","KILLS","DEATHS","TRIPS"][i],[322,682,817,961][i],184,17,DIM,0 if i==0 else 1)
	for i in table.size():
		var fighter = table[i]
		var y := 224+i*47
		if fighter==player:
			box(288,y-21,697,43,Color("533d21"))
		box(299,y-12,8,24,fighter.accent)
		text(fighter.callsign,322,y,22,GOLD if fighter==player else PAPER)
		text(str(fighter.kills),682,y,22,GOLD,1)
		text(str(fighter.deaths),817,y,22,PAPER,1)
		text(str(fighter.slips),961,y,22,PAPER,1)
	if over:
		list_rows(Vector2(290,518),420,56,25)
	else:
		text("PORT PLÁTANO     /     FREE FOR ALL",297,601,20,DIM)

func gameplay() -> void:
	var mid:=MID
	var slot: int = player.slot
	var stage: int = player.stage
	if player.hurt_flash > 0:
		for i in 12:
			var alpha: float = player.hurt_flash*0.43*(1-i/12.0)
			draw_rect(Rect2(i*6,i*6,1280-i*12,720-i*12),Color(RED,alpha),false,7)
		var hit: Vector3 = player.basis.inverse()*player.hurt_dir
		var angle := Vector2(hit.x,hit.z).angle()
		draw_arc(mid,68,angle-.32,angle+.32,24,RED,6,true)
	var cam: Camera3D = player.camera
	for other in marker_cache:
		if other.alive() and not cam.is_position_behind(other.center()):
			var lift := 0.81 if other.spill_time>0 else 1.7
			var here := (cam.unproject_position(other.center()+Vector3.UP*lift)-base)/unit
			if here.distance_to(mid)<47:
				continue
			text(other.callsign,here.x,here.y-11,15,PAPER,.5,4)
			box(here.x-24,here.y,48,6,INK)
			box(here.x-23,here.y+1,46*(1-other.stage*.2),4,other.accent.lightened(.22))
	var table: Array=game.standings()
	Brand.swipe(self,Rect2(19,20,236,50),SMOKE)
	text("%02d"%player.kills,42,42,36,GOLD)
	text("/ %02d"%game.GOALS[game.goal_idx],92,46,21,PAPER)
	text("%d / %d"%[table.find(player)+1,table.size()],198,44,18,DIM,1)
	text("LEADER   %s   %02d"%[table[0].callsign,table[0].kills],36,87,16,PAPER,0,4)
	for i in game.feed.size():
		var entry: Dictionary=game.feed[i]
		var label: String=entry.a.callsign+"    ×    "+entry.v.callsign
		text(label,1247,39+i*29,19,GOLD if player==entry.a else PAPER,1,5)
	if not player.alive():
		text("PEELED BY  "+player.killer,640,485,44,GOLD,.5,8)
		text("RESPAWNING IN  %d"%ceili(player.respawn_time),640,531,21,PAPER,.5,6)
		return
	kit()
	if game.notice_time>0:
		text(game.notice,640,135,28,GOLD,.5,7)
	if player.spill_time>0:
		Brand.swipe(self,Rect2(471,534,364,46),SMOKE)
		text("SLIPPING    /    WASD TO ROLL",640,555,19,GOLD,.5)
		box(492,578,296*player.spill_time/player.spill_length,3,GOLD)
	elif game.age < 6.5:
		text("FREE FOR ALL      /      FIRST TO %d      /      TAB  STANDINGS"%game.GOALS[game.goal_idx],640,53,19,PAPER,.5,5)
	Brand.swipe(self,Rect2(22,607,305,86),SMOKE)
	var color:=GOLD if stage<3 else RED
	text("PEEL    %d / 5"%(5-stage),46,628,20,PAPER)
	text("GRIP  %d%%"%roundi(player.DRAG[stage]*100/player.DRAG[0]),266,628,16,color,1)
	for i in 5:
		var point:=Vector2(44+i*46,651)
		draw_colored_polygon(PackedVector2Array([point+Vector2(6,0),point+Vector2(44,0),point+Vector2(38,23),point+Vector2(0,23)]),color if i<5-stage else Color("645746"))
	Brand.swipe(self,Rect2(945,607,337,86),SMOKE)
	text(Guns.NAMES[slot].to_upper(),977,627,20,GOLD)
	if slot<ICONS.size() and ICONS[slot]:
		icon.texture=ICONS[slot]
		var width := 94 if slot!=4 else 36
		icon.position=base+Vector2(978,645)*unit
		icon.size=Vector2(width,33)*unit
		icon.show()
	else:
		for j in mini(11,player.ammo[slot]):
			box(981+j*9,650,5,24,GOLD)
	if slot!=Guns.KNIFE:
		text("%02d"%player.ammo[slot],1173,652,48,PAPER,1)
		text("/%02d"%Guns.CAPACITY[slot],1229,661,21,DIM,1)
	else:
		text("MELEE",1226,651,25,PAPER,1)
	if player.reload_time>0:
		text("RELOADING",640,423,17,PAPER,.5,5)
		box(579,441,122,5,INK)
		box(579,441,122*player.reload_fraction(),5,GOLD)
	var width: float = 6.0+player.bloom*5+player.rig.kick*3+(13 if slot==1 else 0)
	width = lerpf(width,width*0.57,player.zoom)
	for i in 4:
		var axis := Vector2.RIGHT.rotated(PI/2*i)
		draw_line(mid+axis*width,mid+axis*(width+6),INK,4,true)
		draw_line(mid+axis*width,mid+axis*(width+6),Color.WHITE,2.0,true)
		if player.hitmarker>0 or player.killmarker>0:
			axis = axis.rotated(PI/4)
			var dead: bool = player.killmarker>0
			var reach: float = 12.0+player.hitmarker*28.0
			var start_point := mid+axis*(reach-4.0)
			var end_point := mid+axis*(reach+(9.0 if dead else 4.0))
			draw_line(start_point,end_point,INK,5,true)
			draw_line(start_point,end_point,RED if dead else (GOLD if player.critical else PAPER),2.9,true)
	draw_circle(mid,2.45,INK)
	draw_circle(mid,1.4,PAPER)

func lobby() -> void:
	var waiting_room:=page==Page.ROOM
	var net=game.net
	box(0,0,1280,720,Color("160f07a2"))
	box(0,0,648,720,Color("17130ff9"))
	box(648,0,6,720,GOLD)
	text("P O R T    P L Á T A N O      /      0 7",60,57,16,GOLD)
	text("HOST LOBBY" if net.host else ("IN LOBBY" if waiting_room else "MULTIPLAYER"),56,114,57,PAPER)
	box(61,160,530,3,GOLD)
	list_rows(Vector2(49,189),560,58,24)
	if net.status!="": text(net.status,61,524,18,GOLD)
	if edit!="":
		text("Type or paste, then press Enter.",61,574,19,DIM)
	else:
		key("ENTER",60,649,"SELECT")
		key("ESC",235,649,"LEAVE" if waiting_room else "BACK")
	var y:=123
	box(706,y,518,463,SMOKE)
	box(706,y,518,6,GOLD)
	if waiting_room:
		text("CREW MANIFEST",736,y+49,29,GOLD)
		text("%d / 6"%net.members.size(),1191,y+49,24,PAPER,1)
		for i in 6:
			var tag:String=net.name_at(i)
			var role:="BOT" if tag=="" else ("HOST" if i==0 else "PLAYER")
			var cy:=y+100+43*i
			box(738,cy-13,9,25,game.COLORS[i])
			text(game.NAMES[i] if tag=="" else tag,765,cy,19,PAPER if tag!="" else DIM)
			if i==net.seat: text("YOU",992,cy,15,GOLD)
			text(role,1192,cy,16,DIM,1)
		box(737,y+344,452,2,Color("765828"))
		text(("LAN     " if net.host else "HOST    ")+net.address.left(26)+"  /  UDP "+str(net.port),737,y+374,18,GOLD)
		text("Empty slots will play as bots." if net.host else "First to %d    /    Waiting for host"%game.GOALS[game.goal_idx],737,y+414,20,PAPER)
	else:
		text("DIRECT CONNECTION",739,y+58,29,GOLD)
		text("01    HOST",739,y+124,21,PAPER)
		text("Choose a callsign and open a six-seat lobby.",739,y+162,18,DIM)
		text("Share your LAN IP with nearby friends.",739,y+190,18,DIM)
		text("02    JOIN",739,y+249,21,PAPER)
		text("Enter the host's IP, then select Join Lobby.",739,y+281,18,DIM)
		text("Internet play requires a reachable host.",739,y+310,18,DIM)
		box(737,y+350,452,2,Color("765828"))
		text("UDP    %d     /     BOT BACKFILL"%net.PORT,739,y+403,18,GOLD)

func kit() -> void:
	var weapon:String="DETONATE" if player.armed else "BOMB  %d"%player.bombs
	Brand.swipe(self,Rect2(943,560,342,40),SMOKE)
	text("G    FRAG  %d"%player.grenades,977,579,16,GOLD)
	text("B    "+weapon,1230,579,16,PAPER,1)
	if player.shield>0:
		text("HARD SHELL   %ds"%ceili(player.shield),42,582,17,Color("85f8ff"),0,4)
	if player.spill_time<=0:
		if player.carrying>=0:
			text("LMB   THROW      /      E   DROP",640,553,20,GOLD,.5,5)
		else:
			var nearby:int=game.cargo.nearby(player)
			if nearby>=0: text("E    GRAB   "+game.cargo.TITLES[game.cargo.props[nearby].kind],640,553,18,PAPER,.5,5)
	var origin:=Vector2(104,190)
	box(31,119,146,142,Color("1b140ee6"))
	for rect in game.pier.cover:
		draw_rect(Rect2(origin+rect.position*1.29,rect.size*1.29+Vector2.ONE),Color("7f6849"))
	for item in game.cargo.supplies:
		if item.wait>0: continue
		var at:=origin+Vector2(item.pos.x,item.pos.z)*1.29
		draw_circle(at,2,game.cargo.PALETTE[item.kind])
	for rival in game.fighters:
		if not rival.alive():continue
		var point:=origin+Vector2(rival.position.x,rival.position.z)*1.29
		if rival==player:
			var direction:=Vector2(-rival.basis.z.x,-rival.basis.z.z)
			var side:=direction.orthogonal()*4.7
			draw_colored_polygon(PackedVector2Array([point+direction*8,point+side-direction*4,point-side-direction*4]),GOLD)
		elif rival.since_shot<1.1:
			draw_circle(point,3.5,rival.accent.lightened(.3))
	var pos:Vector3=player.position
	var area:="CENTRAL PIER"
	if pos.z>20: area="MARKET"
	elif pos.z< -20: area="REFINERY"
	elif absf(pos.x)>19: area="EAST DOCK" if pos.x>0 else "WEST DOCK"
	text(area,104,247,13,PAPER,.5,2)
