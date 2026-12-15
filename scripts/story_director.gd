class_name StoryDirector
extends Node3D

enum Stage {
	TITLE,
	SEATED,
	GO_KITCHEN,
	FRIDGE_CLOSED,
	FRIDGE_OPEN,
	CARRY_POT,
	HEATING_BROTH,
	BROTH_READY,
	RETURN_WITH_MUG,
	CINEMATIC_DRIP,
	CINEMATIC_MELTDOWN,
	TRY_POWER_BTN,
	BIOS_DEATH,
	FINAL_JUMPSCARE,
	ENDING,
}

var stage: Stage = Stage.TITLE

var world: ApartmentWorld
var pc_monster: PCMonster
var scary_uncle: ScaryUncle
var player: PlayerController

var vhs_rect: ColorRect
var vhs_mat: ShaderMaterial

var title_panel: PanelContainer
var hud_root: Control
var ending_panel: PanelContainer

var rec_label: Label
var objective_label: Label
var ram_pill: Label
var flashlight_pill: Label
var prompt_label: Label
var inspect_label: Label
var broth_bar_wrap: VBoxContainer
var broth_temp_label: Label
var broth_bar: ProgressBar
var subtitle_panel: PanelContainer
var subtitle_label: Label
var fps_pill: Label
var mobile_controls: Control
var touch_toggle_btn: Button

const MobileControlsScript := preload("res://scripts/mobile_controls.gd")

var is_mobile: bool = false
var touch_enabled: bool = false

var global_sfx: AudioStreamPlayer
var drone_player: AudioStreamPlayer

var _t: float = 0.0
var _rec_seconds: float = 0.0
var _stage_timer: float = 0.0
var _heat_timer: float = 0.0
var _subtitle_timer: float = 0.0

var _bulb_popped: bool = false
var _door_peek_done: bool = false
var _door_slammed: bool = false
var _entered_kitchen: bool = false
var _portrait_cursed: bool = false
var _window_scare_done: bool = false
var _pc_anomaly_done: bool = false
var _hallway_ambush_done: bool = false
var _cinematic_mug: Node3D

var _panic_level: float = 0.0
var _glitch_level: float = 0.0
var _arc_flash: float = 0.0


func _ready() -> void:
	is_mobile = (
		OS.has_feature("android")
		or OS.has_feature("mobile")
		or ("--mobile-preview" in OS.get_cmdline_user_args())
		or ("--mobile-preview" in OS.get_cmdline_args())
	)
	touch_enabled = is_mobile or DisplayServer.is_touchscreen_available()
	if is_mobile:
		var win := get_window()
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.content_scale_size = Vector2i(960, 540)
	AudioServer.set_bus_volume_db(0, -6.0)
	_build_environment()
	_build_world_actors()
	_build_vhs_and_ui()
	_build_global_audio()
	_setup_title_camera()


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.014, 0.024)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.11, 0.12, 0.16)
	env.ambient_light_energy = 0.95

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	if is_mobile:
		# Ultra-fast Mali-G52 GLES3 path: no SSAO, no volumetric fog, no bloom postpass
		env.glow_enabled = false
		env.ssao_enabled = false
		env.volumetric_fog_enabled = false
		env.fog_enabled = true
		env.fog_light_color = Color(0.035, 0.040, 0.058)
		env.fog_density = 0.042
	else:
		env.glow_enabled = true
		env.glow_intensity = 0.78
		env.glow_bloom = 0.28
		env.ssao_enabled = true
		env.fog_enabled = true
		env.fog_light_color = Color(0.035, 0.040, 0.058)
		env.fog_density = 0.036
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.025
		env.volumetric_fog_albedo = Color(0.40, 0.44, 0.54)

	we.environment = env
	add_child(we)


func _build_world_actors() -> void:
	world = ApartmentWorld.new()
	world.mobile_mode = is_mobile
	add_child(world)

	pc_monster = PCMonster.new()
	pc_monster.mobile_mode = is_mobile
	pc_monster.position = Vector3(-2.02, 0.0, -0.92)
	add_child(pc_monster)

	scary_uncle = ScaryUncle.new()
	add_child(scary_uncle)

	player = PlayerController.new()
	player.mobile_mode = touch_enabled
	add_child(player)
	player.interact_pressed.connect(_on_player_interact)
	player.stand_up_pressed.connect(_on_player_stand_up)
	player.flashlight_toggled.connect(_on_flashlight_toggled)

	# Cinematic mug prop placed directly above PC top honeycomb grille during drip cutscene
	_cinematic_mug = Node3D.new()
	_cinematic_mug.visible = false
	var mug_mat := StandardMaterial3D.new()
	mug_mat.albedo_color = Color(0.84, 0.80, 0.74)
	var mm := MeshInstance3D.new()
	var mc := CylinderMesh.new()
	mc.top_radius = 0.054
	mc.bottom_radius = 0.050
	mc.height = 0.12
	mm.mesh = mc
	mm.material_override = mug_mat
	_cinematic_mug.add_child(mm)

	var broth_mat := StandardMaterial3D.new()
	broth_mat.albedo_texture = load("res://assets/textures/broth_golden.png") as Texture2D
	broth_mat.albedo_color = Color(0.98, 0.78, 0.22)
	var ml := MeshInstance3D.new()
	var mlc := CylinderMesh.new()
	mlc.top_radius = 0.050
	mlc.bottom_radius = 0.050
	mlc.height = 0.015
	ml.mesh = mlc
	ml.position = Vector3(0.0, 0.056, 0.0)
	ml.material_override = broth_mat
	_cinematic_mug.add_child(ml)

	_cinematic_mug.position = Vector3(-2.05, 0.94, -0.87)
	add_child(_cinematic_mug)


