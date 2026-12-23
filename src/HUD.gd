## Every menu and the match display, drawn as vectors at native resolution.
## Layout uses a virtual canvas 720 units tall whose width follows the window.
extends Control
const Art := preload("res://src/Art.gd")
const Brand := preload("res://src/Brand.gd")
const Guns := preload("res://Models/Weapons/Arsenal.gd")
const Hats := preload("res://src/Hats.gd")
const FONT := preload("res://gfx/fonts/Barlow-Bold.ttf")
const LOUD := preload("res://gfx/fonts/LilitaOne-Regular.ttf")
const INK := Color("1b1030")
const PANEL := Color("1b1030d9")
const SOFT := Color("1b103099")
const PAPER := Color("fff8e7")
const DIM := Color("c9bcd8")
const GOLD := Color("ffcf33")
const PINK := Color("ff5d8f")
const RED := Color("ff4b3e")
const MINT := Color("6ff2c0")
const SKY := Color("7ad7ff")
enum Page { HOME, SETUP, SETTINGS, NETWORK, ROOM }
var edit:=""
var draft:=""
var endpoint:=""
var overwrite:=false
var page := Page.HOME
var selected := 0
var rows: Array[Rect2] = []
var pickers := []
var unit := 1.0
var wide := 1280.0
var tall := 720.0
var mid := Vector2(640,360)
var time := 0.0
var pointer := Vector2.ZERO
var marker_cache := []
var marker_wait := 0.0
var prompt := -1
var glide := 0.0
var skins := {}
var chart: ImageTexture
var chart_of := -1
var pop := 0.0
@onready var game = get_parent().get_parent()
@onready var player = game.get_node("BananaPlayer")

func home() -> void:
	edit=""
	page = Page.HOME
	selected = 0
	rows.clear()
	pickers.clear()

func _process(dt: float) -> void:
	time += dt
	pop = maxf(0,pop-dt*4.0)
	glide = lerpf(glide,float(selected),1.0-exp(-dt*22.0))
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
		prompt = game.cargo.nearby(player) if player.alive() and player.carrying<0 and player.spill_time<=0 else -1

func choices() -> Array:
	if page==Page.NETWORK: return ["CALLSIGN","HOST ROOM","INTERNET PLAY","ROOM CODE","JOIN ROOM","BACK"]
	if page==Page.ROOM:
		return ["START MATCH","MAP","MODE","SCORE LIMIT","CHAOS EVENTS","BOT SKILL","COPY ROOM CODE","LEAVE"] if game.net.host else ["LEAVE"]
	if page == Page.SETUP:
		return ["BOTS","BOT SKILL","MAP","MODE","SCORE LIMIT","CHAOS EVENTS","HAT","STARTING WEAPON","PLAY","BACK"]
	if page == Page.SETTINGS:
		return ["VOLUME","MUSIC","MOUSE SPEED","INVERT Y","FULLSCREEN","GRAPHICS","SCREEN SHAKE","RETRO FILTER","VOICE CHAT","BACK"]
	if game.menu_open: return ["RESUME","SETTINGS","COPY ROOM CODE","LEAVE"] if game.net.rooms.code!="" else ["RESUME","SETTINGS","LEAVE"]
	if game.mode == game.Mode.PAUSE:
		return ["RESUME","SETTINGS","RESTART MATCH","MAIN MENU"]
	if game.mode == game.Mode.RESULTS:
		if game.net.online: return ["LOBBY","LEAVE"] if game.net.host else ["LEAVE"]
		return ["REMATCH","MAIN MENU"]
	return ["PLAY","MATCH SETUP","MULTIPLAYER","SETTINGS","QUIT"]

func value(label: String) -> String:
	match label:
		"CALLSIGN":return game.net.nickname if game.net.nickname!="" else "AUTO"
		"ROOM CODE":return endpoint if endpoint!="" else "TYPE OR PASTE"
		"INTERNET PLAY": return "ON" if game.internet else "OFF"
		"BOTS": return str(game.bot_count)
		"BOT SKILL": return ["MILD","REGULAR","BRUTAL"][game.skill]
		"MAP": return game.STAGE_NAMES[game.stage]
		"MODE": return game.party.TITLES[game.rules]
		"SCORE LIMIT": return str(game.limit())+(" SEC" if game.rules==game.party.BUNCH else "")
		"CHAOS EVENTS": return "ON" if game.chaos else "OFF"
		"HAT": return Hats.NAMES[game.hat]
		"STARTING WEAPON": return Guns.NAMES[game.first_gun].to_upper()
		"VOLUME": return "MUTED" if game.muted else str(game.master*10)+"%"
		"MUSIC": return str(game.music*10)+"%"
		"MOUSE SPEED": return "%.1f" % game.sensitivity
		"INVERT Y": return "ON" if game.invert else "OFF"
		"FULLSCREEN": return "ON" if game.fullscreen else "OFF"
		"GRAPHICS": return game.LOOKS[game.quality]
		"SCREEN SHAKE": return "ON" if game.shaking else "OFF"
		"RETRO FILTER": return "ON" if game.retro else "OFF"
		"VOICE CHAT": return "ON" if game.chat else "OFF"
	return ""

func cycle_weapon(direction: int) -> void:
	game.first_gun = posmod(game.first_gun+direction,Guns.NAMES.size())
	player.rig.equip(game.first_gun)
	game.sound.play("rack",1.06)
	game.save()

func cycle_hat(direction: int) -> void:
	game.hat = posmod(game.hat+direction,Hats.NAMES.size())
	player.rig.wear(game.hat)
	game.sound.play("magic",1.3)
	game.save()

