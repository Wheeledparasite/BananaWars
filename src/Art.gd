## Shared mesh and material library. Sizes are full dimensions in world units.
extends RefCounted

const INK := Color("231c17")
const CREAM := Color("fff6d4")
const GOLD := Color("ffca16")
const RED := Color("fc3554")
const CYAN := Color("20eada")
const BLUE := Color("2363bb")
const FONT := preload("res://gfx/fonts/Barlow-Bold.ttf")

static var materials := {}
static var shapes := {}

static func group(parent: Node, pos := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = pos
	return node

static func paint(color: Color, flat := false) -> StandardMaterial3D:
	var key := Vector2i(color.to_rgba32(), int(flat))
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.84
		mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		mat.metallic_specular = 0.2
		if flat:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if color.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materials[key] = mat
	return materials[key]

static func part(parent: Node, mesh: Mesh, pos: Vector3, size: Vector3, color: Color, flat := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint(color, flat)
	if flat or color.a < 1.0:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = pos
	node.scale = size
	parent.add_child(node)
	return node

static func box(parent: Node, pos: Vector3, size: Vector3, color: Color, flat := false) -> MeshInstance3D:
	if not shapes.has("box"):
		shapes.box = BoxMesh.new()
	return part(parent, shapes.box, pos, size, color, flat)

static func oval(parent: Node, pos: Vector3, size: Vector3, color: Color, flat := false) -> MeshInstance3D:
	if not shapes.has("oval"):
		var globe := SphereMesh.new()
		globe.radial_segments = 12
		globe.rings = 6
		shapes.oval = globe
	return part(parent, shapes.oval, pos, size, color, flat)

static func disc(parent: Node, pos: Vector3, diameter: float, height: float, color: Color, taper := 1.0, flat := false) -> MeshInstance3D:
	if not shapes.has(taper):
		var tube := CylinderMesh.new()
		tube.radial_segments = 10
		tube.rings = 1
		tube.top_radius = 0.5 * taper
		tube.bottom_radius = 0.5
		tube.height = 1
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
		torus.rings = 64
		torus.ring_segments = 6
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
static func feather(parent: Node, pos: Vector3, size: Vector2, color: Color, flat := true) -> Sprite3D:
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
	var node := Sprite3D.new()
	node.texture = shapes.soft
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
	return feather(parent,Vector3(0,0.021,0),Vector2(radius*3.1,radius*2.35),Color("36152a99"))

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

# Bevels catch the key light along the edges of hard-surface parts. Build
# once in the unit cube and instance it across the rig, weapons and props.
static func bevel(parent: Node, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	if not shapes.has("bevel"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var coords := [-0.5,-0.39,0.39,0.5]
		for normal: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
			var u := Vector3.RIGHT if normal.x == 0 else Vector3.UP
			var v := u.cross(normal)
			for i in 3:
				for j in 3:
					for corner: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
						var p: Vector3 = normal*0.5 + u*coords[i+corner.x] + v*coords[j+corner.y]
						var core := p.clampf(-0.39,0.39)
						var n := (p-core).normalized()
						st.set_normal(n)
						st.add_vertex(core+n*0.11)
		st.index()
		shapes.bevel = st.commit()
	return part(parent,shapes.bevel,pos,size,color)
