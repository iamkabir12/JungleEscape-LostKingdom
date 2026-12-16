extends Node3D
const World = preload("res://scripts/world.gd")
const Art = preload("res://scripts/art.gd")
const Audio = preload("res://scripts/audio.gd")
var world = World.new()
var art = Art.new()
var audio = Audio.new()
var scenery = Node3D.new()
var camera = Camera3D.new()
var hero: Dictionary
var beast: Node3D
var beast_parts: Array = []
var dust = CPUParticles3D.new()
var sun = DirectionalLight3D.new()
var env = WorldEnvironment.new()
var ui = CanvasLayer.new()
var overlay = Control.new()
var hud = Control.new()
var stats: Label
var status: Label
var hint: Label
var segments: Array = []
var rng = RandomNumberGenerator.new()
var mode := "menu"
var screen := "home"
var progress := 0.0
var distance := 0.0
var lane := 0
var lane_x := 0.0
var jump_time := 0.0
var slide_time := 0.0
var chase := 8.0
var run_coins := 0
var score_bonus := 0.0
var queued_turn := 0
var powers := {}
var clock := 0.0
var step_clock := 0.0
var cam_ready := false
var save = ConfigFile.new()
var save_path := "user://progress.cfg"
var wallet := 0
var best := 0
var unlocked := [0]
var selected := 0
var sound := true
var music := true
var quality := true
var colors = [Color("#d88939"),Color("#397f9e"),Color("#a44f55"),Color("#6d6ba9"),Color("#439568")]
var names = ["Amber Scout","River Cartographer","Cinder Ranger","Dusk Scholar","Verdant Warden"]
var prices = [0,150,300,450,650]
var power_names = ["Magnet","Shield","Double score","Speed boost","Invincible","Extra life"]
var bought := {}
var finger := -1
var touch_start := Vector2.ZERO
var mouse_start := Vector2.ZERO
var mouse_down := false

func _ready():
	load_save()
	Engine.max_fps = 60 if quality else 30
	add_child(scenery)
	add_child(dust)
	dust.amount = 32
	dust.lifetime = 1.3
	dust.local_coords = false
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(5,2,5)
	dust.direction = Vector3(0,-1,0)
	dust.spread = 65
	dust.gravity = Vector3(0,-0.3,0)
	dust.initial_velocity_min = 0.3
	dust.initial_velocity_max = 1.1
	dust.mesh = art.shape("orb")
	dust.material_override = art.mat(Color("#b2a45e"))
	dust.scale_amount_min = 0.025
	dust.scale_amount_max = 0.075
	add_child(camera)
	camera.current = true
	camera.fov = 65
	add_child(sun)
	sun.rotation_degrees = Vector3(-48,-32,0)
	sun.shadow_enabled = quality
	sun.light_energy = 1.25
	add_child(env)
	var e = Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#9bbf9c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#d3e6c3")
	e.ambient_light_energy = 0.7
	e.fog_enabled = true
	e.fog_light_color = Color("#a3c4a0")
	e.fog_density = 0.018
	env.environment = e
	add_child(audio)
	audio.configure(sound,music)
	add_child(ui)
	ui.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats = make_label("",26)
	hud.add_child(stats)
	stats.position = Vector2(24,28)
	status = make_label("",21)
	hud.add_child(status)
	status.position = Vector2(24,68)
	hint = make_label("",24)
	hud.add_child(hint)
	hint.position = Vector2(24,112)
	var pause = Button.new()
	hud.add_child(pause)
	pause.text = "Ⅱ"
	pause.position = Vector2(628,24)
	pause.size = Vector2(70,62)
	pause.pressed.connect(pause_game)
	ui.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reset_world()
	show_screen("splash")
	get_tree().create_timer(1.4).timeout.connect(func(): 
		if screen == "splash":
			show_screen("home")
	)

