extends SceneTree

const OUT_PATH := "C:/Users/hiverwtf/.gemini/antigravity/brain/7d87667b-0322-4123-8d5e-e8aae0242a00/scratch/shot_mobile_gles3.png"

var _main: StoryDirector


func _init() -> void:
	call_deferred("_capture")


func _pump(frames: int, dt: float = 0.033) -> void:
	for _i in range(frames):
		_main._process(dt)
		_main.player._physics_process(dt)
		_main.pc_monster._process(dt)
		_main.world._process(dt)
		_main.scary_uncle._process(dt)
		await process_frame


func _capture() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_main = packed.instantiate() as StoryDirector
	root.add_child(_main)
	await _pump(8)

	_main.start_game()
	_main._on_player_stand_up()
	_main.player.toggle_flashlight(1)
	_main.player.global_position = Vector3(0.42, 0.0, -4.35)
	var u_dir: Vector3 = Vector3(-1.15, 1.50, -6.12) - (_main.player.global_position + Vector3(0, 1.62, 0))
	_main.player.yaw = atan2(-u_dir.x, -u_dir.z)
	_main.player.pitch = asin(clampf(u_dir.normalized().y, -0.9, 0.9))
	_main.world.pop_hallway_bulb()
	_main.scary_uncle.pose_door_peek()
	_main._show_subtitle("СТРАШНЫЙ ДЯДЯ", "Смотри не капни бульоном на три-шестьсот мегагерц!", 5.0)
	await _pump(14)

	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT_PATH)
	print("MOBILE_SHOT_OK: " + OUT_PATH)
	quit(0)
