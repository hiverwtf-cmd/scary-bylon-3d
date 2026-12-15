class_name PlayerController
extends CharacterBody3D

signal interact_pressed(target_id: String)
signal stand_up_pressed
signal flashlight_toggled(is_on: bool)

var head: Node3D
var camera: Camera3D
var interact_ray: RayCast3D
var flashlight: SpotLight3D
var night_fill: OmniLight3D

var held_rig: Node3D
var held_pot: Node3D
var held_mug: Node3D
var mug_steam: CPUParticles3D

var footstep_player: AudioStreamPlayer
var ui_sfx_player: AudioStreamPlayer

var mode: String = "title" # title | seated | walking | cinematic | frozen
var yaw: float = PI * 0.5 # +PI/2 faces -X (toward Denchi's desk)
var pitch: float = -0.06
var flashlight_on: bool = false
var held_item: String = "none" # none | pot | mug_boiling
var panic_tremor: float = 0.0
var mobile_mode: bool = false
var mobile_move_input: Vector2 = Vector2.ZERO
var mobile_sprint: bool = false

var _bob_phase: float = 0.0
var _step_accum: float = 0.0
var _trauma: float = 0.0
var _t: float = 0.0
var _cinematic_pos: Vector3 = Vector3.ZERO
var _cinematic_target: Vector3 = Vector3.ZERO
var _cinematic_speed: float = 4.0

var _snd_step_wood: AudioStream
var _snd_step_tile: AudioStream
var _snd_click: AudioStream


func _ready() -> void:
	_register_inputs()
	_snd_step_wood = load("res://assets/audio/footstep_wood.wav") as AudioStream
	_snd_step_tile = load("res://assets/audio/footstep_tile.wav") as AudioStream
	_snd_click = load("res://assets/audio/flashlight_click.wav") as AudioStream

	collision_layer = 1
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.27
	cap.height = 1.66
	col.shape = cap
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

	head = Node3D.new()
	head.position = Vector3(0.0, 1.24, 0.0)
	add_child(head)

	camera = Camera3D.new()
	camera.fov = 78.0
	camera.near = 0.04
	camera.far = 65.0
	head.add_child(camera)

	interact_ray = RayCast3D.new()
	interact_ray.target_position = Vector3(0.0, 0.0, -2.55)
	interact_ray.collision_mask = 2
	interact_ray.enabled = true
	camera.add_child(interact_ray)

	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0.14, -0.10, -0.08)
	flashlight.light_color = Color(1.0, 0.94, 0.80)
	flashlight.light_energy = 8.5
	flashlight.spot_range = 20.0
	flashlight.spot_angle = 32.0
	flashlight.spot_attenuation = 1.0
	flashlight.light_volumetric_fog_energy = 2.6
	flashlight.shadow_enabled = false
	flashlight.visible = false
	camera.add_child(flashlight)

	night_fill = OmniLight3D.new()
	night_fill.light_color = Color(0.32, 0.38, 0.54)
	night_fill.light_energy = 0.42
	night_fill.omni_range = 4.5
	camera.add_child(night_fill)

	_build_held_rig()

	footstep_player = AudioStreamPlayer.new()
	footstep_player.volume_db = -8.0
	add_child(footstep_player)

	ui_sfx_player = AudioStreamPlayer.new()
	ui_sfx_player.volume_db = -4.0
	add_child(ui_sfx_player)

	set_seated_pose()


func _register_inputs() -> void:
	var key_map: Dictionary = {
		"move_forward": KEY_W,
		"move_back": KEY_S,
		"move_left": KEY_A,
		"move_right": KEY_D,
		"sprint": KEY_SHIFT,
		"interact": KEY_E,
		"flashlight": KEY_F,
		"stand_up": KEY_SPACE,
		"look_left": KEY_LEFT,
		"look_right": KEY_RIGHT,
		"look_up": KEY_UP,
		"look_down": KEY_DOWN,
	}
	for action_name: String in key_map.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
			var ev := InputEventKey.new()
			ev.keycode = key_map[action_name] as Key
			InputMap.action_add_event(action_name, ev)


