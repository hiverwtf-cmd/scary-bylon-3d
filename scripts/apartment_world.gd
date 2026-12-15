class_name ApartmentWorld
extends Node3D

var monitor_displays: MonitorDisplays

var daw_screen_mat: StandardMaterial3D
var chat_screen_mat: StandardMaterial3D
var desk_light_main: OmniLight3D
var desk_light_chat: OmniLight3D
var bedroom_bulb: OmniLight3D
var hallway_bulb: OmniLight3D
var hallway_bulb_mesh_mat: StandardMaterial3D
var uncle_red_light: OmniLight3D
var kitchen_bulb: OmniLight3D
var moonlight_spot: SpotLight3D

var uncle_door_pivot: Node3D
var portrait_mat: StandardMaterial3D
var fridge_door_pivot: Node3D
var fridge_light: OmniLight3D
var broth_pot_fridge: Node3D
var _pot_interact_body: StaticBody3D
var broth_pot_stove: Node3D
var burner_flame_ring: MeshInstance3D
var burner_light: OmniLight3D
var stove_steam: CPUParticles3D
var counter_mug: Node3D

var beat_audio: AudioStreamPlayer3D
var clock_audio: AudioStreamPlayer3D
var fridge_audio: AudioStreamPlayer3D
var boil_audio: AudioStreamPlayer3D
var hall_sfx_audio: AudioStreamPlayer3D
var kitchen_sfx_audio: AudioStreamPlayer3D

var _tex_wallpaper: Texture2D
var _tex_parquet: Texture2D
var _tex_tiles: Texture2D
var _tex_plaster: Texture2D
var _tex_door: Texture2D
var _tex_portrait_ok: Texture2D
var _tex_portrait_cursed: Texture2D
var _tex_broth: Texture2D

var _beat_bus_idx: int = -1
var _beat_lp_filter: AudioEffectLowPassFilter

var _hallway_flicker: bool = true
var mobile_mode: bool = false
var _hallway_dead: bool = false
var _kitchen_flicker: bool = false
var _stove_lit: bool = false
var _t: float = 0.0
var _door_target_deg: float = -34.0
var _fridge_target_deg: float = 0.0


func _ready() -> void:
	_load_textures()
	_setup_beat_audio_bus()

	monitor_displays = MonitorDisplays.new(mobile_mode)
	add_child(monitor_displays)

	_build_structure()
	_build_bedroom_props()
	_build_hallway_props()
	_build_kitchen_props()
	_build_exterior_city()
	_build_spatial_audio()


func _load_textures() -> void:
	_tex_wallpaper = load("res://assets/textures/wallpaper_soviet.png") as Texture2D
	_tex_parquet = load("res://assets/textures/parquet_wood.png") as Texture2D
	_tex_tiles = load("res://assets/textures/kitchen_tiles.png") as Texture2D
	_tex_plaster = load("res://assets/textures/plaster_stained.png") as Texture2D
	_tex_door = load("res://assets/textures/wood_door.png") as Texture2D
	_tex_portrait_ok = load("res://assets/textures/uncle_portrait_normal.png") as Texture2D
	_tex_portrait_cursed = load("res://assets/textures/uncle_portrait_cursed.png") as Texture2D
	_tex_broth = load("res://assets/textures/broth_golden.png") as Texture2D


func _setup_beat_audio_bus() -> void:
	_beat_bus_idx = AudioServer.get_bus_index("BeatBus")
	if _beat_bus_idx == -1:
		AudioServer.add_bus()
		_beat_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_beat_bus_idx, "BeatBus")
		_beat_lp_filter = AudioEffectLowPassFilter.new()
		_beat_lp_filter.cutoff_hz = 16000.0
		AudioServer.add_bus_effect(_beat_bus_idx, _beat_lp_filter)
	else:
		if AudioServer.get_bus_effect_count(_beat_bus_idx) > 0:
			_beat_lp_filter = AudioServer.get_bus_effect(_beat_bus_idx, 0) as AudioEffectLowPassFilter


