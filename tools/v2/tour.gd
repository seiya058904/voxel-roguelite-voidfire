extends "review.gd"
## One fresh game per site in one continuous real-time process. Use with the
## single-process D3D12 guard. Never capture a screenshot during measurements.
const Pilot := preload("res://battle/pilot.gd")
const PCT := [0.50,0.95,0.99,0.999,1.0]
const COLUMNS := "map,frame,sim_seconds,interval_ms,viewport_cpu_ms,viewport_gpu_ms,draws,vram_mib,foes,kills,hp,markers,level,phase,pipelines_draw,pipelines_surface,pipelines_canvas,pipelines_mesh"
class Flight extends Sample:
	func _direction() -> Vector3:
		return Pilot.steer(w)

func _report(key: String,rows: Array[Array]) -> void:
	var file := FileAccess.open(destination.path_join(key+".csv"),FileAccess.WRITE)
	file.store_line(COLUMNS)
	var stats := []
	var display := PackedFloat64Array()
	var gpu := PackedFloat64Array()
	var step_cpu := PackedFloat64Array()
	var memory := 0.0
	var total := 0.0
	for row in rows:
		file.store_csv_line(PackedStringArray(row))
		total += row[3]
		display.append(row[3])
		gpu.append(row[5])
		step_cpu.append(row[4])
		memory = maxf(memory,row[7])
	file.close()
	for sample in [display,step_cpu,gpu]:
		sample.sort()
		var data := []
		for p in PCT:
			data.append(snappedf(sample[ceili(sample.size()*p)-1],0.001))
		stats.append(data)
	print("TOUR ",key," ",rows.size()," frames, fps=",snappedf(rows.size()*1000.0/total,0.001),
		" first_ms=",rows[0][3]," frame/cpu/gpu ",stats," peak_vram=",memory,
		" kills=",app.w.gear.kills," hp=",app.w.gear.hp)

func _run() -> void:
	var view := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view,true)
	app = Flight.new()
	root.add_child(app)
	app.ui.demo = true
	app.rng.seed = 41037
	var sites: Array[int] = []
	var duration := 12.0
	for arg in args:
		if arg.is_valid_int(): sites.append(int(arg))
		if arg.begins_with("--duration="): duration = float(arg.get_slice("=",1))
	if sites.is_empty(): sites.assign(range(app.field.market.LANDS.size()))
	await _frame(31)
	for site in sites:
		var key := str(World.Stations.KEYS[site])
		app.act("station",site)
		await _frame(31)
		await process_frame
		app.rng.seed = 41037
		var rows: Array[Array] = []
		var tick := Time.get_ticks_usec()
		app.act("start")
		var world := app.w
		while world.time<duration:
			await process_frame
			var now := Time.get_ticks_usec()
			rows.append([key,rows.size(),snappedf(world.time,0.00001),(now-tick)/1000.0,
				RenderingServer.viewport_get_measured_render_time_cpu(view),RenderingServer.viewport_get_measured_render_time_gpu(view),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
				world.enemies.size(),world.gear.kills,world.gear.hp,app.field.markers.size(),world.gear.level,world.phase,
				Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW),Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),
				Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS),Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)])
			tick = now
			if world.phase==World.Phase.CHOICE:
				app.act("choice",Pilot.choice(world.gear))
			elif world.phase!=World.Phase.FIGHT:
				print("FAIL early exit ",world.phase)
				rc = 1
				break
		_report(key,rows)
		app.act("home")
	print("TOUR ", "PASS" if rc==0 else "FAIL")
	quit(rc)
