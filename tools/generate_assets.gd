extends SceneTree

const SAMPLE_RATE := 44100

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 3600314
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/textures"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/audio"))

	_generate_all_textures()
	_generate_all_audio()

	print("ASSETS_GENERATED_OK")
	quit(0)


func _noise2(x: int, y: int, seed_val: int) -> float:
	var n: int = x * 374761393 + y * 668265263 + seed_val * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7fffffff) / 2147483647.0


func _save_img(img: Image, res_path: String) -> void:
	var err: Error = img.save_png(res_path)
	if err != OK:
		push_error("Failed to save PNG: " + res_path)


func _generate_all_textures() -> void:
	_make_icon()
	_make_wallpaper()
	_make_parquet()
	_make_kitchen_tiles()
	_make_plaster()
	_make_wood_door()
	_make_uncle_portrait(false, "res://assets/textures/uncle_portrait_normal.png")
	_make_uncle_portrait(true, "res://assets/textures/uncle_portrait_cursed.png")
	_make_pc_top_mesh()
	_make_kingston_heatspreader(false, "res://assets/textures/kingston_heatspreader.png")
	_make_kingston_heatspreader(true, "res://assets/textures/kingston_burned.png")
	_make_broth_golden()


func _make_icon() -> void:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var dx := float(x - 64) / 64.0
			var dy := float(y - 64) / 64.0
			var d := sqrt(dx * dx + dy * dy)
			var c := Color(0.05, 0.03, 0.04, 1.0)
			if d < 0.72:
				c = c.lerp(Color(0.35, 0.02, 0.03, 1.0), (0.72 - d) * 0.9)
			# Golden broth drop silhouette in center
			if absf(dx) < 0.24 * (0.5 + 0.5 * clampf(dy + 0.35, 0.0, 1.0)) and dy > -0.45 and dy < 0.35:
				c = Color(0.95, 0.72, 0.14, 1.0)
			# RAM bars beneath
			if y >= 92 and y <= 110 and x >= 22 and x <= 106:
				c = Color(0.12, 0.12, 0.14, 1.0)
				if y <= 96:
					c = Color(1.0, 0.18, 0.18, 1.0)
			img.set_pixel(x, y, c)
	_save_img(img, "res://icon.png")


func _make_wallpaper() -> void:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in range(256):
		var v_damp := clampf((float(y) - 170.0) / 86.0, 0.0, 1.0)
		for x in range(256):
			var stripe := 0.045 if (x % 32) < 16 else -0.025
			var n := (_noise2(x, y, 11) - 0.5) * 0.08
			var damp := _noise2(x / 8, y / 8, 29) * v_damp * 0.14
			var r := clampf(0.24 + stripe + n - damp, 0.04, 0.55)
			var g := clampf(0.27 + stripe * 0.9 + n - damp, 0.04, 0.55)
			var b := clampf(0.20 + stripe * 0.6 + n - damp, 0.03, 0.48)
			img.set_pixel(x, y, Color(r, g, b, 1.0))
	_save_img(img, "res://assets/textures/wallpaper_soviet.png")


func _make_parquet() -> void:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in range(256):
		for x in range(256):
			var plank_row := y / 32
			var offset := (plank_row % 2) * 64
			var px := (x + offset) % 128
			var py := y % 32
			var seam := 1.0
			if px < 2 or py < 2:
				seam = 0.42
			var grain := sin(float(x) * 0.18 + float(plank_row) * 2.1 + _noise2(x / 4, y, 7) * 1.4) * 0.035
			var grime := (_noise2(x, y, 41) - 0.5) * 0.05
			var base := (0.23 + grain + grime) * seam
			img.set_pixel(x, y, Color(base * 1.15, base * 0.78, base * 0.48, 1.0))
	_save_img(img, "res://assets/textures/parquet_wood.png")


func _make_kitchen_tiles() -> void:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in range(256):
		for x in range(256):
			var tx := x / 64
			var ty := y / 64
			var lx := x % 64
			var ly := y % 64
			var grout := (lx < 3 or ly < 3)
			var is_dark := ((tx + ty) % 2) == 0
			var n := (_noise2(x, y, 77) - 0.5) * 0.07
			var stain := _noise2(x / 10, y / 10, 91) * 0.08
			var val := (0.20 if is_dark else 0.44) + n - stain
			if grout:
				val = 0.11 + n * 0.5
			img.set_pixel(x, y, Color(val * 0.96, val * 0.98, val * 0.88, 1.0))
	_save_img(img, "res://assets/textures/kitchen_tiles.png")


