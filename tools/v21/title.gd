extends "../v2/review.gd"
## Compare isolated first and second visits without loading a district.
var rows := PackedStringArray(["step,ms,workers,nodes,resources,vram_mib,texture_mib,buffer_mib,draw_compiles,surface_compiles"])

func sample(label: String) -> void:
	rows.append("%s,%d,%d,%d,%d,%.3f,%.3f,%.3f,%d,%d"%[label,Time.get_ticks_msec(),
		ProjectSettings.get_setting("threading/worker_pool/max_threads",-1),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)/1048576.0,
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)])
	print(rows[-1])

func _run() -> void:
	sample("engine")
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	sample("ready")
	await RenderingServer.frame_post_draw
	sample("first")
	await _frame(360)
	sample("settled")
	FileAccess.open(destination.path_join("title.csv"),FileAccess.WRITE).store_string("\n".join(rows))
	quit()
