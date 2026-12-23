## Each owner gets an implicit union of short segments on each floor.
## The same links define both the print on the ground and the trip radius.
## On slopes every link is laid flush with the ground it was spilled on.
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
	for pool in game.pools: pool.node.queue_free()
	game.pools.clear()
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
	add_child(node)
	node.position=at
	var prev=at
	var key:=Vector3i(fighter.seat,0,0)
	var tilt:Vector3=slope(at)
	for i in range(game.pools.size()-1,-1,-1):
		var last=game.pools[i]
		if last.owner==fighter:
			if last.node.position.distance_squared_to(at)<4.4 and last.life>life-1.05:
				prev=last.node.position
				# Stay in the same sheet while the ground keeps the same plane.
				var plane:=Plane(last.tilt,last.root)
				if absf(plane.distance_to(at))<.09 and last.tilt.dot(tilt)>.985:
					key=last.band
					tilt=last.tilt
			break
	if link.is_finite(): prev=link
	if key.y==0:
		sheet+=1
		key.y=sheet
	var root:Vector3=at
	var count:=0
	for i in range(game.pools.size()-1,-1,-1):
		if game.pools[i].band!=key: continue
		root=game.pools[i].root
		count+=1
		# Keep the hit area and the shader limit in lockstep during hose fire.
		if count>=MAX_MARKS:
			game.pools[i].node.queue_free()
			game.pools.remove_at(i)
	game.pools.append({"owner":fighter,"node":node,"band":key,"start":prev,"life":life,"tilt":tilt,"root":root})
	dirty=true
	return prev

var sheet:=0

func slope(at:Vector3) -> Vector3:
	var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.5,at+Vector3.DOWN*.7,4)
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	return hit.normal if hit else Vector3.UP

func tick(dt:float,authoritative:bool) -> void:
	for i in range(game.pools.size()-1,-1,-1):
		var pool=game.pools[i]
		pool.life-=dt
		if pool.life<=0:
			pool.node.queue_free()
			game.pools.remove_at(i)
			dirty=true
			continue
		var a:Vector3=pool.start
		var b:Vector3=pool.node.position
		for other in game.fighters:
			if not other.alive() or not other.is_on_floor(): continue
			if absf(b.x-other.position.x)>3.0 or absf(b.z-other.position.z)>3.0: continue
			var point:Vector3=a if a==b else Geometry3D.get_closest_point_to_segment(other.position,a,b)
			if absf(point.y-other.position.y)>=.48 or point.distance_squared_to(other.position)>=pow(.4+.68*clampf(pool.life*1.9,0,1),2): continue
			# Your own juice is a speed lane. So is anybody's, if you slide.
			if other==pool.owner or other.slide_time>0:
				other.surf=.12
			elif authoritative and other.slip_lock<=0 and other.spawn_lock<=0:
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
		var normal:Vector3=group[0].tilt
		var root:Vector3=group[0].root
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
		# Work in the plane of the slope: x and z of a frame resting on it.
		var frame:=Basis(Quaternion(Vector3.UP,normal))
		var inv:=frame.inverse()
		var data:=PackedVector4Array()
		var widths:=PackedFloat32Array()
		var area:=Rect2()
		for i in range(maxi(0,group.size()-MAX_MARKS),group.size()):
			var pool=group[i]
			var p:Vector3=inv*(pool.start-root)
			var q:Vector3=inv*(pool.node.position-root)
			var a:=Vector2(p.x,p.z)
			var b:=Vector2(q.x,q.z)
			data.append(Vector4(a.x,a.y,b.x,b.y))
			widths.append(.696*clampf(pool.life*1.9,0,1))
			area=Rect2(a,Vector2.ZERO).expand(b) if data.size()==1 else area.expand(a).expand(b)
		area=area.grow(1.06)
		var mid:=area.get_center()
		patch.node.transform=Transform3D(frame*Basis.from_scale(Vector3(area.size.x,1,area.size.y)),root+frame*Vector3(mid.x,.04+key.x*.0015,mid.y))
		patch.paint.set_shader_parameter("area",Vector4(area.position.x,area.position.y,area.size.x,area.size.y))
		patch.paint.set_shader_parameter("count",data.size())
		data.resize(MAX_MARKS)
		widths.resize(MAX_MARKS)
		patch.paint.set_shader_parameter("segments",data)
		patch.paint.set_shader_parameter("widths",widths)