func _make_plaster() -> void:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in range(256):
		for x in range(256):
			var coarse := _noise2(x / 12, y / 12, 103) * 0.12
			var fine := (_noise2(x, y, 107) - 0.5) * 0.07
			var v := clampf(0.38 - coarse + fine, 0.12, 0.58)
			img.set_pixel(x, y, Color(v, v * 0.97, v * 0.90, 1.0))
	_save_img(img, "res://assets/textures/plaster_stained.png")


func _make_wood_door() -> void:
	var img := Image.create(256, 512, false, Image.FORMAT_RGBA8)
	for y in range(512):
		for x in range(256):
			var frame := x < 24 or x > 232 or y < 24 or y > 488
			var inset_top := (x >= 44 and x <= 212 and y >= 48 and y <= 220)
			var inset_bot := (x >= 44 and x <= 212 and y >= 260 and y <= 460)
			var edge := (inset_top and (x < 49 or x > 207 or y < 53 or y > 215)) or (inset_bot and (x < 49 or x > 207 or y < 265 or y > 455))
			var grain := sin(float(y) * 0.07 + _noise2(x, y / 8, 55) * 2.5) * 0.03
			var scratches := 0.0
			if y > 280 and y < 345 and absf(float(x - 165) - float(y - 280) * 0.4) < 2.2:
				scratches = -0.11
			var base := 0.22 + grain + scratches
			if frame:
				base *= 0.85
			if edge:
				base *= 0.55
			base = clampf(base, 0.03, 0.45)
			img.set_pixel(x, y, Color(base * 1.15, base * 0.72, base * 0.42, 1.0))
	_save_img(img, "res://assets/textures/wood_door.png")


func _make_uncle_portrait(cursed: bool, path: String) -> void:
	var w := 256
	var h := 320
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var c := Color(0.16, 0.13, 0.11, 1.0)
			if cursed:
				c = Color(0.11, 0.02, 0.02, 1.0)
			# Ornate frame
			if x < 18 or x >= w - 18 or y < 18 or y >= h - 18:
				var gold := 0.34 + (_noise2(x, y, 211) - 0.5) * 0.1
				c = Color(gold * 0.9, gold * 0.72, gold * 0.28, 1.0)
				if cursed:
					c = c * Color(0.65, 0.35, 0.35, 1.0)
				img.set_pixel(x, y, c)
				continue

			var nx := (float(x) - 128.0) / 62.0
			var ny := (float(y) - 135.0) / 80.0
			# Suit shoulders
			if y > 210 and absf(nx) < 1.35:
				c = Color(0.08, 0.07, 0.07, 1.0)
			# Head oval
			var head_d := (nx * nx) / 0.82 + (ny * ny) / 0.96
			if head_d < 1.0:
				var skin := 0.58 - head_d * 0.16 + (_noise2(x, y, 223) - 0.5) * 0.05
				if cursed:
					c = Color(skin * 0.85, skin * 0.78, skin * 0.76, 1.0)
				else:
					c = Color(skin * 1.05, skin * 0.84, skin * 0.72, 1.0)
			# Mustache / hair
			if ny < -0.45 and head_d < 1.05:
				c = Color(0.14, 0.12, 0.11, 1.0)
			# Eyes
			var left_eye := Vector2((float(x) - 103.0) / 14.0, (float(y) - 124.0) / 12.0).length()
			var right_eye := Vector2((float(x) - 153.0) / 14.0, (float(y) - 124.0) / 12.0).length()
			var eye_r := 1.25 if cursed else 0.75
			if left_eye < eye_r or right_eye < eye_r:
				c = Color(0.02, 0.01, 0.01, 1.0)
				if cursed and (left_eye < 0.25 or right_eye < 0.25):
					c = Color(1.0, 0.12, 0.12, 1.0)
				elif not cursed and (left_eye < 0.24 or right_eye < 0.24):
					c = Color(0.75, 0.75, 0.8, 1.0)
			# Mouth
			if not cursed:
				if y >= 174 and y <= 180 and absf(float(x - 128)) < 22.0:
					c = Color(0.25, 0.12, 0.10, 1.0)
			else:
				var mx := (float(x) - 128.0) / 42.0
				var my := (float(y) - 178.0 - mx * mx * 16.0) / 14.0
				if absf(mx) < 0.95 and absf(my) < 0.85:
					c = Color(0.03, 0.0, 0.0, 1.0)
					if absf(my) > 0.35 and (x % 9) < 5:
						c = Color(0.82, 0.78, 0.64, 1.0)
			img.set_pixel(x, y, c)
	_save_img(img, path)


