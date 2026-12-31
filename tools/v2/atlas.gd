extends "book.gd"
## Interactive route regression using the same viewport events as the game.
func _run() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.rng.seed = 916082
	var u := app.ui
	var m := app.field.market
	check(m.LANDS.size()==u.CARDS.size(),"one photograph per stage")
	var state := app.rng.state
	await shot("title",28)
	await click("atlas")
	await shot("atlas",47)
	check(u.chart and not u.book and root.disable_3d and not m.is_processing(),"sleep")
	await tap(KEY_ENTER)
	check(u.menu and u.chart,"no enter leak")
	await tap(KEY_ESCAPE)
	check(not u.chart and u.menu and not root.disable_3d,"dismiss")
	await click("atlas")
	var cancel := InputEventMouseButton.new()
	cancel.pressed = true
	cancel.button_index = MOUSE_BUTTON_RIGHT
	send(cancel)
	cancel = cancel.duplicate()
	cancel.pressed = false
	send(cancel)
	await _frame(3)
	check(not u.chart and u.menu,"right click")
	await tap(KEY_TAB)
	await tap(KEY_TAB)
	await tap(KEY_UP)
	check(u.keyboard=="atlas0","focus atlas")
	await tap(KEY_ENTER)
	check(u.keyboard=="station0" and u.chart,"selected destination")
	for i in range(1,m.LANDS.size()):
		await tap(KEY_RIGHT)
		check(u.keyboard=="station"+str(i),"focus "+str(i))
		await _frame(22)
		check(not m.cache.has(i),"hover does not build "+str(i))
		if i==2: await shot("hover")
		var tic := Time.get_ticks_usec()
		u.command.connect(_time.bind(tic),CONNECT_ONE_SHOT)
		await tap(KEY_ENTER)
		check(not u.modal() and m.station==i and u.station==i and not root.disable_3d,"selection "+str(i))
		check(m.cache.size()<=2 and m.cache[i].assembly.is_empty(),"cache "+str(i))
		if i==3: await shot("polar",36)
		await click("atlas")
		await _frame(3)
		# The mouse opened the picker, so establish its keyboard focus.
		await tap(KEY_DOWN)
		check(u.keyboard=="station"+str(i),"starting destination")
	await click("station",2)
	await _frame(5)
	check(u.menu and u.station==2 and not u.modal() and app.rng.state==state,"click, seed")
	await click("start")
	check(not u.menu and app.w.station==2 and app.w.wave_name()==World.Stations.ARRIVAL[2],"enter")
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(u.pause,"player focus loss pauses")
	await tap(KEY_ENTER)
	check(not u.pause,"resume")
	app.act("home")
	await _frame(4)
	await click("atlas")
	await click("station",0)
	check(u.menu and app.w.station==0 and m.lunar.visible,"select home")
	print("ATLAS ", "PASS" if not rc else "FAIL")
	quit(rc)

func _time(action: String,n: int,tic: int) -> void:
	print(action," ",n," handoff including keyboard dispatch ms ",(Time.get_ticks_usec()-tic)/1000.0)
