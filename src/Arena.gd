## Shared base for every map. A map describes cover, slides, rails, pads and
## supplies in build(). Collision, bot routing and the minimap read the same data.
extends Node3D
const Art := preload("res://src/Art.gd")
const Guns := preload("res://Models/Weapons/Arsenal.gd")
const STEEL := Color("4a5563")
const DARK := Color("2b2f3a")
const YELLOW := Color("ffb91f")
const LEMON := Color("ffe04d")
const WOOD := Color("8f5836")
const PLANK := Color("c98a52")
const SALT := Color("fff3d8")
const BLUE := Color("1f8fb3")
const OXIDE := Color("ea5136")
const LEAF := Color("4fae3a")
const TONNAGE:=20
const CHUNK := 30.0

var label := ""
var tagline := ""
var cover: Array[Rect2] = []
var scenery: Node3D
var random := RandomNumberGenerator.new()
var pieces:=[]
var lifts:=[]
var bins:=[]
var fans:=[]
var pads:=[]       # [position, horizontal direction, forward speed, lift]
var bouncers:=[]   # [position, radius, lift]
var rails:=[]
var spawns: Array[Vector3] = []
var prop_list:=[]
var supply_list: Array[Vector3] = []
var orb_list: Array[Vector3] = []
var heart := Vector3.ZERO
var booth := Transform3D(Basis.IDENTITY,Vector3(0,0,11.7))   # menu portrait spot
var region := Rect2i(-101,-81,203,163)
var cell := .5
var kill_y := -9.0
var splash_tint := Color("4fd6e8")
var spray_tint := Color("bff6ff")
var fall_word := "SPLASHED"
var map_scale := 1.29
var mood := {}
var env: Environment
var sun: DirectionalLight3D
var sky_paint: ShaderMaterial
var t := 0.0
var flooded := 0.0
var wet_paints: Array[ShaderMaterial] = []

func _ready() -> void:
	random.seed = 87
	scenery = Art.group(self)
	mood = {
		"zenith":Color("2d7fe0"),"middle":Color("84cbf5"),"horizon":Color("ffe9c9"),"below":Color("8fd0e6"),
		"cloud_lit":Color("fffaf0"),"cloud_dim":Color("b4c3ea"),"sun_tint":Color("ffe9b8"),
		"sun_angle":Vector3(-42,-39,0),"sun_color":Color("ffedcd"),"sun_power":1.35,
		"ambient":.75,"cover":.5,"stars":0.0,"aurora":0.0,"fog":Color("cfe6f2"),"fog_depth":.0016
	}
	build()
	light_rig()
	bake_scenery()

func build() -> void:
	pass

# --------------------------------------------------------------- atmosphere

func light_rig() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = mood.sun_angle
	sun.light_color = mood.sun_color
	sun.light_energy = mood.sun_power
	sun.light_angular_distance = .6
	sun.shadow_enabled = true
	sun.shadow_normal_bias = 1.4
	sun.shadow_bias = .04
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 95
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	sky_paint = ShaderMaterial.new()
	sky_paint.shader = preload("res://src/shaders/sky.gdshader")
	for key in ["zenith","middle","horizon","below","cloud_lit","cloud_dim","sun_tint","cover","stars","aurora"]:
		sky_paint.set_shader_parameter(key,mood[key])
	sky_paint.set_shader_parameter("sun_way",sun.basis.z)
	sky_paint.set_shader_parameter("noise",Art.noise())
	var sky := Sky.new()
	sky.sky_material = sky_paint
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = mood.ambient
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = mood.get("exposure",.7)
	env.tonemap_white = 7.0
	env.fog_enabled = true
	env.fog_light_color = mood.fog
	env.fog_density = mood.fog_depth
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = .3
	env.glow_enabled = true
	env.glow_intensity = .55
	env.glow_strength = 1.0
	env.glow_bloom = .02
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.04
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

## Turn the expensive effects up or down. Level 0 suits integrated graphics.
func set_quality(level: int) -> void:
	env.ssao_enabled = level>=1
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.ssil_enabled = level>=3
	env.ssr_enabled = level>=3
	env.glow_enabled = level>=1
	sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL,DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][level]
	sun.directional_shadow_max_distance = [45,70,95,130][level]