func _build_vhs_and_ui() -> void:
	# Layer 5: VHS Shader
	var vhs_layer := CanvasLayer.new()
	vhs_layer.layer = 5
	add_child(vhs_layer)

	vhs_rect = ColorRect.new()
	vhs_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vhs_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vhs_mat = ShaderMaterial.new()
	var shader_path := "res://shaders/vhs_mobile.gdshader" if is_mobile else "res://shaders/vhs_horror.gdshader"
	vhs_mat.shader = load(shader_path) as Shader
	vhs_rect.material = vhs_mat
	vhs_layer.add_child(vhs_rect)

	# Layer 10: Crisp HUD & Menus
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	_build_title_screen(ui_layer)
	_build_hud(ui_layer)
	_build_ending_screen(ui_layer)

	# Layer 12: Multi-Touch Virtual Controls
	var touch_layer := CanvasLayer.new()
	touch_layer.layer = 12
	add_child(touch_layer)
	mobile_controls = MobileControlsScript.new()
	mobile_controls.visible = false
	mobile_controls.interact_requested.connect(_on_touch_interact)
	mobile_controls.flashlight_requested.connect(_on_touch_flashlight)
	mobile_controls.look_dragged.connect(func(d: Vector2) -> void: player.apply_touch_look(d))
	touch_layer.add_child(mobile_controls)


func _make_dark_panel(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_content_margin_all(18)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	return sb


func _build_title_screen(parent: Node) -> void:
	title_panel = PanelContainer.new()
	title_panel.set_anchors_preset(Control.PRESET_CENTER)
	title_panel.custom_minimum_size = Vector2(640, 390)
	title_panel.offset_left = -320.0
	title_panel.offset_right = 320.0
	title_panel.offset_top = -195.0
	title_panel.offset_bottom = 195.0
	title_panel.add_theme_stylebox_override("panel", _make_dark_panel(Color(0.03, 0.03, 0.05, 0.88), Color(0.65, 0.08, 0.08)))
	parent.add_child(title_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	title_panel.add_child(vbox)

	var badge := Label.new()
	badge.text = "● REC  03:14  |  ГОДОТ 4.7  |  3D ПСИХОЛОГИЧЕСКИЙ ХОРРОР"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25))
	badge.add_theme_font_size_override("font_size", 14)
	vbox.add_child(badge)

	var title := Label.new()
	title.text = "SCARY БУЛЬОН 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(0.96, 0.94, 0.90))
	title.add_theme_font_size_override("font_size", 44)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "ИСТОРИЯ ОДНОЙ КАПЛИ И KINGSTON FURY DDR4 3600MHz"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25))
	sub.add_theme_font_size_override("font_size", 16)
	vbox.add_child(sub)

	var lore := Label.new()
	lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lore.text = "Ночь. 03:14. Ты — Денчи на бите. Твой несохранённый фонк-проект крутится на Игровом Монстре с двумя планками KINGSTON FURY DDR4 3600MHz.\nТы решаешь сходить на тёмную кухню разогреть куриный бульон...\nНо в коридоре не спит Страшный Дядя. И одна капля кипятка изменит всё."
	lore.add_theme_color_override("font_color", Color(0.82, 0.84, 0.88))
	lore.add_theme_font_size_override("font_size", 15)
	vbox.add_child(lore)

	var ctrls := Label.new()
	ctrls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrls.text = "WASD — Ходьба   |   Мышь / Стрелки — Обзор   |   E / ЛКМ — Действие   |   F — Фонарик   |   Shift — Бег"
	ctrls.add_theme_color_override("font_color", Color(0.62, 0.72, 0.84))
	ctrls.add_theme_font_size_override("font_size", 13)
	vbox.add_child(ctrls)

	var vol_row := HBoxContainer.new()
	vol_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vol_row.add_theme_constant_override("separation", 12)
	vbox.add_child(vol_row)

	var vol_lbl := Label.new()
	vol_lbl.text = "Громкость:"
	vol_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84))
	vol_lbl.add_theme_font_size_override("font_size", 14)
	vol_row.add_child(vol_lbl)

	var vol_slider := HSlider.new()
	vol_slider.min_value = -30.0
	vol_slider.max_value = 3.0
	vol_slider.step = 1.0
	vol_slider.value = -6.0
	vol_slider.custom_minimum_size = Vector2(180, 20)
	vol_slider.value_changed.connect(func(v: float) -> void: AudioServer.set_bus_volume_db(0, v))
	vol_row.add_child(vol_slider)

	touch_toggle_btn = Button.new()
	touch_toggle_btn.text = "СЕНСОР: ВКЛ" if touch_enabled else "СЕНСОР: ВЫКЛ"
	touch_toggle_btn.custom_minimum_size = Vector2(140, 30)
	touch_toggle_btn.add_theme_font_size_override("font_size", 13)
	touch_toggle_btn.pressed.connect(_on_toggle_touch_mode)
	vol_row.add_child(touch_toggle_btn)

	var start_btn := Button.new()
	start_btn.name = "StartBtn"
	start_btn.text = "[  СЕСТЬ ЗА БИТ (03:14)  ]"
	start_btn.custom_minimum_size = Vector2(320, 52)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.add_theme_font_size_override("font_size", 20)
	start_btn.pressed.connect(start_game)
	vbox.add_child(start_btn)