func _make_pc_top_mesh() -> void:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in range(256):
		for x in range(256):
			var gx := x % 16
			var gy := y % 16
			var border := x < 14 or x > 241 or y < 14 or y > 241
			var dx := float(gx) - 8.0
			var dy := float(gy) - 8.0
			var hole := (dx * dx + dy * dy) < 25.0
			if border or not hole:
				var metal := 0.08 + (_noise2(x, y, 307) - 0.5) * 0.03
				img.set_pixel(x, y, Color(metal, metal, metal + 0.01, 1.0))
			else:
				img.set_pixel(x, y, Color(0.03, 0.03, 0.04, 0.06))
	_save_img(img, "res://assets/textures/pc_top_mesh.png")


func _make_kingston_heatspreader(burned: bool, path: String) -> void:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var c := Color(0.09, 0.09, 0.11, 1.0)
			# Angular FURY Beast grooves
			if y < 14:
				c = Color(0.85, 0.85, 0.90, 1.0) # RGB diffuser edge indicator
			elif y > 114:
				# Gold DIMM contact fingers
				c = Color(0.82, 0.65, 0.18, 1.0) if (x % 6) < 4 else Color(0.06, 0.18, 0.09, 1.0)
			else:
				var diag := ((x + y * 2) % 48) < 4
				var ridge := (y > 42 and y < 52) or (y > 82 and y < 88)
				var brushed := (_noise2(x / 6, y, 401) - 0.5) * 0.06
				var v := 0.13 + brushed
				if diag:
					v -= 0.05
				if ridge:
					v += 0.08
				c = Color(v, v, v * 1.06, 1.0)
				# Red accent stripe
				if y >= 22 and y <= 26 and x > 18 and x < 238:
					c = Color(0.75, 0.08, 0.10, 1.0)

			if burned:
				var soot := _noise2(x / 3, y / 3, 509)
				var char_v := 0.03 + soot * 0.07
				c = Color(char_v, char_v * 0.85, char_v * 0.75, 1.0)
				if y > 40 and y < 95 and soot > 0.72:
					c = Color(0.28, 0.08, 0.02, 1.0) # ember scorch
			img.set_pixel(x, y, c)
	_save_img(img, path)


func _make_broth_golden() -> void:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var n := _noise2(x / 4, y / 4, 601)
			var c := Color(0.88, 0.64, 0.11, 0.94)
			# Glistening fat droplets on broth surface
			var ring := sin(float(x) * 0.25) * cos(float(y) * 0.25)
			if ring > 0.62:
				c = Color(0.98, 0.86, 0.34, 0.98)
			elif n > 0.92:
				c = Color(0.18, 0.42, 0.14, 0.95) # dill herb speck
			img.set_pixel(x, y, c)
	_save_img(img, "res://assets/textures/broth_golden.png")


func _save_wav(samples: PackedFloat32Array, path: String) -> void:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampf(samples[i], -1.0, 1.0)
		var pcm := int(round(v * 32767.0))
		if pcm < 0:
			pcm += 65536
		bytes[i * 2] = pcm & 0xFF
		bytes[i * 2 + 1] = (pcm >> 8) & 0xFF

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	var err := stream.save_to_wav(path)
	if err != OK:
		push_error("Failed to save WAV: " + path)


func _alloc(seconds: float) -> PackedFloat32Array:
	var arr := PackedFloat32Array()
	arr.resize(int(seconds * float(SAMPLE_RATE)))
	return arr