func cycle_map(direction: int) -> void:
	game.set_stage(game.stage+direction)
	game.sound.play("whoosh")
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
	pop=1.0
	match action:
		"MULTIPLAYER":
			home()
			game.net.status=""
			page=Page.NETWORK
			selected=1
		"CALLSIGN","ROOM CODE":
			edit=action
			draft=game.net.nickname if edit=="CALLSIGN" else endpoint
			overwrite=true
		"HOST ROOM": game.net.host_game(game.net.PORT,true)
		"INTERNET PLAY": game.internet=not game.internet
		"JOIN ROOM":
			if endpoint.is_empty():
				selected=3
				draft=""
				edit="ROOM CODE"
			else:
				game.net.join_game(endpoint)
		"START MATCH":game.net.launch()
		"LOBBY":game.return_to_room()
		"COPY ROOM CODE":
			if game.net.rooms.code!="":
				DisplayServer.clipboard_set(game.net.rooms.pretty(game.net.rooms.code))
				game.net.status="CODE COPIED / SEND IT TO YOUR FRIENDS"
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
		"BOTS": game.bot_count=wrapi(game.bot_count+step,1,game.net.MAX_SEATS)
		"BOT SKILL": game.skill=posmod(game.skill+step,3)
		"MAP": cycle_map(step)
		"MODE": game.rules=posmod(game.rules+step,game.party.TITLES.size())
		"SCORE LIMIT": game.goal_idx=posmod(game.goal_idx+step,game.GOALS.size())
		"CHAOS EVENTS": game.chaos=not game.chaos
		"HAT": cycle_hat(step)
		"STARTING WEAPON": cycle_weapon(step)
		"VOLUME":
			game.muted=false
			game.master=clampi(game.master+step,0,10)
		"MUSIC": game.music=clampi(game.music+step,0,10)
		"MOUSE SPEED": game.sensitivity=clampf(game.sensitivity+step*.1,.2,3.0)
		"INVERT Y": game.invert=not game.invert
		"FULLSCREEN": game.fullscreen=not game.fullscreen
		"GRAPHICS": game.quality=posmod(game.quality+step,game.LOOKS.size())
		"SCREEN SHAKE": game.shaking=not game.shaking
		"RETRO FILTER": game.retro=not game.retro
		"VOICE CHAT": game.chat=not game.chat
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
		var join: bool = edit=="ROOM CODE" and ev.keycode!=KEY_TAB
		finish_edit()
		selected+=1
		if join and endpoint!="": choose()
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
			draft+=c if edit=="CALLSIGN" else c.to_upper()
	draft=draft.left(12 if edit=="CALLSIGN" else 64)

func finish_edit() -> void:
	if edit=="CALLSIGN": game.net.nickname=game.net.clean(draft)
	else: endpoint=draft.strip_edges()
	edit=""
	game.save()

func browse(step: int) -> void:
	selected=posmod(selected+step,choices().size())
	game.sound.play("click",1.44)

func handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_DOWN,KEY_S: browse(1)
			KEY_UP,KEY_W: browse(-1)
			KEY_LEFT,KEY_A: choose(-1)
			KEY_RIGHT,KEY_D: choose(1)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: choose()
			KEY_H: if game.mode==game.Mode.TITLE and page==Page.HOME: cycle_hat(1)
			KEY_N: if game.mode==game.Mode.TITLE and page==Page.HOME: cycle_map(1)
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_DOWN: browse(1)
			JOY_BUTTON_DPAD_UP: browse(-1)
			JOY_BUTTON_DPAD_LEFT: choose(-1)
			JOY_BUTTON_DPAD_RIGHT: choose(1)
			JOY_BUTTON_A: choose()
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		pointer=get_local_mouse_position()/unit
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
		for item in pickers:
			if item[0].has_point(pointer):
				if click: call(item[1],-1 if pointer.x<item[0].get_center().x else 1)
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

# ----------------------------------------------------------------- drawing kit

func _draw() -> void:
	if not is_instance_valid(game.player) or not game.pier:
		return
	unit=maxf(.01,minf(size.x/1280.0,size.y/720.0))
	wide=size.x/unit
	tall=size.y/unit
	mid=Vector2(wide,tall)*.5
	place()
	rows.clear()
	pickers.clear()
	if page in [Page.NETWORK,Page.ROOM]:
		lobby()
		return
	if game.menu_open:
		panel()
		return
	match game.mode:
		game.Mode.PLAY:
			gameplay()
			if Input.is_action_pressed("standings"): board(false)
		game.Mode.RESULTS: board(true)
		_:
			if page==Page.HOME and game.mode==game.Mode.TITLE:
				title()
			else:
				panel()

func place(pos:=Vector2.ZERO,angle:=0.0,scale2:=Vector2.ONE) -> void:
	draw_set_transform(pos*unit,angle,scale2*unit)

func text(s:String,x:float,y:float,h:int,col:=PAPER,align:=0.0,border:=0,font: Font=FONT) -> void:
	var extent := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,h)
	var pt := Vector2(x-align*extent.x,y+(font.get_ascent(h)-font.get_descent(h))*.5)
	if border>0:
		draw_string_outline(font,pt,s,HORIZONTAL_ALIGNMENT_LEFT,-1,h,border,Color(INK,col.a))
	draw_string(font,pt,s,HORIZONTAL_ALIGNMENT_LEFT,-1,h,col)

func loud(s:String,x:float,y:float,h:int,col:=PAPER,align:=0.0,border:=0) -> void:
	text(s,x,y,h,col,align,border,LOUD)

func span(s:String,h:int,font: Font=FONT) -> float:
	return font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,h).x