func _make_mat(tex: Texture2D, tint: Color, uv_scale: Vector3, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tint
	m.roughness = rough
	m.uv1_scale = uv_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


func _solid_box(pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.material_override = mat
	m.position = pos

	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 1
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	sb.add_child(col)
	m.add_child(sb)
	add_child(m)
	return m


func _visual_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m


func _make_interact_box(parent: Node3D, pos: Vector3, sz: Vector3, interact_id: String) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 2
	sb.collision_mask = 0
	sb.position = pos
	sb.set_meta("interact_id", interact_id)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	sb.add_child(col)
	parent.add_child(sb)
	return sb


func _build_structure() -> void:
	var wall_mat := _make_mat(_tex_wallpaper, Color(0.76, 0.78, 0.72), Vector3(2.2, 1.4, 1.0), 0.92)
	var wall_hall_mat := _make_mat(_tex_wallpaper, Color(0.55, 0.56, 0.50), Vector3(2.4, 1.4, 1.0), 0.94)
	var wall_kitchen_mat := _make_mat(_tex_plaster, Color(0.75, 0.78, 0.72), Vector3(2.5, 1.4, 1.0), 0.88)
	var floor_wood := _make_mat(_tex_parquet, Color(0.68, 0.62, 0.56), Vector3(4.0, 4.0, 1.0), 0.78)
	var floor_hall := _make_mat(_tex_parquet, Color(0.54, 0.50, 0.45), Vector3(3.0, 6.0, 1.0), 0.82)
	var floor_tile := _make_mat(_tex_tiles, Color(0.78, 0.80, 0.76), Vector3(3.6, 3.6, 1.0), 0.72)
	var ceil_mat := _make_mat(_tex_plaster, Color(0.45, 0.45, 0.42), Vector3(4.0, 4.0, 1.0), 0.96)

	var h := 2.75
	var t := 0.16

	# --- BEDROOM (x in [-3.0, 3.0], z in [-3.0, 2.2]) ---
	_solid_box(Vector3(0.0, -0.05, -0.4), Vector3(6.2, 0.1, 5.4), floor_wood)
	_solid_box(Vector3(0.0, h + 0.05, -0.4), Vector3(6.2, 0.1, 5.4), ceil_mat)
	# South, West, East
	_solid_box(Vector3(0.0, h * 0.5, 2.2 + t * 0.5), Vector3(6.2, h, t), wall_mat)
	_solid_box(Vector3(-3.0 - t * 0.5, h * 0.5, -0.4), Vector3(t, h, 5.4), wall_mat)
	_solid_box(Vector3(3.0 + t * 0.5, h * 0.5, -0.4), Vector3(t, h, 5.4), wall_mat)
	# North wall with doorway x in [-0.6, 0.6]
	_solid_box(Vector3(-1.8, h * 0.5, -3.0), Vector3(2.4, h, t), wall_mat)
	_solid_box(Vector3(1.8, h * 0.5, -3.0), Vector3(2.4, h, t), wall_mat)
	_solid_box(Vector3(0.0, 2.50, -3.0), Vector3(1.2, 0.50, t), wall_mat)

	# --- L-SHAPED HALLWAY ---
	# Seg A floor/ceil (x in [-1.1, 1.1], z in [-9.5, -3.0])
	_solid_box(Vector3(0.0, -0.05, -6.25), Vector3(2.4, 0.1, 6.7), floor_hall)
	_solid_box(Vector3(0.0, h + 0.05, -6.25), Vector3(2.4, 0.1, 6.7), ceil_mat)
	# Seg B floor/ceil (x in [1.1, 5.5], z in [-9.5, -7.3])
	_solid_box(Vector3(3.3, -0.05, -8.4), Vector3(4.6, 0.1, 2.4), floor_hall)
	_solid_box(Vector3(3.3, h + 0.05, -8.4), Vector3(4.6, 0.1, 2.4), ceil_mat)

	# Hallway Seg A West wall (split for Uncle's room doorway z in [-6.65, -5.65])
	_solid_box(Vector3(-1.1 - t * 0.5, h * 0.5, -4.325), Vector3(t, h, 2.65), wall_hall_mat)
	_solid_box(Vector3(-1.1 - t * 0.5, h * 0.5, -8.075), Vector3(t, h, 2.85), wall_hall_mat)
	_solid_box(Vector3(-1.1 - t * 0.5, 2.48, -6.15), Vector3(t, 0.54, 1.0), wall_hall_mat)

	# Uncle's pitch-black red-lit alcove behind ajar door (x in [-2.3, -1.1], z in [-6.8, -5.5])
	var void_mat := StandardMaterial3D.new()
	void_mat.albedo_color = Color(0.02, 0.01, 0.01)
	_solid_box(Vector3(-1.7, -0.05, -6.15), Vector3(1.3, 0.1, 1.4), void_mat)
	_solid_box(Vector3(-2.35, h * 0.5, -6.15), Vector3(t, h, 1.5), void_mat)
	_solid_box(Vector3(-1.7, h * 0.5, -5.45), Vector3(1.3, h, t), void_mat)
	_solid_box(Vector3(-1.7, h * 0.5, -6.85), Vector3(1.3, h, t), void_mat)

	# Hallway Seg A East wall (z in [-7.3, -3.0])
	_solid_box(Vector3(1.1 + t * 0.5, h * 0.5, -5.15), Vector3(t, h, 4.3), wall_hall_mat)
	# Hallway Seg B South wall (x in [1.1, 5.5], z = -7.3)
	_solid_box(Vector3(3.3, h * 0.5, -7.3 - t * 0.5), Vector3(4.56, h, t), wall_hall_mat)
	# Hallway North wall (x in [-1.1, 5.5], z = -9.5)
	_solid_box(Vector3(2.2, h * 0.5, -9.5 - t * 0.5), Vector3(6.8, h, t), wall_hall_mat)

	# --- KITCHEN (x in [5.5, 10.5], z in [-10.5, -5.5]) ---
	_solid_box(Vector3(8.0, -0.05, -8.0), Vector3(5.2, 0.1, 5.2), floor_tile)
	_solid_box(Vector3(8.0, h + 0.05, -8.0), Vector3(5.2, 0.1, 5.2), ceil_mat)
	# Kitchen West wall / Hallway East boundary (x = 5.5, doorway at z in [-9.0, -7.8])
	_solid_box(Vector3(5.5, h * 0.5, -6.65), Vector3(t, h, 2.3), wall_kitchen_mat)
	_solid_box(Vector3(5.5, h * 0.5, -9.75), Vector3(t, h, 1.5), wall_kitchen_mat)
	_solid_box(Vector3(5.5, 2.50, -8.4), Vector3(t, 0.50, 1.2), wall_kitchen_mat)
	# Kitchen South & East walls
	_solid_box(Vector3(8.0, h * 0.5, -5.5 - t * 0.5), Vector3(5.2, h, t), wall_kitchen_mat)
	_solid_box(Vector3(10.5 + t * 0.5, h * 0.5, -8.0), Vector3(t, h, 5.2), wall_kitchen_mat)
	# Kitchen North wall (z = -10.5) with window opening x in [7.1, 8.9], y in [0.95, 2.25]
	_solid_box(Vector3(6.3, h * 0.5, -10.5), Vector3(1.6, h, t), wall_kitchen_mat)
	_solid_box(Vector3(9.7, h * 0.5, -10.5), Vector3(1.6, h, t), wall_kitchen_mat)
	_solid_box(Vector3(8.0, 0.475, -10.5), Vector3(1.8, 0.95, t), wall_kitchen_mat)
	_solid_box(Vector3(8.0, 2.50, -10.5), Vector3(1.8, 0.50, t), wall_kitchen_mat)

	# Window frame & dark foggy glass
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.14, 0.14, 0.15)
	_visual_box(self, Vector3(8.0, 1.60, -10.5), Vector3(0.04, 1.30, 0.04), frame_mat)
	var win_glass := StandardMaterial3D.new()
	win_glass.albedo_color = Color(0.28, 0.36, 0.45, 0.16)
	win_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	win_glass.roughness = 0.25
	_visual_box(self, Vector3(8.0, 1.60, -10.5), Vector3(1.76, 1.26, 0.015), win_glass)


func _build_bedroom_props() -> void:
	var dark_wood := StandardMaterial3D.new()
	dark_wood.albedo_color = Color(0.08, 0.065, 0.055)
	dark_wood.roughness = 0.6

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.07, 0.075, 0.085)
	metal_mat.metallic = 0.65
	metal_mat.roughness = 0.35

	# Gamer Desk at x = -2.35, z = 0.0
	_solid_box(Vector3(-2.35, 0.74, -0.05), Vector3(0.88, 0.045, 2.05), dark_wood)
	_solid_box(Vector3(-2.72, 0.36, -1.00), Vector3(0.06, 0.72, 0.06), metal_mat)
	_solid_box(Vector3(-1.98, 0.36, -1.00), Vector3(0.06, 0.72, 0.06), metal_mat)
	_solid_box(Vector3(-2.72, 0.36, 0.90), Vector3(0.06, 0.72, 0.06), metal_mat)
	_solid_box(Vector3(-1.98, 0.36, 0.90), Vector3(0.06, 0.72, 0.06), metal_mat)

	# Main 27" DAW Monitor (facing +X toward chair)
	_visual_box(self, Vector3(-2.55, 0.90, 0.05), Vector3(0.04, 0.28, 0.06), metal_mat)
	_visual_box(self, Vector3(-2.52, 1.07, 0.05), Vector3(0.03, 0.42, 0.72), metal_mat)
	daw_screen_mat = StandardMaterial3D.new()
	daw_screen_mat.albedo_texture = monitor_displays.get_daw_texture()
	daw_screen_mat.emission_enabled = true
	daw_screen_mat.emission_texture = monitor_displays.get_daw_texture()
	daw_screen_mat.emission_energy_multiplier = 1.4
	daw_screen_mat.roughness = 0.2
	_visual_box(self, Vector3(-2.50, 1.07, 0.05), Vector3(0.008, 0.38, 0.68), daw_screen_mat)

	# Second 24" Chat Monitor (angled slightly toward player)
	var chat_group := Node3D.new()
	chat_group.position = Vector3(-2.46, 1.05, 0.64)
	chat_group.rotation_degrees = Vector3(0, -24, 0)
	add_child(chat_group)
	_visual_box(chat_group, Vector3(0.0, -0.15, 0.0), Vector3(0.04, 0.26, 0.05), metal_mat)
	_visual_box(chat_group, Vector3(0.0, 0.0, 0.0), Vector3(0.03, 0.36, 0.52), metal_mat)
	chat_screen_mat = StandardMaterial3D.new()
	chat_screen_mat.albedo_texture = monitor_displays.get_chat_texture()
	chat_screen_mat.emission_enabled = true
	chat_screen_mat.emission_texture = monitor_displays.get_chat_texture()
	chat_screen_mat.emission_energy_multiplier = 1.25
	chat_screen_mat.roughness = 0.2
	_visual_box(chat_group, Vector3(0.018, 0.0, 0.0), Vector3(0.008, 0.33, 0.48), chat_screen_mat)

	# RGB Keyboard & Mouse + Studio Speakers
	var kbd_mat := StandardMaterial3D.new()
	kbd_mat.albedo_color = Color(0.08, 0.08, 0.1)
	kbd_mat.emission_enabled = true
	kbd_mat.emission = Color(0.55, 0.18, 0.95)
	kbd_mat.emission_energy_multiplier = 1.2
	_visual_box(self, Vector3(-2.14, 0.775, 0.06), Vector3(0.16, 0.02, 0.40), kbd_mat)
	_visual_box(self, Vector3(-2.14, 0.775, -0.24), Vector3(0.10, 0.024, 0.06), kbd_mat)
	_visual_box(self, Vector3(-2.48, 0.88, -0.38), Vector3(0.14, 0.22, 0.14), metal_mat)
	_visual_box(self, Vector3(-2.48, 0.88, 0.38), Vector3(0.14, 0.22, 0.14), metal_mat)

	# Gaming Chair at (-1.38, 0, 0)
	var chair_red := StandardMaterial3D.new()
	chair_red.albedo_color = Color(0.45, 0.05, 0.06)
	chair_red.roughness = 0.65
	_solid_box(Vector3(-1.38, 0.48, 0.0), Vector3(0.52, 0.08, 0.52), metal_mat)
	_solid_box(Vector3(-1.14, 0.96, 0.0), Vector3(0.09, 0.88, 0.50), chair_red)
	_visual_box(self, Vector3(-1.38, 0.24, 0.0), Vector3(0.08, 0.42, 0.08), metal_mat)
	_make_interact_box(self, Vector3(-1.34, 0.72, 0.0), Vector3(0.60, 1.10, 0.60), "chair")

	# Bed in far corner (x = 1.85, z = 1.1)
	var bed_mat := StandardMaterial3D.new()
	bed_mat.albedo_color = Color(0.16, 0.17, 0.22)
	var pillow_mat := StandardMaterial3D.new()
	pillow_mat.albedo_color = Color(0.65, 0.64, 0.60)
	_solid_box(Vector3(1.85, 0.24, 1.15), Vector3(1.95, 0.48, 1.25), bed_mat)
	_visual_box(self, Vector3(2.55, 0.54, 1.15), Vector3(0.38, 0.14, 0.85), pillow_mat)

	# Lights in bedroom
	desk_light_main = OmniLight3D.new()
	desk_light_main.position = Vector3(-2.10, 1.10, 0.05)
	desk_light_main.light_color = Color(0.45, 0.75, 1.0)
	desk_light_main.light_energy = 1.45
	desk_light_main.omni_range = 3.2
	add_child(desk_light_main)

	desk_light_chat = OmniLight3D.new()
	desk_light_chat.position = Vector3(-2.12, 1.06, 0.58)
	desk_light_chat.light_color = Color(0.35, 0.55, 0.90)
	desk_light_chat.light_energy = 0.65
	desk_light_chat.omni_range = 2.4
	add_child(desk_light_chat)

	bedroom_bulb = OmniLight3D.new()
	bedroom_bulb.position = Vector3(0.2, 2.52, -0.3)
	bedroom_bulb.light_color = Color(0.75, 0.72, 0.66)
	bedroom_bulb.light_energy = 0.65
	bedroom_bulb.omni_range = 7.5
	add_child(bedroom_bulb)


