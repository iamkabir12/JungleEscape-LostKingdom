extends RefCounted

var materials := {}
var meshes := {}
var stone_materials := {}

func mat(color: Color, glow := false) -> StandardMaterial3D:
	var key = str(color) + str(glow)
	if not materials.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.85
		m.vertex_color_use_as_albedo = false
		if glow:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = 0.6
		materials[key] = m
	return materials[key]

func shape(kind: String) -> Mesh:
	if meshes.has(kind):
		return meshes[kind]
	var m: Mesh
	match kind:
		"orb":
			var s = SphereMesh.new()
			s.radial_segments = 9
			s.rings = 5
			m = s
		"round":
			var c = CylinderMesh.new()
			c.top_radius = 0.5
			c.bottom_radius = 0.5
			c.radial_segments = 10
			m = c
		"taper":
			var c = CylinderMesh.new()
			c.top_radius = 0.27
			c.bottom_radius = 0.5
			c.radial_segments = 7
			m = c
		"stone":
			# Octagonal footprint with chipped, bevelled edges.
			var st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ring = [Vector2(-0.36,-0.5),Vector2(0.36,-0.5),Vector2(0.5,-0.36),Vector2(0.5,0.36),Vector2(0.36,0.5),Vector2(-0.36,0.5),Vector2(-0.5,0.36),Vector2(-0.5,-0.36)]
			var rows := []
			for y in [-0.5,-0.39,0.39,0.5]:
				var r := []
				var k = 0.90 if abs(y) > 0.45 else 1.0
				for p in ring:
					r.append(Vector3(p.x*k,y,p.y*k))
				rows.append(r)
			for j in range(3):
				for i in range(8):
					var n = (i+1)%8
					for v in [rows[j][i],rows[j+1][i],rows[j+1][n],rows[j][i],rows[j+1][n],rows[j][n]]:
						st.add_vertex(v)
			for i in range(1,7):
				for v in [rows[3][0],rows[3][i+1],rows[3][i],rows[0][0],rows[0][i],rows[0][i+1]]:
					st.add_vertex(v)
			st.generate_normals()
			m = st.commit()
		"ring":
			var t = TorusMesh.new()
			t.inner_radius = 0.34
			t.outer_radius = 0.5
			t.rings = 12
			t.ring_segments = 5
			m = t
	meshes[kind] = m
	return m

func part(parent: Node3D, kind: String, pos: Vector3, size: Vector3, color: Color, glow := false) -> MeshInstance3D:
	var n = MeshInstance3D.new()
	n.mesh = shape(kind)
	if kind == "stone" and not glow:
		var key = str(color)
		if not stone_materials.has(key):
			var textured = mat(color).duplicate()
			textured.albedo_texture = preload("res://assets/stone.png")
			textured.uv1_triplanar = true
			textured.uv1_scale = Vector3(2,2,2)
			stone_materials[key] = textured
		n.material_override = stone_materials[key]
	else:
		n.material_override = mat(color, glow)
	parent.add_child(n)
	n.position = pos
	n.scale = size
	return n

func explorer(parent: Node3D, tint: Color, variant := 0) -> Dictionary:
	var root = Node3D.new()
	parent.add_child(root)
	var skin = Color("#b87a51")
	var dark = Color("#26383a")
	part(root,"orb",Vector3(0,1.18,0),Vector3(0.72,0.86,0.48),tint)
	part(root,"round",Vector3(0,0.91,0),Vector3(0.59,0.13,0.43),dark)
	part(root,"orb",Vector3(0,1.74,-0.02),Vector3(0.43,0.49,0.43),skin)
	part(root,"round",Vector3(0,1.94,0),Vector3(0.67,0.06,0.65),Color("#c59850"))
	part(root,"taper",Vector3(0,2.04,0),Vector3(0.43,0.23,0.44),Color("#b98940"))
	part(root,"stone",Vector3(0,1.23,0.28),Vector3(0.54,0.67,0.28),Color("#684731"))
	part(root,"stone",Vector3(0,1.45,0.42),Vector3(0.55,0.22,0.15),Color("#a47640"))
	# Expedition equipment and distinct headwear.
	part(root,"orb",Vector3(0,1.57,0.02),Vector3(0.58,0.17,0.49),tint.lightened(0.18))
	for side in [-1,1]:
		part(root,"orb",Vector3(side*0.12,1.78,-0.207),Vector3(0.075,0.09,0.055),dark)
		part(root,"stone",Vector3(side*0.24,1.27,0.22),Vector3(0.085,0.52,0.12),Color("#bd9457"))
	match variant:
		1:
			part(root,"orb",Vector3(0,2.12,0),Vector3(0.53,0.24,0.53),tint)
		2:
			part(root,"taper",Vector3(0,2.2,0.03),Vector3(0.19,0.45,0.22),tint)
		3:
			part(root,"round",Vector3(0,1.99,0),Vector3(0.73,0.09,0.73),tint)
		4:
			part(root,"orb",Vector3(0,2.16,0.12),Vector3(0.24,0.28,0.26),tint)
	var arms := []
	var legs := []
	for side in [-1,1]:
		var arm = Node3D.new()
		root.add_child(arm)
		arm.position = Vector3(side*0.39,1.47,0)
		part(arm,"orb",Vector3(0,-0.23,0),Vector3(0.21,0.55,0.22),tint)
		part(arm,"orb",Vector3(0,-0.49,0),Vector3(0.16,0.2,0.16),skin)
		arms.append(arm)
		var leg = Node3D.new()
		root.add_child(leg)
		leg.position = Vector3(side*0.17,0.94,0)
		part(leg,"orb",Vector3(0,-0.24,0),Vector3(0.24,0.55,0.26),dark)
		part(leg,"taper",Vector3(0,-0.65,0),Vector3(0.22,0.42,0.22),Color("#65482f"))
		part(leg,"orb",Vector3(0,-0.88,-0.07),Vector3(0.23,0.17,0.43),Color("#493526"))
		legs.append(leg)
	return {"root":root,"arms":arms,"legs":legs}