func box(x:float,y:float,w:float,h:float,col:Color) -> void:
	draw_rect(Rect2(x,y,w,h),col)

## Rounded, antialiased panel.
func card(rect:Rect2,col:Color,radius:=12,edge:=Color.TRANSPARENT,border:=0) -> void:
	var id:=[col.to_rgba32(),radius,edge.to_rgba32(),border]
	if not skins.has(id):
		if skins.size()>220: skins.clear()
		var style:=StyleBoxFlat.new()
		style.bg_color=col
		style.set_corner_radius_all(radius)
		style.corner_detail=8
		style.set_border_width_all(border)
		style.border_color=edge
		style.anti_aliasing_size=.7
		skins[id]=style
	draw_style_box(skins[id],rect)

## Horizontal fade from a solid edge into the scene.
func fade(rect:Rect2,a:Color,b:Color) -> void:
	draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),PackedColorArray([a,b,b,a]))

func arrow(x:float,y:float,dir:int,size_px:float,col:Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x,y-size_px),Vector2(x+dir*size_px,y),Vector2(x,y+size_px)]),col)

func key(s:String,x:float,y:float,label:String) -> float:
	var w := 16+span(s,14)
	card(Rect2(x,y-11,w,22),PAPER,6)
	text(s,x+w*.5,y-.5,14,INK,.5)
	text(label,x+w+8,y-.5,15,PAPER,0,4)
	return x+w+8+span(label,15)+20

func bar(x:float,y:float,w:float,h:float,amount:float,col:Color) -> void:
	card(Rect2(x,y,w,h),SOFT,int(h*.5))
	if amount>.01: card(Rect2(x,y,maxf(h,w*clampf(amount,0,1)),h),col,int(h*.5))

# --------------------------------------------------------------------- menus

func title() -> void:
	fade(Rect2(0,0,430,tall),Color("2a1450f2"),Color("2a1450b8"))
	fade(Rect2(430,0,330,tall),Color("2a1450b8"),Color("2a145000"))
	place(Vector2(56,64),-.05)
	Brand.logo(self,time)
	place()
	text("SLIP.  GRAB.  ZAP.  THROW YOUR FRIENDS.",60,348,17,GOLD)
	list_rows(Vector2(48,376),372,55,30,true)
	var y:=tall-34
	var x:=key("W S",54,y,"SELECT")
	x=key("ENTER",x,y,"CONFIRM")
	x=key("A D",x,y,"WEAPON")
	x=key("H",x,y,"HAT")
	key("N",x,y,"MAP")
	# Three quick pickers along the bottom right.
	var list:=[["MAP",game.pier.label,"cycle_map"],["HAT",Hats.NAMES[game.hat],"cycle_hat"],["WEAPON",Guns.NAMES[game.first_gun].to_upper(),"cycle_weapon"]]
	for i in 3:
		var rect:=Rect2(wide-352,tall-250+i*62,316,54)
		var hot:=rect.has_point(pointer)
		card(rect,PANEL,16,GOLD if hot else Color("ffffff22"),2)
		text(list[i][0],rect.get_center().x,rect.position.y+14,12,DIM,.5)
		loud(list[i][1],rect.get_center().x,rect.position.y+35,21,GOLD if hot else PAPER,.5)
		arrow(rect.position.x+24,rect.get_center().y,-1,8,GOLD)
		arrow(rect.end.x-24,rect.get_center().y,1,8,GOLD)
		pickers.append([rect,list[i][2]])
	text(game.pier.tagline,wide-40,tall-270,18,PAPER,1,6)
	text("%s   /   %d BOT%s"%[game.party.brief(),game.bot_count,"S" if game.bot_count!=1 else ""],wide-40,tall-34,16,GOLD,1,5)

func list_rows(start:Vector2,w:float,spacing:float,font_size:int,big:=false) -> void:
	var labels:=choices()
	var hot_y:=start.y+spacing*clampf(glide,0,labels.size()-1)
	card(Rect2(start.x-pop*4,hot_y-pop*2,w+pop*8,spacing-6+pop*4),GOLD,14)
	for i in labels.size():
		var rect := Rect2(start+Vector2(0,spacing*i),Vector2(w,spacing-6))
		rows.append(rect)
		var hot := i==selected
		var color := INK if hot and absf(glide-i)<.5 else PAPER
		var x := rect.position.x+22
		var y := rect.get_center().y
		var val := value(labels[i])
		if big: loud(labels[i],x+(6 if hot else 0),y,font_size,color)
		else: text(labels[i],x,y,font_size,color)
		if val.is_empty(): continue
		if labels[i] in ["ROOM CODE","CALLSIGN"]:
			if edit==labels[i]:
				val=draft+("|" if sin(time*10)>0 else " ")
			text(val.right(28),rect.end.x-22,y,18,color,1)
			continue
		text(val,rect.end.x-134,y,18,color if hot else GOLD,.5)
		if hot:
			arrow(rect.end.x-242,y,-1,7,color)
			arrow(rect.end.x-26,y,1,7,color)

