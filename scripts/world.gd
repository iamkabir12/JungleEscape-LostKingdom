extends RefCounted
const Art = preload("res://scripts/art.gd")
var art = Art.new()
var rng = RandomNumberGenerator.new()
var stone = Color("#747e68")
var edge = Color("#465447")
var moss = Color("#507c45")
var gold = Color("#b9944c")
var leaf = [Color("#2b653d"),Color("#427c43"),Color("#639348")]
var pool: Array[Node3D] = []

func block(p: Node3D, pos: Vector3, size: Vector3, col: Color):
	art.part(p,"stone",pos,size,col)

func tree(p: Node3D, pos: Vector3):
	var trunk = art.part(p,"taper",pos+Vector3(0,2.5,0),Vector3(0.8,5,0.8),Color("#69513a"))
	trunk.rotation.z = rng.randf_range(-0.13,0.13)
	for k in range(4):
		var a = k*TAU/4
		var crown = art.part(p,"orb",pos+Vector3(cos(a)*1.05,4.7+rng.randf()*0.9,sin(a)*1.05),Vector3(3.1,1.7,3.1),leaf[rng.randi_range(0,2)])
		crown.rotation.y = a
	art.part(p,"orb",pos+Vector3(0,5.7,0),Vector3(3.1,1.8,3.1),leaf[1])

func temple(p: Node3D, pos: Vector3):
	var t = Node3D.new()
	p.add_child(t)
	t.position = pos
	block(t,Vector3(0,0,0),Vector3(8,1,6),edge)
	for x in [-3,-1,1,3]:
		art.part(t,"taper",Vector3(x,3,0),Vector3(1.1,5,1.1),stone)
		block(t,Vector3(x,0.8,0),Vector3(1.5,0.6,1.5),gold)
	for y in [5.5,6.2,6.9]:
		block(t,Vector3(0,y,0),Vector3(9-(y-5.5)*1.4,0.7,5),stone)
	art.part(t,"orb",Vector3(0,7.25,0),Vector3(3,0.7,3),moss)

