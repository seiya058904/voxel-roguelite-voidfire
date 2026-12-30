extends "review.gd"
## Switch through the real entry actions, take full-resolution references and
## compare cold/return node counts. Never advances more than one world at once.

func expect(ok: bool,description: String) -> void:
	if not ok:
		print("FAIL ",description)
		rc = 1

func _run() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.ui.demo = true
	app.rng.seed = 41037
	var field := app.field
	var menu := app.ui
	var m := field.market
	var sites: Array[int] = []
	for arg in args:
		if arg.is_valid_int() and int(arg)>=0 and int(arg)<m.LANDS.size():
			sites.append(int(arg))
	if sites.is_empty():
		sites.assign(range(m.LANDS.size()))
	await _frame(6)
	for site in sites:
		var key := str(World.Stations.KEYS[site])
		var start := Time.get_ticks_usec()
		app.act("station",site)
		print("SITE ",key," enter_cpu_ms ",(Time.get_ticks_usec()-start)/1000.0)
		expect(m.station==site and menu.menu and app.w.station==site and m.lunar.visible==(site==0),"menu "+key)
		expect((site==0)==(m.district==null),"single scene "+key)
		await shot(key+"-title",32)
		app.act("start")
		expect(m.station==site and m.festival.mirror.render_target_update_mode==SubViewport.UPDATE_DISABLED,"start "+key)
		for i in 268:
			app.advance(1.0/60,Vector3(-0.30,0,0.82) if i<119 else Vector3(0.19,0,-0.13))
			if i%2==1: field.update(1.0/30)
		menu.wave_blink = 0.0
		await shot(key+"-combat",12)
		field.camera.size = field.FAR_VIEW
		field.view = field.FAR_VIEW
		field.focus = field.OVERVIEW
		await shot(key+"-wide",11)
		if "--edge" in args:
			field.view = field.CLOSE_VIEW
			field.camera.size = field.view
			app.w.player = Vector3(13,0,2.45-World.LIMIT.z)
			app.w.velocity = Vector3.ZERO
			for i in app.w.gear.guns.size():
				app.w.gear.guns[i].pos = app.w.anchor(i)
			field.actor.position = app.w.player
			field.last_step = -1.0
			field.update(0.0167)
			field._camera(4.0)
			await shot(key+"-edge",18)
		expect(not menu.pause,"unexpected pause "+key)
		app.act("pause")
		await _frame(3)
		var held := m.clock
		await _frame(5)
		expect(m.clock==held,"pause "+key)
		app.act("retry")
		expect(app.w.station==site and not menu.menu and app.w.gear.hp==app.w.gear.max_hp,"retry "+key)
		field.view = field.DEFAULT_VIEW
		app.act("home")
		await _frame(4)
		expect(menu.station==site and menu.menu,"home "+key)
	var counts := []
	for pass_id in 3:
		for site in sites:
			app.act("station",site)
			await _frame(3)
			var count := 0
			for node in m.cache.values():
				if node.visible: count+=1
			expect(count==int(site!=0),"single active district")
		counts.append(m.find_children("*","",true,false).size())
	expect(counts[0]==counts[1] and counts[1]==counts[2],"node counts "+str(counts))
	app.act("station",0)
	await _frame(4)
	expect(m.lunar.visible and m.festival.enabled,"return to market")
	print("ROUTES ", "PASS" if not rc else "FAIL", " ",sites," nodes=",counts)
	quit(rc)