func _build_hud(parent: Node) -> void:
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	parent.add_child(hud_root)

	# Top-left REC & Objective
	var tl := VBoxContainer.new()
	tl.position = Vector2(22, 18)
	tl.add_theme_constant_override("separation", 8)
	hud_root.add_child(tl)

	rec_label = Label.new()
	rec_label.text = "● REC  03:14:00"
	rec_label.add_theme_color_override("font_color", Color(1.0, 0.22, 0.22))
	rec_label.add_theme_font_size_override("font_size", 18)
	tl.add_child(rec_label)

	var obj_panel := PanelContainer.new()
	obj_panel.add_theme_stylebox_override("panel", _make_dark_panel(Color(0.04, 0.04, 0.06, 0.74), Color(0.35, 0.35, 0.42)))
	tl.add_child(obj_panel)

	objective_label = Label.new()
	objective_label.text = "ЗАДАНИЕ: ..."
	objective_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.90))
	objective_label.add_theme_font_size_override("font_size", 15)
	obj_panel.add_child(objective_label)

	# Top-right status pills (anchored cleanly with plenty of width so long Russian status never clips)
	var tr := VBoxContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.anchor_top = 0.0
	tr.anchor_bottom = 0.0
	tr.offset_left = -560.0
	tr.offset_right = -22.0
	tr.offset_top = 18.0
	tr.offset_bottom = 90.0
	tr.add_theme_constant_override("separation", 6)
	hud_root.add_child(tr)

	flashlight_pill = Label.new()
	flashlight_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	flashlight_pill.text = "ФОНАРИК [F]: ВЫКЛ"
	flashlight_pill.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
	flashlight_pill.add_theme_font_size_override("font_size", 14)
	tr.add_child(flashlight_pill)

	ram_pill = Label.new()
	ram_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ram_pill.text = "ОЗУ: KINGSTON FURY DDR4 3600MHz [ОК]"
	ram_pill.add_theme_color_override("font_color", Color(0.35, 0.95, 0.50))
	ram_pill.add_theme_font_size_override("font_size", 14)
	tr.add_child(ram_pill)

	fps_pill = Label.new()
	fps_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_pill.text = "FPS: 60"
	fps_pill.visible = is_mobile
	fps_pill.add_theme_color_override("font_color", Color(0.60, 0.88, 1.0))
	fps_pill.add_theme_font_size_override("font_size", 13)
	tr.add_child(fps_pill)

	# Upper-center Broth Heating Progress Bar
	broth_bar_wrap = VBoxContainer.new()
	broth_bar_wrap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	broth_bar_wrap.custom_minimum_size = Vector2(380, 0)
	broth_bar_wrap.position = Vector2(-190, 26)
	broth_bar_wrap.visible = false
	hud_root.add_child(broth_bar_wrap)

	broth_temp_label = Label.new()
	broth_temp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	broth_temp_label.text = "БУЛЬОН ГРЕЕТСЯ: 18°C"
	broth_temp_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25))
	broth_temp_label.add_theme_font_size_override("font_size", 16)
	broth_bar_wrap.add_child(broth_temp_label)

	broth_bar = ProgressBar.new()
	broth_bar.min_value = 18.0
	broth_bar.max_value = 100.0
	broth_bar.value = 18.0
	broth_bar.custom_minimum_size = Vector2(380, 18)
	broth_bar_wrap.add_child(broth_bar)

	# Center Reticle + Interact Prompt + Inspect Caption
	var center_dot := ColorRect.new()
	center_dot.set_anchors_preset(Control.PRESET_CENTER)
	center_dot.size = Vector2(6, 6)
	center_dot.position = Vector2(-3, -3)
	center_dot.color = Color(1, 1, 1, 0.75)
	center_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(center_dot)

	prompt_label = Label.new()
	prompt_label.set_anchors_preset(Control.PRESET_CENTER)
	prompt_label.custom_minimum_size = Vector2(560, 32)
	prompt_label.position = Vector2(-280, 22)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	prompt_label.add_theme_font_size_override("font_size", 17)
	hud_root.add_child(prompt_label)

	inspect_label = Label.new()
	inspect_label.set_anchors_preset(Control.PRESET_CENTER)
	inspect_label.custom_minimum_size = Vector2(640, 32)
	inspect_label.position = Vector2(-320, 56)
	inspect_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inspect_label.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	inspect_label.add_theme_font_size_override("font_size", 14)
	hud_root.add_child(inspect_label)

	# Bottom Subtitles (kept narrower on mobile so they sit cleanly between joystick & action buttons)
	subtitle_panel = PanelContainer.new()
	subtitle_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	var sub_half := 240.0 if touch_enabled else 380.0
	subtitle_panel.custom_minimum_size = Vector2(sub_half * 2.0, 56)
	subtitle_panel.offset_left = -sub_half
	subtitle_panel.offset_right = sub_half
	subtitle_panel.offset_top = -108.0
	subtitle_panel.offset_bottom = -22.0
	subtitle_panel.visible = false
	subtitle_panel.add_theme_stylebox_override("panel", _make_dark_panel(Color(0.02, 0.02, 0.03, 0.84), Color(0.45, 0.12, 0.12)))
	hud_root.add_child(subtitle_panel)

	subtitle_label = Label.new()
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	subtitle_label.add_theme_font_size_override("font_size", 17)
	subtitle_panel.add_child(subtitle_label)


