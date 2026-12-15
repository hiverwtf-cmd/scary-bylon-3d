extends SceneTree

var _main: StoryDirector


func _init() -> void:
	call_deferred("_run_test")


func _step_frames(count: int, dt: float = 0.05) -> void:
	for _i in range(count):
		_main._process(dt)
		_main.player._physics_process(dt)
		_main.pc_monster._process(dt)
		_main.world._process(dt)
		_main.scary_uncle._process(dt)
		await process_frame


func _assert_cond(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAILED: " + msg)
		quit(2)


func _run_test() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_assert_cond(packed != null, "Could not load res://scenes/main.tscn")
	_main = packed.instantiate() as StoryDirector
	root.add_child(_main)
	await _step_frames(3)

	_assert_cond(_main.stage == StoryDirector.Stage.TITLE, "Initial stage must be TITLE")
	_main.start_game()
	await _step_frames(2)
	_assert_cond(_main.stage == StoryDirector.Stage.SEATED, "Stage after start must be SEATED")

	# Stand up
	_main._on_player_stand_up()
	await _step_frames(2)
	_assert_cond(_main.stage == StoryDirector.Stage.GO_KITCHEN, "Stage after stand up must be GO_KITCHEN")

	# Walk through hallway checkpoints
	_main.player.toggle_flashlight(1)
	_main.player.global_position = Vector3(0.0, 0.0, -4.0)
	await _step_frames(2)
	_assert_cond(_main._bulb_popped, "Hallway bulb must pop at z < -3.8")

	_main.player.global_position = Vector3(0.0, 0.0, -5.3)
	await _step_frames(2)
	_assert_cond(_main._door_peek_done and _main.scary_uncle.visible, "Scary Uncle must peek from door at z < -5.0")

	_main.player.global_position = Vector3(0.0, 0.0, -6.6)
	await _step_frames(2)
	_assert_cond(_main._door_slammed and not _main.scary_uncle.visible, "Door must slam shut at z < -6.3")

	# Enter kitchen
	_main.player.global_position = Vector3(8.5, 0.0, -9.4)
	await _step_frames(2)
	_assert_cond(_main.stage == StoryDirector.Stage.FRIDGE_CLOSED, "Stage in kitchen must be FRIDGE_CLOSED")

	# Open fridge & take pot
	_main._on_player_interact("fridge")
	await _step_frames(2)
	_assert_cond(_main.stage == StoryDirector.Stage.FRIDGE_OPEN, "Stage must be FRIDGE_OPEN")

	_main._on_player_interact("broth_pot")
	await _step_frames(2)
	_assert_cond(_main.stage == StoryDirector.Stage.CARRY_POT and _main.player.held_item == "pot", "Must be holding broth pot")

	# Place on stove & heat to 100C
	_main.player.global_position = Vector3(8.9, 0.0, -7.65)
	_main._on_player_interact("stove")
	await _step_frames(2)
	_assert_cond(_main.stage == StoryDirector.Stage.HEATING_BROTH, "Stage must be HEATING_BROTH")

	# Step heating past 16s (340 frames * 0.05s = 17.0s)
	await _step_frames(340, 0.05)
	_assert_cond(_main._portrait_cursed, "Portrait must curse at 35C")
	_assert_cond(_main._window_scare_done, "Uncle window scare must trigger at 55C")
	_assert_cond(_main._pc_anomaly_done, "PC jet anomaly must trigger at 75C")
	_assert_cond(_main.stage == StoryDirector.Stage.BROTH_READY, "Stage must reach BROTH_READY at 100C")

	# Pour boiling mug
	_main.player.global_position = Vector3(8.9, 0.0, -6.7)
	_main._on_player_interact("mug")
	await _step_frames(2)
	_assert_cond(_main.stage == StoryDirector.Stage.RETURN_WITH_MUG and _main.player.held_item == "mug_boiling", "Must hold boiling mug")

	# Return through hallway ambush
	_main.player.global_position = Vector3(0.0, 0.0, -7.6)
	await _step_frames(3)
	_assert_cond(_main._hallway_ambush_done and _main.player.panic_tremor > 0.5, "Hallway ambush must trigger with panic tremor")

	# Approach PC Monster -> slow-mo broth drip & Kingston FURY DDR4 3600MHz meltdown
	_main.player.global_position = Vector3(-1.1, 0.0, -0.8)
	await _step_frames(3)
	_assert_cond(_main.stage == StoryDirector.Stage.CINEMATIC_DRIP, "Approaching PC must start CINEMATIC_DRIP")

	await _step_frames(64, 0.05)
	_assert_cond(_main.stage == StoryDirector.Stage.CINEMATIC_MELTDOWN, "Drip must trigger CINEMATIC_MELTDOWN")
	_assert_cond(_main.pc_monster._ram_burned, "Kingston FURY DDR4 3600MHz must be burned")

	await _step_frames(95, 0.05)
	_assert_cond(_main.stage == StoryDirector.Stage.TRY_POWER_BTN, "After power cut must enter TRY_POWER_BTN")

	# Press Power button -> 3 BIOS death beeps -> Final Jumpscare -> Ending
	_main._on_player_interact("pc_power")
	await _step_frames(2)
	_assert_cond(_main.stage == StoryDirector.Stage.BIOS_DEATH, "Pressing power must enter BIOS_DEATH")

	await _step_frames(60, 0.05)
	_assert_cond(_main.stage == StoryDirector.Stage.FINAL_JUMPSCARE and _main.scary_uncle.visible, "BIOS death must trigger FINAL_JUMPSCARE")

	await _step_frames(50, 0.05)
	_assert_cond(_main.stage == StoryDirector.Stage.ENDING and _main.ending_panel.visible, "Must finish on ENDING screen")

	print("PLAYTHROUGH_VERIFIED_OK")
	quit(0)
