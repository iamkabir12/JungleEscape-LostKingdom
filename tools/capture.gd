extends "res://scripts/main.gd"

func _ready():
	super._ready()
	await get_tree().create_timer(1.7).timeout
	await capture("01-menu")
	show_screen("select")
	await capture("02-explorers")
	show_screen("settings")
	await capture("03-settings")
	start_game()
	await get_tree().create_timer(2.0).timeout
	await capture("04-running")
	swipe(Vector2(0,-100))
	await get_tree().create_timer(0.25).timeout
	await capture("05-jump")
	pause_game()
	await capture("06-pause")
	resume_game()
	hit(true)
	await capture("07-game-over")
	get_tree().quit()

func capture(name: String):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image = get_viewport().get_texture().get_image()
	var path = ProjectSettings.globalize_path("res://screenshots/" + name + ".png")
	print("Screenshot ",path," result ",image.save_png(path))
