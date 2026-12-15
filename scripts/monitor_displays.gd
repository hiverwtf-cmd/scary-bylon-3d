class_name MonitorDisplays
extends Node

var daw_viewport: SubViewport
var chat_viewport: SubViewport

var _daw_canvas: _DAWCanvas
var _chat_canvas: _ChatCanvas
var _mobile_mode: bool = false


func _init(mobile_mode: bool = false) -> void:
	name = "MonitorDisplays"
	_mobile_mode = mobile_mode

	var daw_sz := Vector2i(320, 200) if _mobile_mode else Vector2i(512, 320)
	daw_viewport = SubViewport.new()
	daw_viewport.size = daw_sz
	daw_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	daw_viewport.transparent_bg = false
	add_child(daw_viewport)

	_daw_canvas = _DAWCanvas.new(_mobile_mode)
	_daw_canvas.custom_minimum_size = Vector2(daw_sz)
	_daw_canvas.size = Vector2(daw_sz)
	daw_viewport.add_child(_daw_canvas)

	var chat_sz := Vector2i(256, 186) if _mobile_mode else Vector2i(384, 280)
	chat_viewport = SubViewport.new()
	chat_viewport.size = chat_sz
	chat_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	chat_viewport.transparent_bg = false
	add_child(chat_viewport)

	_chat_canvas = _ChatCanvas.new(_mobile_mode)
	_chat_canvas.custom_minimum_size = Vector2(chat_sz)
	_chat_canvas.size = Vector2(chat_sz)
	chat_viewport.add_child(_chat_canvas)


func set_daw_mode(mode: String) -> void:
	_daw_canvas.mode = mode


func set_chat_mode(mode: String) -> void:
	_chat_canvas.mode = mode


func get_daw_texture() -> ViewportTexture:
	return daw_viewport.get_texture()


func get_chat_texture() -> ViewportTexture:
	return chat_viewport.get_texture()


