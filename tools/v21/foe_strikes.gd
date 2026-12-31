extends "../v2/range.gd"
## Controlled blows through World._hit and the regular scene. These images
## are for comparing reactions, not frame times or weapon balance.
const K := World.Encounter.Kind

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.rng.seed = 41037
	app.ui.demo = true
	app.ui.visible = false
	app.act("start")
	await _frame(12)
	app.set_process(false)
	ready_range()
	var w := app.w
	var field := app.field
	var focus := Vector3(0,0,-12)
	w.player = focus+Vector3.BACK*7.5
	w.timer = 99.0
	w.rng.seed = 38022
	mount(0).pos = w.anchor(0)
	var cast: Array[World.Enemy] = []
	for i in 5:
		var p := focus+Vector3((i-2)*2.34,0,0.21*absf(i-2))
		var e := target([K.MOUSE,K.CENSER,K.HARE,K.CRAB,K.BUN][i],p)
		e.cd = 99.0
		cast.append(e)
	field.attach(w)
	field.market.set_process(false)
	for tick in 121:
		for i in cast.size():
			var axis := Vector3(0.185*(i-2),0,-1.0).normalized()
			if tick==i*3:
				w._hit(cast[i],4.0,axis,6.3,Gun.WHEEL)
			if tick==14+i*4 and i in [0,2,4]:
				w._hit(cast[i],2000.0,axis,5.3,Gun.WHEEL)
		app.advance(DT,Vector3.ZERO)
		field.update(DT)
		field.market.set_process(false)
		if tick in [13,26,39]:
			var at := focus+Vector3.UP*0.97
			field.camera.size = 7.36
			field.camera.look_at_from_position(at+Vector3(1.0,8.1,12.0),at)
			await shot("patrol%d"%tick)
	if w.gear.kills!=3 or not field.effects.particles.is_empty(): rc = 1
	print("PATROL STRIKES ",w.gear.kills," defeats, ",field.effects.particles.size()," live fragments")
	quit(rc)