func _build_ending_screen(parent: Node) -> void:
	ending_panel = PanelContainer.new()
	ending_panel.set_anchors_preset(Control.PRESET_CENTER)
	ending_panel.custom_minimum_size = Vector2(660, 380)
	ending_panel.offset_left = -330.0
	ending_panel.offset_right = 330.0
	ending_panel.offset_top = -190.0
	ending_panel.offset_bottom = 190.0
	ending_panel.visible = false
	ending_panel.add_theme_stylebox_override("panel", _make_dark_panel(Color(0.04, 0.01, 0.015, 0.94), Color(0.88, 0.10, 0.10)))
	parent.add_child(ending_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	ending_panel.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "КОНЦОВКА: «БУЛЬОННАЯ ТРАГЕДИЯ 3600MHz»"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_color_override("font_color", Color(1.0, 0.22, 0.22))
	hdr.add_theme_font_size_override("font_size", 28)
	vbox.add_child(hdr)

	var report := Label.new()
	report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	report.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	report.text = "ОТЧЁТ О ПОСМЕРТНОМ ВСКРЫТИИ ПК:\n\n• Пациент: Игровой Монстр Денчи на бите\n• Причина смерти: Одна кипящая капля куриного бульона (100°C), проникшая через верхнюю сетку корпуса прямо на контакты KINGSTON FURY DDR4 3600MHz.\n• Потери: Обе плашки ОЗУ выгорели дотла, проект phonk_3600mhz_UNSAVED.flp утрачен навеки.\n• Наблюдатель: Страшный Дядя всё видел из темноты."
	report.add_theme_color_override("font_color", Color(0.92, 0.90, 0.88))
	report.add_theme_font_size_override("font_size", 15)
	vbox.add_child(report)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 20)
	vbox.add_child(btns)

	var restart_btn := Button.new()
	restart_btn.name = "RestartBtn"
	restart_btn.text = "[  ПЕРЕЖИТЬ КОШМАР ЗАНОВО  ]"
	restart_btn.custom_minimum_size = Vector2(280, 46)
	restart_btn.pressed.connect(func() -> void: get_tree().reload_current_scene())
	btns.add_child(restart_btn)

	var quit_btn := Button.new()
	quit_btn.text = "[  ВЫЙТИ  ]"
	quit_btn.custom_minimum_size = Vector2(140, 46)
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	btns.add_child(quit_btn)


func _build_global_audio() -> void:
	global_sfx = AudioStreamPlayer.new()
	global_sfx.volume_db = -2.0
	add_child(global_sfx)

	drone_player = AudioStreamPlayer.new()
	var dstream := load("res://assets/audio/horror_drone_loop.wav") as AudioStreamWAV
	if dstream != null:
		var copy := dstream.duplicate() as AudioStreamWAV
		copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
		copy.loop_end = int(5.9 * 44100.0)
		drone_player.stream = copy
	drone_player.volume_db = -14.0
	add_child(drone_player)
	drone_player.play()


func _play_global(wav_path: String, vol_db: float = -2.0) -> void:
	var s := load(wav_path) as AudioStream
	if s != null:
		global_sfx.stream = s
		global_sfx.volume_db = vol_db
		global_sfx.play()


