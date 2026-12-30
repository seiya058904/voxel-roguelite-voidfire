extends "range.gd"
## Stop the simulation at the point of contact and in the interval before release.
const Chip := World.Chip
const SETUPS := [
	[Gun.FORT,Chip.KEEP,17,"bastion"],
	[Gun.KITE,Chip.CRANE,12,"paper"],
	[Gun.CLOCK,Chip.ECLIPSE,28,"sundial"],
	[Gun.CLOCK,Chip.ECLIPSE,41,"eclipse"],
	[Gun.LOOM,Chip.NEEDLE,12,"stitch"],
	[Gun.MORTAR,Chip.COALS,45,"hearth"],
	[Gun.ARC,Chip.CAPACITOR,18,"stored"]
]

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.rng.seed = 41037
	app.ui.demo = true
	app.ui.visible = false
	app.act("start")
	await _frame(16)
	app.set_process(false)
	var w := app.w
	var field := app.field
	for cfg in SETUPS:
		ready_range()
		w.gear.modules.fill(0)
		var g := mount(cfg[0])
		if not w.gear.allowed(cfg[1]):
			rc = 1
		w.gear._install(cfg[1])
		g.pos = w.anchor(0)
		var point := w.player+Vector3(4.31,0,-1.17)
		var v := target(9,point)
		for i in 7:
			var d := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7.0)
			target([4,0,5,8,7,1,6][i],point+d*(2.69+i%2*0.54))
		field.attach(w)
		fire(g,v)
		advance_range(cfg[2])
		var links := w.arsenal.links
		var pulses := field.effects.pulses
		var visible := false
		match cfg[1]:
			Chip.CAPACITOR:
				visible = v.conduct_until>w.elapsed
			Chip.NEEDLE:
				visible = not links.ties.is_empty()
			Chip.ECLIPSE,Chip.KEEP:
				visible = not links.active.is_empty() or pulses.any(func(q): return q.kind==cfg[3])
			_:
				visible = not links.active.is_empty()
		if not visible:
			print("FAIL hidden link ",cfg[3])
			rc = 1
		field.camera.size = 15
		var at := w.player.lerp(point,0.53)+Vector3.UP*0.87
		field.camera.look_at_from_position(at+field.EYE,at)
		await shot(cfg[3],4)
	print("ATTACHMENTS ", "PASS" if not rc else "FAIL")
	quit(rc)
