extends SceneTree
## Use the same editor and --main-pack for each version. These are Godot
## static allocator deltas for the isolated mixer, not process peaks.
var mix

func _initialize() -> void:
	_run.call_deferred()

func _cached() -> Array:
	var names := []
	for suffix in ["","_moon","_forge","_lotus","_polar","_rail","_rift"]:
		for base in ["market","eclipse","night","rush","air"]:
			if ResourceLoader.has_cached("res://audio/"+base+suffix+".ogg"):
				names.append(base+suffix)
	return names

func _run() -> void:
	var script = load("res://audio/mixer.gd")
	var initial := OS.get_static_memory_usage()
	var started := Time.get_ticks_usec()
	mix = script.new()
	root.add_child(mix)
	var elapsed := Time.get_ticks_usec()-started
	await create_timer(0.35).timeout
	print("MIXER version=",ProjectSettings.get_setting("application/config/version"),
			" ready_us=",elapsed," menu_bytes=",OS.get_static_memory_usage()-initial)
	for lap in 3:
		var peak := 0
		var settled := 0
		for site in 6:
			if mix.has_method("region"):
				mix.region(site)
			await create_timer(0.12).timeout
			for wave in [0,2,14]:
				mix.scene(wave,false)
				await create_timer(0.09).timeout
				mix._process(0.7)
				peak = maxi(peak,OS.get_static_memory_usage()-initial)
				# A stop() can still have PCM belonging to a mixer callback.
				await create_timer(0.11).timeout
				settled = maxi(settled,OS.get_static_memory_usage()-initial)
			mix.scene(0,true)
			await create_timer(0.12).timeout
			mix._process(0.7)
		await create_timer(0.23).timeout
		print("MIXER lap=",lap+1," max_sample_bytes=",peak," settled_bytes=",settled," rest_bytes=",OS.get_static_memory_usage()-initial,
				" cached=",_cached())
	mix.shutdown()
	mix.free()
	await create_timer(0.3).timeout
	print("MIXER after_free_bytes=",OS.get_static_memory_usage()-initial," cached=",_cached())
	for i in 3:
		mix = script.new()
		root.add_child(mix)
		await create_timer(.2).timeout
		mix.shutdown()
		mix.free()
		await create_timer(.2).timeout
		print("MIXER free_repeat=",i+1," delta_bytes=",OS.get_static_memory_usage()-initial," cached=",_cached())
	quit()