func _show_subtitle(speaker: String, text: String, duration: float = 4.2) -> void:
	subtitle_label.text = "[%s]  %s" % [speaker, text]
	subtitle_panel.visible = true
	_subtitle_timer = duration


func _setup_title_camera() -> void:
	stage = Stage.TITLE
	player.mode = "title"
	player.camera.global_position = Vector3(-1.35, 1.05, -0.10)
	player.camera.look_at(Vector3(-2.05, 0.56, -0.78), Vector3.UP)
	world.beat_audio.volume_db = -18.0
	pc_monster.fan_audio.volume_db = -22.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func start_game() -> void:
	title_panel.visible = false
	hud_root.visible = true
	stage = Stage.SEATED
	world.beat_audio.volume_db = -7.0
	pc_monster.set_state_normal()
	player.set_seated_pose()
	objective_label.text = "ЗАДАНИЕ: Встать из-за Игрового Монстра [E / Пробел]"
	_show_subtitle("ДЕНЧИ НА БИТЕ", "Фух, бит почти готов... Только жрать охота пиздец. Пойду погрею бульон на кухне.", 5.0)
	if not touch_enabled and not DisplayServer.get_name().contains("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_toggle_touch_mode() -> void:
	touch_enabled = not touch_enabled
	player.mobile_mode = touch_enabled
	touch_toggle_btn.text = "СЕНСОР: ВКЛ" if touch_enabled else "СЕНСОР: ВЫКЛ"
	var sub_half := 240.0 if touch_enabled else 380.0
	subtitle_panel.custom_minimum_size = Vector2(sub_half * 2.0, 56)
	subtitle_panel.offset_left = -sub_half
	subtitle_panel.offset_right = sub_half


func _on_touch_interact() -> void:
	if player.mode == "seated":
		_on_player_stand_up()
	elif player.mode == "walking":
		_on_player_interact(player.get_look_interact_id())


func _on_touch_flashlight() -> void:
	if player.mode == "walking":
		player.toggle_flashlight()


func _on_player_stand_up() -> void:
	if stage != Stage.SEATED:
		return
	player.stand_up()
	stage = Stage.GO_KITCHEN
	objective_label.text = "ЗАДАНИЕ: Идите по тёмному коридору на кухню"
	_show_subtitle("ДЕНЧИ НА БИТЕ", "Главное не забыть сохранить проект, когда вернусь... Фонарик если что на [F].", 4.5)


func _on_flashlight_toggled(is_on: bool) -> void:
	flashlight_pill.text = "ФОНАРИК [F]: ВКЛ" if is_on else "ФОНАРИК [F]: ВЫКЛ"
	flashlight_pill.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45) if is_on else Color(0.75, 0.78, 0.85))
	if mobile_controls != null:
		mobile_controls.set_flashlight_state(is_on)


func _on_player_interact(target_id: String) -> void:
	match stage:
		Stage.SEATED:
			_on_player_stand_up()
		Stage.FRIDGE_CLOSED:
			if target_id == "fridge" or player.global_position.distance_to(Vector3(9.5, 0.0, -9.65)) < 2.2:
				stage = Stage.FRIDGE_OPEN
				world.set_fridge_open(true, false)
				objective_label.text = "ЗАДАНИЕ: Взять кастрюлю с бульоном из холодильника [E]"
				_show_subtitle("ДЕНЧИ", "О, вот и батина кастрюля с золотистым бульоном...", 3.5)
		Stage.FRIDGE_OPEN:
			if target_id == "broth_pot" or target_id == "fridge" or player.global_position.distance_to(Vector3(9.7, 0.0, -9.65)) < 2.2:
				stage = Stage.CARRY_POT
				world.take_pot_from_fridge()
				world.set_fridge_open(false, true)
				player.set_held_item("pot")
				player.add_trauma(0.35)
				objective_label.text = "ЗАДАНИЕ: Поставить бульон на газовую плиту [E]"
				_show_subtitle("ДЕНЧИ", "Бля! Холодильник сам захлопнулся?! Надо быстро согреть и валить в комнату.", 4.2)
		Stage.CARRY_POT:
			if target_id == "stove" or player.global_position.distance_to(Vector3(9.6, 0.0, -7.65)) < 2.3:
				stage = Stage.HEATING_BROTH
				_heat_timer = 0.0
				player.set_held_item("none")
				world.place_pot_and_ignite_stove()
				broth_bar_wrap.visible = true
				objective_label.text = "ЗАДАНИЕ: Ждать пока бульон закипит (100°C)..."
				_show_subtitle("ДЕНЧИ", "Газ пошёл. Ждём пока закипит...", 3.2)
		Stage.BROTH_READY:
			if target_id == "mug" or target_id == "stove" or player.global_position.distance_to(Vector3(9.6, 0.0, -7.0)) < 2.6:
				stage = Stage.RETURN_WITH_MUG
				broth_bar_wrap.visible = false
				world.pour_mug_from_stove()
				player.set_held_item("mug_boiling")
				objective_label.text = "ЗАДАНИЕ: Аккуратно донесите кипящий бульон к компу!"
				_show_subtitle("ДЕНЧИ", "Налил до самых краёв... Кипяток 100°C, только бы не пролить!", 4.2)
		Stage.RETURN_WITH_MUG:
			if target_id == "pc_power" or target_id == "chair" or player.global_position.distance_to(pc_monster.global_position) < 2.2:
				_begin_drip_cinematic()
		Stage.TRY_POWER_BTN:
			if target_id == "pc_power" or player.global_position.distance_to(pc_monster.global_position) < 2.4:
				_trigger_bios_death_sequence()