func _build_hallway_props() -> void:
	var door_mat := _make_mat(_tex_door, Color(0.85, 0.85, 0.85), Vector3(1, 1, 1), 0.75)

	# Uncle's slightly ajar room door at (-1.08, 0, -6.65)
	uncle_door_pivot = Node3D.new()
	uncle_door_pivot.position = Vector3(-1.08, 0.0, -6.65)
	uncle_door_pivot.rotation_degrees = Vector3(0, -34, 0)
	add_child(uncle_door_pivot)

	var door_mesh := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(0.06, 2.18, 0.98)
	door_mesh.mesh = dm
	door_mesh.position = Vector3(0.0, 1.09, 0.49)
	door_mesh.material_override = door_mat
	uncle_door_pivot.add_child(door_mesh)

	uncle_red_light = OmniLight3D.new()
	uncle_red_light.position = Vector3(-1.45, 1.25, -6.12)
	uncle_red_light.light_color = Color(1.0, 0.06, 0.05)
	uncle_red_light.light_energy = 2.6
	uncle_red_light.omni_range = 3.6
	uncle_red_light.light_volumetric_fog_energy = 3.2
	add_child(uncle_red_light)

	# Uncle Valera Portrait on East hallway wall (x = 1.08, z = -5.5)
	portrait_mat = StandardMaterial3D.new()
	portrait_mat.albedo_texture = _tex_portrait_ok
	portrait_mat.roughness = 0.6
	portrait_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_visual_box(self, Vector3(1.08, 1.62, -5.5), Vector3(0.04, 0.76, 0.60), portrait_mat)

	# Ticking wall clock
	var clock_mat := StandardMaterial3D.new()
	clock_mat.albedo_color = Color(0.14, 0.10, 0.07)
	_visual_box(self, Vector3(1.07, 1.85, -7.05), Vector3(0.08, 0.46, 0.34), clock_mat)
	var face_mat := StandardMaterial3D.new()
	face_mat.albedo_color = Color(0.84, 0.80, 0.70)
	_visual_box(self, Vector3(1.025, 1.94, -7.05), Vector3(0.02, 0.22, 0.22), face_mat)

	# Creepy coat-rack silhouette in dark corner (-0.82, 0, -9.12)
	var rack_mat := StandardMaterial3D.new()
	rack_mat.albedo_color = Color(0.03, 0.03, 0.035)
	_solid_box(Vector3(-0.82, 0.92, -9.12), Vector3(0.24, 1.84, 0.24), rack_mat)
	_visual_box(self, Vector3(-0.82, 1.32, -9.12), Vector3(0.38, 0.95, 0.32), rack_mat)

	# Hallway flickering ceiling bulb
	hallway_bulb_mesh_mat = StandardMaterial3D.new()
	hallway_bulb_mesh_mat.albedo_color = Color(1.0, 0.9, 0.6)
	hallway_bulb_mesh_mat.emission_enabled = true
	hallway_bulb_mesh_mat.emission = Color(1.0, 0.85, 0.5)
	hallway_bulb_mesh_mat.emission_energy_multiplier = 2.0
	_visual_box(self, Vector3(0.0, 2.66, -4.4), Vector3(0.10, 0.12, 0.10), hallway_bulb_mesh_mat)

	hallway_bulb = OmniLight3D.new()
	hallway_bulb.position = Vector3(0.0, 2.50, -4.4)
	hallway_bulb.light_color = Color(1.0, 0.84, 0.52)
	hallway_bulb.light_energy = 1.05
	hallway_bulb.omni_range = 5.2
	add_child(hallway_bulb)


