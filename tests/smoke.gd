extends SceneTree

var failures := 0
func check(condition: bool, name: String):
	if condition:
		print("PASS ", name)
	else:
		failures += 1
		push_error("FAIL " + name)

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://scenes/Main.tscn").instantiate()
	game.save_path = "user://jungle-smoke-test.cfg"
	root.add_child(game)
	check(game.mode == "menu", "menu startup")
	game.start_game()
	check(game.mode == "playing" and game.segments.size() == 6, "start and segment pool")
	game.swipe(Vector2(100,0))
	check(game.lane == 1, "lane swipe")
	game.swipe(Vector2(0,-100))
	check(game.jump_time > 0, "jump swipe")
	game.jump_time = 0
	game.swipe(Vector2(0,100))
	check(game.slide_time > 0, "slide swipe")
	game.pause_game()
	check(game.mode == "paused", "pause")
	game.resume_game()
	check(game.mode == "playing", "resume")
	var seg = game.segments[0]
	var coin = seg.coins[0]
	game.lane = coin.lane
	game.progress = coin.d
	game.check_items()
	check(coin.taken and game.run_coins > 0, "coin collection")
	game.powers["Shield"] = 10
	game.hit(false)
	check(not game.powers.has("Shield") and game.mode == "playing", "shield absorbs hit")
	game.wallet = 1000
	game.choose(1)
	check(game.unlocked.has(1) and game.selected == 1, "character purchase")
	game.purchase(0)
	check(int(game.bought.get("0",0)) > 0, "shop purchase")
	game.hit(true)
	check(game.mode == "over", "game over")
	game.start_game()
	check(game.mode == "playing" and game.distance == 0 and game.powers.has("Magnet"), "restart and supply")
	for i in range(100):
		game.progress = 23.9
		game.queued_turn = game.segments[1].turn
		game._physics_process(0.02)
		if game.mode != "playing":
			break
	check(game.segments.size() == 6 and game.segments[0].index > 0, "procedural recycling")
	game.audio.music.stop()
	game.audio.ambient.stop()
	game.audio.player.stop()
	game.queue_free()
	await process_frame
	await process_frame
	await process_frame
	print("Failures: ",failures)
	quit(1 if failures else 0)
