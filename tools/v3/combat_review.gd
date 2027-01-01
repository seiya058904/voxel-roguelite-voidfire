extends "../v2/range.gd"
## Exercise main._effect(), including delayed and indirect hits. The dummy
## renderer can check live pulse data and counts, not pixel coverage.
var count := 0
var families := {}

func check(ok: bool,label: String) -> void:
	if ok: return
	rc = 1
	printerr("FAIL ",label)

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.ui.demo = true
	app.ui.visible = false
	app.rng.seed = 41037
	app.act("start")
	app.sound.set_process(false)
	app.sound.mute(false)
	for id in World.Build.WEAPONS: _contact(id)
	check(count==World.Build.WEAPONS.size(),"gun coverage")
	check(families.size()==World.Build.Impact.size(),"missing impact type")
	_volley()
	_readability()
	_limits()
	_wards()
	_falls()
	_mix()
	print("CONTACTS guns=",count," families=",families," result=",rc)
	quit(rc)

func _contact(id: int) -> void:
	ready_range()
	var w := app.w
	var fx := app.field.effects
	var mix := app.sound
	mix.reset_run()
	w.gear.modules.fill(0)
	var g := mount(id)
	g.pos = w.anchor(0)
	var e := target(9,g.pos.slide(Vector3.UP)+Vector3.RIGHT*3.8)
	app.field.attach(w)
	fire(g,e)
	for tick in 110:
		if e.hp<e.max_hp: break
		w.arsenal.step(w,DT)
		w.elapsed += DT
	var expected := World.Build.impact(id)
	var label := str(World.Build.WEAPONS[id][5])
	var hits := 0
	for q in fx.pulses:
		if q.kind!="impact": continue
		check(q.surface==expected and q.ink.v>0.25,label+" colour/shape")
		hits += 1
	check(e.hp<e.max_hp and hits>0 and w.hit_source==-1,label+" event")
	var voice: int = mix.STRIKES[0]
	check(mix.ends[voice]>mix.mix_time and mix.voices[voice].stream==mix.tones[mix.ATTACKS[expected]],label+" voice")
	# A new strike must survive a slow first frame and retain its exact age
	# during a pause. Its chips cannot be carried into the next wave.
	fx.draw_frame(w,0.05)
	var clock := fx.clock
	fx.draw_frame(w,0)
	check(fx.clock==clock and fx.fire.impacts==hits,label+" pause")
	fx.reset()
	check(fx.fire.impacts==0 and fx.pulses.is_empty(),label+" reset")
	if hits:
		count += 1
		families[expected] = families.get(expected,0)+1

func _volley() -> void:
	var w := app.w
	var fx := app.field.effects
	const K := World.Encounter.Kind
	const SOURCES := [K.LANTERN,K.RAY,K.BARGE,K.ORRERY,K.BULL,K.CROW,
		K.FOUNDRY,K.PEACOCK,K.ORCA,K.CONDUCTOR,K.HOUND,K.SPARROW]
	w.orbs.clear()
	for i in 24:
		var orb := World.Orb.new()
		orb.hostile = true
		orb.big = i%2==0
		orb.source = SOURCES[i/2]
		orb.v = Vector3.LEFT.rotated(Vector3.UP,TAU*i/24)*6.0
		orb.p = w.player-orb.v+Vector3.UP
		w.orbs.append(orb)
	fx.draw_frame(w,DT)
	check(fx.dart_count==24,"projectile batch")
	var shell := fx._hostile_shell()
	var normals: PackedVector3Array = shell.commit_to_arrays()[Mesh.ARRAY_NORMAL]
	shell.index()
	var original := shell.commit().surface_get_arrays(0)
	var mesh := fx.darts.mesh.surface_get_arrays(0)
	var indices: PackedInt32Array = mesh[Mesh.ARRAY_INDEX]
	var cursor := 0
	for i in normals.size():
		if normals[i].z<=0: continue
		if cursor>=indices.size(): break
		var source: int = original[Mesh.ARRAY_INDEX][i]
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR]:
			check(original[channel][source]==mesh[channel][indices[cursor]],"tip vertex data")
		cursor += 1
	print("DART triangles ",normals.size()/3," -> ",indices.size()/3)
	check(cursor==indices.size() and cursor==171,"tip facet count")
	var view := fx.face
	for camera in [view,Basis.from_euler(Vector3(-0.23,0.78,0.04)),Basis.from_euler(Vector3(-1.35,-1.09,0))]:
		fx.face = camera
		for orb in w.orbs:
			var axis := fx._shot_axes(orb.v.normalized())
			check(axis.is_finite() and is_equal_approx(axis.determinant(),1.0),"heading basis")
			check(axis.x.dot(orb.v)>0 and axis.z.is_equal_approx(fx.face.z),"heading direction")
			for i in range(0,normals.size(),3):
				check(((axis*normals[i]).dot(fx.face.z)>0.00001)==(normals[i].z>0.0),"visible shell")
	fx.face = view
	fx.reset()
	check(fx.dart_count==0,"stale projectile")

func _readability() -> void:
	var fx := app.field.effects
	var camera := app.field.camera
	var old_view := camera.size
	var old_touch := fx.touch_mode
	# Approximate CSS pixels, 390px landscape content height. Exclude
	# emissive bloom, the cell's entry growth and the additional yaw.
	fx.touch_mode = true
	for size: float in [app.field.DEFAULT_VIEW,app.field.FAR_VIEW]:
		camera.size = size
		fx.draw_frame(app.w,0)
		var cell := 390.0/size*fx.pickups.mesh.get_aabb().size.x*0.965*fx.cell_scale
		var dart := 390.0/size*fx.darts.mesh.get_aabb().size.x*fx.dart_scale
		print("READABILITY view=%.1f cell=%.2f dart=%.2f"%[size,cell,dart])
		check(cell>=7.0 and dart>=7.0 and dart>cell,"touch silhouettes")
	fx.touch_mode = false
	camera.size = app.field.DEFAULT_VIEW
	fx.draw_frame(app.w,0)
	check(fx.cell_scale<1.01 and fx.dart_scale<1.01,"desktop scale")
	camera.size = old_view
	fx.touch_mode = old_touch
	fx.reset()