func panel() -> void:
	var paused: bool = game.mode!=game.Mode.TITLE
	if paused: box(0,0,wide,tall,Color("1b103066"))
	fade(Rect2(0,0,650,tall),Color("2a1450fa"),Color("2a1450ea"))
	fade(Rect2(650,0,160,tall),Color("2a1450ea"),Color("2a145000"))
	var label: String = "MATCH SETUP" if page==Page.SETUP else ("SETTINGS" if page==Page.SETTINGS else "PAUSED")
	loud(label,58,84,58,PAPER)
	list_rows(Vector2(44,136),580,48,20)
	var y:=tall-34
	var x:=key("ESC",58,y,"BACK")
	x=key("A D",x,y,"CHANGE")
	x=key("M",x,y,"UNMUTE" if game.muted else "MUTE")
	key("F11",x,y,"FULLSCREEN")
	if page==Page.SETUP:
		loud(game.pier.label,wide-44,tall-116,46,PAPER,1,12)
		text(game.pier.tagline,wide-44,tall-76,19,GOLD,1,6)
		text(game.party.brief(),wide-44,tall-48,17,PAPER,1,6)
	elif page==Page.HOME:
		controls()
		if game.net.rooms.code!="": code_card(Rect2(44,136+48*choices().size()+18,468,140))

func controls() -> void:
	var rect:=Rect2(wide-508,92,464,536)
	card(rect,PANEL,22,Color("ffffff1c"),2)
	loud("HOW TO CAUSE TROUBLE",rect.position.x+28,rect.position.y+36,25,GOLD)
	var lines := [["WASD   ALT","Run   walk"],["SPACE","Jump   hold to vault"],["C   CTRL","Slide. Hold it on syrup and slopes"],["LMB   RMB","Fire   aim"],["E","Lightning grab: props or fallen friends"],["LMB while holding","Throw it   (or them)"],["F","Cast your spell"],["G   B","Grenade   sticky bomb"],["Q   R","Swap shoulder   reload"],["1 - 0   WHEEL","Change weapon"],["T   V","Dance   hold to talk"],["TAB","Standings"]]
	for i in lines.size():
		var y: float=rect.position.y+78+33*i
		text(lines[i][0],rect.position.x+28,y,16,GOLD)
		text(lines[i][1],rect.end.x-28,y,16,PAPER,1)
	text("Land on a rail to grind it. Hit people at full speed to bowl them over.",rect.position.x+28,rect.end.y-26,14,DIM)

func board(over: bool) -> void:
	var table: Array = game.standings()
	var w:=600.0
	var x:=44.0 if over else mid.x-w*.5
	var h:=206.0+table.size()*41
	var y:=maxf(30,mid.y-(h+(150 if over else 0))*.5)
	card(Rect2(x,y,w,h),PANEL,24,Color("ffffff22"),2)
	var label: String = "STANDINGS"
	if over:
		label = "YOU WIN!" if game.winner == player else game.winner.callsign+" WINS"
	loud(label,x+34,y+50,46,GOLD)
	text(game.party.TITLES[game.rules]+"   /   "+game.pier.label,x+36,y+91,15,DIM)
	var heads: Array=["BANANA",["PEELS","SECONDS","POINTS"][game.rules],"DEATHS","FALLS","TRIPS"]
	var spots:=[x+58,x+w-262,x+w-182,x+w-108,x+w-34]
	for i in 5:
		text(heads[i],spots[i],y+126,14,DIM,0 if i==0 else 1)
	for i in table.size():
		var f = table[i]
		var cy: float = y+160+i*41
		if f==player: card(Rect2(x+16,cy-18,w-32,36),Color("ffcf3326"),10)
		card(Rect2(x+32,cy-11,10,22),f.accent,4)
		text(f.callsign,spots[0],cy,20,GOLD if f==player else PAPER)
		if game.voice.is_speaking(f.seat): text(")))",spots[0]+span(f.callsign,20)+10,cy,16,MINT)
		for j in 4:
			text(str([game.score(f),f.deaths,f.falls,f.slips][j]),spots[j+1],cy,20,GOLD if j==0 else PAPER,1)
	if over:
		list_rows(Vector2(x,y+h+18),w,54,24,true)

func lobby() -> void:
	var waiting_room:=page==Page.ROOM
	var net=game.net
	fade(Rect2(0,0,650,tall),Color("2a1450fa"),Color("2a1450ea"))
	fade(Rect2(650,0,wide-650,tall),Color("2a1450ea"),Color("2a145088"))
	loud("YOUR ROOM" if net.host else ("IN LOBBY" if waiting_room else "MULTIPLAYER"),58,84,56,PAPER)
	list_rows(Vector2(44,140),580,52,21)
	if net.status!="": text(net.status,62,582,18,GOLD)
	var foot:=tall-34
	if edit!="":
		text("Type or paste, then press Enter.",62,foot,18,DIM)
	else:
		var x:=key("ENTER",58,foot,"SELECT")
		key("ESC",x,foot,"LEAVE" if waiting_room else "BACK")
	var rect:=Rect2(wide-560,70,512,572)
	card(rect,PANEL,24,Color("ffffff22"),2)
	var left:=rect.position.x+30
	var right:=rect.end.x-30
	var y:=rect.position.y
	if waiting_room:
		loud("THE BUNCH",left,y+44,32,GOLD)
		text("%d / %d"%[net.members.size(),net.MAX_SEATS],right,y+44,22,PAPER,1)
		for i in net.MAX_SEATS:
			var tag:String=net.name_at(i)
			var role:="BOT" if tag=="" else ("HOST" if i==0 else "PLAYER")
			var cy: float=y+86+37*i
			card(Rect2(left,cy-13,10,26),game.COLORS[i],4)
			text(game.NAMES[i] if tag=="" else tag,left+26,cy,20,PAPER if tag!="" else DIM)
			if net.hat_at(i)>0: text(Hats.NAMES[net.hat_at(i)],left+226,cy,13,DIM)
			if i==net.seat: text("YOU",right-92,cy,14,GOLD,1)
			if game.voice.is_speaking(i): text(")))",right-124,cy,16,MINT,1)
			text(role,right,cy,15,DIM,1)
		text(game.pier.label+"   /   "+game.party.TITLES[game.rules],left,y+384,17,PAPER)
		text("Bots fill the rest. V talks." if net.host else "Waiting for the host.",right,y+384,14,DIM,1)
		code_card(Rect2(left-8,y+410,rect.size.x-44,140))
	else:
		loud("PLAY WITH FRIENDS",left,y+50,30,GOLD)
		text("HOST",left,y+110,22,PAPER)
		text("Open a room and send your friends the code.",left,y+142,17,DIM)
		text("Up to eight bananas. Bots fill every empty seat.",left,y+168,17,DIM)
		text("JOIN",left,y+230,22,PAPER)
		text("Type or paste the code and press Enter.",left,y+262,17,DIM)
		text("An IP address works too.",left,y+288,17,DIM)
		text("INTERNET PLAY",left,y+350,22,PAPER)
		var how:=["The room server connects you. Nobody sees your IP.",""] if net.rooms.relay!="" else ["Your router is asked to open a port while you host.","It closes again when you leave."]
		if not game.internet: how=["Off. Only friends on the same Wi-Fi can join you.",""]
		for i in 2: text(how[i],left,y+382+26*i,17,DIM)