func _build_kitchen_props() -> void:
	var fridge_mat := StandardMaterial3D.new()
	fridge_mat.albedo_color = Color(0.74, 0.76, 0.74)
	fridge_mat.roughness = 0.45

	var counter_mat := StandardMaterial3D.new()
	counter_mat.albedo_color = Color(0.26, 0.23, 0.20)
	counter_mat.roughness = 0.7

	var stove_mat := StandardMaterial3D.new()
	stove_mat.albedo_color = Color(0.68, 0.68, 0.66)
	stove_mat.roughness = 0.4

	var metal_pot := StandardMaterial3D.new()
	metal_pot.albedo_color = Color(0.66, 0.69, 0.74)
	metal_pot.metallic = 0.82
	metal_pot.roughness = 0.26

	var broth_mat := StandardMaterial3D.new()
	broth_mat.albedo_texture = _tex_broth
	broth_mat.albedo_color = Color(0.95, 0.76, 0.20)
	broth_mat.roughness = 0.18

	# Refrigerator at (9.85, 0, -9.65), front faces -X
	_solid_box(Vector3(10.12, 0.95, -9.65), Vector3(0.45, 1.90, 0.82), fridge_mat)
	_solid_box(Vector3(9.86, 1.84, -9.65), Vector3(0.68, 0.12, 0.82), fridge_mat)
	_solid_box(Vector3(9.86, 0.42, -9.65), Vector3(0.68, 0.84, 0.82), fridge_mat)
	_solid_box(Vector3(9.86, 1.26, -10.02), Vector3(0.68, 0.90, 0.08), fridge_mat)
	_solid_box(Vector3(9.86, 1.26, -9.28), Vector3(0.68, 0.90, 0.08), fridge_mat)

	# Hinged Fridge Door
	fridge_door_pivot = Node3D.new()
	fridge_door_pivot.position = Vector3(9.52, 0.95, -10.05)
	add_child(fridge_door_pivot)
	_visual_box(fridge_door_pivot, Vector3(0.0, 0.0, 0.40), Vector3(0.06, 1.88, 0.80), fridge_mat)
	_make_interact_box(fridge_door_pivot, Vector3(0.0, 0.0, 0.40), Vector3(0.28, 1.90, 0.86), "fridge")

	fridge_light = OmniLight3D.new()
	fridge_light.position = Vector3(9.65, 1.45, -9.65)
	fridge_light.light_color = Color(0.68, 0.90, 1.0)
	fridge_light.light_energy = 0.0
	fridge_light.omni_range = 2.6
	add_child(fridge_light)

	# Broth Pot inside Fridge
	broth_pot_fridge = Node3D.new()
	broth_pot_fridge.position = Vector3(9.72, 1.02, -9.65)
	add_child(broth_pot_fridge)
	_build_pot_mesh(broth_pot_fridge, metal_pot, broth_mat)
	_pot_interact_body = _make_interact_box(broth_pot_fridge, Vector3(0.0, 0.08, 0.0), Vector3(0.38, 0.30, 0.38), "broth_pot")

	# Gas Stove at (9.85, 0, -7.65)
	_solid_box(Vector3(9.85, 0.45, -7.65), Vector3(0.75, 0.90, 0.82), stove_mat)
	var grate_mat := StandardMaterial3D.new()
	grate_mat.albedo_color = Color(0.07, 0.07, 0.07)
	_visual_box(self, Vector3(9.80, 0.915, -7.65), Vector3(0.45, 0.03, 0.58), grate_mat)
	_make_interact_box(self, Vector3(9.80, 0.72, -7.65), Vector3(0.84, 0.95, 0.90), "stove")

	# Gas Burner Flame Ring + Light
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(0.2, 0.65, 1.0)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(0.25, 0.68, 1.0)
	flame_mat.emission_energy_multiplier = 4.2
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burner_flame_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.06
	torus.outer_radius = 0.11
	burner_flame_ring.mesh = torus
	burner_flame_ring.material_override = flame_mat
	burner_flame_ring.position = Vector3(9.75, 0.935, -7.65)
	burner_flame_ring.visible = false
	add_child(burner_flame_ring)

	burner_light = OmniLight3D.new()
	burner_light.position = Vector3(9.70, 1.05, -7.65)
	burner_light.light_color = Color(0.35, 0.72, 1.0)
	burner_light.light_energy = 0.0
	burner_light.omni_range = 2.6
	add_child(burner_light)

	# Pot placed on Stove (hidden until placed)
	broth_pot_stove = Node3D.new()
	broth_pot_stove.position = Vector3(9.75, 0.93, -7.65)
	broth_pot_stove.visible = false
	add_child(broth_pot_stove)
	_build_pot_mesh(broth_pot_stove, metal_pot, broth_mat)

	# Boiling Steam Particles
	var smesh := SphereMesh.new()
	smesh.radius = 0.04
	smesh.height = 0.08
	stove_steam = CPUParticles3D.new()
	stove_steam.position = Vector3(9.75, 1.12, -7.65)
	stove_steam.emitting = false
	stove_steam.amount = 16 if mobile_mode else 36
	stove_steam.lifetime = 1.6
	stove_steam.mesh = smesh
	stove_steam.direction = Vector3(0, 1, 0)
	stove_steam.spread = 22.0
	stove_steam.initial_velocity_min = 0.3
	stove_steam.initial_velocity_max = 0.65
	stove_steam.gravity = Vector3(0, 0.15, 0)
	stove_steam.scale_amount_min = 0.6
	stove_steam.scale_amount_max = 2.2
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color(0.88, 0.90, 0.94, 0.30)
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stove_steam.material_override = steam_mat
	add_child(stove_steam)

	# Adjacent Counter with Ceramic Mug (x = 9.85, z = -6.55)
	_solid_box(Vector3(9.85, 0.45, -6.55), Vector3(0.75, 0.90, 1.20), counter_mat)
	counter_mug = Node3D.new()
	counter_mug.position = Vector3(9.68, 0.90, -6.68)
	add_child(counter_mug)
	var mug_mat := StandardMaterial3D.new()
	mug_mat.albedo_color = Color(0.82, 0.79, 0.74)
	var mug_mesh := MeshInstance3D.new()
	var mcyl := CylinderMesh.new()
	mcyl.top_radius = 0.055
	mcyl.bottom_radius = 0.052
	mcyl.height = 0.12
	mug_mesh.mesh = mcyl
	mug_mesh.position = Vector3(0.0, 0.06, 0.0)
	mug_mesh.material_override = mug_mat
	counter_mug.add_child(mug_mesh)
	_make_interact_box(counter_mug, Vector3(0.0, 0.08, 0.0), Vector3(0.32, 0.28, 0.32), "mug")

	# Kitchen Table + Stools (x = 6.9, z = -6.7)
	_solid_box(Vector3(6.9, 0.72, -6.65), Vector3(1.15, 0.06, 0.85), counter_mat)
	_solid_box(Vector3(6.9, 0.36, -6.65), Vector3(0.12, 0.72, 0.12), metal_pot)

	# Kitchen Lights
	kitchen_bulb = OmniLight3D.new()
	kitchen_bulb.position = Vector3(8.0, 2.52, -8.0)
	kitchen_bulb.light_color = Color(0.78, 0.85, 0.74)
	kitchen_bulb.light_energy = 1.15
	kitchen_bulb.omni_range = 7.5
	add_child(kitchen_bulb)

	moonlight_spot = SpotLight3D.new()
	moonlight_spot.position = Vector3(8.0, 2.35, -12.6)
	moonlight_spot.look_at_from_position(moonlight_spot.position, Vector3(8.5, 0.6, -8.0), Vector3.UP)
	moonlight_spot.light_color = Color(0.45, 0.60, 0.92)
	moonlight_spot.light_energy = 2.4
	moonlight_spot.spot_range = 10.0
	moonlight_spot.spot_angle = 35.0
	moonlight_spot.light_volumetric_fog_energy = 2.0
	add_child(moonlight_spot)