func _process(delta: float) -> void:
	_t += delta
	if stage != Stage.TITLE and stage != Stage.ENDING:
		_rec_seconds += delta
		var secs := int(_rec_seconds) % 60
		var mins := 14 + int(_rec_seconds) / 60
		rec_label.text = "● REC  03:%02d:%02d" % [mins, secs]

	if _subtitle_timer > 0.0:
		_subtitle_timer -= delta
		if _subtitle_timer <= 0.0:
			subtitle_panel.visible = false

	_panic_level = maxf(0.0, _panic_level - delta * 0.16)
	_glitch_level = maxf(0.0, _glitch_level - delta * 0.55)
	_arc_flash = maxf(0.0, _arc_flash - delta * 2.1)

	vhs_mat.set_shader_parameter("panic_level", _panic_level)
	vhs_mat.set_shader_parameter("glitch_intensity", _glitch_level)
	vhs_mat.set_shader_parameter("arc_flash", _arc_flash)

	if stage != Stage.TITLE:
		world.update_beat_occlusion(player.global_position, _pc_anomaly_done and stage < Stage.CINEMATIC_MELTDOWN)

	if fps_pill.visible:
		fps_pill.text = "FPS: %d" % Engine.get_frames_per_second()

	var show_touch := touch_enabled and (player.mode == "seated" or player.mode == "walking") and stage != Stage.TITLE and stage != Stage.ENDING
	if mobile_controls != null:
		if mobile_controls.visible != show_touch:
			mobile_controls.visible = show_touch
			if not show_touch:
				mobile_controls.reset_touch()
		if show_touch:
			player.mobile_move_input = mobile_controls.move_vector
			player.mobile_sprint = mobile_controls.is_sprinting
		else:
			player.mobile_move_input = Vector2.ZERO
			player.mobile_sprint = false

	_update_prompts()
	if mobile_controls != null and mobile_controls.visible:
		mobile_controls.set_action_hint(prompt_label.text != "")
	_update_story_events(delta)


func _update_prompts() -> void:
	if player.mode == "seated":
		prompt_label.text = "[E] / [Пробел]  Встать с игрового кресла"
		inspect_label.text = "ИГРОВОЙ МОНСТР: Kingston FURY DDR4 3600MHz (2x8GB) — 41°C"
		return
	if player.mode != "walking":
		prompt_label.text = ""
		inspect_label.text = ""
		return

	var tid := player.get_look_interact_id()
	inspect_label.text = ""
	if tid == "pc_power":
		inspect_label.text = "Игровой Монстр — внутри KINGSTON FURY DDR4 3600MHz"

	match stage:
		Stage.FRIDGE_CLOSED:
			if tid == "fridge" or player.global_position.distance_to(Vector3(9.5, 0.0, -9.65)) < 2.1:
				prompt_label.text = "[E]  Открыть холодильник"
			else:
				prompt_label.text = ""
		Stage.FRIDGE_OPEN:
			if tid == "broth_pot" or tid == "fridge" or player.global_position.distance_to(Vector3(9.7, 0.0, -9.65)) < 2.1:
				prompt_label.text = "[E]  Взять кастрюлю с бульоном"
			else:
				prompt_label.text = ""
		Stage.CARRY_POT:
			if tid == "stove" or player.global_position.distance_to(Vector3(9.6, 0.0, -7.65)) < 2.2:
				prompt_label.text = "[E]  Поставить кастрюлю на плиту и зажечь газ"
			else:
				prompt_label.text = ""
		Stage.BROTH_READY:
			if tid == "mug" or tid == "stove" or player.global_position.distance_to(Vector3(9.6, 0.0, -7.0)) < 2.5:
				prompt_label.text = "[E]  Налить кипящий бульон в кружку (до краёв)"
			else:
				prompt_label.text = ""
		Stage.RETURN_WITH_MUG:
			if player.global_position.distance_to(pc_monster.global_position) < 2.1:
				prompt_label.text = "[E]  Подойти к столу с кружкой"
			else:
				prompt_label.text = ""
		Stage.TRY_POWER_BTN:
			if tid == "pc_power" or player.global_position.distance_to(pc_monster.global_position) < 2.3:
				prompt_label.text = "[E]  Нажать кнопку POWER на Игровом Монстре!"
			else:
				prompt_label.text = ""
		_:
			prompt_label.text = ""