func _generate_all_audio() -> void:
	_make_phonk_beat_loop()
	_make_horror_drone_loop()
	_make_pc_fan_loop()
	_make_fridge_hum_loop()
	_make_clock_tick_loop()
	_make_broth_boil_loop()

	_make_footstep(false, "res://assets/audio/footstep_wood.wav")
	_make_footstep(true, "res://assets/audio/footstep_tile.wav")
	_make_chair_stand()
	_make_flashlight_click()
	_make_bulb_pop()
	_make_uncle_whisper()
	_make_door_slam()
	_make_fridge_open()
	_make_stove_ignite()
	_make_pour_broth()
	_make_heartbeat()
	_make_jumpscare_sting(false, "res://assets/audio/jumpscare_sting.wav")
	_make_jumpscare_sting(true, "res://assets/audio/mega_jumpscare.wav")
	_make_slowmo_drip()
	_make_ram_short_circuit()
	_make_bios_3_beeps()


func _make_phonk_beat_loop() -> void:
	# 4 bars @ 130 BPM = 16 quarter notes = 7.384615 sec
	var step_sec := 60.0 / 130.0 / 4.0 # 16th note
	var total_steps := 64
	var dur := step_sec * float(total_steps)
	var buf := _alloc(dur)

	var kick_steps := [0, 3, 6, 10, 16, 19, 22, 26, 28, 32, 35, 38, 42, 48, 51, 54, 58, 60]
	var snare_steps := [4, 12, 20, 28, 36, 44, 52, 60]
	# Drift phonk minor cowbell melody (F# minor / F minor)
	var bell_notes := {
		0: 523.25, 2: 622.25, 4: 587.33, 6: 523.25,
		8: 466.16, 10: 523.25, 12: 622.25, 14: 698.46,
		16: 523.25, 18: 622.25, 20: 587.33, 22: 523.25,
		24: 466.16, 26: 415.30, 28: 466.16, 30: 523.25,
		32: 523.25, 34: 622.25, 36: 783.99, 38: 698.46,
		40: 622.25, 42: 587.33, 44: 523.25, 46: 466.16,
		48: 523.25, 50: 587.33, 52: 622.25, 54: 523.25,
		56: 466.16, 58: 415.30, 60: 392.00, 62: 466.16,
	}

	for s in range(total_steps):
		var start_idx := int(float(s) * step_sec * float(SAMPLE_RATE))

		# 808 Kick + sub bass
		if s in kick_steps:
			var k_len := int(0.32 * SAMPLE_RATE)
			var phase := 0.0
			for i in range(k_len):
				var idx := start_idx + i
				if idx >= buf.size():
					break
				var t := float(i) / float(SAMPLE_RATE)
				var freq := 48.0 + 98.0 * exp(-t * 36.0)
				phase += TAU * freq / float(SAMPLE_RATE)
				var env := exp(-t * 7.5)
				var sat := tanh(sin(phase) * 2.4) * 0.55 * env
				buf[idx] += sat

		# Snare
		if s in snare_steps:
			var sn_len := int(0.18 * SAMPLE_RATE)
			for i in range(sn_len):
				var idx := start_idx + i
				if idx >= buf.size():
					break
				var t := float(i) / float(SAMPLE_RATE)
				var tone := sin(TAU * 195.0 * t) * exp(-t * 28.0) * 0.25
				var n := (_rng.randf() * 2.0 - 1.0) * exp(-t * 18.0) * 0.32
				buf[idx] += tone + n

		# Hi-hats (every 16th, accented on 8ths)
		var hh_len := int(0.045 * SAMPLE_RATE)
		var hh_amp := 0.14 if (s % 2 == 0) else 0.07
		var prev_n := 0.0
		for i in range(hh_len):
			var idx := start_idx + i
			if idx >= buf.size():
				break
			var t := float(i) / float(SAMPLE_RATE)
			var raw := _rng.randf() * 2.0 - 1.0
			var hp := raw - prev_n # simple highpass
			prev_n = raw
			buf[idx] += hp * exp(-t * 85.0) * hh_amp

		# Drift Phonk Cowbell
		if bell_notes.has(s):
			var f: float = bell_notes[s]
			var b_len := int(0.22 * SAMPLE_RATE)
			for i in range(b_len):
				var idx := start_idx + i
				if idx >= buf.size():
					break
				var t := float(i) / float(SAMPLE_RATE)
				var env := exp(-t * 14.0)
				var sq1 := 1.0 if sin(TAU * f * t) >= 0.0 else -1.0
				var sq2 := 1.0 if sin(TAU * f * 1.48 * t) >= 0.0 else -1.0
				buf[idx] += tanh((sq1 * 0.65 + sq2 * 0.45) * 1.3) * 0.19 * env

	for i in range(buf.size()):
		buf[i] = clampf(buf[i], -0.92, 0.92)
	_save_wav(buf, "res://assets/audio/phonk_beat_loop.wav")