class _DAWCanvas extends Control:
	var mode: String = "normal" # normal | anomaly | bsod | off
	var _t: float = 0.0
	var _redraw_accum: float = 0.0
	var _mobile: bool = false
	var _font: Font = ThemeDB.fallback_font

	func _init(mobile: bool = false) -> void:
		_mobile = mobile

	func _process(delta: float) -> void:
		_t += delta
		if _mobile:
			_redraw_accum += delta
			if _redraw_accum < 0.125:
				return
			_redraw_accum = 0.0
		queue_redraw()

	func _draw() -> void:
		if _mobile:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(320.0 / 512.0, 200.0 / 320.0))
		if mode == "off":
			draw_rect(Rect2(0, 0, 512, 320), Color(0.015, 0.015, 0.02))
			return

		if mode == "bsod":
			var glitch_bg := Color(0.03, 0.08, 0.44) if fmod(_t * 14.0, 2.0) < 1.35 else Color(0.32, 0.02, 0.03)
			draw_rect(Rect2(0, 0, 512, 320), glitch_bg)
			draw_string(_font, Vector2(24, 58), ":(", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color.WHITE)
			draw_string(_font, Vector2(24, 96), "ИГРОВОЙ МОНСТР УНИЧТОЖЕН!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.85, 0.85))
			draw_string(_font, Vector2(24, 126), "STOP: BROTH_DRIP_ON_KINGSTON_FURY_3600MHZ", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.35, 0.35))
			draw_string(_font, Vector2(24, 156), "КАПЛЯ КУРИНОГО БУЛЬОНА ЗАМКНУЛА", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
			draw_string(_font, Vector2(24, 178), "КОНТАКТЫ KINGSTON FURY DDR4 3600MHz", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
			draw_string(_font, Vector2(24, 214), "DIMM_A2: СГОРЕЛА (SHORT_CIRCUIT)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.5, 0.2))
			draw_string(_font, Vector2(24, 234), "DIMM_B2: ОПЛАВЛЕНА (0x00003600)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.5, 0.2))
			draw_string(_font, Vector2(24, 278), "ФАЙЛ phonk_3600mhz_UNSAVED.flp ПОТЕРЯН НАВСЕГДА.", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.9, 0.4))
			return

		# Normal or Anomaly DAW Studio UI
		draw_rect(Rect2(0, 0, 512, 320), Color(0.08, 0.09, 0.11))
		draw_rect(Rect2(0, 0, 512, 34), Color(0.14, 0.15, 0.19))
		draw_string(_font, Vector2(12, 22), "DENCHI BEAT STUDIO 24  |  phonk_3600mhz_UNSAVED.flp *  |  130 BPM", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.88, 0.92, 1.0))

		# Channel Rack / Sequencer Grid
		var tracks: Array[String] = ["808 SUB", "COWBELL", "TRAP HAT", "SNARE"]
		var colors: Array[Color] = [Color(0.95, 0.32, 0.28), Color(0.66, 0.34, 0.95), Color(0.22, 0.85, 0.72), Color(0.95, 0.75, 0.24)]
		for r in range(4):
			var y0 := 48.0 + float(r) * 34.0
			draw_rect(Rect2(10, y0, 82, 26), Color(0.16, 0.17, 0.22))
			draw_string(_font, Vector2(16, y0 + 18), tracks[r], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.85, 0.9))
			for c in range(16):
				var x0 := 100.0 + float(c) * 24.5
				var active := ((r == 0 and (c % 3 == 0 or c == 10)) or (r == 1 and c % 2 == 0) or (r == 2) or (r == 3 and (c == 4 or c == 12)))
				var col: Color = colors[r] if active else Color(0.14, 0.15, 0.18)
				if mode == "anomaly" and (r + c + int(_t * 15.0)) % 3 == 0:
					col = Color(0.9, 0.12, 0.12)
				draw_rect(Rect2(x0, y0 + 2, 20, 22), col)

		# Moving playhead
		var beat_pos := fmod(_t * (130.0 / 60.0) * 4.0, 16.0)
		var px := 100.0 + beat_pos * 24.5
		draw_line(Vector2(px, 44), Vector2(px, 184), Color(1.0, 0.95, 0.35), 2.0)

		# Live EQ Spectrum
		draw_rect(Rect2(10, 194, 240, 114), Color(0.05, 0.06, 0.08))
		for i in range(20):
			var h := 14.0 + absf(sin(_t * 9.0 + float(i) * 0.7)) * 78.0
			var bx := 18.0 + float(i) * 11.2
			var bar_col := Color(0.2, 0.9, 0.55) if mode == "normal" else Color(1.0, 0.18, 0.18)
			draw_rect(Rect2(bx, 300.0 - h, 8, h), bar_col)

		# Kingston FURY DDR4 3600MHz Telemetry Panel
		draw_rect(Rect2(262, 194, 240, 114), Color(0.06, 0.06, 0.08))
		draw_rect(Rect2(262, 194, 240, 22), Color(0.55, 0.08, 0.10) if mode == "anomaly" else Color(0.18, 0.19, 0.24))
		draw_string(_font, Vector2(270, 210), "ИГРОВОЙ МОНСТР — ОЗУ МОНИТОР", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
		draw_string(_font, Vector2(270, 234), "KINGSTON FURY DDR4 3600MHz", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.32, 0.32))
		draw_string(_font, Vector2(270, 254), "СЛОТЫ: DIMM A2 + B2 (2x8GB XMP)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.8, 0.85, 0.9))
		if mode == "normal":
			draw_string(_font, Vector2(270, 276), "НАПРЯЖЕНИЕ: 1.35V | ТЕМП: 41°C [ОК]", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.32, 0.95, 0.45))
			draw_string(_font, Vector2(270, 296), "СТАТУС: БИТ КАЧАЕТ...", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.7, 0.85, 1.0))
		else:
			var flash_c := Color(1.0, 0.15, 0.15) if fmod(_t * 10.0, 2.0) < 1.0 else Color(1.0, 0.9, 0.2)
			draw_string(_font, Vector2(270, 276), "⚠ СКАЧОК ТОКА: 1.98V | 89°C!", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, flash_c)
			draw_string(_font, Vector2(270, 296), "⚠ СОХРАНИ БИТ! НЕ ПОДНОСИ ВОДУ!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, flash_c)


class _ChatCanvas extends Control:
	var mode: String = "normal" # normal | haunted | off
	var _t: float = 0.0
	var _redraw_accum: float = 0.0
	var _mobile: bool = false
	var _font: Font = ThemeDB.fallback_font

	func _init(mobile: bool = false) -> void:
		_mobile = mobile

	func _process(delta: float) -> void:
		_t += delta
		if _mobile:
			_redraw_accum += delta
			if _redraw_accum < 0.125:
				return
			_redraw_accum = 0.0
		queue_redraw()

	func _draw() -> void:
		if _mobile:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(256.0 / 384.0, 186.0 / 280.0))
		if mode == "off":
			draw_rect(Rect2(0, 0, 384, 280), Color(0.015, 0.015, 0.02))
			return

		var is_haunted := (mode == "haunted")
		draw_rect(Rect2(0, 0, 384, 280), Color(0.08, 0.02, 0.02) if is_haunted else Color(0.07, 0.10, 0.14))
		draw_rect(Rect2(0, 0, 384, 34), Color(0.35, 0.04, 0.04) if is_haunted else Color(0.11, 0.16, 0.22))
		draw_string(_font, Vector2(12, 22), "ЧАТ: минникс друз (03:14)" if not is_haunted else "ОШИБКА СОЕДИНЕНИЯ — ОН РЯДОМ", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

		if not is_haunted:
			_msg(16, 48, "минникс друз:", "СДЕЛАЙ ИГРУ ПРО БУЛЬОН", Color(0.45, 0.72, 1.0))
			_msg(16, 94, "минникс друз:", "ИСТОРИЮ КАК ОН КАПНУЛ", Color(0.45, 0.72, 1.0))
			_msg(16, 140, "минникс друз:", "3Д ПСИХОЛОГИЧЕСКИЙ ХОРРОР", Color(0.45, 0.72, 1.0))
			_msg(16, 192, "хивервтф (Денчи):", "ща брат на бите сижу...", Color(0.4, 0.95, 0.55))
			_msg(16, 232, "хивервтф (Денчи):", "ток на кухню бульон погреть", Color(0.4, 0.95, 0.55))
		else:
			var flicker := 0.8 + 0.2 * sin(_t * 24.0)
			var red := Color(1.0 * flicker, 0.12, 0.12)
			_msg(16, 52, "НЕИЗВЕСТНЫЙ:", "НЕ НЕСИ КРУЖКУ К МОНСТРУ", red)
			_msg(16, 102, "НЕИЗВЕСТНЫЙ:", "СМОТРИ НА KINGSTON FURY 3600MHz", red)
			_msg(16, 152, "НЕИЗВЕСТНЫЙ:", "ОН КАПНЕТ ПРЯМО В СЕТКУ", red)
			_msg(16, 202, "ДЯДЯ:", "Я УЖЕ В КОРИДОРЕ, ДЕНЧИ...", Color(1.0, 0.85, 0.85))

	func _msg(x: float, y: float, sender: String, text: String, col: Color) -> void:
		draw_rect(Rect2(x - 6, y - 4, 360, 38), Color(0.12, 0.15, 0.20, 0.85))
		draw_string(_font, Vector2(x, y + 12), sender, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
		draw_string(_font, Vector2(x, y + 29), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.95, 0.95))