func _update_story_events(delta: float) -> void:
	var ppos := player.global_position

	if stage == Stage.GO_KITCHEN:
		if not _bulb_popped and ppos.z < -3.8:
			_bulb_popped = true
			world.pop_hallway_bulb()
			_glitch_level = 0.45
			_show_subtitle("ДЕНЧИ", "Твою мать, лампочка перегорела! Нажми [F], чтобы включить фонарик.", 4.2)

		if not _door_peek_done and ppos.z < -5.0:
			_door_peek_done = true
			scary_uncle.pose_door_peek()
			world.play_uncle_whisper()
			_panic_level = 0.55
			_show_subtitle("СТРАШНЫЙ ДЯДЯ", "Опять в три ночи жрёшь, Денчик... Смотри не капни бульоном на три-шестьсот мегагерц...", 4.8)

		if _door_peek_done and not _door_slammed and ppos.z < -6.3:
			_door_slammed = true
			scary_uncle.hide_uncle()
			world.set_uncle_door_open(0.0, true)
			player.add_trauma(0.4)
			_glitch_level = 0.65

		if not _entered_kitchen and ppos.x > 5.8:
			_entered_kitchen = true
			stage = Stage.FRIDGE_CLOSED
			objective_label.text = "ЗАДАНИЕ: Открыть холодильник и достать бульон [E]"

	elif stage == Stage.HEATING_BROTH:
		_heat_timer += delta
		var progress := clampf(_heat_timer / 16.0, 0.0, 1.0)
		var temp := lerpf(18.0, 100.0, progress)
		broth_bar.value = temp
		broth_temp_label.text = "БУЛЬОН ГРЕЕТСЯ: %d°C" % int(round(temp))

		if temp >= 35.0 and not _portrait_cursed:
			_portrait_cursed = true
			world.curse_portrait()
			world.set_kitchen_flicker(true)
			_play_global("res://assets/audio/heartbeat.wav", -3.0)

		if temp >= 55.0 and not _window_scare_done:
			_window_scare_done = true
			scary_uncle.pose_kitchen_window()
			_play_global("res://assets/audio/jumpscare_sting.wav", -3.0)
			_panic_level = 0.65
			_glitch_level = 0.70
			_show_subtitle("ДЕНЧИ", "БЛЯТЬ! Кто-то стоит за кухонным окном на улице?! Дядя?!", 4.0)

		if temp >= 75.0 and not _pc_anomaly_done:
			_pc_anomaly_done = true
			pc_monster.set_state_jet_anomaly()
			world.set_monitors_anomaly()
			_panic_level = 0.85
			ram_pill.text = "ОЗУ: KINGSTON FURY 3600MHz [СКАЧОК 1.98V!]"
			ram_pill.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25))
			_show_subtitle("ДЕНЧИ", "Что с моим Игровым Монстром?! Кулера в комнате воют как турбина и бит замедлился!", 4.5)

		if progress >= 1.0:
			stage = Stage.BROTH_READY
			world.set_kitchen_flicker(false)
			scary_uncle.hide_uncle()
			broth_temp_label.text = "БУЛЬОН КИПИТ: 100°C!"
			objective_label.text = "ЗАДАНИЕ: Перелить кипящий бульон в кружку [E]"
			_show_subtitle("ДЕНЧИ", "Бульон закипел! Переливаю в кружку и бегу обратно к компу.", 3.8)

	elif stage == Stage.RETURN_WITH_MUG:
		# Scary Uncle hallway rush ambush
		if not _hallway_ambush_done and ppos.x < 1.9 and ppos.z > -8.6:
			_hallway_ambush_done = true
			scary_uncle.start_hallway_rush()
			_play_global("res://assets/audio/jumpscare_sting.wav", 1.0)
			player.add_trauma(0.85)
			player.panic_tremor = 1.0
			_panic_level = 1.0
			_glitch_level = 0.95
			_show_subtitle("СТРАШНЫЙ ДЯДЯ", "НЕ ДОНЕСЁШЬ!! ОН КАПНЕТ!!", 3.2)

		if _hallway_ambush_done and scary_uncle.visible and scary_uncle.position.z > ppos.z - 0.5:
			scary_uncle.hide_uncle()
			world.set_uncle_door_open(-28.0, true)

		# Auto-trigger the tragic drip when carrying trembling boiling mug right up to the desk/PC
		if ppos.distance_to(pc_monster.global_position) < 1.38:
			_begin_drip_cinematic()

	elif stage == Stage.CINEMATIC_DRIP:
		_stage_timer += delta
		var p := clampf(_stage_timer / 2.9, 0.0, 1.0)
		pc_monster.animate_drop_progress(p)
		_cinematic_mug.rotation.z = sin(_t * 42.0) * 0.14
		_panic_level = 0.95
		if _stage_timer >= 2.95:
			_begin_meltdown_cinematic()

	elif stage == Stage.CINEMATIC_MELTDOWN:
		_stage_timer += delta
		_panic_level = 1.0
		if _stage_timer >= 4.4:
			_finish_meltdown_power_cut()

	elif stage == Stage.BIOS_DEATH:
		_stage_timer += delta
		_panic_level = 1.0
		if _stage_timer >= 2.65:
			_trigger_final_jumpscare()

	elif stage == Stage.FINAL_JUMPSCARE:
		_stage_timer += delta
		_panic_level = 1.0
		_glitch_level = 0.9
		player.add_trauma(0.45)
		if _stage_timer >= 2.1:
			_show_ending()


