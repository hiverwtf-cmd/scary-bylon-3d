class_name PCMonster
extends Node3D

var fans: Array[Node3D] = []
var fan_mats: Array[StandardMaterial3D] = []
var ram_heat_mats: Array[StandardMaterial3D] = []
var ram_rgb_mats: Array[StandardMaterial3D] = []
var ram_labels: Array[Label3D] = []

var internal_rgb_light: OmniLight3D
var fire_light: OmniLight3D
var dram_err_light: OmniLight3D
var drop_light: OmniLight3D

var dram_err_mat: StandardMaterial3D
var power_ring_mat: StandardMaterial3D
var aio_ring_mat: StandardMaterial3D
var gpu_led_mat: StandardMaterial3D

var broth_drop: MeshInstance3D
var sparks_particles: CPUParticles3D
var flames_particles: CPUParticles3D
var smoke_particles: CPUParticles3D

var fan_audio: AudioStreamPlayer3D
var sfx_audio: AudioStreamPlayer3D

var _state: String = "normal" # normal | jet_anomaly | burning | dead | dram_err
var mobile_mode: bool = false
var _time: float = 0.0
var _fan_speed: float = 14.0
var _ram_burned: bool = false
var _power_twitch_timer: float = 0.0

var _tex_mesh: Texture2D
var _tex_ram_ok: Texture2D
var _tex_ram_burned: Texture2D
var _tex_broth: Texture2D

var _snd_short_circuit: AudioStream
var _snd_bios_beeps: AudioStream


func _ready() -> void:
	_tex_mesh = load("res://assets/textures/pc_top_mesh.png") as Texture2D
	_tex_ram_ok = load("res://assets/textures/kingston_heatspreader.png") as Texture2D
	_tex_ram_burned = load("res://assets/textures/kingston_burned.png") as Texture2D
	_tex_broth = load("res://assets/textures/broth_golden.png") as Texture2D

	_snd_short_circuit = load("res://assets/audio/ram_short_circuit.wav") as AudioStream
	_snd_bios_beeps = load("res://assets/audio/bios_3_beeps.wav") as AudioStream

	_build_chassis()
	_build_internals()
	_build_kingston_fury_ram()
	_build_meltdown_fx()
	_build_audio()