func _build_pot_mesh(parent: Node3D, metal_mat: Material, broth_mat: Material) -> void:
	var pot := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.135
	cyl.bottom_radius = 0.125
	cyl.height = 0.16
	pot.mesh = cyl
	pot.position = Vector3(0.0, 0.08, 0.0)
	pot.material_override = metal_mat
	parent.add_child(pot)

	var liq := MeshInstance3D.new()
	var lcyl := CylinderMesh.new()
	lcyl.top_radius = 0.126
	lcyl.bottom_radius = 0.126
	lcyl.height = 0.02
	liq.mesh = lcyl
	liq.position = Vector3(0.0, 0.145, 0.0)
	liq.material_override = broth_mat
	parent.add_child(liq)


func _build_exterior_city() -> void:
	# Distant Soviet panel apartment silhouettes outside kitchen window
	var bldg_mat := StandardMaterial3D.new()
	bldg_mat.albedo_color = Color(0.03, 0.035, 0.05)
	bldg_mat.roughness = 1.0
	var win_lit := StandardMaterial3D.new()
	win_lit.albedo_color = Color(1.0, 0.84, 0.45)
	win_lit.emission_enabled = true
	win_lit.emission = Color(1.0, 0.80, 0.42)
	win_lit.emission_energy_multiplier = 1.2

	_visual_box(self, Vector3(5.0, 4.0, -24.0), Vector3(7.0, 12.0, 4.0), bldg_mat)
	_visual_box(self, Vector3(13.0, 4.5, -26.0), Vector3(8.0, 13.0, 4.0), bldg_mat)
	_visual_box(self, Vector3(4.5, 2.2, -21.95), Vector3(0.65, 0.85, 0.1), win_lit)
	_visual_box(self, Vector3(12.0, 3.8, -23.95), Vector3(0.65, 0.85, 0.1), win_lit)