func load_save():
	save.load(save_path)
	wallet = int(save.get_value("progress","wallet",0))
	best = int(save.get_value("progress","best",0))
	unlocked = save.get_value("progress","unlocked",[0])
	selected = int(save.get_value("progress","selected",0))
	bought = save.get_value("progress","shop",{})
	sound = bool(save.get_value("settings","sound",true))
	music = bool(save.get_value("settings","music",true))
	quality = bool(save.get_value("settings","quality",true))

func persist():
	save.set_value("progress","wallet",wallet)
	save.set_value("progress","best",best)
	save.set_value("progress","unlocked",unlocked)
	save.set_value("progress","selected",selected)
	save.set_value("progress","shop",bought)
	save.set_value("settings","sound",sound)
	save.set_value("settings","music",music)
	save.set_value("settings","quality",quality)
	save.save(save_path)

func reset_world():
	for child in scenery.get_children():
		child.queue_free()
	segments.clear()
	for pooled in world.pool:
		pooled.free()
	world.pool.clear()
	hero = art.explorer(scenery,colors[selected],selected)
	beast = Node3D.new()
	scenery.add_child(beast)
	var hide_col = Color("#405b43")
	art.part(beast,"orb",Vector3(0,0.8,0),Vector3(1.35,1.1,1.9),hide_col)
	art.part(beast,"orb",Vector3(0,1.15,-0.8),Vector3(1.1,0.9,1),Color("#526d48"))
	for x in [-0.33,0.33]:
		art.part(beast,"orb",Vector3(x,1.29,-1.2),Vector3(0.22,0.18,0.2),Color("#f7bc48"),true)
		art.part(beast,"taper",Vector3(x,1.65,-0.75),Vector3(0.3,0.65,0.3),hide_col)
	beast_parts.clear()
	for x in [-0.48,0.48]:
		for z in [-0.55,0.55]:
			var leg = Node3D.new()
			beast.add_child(leg)
			leg.position = Vector3(x,0.7,z)
			art.part(leg,"taper",Vector3(0,-0.35,0),Vector3(0.32,0.8,0.32),hide_col)
			beast_parts.append(leg)
	rng.seed = 90210
	var first = world.build(scenery,Vector3.ZERO,0,0,0)
	segments.append(first)
	for i in range(5):
		append_segment()
	progress = 0
	distance = 0
	lane = 0
	lane_x = 0
	jump_time = 0
	slide_time = 0
	chase = 8
	run_coins = 0
	score_bonus = 0
	queued_turn = 0
	powers.clear()
	cam_ready = false
	step_clock = 0
	update_view(1.0)

func append_segment():
	var prev: Dictionary = segments.back()
	var basis = Basis(Vector3.UP,prev.yaw)
	var origin = prev.origin + basis * Vector3(0,0,-24)
	var turn = 0
	if prev.index > 0 and rng.randf() < 0.34:
		turn = -1 if rng.randf() < 0.5 else 1
	var yaw = float(prev.yaw) - turn*PI/2
	segments.append(world.build(scenery,origin,yaw,int(prev.index)+1,turn))

func _physics_process(dt):
	clock += dt
	if mode == "playing":
		var speed = min(17.0,7.0 + distance*0.008)
		if powers.has("Speed boost"):
			speed *= 1.4
		var advance = speed*dt
		progress += advance
		distance += advance
		if powers.has("Double score"):
			score_bonus += advance*2
		for key in powers.keys():
			powers[key] -= dt
			if powers[key] <= 0:
				powers.erase(key)
		jump_time = maxf(0,jump_time-dt)
		slide_time = maxf(0,slide_time-dt)
		lane_x = move_toward(lane_x,float(lane)*2.35,dt*15)
		chase = minf(9.0,chase+dt*0.24)
		step_clock += dt
		if step_clock > 0.32:
			step_clock = 0
			audio.play_fx("step")
		if progress >= 24:
			var next: Dictionary = segments[1]
			if next.turn != 0 and queued_turn != next.turn:
				hit(true)
			if mode != "playing":
				return
			progress -= 24
			var old = segments.pop_front()
			world.recycle(old)
			append_segment()
			queued_turn = 0
			lane = 0
		check_items()
	update_view(dt)
	if mode == "playing":
		stats.text = "%06d    •    %dm    •    ◉ %d" % [int(distance*2+score_bonus),int(distance),run_coins]
		var active := PackedStringArray()
		for key in powers:
			active.append(key if key == "Extra life" else "%s %ds" % [key,ceili(powers[key])])
		status.text = "  •  ".join(active)
		var next: Dictionary = segments[1]
		hint.text = ("TURN LEFT  ‹" if next.turn < 0 else "TURN RIGHT  ›") if next.turn != 0 and progress > 16 else ""
		hud.visible = true