func _limits() -> void:
	var fx := app.field.effects
	app.w.orbs.clear()
	var at := Vector3.UP*4
	for i in fx.MAX_PULSES:
		fx._pulse("impact",at,Vector3.RIGHT,0.16,1.0)
	fx.emit("critical",at,Vector3.RIGHT,32.0,2,-1,Gun.FROST)
	fx.draw_frame(app.w,DT)
	check(fx.pulses.back().surface==World.Build.Impact.BRASS,"overflow recoloured a previous hit")
	check(fx.fire.impacts==fx.MAX_PULSES,"full chip pool")
	for id in World.Encounter.NAMES.size():
		fx.reset()
		fx.emit("break",at,Vector3.RIGHT,id)
		for i in 4:
			var p := fx.particles[i]
			check(p.axis.is_normalized() and is_finite(p.spin) and p.spin*p.gravity!=0.0,"fracture %d"%id)
		var first := fx.particles[0]
		var expected := first.p+first.v*DT-Vector3.UP*(first.gravity*DT*DT*0.5)
		fx.draw_frame(app.w,DT)
		check(first.p.is_equal_approx(expected),"debris trajectory %d"%id)
	fx.reset()

func _wards() -> void:
	ready_range()
	mount(Gun.WHEEL)
	var w := app.w
	var fx := app.field.effects
	app.field.attach(w)
	w.wave = 14
	for site in World.Campaign.GUARDIANS.size():
		w.station = site
		w.enemies.clear()
		var e := target(World.Campaign.GUARDIANS[site],w.player+Vector3.RIGHT*7)
		for tier in World.Encounter.THRESHOLDS.size():
			fx.reset()
			e.cycle = 2
			e.tier = tier
			e.hp = e.max_hp*World.Encounter.THRESHOLDS[tier]
			e.guard = 0.21
			fx.draw_frame(w,0)
			var closed := fx.count
			e.hp += 1.0
			fx.draw_frame(w,0)
			check(fx.count<closed,"resistance should not display locked shield")
			e.hp -= 1.0
			World.Encounter.ai(w,e,DT)
			check(e.tier==tier+1 and fx.pulses.any(func(q):return q.kind=="unseal"),"missing phase break")
			fx.draw_frame(w,DT)
			fx.draw_frame(w,0.31)
			check(not fx.pulses.any(func(q):return q.kind=="unseal"),"shield persisted")

func _falls() -> void:
	var w := app.w
	var field := app.field
	var gaps := Vector3.ZERO
	for site in World.Campaign.GUARDIANS.size():
		w.station = site
		ready_range()
		w.time = 49.0
		w.elapsed = 483.0
		var e := target(World.Campaign.GUARDIANS[site],w.player+Vector3(5,0,2))
		e.tier = 2
		e.cycle = 2
		e.age = 41.0
		e.hp = 1
		e.state = World.Act.RECOVER
		if e.kind==World.Encounter.Kind.HOUND:
			World.Encounter._windup(w,e,World.Encounter.Art.POUNCE)
			e.wind = 0.745
			World.Encounter.Regents.Eclipse.jump(e)
		var gun := mount(Gun.WHEEL)
		gun.cooldown = 0
		gun.pos = w.anchor(0)
		gun.aim = gun.pos.direction_to(e.center())
		field.attach(w)
		var y: float = field.units[e].position.y
		var yaw: float = field.units[e].rotation.y
		w.step(DT,Vector3.ZERO)
		field.update(DT)
		if w.final_clock!=0.0 or not field.fall:
			check(false,"missing guardian outro %d"%site)
			continue
		gaps = gaps.max(Vector3(absf(field.fall._last_time-e.age),
			absf(field.fall.position.y-y),absf(angle_difference(yaw,field.fall.rotation.y))))
		for i in 6: w.step(DT,Vector3.ZERO)
		field.update(DT*6)
		check(is_equal_approx(field.fall._last_time,e.age+w.final_clock),"outro age %d"%site)
	print("FALL handoff seconds / height / heading ",gaps)
	check(gaps.length()<0.0001,"guardian handoff")

func _mix() -> void:
	var mix := app.sound
	mix.reset_run()
	mix.combat("warn",1.0)
	mix.combat("warn",13.0)
	mix.combat("hurt",1.0)
	var alerts := [mix.ends[16],mix.ends[17],mix.ends[27]]
	mix.combat("hit",7,0,-1,Vector3.LEFT*7,Gun.WHEEL)
	var beat := mix.mix_time
	for i in 60: mix.combat("hit",8,0,-1,Vector3.RIGHT,Gun.ARC)
	mix._process(0.068)
	mix.combat("hit",27,0,-1,Vector3.RIGHT,Gun.ARC)
	check(mix.layer_times.get("hit")==beat,"one impact per group")
	mix.combat("critical",33,0,-1,Vector3.RIGHT,Gun.RAIL)
	check(mix.layer_times.get("hit")==mix.mix_time,"critical attack")
	check(alerts.min()>beat and alerts==[mix.ends[16],mix.ends[17],mix.ends[27]],"protected warnings and damage")
	mix.mute(true)
	mix._process(0.125)
	mix.combat("hit",8,0,-1,Vector3.RIGHT,Gun.ARC)
	for voice in mix.STRIKES: check(mix.ends[voice]==0,"muted voice")
