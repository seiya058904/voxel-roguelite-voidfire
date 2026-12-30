extends SceneTree
## Godot --headless --path game --script <absolute path to this script>
## After importing, append -- --verify to check PCM and exercise the game mixer.

const Mixer := preload("res://audio/mixer.gd")
const RATE := 44100
const LENGTH_MS := {
	"hover":54, "purchase":242, "lock":128, "unlock":161, "undo":181,
	"merge":354, "refresh":192, "equip":408, "drop":232
}
var samples := PackedFloat64Array()
var contact := PackedByteArray()
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var verify := "--verify" in OS.get_cmdline_user_args()
	contact = AudioStreamWAV.load_from_file("res://audio/click.wav").data
	for key in LENGTH_MS:
		var path := "res://audio/ui_%s.wav" % key
		var sound := _render(key)
		if verify:
			var saved := FileAccess.get_file_as_bytes(path)
			if saved.slice(-sound.data.size()) != sound.data:
				push_error("PCM differs from " + path)
				quit(1)
				return
		elif sound.save_to_wav(path) != OK:
			push_error("Cannot write " + path)
			quit(1)
			return
		print("Verified " if verify else "Synthesized ", path, " ", LENGTH_MS[key], " ms")
	if verify and not (await _exercise()):
		push_error("UI mixer playback, mute or cooldown failed")
		quit(1)
		return
	quit()


func _exercise() -> bool:
	var mixer := Mixer.new()
	root.add_child(mixer)
	mixer.track(true)
	for key in LENGTH_MS:
		var voice: AudioStreamPlayer = mixer.voices[mixer.next]
		mixer.cue(key)
		if not voice.playing or voice.stream.resource_path != "res://audio/ui_%s.wav" % key:
			return false
		var cursor := mixer.next
		mixer.cue(key)
		if mixer.next != cursor:
			return false
	mixer.mute(true)
	mixer.previous.clear()
	var stopped := mixer.next
	mixer.cue("equip")
	for voice in mixer.voices:
		if voice.playing:
			return false
	if mixer.next != stopped:
		return false
	mixer.track(false)
	mixer.mute(false)
	mixer.cue("hover")
	if not mixer.voices[stopped].playing:
		return false
	# The retrigger gate uses mix time so movie playback matches combat speed.
	var start_time := mixer.mix_time
	while mixer.mix_time-start_time < 135:
		await process_frame
	mixer.cue("hover")
	if mixer.next != stopped + 2:
		return false
	mixer.shutdown()
	mixer.mute(false)
	mixer.track(true)
	mixer.cue("purchase")
	if mixer.music.playing or mixer.next != stopped + 2:
		return false
	# Let the Dummy driver process the final buffer, like the last frames of a movie.
	var deadline := Time.get_ticks_msec() + 125
	while Time.get_ticks_msec() < deadline:
		await process_frame
	print("Passed mixer cue, cooldown, mute, track and shutdown checks.")
	return true


func _render(key: String) -> AudioStreamWAV:
	rng.seed = key.hash()
	samples.resize(roundi(LENGTH_MS[key] * RATE / 1000.0))
	samples.fill(0.0)
	# A plucked B-minor pentatonic motif. Contact times are in milliseconds.
	match key:
		"hover":
			_tap(0, 845, 0.27)
			_string(3, 83, 0.14, 8)
		"purchase":
			_tap(0, 494, 0.46)
			_string(1, 71, 0.43, 29)
			_string(36, 78, 0.33, 33)
			_string(72, 83, 0.42, 39)
		"lock":
			_tap(0, 944, 0.34)
			_brush(10, 33, 0.13)
			_tap(39, 234, 0.92)
			_tap(46, 607, 0.29)
		"unlock":
			_tap(0, 267, 0.59)
			_tap(29, 857, 0.45)
			_string(32, 78, 0.3, 23)
			_string(49, 83, 0.21, 22)
		"undo":
			_brush(0, 82, 0.31)
			_string(7, 78, 0.19, 25)
			_string(46, 74, 0.23, 22)
			_tap(74, 392, 0.46)
		"merge":
			_tap(0, 353, 0.69)
			_tap(33, 466, 0.57)
			_tap(62, 161, 0.87)
			_string(61, 59, 0.68, 54)
			_string(68, 71, 0.49, 53)
			_string(75, 78, 0.47, 51)
			_string(87, 86, 0.33, 46)
		"refresh":
			_brush(0, 132, 0.24)
			for i in 3:
				_tap(29 + i * 37, 452 + 147 * i, 0.41)
				_brush(18 + i * 37, 38, 0.21)
		"equip":
			_tap(0, 338, 0.58)
			_string(1, 71, 0.59, 46)
			_string(38, 74, 0.4, 39)
			_string(77, 76, 0.48, 38)
			_string(116, 64, 0.48, 58)
			_string(120, 71, 0.39, 55)
			_string(129, 83, 0.52, 62)
		"drop":
			_string(0, 83, 0.36, 28)
			_string(43, 78, 0.42, 26)
			_string(83, 71, 0.41, 33)
			_tap(95, 287, 0.54)
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	var peak := 0.0
	for sample in samples:
		peak = maxf(peak, absf(sample))
	for i in samples.size():
		var fade := smoothstep(0.0, 330.0, samples.size() - 1 - i)
		bytes.encode_s16(i * 2, roundi(15500.0 * samples[i] / peak * fade))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = bytes
	return wave


func _string(ms: int, midi: int, gain: float, decay_ms: float) -> void:
	# Rapidly decaying upper partials, then a small sympathetic resonance.
	var hz := 440.0 * pow(2.0, (midi - 69) / 12.0)
	var first := roundi(ms * RATE / 1000.0)
	for i in range(first, samples.size()):
		var t := float(i - first) / RATE
		var u := t * 1000.0 / decay_ms
		var phase := TAU * hz * (t + 0.00018 * (1.0 - exp(-t * 240.0)))
		var body := sin(phase) + 0.17 * sin(phase * 1.007 + 0.38)
		var pick := 0.54 * sin(phase * 2.011) + 0.33 * sin(phase * 3.036) + 0.12 * sin(phase * 5.18)
		samples[i] += gain * smoothstep(0.0, 0.0011, t) * (body * exp(-u) + pick * exp(-u * 3.2))


func _tap(ms: int, hz: float, gain: float) -> void:
	# Reuse the game's short switch contact over damped wood and metal modes.
	var first := roundi(ms * RATE / 1000.0)
	for i in range(first, mini(samples.size(), first + 2381)):
		var t := float(i - first) / RATE
		var phase := TAU * hz * (t + 0.00064 * (1.0 - exp(-t * 530.0)))
		var wood := sin(phase) + 0.46 * sin(phase * 2.78) + 0.22 * sin(phase * 4.12)
		var tick := contact.decode_s16(2 * (i - first)) / 5200.0
		var edge := tick + rng.randf_range(-0.57, 0.57) * exp(-t * 609.0)
		samples[i] += gain * smoothstep(0.0, 0.00047, t) * exp(-t * 147.0) * (wood + edge)


func _brush(ms: int, duration_ms: int, gain: float) -> void:
	var first := roundi(ms * RATE / 1000.0)
	var count := roundi(duration_ms * RATE / 1000.0)
	var low := 0.0
	var high := 0.0
	for i in count:
		var t := float(i) / count
		high = lerpf(high, rng.randf_range(-1, 1), 0.15 + t * 0.36)
		low = lerpf(low, high, 0.059)
		samples[first + i] += gain * (high - low) * pow(sin(PI * t), 1.45)