func _build_held_rig() -> void:
	held_rig = Node3D.new()
	held_rig.position = Vector3(0.22, -0.24, -0.38)
	camera.add_child(held_rig)

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.68, 0.72, 0.78)
	metal_mat.metallic = 0.8
	metal_mat.roughness = 0.28

	var broth_tex := load("res://assets/textures/broth_golden.png") as Texture2D
	var broth_mat := StandardMaterial3D.new()
	broth_mat.albedo_texture = broth_tex
	broth_mat.albedo_color = Color(0.98, 0.78, 0.22)
	broth_mat.roughness = 0.14

	# Held Pot
	held_pot = Node3D.new()
	held_pot.visible = false
	held_rig.add_child(held_pot)
	var pm := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.105
	pcyl.bottom_radius = 0.095
	pcyl.height = 0.13
	pm.mesh = pcyl
	pm.material_override = metal_mat
	held_pot.add_child(pm)

	var pl := MeshInstance3D.new()
	var plm := CylinderMesh.new()
	plm.top_radius = 0.098
	plm.bottom_radius = 0.098
	plm.height = 0.015
	pl.mesh = plm
	pl.position = Vector3(0.0, 0.055, 0.0)
	pl.material_override = broth_mat
	held_pot.add_child(pl)

	# Held Brimming Boiling Mug
	held_mug = Node3D.new()
	held_mug.visible = false
	held_rig.add_child(held_mug)

	var mug_mat := StandardMaterial3D.new()
	mug_mat.albedo_color = Color(0.84, 0.80, 0.74)
	mug_mat.roughness = 0.35

	var mm := MeshInstance3D.new()
	var mcyl := CylinderMesh.new()
	mcyl.top_radius = 0.056
	mcyl.bottom_radius = 0.052
	mcyl.height = 0.125
	mm.mesh = mcyl
	mm.material_override = mug_mat
	held_mug.add_child(mm)

	var ml := MeshInstance3D.new()
	var mlm := CylinderMesh.new()
	mlm.top_radius = 0.052
	mlm.bottom_radius = 0.052
	mlm.height = 0.014
	ml.mesh = mlm
	ml.position = Vector3(0.0, 0.058, 0.0) # Brimming right at the top!
	ml.material_override = broth_mat
	held_mug.add_child(ml)

	# Rising Mug Steam
	var smesh := SphereMesh.new()
	smesh.radius = 0.014
	smesh.height = 0.028
	mug_steam = CPUParticles3D.new()
	mug_steam.position = Vector3(0.0, 0.075, 0.0)
	mug_steam.emitting = false
	mug_steam.amount = 10 if mobile_mode else 18
	mug_steam.lifetime = 0.9
	mug_steam.mesh = smesh
	mug_steam.direction = Vector3(0, 1, 0)
	mug_steam.spread = 20.0
	mug_steam.initial_velocity_min = 0.14
	mug_steam.initial_velocity_max = 0.28
	mug_steam.gravity = Vector3(0, 0.08, 0)
	mug_steam.scale_amount_min = 0.5
	mug_steam.scale_amount_max = 1.4
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color(0.92, 0.92, 0.95, 0.28)
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mug_steam.material_override = steam_mat
	held_mug.add_child(mug_steam)


func _unhandled_input(event: InputEvent) -> void:
	if mode == "title" or mode == "cinematic" or mode == "frozen":
		return

	if event is InputEventMouseMotion:
		if mobile_mode:
			return
		var mm := event as InputEventMouseMotion
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			yaw -= mm.relative.x * 0.0024
			pitch = clampf(pitch - mm.relative.y * 0.0024, -1.28, 1.28)

	elif event is InputEventMouseButton:
		if mobile_mode:
			return
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				_handle_interact_input()

	elif event.is_action_pressed("interact"):
		_handle_interact_input()
	elif event.is_action_pressed("stand_up") and mode == "seated":
		stand_up_pressed.emit()
	elif event.is_action_pressed("flashlight") and mode == "walking":
		toggle_flashlight()


func apply_touch_look(delta: Vector2) -> void:
	if mode != "seated" and mode != "walking":
		return
	yaw -= delta.x * 0.0042
	pitch = clampf(pitch - delta.y * 0.0042, -1.28, 1.28)


func _handle_interact_input() -> void:
	if mode == "seated":
		stand_up_pressed.emit()
		return
	if mode == "walking":
		interact_pressed.emit(get_look_interact_id())


func get_look_interact_id() -> String:
	if interact_ray.is_colliding():
		var col := interact_ray.get_collider()
		if col != null and col.has_meta("interact_id"):
			return String(col.get_meta("interact_id"))
	return ""


func toggle_flashlight(force_state: int = -1) -> void:
	if force_state == 0:
		flashlight_on = false
	elif force_state == 1:
		flashlight_on = true
	else:
		flashlight_on = not flashlight_on

	flashlight.visible = flashlight_on
	if _snd_click != null:
		ui_sfx_player.stream = _snd_click
		ui_sfx_player.play()
	flashlight_toggled.emit(flashlight_on)


func set_held_item(item: String) -> void:
	held_item = item
	held_pot.visible = (item == "pot")
	held_mug.visible = (item == "mug_boiling")
	mug_steam.emitting = (item == "mug_boiling")