## The one thing on this screen that has to be readable from across the room.
func code_card(rect: Rect2) -> void:
	var rooms=game.net.rooms
	card(rect,Color("1b1030"),18,GOLD if rooms.code!="" else DIM,2)
	var x:=rect.position.x+22
	var y:=rect.position.y
	text("ROOM CODE",x,y+24,15,DIM)
	var plain: String=game.net.address+":"+str(game.net.port)
	if game.net.host: text(plain,rect.end.x-22,y+24,14,DIM,1)
	if rooms.code!="": loud(rooms.pretty(rooms.code),rect.get_center().x,y+68,60 if rooms.code.length()==5 else 50,GOLD,.5)
	elif rooms.reach==rooms.LOOKING: loud(".".repeat(1+int(time*3)%3),rect.get_center().x,y+62,56,DIM,.5)
	else: loud(plain,rect.get_center().x,y+68,32,GOLD,.5)
	text(rooms.note,rect.get_center().x,y+116,15,MINT if rooms.reach in [rooms.RELAY,rooms.DIRECT] else PAPER,.5)

# --------------------------------------------------------------------- match

func gameplay() -> void:
	var stage: int = player.stage
	if player.hurt_flash > 0:
		var alpha: float = player.hurt_flash*.9
		for side in 4:
			var a:=Color(RED,alpha)
			var b:=Color(RED,0)
			match side:
				0: fade(Rect2(0,0,150,tall),a,b)
				1: fade(Rect2(wide-150,0,150,tall),b,a)
				2: draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(wide,0),Vector2(wide,90),Vector2(0,90)]),PackedColorArray([a,a,b,b]))
				3: draw_polygon(PackedVector2Array([Vector2(0,tall),Vector2(wide,tall),Vector2(wide,tall-90),Vector2(0,tall-90)]),PackedColorArray([a,a,b,b]))
		var hit: Vector3 = player.basis.inverse()*player.hurt_dir
		var angle := Vector2(hit.x,hit.z).angle()
		draw_arc(mid,72,angle-.32,angle+.32,24,RED,7,true)
	nameplates()
	objective()
	scoreboard()
	feed()
	weather()
	callouts()
	if not player.alive():
		var fell: bool = player.killer==game.pier.fall_word
		loud(game.pier.fall_word+"!" if fell else "PEELED BY "+player.killer,mid.x,tall*.79,46,GOLD,.5,12)
		bar(mid.x-110,tall*.79+40,220,8,1.0-player.respawn_time/2.0,PINK)
		return
	minimap()
	peel_card(stage)
	weapon_card()
	spell_card()
	prompts()
	speaking()
	crosshair()

func screen_point(at:Vector3) -> Vector2:
	return player.camera.unproject_position(at)*Vector2(size)/Vector2(get_viewport().get_visible_rect().size)/unit

func nameplates() -> void:
	var cam: Camera3D = player.camera
	for other in marker_cache:
		if not is_instance_valid(other) or not other.alive() or cam.is_position_behind(other.center()): continue
		var lift := 0.95 if other.spill_time>0 else 1.95
		var here := screen_point(other.get_global_transform_interpolated().origin+Vector3.UP*(1.18+lift*(1.75 if other.big>0 else 1.0)))
		var far: float = cam.global_position.distance_to(other.position)
		var size_px := int(clampf(260.0/maxf(far,8.0),11.0,18.0))
		text(other.callsign,here.x,here.y-13,size_px,Color(PAPER,clampf(1.6-far/70.0,.25,1)),.5,5)
		if game.voice.is_speaking(other.seat): text(")))",here.x+span(other.callsign,size_px)*.5+6,here.y-13,14,MINT,0,4)
		if far<45:
			for i in 5:
				card(Rect2(here.x-26+i*10.6,here.y,9,5),other.accent.lightened(.2) if i<5-other.stage else SOFT,2)

## Points at the golden bunch or the hot banana, clamped to the screen edge.
func objective() -> void:
	if not game.party.beacon.visible: return
	var at: Vector3=game.party.beacon.position
	var cam: Camera3D=player.camera
	var here:=screen_point(at)
	if cam.is_position_behind(at): here=mid+(mid-here).normalized()*2000.0
	var pad:=70.0
	var inside:=Rect2(pad,pad,wide-pad*2,tall-pad*2)
	var spot:=here.clamp(inside.position,inside.end)
	if inside.has_point(here) and cam.global_position.distance_to(at)<16: return
	var tint:=GOLD if game.rules==game.party.BUNCH else Color("ff8a2a")
	draw_circle(spot,17+2*sin(time*6),INK,true,-1,true)
	draw_circle(spot,12+2*sin(time*6),tint,true,-1,true)
	text("%dm"%int(player.position.distance_to(at)),spot.x,spot.y+30,15,PAPER,.5,5)