func _build_chassis() -> void:
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.055, 0.058, 0.068)
	frame_mat.roughness = 0.55
	frame_mat.metallic = 0.45

	# Bottom base + feet
	_add_box(Vector3(0.0, 0.025, 0.0), Vector3(0.27, 0.04, 0.56), frame_mat)
	# PSU shroud
	_add_box(Vector3(0.0, 0.11, 0.0), Vector3(0.25, 0.13, 0.53), frame_mat)
	# Back motherboard tray (-X wall)
	_add_box(Vector3(-0.125, 0.30, 0.0), Vector3(0.02, 0.58, 0.56), frame_mat)
	# Rear panel (-Z) & front bezel (+Z)
	_add_box(Vector3(0.0, 0.30, -0.27), Vector3(0.27, 0.58, 0.025), frame_mat)
	_add_box(Vector3(0.0, 0.30, 0.27), Vector3(0.27, 0.58, 0.02), frame_mat)

	# Top perimeter rails leaving an open honeycomb grille directly over the RAM & CPU
	_add_box(Vector3(-0.095, 0.585, 0.0), Vector3(0.08, 0.025, 0.56), frame_mat)
	_add_box(Vector3(0.095, 0.585, 0.0), Vector3(0.08, 0.025, 0.56), frame_mat)
	_add_box(Vector3(0.0, 0.585, -0.21), Vector3(0.14, 0.025, 0.14), frame_mat)
	_add_box(Vector3(0.0, 0.585, 0.22), Vector3(0.14, 0.025, 0.12), frame_mat)

	# Top perforated honeycomb dust mesh right above the Kingston FURY sticks
	var mesh_mat := StandardMaterial3D.new()
	mesh_mat.albedo_texture = _tex_mesh
	mesh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mesh_mat.alpha_scissor_threshold = 0.45
	mesh_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_mat.roughness = 0.6
	mesh_mat.metallic = 0.7
	var top_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.15, 0.34)
	top_mesh.mesh = plane
	top_mesh.material_override = mesh_mat
	top_mesh.position = Vector3(0.0, 0.598, 0.01)
	add_child(top_mesh)

	# Glass side panel frame (+X side, facing player)
	_add_box(Vector3(0.128, 0.585, 0.0), Vector3(0.015, 0.02, 0.56), frame_mat)
	_add_box(Vector3(0.128, 0.025, 0.0), Vector3(0.015, 0.02, 0.56), frame_mat)
	_add_box(Vector3(0.128, 0.30, -0.27), Vector3(0.015, 0.56, 0.02), frame_mat)
	_add_box(Vector3(0.128, 0.30, 0.27), Vector3(0.015, 0.56, 0.02), frame_mat)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.60, 0.76, 0.92, 0.14)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.06
	glass_mat.metallic = 0.25
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glass := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(0.006, 0.53, 0.51)
	glass.mesh = gbox
	glass.material_override = glass_mat
	glass.position = Vector3(0.126, 0.305, 0.0)
	add_child(glass)

	# Interactive Top Power Button (layer 2)
	power_ring_mat = StandardMaterial3D.new()
	power_ring_mat.albedo_color = Color(0.1, 0.85, 1.0)
	power_ring_mat.emission_enabled = true
	power_ring_mat.emission = Color(0.1, 0.85, 1.0)
	power_ring_mat.emission_energy_multiplier = 2.2

	var pbtn := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.016
	pcyl.bottom_radius = 0.016
	pcyl.height = 0.008
	pbtn.mesh = pcyl
	pbtn.material_override = power_ring_mat
	pbtn.position = Vector3(0.06, 0.60, 0.23)
	add_child(pbtn)

	# StaticBody3D for Power Button & PC inspection interaction
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("interact_id", "pc_power")
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.32, 0.64, 0.60)
	col.shape = shape
	col.position = Vector3(0.0, 0.31, 0.0)
	body.add_child(col)
	add_child(body)

	# Solid world collider (layer 1)
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 1
	var scol := CollisionShape3D.new()
	var sshape := BoxShape3D.new()
	sshape.size = Vector3(0.28, 0.60, 0.56)
	scol.shape = sshape
	scol.position = Vector3(0.0, 0.30, 0.0)
	solid.add_child(scol)
	add_child(solid)


func _build_internals() -> void:
	# Motherboard PCB
	var mobo_mat := StandardMaterial3D.new()
	mobo_mat.albedo_color = Color(0.04, 0.045, 0.055)
	mobo_mat.roughness = 0.45
	mobo_mat.metallic = 0.3
	_add_box(Vector3(-0.095, 0.36, -0.02), Vector3(0.018, 0.36, 0.34), mobo_mat)

	# CPU AIO Pump Block + glowing ring
	var pump_mat := StandardMaterial3D.new()
	pump_mat.albedo_color = Color(0.08, 0.08, 0.10)
	pump_mat.metallic = 0.6
	_add_box(Vector3(-0.06, 0.40, -0.08), Vector3(0.055, 0.085, 0.085), pump_mat)

	aio_ring_mat = StandardMaterial3D.new()
	aio_ring_mat.albedo_color = Color(0.15, 0.78, 1.0)
	aio_ring_mat.emission_enabled = true
	aio_ring_mat.emission = Color(0.15, 0.78, 1.0)
	aio_ring_mat.emission_energy_multiplier = 2.4
	_add_box(Vector3(-0.031, 0.40, -0.08), Vector3(0.005, 0.056, 0.056), aio_ring_mat)

	# Massive Triple-Fan RTX MONSTER GPU
	var gpu_mat := StandardMaterial3D.new()
	gpu_mat.albedo_color = Color(0.09, 0.09, 0.11)
	gpu_mat.metallic = 0.65
	gpu_mat.roughness = 0.32
	_add_box(Vector3(-0.01, 0.25, -0.02), Vector3(0.16, 0.062, 0.32), gpu_mat)

	gpu_led_mat = StandardMaterial3D.new()
	gpu_led_mat.albedo_color = Color(0.45, 0.95, 0.30)
	gpu_led_mat.emission_enabled = true
	gpu_led_mat.emission = Color(0.45, 0.95, 0.30)
	gpu_led_mat.emission_energy_multiplier = 1.9
	_add_box(Vector3(0.072, 0.265, -0.02), Vector3(0.006, 0.012, 0.22), gpu_led_mat)

	var gpu_lbl := Label3D.new()
	gpu_lbl.text = "RTX MONSTER"
	gpu_lbl.font_size = 24
	gpu_lbl.pixel_size = 0.0012
	gpu_lbl.modulate = Color(0.8, 1.0, 0.85)
	gpu_lbl.position = Vector3(0.076, 0.244, 0.02)
	gpu_lbl.rotation_degrees = Vector3(0, 90, 0)
	add_child(gpu_lbl)

	# 5 ARGB Case Fans (3 front, 1 rear, 1 top)
	_create_fan(Vector3(0.0, 0.18, 0.245), Vector3(PI * 0.5, 0, 0), 0.055)
	_create_fan(Vector3(0.0, 0.31, 0.245), Vector3(PI * 0.5, 0, 0), 0.055)
	_create_fan(Vector3(0.0, 0.44, 0.245), Vector3(PI * 0.5, 0, 0), 0.055)
	_create_fan(Vector3(0.0, 0.43, -0.245), Vector3(PI * 0.5, 0, 0), 0.052)
	_create_fan(Vector3(0.0, 0.56, -0.10), Vector3(0, 0, 0), 0.055)

	# Internal ARGB OmniLight
	internal_rgb_light = OmniLight3D.new()
	internal_rgb_light.position = Vector3(0.02, 0.39, 0.02)
	internal_rgb_light.light_color = Color(0.35, 0.65, 1.0)
	internal_rgb_light.light_energy = 1.65
	internal_rgb_light.omni_range = 1.65
	add_child(internal_rgb_light)