func _make_horror_drone_loop() -> void:
	var dur := 6.0
	var buf := _alloc(dur)
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var d1 := sin(TAU * 42.0 * t) * 0.25
		var d2 := sin(TAU * 43.33 * t) * 0.22
		var d3 := sin(TAU * 63.0 * t) * 0.12
		var breath := (sin(TAU * 0.333 * t) * 0.5 + 0.5)
		var rumble := (_rng.randf() * 2.0 - 1.0) * 0.03 * breath
		buf[i] = clampf((d1 + d2 + d3) * (0.65 + 0.35 * breath) + rumble, -0.8, 0.8)
	_save_wav(buf, "res://assets/audio/horror_drone_loop.wav")


func _make_pc_fan_loop() -> void:
	var dur := 3.0
	var buf := _alloc(dur)
	var lp := 0.0
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var n := _rng.randf() * 2.0 - 1.0
		lp = lp * 0.88 + n * 0.12
		var whirr := sin(TAU * 136.0 * t) * 0.06 + sin(TAU * 272.0 * t) * 0.03
		buf[i] = clampf(lp * 0.38 + whirr, -0.85, 0.85)
	_save_wav(buf, "res://assets/audio/pc_fan_loop.wav")


func _make_fridge_hum_loop() -> void:
	var dur := 2.0
	var buf := _alloc(dur)
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var buzz := sin(TAU * 50.0 * t) * 0.24 + sin(TAU * 100.0 * t) * 0.14 + sin(TAU * 150.0 * t) * 0.07
		var rattle := sin(TAU * 19.0 * t) * 0.05
		buf[i] = clampf(buzz + rattle, -0.8, 0.8)
	_save_wav(buf, "res://assets/audio/fridge_hum_loop.wav")


func _make_clock_tick_loop() -> void:
	var dur := 2.0
	var buf := _alloc(dur)
	for beat: int in [0, 1]:
		var start: int = beat * SAMPLE_RATE
		var freq := 1350.0 if beat == 0 else 1020.0
		for i in range(int(0.05 * SAMPLE_RATE)):
			var t := float(i) / float(SAMPLE_RATE)
			buf[start + i] = sin(TAU * freq * t) * exp(-t * 95.0) * 0.45
	_save_wav(buf, "res://assets/audio/clock_tick_loop.wav")


func _make_broth_boil_loop() -> void:
	var dur := 3.0
	var buf := _alloc(dur)
	var lp := 0.0
	for i in range(buf.size()):
		var n := _rng.randf() * 2.0 - 1.0
		lp = lp * 0.72 + n * 0.28
		buf[i] = lp * 0.18
	for _b in range(42):
		var start := _rng.randi_range(0, buf.size() - 2200)
		var bf := _rng.randf_range(260.0, 740.0)
		for i in range(1800):
			var t := float(i) / float(SAMPLE_RATE)
			var f := bf + t * 1800.0
			buf[start + i] += sin(TAU * f * t) * exp(-t * 36.0) * 0.24
	for i in range(buf.size()):
		buf[i] = clampf(buf[i], -0.9, 0.9)
	_save_wav(buf, "res://assets/audio/broth_boil_loop.wav")


func _make_footstep(is_tile: bool, path: String) -> void:
	var dur := 0.16
	var buf := _alloc(dur)
	var f0 := 230.0 if is_tile else 105.0
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var thud := sin(TAU * f0 * exp(-t * 14.0) * t) * exp(-t * 28.0) * 0.55
		var scuff := (_rng.randf() * 2.0 - 1.0) * exp(-t * 45.0) * (0.38 if is_tile else 0.25)
		buf[i] = clampf(thud + scuff, -0.9, 0.9)
	_save_wav(buf, path)


