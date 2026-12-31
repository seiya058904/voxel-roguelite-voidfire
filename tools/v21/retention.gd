extends "../v2/review.gd"
## Sample after returning to exactly the same menu, with deferred frees drained.
## The standalone replay samples arbitrary points in combat instead.
func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.ui.demo = true
	var counts := []
	var memory := []
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for cycle in 16:
		for site in [1,5,3,2,4,0]:
			app.act("station",site)
			app.act("start")
			var w := app.w
			for j in 30:
				var e := w.summon(j,Vector3.RIGHT.rotated(Vector3.UP,TAU*j/30)*8.0)
				e.age = 1
			for j in 6:
				app.advance(1.0/60,Vector3.RIGHT)
				app.field.update(1.0/60)
			app.act("pause")
			app.act("retry")
			app.act("home")
			await _frame(4)
		await _frame(24)
		var n := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var resources := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
		var spare := 0
		for pool in app.field.reserve.values(): spare += pool.size()
		var bytes := OS.get_static_memory_usage()
		counts.append(n)
		memory.append(bytes)
		print("RESET ",cycle+1," nodes=",n," resources=",resources," bytes=",bytes," spare=",spare)
		if app.field.market.cache.size()!=2 or app.field.barrels.size()!=1 or not app.field.markers.is_empty():
			rc = 1
	app.queue_free()
	await _frame(20)
	var left := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)-orphans
	if left!=0 or counts[-1]>counts[2] or memory[-1]>memory[2]+1048576:
		rc = 1
	print("DISPOSE orphan_delta=",left," rc=",rc)
	quit(rc)
