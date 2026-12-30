extends "book.gd"
## Review the live SubViewport, including real UI fades and reduced motion.
## The thin contact masks under the boots are included in the alpha test.

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.ui.demo = true
	app.ui.set_process(false)
	app.act("start")
	var u := app.ui
	var w := app.w
	w.last_hit = World.Encounter.Kind.HOUND
	w.elapsed = 471.59
	w.wave = 14
	w.gear.kills = 4481
	w.gear.level = 14
	for i in 6:
		w.gear.record_damage(i,12347.0/(1.0+i))
	u._process(0.42)
	app.field.update(0.0)
	await shot("hud",10)
	for result in 2:
		w.phase = World.Phase.CLEARED if result else World.Phase.LOST
		u.changed()
		var bounds := Rect2i()
		var count := 0
		var clipped := 0
		var label := "cheer" if result else "dizzy"
		for i in 164:
			u.room_motion = i<163
			u._process(1.0/60.0)
			var booth := u.booth
			if i==0:
				check(booth.model.trim.slots==w.gear.guns.size(),"power linked to inventory")
			if DisplayServer.get_name()=="headless": continue
			await _frame(1)
			var frame := booth.get_texture().get_image().get_used_rect()
			var safe := Rect2i(Vector2i.ZERO,booth.size).grow(-15)
			if not safe.encloses(frame) or not frame.has_area(): clipped += 1
			bounds = frame if count==0 else bounds.merge(frame)
			count += 1
			if i in [24,61,106,163]: await shot(label+str(i),2)
		check(not clipped,"%s edge contact %d frames"%[label,clipped])
		print(label," bounds ",bounds," count ",count," clipped ",clipped)
		print("room motion off ",not u.room_motion)
		var at: Transform3D = u.booth.model.arms[0].transform
		for i in 60:
			u._process(1.0/60.0)
		check(at==u.booth.model.arms[0].transform,"non-animated result pose")
	print("CURTAIN ", "PASS" if rc==0 else "FAIL")
	quit(rc)