func _create_fan(pos: Vector3, rot: Vector3, radius: float) -> void:
	var hub := Node3D.new()
	hub.position = pos
	hub.rotation = rot
	add_child(hub)

	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.18, 0.82, 1.0)
	fmat.emission_enabled = true
	fmat.emission = Color(0.18, 0.82, 1.0)
	fmat.emission_energy_multiplier = 1.75
	fan_mats.append(fmat)

	for b in range(5):
		var blade := MeshInstance3D.new()
		var bmesh := BoxMesh.new()
		bmesh.size = Vector3(radius * 1.7, 0.008, 0.016)
		blade.mesh = bmesh
		blade.material_override = fmat
		blade.rotation.y = float(b) * (TAU / 5.0)
		hub.add_child(blade)
	fans.append(hub)


func _build_kingston_fury_ram() -> void:
	# 2 hero DDR4 sticks mounted directly below the top honeycomb grille (y = 0.415, z = 0.032 & 0.068)
	var z_slots := [0.028, 0.068]
	for idx in range(z_slots.size()):
		var sz: float = z_slots[idx]
		var stick := Node3D.new()
		stick.position = Vector3(-0.038, 0.415, sz)
		add_child(stick)

		var heat_mat := StandardMaterial3D.new()
		heat_mat.albedo_texture = _tex_ram_ok
		heat_mat.metallic = 0.55
		heat_mat.roughness = 0.35
		ram_heat_mats.append(heat_mat)

		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.088, 0.072, 0.014)
		body.mesh = bm
		body.material_override = heat_mat
		stick.add_child(body)

		# Glowing top ARGB diffuser bar (pointing toward +Y top mesh and visible from +X)
		var rgb_mat := StandardMaterial3D.new()
		rgb_mat.albedo_color = Color(1.0, 0.2, 0.25)
		rgb_mat.emission_enabled = true
		rgb_mat.emission = Color(1.0, 0.2, 0.25)
		rgb_mat.emission_energy_multiplier = 2.8
		ram_rgb_mats.append(rgb_mat)

		var bar := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.086, 0.010, 0.012)
		bar.mesh = rm
		bar.material_override = rgb_mat
		bar.position = Vector3(0.0, 0.041, 0.0)
		stick.add_child(bar)

		# Visible crisp metallic branding on the +X side facing Denchi
		var lbl := Label3D.new()
		lbl.text = "KINGSTON FURY\nDDR4 3600MHz"
		lbl.font_size = 26
		lbl.pixel_size = 0.00085
		lbl.outline_size = 4
		lbl.modulate = Color(0.95, 0.96, 1.0)
		lbl.position = Vector3(0.046, 0.002, 0.0)
		lbl.rotation_degrees = Vector3(0, 90, 0)
		stick.add_child(lbl)
		ram_labels.append(lbl)

	# Motherboard DRAM_ERR Diagnostic LED right next to the DIMM slots
	dram_err_mat = StandardMaterial3D.new()
	dram_err_mat.albedo_color = Color(0.18, 0.02, 0.02)
	dram_err_mat.emission_enabled = false
	dram_err_mat.emission = Color(1.0, 0.04, 0.04)
	dram_err_mat.emission_energy_multiplier = 4.5

	var led := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.01, 0.012, 0.012)
	led.mesh = lm
	led.material_override = dram_err_mat
	led.position = Vector3(-0.082, 0.36, 0.095)
	add_child(led)

	var dram_lbl := Label3D.new()
	dram_lbl.text = "DRAM_ERR"
	dram_lbl.font_size = 18
	dram_lbl.pixel_size = 0.00075
	dram_lbl.modulate = Color(0.75, 0.25, 0.25)
	dram_lbl.position = Vector3(-0.078, 0.342, 0.095)
	dram_lbl.rotation_degrees = Vector3(0, 90, 0)
	add_child(dram_lbl)

	dram_err_light = OmniLight3D.new()
	dram_err_light.position = Vector3(-0.04, 0.38, 0.095)
	dram_err_light.light_color = Color(1.0, 0.04, 0.04)
	dram_err_light.light_energy = 0.0
	dram_err_light.omni_range = 0.65
	add_child(dram_err_light)


