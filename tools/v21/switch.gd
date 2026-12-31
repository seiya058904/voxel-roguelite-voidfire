extends "../v2/book.gd"
## One real D3D12 window. No captures, clock scaling or fixed rendering rate.
## Times end at frame_post_draw, not at physical scanout.
var lines := PackedStringArray(["cycle,action,ms,draw_compiles,nodes,resources,vram_mib"])
var start := 0
var compiles := 0
var round_id := 0

func begin() -> void:
	start = Time.get_ticks_usec()
	compiles = int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))

func finish(key: String) -> void:
	await RenderingServer.frame_post_draw
	var elapsed := (Time.get_ticks_usec()-start)*0.001
	var n := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))-compiles
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var resources := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	var vram := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0
	lines.append("%d,%s,%.3f,%d,%d,%d,%.3f"%[round_id,key,elapsed,n,nodes,resources,vram])

func press(action: String,id: int) -> void:
	for z in app.ui.zones:
		if z.action!=action or z.n!=id: continue
		for down in [true,false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			event.position = root.get_final_transform()*z.bounds.get_center()
			event.global_position = event.position
			send(event)
		return
	check(false,action+" missing")

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	print("SCREEN ",DisplayServer.screen_get_refresh_rate()," ",root.size," visible=",root.visible)
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.rng.seed = 41037
	await _frame(60)
	for cycle in 4:
		round_id = cycle
		for site in [2,4,1,5,3,0]:
			await process_frame
			begin()
			press("atlas",0)
			await finish("atlas")
			await process_frame
			begin()
			press("station",site)
			await finish("map"+str(site))
			check(app.ui.station==site and not app.ui.chart,"map"+str(site))
			await process_frame
			begin()
			press("start",0)
			await finish("start"+str(site))
			var w := app.w
			# A staged first windup and a simultaneous cluster cast. Separate
			# from the campaign and the unmodified wave 13 measurements.
			await process_frame
			begin()
			var e := w.summon(1,w.player+Vector3.RIGHT*4)
			e.age = 0.85
			World.Encounter._windup(w,e,World.Encounter.Art.DASH)
			check(e.state==World.Act.WIND and not e.zones.is_empty(),"locked charge")
			app.field.last_step = -1
			await finish("warning")
			check(app.field.markers.has(e),"first tell")
			await process_frame
			begin()
			var gun := World.Build.Gun
			var sources := [gun.ROCKET,gun.MORTAR,gun.FUSE,gun.CLUSTER,gun.MINE,gun.ROCKET]
			for i in 6:
				var point := e.p+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6)*3.5
				w.arsenal._explode(w,sources[i],point,0.0,3.1,i==5)
			await finish("blast")
			await _frame(6)
			app.act("pause")
			app.act("retry")
			await _frame(3)
			check(app.field.markers.is_empty() and app.field.effects.pulses.is_empty(),"retry")
			app.act("home")
			await _frame(4)
		await process_frame
		begin()
		await finish("rest")
		print(lines[-1])
	FileAccess.open(destination.path_join("switch.csv"),FileAccess.WRITE).store_string("\n".join(lines))
	print("SWITCH ", "PASS" if rc==0 else "FAIL")
	quit(rc)
