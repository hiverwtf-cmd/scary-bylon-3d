extends SceneTree

const OUT_DIR := "C:/Users/hiverwtf/.gemini/antigravity/brain/7d87667b-0322-4123-8d5e-e8aae0242a00/scratch/"

var _main: StoryDirector


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_capture")


func _pump(frames: int, dt: float = 0.033) -> void:
	for _i in range(frames):
		_main._process(dt)
		_main.player._physics_process(dt)
		_main.pc_monster._process(dt)
		_main.world._process(dt)
		_main.scary_uncle._process(dt)
		await process_frame


func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT_DIR + filename)
	print("SAVED_SHOT: " + OUT_DIR + filename)


func _capture() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_main = packed.instantiate() as StoryDirector
	root.add_child(_main)
	await _pump(10)

	# Shot 1: Seated at desk looking at dual monitors + PC Monster (Kingston FURY DDR4 3600MHz)
	_main.start_game()
	await _pump(18)
	await _save_shot("shot1_desk_pc.png")

	# Shot 2: Dark hallway with flashlight + Scary Uncle peeking out of red-lit cracked door
	_main._on_player_stand_up()
	_main.player.toggle_flashlight(1)
	_main.player.global_position = Vector3(0.42, 0.0, -4.35)
	var u_dir: Vector3 = Vector3(-1.15, 1.50, -6.12) - (_main.player.global_position + Vector3(0, 1.62, 0))
	_main.player.yaw = atan2(-u_dir.x, -u_dir.z)
	_main.player.pitch = asin(clampf(u_dir.normalized().y, -0.9, 0.9))
	_main.world.pop_hallway_bulb()
	_main.scary_uncle.pose_door_peek()
	_main._show_subtitle("СТРАШНЫЙ ДЯДЯ", "Смотри не капни бульоном на три-шестьсот мегагерц, Денчик...", 5.0)
	await _pump(14)
	await _save_shot("shot2_uncle_hallway.png")

	# Shot 3: Kitchen stove with boiling golden broth + Uncle outside window
	_main.scary_uncle.pose_kitchen_window()
	_main.world.place_pot_and_ignite_stove()
	_main.stage = StoryDirector.Stage.HEATING_BROTH
	_main._heat_timer = 11.5
	_main.broth_bar_wrap.visible = true
	_main.player.global_position = Vector3(7.6, 0.0, -8.35)
	var k_dir: Vector3 = Vector3(9.75, 1.05, -7.85) - (_main.player.global_position + Vector3(0, 1.62, 0))
	_main.player.yaw = atan2(-k_dir.x, -k_dir.z)
	_main.player.pitch = asin(clampf(k_dir.normalized().y, -0.9, 0.9))
	await _pump(25)
	await _save_shot("shot3_kitchen_broth.png")

	# Shot 4: Close-up of Kingston FURY DDR4 3600MHz burning in sparks, flames, and BSOD
	_main.scary_uncle.hide_uncle()
	_main.broth_bar_wrap.visible = false
	_main.player.toggle_flashlight(0)
	_main._begin_drip_cinematic()
	await _pump(35, 0.05)
	_main._begin_meltdown_cinematic()
	await _pump(30, 0.05)
	await _save_shot("shot4_kingston_meltdown.png")

	print("SCREENSHOTS_DONE_OK")
	quit(0)
