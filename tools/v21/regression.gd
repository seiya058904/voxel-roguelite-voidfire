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
	# Verify separation grid clamping under extreme out-of-bounds knockback.
	app.act("start")
	var far_foe := app.w.summon(0,Vector3(999.0,0.0,-999.0))
	far_foe.p = Vector3(999.0,0.0,-999.0)
	app.w._separate()
	check(app.w.enemies.has(far_foe),"oob separate safe")
	# Verify multi-orb last-shield consumption does not index empty shields.
	app.w.arsenal.elements.shields.clear()
	var sh := Sample.World.Arsenal.Elements.Field.new(app.w.gear.guns[0],app.w.player,Vector3.RIGHT,10.0)
	sh.tick = 1
	app.w.arsenal.elements.shields.append(sh)
	for oi in 2:
		var orb := Sample.World.Orb.new()
		orb.hostile = true
		orb.p = app.w.player+Vector3(0.4+0.1*oi,0.76,0.0)
		orb.v = Vector3(-1.0,0.0,0.0)
		app.w.orbs.append(orb)
	app.w._hostiles(1.0/60.0)
	check(app.w.arsenal.elements.shields.is_empty(),"shield consumed safely")
	# Verify MultiMesh capacity bounds guards on fire, inductor and discharge batches.
	var fx := app.field.effects
	fx.reset()
	for i in fx.MAX_PULSES+12:
		fx.fire.crown(Vector3.ZERO,Basis.IDENTITY,1.0,0.2,0,false)
		fx.fire.crack(Vector3.ZERO,Basis.IDENTITY,1.0,0.2)
		fx.fire.splinters(Vector3.ZERO,Basis.IDENTITY,1.0,0.2,0,Color.WHITE)
	check(fx.fire.count==fx.MAX_PULSES and fx.fire.cracks==fx.MAX_PULSES and fx.fire.impacts==fx.MAX_PULSES,"combustion bounds")
	for i in fx.MAX_LIGHTS_TECH+8:
		fx._light(Vector3.ZERO,Basis.IDENTITY,Vector2.ONE,Color.WHITE,1.0,fx.Profile.FIRE)
	check(fx.glints_tech==fx.MAX_LIGHTS_TECH,"tech glow bounds")
	fx.reset()
	for i in fx.MAX_LIGHTS_DISTRICT+8:
		fx._light(Vector3.ZERO,Basis.IDENTITY,Vector2.ONE,Color.WHITE,1.0,fx.Profile.TOLL)
	check(fx.glints_district==fx.MAX_LIGHTS_DISTRICT,"district glow bounds")
	# Verify Brush flat/HELIX split and zero-leak disposal before _ready().
	var loose_brush := preload("res://art/strokes.gd").new()
	loose_brush.free()
	fx.brush.begin(Basis.IDENTITY,Vector3.ZERO)
	fx.brush.stamp(fx.Mark.SPARK,Vector3.ZERO,Basis.IDENTITY,1.0,0.2,Color.WHITE,0.8)
	fx.brush.stamp(fx.Mark.HELIX,Vector3.ZERO,Basis.IDENTITY,1.0,0.2,Color.WHITE,0.8)
	fx.brush.end()
	check(fx.brush.flat_count==1 and fx.brush.helix_count==1 and fx.brush.count==2,"brush helix split")
	# Verify Advice.escape respects locked danger zones cleanly (with & without Pendulum).
	var esc_w := Sample.World.new(41037,0,3)
	esc_w.start_wave()
	var dz_foe := esc_w.summon(Sample.World.Encounter.Kind.RAY,esc_w.player+Vector3(3.0,0.0,0.0))
	dz_foe.state = Sample.World.Act.WIND
	dz_foe.delay = 1.0
	dz_foe.wind = 0.2
	dz_foe.zones = [Sample.World.Encounter.Zone.new(Sample.World.Encounter.Form.DISK,esc_w.player,esc_w.player,2.5)]
	var esc_dir := preload("res://ui/advice.gd").escape(esc_w)
	check(not esc_dir.is_zero_approx(),"escape finds exit")
	esc_w.gear.modules[Sample.World.Build.Chip.PENDULUM] = 1
	var esc_pend := preload("res://ui/advice.gd").escape(esc_w)
	check(not esc_pend.is_zero_approx(),"escape finds exit under pendulum")
	await _frame()
	print("REGRESSION ", "PASS" if rc==0 else "FAIL")
	quit(rc)