func _make_chair_stand() -> void:
	var dur := 0.48
	var buf := _alloc(dur)
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var squeak := sin(TAU * (310.0 + sin(t * 26.0) * 55.0) * t) * exp(-t * 5.0) * 0.28
		var thump := sin(TAU * 75.0 * t) * exp(-t * 15.0) * 0.35
		buf[i] = clampf(squeak + thump, -0.9, 0.9)
	_save_wav(buf, "res://assets/audio/chair_stand.wav")


func _make_flashlight_click() -> void:
	var dur := 0.08
	var buf := _alloc(dur)
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var c1 := sin(TAU * 2400.0 * t) * exp(-t * 140.0) * 0.55
		var c2 := (_rng.randf() * 2.0 - 1.0) * exp(-t * 110.0) * 0.40
		buf[i] = clampf(c1 + c2, -0.95, 0.95)
	_save_wav(buf, "res://assets/audio/flashlight_click.wav")


func _make_bulb_pop() -> void:
	var dur := 0.42
	var buf := _alloc(dur)
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var pop := (_rng.randf() * 2.0 - 1.0) * exp(-t * 28.0) * 0.72
		var buzz := sin(TAU * 115.0 * t) * exp(-t * 8.0) * 0.35
		var tink := sin(TAU * 3400.0 * t) * exp(-t * 32.0) * 0.18
		buf[i] = clampf(pop + buzz + tink, -0.95, 0.95)
	_save_wav(buf, "res://assets/audio/bulb_pop.wav")


func _make_uncle_whisper() -> void:
	var dur := 1.45
	var buf := _alloc(dur)
	var prev := 0.0
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var env := sin(PI * clampf(t / dur, 0.0, 1.0)) * (0.55 + 0.45 * sin(t * 18.0))
		var n := _rng.randf() * 2.0 - 1.0
		var bp := (n - prev) * 0.65
		prev = n
		var formant := sin(TAU * 138.0 * t) * 0.08 + sin(TAU * 290.0 * t) * 0.05
		buf[i] = clampf((bp * 0.42 + formant) * env, -0.9, 0.9)
	_save_wav(buf, "res://assets/audio/uncle_whisper.wav")


func _make_door_slam() -> void:
	var dur := 0.55
	var buf := _alloc(dur)
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var boom := sin(TAU * (85.0 * exp(-t * 9.0) + 32.0) * t) * exp(-t * 8.5) * 0.85
		var crack := (_rng.randf() * 2.0 - 1.0) * exp(-t * 32.0) * 0.6
		buf[i] = clampf(tanh((boom + crack) * 1.4), -0.95, 0.95)
	_save_wav(buf, "res://assets/audio/door_slam.wav")


func _make_fridge_open() -> void:
	var dur := 0.35
	var buf := _alloc(dur)
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var seal := (_rng.randf() * 2.0 - 1.0) * exp(-t * 16.0) * 0.45
		var suction := sin(TAU * (180.0 - t * 140.0) * t) * exp(-t * 10.0) * 0.3
		buf[i] = clampf(seal + suction, -0.9, 0.9)
	_save_wav(buf, "res://assets/audio/fridge_open.wav")


func _make_stove_ignite() -> void:
	var dur := 0.72
	var buf := _alloc(dur)
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var click := ((sin(TAU * 1900.0 * t) * 0.5) if (int(t * 25.0) % 2 == 0 and t < 0.28) else 0.0) * exp(-t * 6.0)
		var whoosh := 0.0
		if t > 0.24:
			var wt := t - 0.24
			whoosh = (_rng.randf() * 2.0 - 1.0) * sin(PI * clampf(wt / 0.45, 0.0, 1.0)) * 0.55
		buf[i] = clampf(click + whoosh, -0.95, 0.95)
	_save_wav(buf, "res://assets/audio/stove_ignite.wav")


func _make_pour_broth() -> void:
	var dur := 1.25
	var buf := _alloc(dur)
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var env := sin(PI * clampf(t / dur, 0.0, 1.0))
		var pitch := 320.0 + t * 520.0 + sin(t * 38.0) * 70.0
		var liquid := sin(TAU * pitch * t) * 0.18 + (_rng.randf() * 2.0 - 1.0) * 0.22
		buf[i] = clampf(liquid * env, -0.9, 0.9)
	_save_wav(buf, "res://assets/audio/pour_broth.wav")