func _build_meltdown_fx() -> void:
	# Golden boiling broth droplet
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_texture = _tex_broth
	drop_mat.albedo_color = Color(1.0, 0.78, 0.18)
	drop_mat.emission_enabled = true
	drop_mat.emission = Color(0.95, 0.68, 0.12)
	drop_mat.emission_energy_multiplier = 1.4
	drop_mat.roughness = 0.08

	broth_drop = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.012
	sm.height = 0.024
	broth_drop.mesh = sm
	broth_drop.scale = Vector3(0.85, 1.45, 0.85)
	broth_drop.material_override = drop_mat
	broth_drop.position = Vector3(-0.032, 0.88, 0.048)
	broth_drop.visible = false
	add_child(broth_drop)

	drop_light = OmniLight3D.new()
	drop_light.light_color = Color(1.0, 0.78, 0.22)
	drop_light.light_energy = 0.0
	drop_light.omni_range = 0.55
	broth_drop.add_child(drop_light)

	# Shared glowing particle mesh
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.010, 0.010, 0.010)

	# 1) Electric short-circuit sparks
	sparks_particles = CPUParticles3D.new()
	sparks_particles.position = Vector3(-0.025, 0.43, 0.048)
	sparks_particles.emitting = false
	sparks_particles.one_shot = true
	sparks_particles.explosiveness = 0.92
	sparks_particles.amount = 40 if mobile_mode else 85
	sparks_particles.lifetime = 0.95
	sparks_particles.mesh = pmesh
	sparks_particles.direction = Vector3(0.5, 1.0, 0.0)
	sparks_particles.spread = 115.0
	sparks_particles.initial_velocity_min = 1.1
	sparks_particles.initial_velocity_max = 3.1
	sparks_particles.gravity = Vector3(0, -4.8, 0)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(0.75, 0.94, 1.0)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(0.55, 0.88, 1.0)
	spark_mat.emission_energy_multiplier = 6.0
	sparks_particles.material_override = spark_mat
	add_child(sparks_particles)

	# 2) Flames engulfing Kingston FURY DDR4 3600MHz
	var fmesh := SphereMesh.new()
	fmesh.radius = 0.022
	fmesh.height = 0.044
	flames_particles = CPUParticles3D.new()
	flames_particles.position = Vector3(-0.032, 0.42, 0.048)
	flames_particles.emitting = false
	flames_particles.amount = 20 if mobile_mode else 42
	flames_particles.lifetime = 0.52
	flames_particles.mesh = fmesh
	flames_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flames_particles.emission_box_extents = Vector3(0.04, 0.025, 0.028)
	flames_particles.direction = Vector3(0, 1, 0)
	flames_particles.spread = 22.0
	flames_particles.initial_velocity_min = 0.25
	flames_particles.initial_velocity_max = 0.65
	flames_particles.gravity = Vector3(0, 0.8, 0)
	flames_particles.scale_amount_min = 0.45
	flames_particles.scale_amount_max = 1.25
	var fire_mat := StandardMaterial3D.new()
	fire_mat.albedo_color = Color(1.0, 0.42, 0.08)
	fire_mat.emission_enabled = true
	fire_mat.emission = Color(1.0, 0.35, 0.04)
	fire_mat.emission_energy_multiplier = 4.5
	fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flames_particles.material_override = fire_mat
	add_child(flames_particles)

	fire_light = OmniLight3D.new()
	fire_light.position = Vector3(-0.01, 0.46, 0.05)
	fire_light.light_color = Color(1.0, 0.38, 0.08)
	fire_light.light_energy = 0.0
	fire_light.omni_range = 2.4
	add_child(fire_light)

	# 3) Billowing black smoke rising through top honeycomb grille
	var smk_mesh := SphereMesh.new()
	smk_mesh.radius = 0.034
	smk_mesh.height = 0.068
	smoke_particles = CPUParticles3D.new()
	smoke_particles.position = Vector3(-0.032, 0.45, 0.048)
	smoke_particles.emitting = false
	smoke_particles.amount = 22 if mobile_mode else 44
	smoke_particles.lifetime = 2.4
	smoke_particles.mesh = smk_mesh
	smoke_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke_particles.emission_box_extents = Vector3(0.04, 0.015, 0.03)
	smoke_particles.direction = Vector3(0.08, 1.0, 0.0)
	smoke_particles.spread = 18.0
	smoke_particles.initial_velocity_min = 0.24
	smoke_particles.initial_velocity_max = 0.52
	smoke_particles.gravity = Vector3(0, 0.12, 0)
	smoke_particles.scale_amount_min = 0.7
	smoke_particles.scale_amount_max = 2.6
	var smk_mat := StandardMaterial3D.new()
	smk_mat.albedo_color = Color(0.06, 0.06, 0.06, 0.72)
	smk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smk_mat.roughness = 1.0
	smoke_particles.material_override = smk_mat
	add_child(smoke_particles)