func _build_spatial_audio() -> void:
	beat_audio = _make_loop_player("res://assets/audio/phonk_beat_loop.wav", 64.0 * (60.0 / 130.0 / 4.0), Vector3(-2.35, 1.0, 0.0), 2.5, 16.0, -7.0, "BeatBus")
	beat_audio.play()

	clock_audio = _make_loop_player("res://assets/audio/clock_tick_loop.wav", 2.0, Vector3(1.05, 1.85, -7.05), 1.4, 8.5, -14.0)
	clock_audio.play()

	fridge_audio = _make_loop_player("res://assets/audio/fridge_hum_loop.wav", 2.0, Vector3(9.8, 1.0, -9.65), 1.8, 9.0, -13.0)
	fridge_audio.play()

	boil_audio = _make_loop_player("res://assets/audio/broth_boil_loop.wav", 3.0, Vector3(9.75, 1.05, -7.65), 2.0, 10.0, -8.0)

	hall_sfx_audio = AudioStreamPlayer3D.new()
	hall_sfx_audio.position = Vector3(-0.6, 1.8, -5.6)
	hall_sfx_audio.unit_size = 3.0
	hall_sfx_audio.max_distance = 16.0
	add_child(hall_sfx_audio)

	kitchen_sfx_audio = AudioStreamPlayer3D.new()
	kitchen_sfx_audio.position = Vector3(9.7, 1.1, -8.4)
	kitchen_sfx_audio.unit_size = 3.0
	kitchen_sfx_audio.max_distance = 14.0
	add_child(kitchen_sfx_audio)


