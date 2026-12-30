extends "review.gd"
## Art review only. Uses real rigs, dispatch, mixer and damage. A staged target
## layout and stop-frame camera make exact before/after comparisons possible.
const Gun := World.Build.Gun
const DT := 1.0/60.0
const MOMENT := [3,4,13,7,16,19,8,8, 8,4,14,13,14,23,19,9, 12,19,18,16,16,21,38,13]

func _run() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.rng.seed = 41037
	app.ui.demo = true
	app.ui.visible = false
	app.act("start")
	await _frame(14)
	app.set_process(false)
	var list := []
	for value in args:
		if value.is_valid_int():
			list.append(value.to_int())
	if list.is_empty():
		for i in range(10,18):
			list.append(i)
	for i in list:
		await single(i)
	if "--salvo" in args:
		await salvo(list)
	quit(rc)

func target(k: int,p: Vector3) -> World.Enemy:
	var w := app.w
	var enemy := w.summon(k,p)
	enemy.age = 3.0
	enemy.dir = p.direction_to(w.player)
	enemy.hp = 1200.0
	enemy.max_hp = enemy.hp
	return enemy

func mount(id: int) -> World.Build.Mount:
	var g := World.Build.Mount.new(id)
	g.rank = 2
	g.charge = 1.0
	g.cooldown = 999
	app.w.gear.guns.append(g)
	return g

func fire(g: World.Build.Mount,e: World.Enemy) -> void:
	var w := app.w
	g.aim = g.pos.direction_to(e.center())
	w.arsenal._shoot(w,w.gear,g,e)
	g.cooldown = 999

func ready_range() -> void:
	var w := app.w
	w.start_wave()
	w.enemies.clear()
	w.gear.guns.clear()
	w.facing = Vector3(0.909,0,0.3)
	w.time = 2.8
	w.elapsed = 9.8
	app.field.effects.rng.seed = 921

func advance_range(ticks: int) -> void:
	var w := app.w
	for j in ticks:
		w.arsenal.step(w,DT)
		w.elapsed += DT
		for e in w.enemies:
			e.age += DT
			e.flash = maxf(0,e.flash-DT*8.0)
		app.field.update(DT)
	app.field.market.set_process(false)

func single(id: int) -> void:
	ready_range()
	var w := app.w
	var field := app.field
	var g := mount(id)
	g.pos = w.anchor(0)
	var dir := Vector3(0.958,0,-0.284).normalized()
	var at := g.pos.slide(Vector3.UP)+dir*5.1
	var focus := target(9,at)
	target(6,at+dir*1.95)
	target(1,at-dir*1.8)
	target(8,at+Vector3(1.71,0,1.91))
	target(4,at+Vector3(-1.14,0,-1.697))
	target(5,at+Vector3(-1.52,0,1.37))
	target(7,at+Vector3(-2.81,0,-2.39))
	if id==Gun.LAMP:
		for j in 3:
			var cell := World.Cell.new()
			cell.p = at+Vector3(-0.731,0,1.15)*(j+1)
			cell.amount = 1
			w.cells.append(cell)
	if id==Gun.MINE:
		focus.p = Vector3.RIGHT*12.5+w.player
	field.attach(w)
	fire(g,focus)
	if id==Gun.MINE:
		focus.p = w.player+Vector3.RIGHT*16
	var ticks := 6
	if id>=Gun.TWIN and id-Gun.TWIN<MOMENT.size():
		ticks = MOMENT[id-Gun.TWIN]
	if id==Gun.AEGIS:
		var o := World.Orb.new()
		o.p = w.player+dir*2.71+Vector3.UP*0.716
		o.v = -dir*8
		o.hostile = true
		w.orbs.append(o)
		advance_range(6)
		w._hostiles(DT)
		advance_range(ticks-6)
	else:
		advance_range(ticks)
	field.camera.size = 14.5
	var center := w.player.lerp(at,0.547)+Vector3.UP*0.63
	field.camera.look_at_from_position(center+field.EYE,center)
	await shot(World.Build.WEAPONS[id][5],4)

func salvo(list: Array) -> void:
	ready_range()
	var w := app.w
	for i in World.Build.CAPACITY:
		mount(list[i%list.size()])
	var locks := []
	for i in w.gear.guns.size():
		var gun := w.gear.guns[i]
		gun.pos = w.anchor(i)
		var direction := (gun.pos-w.player).slide(Vector3.UP).normalized()
		var at := gun.pos.slide(Vector3.UP)+direction*5.48
		locks.append(target([5,1,9,6,8,3][i],at))
		target(0,at+direction*1.45)
		target(4,at+Vector3(1.31,0,-1.17))
		target(7,at+Vector3(-1.52,0,1.72))
	app.field.attach(w)
	for i in locks.size():
		fire(w.gear.guns[i],locks[i])
	advance_range(5)
	app.field.camera.size = 27.6
	await shot("salvo",4)
	advance_range(12)
	app.field.camera.size = 27.6
	await shot("salvo2",4)