func scoreboard() -> void:
	var table: Array=game.standings()
	card(Rect2(20,20,214,62),PANEL,18)
	loud(str(game.score(player)),40,51,44,GOLD)
	var x:=46+span(str(game.score(player)),44,LOUD)
	text("/ %d"%game.limit(),x,57,19,DIM)
	var place_now:=table.find(player)+1
	loud(["1ST","2ND","3RD"][place_now-1] if place_now<4 else "%dTH"%place_now,218,51,26,PAPER if place_now>1 else GOLD,1)
	var top=table[0] if table[0]!=player else (table[1] if table.size()>1 else null)
	if top:
		card(Rect2(24,88,8,18),top.accent,4)
		text("%s  %d"%[top.callsign,game.score(top)],40,97,16,PAPER,0,5)

func feed() -> void:
	for i in game.feed.size():
		var entry: Dictionary=game.feed[i]
		var a: String=entry.a.callsign if entry.a else ""
		var v: String=entry.v.callsign
		var how: String=entry.how if entry.how!="" else "peeled"
		var y: float=36.0+i*29
		var alpha:=clampf(entry.life*2.0,0,1)
		var line:=[[a,entry.a.accent.lightened(.35) if entry.a else PAPER],[how.to_lower(),DIM],[v,entry.v.accent.lightened(.35)]]
		var w:=20.0
		for part in line: w+=span(part[0],16)+(9 if part[0]!="" else 0)
		var x:=wide-20-w
		card(Rect2(x,y-13,w,26),Color(INK,.72*alpha),9,Color(GOLD,alpha) if player in [entry.a,entry.v] else Color.TRANSPARENT,2 if player in [entry.a,entry.v] else 0)
		x+=14
		for part in line:
			if part[0]=="": continue
			text(part[0],x,y,16,Color(part[1],alpha))
			x+=span(part[0],16)+9

func weather() -> void:
	var party=game.party
	if party.current>=0:
		var tint: Color=party.TINTS[party.current]
		var name_now: String=party.EVENTS[party.current]
		var w:=span(name_now,20,LOUD)+56
		card(Rect2(mid.x-w*.5,18,w,38),PANEL,19,tint,2)
		loud(name_now,mid.x,36,20,tint,.5)
		bar(mid.x-w*.5+18,61,w-36,4,party.left/12.0,tint)
	if player.hot>0:
		loud("%.1f"%player.hot,mid.x,102,52,Color("ff8a2a") if fmod(player.hot,.5)>.25 else PAPER,.5,14)
		text("TOUCH SOMEBODY TO PASS IT ON",mid.x,140,17,PAPER,.5,6)

func callouts() -> void:
	if game.shout_time>0:
		var age: float=game.shout_time
		var swell:=1.0+.55*pow(clampf((age-1.6)*2.0,0,1),2.0) if age<2.6 else 1.0
		var alpha:=clampf(age*3.0,0,1)
		place(Vector2(mid.x,tall*.245),-.035+.01*sin(time*3.0),Vector2.ONE*swell)
		loud(game.shout,0,0,64,Color(game.shout_tint,alpha),.5,18)
		place()
	if game.notice_time>0:
		text(game.notice,mid.x,tall*.245+52,24,Color(PAPER,clampf(game.notice_time*3.0,0,1)),.5,8)

func peel_card(stage:int) -> void:
	var y:=tall-104
	card(Rect2(20,y,300,84),PANEL,18)
	var color:=GOLD if stage<3 else RED
	loud("PEEL",40,y+22,18,PAPER)
	text("GRIP %d%%"%roundi(player.DRAG[stage]*100/player.DRAG[0]),302,y+22,14,DIM,1)
	for i in 5:
		var on:=i<5-stage
		var jolt:=3.0*sin(time*40.0) if on and player.hurt_flash>.1 else 0.0
		banana(Vector2(56+i*52,y+58+jolt),color if on else Color("5a4a72"),1.0 if on else .86)
	var chips:=[]
	if player.shield>0: chips.append(["HARD SHELL %d"%ceili(player.shield),SKY])
	if player.big>0: chips.append(["BIG %d"%ceili(player.big),GOLD])
	if player.moon>0: chips.append(["MOON JUICE %d"%ceili(player.moon),Color("cfd8ff")])
	if player.comet>0: chips.append(["COMET %d"%ceili(player.comet),Color("ff8a2a")])
	var x:=24.0
	for chip in chips:
		var w:=span(chip[0],15)+22
		card(Rect2(x,y-34,w,26),PANEL,13,chip[1],2)
		text(chip[0],x+w*.5,y-21,15,chip[1],.5)
		x+=w+8

## Little crescent used for the health display.
func banana(at:Vector2,col:Color,s:float) -> void:
	var outer:=PackedVector2Array()
	for i in 13:
		var a:=lerpf(.25,2.85,i/12.0)
		outer.append(at+Vector2(cos(a)*21,sin(a)*17-9)*s)
	for i in 13:
		var a:=lerpf(2.62,.48,i/12.0)
		outer.append(at+Vector2(cos(a)*18,sin(a)*7.5-9)*s)
	draw_colored_polygon(outer,col)
	outer.append(outer[0])
	draw_polyline(outer,INK,1.6,true)

