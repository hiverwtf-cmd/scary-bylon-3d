class_name ScaryUncle
extends Node3D

var head_pivot: Node3D
var left_arm: Node3D
var right_arm: Node3D
var held_ram_group: Node3D
var face_light: OmniLight3D

var _mode: String = "hidden" # hidden | door_peek | kitchen_window | hallway_rush | final_jumpscare
var _t: float = 0.0
var _rush_z: float = -5.2
var _tex_burned: Texture2D


func _ready() -> void:
	_tex_burned = load("res://assets/textures/kingston_burned.png") as Texture2D
	_build_body()
	hide_uncle()


func _build_body() -> void:
	var shirt_mat := StandardMaterial3D.new()
	shirt_mat.albedo_color = Color(0.18, 0.06, 0.06)
	shirt_mat.roughness = 0.9

	var pants_mat := StandardMaterial3D.new()
	pants_mat.albedo_color = Color(0.06, 0.06, 0.08)
	pants_mat.roughness = 0.9

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.76, 0.71, 0.65)
	skin_mat.roughness = 0.68

	var black_mat := StandardMaterial3D.new()
	black_mat.albedo_color = Color(0.01, 0.01, 0.01)
	black_mat.roughness = 1.0

	var eye_glow := StandardMaterial3D.new()
	eye_glow.albedo_color = Color(1.0, 0.16, 0.16)
	eye_glow.emission_enabled = true
	eye_glow.emission = Color(1.0, 0.12, 0.12)
	eye_glow.emission_energy_multiplier = 4.2

	var tooth_mat := StandardMaterial3D.new()
	tooth_mat.albedo_color = Color(0.86, 0.82, 0.66)
	tooth_mat.roughness = 0.5

	# Tall lanky legs (0..0.95m)
	_box(self, Vector3(-0.12, 0.48, 0.0), Vector3(0.14, 0.96, 0.15), pants_mat)
	_box(self, Vector3(0.12, 0.48, 0.0), Vector3(0.14, 0.96, 0.15), pants_mat)

	# Hunched flannel torso (0.95..1.65m)
	_box(self, Vector3(0.0, 1.30, 0.0), Vector3(0.46, 0.72, 0.24), shirt_mat)

	# Abnormally long dangling arms
	left_arm = Node3D.new()
	left_arm.position = Vector3(-0.28, 1.60, 0.0)
	add_child(left_arm)
	_box(left_arm, Vector3(0.0, -0.38, 0.0), Vector3(0.10, 0.78, 0.10), shirt_mat)
	_box(left_arm, Vector3(0.0, -0.82, 0.02), Vector3(0.08, 0.16, 0.08), skin_mat)

	right_arm = Node3D.new()
	right_arm.position = Vector3(0.28, 1.60, 0.0)
	add_child(right_arm)
	_box(right_arm, Vector3(0.0, -0.38, 0.0), Vector3(0.10, 0.78, 0.10), shirt_mat)
	_box(right_arm, Vector3(0.0, -0.82, 0.02), Vector3(0.08, 0.16, 0.08), skin_mat)

	# Oversized uncanny head
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0.0, 1.72, 0.03)
	add_child(head_pivot)

	var skull := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.175
	sm.height = 0.39
	skull.mesh = sm
	skull.scale = Vector3(0.92, 1.15, 0.98)
	skull.position = Vector3(0.0, 0.16, 0.0)
	skull.material_override = skin_mat
	head_pivot.add_child(skull)

	# Greasy dark hair cap
	_box(head_pivot, Vector3(0.0, 0.31, -0.02), Vector3(0.30, 0.11, 0.30), black_mat)

	# Deep hollow eye sockets (+Z is forward face)
	_box(head_pivot, Vector3(-0.065, 0.19, 0.145), Vector3(0.062, 0.056, 0.04), black_mat)
	_box(head_pivot, Vector3(0.065, 0.19, 0.145), Vector3(0.062, 0.056, 0.04), black_mat)

	# Piercing red-white pinprick pupils
	_box(head_pivot, Vector3(-0.065, 0.19, 0.167), Vector3(0.016, 0.016, 0.01), eye_glow)
	_box(head_pivot, Vector3(0.065, 0.19, 0.167), Vector3(0.016, 0.016, 0.01), eye_glow)

	# Wide gaping crooked grin
	_box(head_pivot, Vector3(0.0, 0.06, 0.15), Vector3(0.18, 0.075, 0.045), black_mat)
	for t_i in range(6):
		var tx := -0.068 + float(t_i) * 0.027
		_box(head_pivot, Vector3(tx, 0.088, 0.171), Vector3(0.016, 0.022, 0.012), tooth_mat)
		_box(head_pivot, Vector3(tx, 0.032, 0.171), Vector3(0.016, 0.020, 0.012), tooth_mat)

	# Scary face under-light (enabled during scares)
	face_light = OmniLight3D.new()
	face_light.position = Vector3(0.0, 0.12, 0.35)
	face_light.light_color = Color(1.0, 0.14, 0.12)
	face_light.light_energy = 0.0
	face_light.omni_range = 1.6
	head_pivot.add_child(face_light)

	# Oversized charred Kingston FURY DDR4 3600MHz sticks held in final jumpscare
	held_ram_group = Node3D.new()
	held_ram_group.position = Vector3(0.0, 1.38, 0.38)
	held_ram_group.visible = false
	add_child(held_ram_group)

	var burned_mat := StandardMaterial3D.new()
	burned_mat.albedo_texture = _tex_burned
	burned_mat.roughness = 0.9
	for idx in [-1, 1]:
		var m := _box(held_ram_group, Vector3(float(idx) * 0.08, 0.0, 0.0), Vector3(0.14, 0.055, 0.018), burned_mat)
		m.rotation_degrees = Vector3(12, 0, float(idx) * 14)
		var lbl := Label3D.new()
		lbl.text = "KINGSTON FURY\n3600MHz [RIP]"
		lbl.font_size = 24
		lbl.pixel_size = 0.001
		lbl.modulate = Color(1.0, 0.25, 0.2)
		lbl.position = Vector3(float(idx) * 0.08, 0.0, 0.014)
		held_ram_group.add_child(lbl)