func check_items():
	var seg: Dictionary = segments[0]
	for h in seg.hazards:
		if not h.done and progress >= h.d:
			h.done = true
			if lane == h.lane:
				var safe = (h.kind == 1 and slide_time > 0) or (h.kind != 1 and jump_height() > 0.65)
				if not safe:
					hit(h.kind in [6,7])
					if mode != "playing":
						return
	for c in seg.coins:
		if not c.taken and absf(progress-c.d) < 0.65 and (lane == c.lane or powers.has("Magnet")):
			c.taken = true
			c.node.visible = false
			run_coins += 1
			if powers.has("Double score"):
				score_bonus += 10
			audio.play_fx("coin")
	for p in seg.powers:
		if not p.taken and absf(progress-p.d) < 0.8 and lane == p.lane:
			p.taken = true
			p.node.visible = false
			var which = power_names[rng.randi_range(0,5)]
			powers[which] = 99999.0 if which == "Extra life" else 12.0
			audio.play_fx("power")

func jump_height() -> float:
	if jump_time <= 0:
		return 0
	var t = 1.0-jump_time/0.85
	return 4.0*1.55*t*(1.0-t)

func hit(fatal: bool):
	if powers.has("Invincible") or powers.has("Shield"):
		if powers.has("Shield"):
			powers.erase("Shield")
		return
	if powers.has("Extra life"):
		powers.erase("Extra life")
		chase = 8
		return
	audio.play_fx("hit")
	audio.play_fx("growl")
	chase -= 3.2
	if fatal or chase <= 0:
		mode = "over"
		wallet += run_coins
		best = maxi(best,int(distance))
		persist()
		show_screen("over")

func update_view(dt: float):
	if segments.is_empty() or hero.is_empty():
		return
	var seg: Dictionary = segments[0]
	var b = Basis(Vector3.UP,seg.yaw)
	var forward = b * Vector3(0,0,-1)
	var right = b * Vector3.RIGHT
	var base: Vector3 = seg.origin + forward*progress + right*lane_x
	var root: Node3D = hero.root
	root.position = base + Vector3.UP*jump_height()
	dust.position = base + Vector3.UP*2
	root.rotation.y = seg.yaw
	root.rotation.x = -0.9 if mode == "over" else (0.5 if jump_time > 0 else 0.0)
	root.rotation.z = clampf((lane_x-float(lane)*2.35)*0.06,-0.2,0.2)
	root.scale = Vector3(1,0.48,1) if slide_time > 0 else Vector3.ONE
	var phase = sin(clock*(12 if mode == "playing" else 3))
	for i in range(2):
		hero.legs[i].rotation.x = phase*(1 if i == 0 else -1)*0.85
		hero.arms[i].rotation.x = phase*(-1 if i == 0 else 1)*0.8
		if jump_time > 0:
			hero.arms[i].rotation.z = (1 if i == 0 else -1)*0.7
		else:
			hero.arms[i].rotation.z = 0
	beast.position = base - forward*chase + Vector3.UP*0.04
	beast.rotation.y = seg.yaw
	for i in range(beast_parts.size()):
		beast_parts[i].rotation.x = sin(clock*10+i*PI)*0.65
	var target = base - forward*6.5 + Vector3.UP*3.3
	if not cam_ready:
		camera.position = target
		cam_ready = true
	else:
		camera.position = camera.position.lerp(target,1-exp(-dt*9))
	camera.look_at(base+forward*4+Vector3.UP*1.05,Vector3.UP)
	for h in seg.hazards:
		if h.kind == 5:
			h.node.rotation.z = sin(clock*3.0)*0.25
		elif h.kind == 7 and h.done:
			h.node.position.y = -minf(1.5,(progress-float(h.d))*0.8)
	var night = (sin(distance/100.0-PI/2)+1)*0.5
	env.environment.background_color = Color("#9bbf9c").lerp(Color("#28375b"),night*0.8)
	env.environment.fog_light_color = env.environment.background_color
	sun.light_energy = 1.25-night*0.65