func weapon_card() -> void:
	var slot: int=player.slot
	var x:=wide-320
	var y:=tall-104
	card(Rect2(x,y,300,84),PANEL,18)
	loud(Guns.NAMES[slot].to_upper(),x+22,y+24,21,GOLD)
	if slot!=Guns.KNIFE:
		loud(str(player.ammo[slot]),x+238,y+47,46,PAPER if player.ammo[slot]>Guns.CAPACITY[slot]*.25 else RED,1)
		text("/%d"%Guns.CAPACITY[slot],x+244,y+56,18,DIM)
	else:
		loud("MELEE",x+278,y+46,26,PAPER,1)
	var weapon: String="DETONATE" if player.armed else "BOMB %d"%player.bombs
	text("G  FRAG %d"%player.grenades,x+22,y+60,15,PAPER if player.grenades else DIM)
	text("B  "+weapon,x+104,y+60,15,RED if player.armed else (PAPER if player.bombs else DIM))
	if player.reload_time>0:
		text("RELOADING",mid.x,mid.y+62,16,PAPER,.5,6)
		bar(mid.x-62,mid.y+78,124,7,player.reload_fraction(),GOLD)

func spell_card() -> void:
	var magic=game.magic
	var c:=Vector2(wide-372,tall-62)
	var rolling: bool=player.spell_roll>0
	var id: int=(int(time*18.0)%magic.NAMES.size()) if rolling else player.spell
	var tint: Color=magic.TINTS[id] if id>=0 else Color("5a4a72")
	draw_circle(c,38,PANEL,true,-1,true)
	if id>=0:
		draw_circle(c,31+1.5*sin(time*5.0),Color(tint,.25),true,-1,true)
		draw_arc(c,35,0,TAU,48,tint,4,true)
		glyph(id,c,tint)
		if not rolling:
			card(Rect2(c.x-13,c.y+24,26,22),PAPER,6)
			text("F",c.x,c.y+35,15,INK,.5)
			loud(magic.NAMES[id],c.x-50,c.y-8,21,tint,1,7)
			text(magic.HINTS[id],c.x-50,c.y+15,14,PAPER,1,5)
	else:
		draw_arc(c,35,0,TAU,48,tint,2,true)
		text("SPELL",c.x,c.y,13,DIM,.5)

## Flat icons for the seven spells.
func glyph(id:int,c:Vector2,tint:Color) -> void:
	match id:
		0: draw_colored_polygon(PackedVector2Array([c+Vector2(5,-22),c+Vector2(-13,4),c+Vector2(-2,4),c+Vector2(-6,22),c+Vector2(13,-5),c+Vector2(2,-5)]),tint)
		1:
			for i in 3: draw_arc(c,7+i*6.0,time*3.0+i,time*3.0+i+4.2,24,tint,4,true)
		2:
			banana(c+Vector2(0,2),tint,1.05)
		3:
			draw_circle(c+Vector2(8,8),9,tint,true,-1,true)
			for i in 3: draw_line(c+Vector2(3-i*5,8-i*0+i*5),c+Vector2(-14-i*2,-14+i*9),tint,3,true)
		4:
			var pts:=PackedVector2Array()
			for i in 19: pts.append(c+Vector2(-20+i*2.2,-4+8*sin(i*.62+time*6.0)))
			draw_polyline(pts,tint,5,true)
			for i in pts.size(): pts[i].y+=13
			draw_polyline(pts,tint,4,true)
		5:
			var moon:=PackedVector2Array()
			for i in 17: moon.append(c+Vector2.from_angle(lerpf(-1.9,1.9,i/16.0)+PI)*19)
			for i in 17: moon.append(c+Vector2(9,0)+Vector2.from_angle(lerpf(1.75,-1.75,i/16.0)+PI)*15)
			draw_colored_polygon(moon,tint)
		6:
			for s in [-1,1]:
				draw_line(c+Vector2(-14*s,7*s),c+Vector2(11*s,7*s),tint,5,true)
				arrow(c.x+9*s,c.y+7*s,s,9,tint)

func prompts() -> void:
	var y:=tall*.755
	if player.held_by>=0:
		loud("MASH SPACE!",mid.x+randf_range(-2,2),y,34,PINK,.5,10)
		return
	if player.spill_time>0:
		text("SLIPPING     STEER WITH WASD, KEEP SHOOTING",mid.x,y,17,GOLD,.5,6)
		bar(mid.x-120,y+16,240,7,player.spill_time/maxf(.01,player.spill_length),GOLD)
	elif player.carrying>=0:
		var id: int=player.carrying
		var what: String=game.fighters[id-100].callsign if id>=100 else game.cargo.TITLES[game.cargo.props[id].kind]
		text("LMB  THROW "+what+"        E  DROP",mid.x,y,20,GOLD,.5,6)
	elif prompt>=100 and prompt-100<game.fighters.size():
		loud("E  GRAB "+game.fighters[prompt-100].callsign+"!",mid.x,y,24,PINK,.5,8)
	elif prompt>=0 and prompt<game.cargo.props.size():
		text("E  ZAP + GRAB  "+game.cargo.TITLES[game.cargo.props[prompt].kind],mid.x,y,18,SKY,.5,6)

func speaking() -> void:
	var y:=290.0
	for f in game.fighters:
		if not game.voice.is_speaking(f.seat): continue
		card(Rect2(20,y,span(f.callsign,16)+58,28),PANEL,14,MINT,2)
		text(")))  "+f.callsign,34,y+14,16,MINT)
		y+=34