func set_seated_pose() -> void:
	mode = "seated"
	global_position = Vector3(-1.18, 0.0, -0.18)
	head.position.y = 1.24
	yaw = PI * 0.46 # frames both the glowing DAW monitor and PC Monster (Kingston FURY)
	pitch = -0.16
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO


func stand_up() -> void:
	mode = "walking"
	global_position = Vector3(-0.78, 0.0, 0.05)
	head.position.y = 1.62
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	var stand_snd := load("res://assets/audio/chair_stand.wav") as AudioStream
	if stand_snd != null:
		ui_sfx_player.stream = stand_snd
		ui_sfx_player.play()


func start_cinematic(pos: Vector3, target: Vector3, speed: float = 4.0) -> void:
	mode = "cinematic"
	_cinematic_pos = pos
	_cinematic_target = target
	_cinematic_speed = speed


func update_cinematic_target(pos: Vector3, target: Vector3, speed: float = 4.0) -> void:
	_cinematic_pos = pos
	_cinematic_target = target
	_cinematic_speed = speed


func add_trauma(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)


func _physics_process(delta: float) -> void:
	_t += delta
	_trauma = maxf(0.0, _trauma - delta * 1.4)

	# Keyboard arrow look fallback
	if mode == "seated" or mode == "walking":
		var look_x := Input.get_axis("look_right", "look_left")
		var look_y := Input.get_axis("look_down", "look_up")
		if absf(look_x) > 0.01:
			yaw += look_x * 1.8 * delta
		if absf(look_y) > 0.01:
			pitch = clampf(pitch + look_y * 1.4 * delta, -1.28, 1.28)

	if mode == "seated":
		rotation.y = yaw
		head.rotation.x = pitch
		camera.position = Vector3.ZERO
		camera.rotation = Vector3.ZERO
		return

	if mode == "cinematic":
		var w := minf(1.0, delta * _cinematic_speed)
		camera.global_position = camera.global_position.lerp(_cinematic_pos, w)
		if not camera.global_position.is_equal_approx(_cinematic_target):
			var target_basis := camera.global_transform.looking_at(_cinematic_target, Vector3.UP).basis
			camera.global_transform.basis = camera.global_transform.basis.slerp(target_basis, w)
		if _trauma > 0.01:
			camera.position += Vector3(sin(_t * 58.0), cos(_t * 64.0), 0.0) * _trauma * 0.025
		return

	if mode != "walking":
		return

	rotation.y = yaw
	head.rotation.x = pitch

	var input_vec := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_forward", "move_back")
	)
	if mobile_move_input.length() > 0.05:
		input_vec = mobile_move_input
	var move_dir := Vector3.ZERO
	if input_vec.length() > 0.05:
		if input_vec.length() > 1.0:
			input_vec = input_vec.normalized()
		move_dir = (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

	var speed := 3.6 if (Input.is_action_pressed("sprint") or mobile_sprint) else 2.45
	if held_item == "mug_boiling":
		speed = 2.15 # careful carrying boiling broth!

	velocity.x = move_dir.x * speed
	velocity.z = move_dir.z * speed
	velocity.y = 0.0
	move_and_slide()

	# Head bob + footsteps
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.25:
		_bob_phase += delta * horiz_speed * 3.8
		_step_accum += horiz_speed * delta
		if _step_accum > 1.28:
			_step_accum = 0.0
			var on_tile := global_position.x > 5.4
			footstep_player.stream = _snd_step_tile if on_tile else _snd_step_wood
			footstep_player.pitch_scale = randf_range(0.92, 1.08)
			footstep_player.play()
	else:
		_bob_phase += delta * 1.4

	var bob_amp := 0.032 if horiz_speed > 0.25 else 0.005
	var shake := _trauma * _trauma * 0.035
	camera.position = Vector3(
		sin(_bob_phase * 0.5) * bob_amp * 0.6 + sin(_t * 55.0) * shake,
		sin(_bob_phase) * bob_amp + cos(_t * 63.0) * shake,
		0.0
	)
	camera.rotation = Vector3(sin(_t * 47.0) * shake * 0.4, cos(_t * 53.0) * shake * 0.4, 0.0)

	# Held Broth Mug slosh & panic tremor
	if held_item != "none":
		var tr := panic_tremor * 0.016
		held_rig.position = Vector3(
			0.22 + sin(_bob_phase * 0.5) * 0.012 + sin(_t * 48.0) * tr,
			-0.23 + sin(_bob_phase) * 0.010 + cos(_t * 53.0) * tr,
			-0.38
		)
		held_rig.rotation = Vector3(
			sin(_bob_phase) * 0.05 + sin(_t * 36.0) * panic_tremor * 0.14,
			0.0,
			cos(_bob_phase * 0.5) * 0.05 + cos(_t * 41.0) * panic_tremor * 0.16
		)