func make_label(t: String, sz: int) -> Label:
	var l = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",Color("#f7e7bc"))
	l.add_theme_color_override("font_shadow_color",Color("#152e25"))
	l.add_theme_constant_override("shadow_offset_x",2)
	l.add_theme_constant_override("shadow_offset_y",3)
	return l

func panel_style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

func menu_button(box: VBoxContainer, title: String, action: Callable):
	var b = Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(0,74)
	b.add_theme_font_size_override("font_size",25)
	b.add_theme_stylebox_override("normal",panel_style(Color("#244b3c"),Color("#bda064"),14))
	b.add_theme_stylebox_override("hover",panel_style(Color("#37694f"),Color("#edcf87"),14))
	b.pressed.connect(func(): audio.play_fx("tap"); action.call())
	box.add_child(b)

func show_screen(which: String):
	screen = which
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	overlay.visible = true
	hud.visible = false
	var shade = ColorRect.new()
	shade.color = Color(0.025,0.09,0.065,0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(620,0)
	panel.add_theme_stylebox_override("panel",panel_style(Color("#17392f"),Color("#b79b5c"),24))
	center.add_child(panel)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation",14)
	panel.add_child(box)
	var title = make_label("",34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	match which:
		"splash":
			title.text = "JUNGLE ESCAPE"
			var sub = make_label("LOST KINGDOM  •  EXPEDITIONS",18)
			box.add_child(sub)
			panel.modulate.a = 0.1
			create_tween().tween_property(panel,"modulate:a",1.0,0.8)
		"home":
			mode = "menu"
			title.text = "JUNGLE ESCAPE"
			var sub = make_label("L O S T   K I N G D O M",19)
			sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(sub)
			var info = make_label("◉ %d    •    Best %dm" % [wallet,best],21)
			info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(info)
			menu_button(box,"▶  Play",start_game)
			menu_button(box,"Explorers",func(): show_screen("select"))
			menu_button(box,"Coin shop",func(): show_screen("shop"))
			menu_button(box,"Settings",func(): show_screen("settings"))
			menu_button(box,"How to play",func(): show_screen("help"))
		"select":
			title.text = "Explorers"
			for i in range(5):
				var idx = i
				var text = names[i] + ("  ✓" if selected == i else "")
				if not unlocked.has(i):
					text += "  ◉ %d" % prices[i]
				menu_button(box,text,func(): choose(idx))
			menu_button(box,"Back",func(): show_screen("home"))
		"shop":
			title.text = "Coin shop  ◉ %d" % wallet
			var desc = make_label("Expedition supplies",21)
			box.add_child(desc)
			for i in range(3):
				var idx = i
				menu_button(box,["Magnet","Shield","Extra life"][i] + "  ◉ 80  ·  %d" % int(bought.get(str(i),0)),func(): purchase(idx))
			menu_button(box,"Back",func(): show_screen("home"))
		"settings":
			title.text = "Settings"
			menu_button(box,"Sound  " + ("ON" if sound else "OFF"),func(): toggle_setting(0))
			menu_button(box,"Music  " + ("ON" if music else "OFF"),func(): toggle_setting(1))
			menu_button(box,"Graphics  " + ("High" if quality else "Low"),func(): toggle_setting(2))
			menu_button(box,"Back",func(): show_screen("home"))
		"help":
			title.text = "Field guide"
			var guide = make_label("Swipe left or right to change lanes.\nSwipe up to jump over hazards.\nSwipe down to slide under branches.\nAt a turn marker, swipe in its direction.\nAvoid repeated hits to escape the guardian.",22)
			guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(guide)
			menu_button(box,"Back",func(): show_screen("home"))
		"pause":
			title.text = "Paused"
			menu_button(box,"Resume",resume_game)
			menu_button(box,"Restart",start_game)
			menu_button(box,"Main menu",go_home)
		"over":
			title.text = "Expedition ended"
			var result = make_label("%dm  •  ◉ %d  •  Best %dm" % [int(distance),run_coins,best],23)
			result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(result)
			menu_button(box,"Run again",start_game)
			menu_button(box,"Main menu",go_home)

func choose(i: int):
	if not unlocked.has(i) and wallet >= prices[i]:
		wallet -= prices[i]
		unlocked.append(i)
	if unlocked.has(i):
		selected = i
		persist()
	show_screen("select")

func purchase(i: int):
	if wallet >= 80:
		wallet -= 80
		bought[str(i)] = int(bought.get(str(i),0))+1
		persist()
	show_screen("shop")

func toggle_setting(i: int):
	match i:
		0: sound = not sound
		1: music = not music
		2:
			quality = not quality
			sun.shadow_enabled = quality
			Engine.max_fps = 60 if quality else 30
	audio.configure(sound,music)
	persist()
	show_screen("settings")

func start_game():
	reset_world()
	# Purchased supplies are consumed when the next run starts.
	for i in range(3):
		if int(bought.get(str(i),0)) > 0:
			bought[str(i)] -= 1
			powers[["Magnet","Shield","Extra life"][i]] = 99999.0 if i == 2 else 12.0
	persist()
	mode = "playing"
	overlay.visible = false
	hud.visible = true
	status.text = ""
	hint.text = ""

func pause_game():
	if mode == "playing":
		mode = "paused"
		show_screen("pause")

func resume_game():
	mode = "playing"
	overlay.visible = false
	hud.visible = true

func go_home():
	mode = "menu"
	reset_world()
	show_screen("home")

func swipe(delta: Vector2):
	if mode != "playing" or delta.length() < 35:
		return
	if absf(delta.x) > absf(delta.y):
		var dir = 1 if delta.x > 0 else -1
		if progress > 15 and segments[1].turn != 0:
			queued_turn = dir
		else:
			lane = clampi(lane+dir,-1,1)
	elif delta.y < 0:
		if jump_time <= 0 and slide_time <= 0:
			jump_time = 0.85
			audio.play_fx("jump")
	else:
		if jump_time <= 0:
			slide_time = 0.85
			audio.play_fx("slide")

func _unhandled_input(event):
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1:
			finger = event.index
			touch_start = event.position
		elif not event.pressed and event.index == finger:
			swipe(event.position-touch_start)
			finger = -1
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("mobile"):
		if event.pressed:
			mouse_start = event.position
			mouse_down = true
		elif mouse_down:
			swipe(event.position-mouse_start)
			mouse_down = false
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A: swipe(Vector2(-100,0))
			KEY_RIGHT, KEY_D: swipe(Vector2(100,0))
			KEY_UP, KEY_W, KEY_SPACE: swipe(Vector2(0,-100))
			KEY_DOWN, KEY_S: swipe(Vector2(0,100))
			KEY_ESCAPE:
				if mode == "playing": pause_game()
				elif mode == "paused": resume_game()

func _exit_tree():
	for node in world.pool:
		if is_instance_valid(node):
			node.free()