func build(parent: Node3D, origin: Vector3, yaw: float, index: int, turn: int) -> Dictionary:
	var root: Node3D
	if pool.is_empty():
		root = Node3D.new()
	else:
		root = pool.pop_back()
	parent.add_child(root)
	root.position = origin
	root.rotation.y = yaw
	rng.seed = 4100 + index*7919
	# Reused segment containers retain their geometry only for this lifetime.
	var plan := []
	for slot in range(3):
		plan.append({"lane":rng.randi_range(-1,1),"kind":rng.randi_range(0,7)})
	for row in range(12):
		for lane in range(3):
			var d = 1+row*2
			var gap = false
			for slot in range(3):
				if d == 5+slot*6 and lane-1 == plan[slot].lane and plan[slot].kind in [6,7]:
					gap = true
			if gap:
				continue
			var col = stone.lightened(rng.randf_range(-0.08,0.07))
			if index%4 == 2:
				col = Color("#846547").lightened(rng.randf_range(-0.07,0.07))
			block(root,Vector3((lane-1)*2.35,-0.55,-d),Vector3(2.34,0.85,1.98),edge)
			block(root,Vector3((lane-1)*2.35,-0.12,-d),Vector3(2.3,0.24,1.94),col)
	art.part(root,"round",Vector3(0,-3.1,-12),Vector3(46,0.3,46),Color("#397f80"))
	if index%3 == 1:
		var fall = art.part(root,"stone",Vector3(15,1,-13),Vector3(0.5,12,6),Color("#5caaa3"),true)
		fall.rotation.z = 0.04
	for side in [-1,1]:
		for j in range(6):
			var z = -2-j*4
			block(root,Vector3(side*3.65,0.02,z),Vector3(0.45,0.4,3.7),gold.darkened(0.3))
			art.part(root,"orb",Vector3(side*4.2,-0.6,z),Vector3(1.8,0.6,2.4),moss)
			tree(root,Vector3(side*rng.randf_range(7,13),-2,z))
			if j%2 == 0:
				art.part(root,"taper",Vector3(side*15,-1,z),Vector3(9,rng.randf_range(12,24),10),Color("#526454"))
	if index%3 == 0:
		temple(root,Vector3(11,-1,-13))
	if index%4 == 1:
		# A roofed passage with open center.
		for z in [-4,-12,-20]:
			for x in [-4,4]:
				art.part(root,"taper",Vector3(x,2,z),Vector3(1.2,5,1.2),stone)
			block(root,Vector3(0,4.6,z),Vector3(9,0.8,2),edge)
	batch_static(root)
	# Junction marker at the entry of each turning segment.
	if turn != 0:
		for x in [-3.2,3.2]:
			art.part(root,"orb",Vector3(x,0.45,-0.6),Vector3(0.5,0.7,0.5),gold,true)
	var hazards := []
	var coins := []
	var powers := []
	for slot in range(3):
		var d = 5.0 + slot*6
		var lane = int(plan[slot].lane)
		var kind = int(plan[slot].kind)
		var pos = Vector3(lane*2.35,0,-d)
		var h = Node3D.new()
		root.add_child(h)
		h.position = pos
		match kind:
			0: # log
				var log = art.part(h,"taper",Vector3(0,0.43,0),Vector3(0.8,2.1,0.8),Color("#735139"))
				log.rotation.z = PI/2
			1: # low branch, slide
				var branch = art.part(h,"taper",Vector3(0,1.65,0),Vector3(0.5,2.3,0.5),Color("#69503a"))
				branch.rotation.z = PI/2
				art.part(h,"orb",Vector3(0.9,1.9,0),Vector3(0.9,0.6,0.9),moss)
			2: # wall
				block(h,Vector3(0,0.85,0),Vector3(2,1.7,0.8),stone)
				block(h,Vector3(0,1.7,0),Vector3(2.1,0.2,0.9),gold)
			3: # fire
				block(h,Vector3(0,0.15,0),Vector3(1.6,0.3,1.2),edge)
				for x in [-0.45,0,0.45]:
					art.part(h,"taper",Vector3(x,0.65,0),Vector3(0.45,1,0.45),Color("#ff8334"),true)
			4: # rock
				art.part(h,"orb",Vector3(0,0.65,0),Vector3(1.8,1.5,1.5),edge)
			6, 7: # Open gap or unstable bridge
				if kind == 7:
					for x in [-0.75,0,0.75]:
						block(h,Vector3(x,-0.25,0),Vector3(0.65,0.18,1.9),Color("#795639"))
			5: # swinging obstacle
				art.part(h,"round",Vector3(0,2.4,0),Vector3(0.12,2.4,0.12),gold)
				art.part(h,"orb",Vector3(0,1.3,0),Vector3(1.1,1.1,1.1),stone)
		hazards.append({"d":d,"lane":lane,"kind":kind,"done":false,"node":h})
		# Coins guide the player through an always-clear lane.
		var safe_lane = [-1,0,1].filter(func(v): return v != lane)[rng.randi_range(0,1)]
		for offset in [-1.5,0.0,1.5]:
			var cd = d+offset
			var coin = art.part(root,"ring",Vector3(safe_lane*2.35,1.05,-cd),Vector3(0.7,0.7,0.7),gold,true)
			coin.rotation.x = PI/2
			coins.append({"d":cd,"lane":safe_lane,"node":coin,"taken":false})
	if index%2 == 0:
		var pu = art.part(root,"stone",Vector3(0,1.1,-22.5),Vector3(0.7,0.7,0.7),Color("#36dfbc"),true)
		powers.append({"d":22.5,"lane":0,"node":pu,"taken":false})
	return {"root":root,"origin":origin,"yaw":yaw,"index":index,"turn":turn,"hazards":hazards,"coins":coins,"powers":powers}

func recycle(segment: Dictionary):
	var root: Node3D = segment.root
	root.get_parent().remove_child(root)
	for child in root.get_children():
		child.free()
	pool.append(root)

func batch_static(root: Node3D):
	var groups := {}
	for child in root.get_children():
		if child is MeshInstance3D:
			var key = str(child.mesh.get_instance_id()) + ":" + str(child.material_override.get_instance_id())
			if not groups.has(key):
				groups[key] = {"mesh":child.mesh,"material":child.material_override,"transforms":[]}
			groups[key].transforms.append(child.transform)
			child.free()
	for group in groups.values():
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = group.mesh
		mm.instance_count = group.transforms.size()
		for i in range(mm.instance_count):
			mm.set_instance_transform(i,group.transforms[i])
		var instance = MultiMeshInstance3D.new()
		instance.multimesh = mm
		instance.material_override = group.material
		root.add_child(instance)
