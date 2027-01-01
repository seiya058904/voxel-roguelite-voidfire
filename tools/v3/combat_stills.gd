extends "../v2/review.gd"
## Staged poses for visual comparisons. All projectiles, marks, strikes and
## emissions come from the live world. These close-ups are not frame timings.
const Gun := World.Build.Gun
const Art := World.Encounter.Art
const STEP := 1.0/60.0

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.rng.seed = 41037
	app.ui.demo = true
	app.ui.visible = false
	app.act("start")
	var w := app.w
	if "--shield" in args:
		_prepare(5,Vector3(-3.61,0,3.82),[Gun.BOW])
		var hound := _foe(45,2.12,-3.1)
		hound.hp = hound.max_hp*World.Encounter.THRESHOLDS[0]
		hound.guard = 0.21
		var jelly := _foe(31,5.75,3.3)
		app.field.attach(w)
		World.Encounter._windup(w,hound,Art.FANGS)
		hound.wind = 0.79
		_cast(0,jelly)
		_tick(4)
		await _still("shield",Vector3(-0.25,1.14,0.48),13.2)
		quit(rc)
		return

	_prepare(1,Vector3(-4,0,2),[Gun.DRAGON,Gun.FROST])
	_foe(41,5.1,-2.5)
	var beetle := _foe(18,2.2,2.45)
	var ape := _foe(19,-4.6,-3.4)
	_foe(20,-6.86,-2.62)
	_foe(16,4.38,3.79)
	app.field.attach(w)
	_cast(0,beetle)
	_tick(7)
	_cast(1,ape)
	_tick(4)
	await _still("temper",Vector3(0,1.08,-0.16),13.25)

	_prepare(0,Vector3(-4.2,0,2.54),[Gun.RAIL])
	var crow := _foe(13,4.2,-1.78)
	_foe(6,7.5,3.75)
	_foe(8,-6.96,-1.35)
	app.field.attach(w)
	World.Encounter._windup(w,crow,Art.FEATHER)
	World.Encounter._strike(w,crow)
	_tick(49)
	_cast(0,crow)
	_tick(4)
	await _still("counter",Vector3(0.7,1.08,-0.64),13.1)

	_prepare(2,Vector3(-3.46,0,2.53),[Gun.THUNDER])
	var peacock := _foe(42,4.75,-2.26)
	peacock.tier = 1
	peacock.hp = 0.51*peacock.max_hp
	var mantis := _foe(22,3.26,3.6)
	_foe(21,6.16,4.46)
	app.field.attach(w)
	World.Encounter._windup(w,peacock,Art.LILIES)
	peacock.wind = 0.87
	_cast(0,mantis)
	_tick(14)
	await _still("lilies",Vector3(-0.55,0.85,0.82),15.3)
	quit(rc)

func _prepare(site: int,at: Vector3,guns: Array) -> void:
	var w := app.w
	w.station = site
	w.wave = 14
	w.start_wave()
	w.enemies.clear()
	w.gear.guns.clear()
	w.elapsed = 9.8
	w.player = at
	w.previous_player = at
	w.facing = Vector3(0.94,0,0.341).normalized()
	app.field.effects.rng.seed = 921
	for kind in guns: w.gear.guns.append(World.Build.Mount.new(kind))
	for i in guns.size():
		var gun := w.gear.guns[i]
		gun.pos = w.anchor(i)
		gun.cooldown = 999
		gun.rank = 2
		gun.charge = 1

func _foe(kind: int,x: float,z: float) -> World.Enemy:
	var e := app.w.summon(kind,Vector3(x,0,z))
	e.age = 3.0
	return e

func _cast(slot: int,e: World.Enemy) -> void:
	var w := app.w
	var gun := w.gear.guns[slot]
	gun.aim = gun.pos.direction_to(e.center())
	w.arsenal._shoot(w,w.gear,gun,e)
	gun.cooldown = 999

func _tick(count: int) -> void:
	var w := app.w
	for i in count:
		w.elapsed += STEP
		w.arsenal.step(w,STEP)
		w._hostiles(STEP)
		for e in w.enemies:
			e.age += STEP
			e.flash = maxf(0,e.flash-STEP*8.0)
		app.field.update(STEP)

func _still(label: String,focus: Vector3,size: float) -> void:
	var field := app.field
	field.market.set_process(false)
	field.camera.size = size
	field.camera.look_at_from_position(focus+field.EYE,focus)
	print(label," projectiles=",app.w.orbs.size()," pulses=",field.effects.pulses.size())
	await shot(label,2)
