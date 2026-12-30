extends "review.gd"
## Check the link between a real trigger and its rendered reference muzzle.
## Include vertical directions that an overhead target or a near miss can
## produce, plus left/right offsets of the alternating pistons.
const DT := 1.0/60.0
const Gun := World.Build.Gun
var first := 0.0
var first_flat := 0.0
var first_twin := 0.0
var face := 0.0
var count := 0
var drift := 0
var bad_basis := 0
var max_travel := 0.0
var vertical := 0
var first_light := 0.0
var emit_key := ""
var anchor := Vector3.ZERO
var max_lift := 0.0
var samples := 0

func _fire(key: String, from: Vector3, _to: Vector3, _strength: float) -> void:
	if emit_key==key:
		anchor = from
		samples += 1

func _probe(g: World.Build.Mount, aim: Vector3, slot: int) -> void:
	var field := app.field
	var w := app.w
	var twin := g.kind==Gun.TWIN
	var pivot := g.pivot(g.pos,aim)
	var lift := pivot-g.pos
	if lift.y<0 or lift.slide(Vector3.UP).length()>0.000001 or absf(aim.y)<0.1 and lift.y>0.0: rc=1
	max_lift = maxf(max_lift,lift.y)
	var pin: Vector3 = pivot+aim*(World.Build.MUZZLES[g.kind]*(0.92+0.06*g.rank))
	var way := Vector3.UP.cross(aim).normalized()
	if way.is_zero_approx(): way = Vector3.RIGHT
	if twin:
		# The second chamber alternates. The shot uses the selected tube.
		pin += way*(-0.194 if g.stroke%2==0 else 0.194)*(0.92+0.06*g.rank)
	g.aim = aim
	var e := w.enemies[slot]
	e.p = g.pos+aim*3.5
	e.p.y -= e.center().y-e.p.y
	e.hp = 100000
	e.max_hp = e.hp
	emit_key = {Gun.WHEEL:"round",Gun.ROCKET:"salvo",Gun.FAN:"scatter"}.get(g.kind,String(World.Build.WEAPONS[g.kind][5]))
	anchor = Vector3.INF
	w.arsenal._shoot(w,w.gear,g,e)
	if g.kind==Gun.ROCKET:
		var o := w.orbs.back() as World.Orb
		if o.p.distance_to(g.pos+aim*g.length())>0.00001 or o.visible_position().distance_to(anchor)>0.00001: rc=1
		o.time = 0.11
		if o.visible_position()!=o.p: rc=1
	w.elapsed += DT
	field._guns()
	var gun: Node3D = field.barrels[g]
	var actual: Vector3 = gun.muzzle()
	if twin:
		var side := -1 if g.stroke%2==1 else 1
		var slide: Node3D = gun._action if side<0 else gun._opposing
		actual = slide.to_global(Vector3(side*0.194,0,World.Build.MUZZLES[g.kind]))
	var err := actual.distance_to(pin)
	if anchor==Vector3.INF: print("missing ",emit_key)
	first_light = maxf(first_light,actual.distance_to(anchor))
	var deviation := gun.basis.z.normalized().angle_to(aim)
	var upright := absf(aim.y)>0.999
	vertical += int(upright)
	first = maxf(first,err)
	if twin: first_twin = maxf(first_twin,err)
	if not upright: first_flat = maxf(first_flat,err)
	face = maxf(face,deviation)
	drift += int(err>0.035)
	bad_basis += int(deviation>0.008)
	count += 1
	max_travel = maxf(max_travel,g.pos.distance_to(gun.position))
	if not gun.transform.is_finite() or gun.basis.determinant()<=0: rc = 1

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.ui.demo = true
	app.ui.visible = false
	app.act("start")
	var w := app.w
	w.fx.disconnect(app._effect)
	w.fx.connect(_fire)
	w.timer = 999
	w.enemies.clear()
	for i in 6: w.summon(0,w.player+Vector3.RIGHT*(i+3.5)).age = 0.7
	var directions := [Vector3.RIGHT, Vector3.BACK,Vector3(-0.61,0.11,0.78).normalized(),
		Vector3(0.51,-0.66,-0.14).normalized(), Vector3.UP,Vector3.DOWN,
		Vector3(0.001,1.0,0.01).normalized(),Vector3(0.03,-1.0,0.012).normalized()]
	for rank in 3:
		for k in range(0,World.Build.WEAPONS.size(),6):
			w.gear.guns.clear()
			for kind in range(k,mini(k+6,World.Build.WEAPONS.size())):
				var mount := World.Build.Mount.new(kind)
				mount.rank = rank
				w.gear.guns.append(mount)
			for i in w.gear.guns.size():
				w.gear.guns[i].pos = w.anchor(i)
			app.field._guns()
			for i in w.gear.guns.size():
				var g := w.gear.guns[i]
				for aim in directions:
					w.arsenal.reset()
					_probe(g,aim,i)
					w.orbs.clear()
			await _frame(1)
	print("BORES samples=%d vertical=%d max_error=%.6f nonvertical=%.6f twin=%.6f travel=%.6f drift=%d angle=%.6f stale=%d"%
		[count,vertical,first,first_flat,first_twin,max_travel,drift,face,bad_basis])
	print("FLASHES %d effect origins max error %.7f lift %.4f"%[samples,first_light,max_lift])
	if samples!=count or first_light>0.00002: rc = 1
	if "--baseline" not in args and (drift or bad_basis or first>0.035 or count!=directions.size()*3*World.Build.WEAPONS.size()): rc = 1
	quit(rc)