## Merge all fixed parts into one mesh per map sector, so the camera can cull.
func bake_scenery() -> void:
	for piece in pieces:
		Art.bake(piece.node)
		piece.node.reparent(self)
	var parts: Array[MeshInstance3D] = []
	Art.gather(scenery,[],parts)
	var sectors := {}
	for node in parts:
		var at := Art.relative(node,scenery)
		var id := Vector2i((Vector2(at.origin.x,at.origin.z)/CHUNK).round())
		if not sectors.has(id): sectors[id]=Art.Batch.new()
		Art.collect(sectors[id],node,at)
	for node in parts: node.free()
	for id in sectors:
		var node := MeshInstance3D.new()
		node.mesh = sectors[id].commit(Art.toy(),Art.foliage())
		add_child(node)

# ----------------------------------------------------------------- building

func solid(pos: Vector3,size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.collision_layer=4
	wall.collision_mask=0
	var hitbox := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size=size
	hitbox.shape=shape
	wall.add_child(hitbox)
	wall.position=pos
	add_child(wall)
	return wall

## Collision that follows the rendered triangles exactly.
func hull(mesh_arrays: Array, slick := 0.0, at := Transform3D.IDENTITY) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer=4
	body.collision_mask=0
	var points: PackedVector3Array=mesh_arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array=mesh_arrays[Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	faces.resize(index.size())
	for i in index.size(): faces[i]=at*points[index[i]]
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	var hit := CollisionShape3D.new()
	hit.shape=shape
	body.add_child(hit)
	if slick>0: body.set_meta("slick",slick)
	add_child(body)
	return body

func convex(points: PackedVector3Array, at: Transform3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer=4
	body.collision_mask=0
	var shape := ConvexPolygonShape3D.new()
	shape.points=points
	var hit := CollisionShape3D.new()
	hit.shape=shape
	body.add_child(hit)
	add_child(body)
	body.transform=at
	return body

func block(loc: Vector3,w: float,h: float,d: float) -> Node3D:
	var rect:=Rect2(loc.x-w*.5,loc.z-d*.5,w,d)
	var high:=loc.y>1 and is_zero_approx(ground(loc.x,loc.z))
	if not high: cover.append(rect)
	var wall:=solid(loc+Vector3.UP*h*.5,Vector3(w,h,d))
	var base:=Art.group(scenery,loc)
	var health:=TONNAGE if h>2.8 else (3 if w<1 else (8 if h>2 else 5))
	wall.set_meta("panel",pieces.size())
	base.set_meta("panel",pieces.size())
	pieces.append({"node":base,"wall":wall,"rect":rect,"hp":health,"max_hp":health,"size":Vector3(w,h,d),"above":high,"tints":[PLANK,WOOD]})
	return base

func pillar(center:Vector3,size:Vector3) -> void:
	solid(center,size)
	cover.append(Rect2(center.x-size.x*.5,center.z-size.z*.5,size.x,size.z))

func worn(root: Node,pos: Vector3,size: Vector3,color: Color,wood := false) -> MeshInstance3D:
	return Art.finish(Art.box(root,pos,size,color),Art.WOOD if wood else Art.METAL)

func badge(root: Node3D, at: Vector3, size: float) -> void:
	var stamp := Art.group(root,at)
	stamp.scale=Vector3.ONE*size
	# Two printed fingers on a skewed packing stamp.
	stamp.rotation.z = -0.08
	Art.box(stamp,Vector3.ZERO,Vector3(.94,.592,.035),DARK)
	Art.box(stamp,Vector3(0,-.22,.024),Vector3(.82,.032,.017),SALT)
	for j in 2:
		var tip:=Vector3(.157,.127,.035)
		for i in 7:
			var f:=float(i+1)/7
			var end:=Vector3(.157-(.525-j*.26)*f+j*.16*sin(PI*f),.125-.09*f-(.175+j*.044)*sin(PI*f),.035)
			Art.beam(stamp,tip,end,.028+sin(PI*f)*.082,LEMON if j else YELLOW)
			tip=end
	Art.beam(stamp,Vector3(.161,.132,.04),Vector3(.182,.228,.04),.065,LEMON)

## Extrude a cross-section along a path. Used for slides, rails and bridges.
static func sweep(path: PackedVector3Array, profile: PackedVector2Array, closed := false, tilt := 0.0) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	var frames: Array[Basis] = []
	var along := PackedFloat32Array()
	var run := 0.0
	var n := path.size()
	for i in n:
		var ahead := path[(i+1)%n] if closed else path[mini(i+1,n-1)]
		var behind := path[posmod(i-1,n)] if closed else path[maxi(i-1,0)]
		var way := (ahead-behind).normalized()
		var side := way.cross(Vector3.UP).normalized()
		if tilt!=0.0:
			# Bank into the bend, like a bobsled run.
			var bend := (ahead-path[i]).normalized().cross((path[i]-behind).normalized()).y
			side=side.rotated(way,clampf(bend*tilt,-.7,.7))
		frames.append(Basis(side,side.cross(way),-way))
		along.append(run)
		if i<n-1: run+=path[i].distance_to(path[i+1])
	var width := 0.0
	for k in profile.size()-1:
		var a := profile[k]
		var b := profile[k+1]
		var edge := (b-a).normalized()
		var flat := Vector2(-edge.y,edge.x)
		var na := flat
		var nb := flat
		if k>0:
			var before := (a-profile[k-1]).normalized()
			if before.dot(edge)>.8: na=(flat+Vector2(-before.y,before.x)).normalized()
		if k<profile.size()-2:
			var after := (profile[k+2]-b).normalized()
			if after.dot(edge)>.8: nb=(flat+Vector2(-after.y,after.x)).normalized()
		var start := verts.size()
		for i in n:
			var f := frames[i]
			verts.append(path[i]+f.x*a.x+f.y*a.y)
			verts.append(path[i]+f.x*b.x+f.y*b.y)
			normals.append(f.x*na.x+f.y*na.y)
			normals.append(f.x*nb.x+f.y*nb.y)
			uvs.append(Vector2(width,along[i]))
			uvs.append(Vector2(width+a.distance_to(b),along[i]))
		width+=a.distance_to(b)
		for i in (n if closed else n-1):
			var q := start+i*2
			var r := start+((i+1)%n)*2
			index.append_array(PackedInt32Array([q,r,q+1,q+1,r,r+1]))
	var arrays := Art.blank()
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=index
	return arrays

## Add raw geometry to the sector bake.
func shape(arrays: Array, color: Color, kind := 0, at := Transform3D.IDENTITY, parent: Node3D = null) -> MeshInstance3D:
	var node := Art.part(parent if parent else scenery,Art.solid_of(arrays),Vector3.ZERO,Vector3.ONE,color)
	node.transform=at
	return Art.finish(node,kind)

static func smooth_path(knots: Array, step := 1.0, closed := false) -> PackedVector3Array:
	var curve := Curve3D.new()
	curve.bake_interval=step
	var n := knots.size()
	for i in n+int(closed):
		var k := i%n
		var before: Vector3 = knots[posmod(k-1,n)] if closed else knots[maxi(k-1,0)]
		var after: Vector3 = knots[(k+1)%n] if closed else knots[mini(k+1,n-1)]
		var lean: Vector3 = (after-before)/6.0
		curve.add_point(knots[k],-lean,lean)
	var points := curve.get_baked_points()
	if closed: points.remove_at(points.size()-1)
	return points

static func tube_profile(radius: float, sides := 8) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides+1: out.append(Vector2.RIGHT.rotated(-TAU*i/sides)*radius)
	return out

## A grind rail. Fighters who land on it lock on and pick up speed.
func rail(knots: Array, color: Color, kind := 9, closed := false, posts := 0.0) -> void:
	var points := smooth_path(knots,1.0,closed)
	shape(sweep(points,tube_profile(.13),closed),color,kind)
	var marks := PackedFloat32Array([0.0])
	var bounds := AABB(points[0],Vector3.ZERO)
	for i in range(1,points.size()):
		marks.append(marks[i-1]+points[i].distance_to(points[i-1]))
		bounds=bounds.expand(points[i])
	var total := marks[-1]+(points[0].distance_to(points[-1]) if closed else 0.0)
	rails.append({"points":points,"marks":marks,"length":total,"closed":closed,"bounds":bounds.grow(1.6)})
	if posts>0:
		var next := posts*.5
		for i in points.size():
			if marks[i]<next: continue
			next+=posts
			var foot := ground(points[i].x,points[i].z)
			if points[i].y-foot>.3 and points[i].y-foot<9:
				Art.finish(Art.beam(scenery,Vector3(points[i].x,foot-.2,points[i].z),points[i],.14,color),kind)

func rail_point(id: int, at: float) -> Array:
	var item: Dictionary=rails[id]
	var points: PackedVector3Array=item.points
	var marks: PackedFloat32Array=item.marks
	var s := fposmod(at,item.length) if item.closed else clampf(at,0,item.length)
	var i := clampi(marks.bsearch(s)-1,0,points.size()-1)
	var j := (i+1)%points.size() if item.closed else mini(i+1,points.size()-1)
	if i==j: i=maxi(0,j-1)
	var span := points[i].distance_to(points[j])
	return [points[i].lerp(points[j],clampf((s-marks[i])/maxf(span,.001),0,1)),(points[j]-points[i]).normalized()]

func rail_near(at: Vector3, reach: float) -> Array:
	var best := reach*reach
	var pick := []
	for id in rails.size():
		var item: Dictionary=rails[id]
		if not item.bounds.has_point(at): continue
		var points: PackedVector3Array=item.points
		for i in points.size():
			var gap := at.distance_squared_to(points[i])
			if gap<best:
				best=gap
				pick=[id,item.marks[i]]
	return pick

## A banked half-pipe filled with flowing juice.
func chute(knots: Array, width: float, depth: float, shell: Color, kind: int, juice: ShaderMaterial, step := 1.3, tilt := 2.6) -> PackedVector3Array:
	var points := smooth_path(knots,step)
	var bowl := PackedVector2Array()
	for i in 11:
		var a := PI*(i/10.0)
		bowl.append(Vector2(-cos(a)*width*.5,depth-sin(a)*depth))
	var inner := sweep(points,bowl,false,tilt)
	var lining := MeshInstance3D.new()
	lining.mesh=Art.solid_of(inner)
	lining.material_override=juice
	add_child(lining)
	hull(inner,1.0)
	var rim := .34
	var outer := PackedVector2Array([Vector2(width*.5,depth),Vector2(width*.5,depth+.13),Vector2(width*.5+rim,depth+.13)])
	for i in range(10,-1,-1):
		var a := PI*(i/10.0)
		outer.append(Vector2(-cos(a)*(width*.5+rim),depth-sin(a)*(depth+rim)))
	outer.append_array(PackedVector2Array([Vector2(-width*.5-rim,depth+.13),Vector2(-width*.5,depth+.13),Vector2(-width*.5,depth)]))
	shape(sweep(points,outer,false,tilt),shell,kind)
	return points

func booster(at:Vector3,dir:Vector3,speed:=17.0,lift_speed:=12.5) -> void:
	var pad:=Art.group(scenery,at)
	pad.rotation.y=atan2(-dir.x,-dir.z)
	Art.box(pad,Vector3.ZERO,Vector3(3.26,.12,4.04),DARK)
	for i in [-1,0,1]:
		for s in [-1,1]:
			Art.beam(pad,Vector3(0,.07,i*1.16-.41),Vector3(s*1.33,.07,i*1.16+.38),.162,Color("ffd92a"),true)
	pads.append([at,dir,speed,lift_speed])

## Whipped cream you can bounce on.
func bouncer(at: Vector3, radius: float, power: float, color := Color("fff7ea"), cherry := true) -> void:
	var rows := []
	for i in 5:
		var r := radius*(1.0-i*.19)
		var y := radius*.42*i
		rows.append_array([Vector2(r*.86,y),Vector2(r,y+radius*.13),Vector2(r*.97,y+radius*.27),Vector2(r*.8,y+radius*.4)])
	rows.push_front(Vector2(0,0))
	rows.append_array([Vector2(radius*.1,radius*2.28),Vector2(0,radius*2.4)])
	var swirl := Art.turned(scenery,rows,color,Art.CREAMY,28)
	swirl.position=at
	if cherry: Art.finish(Art.oval(scenery,at+Vector3.UP*radius*2.5,Vector3.ONE*radius*.62,Color("e3193c")),Art.GLOSS)
	bouncers.append([at,radius,power])

## A round, tapering tube along a path. Bananas, horns and tails.
static func loft(path: PackedVector3Array, radii: PackedFloat32Array, sides: int, ridge: float, hint := Vector3.UP) -> ArrayMesh:
	var rows := []
	for i in path.size():
		var way := (path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var side := way.cross(hint).normalized()
		var up := side.cross(way)
		var row := []
		for j in sides+1:
			var a := -TAU*j/sides
			var r := radii[i]*(1.0+ridge*cos(a*5.0))
			row.append(path[i]+side*cos(a)*r+up*sin(a)*r)
		rows.append(row)
	return Art.surface(rows)

## The rock under a floating island: a lathe with a broken, weathered surface.
func crag(at: Vector3, radius: float, depth: float, color: Color, sides := 40) -> void:
	var rows := []
	var seed_at := random.randf()*90.0
	for j in 10:
		var f := j/9.0
		var row := []
		for i in sides+1:
			var a := -TAU*(i%sides)/sides
			var rough := sin(a*3.0+seed_at+f*4.0)*.09+sin(a*7.0+seed_at*2.0-f*9.0)*.07+sin(a*13.0+f*17.0)*.04
			var r := radius*pow(1.0-f,.62)*(1.0+rough*minf(f*4.0,1.0))+.02
			row.append(Vector3(cos(a)*r,-depth*f*(1.0+rough*.7)-(.0 if j else .0),sin(a)*r))
		rows.append(row)
	Art.finish(Art.part(scenery,Art.surface(rows),at,Vector3.ONE,color),Art.STONE)

# ------------------------------------------------------------------ queries

func ground(_x: float, _z: float) -> float:
	return 0.0

func walkable(_x: float, _z: float) -> bool:
	return true

func slick_at(body: Object, _at: Vector3) -> float:
	var value: float = body.get_meta("slick",0.0) if body else 0.0
	return maxf(value,flooded)

func area_name(_at: Vector3) -> String:
	return label

func damage(index:int,power:int,push:=Vector3.ZERO) -> bool:
	var piece=pieces[index]
	if piece.hp<=0: return false
	if power<piece.hp:
		piece.hp-=power
		return false
	remove_cover(index,true,push)
	get_parent().net.broadcast("break",[index])
	return true

func remove_cover(index:int,effects:=true,push:=Vector3.ZERO) -> void:
	var piece=pieces[index]
	if piece.hp<=0: return
	piece.hp=0
	piece.node.hide()
	piece.wall.collision_layer=0
	cover.erase(piece.rect)
	get_parent().nav_dirty=true
	if effects:
		get_parent().vfx.rubble(piece.wall.position,piece.size,piece.tints,clampi(roundi(piece.size.length()*2.4),6,15),push)
		get_parent().vfx.dust(piece.wall.position,Vector3.DOWN,9)
		get_parent().sound.at("smash",piece.wall.position,get_parent().player.position)

func reset_cover() -> void:
	for piece in pieces:
		if piece.hp<=0:
			piece.node.show()
			piece.wall.collision_layer=4
			if not piece.above: cover.append(piece.rect)
			get_parent().nav_dirty=true
		piece.hp=piece.max_hp

func broken_ids() -> Array:
	var indices:=[]
	for i in pieces.size():
		if pieces[i].hp<=0: indices.append(i)
	return indices

func advance(_age: float) -> void:
	pass

func flood(amount: float) -> void:
	flooded=amount
	for mat in wet_paints: mat.set_shader_parameter("flood",amount*.6)

# ------------------------------------------------------------ shared scenery

func palm(parent: Node, pos: Vector3, h: float) -> void:
	var tree := Art.group(parent,pos)
	tree.rotation.y = random.randf_range(0,TAU)
	var top := Vector3.ZERO
	for i in 9:
		var base := top
		top += Vector3(0.26-0.06*i,h/9,0)
		var log_part := Art.disc(tree,(base+top)*0.5,0.62-0.029*i,base.distance_to(top)+0.05,PLANK if i%2 else Color("b57a4a"),0.84)
		Art.finish(log_part,Art.WOOD)
		log_part.quaternion = Quaternion(Vector3.UP,base.direction_to(top))
	for i in 15:
		var leaf := Art.group(tree,top)
		leaf.rotation.y = i*2.4
		leaf.rotation.z = 0.12 + i%3*0.31
		var blade := Art.part(leaf,frond(i%3), Vector3.ZERO,Vector3.ONE*(1.0-0.083*(i%3)),[Color("3f9a34"),Color("63bf3c"),Color("9ccf45")][i%3])
		blade.set_meta("leaf",true)
	for i in 3:
		Art.finish(Art.oval(tree, top+Vector3(cos(i*2),-0.7,sin(i*2))*0.487,Vector3.ONE*0.664, Color("8a4a26")),Art.WOOD)

static func frond(style: int) -> ArrayMesh:
	var mesh_key := "frond"+str(style)
	if not Art.shapes.has(mesh_key):
		var rows := []
		for j in 9:
			var f := j/8.0
			var r := 0.01+sin(PI*f)*(.71 if j%3 else .43)
			var p := Vector3(4.08*f,2.61*f-4.19*f*f,0)
			rows.append([p+Vector3(0,-0.32*r,r),p,p+Vector3(0,-0.32*r,-r)])
		Art.shapes[mesh_key] = Art.surface(rows)
	return Art.shapes[mesh_key]

## Drifts of cloud below and around floating maps.
func clouds(count: int, inner: float, outer: float, low: float, high: float, tint: Color) -> void:
	var multi := MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_colors=true
	var ball := SphereMesh.new()
	ball.radial_segments=16
	ball.rings=8
	multi.mesh=ball
	multi.instance_count=count*7
	for i in count:
		var way := Vector2.from_angle(random.randf()*TAU)*random.randf_range(inner,outer)
		var at := Vector3(way.x,random.randf_range(low,high),way.y)
		var size := random.randf_range(7,19)*(1.0+way.length()/260.0)
		for j in 7:
			var off := Vector3(random.randf_range(-1,1),random.randf_range(-.12,.22),random.randf_range(-.6,.6))*size
			var puff := size*random.randf_range(.5,1.05)*(1.2-off.length()/size*.5)
			multi.set_instance_transform(i*7+j,Transform3D(Basis.IDENTITY.scaled(Vector3(puff*1.25,puff*.72,puff)),at+off))
			multi.set_instance_color(i*7+j,Color(tint.lightened(random.randf()*.3),Art.code(Art.CREAMY)))
	var node := MultiMeshInstance3D.new()
	node.multimesh=multi
	node.material_override=Art.toy()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.name="Clouds"
	add_child(node)

func water(size: float, y: float, deep: Color, shallow: Color) -> ShaderMaterial:
	var mat := juice_paint(deep,shallow,0.0)
	var sheet := PlaneMesh.new()
	sheet.size=Vector2(size,size)
	var node := MeshInstance3D.new()
	node.mesh=sheet
	node.material_override=mat
	node.position.y=y
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mat

func juice_paint(deep: Color, shallow: Color, flow: float, shine := 0.0, grain := Vector2(.09,.09)) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=preload("res://src/shaders/lagoon.gdshader")
	mat.set_shader_parameter("noise",Art.noise())
	mat.set_shader_parameter("deep",deep)
	mat.set_shader_parameter("shallow",shallow)
	mat.set_shader_parameter("flow",flow)
	mat.set_shader_parameter("glow",shine)
	mat.set_shader_parameter("grain",grain)
	return mat
