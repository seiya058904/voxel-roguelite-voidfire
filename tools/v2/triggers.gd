extends "range.gd"
## Inspect real module triggers with stable targets. Run the input suite separately.
const Chip := World.Chip

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.ui.demo = true
	app.rng.seed = 41037
	app.act("start")
	await _frame(18)
	var w := app.w
	var field := app.field
	var b := w.gear
	b.needed = 100
	b.xp = 65
	b.level = 8
	b.coins = 61
	b.kills = 233
	app.set_process(false)
	for id in [Chip.PARASOL,Chip.GOURD,Chip.LION,Chip.SKATES,Chip.TRIPOD,Chip.DIE,Chip.QUIVER,
		Chip.DRUM,Chip.FESTIVAL,Chip.PENDULUM,Chip.SWALLOW]:
		b._install(id)
	for i in 3:
		ready_range()
		mount(1).pos = w.anchor(0)
		var point := w.player+Vector3.RIGHT*2.88
		var first := target(0,point)
		for n in 13:
			target(n%3, w.player+Vector3.RIGHT.rotated(Vector3.UP,0.547+n*0.45)*(3.44+0.937*(n%3)))
		field.attach(w)
		app.ui.wave_blink = 0
		w.invincible = 0
		w.boosts.gust = 0.85
		w.boosts.idle = 0.5
		w.boosts.sprint = 0.63
		w.boosts.beat = 0.41
		b.hp = 5
		var orb := World.Orb.new()
		orb.p = w.player+Vector3(-2.71,0.856,1.17)
		orb.v = orb.p.direction_to(w.player)*8.64
		orb.hostile = true
		w.orbs.append(orb)
		match i:
			0: w._hurt(2,point,0)
			1:
				w.boosts.protected_once = true
				w._hurt(2,point,0)
			2:
				w.boosts.combo = 19
				w.boosts.arrows = 6
				w.boosts.misses = 4
				first.hp = 1
				w._hit(first,17.5,Vector3.RIGHT,0.3,0)
		advance_range([8,9,4][i])
		field.camera.size = 15
		var at := w.player+Vector3.UP*0.72
		field.camera.look_at_from_position(at+field.EYE,at)
		await shot(["parasol","lionfrost","petal"][i],4)
		var vital := app.ui.recent.filter(func(hit): return hit.vital)
		if i==0 and (vital.size()!=1 or vital[0].text!="抵挡"):
			rc = 1
		if i==1 and (vital.size()!=2 or vital[0].text!="-2" or vital[1].text!="+3" or vital[0].shift>=vital[1].shift):
			rc = 1
		app.ui.recent.clear()
		app.ui.hurt = 0
		app.ui.wave_blink = 0
	print("TRIGGERS ", "PASS" if not rc else "FAIL")
	quit(rc)
