extends "magazine.gd"
## One real launch or a forced critical on a stationary target. Timestamp shots
## from the damage signal so a missile and delayed mortar compare correctly.
var elapsed := -1
var blast := 0
var keys := {}
var impact_position := Vector3.ZERO
var max_ink := 0

func _record(key: String, a: Vector3, _b: Vector3, _value: float) -> void:
	keys[key] = keys.get(key,0)+1
	if key=="burst" or key=="critical" and elapsed<0:
		if key=="burst": blast+=1
		if elapsed<0:
			elapsed=0
			impact_position = a

func _salvo(label: String) -> void:
	ready_range()
	var w := app.w
	var f := app.field
	w.rng.seed = 45087
	w.facing = Vector3(0.172,0,0.936).normalized()
	var id := Gun.MORTAR if label in ["kiln","streak"] else Gun.ROCKET
	if label=="critical": id = Gun.WHEEL
	var g := mount(id)
	g.pos = w.anchor(0)
	var at := w.player+Vector3(6.31,0,0.507)
	var focus := target(9,at)
	if label=="streak":
		focus.hp = 3
		for i in 5:
			target([0,14,25,5,6][i],at+Vector3.BACK.rotated(Vector3.UP,1.257*i)*1.688).hp = 2
	g.aim = g.pos.direction_to(focus.center())
	f.attach(w)
	for i in 14: _step(DT,true)
	w.fx.connect(_record)
	keys.clear()
	elapsed = -1
	blast = 0
	var ink := 0
	var stamped := false
	if label=="critical":
		focus.flash=1
		w.fx.emit("critical",focus.center(),Vector3.RIGHT,63)
	else: fire(g,focus)
	for tick in 131:
		w.elapsed += DT
		w.arsenal.step(w,DT)
		for i in range(w.enemies.size()-1,-1,-1):
			var e := w.enemies[i]
			if e.hp<=0:
				w.enemies.remove_at(i)
			else:
				e.age+=DT
				e.flash = maxf(0,e.flash-7.5*DT)
		f.update(DT)
		ink=maxi(ink,f.effects.brush.count)
		if w.arsenal.burst_source!=-1 or w.arsenal.burst_echo: rc=1
		if elapsed<0: continue
		if label=="critical" and f.effects.fire.cracks==1: stamped=true
		if label!="critical" and f.effects.fire.count==1:
			for pulse in f.effects.pulses:
				if pulse.kind=="burst" and pulse.rank==f.effects.CROWNS[id]: stamped=true
			if live and roundi(f.effects.fire.crowns.get_instance_custom_data(0).g)!=f.effects.CROWNS[id]:
				rc=1
		var poses := [0,2,5,9] if label=="critical" else [1,5,11,19,29]
		if elapsed in poses:
			var p := at+Vector3.UP*0.93
			await _camera(label+str(elapsed),p,5.89 if label=="critical" else 9.13,Vector3(0,7.0,7.75))
			if live and "--split" in args and elapsed in [5,11]:
				var fx := f.effects
				f.afterglow.visible = false
				for j in fx.glints:
					var data := fx.glow.get_instance_custom_data(j)
					if int(data.r)==fx.Profile.BLAST:
						fx.glow.set_instance_transform(0,fx.glow.get_instance_transform(j))
						fx.glow.set_instance_custom_data(0,data)
						fx.glow.set_instance_color(0,fx.glow.get_instance_color(j))
						fx.glow.visible_instance_count=1
						await shot(label+str(elapsed)+"-blast",3)
						break
				fx.glow.visible_instance_count=0
				f.afterglow.visible=true
				await shot(label+str(elapsed)+"-stamp",3)
				fx.draw_frame(w,0,f.actor.position.slide(Vector3.UP))
			if elapsed in [2,5] and "--play" in args:
				await _camera(label+"play"+str(elapsed),w.player+Vector3.UP*0.73,f.DEFAULT_VIEW,f.EYE)
		if elapsed>72: break
		elapsed+=1
	w.fx.disconnect(_record)
	print("IMPACT ",label," ",keys," peak=",ink," end=",f.effects.particles.size()," stamped=",stamped," alive=",f.effects.fire.count+f.effects.fire.cracks)
	if not stamped or f.effects.fire.cracks or f.effects.fire.count: rc=1
	if elapsed<65 or f.effects.brush.overflow!=0: rc=1
	if label=="streak" and keys.get("break",0)!=6: rc=1
	if label!="critical" and blast!=1: rc=1
	max_ink=maxi(max_ink,ink)
	await _frame(2)

func _run() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.ui.demo = true
	app.ui.visible = false
	app.rng.seed = 41037
	app.act("start")
	live = DisplayServer.get_name()!="headless" and "--no-shots" not in args
	for label in ["pod","kiln","streak","critical"]:
		if args.is_empty() or "--all" in args or label in args: await _salvo(label)
	print("IMPACT peak ",max_ink)
	quit(rc)