func _make_loop_player(path: String, dur_sec: float, pos: Vector3, unit_sz: float, max_dist: float, vol_db: float, bus_name: String = "Master") -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.position = pos
	p.unit_size = unit_sz
	p.max_distance = max_dist
	p.volume_db = vol_db
	p.bus = bus_name
	var wav := load(path) as AudioStreamWAV
	if wav != null:
		var copy := wav.duplicate() as AudioStreamWAV
		copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
		copy.loop_end = int(dur_sec * 44100.0)
		p.stream = copy
	add_child(p)
	return p


func _process(delta: float) -> void:
	_t += delta
	uncle_door_pivot.rotation_degrees.y = lerpf(uncle_door_pivot.rotation_degrees.y, _door_target_deg, minf(1.0, delta * 9.0))
	fridge_door_pivot.rotation_degrees.y = lerpf(fridge_door_pivot.rotation_degrees.y, _fridge_target_deg, minf(1.0, delta * 8.0))

	if not _hallway_dead and _hallway_flicker:
		var flick := 1.05 if sin(_t * 19.0) * cos(_t * 31.0) > -0.45 else 0.18
		hallway_bulb.light_energy = flick
		hallway_bulb_mesh_mat.emission_energy_multiplier = flick * 1.8

	if _kitchen_flicker:
		kitchen_bulb.light_energy = 0.55 if fmod(_t * 15.0, 2.0) < 1.2 else 0.08

	if _stove_lit:
		burner_light.light_energy = 1.65 + sin(_t * 28.0) * 0.25