func crosshair() -> void:
	# Speed arc. It turns pink once a slide is fast enough to bowl people over.
	var pace: float=player.velocity.length()
	if pace>9.0:
		var full:=clampf((pace-8.0)/18.0,0,1)
		var hot: bool=pace>=player.BOWL
		var tint:=PINK if hot else PAPER
		draw_arc(mid,54,PI*.5-.9,PI*.5+.9,32,Color(INK,.45),7,true)
		draw_arc(mid,54,PI*.5+.9-1.8*full,PI*.5+.9,32,Color(tint,.95),4,true)
		if hot: text("BOWLING",mid.x,mid.y+74,13,PINK,.5,5)
	var width: float = 6.0+player.bloom*5+player.rig.kick*3+(13 if player.slot==1 else 0)
	width = lerpf(width,width*0.57,player.zoom)
	for i in 4:
		var axis := Vector2.RIGHT.rotated(PI/2*i)
		draw_line(mid+axis*width,mid+axis*(width+7),Color(INK,.8),5,true)
		draw_line(mid+axis*(width+.5),mid+axis*(width+6.5),Color.WHITE,2.4,true)
		if player.hitmarker>0 or player.killmarker>0:
			axis = axis.rotated(PI/4)
			var dead: bool = player.killmarker>0
			var reach: float = 12.0+player.hitmarker*28.0
			var a := mid+axis*(reach-4.0)
			var b := mid+axis*(reach+(10.0 if dead else 5.0))
			draw_line(a,b,INK,6,true)
			draw_line(a,b,RED if dead else (GOLD if player.critical else PAPER),3.2,true)
	draw_circle(mid,2.8,INK,true,-1,true)
	draw_circle(mid,1.7,PAPER,true,-1,true)

# ------------------------------------------------------------------- minimap

## Shade the walkable cells once per map: height as light, slick runs in colour.
func survey() -> void:
	var pier=game.pier
	chart_of=game.built
	var area: Rect2i=pier.region
	var step:=1 if area.size.x*pier.cell>120 else maxi(1,roundi(.5/pier.cell))
	var w:=area.size.x/step
	var h:=area.size.y/step
	var img:=Image.create(w,h,false,Image.FORMAT_RGBA8)
	var low:=INF
	var high:=-INF
	var tops:=PackedFloat32Array()
	tops.resize(w*h)
	for y in h:
		for x in w:
			var at: Vector2=Vector2(area.position.x+x*step,area.position.y+y*step)*pier.cell
			var level:=NAN
			if pier.walkable(at.x,at.y):
				level=pier.ground(at.x,at.y)
				low=minf(low,level)
				high=maxf(high,level)
			tops[y*w+x]=level
	for y in h:
		for x in w:
			var level:=tops[y*w+x]
			if is_nan(level): continue
			var at:=Vector3((area.position.x+x*step)*pier.cell,level,(area.position.y+y*step)*pier.cell)
			var tone:=.42+.5*(level-low)/maxf(1.0,high-low)
			var col:=Color("8f7bd0").lerp(Color("fff3dc"),tone)
			if pier.slick_at(null,at)>.4: col=pier.spray_tint
			img.set_pixel(x,y,col)
	img.generate_mipmaps()
	chart=ImageTexture.create_from_image(img)

func minimap() -> void:
	if chart_of!=game.built: survey()
	var pier=game.pier
	var frame:=Rect2(20,120,156,156)
	card(frame,PANEL,18)
	var c:=frame.get_center()
	var s: float=146.0/(maxf(pier.region.size.x,pier.region.size.y)*pier.cell)
	var spread: Vector2=Vector2(pier.region.size)*pier.cell*s
	var origin: Vector2=c-(Vector2(pier.region.position)+Vector2(pier.region.size)*.5)*pier.cell*s
	draw_texture_rect(chart,Rect2(c-spread*.5,spread),false,Color(1,1,1,.8))
	for rect in pier.cover:
		draw_rect(Rect2(origin+rect.position*s,rect.size*s+Vector2.ONE),Color("4a3a66"))
	for orb in game.magic.orbs:
		if orb.wait<=0: draw_circle(origin+Vector2(orb.pos.x,orb.pos.z)*s,2.6,Color("d68cff"),true,-1,true)
	for item in game.cargo.supplies:
		if item.wait<=0: draw_circle(origin+Vector2(item.pos.x,item.pos.z)*s,2.0,game.cargo.PALETTE[item.kind],true,-1,true)
	if game.party.beacon.visible:
		var b: Vector2=origin+Vector2(game.party.beacon.position.x,game.party.beacon.position.z)*s
		draw_circle(b,5+sin(time*7),INK,true,-1,true)
		draw_circle(b,3.6+sin(time*7),GOLD,true,-1,true)
	for rival in game.fighters:
		if not rival.alive():continue
		var point: Vector2=origin+Vector2(rival.position.x,rival.position.z)*s
		point=point.clamp(frame.position+Vector2(6,6),frame.end-Vector2(6,6))
		if rival==player:
			var direction:=Vector2(-rival.basis.z.x,-rival.basis.z.z)
			var side:=direction.orthogonal()*5.0
			draw_colored_polygon(PackedVector2Array([point+direction*9,point+side-direction*4,point-side-direction*4]),INK)
			draw_colored_polygon(PackedVector2Array([point+direction*7,point+side*.7-direction*3,point-side*.7-direction*3]),GOLD)
		elif rival.since_shot<1.1 or marker_cache.has(rival):
			draw_circle(point,4.2,INK,true,-1,true)
			draw_circle(point,3.0,rival.accent.lightened(.25),true,-1,true)
	text(pier.area_name(player.position),c.x,frame.end.y+13,13,PAPER,.5,5)
