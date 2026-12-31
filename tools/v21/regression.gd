extends "../v2/book.gd"
const Traverse := preload("res://art/traverse.gd")

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	for malformed in [1,0,"false",{},[true],1.2]:
		app.config.set_value("view","animation",malformed)
		for fallback in [true,false]:
			check(app._option("view","animation",fallback)==fallback,"malformed option")
	for axis in [Vector3.RIGHT,Vector3.DOWN,Vector3(0.7,0.6,-0.2).normalized()]:
		for target in [-axis,(-axis+Vector3(0.012,0.013,-0.03)).normalized()]:
			var previous: Vector3 = axis
			for i in 61:
				var nose := Traverse._direction(axis,target,i/60.0)
				check(nose.is_normalized() and previous.angle_to(nose)<0.054,"retarget arc")
				previous = nose
			check(previous.is_equal_approx(target),"release axis")
	# Compare the GPU radius expansion with all corners of the old boxes.
	var mesh := app.field.effects.arrivals.mesh.surface_get_arrays(0)
	for i in mesh[Mesh.ARRAY_VERTEX].size():
		var vertex: Vector3 = mesh[Mesh.ARRAY_VERTEX][i]
		var uv: Vector2 = mesh[Mesh.ARRAY_TEX_UV][i]
		for r in [0.34,0.74,2.3]:
			var p: Vector3 = vertex+Vector3(uv.x,0,uv.y)*r
			var segment := roundi(atan2(p.x,p.z)*12/TAU)
			var local := p.rotated(Vector3.UP,-TAU*segment/12)
			check((local-Vector3.BACK*r).abs().distance_to(Vector3(5.65*r/24,0.027,0.028))<0.001,"entry strip")
	app.act("start")
	var foe := app.w.summon(0,app.w.player+Vector3.RIGHT)
	app.field.effects.draw_frame(app.w,0.01)
	check(app.field.effects.arrivals.visible_instance_count>0,"entry visible")
	foe.age = 1.0
	var coins := app.w.gear.coins
	for slot in [-1,0,999]:
		for key in ["buy","fuse","lock"]:
			app.act(key,slot)
	check(app.w.gear.coins==coins,"stale shopping events")
	app.act("pause")
	app.act("retry")
	check(not app.w.enemies.has(foe) and app.field.effects.arrivals.visible_instance_count==app.w.enemies.size(),"retry arrivals")
	check(app.hit_stop==0 and app.slow==0 and app.ui.hurt==0,"reset")
	var mount := app.w.gear.guns[0]
	var gun: Node3D = app.field.barrels[mount]
	app.w.wave += 1
	app.w.start_wave()
	app.field.attach(app.w)
	check(app.field.barrels[mount]==gun and gun.carrier.serial==0,"retained mount reset")
	app.act("home")
	check(not app.field.barrels.has(mount),"obsolete mount removed")
	await _frame()
	print("REGRESSION ", "PASS" if rc==0 else "FAIL")
	quit(rc)