func _build_audio() -> void:
	fan_audio = AudioStreamPlayer3D.new()
	var fan_stream := load("res://assets/audio/pc_fan_loop.wav") as AudioStreamWAV
	if fan_stream != null:
		var loop_copy := fan_stream.duplicate() as AudioStreamWAV
		loop_copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop_copy.loop_end = int(2.9 * 44100.0)
		fan_audio.stream = loop_copy
	fan_audio.position = Vector3(0.0, 0.35, 0.0)
	fan_audio.unit_size = 1.8
	fan_audio.max_distance = 14.0
	fan_audio.volume_db = -12.0
	add_child(fan_audio)
	fan_audio.play()

	sfx_audio = AudioStreamPlayer3D.new()
	sfx_audio.position = Vector3(0.0, 0.42, 0.05)
	sfx_audio.unit_size = 2.5
	sfx_audio.max_distance = 16.0
	add_child(sfx_audio)


func _add_box(pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.material_override = mat
	m.position = pos
	add_child(m)
	return m


func _process(delta: float) -> void:
	_time += delta

	if _state == "normal":
		_fan_speed = 14.0
		var c := Color.from_hsv(fmod(_time * 0.16, 1.0), 0.78, 1.0)
		internal_rgb_light.light_color = c
		internal_rgb_light.light_energy = 1.65
		for fm in fan_mats:
			fm.emission = c
			fm.emission_energy_multiplier = 1.7
		for i in range(ram_rgb_mats.size()):
			var rc := Color.from_hsv(fmod(_time * 0.24 + float(i) * 0.18, 1.0), 0.9, 1.0)
			ram_rgb_mats[i].emission = rc
			ram_rgb_mats[i].emission_energy_multiplier = 2.8

	elif _state == "jet_anomaly":
		_fan_speed = 46.0
		var blink := 1.0 if fmod(_time * 12.0, 2.0) < 1.0 else 0.25
		var warn_col := Color(1.0, 0.08, 0.08)
		internal_rgb_light.light_color = warn_col
		internal_rgb_light.light_energy = 2.8 * blink
		for fm in fan_mats:
			fm.emission = warn_col
			fm.emission_energy_multiplier = 2.8 * blink
		for rm in ram_rgb_mats:
			rm.emission = warn_col
			rm.emission_energy_multiplier = 3.5 * blink

	elif _state == "burning":
		_fan_speed = maxf(0.0, _fan_speed - delta * 18.0)
		var f_flicker := 2.4 + sin(_time * 48.0) * 1.1 + cos(_time * 73.0) * 0.7
		fire_light.light_energy = maxf(0.5, f_flicker)
		internal_rgb_light.light_energy = 0.0

	elif _state == "dead":
		_fan_speed = 0.0
		fire_light.light_energy = 0.0
		internal_rgb_light.light_energy = 0.0

	elif _state == "dram_err":
		if _power_twitch_timer > 0.0:
			_power_twitch_timer -= delta
			_fan_speed = 6.5
		else:
			_fan_speed = 0.0
		fire_light.light_energy = 0.0
		dram_err_light.light_energy = 2.5 if fmod(_time * 2.5, 1.0) < 0.65 else 0.6

	for fan in fans:
		fan.rotate_object_local(Vector3.UP, _fan_speed * delta)


func set_state_normal() -> void:
	_state = "normal"
	fan_audio.volume_db = -12.0
	fan_audio.pitch_scale = 1.0
	if not fan_audio.playing:
		fan_audio.play()


func set_state_jet_anomaly() -> void:
	_state = "jet_anomaly"
	fan_audio.volume_db = 2.5
	fan_audio.pitch_scale = 1.75


func animate_drop_progress(progress: float) -> void:
	broth_drop.visible = true
	drop_light.light_energy = 1.2
	# Drops from mug rim (0.88) through top grille (0.598) directly onto Kingston FURY sticks (0.44)
	var p := clampf(progress, 0.0, 1.0)
	broth_drop.position = Vector3(-0.032, lerpf(0.88, 0.44, p * p), 0.048)


func trigger_ram_short_circuit() -> void:
	broth_drop.visible = false
	drop_light.light_energy = 0.0
	_state = "burning"
	_ram_burned = true

	# Char the Kingston FURY DDR4 3600MHz heatspreaders & turn off RGB
	for hm in ram_heat_mats:
		hm.albedo_texture = _tex_ram_burned
		hm.metallic = 0.1
		hm.roughness = 0.95
	for rm in ram_rgb_mats:
		rm.emission_enabled = false
		rm.albedo_color = Color(0.05, 0.05, 0.05)
	for lbl in ram_labels:
		lbl.modulate = Color(0.28, 0.24, 0.22)

	for fm in fan_mats:
		fm.emission_enabled = false
		fm.albedo_color = Color(0.08, 0.08, 0.09)
	aio_ring_mat.emission_enabled = false
	gpu_led_mat.emission_enabled = false
	power_ring_mat.emission = Color(1.0, 0.15, 0.05)
	power_ring_mat.emission_energy_multiplier = 1.2

	sparks_particles.restart()
	sparks_particles.emitting = true
	flames_particles.emitting = true
	smoke_particles.emitting = true

	if _snd_short_circuit != null:
		sfx_audio.stream = _snd_short_circuit
		sfx_audio.volume_db = 4.0
		sfx_audio.play()


func cut_power_dead() -> void:
	_state = "dead"
	flames_particles.emitting = false
	fire_light.light_energy = 0.0
	power_ring_mat.emission_enabled = false
	power_ring_mat.albedo_color = Color(0.1, 0.1, 0.1)
	fan_audio.stop()
	# Smoke continues lingering from charred Kingston FURY DDR4 3600MHz!
	smoke_particles.emitting = true


func trigger_bios_dram_death() -> void:
	_state = "dram_err"
	_power_twitch_timer = 0.35
	dram_err_mat.emission_enabled = true
	dram_err_mat.albedo_color = Color(1.0, 0.1, 0.1)
	dram_err_light.light_energy = 2.6
	smoke_particles.emitting = true

	if _snd_bios_beeps != null:
		sfx_audio.stream = _snd_bios_beeps
		sfx_audio.volume_db = 4.0
		sfx_audio.play()
