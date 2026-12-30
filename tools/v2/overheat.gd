extends "range.gd"
## Synthetic upper burst. Six identical rank-III guns, five coils, and both
## attack-speed procs held for several seconds against stationary locks.
## Measures pool occupancy and reuse only, not frame rate or balance.
var peak := PackedInt32Array([0,0,0,0,0,0,0,0])
var offender := PackedInt32Array([0,0,0,0,0,0,0,0])
var frames := 0
var dropped := 0
var stale := 0
var consecutive := 0
var armed := 0

func _count(k: int) -> void:
	var f := app.field.effects
	var loadout := [f.brush.count,f.glints,f.count,f.particles.size(),f.pulses.size(),f.m_count,f.s_count,f.discs]
	for j in loadout.size():
		if loadout[j]>peak[j]:
			peak[j] = loadout[j]
			offender[j] = k
	for q in f.pulses:
		if not q.mount: continue
		if q.mount.ignition<q.trigger or q.mount.kind!=k: stale+=1
		if q.mount.ignition>q.trigger: consecutive+=1
		else: armed+=1
	frames += 1

func _group(k: int, stride: int, tick: int) -> void:
	ready_range()
	var w := app.w
	var field := app.field
	var f := field.effects
	for i in 6: mount(k)
	w.gear.modules[0] = World.Build.LIMITS[0]
	w.boosts.beat = 1.0
	w.boosts.idle = 0.5
	for i in 6:
		var g := w.gear.guns[i]
		g.cooldown = 0
		g.pos = w.anchor(i)
		var d := w.player.direction_to(g.pos.slide(Vector3.UP))
		var p := w.player+d*(6.3 if k in [Gun.FAN,Gun.RAM,Gun.GONG,Gun.SHEAR,Gun.DRAGON] else 13.5)
		var e := target(9,p)
		e.hp = 1000000
		e.max_hp = e.hp
		g.aim = g.pos.direction_to(e.center())
		w.arsenal.sights[i] = e
		w.arsenal.refresh[i] = 8
	field.attach(w)
	for j in tick:
		w.elapsed += DT
		w.arsenal.step(w,DT)
		if j%stride!=0: continue
		field.update(DT*stride)
		_count(k)
		if j==stride*5:
			var saved := [f.clock,f.count,f.glints,f.brush.count,f.m_count,f.s_count,f.discs,f.pulses.size(),f.particles.size()]
			field.update(0)
			if saved!=[f.clock,f.count,f.glints,f.brush.count,f.m_count,f.s_count,f.discs,f.pulses.size(),f.particles.size()]:
				print("FAIL pause ",k)
				rc = 1
	if f.brush.overflow>0:
		print("Overflow ",k," stride ",stride," total ",f.brush.overflow)
		dropped += f.brush.overflow
	if w.gear.guns[0].ignition==0:
		print("FAIL no fire ",k)
		rc=1
	f.reset()
	if f.brush.count or f.brush.overflow or f.brush.peak or f.m_count or f.s_count or f.discs or f.pulses.size():
		print("FAIL lingering ",k)
		rc=1
	for q in f.spare_pulses:
		if q.mount: stale+=1
	await _frame(1)

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.ui.demo = true
	app.ui.visible = false
	app.rng.seed = 41037
	app.act("start")
	var list := []
	for id in args:
		if id.is_valid_int(): list.append(int(id))
	if list.is_empty(): list.assign(World.Build.WEAPONS.keys())
	for stride in [1,3]:
		for kind in list: await _group(kind,stride,142)
	var f := app.field.effects
	print("OVERHEAT brush/light/cubes/debris/pulses/missiles/shells/cutters ",peak," by gun ",offender," caps ",
		[f.brush.CAPACITY,f.MAX_LIGHTS,f.MAX_CUBES,f.FULL_DEBRIS,f.MAX_PULSES,f.MAX_IN_FLIGHT,f.MAX_IN_FLIGHT,f.MAX_PULSES])
	print("OVERHEAT frames=",frames," dropped=",dropped," stale=",stale," live=",armed," superseded=",consecutive)
	if stale or dropped or not armed: rc=1
	quit(rc)