func _begin_drip_cinematic() -> void:
	stage = Stage.CINEMATIC_DRIP
	_stage_timer = 0.0
	player.set_held_item("none")
	player.toggle_flashlight(0)
	_cinematic_mug.visible = true
	player.start_cinematic(Vector3(-1.42, 0.94, -0.58), Vector3(-2.04, 0.72, -0.89), 6.0)
	player.add_trauma(0.65)
	_play_global("res://assets/audio/slowmo_drip.wav", 2.0)
	_glitch_level = 0.55
	objective_label.text = "О НЕТ..."
	_show_subtitle("ДЕНЧИ", "БЛЯТЬ, РУКИ ТРЯСУТСЯ... КАПЛЯ ПОЛЕТЕЛА ПРЯМО В СЕТКУ КОРПУСА!!", 3.0)


func _begin_meltdown_cinematic() -> void:
	stage = Stage.CINEMATIC_MELTDOWN
	_stage_timer = 0.0
	_cinematic_mug.visible = false
	# Zoom right onto the tempered glass focusing on KINGSTON FURY DDR4 3600MHz!
	player.update_cinematic_target(Vector3(-1.55, 0.54, -0.84), Vector3(-2.05, 0.42, -0.87), 7.5)
	player.add_trauma(1.0)
	_arc_flash = 1.0
	_glitch_level = 1.0

	pc_monster.trigger_ram_short_circuit()
	world.set_monitors_bsod()
	world.kill_beat_permanently()
	ram_pill.text = "ОЗУ: KINGSTON FURY DDR4 3600MHz [СГОРЕЛА НАХУЙ]"
	ram_pill.add_theme_color_override("font_color", Color(1.0, 0.12, 0.12))
	_show_subtitle("ДЕНЧИ НА БИТЕ", "НЕЕЕТ!! МОЯ ОПЕРАТИВНАЯ ПАМЯТЬ KINGSTON FURY DDR4 3600MHz НАХУЙ СГОРЕЛА!! И БИТ НЕ СОХРАНЁН!!", 4.4)


func _finish_meltdown_power_cut() -> void:
	stage = Stage.TRY_POWER_BTN
	pc_monster.cut_power_dead()
	world.kill_monitors_black()
	player.mode = "walking"
	player.global_position = Vector3(-1.25, 0.0, -0.75)
	player.yaw = PI * 0.45
	player.pitch = -0.35
	player.camera.position = Vector3.ZERO
	player.camera.rotation = Vector3.ZERO
	objective_label.text = "ЗАДАНИЕ: Нажать кнопку POWER на дымящемся ПК [E]"
	_show_subtitle("ДЕНЧИ", "Всё потухло... Вонь горелого текстолита... Может ещё включится?! Нажми [E] на корпус!", 4.8)


func _trigger_bios_death_sequence() -> void:
	stage = Stage.BIOS_DEATH
	_stage_timer = 0.0
	player.start_cinematic(Vector3(-1.58, 0.48, -0.82), Vector3(-2.05, 0.41, -0.87), 6.0)
	pc_monster.trigger_bios_dram_death()
	objective_label.text = "BIOS POST: ОШИБКА ОЗУ (DRAM_ERR)"
	_show_subtitle("ИГРОВОЙ МОНСТР [BIOS]", "ПИИИП... ПИИИП... ПИИИП... [KINGSTON FURY DDR4 3600MHz НЕ ОБНАРУЖЕНА]", 2.6)


func _trigger_final_jumpscare() -> void:
	stage = Stage.FINAL_JUMPSCARE
	_stage_timer = 0.0
	scary_uncle.pose_final_jumpscare(player.camera)
	_play_global("res://assets/audio/mega_jumpscare.wav", 4.0)
	player.add_trauma(1.0)
	_glitch_level = 1.0
	_show_subtitle("СТРАШНЫЙ ДЯДЯ", "Я ЖЕ ГОВОРИЛ ТЕБЕ, ДЕНЧИ — НЕ КАПАЙ НА ТРИ-ШЕСТЬСОТ МЕГАГЕРЦ!!", 2.1)


func _show_ending() -> void:
	stage = Stage.ENDING
	player.mode = "frozen"
	scary_uncle.hide_uncle()
	hud_root.visible = false
	ending_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
