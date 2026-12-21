## Each owner gets an implicit union of short segments on each floor.
## The same links define both the print on the ground and the trip radius.
extends Node3D
const INK := preload("res://src/shaders/slick.gdshader")
const MAX_MARKS := 80
@onready var game=get_parent()
var surfaces:={}
var timer:=0.0
var dirty:=false

func shade(owner_fighter) -> Color:
	if owner_fighter==game.player: return Color("ffe036")
	return owner_fighter.accent.lightened(.21)

func clear_marks() -> void:
	for entry in surfaces.values():
		entry.node.queue_free()
	surfaces.clear()

func history() -> Array:
	var entries:=[]
	for pool in game.pools:
		entries.append([pool.owner.seat,pool.node.position,pool.life,pool.start])
	return entries

func restore(entries:Array) -> void:
	for e in entries: add_mark(game.fighters[e[0]],e[1],e[2],e[3])

func add_mark(fighter,at:Vector3,life:float,link:=Vector3.INF) -> Vector3:
	var node:=Node3D.new()
	game.fx.add_child(node)
	node.position=at
	var band:=Vector2i(fighter.seat,roundi(at.y*12))
	var prev=at
	for i in range(game.pools.size()-1,-1,-1):
		var last=game.pools[i]
		if last.owner==fighter:
			if band==last.band and last.node.position.distance_squared_to(at)<3.6 and last.life>4.25:
				prev=last.node.position
			break
	if link.is_finite(): prev=link
	# Keep the hit area and the shader limit in lockstep during sustained hose fire.
	var count:=0
	for i in range(game.pools.size()-1,-1,-1):
		if game.pools[i].band!=band: continue
		count+=1
		if count>=MAX_MARKS:
			game.pools[i].node.queue_free()
			game.pools.remove_at(i)
	game.pools.append({"owner":fighter,"node":node,"band":band,"start":prev,"life":life})
	dirty=true
	return prev

func tick(dt:float,authoritative:bool) -> void:
	for i in range(game.pools.size()-1,-1,-1):
		var pool=game.pools[i]
		pool.life-=dt
		if pool.life<=0:
			pool.node.queue_free()
			game.pools.remove_at(i)
			dirty=true
			continue
		if not authoritative: continue
		var a:Vector3=pool.start
		var b:Vector3=pool.node.position
		for other in game.fighters:
			if other==pool.owner or not other.alive() or other.slip_lock>0 or other.spawn_lock>0 or not other.is_on_floor(): continue
			var point:Vector3=a if a==b else Geometry3D.get_closest_point_to_segment(other.position,a,b)
			if absf(point.y-other.position.y)<.48 and point.distance_squared_to(other.position)<pow(.4+.68*clampf(pool.life*1.9,0,1),2):
				other.slip(pool.owner)
	timer-=dt
	if dirty or timer<=0:
		rebuild()
		dirty=false
		timer=.095

func rebuild() -> void:
	var groups:={}
	for pool in game.pools:
		if not groups.has(pool.band): groups[pool.band]=[]
		groups[pool.band].append(pool)
	for key in surfaces.keys():
		if not groups.has(key):
			surfaces[key].node.queue_free()
			surfaces.erase(key)
	for key in groups:
		var group:Array=groups[key]
		if not surfaces.has(key):
			var node:=MeshInstance3D.new()
			node.mesh=PlaneMesh.new()
			node.mesh.size=Vector2.ONE
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
			var shader:=ShaderMaterial.new()
			shader.shader=INK
			shader.set_shader_parameter("tint",shade(group[0].owner))
			node.material_override=shader
			add_child(node)
			surfaces[key]={"node":node,"paint":shader}
		var patch=surfaces[key]
		var data:=PackedVector4Array()
		var widths:=PackedFloat32Array()
		var area:=Rect2(Vector2(group[0].start.x,group[0].start.z),Vector2.ZERO)
		for i in range(maxi(0,group.size()-MAX_MARKS),group.size()):
			var pool=group[i]
			var a:=Vector2(pool.start.x,pool.start.z)
			var b:=Vector2(pool.node.position.x,pool.node.position.z)
			data.append(Vector4(a.x,a.y,b.x,b.y))
			widths.append(.696*clampf(pool.life*1.9,0,1))
			area=area.expand(a).expand(b)
		area=area.grow(1.06)
		patch.node.scale=Vector3(area.size.x,1,area.size.y)
		patch.node.position=Vector3(area.get_center().x,group[0].node.position.y+.036+key.x*.001,area.get_center().y)
		patch.paint.set_shader_parameter("count",data.size())
		data.resize(MAX_MARKS)
		widths.resize(MAX_MARKS)
		patch.paint.set_shader_parameter("segments",data)
		patch.paint.set_shader_parameter("widths",widths)
