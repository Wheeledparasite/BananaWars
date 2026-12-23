## Shared mesh and material library. Sizes are full dimensions in world units.
## Models are assembled from simple parts, then bake() folds the parts of each
## rigid piece into one mesh. Colour and finish travel in the vertex colours,
## so a whole crate, gun or city block costs a single draw call.
extends RefCounted

const INK := Color("231c17")
const CREAM := Color("fff6d4")
const GOLD := Color("ffca16")
const RED := Color("fc3554")
const CYAN := Color("20eada")
const BLUE := Color("2363bb")
const FONT := preload("res://gfx/fonts/Barlow-Bold.ttf")
const TOY := preload("res://src/shaders/toy.gdshader")
const LEAFY := preload("res://src/shaders/leaf.gdshader")
## Finishes understood by toy.gdshader. Stored in vertex alpha as n/16.
enum { MATTE, WOOD, METAL, GLOSS, GLOW, MARBLE, WAFFLE, STRIPE, CREAMY, GILT, GRASS, STONE }

static var materials := {}
static var shapes := {}
static var baked := {}
static var cuts := {}

static func group(parent: Node, pos := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = pos
	return node

## Seamless greyscale noise shared by every surface shader.
static func noise() -> Texture2D:
	if not shapes.has("noise"):
		var source := FastNoiseLite.new()
		source.seed = 11
		source.frequency = 0.021
		source.fractal_octaves = 4
		var picture := source.get_seamless_image(256,256)
		picture.generate_mipmaps()
		shapes.noise = ImageTexture.create_from_image(picture)
	return shapes.noise

static func toy() -> ShaderMaterial:
	if not materials.has("toy"):
		var mat := ShaderMaterial.new()
		mat.shader = TOY
		mat.set_shader_parameter("noise",noise())
		materials.toy = mat
	return materials.toy

static func foliage() -> ShaderMaterial:
	if not materials.has("foliage"):
		var mat := ShaderMaterial.new()
		mat.shader = LEAFY
		mat.set_shader_parameter("noise",noise())
		materials.foliage = mat
	return materials.foliage

static func paint(color: Color, flat := false) -> StandardMaterial3D:
	var key := Vector2i(color.to_rgba32(), int(flat))
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.55
		mat.metallic_specular = 0.42
		if flat:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if color.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materials[key] = mat
	return materials[key]

## Emissive colour that blooms. Used for magic and beacons.
static func glow(color: Color, power := 2.4) -> StandardMaterial3D:
	var key := Vector3i(color.to_rgba32(),roundi(power*100),-7)
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var lit := color.srgb_to_linear()*power
		mat.albedo_color = Color(lit.r,lit.g,lit.b,color.a).linear_to_srgb()
		mat.disable_fog = true
		if color.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		materials[key] = mat
	return materials[key]

static func part(parent: Node, mesh: Mesh, pos: Vector3, size: Vector3, color: Color, flat := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint(color, flat)
	node.set_meta("tint",color)
	if flat:
		node.set_meta("kind",GLOW)
	if flat or color.a < 1.0:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = pos
	node.scale = size
	parent.add_child(node)
	return node

## Tag the finish of a part. It takes effect when the part is baked.
static func finish(node: MeshInstance3D, kind: int) -> MeshInstance3D:
	node.set_meta("kind",kind)
	return node

static func box(parent: Node, pos: Vector3, size: Vector3, color: Color, flat := false) -> MeshInstance3D:
	if not shapes.has("box"):
		shapes.box = BoxMesh.new()
	return part(parent, shapes.box, pos, size, color, flat)

static func oval(parent: Node, pos: Vector3, size: Vector3, color: Color, flat := false) -> MeshInstance3D:
	if not shapes.has("oval"):
		var globe := SphereMesh.new()
		globe.radial_segments = 20
		globe.rings = 10
		shapes.oval = globe
	return part(parent, shapes.oval, pos, size, color, flat)

static func disc(parent: Node, pos: Vector3, diameter: float, height: float, color: Color, taper := 1.0, flat := false) -> MeshInstance3D:
	if not shapes.has(taper):
		var tube := CylinderMesh.new()
		tube.radial_segments = 18
		tube.rings = 1
		tube.top_radius = 0.5 * taper
		tube.bottom_radius = 0.5
		tube.height = 1
		tube.set_meta("taper",taper)
		shapes[taper] = tube
	return part(parent, shapes[taper], pos, Vector3(diameter, height, diameter), color, flat)

static func beam(parent: Node, a: Vector3, b: Vector3, width: float, color: Color, flat := false) -> MeshInstance3D:
	var node := box(parent, (a+b)/2, Vector3(width, maxf(0.001, a.distance_to(b)), width), color, flat)
	node.quaternion = Quaternion(Vector3.UP, a.direction_to(b))
	return node

static func ring(parent: Node, pos: Vector3, radius: float, width: float, color: Color, flat := true) -> MeshInstance3D:
	var key := Vector2(radius, width)
	if not shapes.has(key):
		var torus := TorusMesh.new()
		torus.outer_radius = radius
		torus.inner_radius = radius - width
		torus.rings = 40
		torus.ring_segments = 8
		shapes[key] = torus
	return part(parent, shapes[key], pos, Vector3(1, 0.16, 1), color, flat)

static func sign_text(parent: Node, word: String, pos: Vector3, size: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.font = FONT
	label.font_size = 96
	label.pixel_size = size / 96
	label.text = word
	label.modulate = color
	label.outline_size = 12
	label.outline_modulate = INK
	label.position = pos
	label.visibility_range_end = 75.0
	parent.add_child(label)
	return label

## Join rows of cross sections with triangles, including curved fruit and leaves.
static func surface(rows: Array, close := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = rows[0].size()
	for i in rows.size():
		for j in cols:
			st.set_uv(Vector2(j/float(cols-1),i/float(rows.size()-1)))
			st.add_vertex(rows[i][j])
	for i in range(rows.size() - 1):
		for j in range(cols if close else cols-1):
			var a := i*cols + j
			var b := i*cols + (j+1)%cols
			for index in [a, b, a+cols, b, b+cols, a+cols]:
				st.add_index(index)
	st.generate_normals()
	return st.commit()

# A single feathered texture for contact shadows, airborne sand and smoke.
static func soft() -> Texture2D:
	if not shapes.has("soft"):
		var tex := GradientTexture2D.new()
		tex.width = 128
		tex.height = 128
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5,0.5)
		tex.fill_to = Vector2(0.5,0.0)
		tex.gradient = Gradient.new()
		tex.gradient.offsets = PackedFloat32Array([0,0.31,0.59,0.83,1.0])
		tex.gradient.colors = PackedColorArray([Color.WHITE,Color("ffffffec"),Color("ffffff88"),Color("ffffff28"),Color("ffffff00")])
		shapes.soft = tex
	return shapes.soft

static func feather(parent: Node, pos: Vector3, size: Vector2, color: Color, flat := true) -> Sprite3D:
	var node := Sprite3D.new()
	node.texture = soft()
	node.pixel_size = 1.0/128
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.modulate = color
	node.position = pos
	node.scale = Vector3(size.x,size.y,1)
	if flat:
		node.rotation.x = -PI/2
	else:
		node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(node)
	return node

static func shadow(parent: Node, radius: float) -> Node3D:
	return feather(parent,Vector3(0,0.03,0),Vector2(radius*3.0,radius*2.5),Color("1c14307c"))

static func fruit_paint(color: Color, peel := false, gloss := 0.28) -> ShaderMaterial:
	var key := Vector3i(color.to_rgba32(),int(peel),roundi(gloss*100))
	if not materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://src/shaders/fruit.gdshader")
		mat.set_shader_parameter("tint",color)
		mat.set_shader_parameter("peel",peel)
		mat.set_shader_parameter("gloss",gloss)
		materials[key] = mat
	return materials[key]

# Capsule with unit height and diameter. The local Y axis joins the pivots.
static func link(node: Node3D, a: Vector3, b: Vector3, width: float, extra := 0.0) -> void:
	var length := a.distance_to(b)
	node.position = (a+b)*0.5
	node.scale = Vector3(width, length+extra, width)
	if length > 0.0001:
		node.quaternion = Quaternion(Vector3.UP, (b-a)/length)

# Unit cube with bevels, for small parts that keep their own node.
static func bevel(parent: Node, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	if not shapes.has("bevel"):
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rounded(Vector3.ONE,.11))
		shapes.bevel = mesh
	return part(parent,shapes.bevel,pos,size,color)

# ------------------------------------------------------------------ geometry

static func blank() -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	return arrays

## Box with an even rounded edge. UVs run in metres with U along the longest side.
static func rounded(size: Vector3, radius: float) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	var half := size*.5
	var core := (half-Vector3.ONE*radius).max(Vector3.ZERO)
	var steps := 4 if radius>.004 else 2
	for normal: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
		var u := Vector3.RIGHT if normal.x == 0 else Vector3.UP
		var v := u.cross(normal)
		var hu := absf(half.dot(u))
		var hv := absf(half.dot(v))
		var cu := absf(core.dot(u))
		var cv := absf(core.dot(v))
		var us := [-hu,-cu,cu,hu] if steps==4 else [-hu,hu]
		var vs := [-hv,-cv,cv,hv] if steps==4 else [-hv,hv]
		var start := verts.size()
		for i in steps:
			for j in steps:
				var p: Vector3 = normal*absf(half.dot(normal))+u*us[i]+v*vs[j]
				var n := normal
				if steps==4:
					var inner := p.clamp(-core,core)
					n = (p-inner).normalized()
					p = inner+n*radius
				verts.append(p)
				normals.append(n)
				uvs.append(Vector2(us[i],vs[j]) if hu>=hv else Vector2(vs[j],us[i]))
		for i in steps-1:
			for j in steps-1:
				var a := start+i*steps+j
				index.append_array(PackedInt32Array([a,a+steps,a+1,a+steps,a+steps+1,a+1]))
	var arrays := blank()
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=index
	return arrays

## Surface of revolution. The profile lists (radius, height) from bottom to top.
static func lathe(profile: Array, sides := 24) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	var run := 0.0
	for k in profile.size()-1:
		var a: Vector2 = profile[k]
		var b: Vector2 = profile[k+1]
		if a.is_equal_approx(b): continue
		var tangent := (b-a).normalized()
		var base := verts.size()
		var n0 := Vector2(tangent.y,-tangent.x)
		var na := n0
		var nb := n0
		# Share the normal across shallow bends so curves read as curves.
		if k>0:
			var before: Vector2 = (a-profile[k-1]).normalized()
			if before.dot(tangent)>.72: na=(n0+Vector2(before.y,-before.x)).normalized()
		if k<profile.size()-2:
			var after: Vector2 = (profile[k+2]-b).normalized()
			if after.dot(tangent)>.72: nb=(n0+Vector2(after.y,-after.x)).normalized()
		var length := a.distance_to(b)
		for i in sides+1:
			var angle := TAU*i/sides
			var c := cos(angle)
			var s := sin(angle)
			verts.append(Vector3(c*a.x,a.y,s*a.x))
			verts.append(Vector3(c*b.x,b.y,s*b.x))
			normals.append(Vector3(c*na.x,na.y,s*na.x))
			normals.append(Vector3(c*nb.x,nb.y,s*nb.x))
			var around := angle*maxf(a.x,b.x)
			uvs.append(Vector2(around,run))
			uvs.append(Vector2(around,run+length))
		run+=length
		for i in sides:
			var q := base+i*2
			index.append_array(PackedInt32Array([q,q+2,q+1,q+1,q+2,q+3]))
	var arrays := blank()
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=index
	return arrays

static func solid_of(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func turned(parent: Node, profile: Array, color: Color, kind := MATTE, sides := 24) -> MeshInstance3D:
	return finish(part(parent,solid_of(lathe(profile,sides)),Vector3.ZERO,Vector3.ONE,color),kind)

static func code(kind: int) -> float:
	return (kind+.5)/16.0

## Accumulates parts by material, then commits one mesh for all of them.
class Batch:
	var sets := {}

	func add(arrays: Array, at: Transform3D, color: Color, kind: int, leaf := false) -> void:
		if not sets.has(leaf):
			sets[leaf]=[PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedVector2Array(),PackedInt32Array()]
		var data: Array = sets[leaf]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var count := points.size()
		var offset: int = data[0].size()
		data[0].append_array(at*points)
		var turn := Transform3D(at.basis.inverse().transposed(),Vector3.ZERO)
		if arrays[Mesh.ARRAY_NORMAL]!=null: data[1].append_array(turn*(arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		else: data[1].resize(offset+count)
		var tint := PackedColorArray()
		tint.resize(count)
		tint.fill(Color(color.r,color.g,color.b,(kind+.5)/16.0))
		data[2].append_array(tint)
		if arrays[Mesh.ARRAY_TEX_UV]!=null: data[3].append_array(arrays[Mesh.ARRAY_TEX_UV])
		else: data[3].resize(offset+count)
		var source = arrays[Mesh.ARRAY_INDEX]
		var flip := at.basis.determinant()<0
		var index := PackedInt32Array()
		if source==null:
			index.resize(count)
			for i in count: index[i]=offset+i
		else:
			index.resize(source.size())
			for i in source.size(): index[i]=offset+source[i]
		if flip: index.reverse()
		data[4].append_array(index)

	func commit(solid: Material, leafy: Material) -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for leaf in sets:
			var data: Array = sets[leaf]
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=data[0]
			arrays[Mesh.ARRAY_NORMAL]=data[1]
			arrays[Mesh.ARRAY_COLOR]=data[2]
			arrays[Mesh.ARRAY_TEX_UV]=data[3]
			arrays[Mesh.ARRAY_INDEX]=data[4]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			mesh.surface_set_material(mesh.get_surface_count()-1,leafy if leaf else solid)
		return mesh

## Geometry for one part, rebuilt with an even bevel at its real size.
static func shape_of(node: MeshInstance3D, at: Transform3D) -> Array:
	var size := at.basis.get_scale().abs()
	if node.mesh==shapes.get("box") or node.mesh==shapes.get("bevel"):
		var least := minf(size.x,minf(size.y,size.z))
		var radius := clampf(least*.17,0.0,.075) if least>.07 else 0.0
		if node.mesh==shapes.get("bevel"): radius=least*.2
		var memo := [size.snappedf(.001),snappedf(radius,.001)]
		if not cuts.has(memo): cuts[memo]=rounded(size,radius)
		return [cuts[memo],Transform3D(at.basis.orthonormalized(),at.origin)]
	if node.mesh.has_meta("taper"):
		var taper: float = node.mesh.get_meta("taper")
		var r := size.x*.5
		var h := size.y*.5
		var lip := minf(minf(r*.22,h*.4),.07)
		var sides := 10 if r<.12 else (16 if r<.45 else (24 if r<1.6 else 44))
		var top := r*taper
		var profile := [Vector2(0,-h),Vector2(maxf(0,r-lip),-h),Vector2(r,-h+lip),Vector2(top,h-lip),Vector2(maxf(0,top-lip),h),Vector2(0,h)]
		if lip<.006: profile=[Vector2(0,-h),Vector2(r,-h),Vector2(top,h),Vector2(0,h)]
		var turn := at.basis.orthonormalized()
		var memo := [size.snappedf(.001),taper]
		if not cuts.has(memo): cuts[memo]=lathe(profile,sides)
		return [cuts[memo],Transform3D(turn,at.origin)]
	return [node.mesh.surface_get_arrays(0),at]

static func collect(batch: Batch, node: MeshInstance3D, frame: Transform3D) -> void:
	var piece := shape_of(node,frame)
	var tint: Color = node.get_meta("tint",Color.WHITE)
	batch.add(piece[0],piece[1],tint,node.get_meta("kind",MATTE),node.has_meta("leaf"))

static func relative(node: Node3D, root: Node3D) -> Transform3D:
	var at := node.transform
	var up := node.get_parent()
	while up!=root and up is Node3D:
		at = up.transform*at
		up = up.get_parent()
	return at

## Fold every opaque part under root into one MeshInstance3D in root's space.
## Named groups in `keep` stay articulated and are left for a separate bake.
static func bake(root: Node3D, keep: Array = [], key: Variant = null) -> MeshInstance3D:
	var batch := Batch.new()
	var parts: Array[MeshInstance3D] = []
	gather(root,keep,parts)
	var mesh: ArrayMesh
	if key!=null and baked.has(key):
		mesh = baked[key]
	else:
		for node in parts: collect(batch,node,relative(node,root))
		mesh = batch.commit(toy(),foliage())
		if key!=null: baked[key]=mesh
	for node in parts:
		node.get_parent().remove_child(node)
		node.free()
	var out := MeshInstance3D.new()
	out.mesh = mesh
	root.add_child(out)
	return out

static func gather(root: Node, keep: Array, found: Array[MeshInstance3D]) -> void:
	for child in root.get_children():
		if keep.has(child): continue
		# Depth first, so freeing a parent never orphans an uncollected part.
		gather(child,keep,found)
		if child is MeshInstance3D and child.mesh and child.get_meta("tint",Color.WHITE).a>=1.0 and not child.has_meta("live"):
			found.append(child)