func _make_heartbeat() -> void:
	var dur := 0.65
	var buf := _alloc(dur)
	for hit: float in [0.0, 0.22]:
		var s: int = int(hit * float(SAMPLE_RATE))
		for i in range(int(0.18 * SAMPLE_RATE)):
			var t := float(i) / float(SAMPLE_RATE)
			var amp := 0.72 if hit == 0.0 else 0.50
			buf[s + i] += sin(TAU * (52.0 - t * 35.0) * t) * exp(-t * 19.0) * amp
	_save_wav(buf, "res://assets/audio/heartbeat.wav")


func _make_jumpscare_sting(mega: bool, path: String) -> void:
	var dur := 1.9 if mega else 1.25
	var buf := _alloc(dur)
	var freqs: Array = [112.0, 158.0, 311.0, 622.0, 890.0] if mega else [135.0, 290.0, 565.0]
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * (1.8 if mega else 2.5))
		var v := 0.0
		for f_val in freqs:
			var f: float = float(f_val)
			v += (1.0 if sin(TAU * f * t) >= 0.0 else -1.0) * 0.22
		v += (_rng.randf() * 2.0 - 1.0) * 0.35
		buf[i] = clampf(tanh(v * 1.5) * env, -0.96, 0.96)
	_save_wav(buf, path)


func _make_slowmo_drip() -> void:
	var dur := 0.95
	var buf := _alloc(dur)
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var f := 580.0 + t * 2100.0
		var main_plip := sin(TAU * f * t) * exp(-t * 14.0) * 0.68
		var echo := 0.0
		if t > 0.22:
			var te := t - 0.22
			echo = sin(TAU * (620.0 + te * 1700.0) * te) * exp(-te * 11.0) * 0.34
		buf[i] = clampf(main_plip + echo, -0.95, 0.95)
	_save_wav(buf, "res://assets/audio/slowmo_drip.wav")


func _make_ram_short_circuit() -> void:
	var dur := 3.2
	var buf := _alloc(dur)
	for i in range(buf.size()):
		var t := float(i) / float(SAMPLE_RATE)
		var v := 0.0
		# Violent electrical arc pop (0 - 0.8s)
		if t < 0.85:
			var pop_env := exp(-t * 5.2)
			var arc := (1.0 if sin(TAU * 120.0 * t) >= 0.0 else -1.0) * 0.45
			var crackle := (_rng.randf() * 2.0 - 1.0) * (0.95 if _rng.randf() > 0.35 else 0.3)
			v += tanh((arc + crackle) * 1.8) * pop_env
		# Sizzling broth on hot VRMs & Kingston FURY DDR4 3600MHz (0 - 2.9s)
		v += (_rng.randf() * 2.0 - 1.0) * exp(-t * 0.85) * 0.28
		# Frozen DAW audio buffer screech (0.15s - 2.35s)
		if t > 0.15 and t < 2.35:
			var f1 := 110.0
			var f2 := 223.0
			var saw := fmod(t * f1, 1.0) * 2.0 - 1.0
			var saw2 := fmod(t * f2, 1.0) * 2.0 - 1.0
			var buzz_env := 1.0 if t < 2.25 else clampf((2.35 - t) / 0.1, 0.0, 1.0)
			v += (saw * 0.32 + saw2 * 0.22) * buzz_env
		buf[i] = clampf(v, -0.96, 0.96)
	_save_wav(buf, "res://assets/audio/ram_short_circuit.wav")


func _make_bios_3_beeps() -> void:
	# 3 chilling 880Hz motherboard piezo DRAM_ERR beeps: 0.45s ON, 0.35s OFF
	var dur := 2.6
	var buf := _alloc(dur)
	for b in range(3):
		var t0 := float(b) * 0.82
		var s0 := int(t0 * SAMPLE_RATE)
		var length := int(0.45 * SAMPLE_RATE)
		for i in range(length):
			var idx := s0 + i
			if idx >= buf.size():
				break
			var t := float(i) / float(SAMPLE_RATE)
			var sq := 1.0 if sin(TAU * 880.0 * t) >= 0.0 else -1.0
			var env := clampf(t / 0.008, 0.0, 1.0) * clampf((0.45 - t) / 0.015, 0.0, 1.0)
			buf[idx] = sq * 0.42 * env
	_save_wav(buf, "res://assets/audio/bios_3_beeps.wav")