func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta

	# Uncanny twitching head tilt
	var twitch := sin(_t * 17.0) * 0.04 if fmod(_t, 2.3) < 0.25 else 0.0
	head_pivot.rotation.z = sin(_t * 2.2) * 0.14 + twitch
	head_pivot.rotation.x = sin(_t * 3.1) * 0.06

	if _mode == "hallway_rush":
		_rush_z += delta * 5.2
		position.z = _rush_z
		position.x = 0.05 + sin(_t * 28.0) * 0.08
		left_arm.rotation.x = -1.1 + sin(_t * 18.0) * 0.35
		right_arm.rotation.x = -1.1 - sin(_t * 18.0) * 0.35
	elif _mode == "final_jumpscare":
		position += Vector3(sin(_t * 55.0) * 0.006, cos(_t * 62.0) * 0.006, 0.0)


func hide_uncle() -> void:
	_mode = "hidden"
	visible = false
	face_light.light_energy = 0.0
	held_ram_group.visible = false


func pose_door_peek() -> void:
	_mode = "door_peek"
	visible = true
	held_ram_group.visible = false
	global_position = Vector3(-1.26, 0.0, -6.12)
	rotation_degrees = Vector3(0, 78, 0)
	left_arm.rotation = Vector3(-0.35, 0.0, 0.2)
	right_arm.rotation = Vector3(-0.75, 0.0, -0.3)
	face_light.light_energy = 1.4


func pose_kitchen_window() -> void:
	_mode = "kitchen_window"
	visible = true
	held_ram_group.visible = false
	global_position = Vector3(8.0, -0.15, -11.30)
	rotation_degrees = Vector3(0, 0, 0) # faces +Z into kitchen
	left_arm.rotation = Vector3(-0.2, 0, 0)
	right_arm.rotation = Vector3(-0.2, 0, 0)
	face_light.light_energy = 0.65


func start_hallway_rush() -> void:
	_mode = "hallway_rush"
	visible = true
	held_ram_group.visible = false
	_rush_z = -5.6
	global_position = Vector3(0.05, 0.0, _rush_z)
	rotation_degrees = Vector3(0, 0, 0) # rushes toward +Z (bedroom)
	face_light.light_energy = 3.2


func pose_final_jumpscare(cam: Camera3D) -> void:
	_mode = "final_jumpscare"
	visible = true
	held_ram_group.visible = true
	left_arm.rotation = Vector3(-1.35, 0.15, 0.0)
	right_arm.rotation = Vector3(-1.35, -0.15, 0.0)
	face_light.light_energy = 5.5

	var forward := -cam.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.05:
		forward = Vector3.FORWARD
	forward = forward.normalized()

	# Place directly 0.72m in front of player camera, matching eye height (~1.84m Uncle head)
	var target_pos := cam.global_position + forward * 0.72
	target_pos.y = cam.global_position.y - 1.82
	global_position = target_pos
	look_at(Vector3(cam.global_position.x, target_pos.y, cam.global_position.z), Vector3.UP, true)