func update_beat_occlusion(player_pos: Vector3, anomaly: bool) -> void:
	if _beat_lp_filter == null:
		return
	var dist := player_pos.distance_to(Vector3(-2.35, 1.0, 0.0))
	var t := clampf((dist - 1.5) / 8.0, 0.0, 1.0)
	_beat_lp_filter.cutoff_hz = lerpf(16000.0, 460.0, t)
	if anomaly:
		beat_audio.pitch_scale = 0.72 + sin(_t * 9.0) * 0.08
		beat_audio.volume_db = -1.5
	else:
		beat_audio.pitch_scale = 1.0
		beat_audio.volume_db = -7.0


func kill_beat_permanently() -> void:
	beat_audio.stop()


func pop_hallway_bulb() -> void:
	_hallway_dead = true
	hallway_bulb.light_energy = 0.0
	hallway_bulb_mesh_mat.emission_enabled = false
	var s := load("res://assets/audio/bulb_pop.wav") as AudioStream
	if s != null:
		hall_sfx_audio.stream = s
		hall_sfx_audio.position = Vector3(0.0, 2.4, -4.4)
		hall_sfx_audio.play()


func set_uncle_door_open(open_deg: float, slam: bool = false) -> void:
	_door_target_deg = open_deg
	if slam:
		var s := load("res://assets/audio/door_slam.wav") as AudioStream
		if s != null:
			hall_sfx_audio.stream = s
			hall_sfx_audio.position = Vector3(-1.05, 1.4, -6.1)
			hall_sfx_audio.play()


func play_uncle_whisper() -> void:
	var s := load("res://assets/audio/uncle_whisper.wav") as AudioStream
	if s != null:
		hall_sfx_audio.stream = s
		hall_sfx_audio.position = Vector3(-1.1, 1.65, -6.1)
		hall_sfx_audio.play()


func set_fridge_open(is_open: bool, slam_sound: bool = false) -> void:
	_fridge_target_deg = 102.0 if is_open else 0.0
	fridge_light.light_energy = 2.2 if is_open else 0.0
	var s := load("res://assets/audio/door_slam.wav" if slam_sound else "res://assets/audio/fridge_open.wav") as AudioStream
	if s != null:
		kitchen_sfx_audio.stream = s
		kitchen_sfx_audio.position = Vector3(9.5, 1.2, -9.6)
		kitchen_sfx_audio.play()


func take_pot_from_fridge() -> void:
	broth_pot_fridge.visible = false
	if _pot_interact_body != null:
		_pot_interact_body.collision_layer = 0


func place_pot_and_ignite_stove() -> void:
	broth_pot_stove.visible = true
	burner_flame_ring.visible = true
	_stove_lit = true
	stove_steam.emitting = true
	var s := load("res://assets/audio/stove_ignite.wav") as AudioStream
	if s != null:
		kitchen_sfx_audio.stream = s
		kitchen_sfx_audio.position = Vector3(9.75, 0.95, -7.65)
		kitchen_sfx_audio.play()
	boil_audio.play()


func pour_mug_from_stove() -> void:
	_stove_lit = false
	burner_flame_ring.visible = false
	burner_light.light_energy = 0.0
	stove_steam.emitting = false
	broth_pot_stove.visible = false
	counter_mug.visible = false
	boil_audio.stop()
	var s := load("res://assets/audio/pour_broth.wav") as AudioStream
	if s != null:
		kitchen_sfx_audio.stream = s
		kitchen_sfx_audio.position = Vector3(9.7, 1.0, -6.7)
		kitchen_sfx_audio.play()


func curse_portrait() -> void:
	portrait_mat.albedo_texture = _tex_portrait_cursed


func set_kitchen_flicker(active: bool) -> void:
	_kitchen_flicker = active
	if not active:
		kitchen_bulb.light_energy = 1.15


func set_monitors_anomaly() -> void:
	monitor_displays.set_daw_mode("anomaly")
	monitor_displays.set_chat_mode("haunted")
	desk_light_main.light_color = Color(1.0, 0.16, 0.14)
	desk_light_chat.light_color = Color(1.0, 0.12, 0.12)


func set_monitors_bsod() -> void:
	monitor_displays.set_daw_mode("bsod")
	monitor_displays.set_chat_mode("haunted")
	desk_light_main.light_color = Color(0.25, 0.35, 1.0)
	desk_light_main.light_energy = 1.9


func kill_monitors_black() -> void:
	monitor_displays.set_daw_mode("off")
	monitor_displays.set_chat_mode("off")
	daw_screen_mat.emission_enabled = false
	chat_screen_mat.emission_enabled = false
	desk_light_main.light_energy = 0.0
	desk_light_chat.light_energy = 0.0
