extends "range.gd"
## Use the battle camera and point lights for two views at the same instant.
## Force a single trigger against a fixed opponent to compare hard surfaces.
var max_hand := 0.0
var best_shot := 0.0
var worst := 0.0
var nearest := 100.0
var min_jet := 100.0
var sample_count := 0
var motion := {}
var live := false

func _camera(label: String, center: Vector3, size: float, eye: Vector3) -> void:
	if not live: return
	var field := app.field
	field.camera.size = size
	field.camera.look_at_from_position(center+eye,center)
	field.effects.draw_frame(app.w,0,field.actor.position.slide(Vector3.UP))
	await shot(label,4)

func _test(ok: bool, message: String) -> void:
	print("PASS " if ok else "FAIL ",message)
	if not ok: rc = 1

func _step(time: float, focus: bool) -> void:
	var w := app.w
	var field := app.field
	var panda := field.panda
	if focus:
		w.elapsed += time
		for g in w.gear.guns:
			g.charge = minf(1.0,g.charge+time*6.0)
	else:
		w.elapsed += time
		w.arsenal.step(w,time)
	for e in w.enemies:
		e.flash = maxf(0,e.flash-time*7.5)
		e.age += time
	field.update(time)
	field.market.set_process(false)
	max_hand = maxf(max_hand,panda.handles.engaged)
	for g in w.gear.guns:
		var rig = field.barrels[g]
		sample_count += 1
		if not rig.transform.is_finite() or rig.basis.determinant()<=0: rc = 1
		for wrist in panda.wrists:
			nearest = minf(nearest,wrist.to_global(Vector3.DOWN*0.368).distance_to(rig.position))
		min_jet = minf(min_jet,rig._jet.global_position.y)
		if rig.carrier.age<1.0:
			var span: float = rig.position.distance_to(rig.carrier.center)
			motion[g.kind] = maxf(motion.get(g.kind,0.0),span)
			if rig.carrier.age<0.1:
				best_shot = maxf(best_shot,span)
			if rig.carrier.age>0.71:
				worst = maxf(worst,span)

func _composition(ids: Array, tier: int, hz: int, side := false) -> void:
	ready_range()
	var w := app.w
	var field := app.field
	w.facing = Vector3(0.154,0,1.0).normalized()
	var foes := []
	for id in ids:
		var g := mount(id)
		g.rank = tier
		g.charge = 0
	for i in ids.size():
		var g := w.gear.guns[i]
		g.pos = w.anchor(i)
		var ray := (g.pos-w.player).slide(Vector3.UP).normalized()
		if ids.size()==1: ray = Vector3(0.942,0,0.33)
		var point := g.pos.slide(Vector3.UP)+ray*5.6
		var e := target(9,point)
		e.hp = 9000
		g.aim = g.pos.direction_to(e.center())
		foes.append(e)
	field.attach(w)
	for j in ceili(hz*0.287): _step(1.0/hz,true)
	var who := w.player+Vector3.UP*1.07
	var view := Vector3(2.8,4.9,8.1) if side else field.EYE
	var single := ids.size()==1
	var zoom := 5.74 if single else 10.1
	var pivot := who+Vector3.RIGHT*0.738 if single else who
	var label := str(ids[0])+"_"+str(tier) if single else "set"+str(ids[0])
	if live: await _camera(label+"_charge",pivot,zoom,view)
	for i in ids.size(): fire(w.gear.guns[i],foes[i])
	for j in ceili(hz*0.953):
		_step(1.0/hz,false)
		if not live: continue
		if j in [0,3,9] or ("--sequence" in args and j in [1,2,5,7,13,16,24]):
			await _camera(label+"_f"+str(j),pivot,zoom,view)
		if j==3 and single and "--close" in args:
			var weapon: Node3D = field.barrels[w.gear.guns[0]]
			await _camera(label+"_parts",weapon.position,2.39,Vector3(3.8,3.2,8.23))
		if j==3 and not single:
			await _camera(label+"_play",who,field.DEFAULT_VIEW,field.EYE)
	for g in w.gear.guns:
		var rig = field.barrels[g]
		if rig.carrier.phase<1.0 or rig.carrier.flash>0.0 or rig.carrier.serial!=g.ignition:
			print("unsettled ",g.kind," at ",rig.carrier.age)
			rc = 1
	if field.inductor.multimesh.visible_instance_count>0:
		print("Unreleased induction rings at rest")
		rc = 1
	await _frame(1)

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
	if live:
		for id in args:
			if id.is_valid_int():
				await _composition([int(id)],2 if "--gold" in args else 0,60,true)
		if "--salvo" in args:
			await _composition([0,1,2,3,4,6],2,60)
			await _composition([10,11,12,13,14,15],2,60)
			await _composition([28,29,30,31,32,33],2,60)
	else:
		for rate in [20,30,60,120]:
			for tier in 3:
				for i in range(0,34,6):
					await _composition(range(i,mini(i+6,34)),tier,rate)
		_test(motion.size()==34 and motion.values().min()>0.025,"all 34 mounts travel %s"%motion)
	_test(max_hand>0.15 and max_hand<1.001 and best_shot<0.45 and worst<0.001 and min_jet>0.05 and nearest>0.87,
		"%d poses. Hand %.3f recoil %.4fm settled %.5fm closest wrist %.3fm jet above deck %.3fm"%
		[sample_count,max_hand,best_shot,worst,nearest,min_jet])
	quit(rc)
