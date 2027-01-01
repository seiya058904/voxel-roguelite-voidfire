extends "../v2/review.gd"
## Matched fixtures. Freeze presentation clocks as well as simulation before
## readback. Designed to run on both the older PCK and the current export.
func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.ui.demo = true
	var scene := app.field
	var street := scene.market
	street.set_process(false)
	var count := 0
	for site in World.Stations.KEYS.size():
		if "--all" not in args and str(site) not in args and site!=0:
			continue
		app.rng.seed = 41037
		var name := str(World.Stations.KEYS[site])
		app.act("station",site)
		street.clock = 2.46
		street._process(0)
		app.ui.age = 1.2
		app.ui.fade = 1
		app.w.elapsed = 2.46
		scene.update(0)
		if site==0 or "--menus" in args:
			await shot(name+"-title",3)
		app.act("start")
		scene.view = scene.DEFAULT_VIEW
		var w := app.w
		for i in 268:
			app.advance(1.0/60,Vector3(-0.30,0,0.82) if i<119 else Vector3(0.19,0,-0.13))
			if i%2==1:
				scene.update(1.0/30)
		app.ui.wave_blink = 0
		scene.update(0.0)
		scene.camera.size = scene.view
		await shot(name+"-play",2)
		if "--wide" in args:
			scene.view = scene.FAR_VIEW
			scene.camera.size = scene.view
			scene.focus = scene.OVERVIEW
			scene._camera(4.0)
			await shot(name+"-wide",2)
		if "--edge" in args:
			scene.view = scene.CLOSE_VIEW
			scene.camera.size = scene.view
			w.player = Vector3([25.0,11.0,14.0,23.0,23.0,22.0][site],0,2.45-World.LIMIT.z)
			w.velocity = Vector3.ZERO
			w.gear.guns[0].pos = w.anchor(0)
			scene.focus = w.player
			scene.actor.position = w.player
			scene.last_step = -1.0
			scene.update(0.0)
			scene._camera(4.0)
			await shot(name+"-edge",2)
		scene.view = scene.DEFAULT_VIEW
		app.act("home")
		count += 1
	print("Captured districts ",count)
	quit(rc)
