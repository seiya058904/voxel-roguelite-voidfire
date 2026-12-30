extends "range.gd"
## Intercept the actual light batch before the GPU upload. Move the emitters
## while each shot is airborne, at four presentation rates. Exercise same-gun
## salvos as well as one of each weapon, without firing extra follow-up shots.
class TestFx extends "res://battle/effects.gd":
	var reading := false
	var observed: Array[Vector3] = []
	func _muzzle(q: Pulse,t: float,d: Vector3,color: Color) -> void:
		reading = true
		super(q,t,d,color)
		reading = false

	func _light(p: Vector3,axes: Basis,size: Vector2,c: Color,gain: float,shape: Profile,t := 0.0,inner := 0.0) -> void:
		if reading and shape==Profile.MUZZLE:
			observed.append(p)
		super(p,axes,size,c,gain,shape,t,inner)

var samples := 0
var absent := 0
var drift := 0
var worst := 0.0
var ground := 0.0
var which := 0
var fx := TestFx.new()

func _probe(g: World.Build.Mount) -> Vector3:
	var gun := app.field.barrels[g] as Main.Stage.Weapon
	var tip := gun.muzzle()
	if g.kind in [Gun.RAIL,Gun.FAN,Gun.ARC,Gun.MORTAR]:
		var z := gun._action.position.z-(0.049 if g.kind==Gun.RAIL else 0.0)
		tip += gun.global_basis.z*z
	if g.kind==Gun.TWIN:
		var slide := gun._action if g.stroke%2 else gun._opposing
		var x := -0.194 if g.stroke%2 else 0.194
		tip = slide.to_global(Vector3(x,0,World.Build.MUZZLES[g.kind]))
	return tip+gun.global_basis.z.normalized()*0.086

func _check(team: Array,rank: int,rate: int,walk: bool) -> void:
	var w := app.w
	var field := app.field
	ready_range()
	var dt := 1.0/rate
	var targets: Array[World.Enemy] = []
	for kind in team: mount(kind).rank = rank
	for i in team.size():
		var g := w.gear.guns[i]
		g.pos = w.anchor(i)
		var p := g.pos.slide(Vector3.UP)
		var to := w.player.direction_to(p)
		targets.append(target(9,p+to*5.9))
		g.aim = g.pos.direction_to(targets[i].center())
	field.attach(w)
	for i in team.size(): fire(w.gear.guns[i],targets[i])
	for step in ceili(0.19*rate):
		w.elapsed += dt
		if walk:
			w.player += Vector3(5,0,4)*dt
			for i in team.size():
				var g := w.gear.guns[i]
				g.previous = g.pos
				g.previous_aim = g.aim
				g.pos = w.anchor(i)
				g.aim = g.pos.direction_to(targets[i].center())
		field._guns(1,w.elapsed)
		fx.observed.clear()
		fx.draw_frame(w,dt,w.player)
		var points := fx.observed.duplicate()
		if step==0: absent+=absi(points.size()-team.size())
		for p in points:
			var best := INF
			var index := -1
			for g in w.gear.guns:
				var err := _probe(g).distance_to(p)
				if err<best:
					index = g.kind
					best = err
			if best>worst:
				worst = best
				which = index
			if not walk: ground = maxf(best,ground)
			drift += int(best>0.035)
			samples += 1
	fx.reset()
	if not fx.pulses.is_empty(): rc = 1

func _refire() -> void:
	ready_range()
	var w := app.w
	var field := app.field
	var g := mount(Gun.WHEEL)
	g.pos = w.anchor(0)
	var a := target(9,w.player+Vector3(5,0,1))
	var b := target(9,w.player+Vector3(-4,0,3))
	field.attach(w)
	fire(g,a)
	fire(g,b)
	w.elapsed += DT
	field._guns(1,w.elapsed)
	fx.observed.clear()
	fx.draw_frame(w,DT,w.player)
	var bullets := 0
	for q in fx.pulses:
		if q.mount==g: bullets += 1
	var flashes := fx.observed.size()
	if bullets!=2 or flashes!=1 or fx.observed[0].distance_to(_probe(g))>0.00002: rc=1
	fx.reset()
	fx._pulse("impact",Vector3.ZERO,Vector3.RIGHT,0.1,1.0)
	if fx.pulses[0].mount or fx.pulses[0].trigger!=0: rc=1
	fx._debris(Vector3.ZERO,Vector3.UP,0.1,Color.WHITE,0.12,0.0,false,false,true)
	var particle := fx.particles[0]
	fx.reset()
	fx._debris(Vector3.ZERO,Vector3.UP,0.1,Color.WHITE,0.12)
	if particle!=fx.particles[0] or particle.vapor: rc=1
	fx.reset()
	print("REFIRE tracks=",bullets," live_flashes=",flashes," reused_pulse_and_particle=",rc==0)

func _run() -> void:
	app = Sample.new()
	app.field.effects.free()
	app.field.effects = fx
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.ui.demo = true
	app.ui.visible = false
	app.act("start")
	for rate in [20,30,60,120]:
		for rank in 3:
			for walk in [false,true]:
				for kind in range(0,World.Build.WEAPONS.size(),6):
					_check(range(kind,mini(kind+6,World.Build.WEAPONS.size())),rank,rate,walk)
				for gun in [Gun.FAN,Gun.TWIN,Gun.RAIL]:
					_check([gun,gun,gun,gun,gun,gun],rank,rate,walk)
				await _frame(1)
	print("SOCKETS observed=%d first_missing=%d drift=%d stationary=%.6f max=%.6f id=%d"%[samples,absent,drift,ground,worst,which])
	if "--baseline" not in args and (absent or samples<6100 or worst>0.00002): rc=1
	if "--baseline" not in args: _refire()
	quit(rc)
