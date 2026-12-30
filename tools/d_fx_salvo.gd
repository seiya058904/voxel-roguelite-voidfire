extends SceneTree
## Posed in-engine firing range. Six manually assigned locks fire via
## Arsenal._shoot. High-HP dummies preserve the silhouettes at impact.
## This is neither a campaign screenshot nor a performance measurement.
const World := preload("res://battle/world.gd")
const Stage := preload("res://battle/stage.gd")
const Gun := World.Build.Gun
const DT := 1.0/60.0
const LOADOUT := [Gun.BLADE,Gun.FAN,Gun.FROST,Gun.ARC,Gun.WHEEL,Gun.RAIL]
var stage: Stage
var folder := ProjectSettings.globalize_path("res://../output/d-fx")
var failed := false

func _check(value: bool, label: String) -> void:
	if not value:
		failed = true
		push_error(label)

func _check_reuse() -> void:
	var fx := Stage.Effects.new()
	root.add_child(fx)
	var w := World.new(41037)
	var a := Vector3.UP
	var b := a+Vector3.RIGHT*8.0
	for fps: int in [20,30,60,120]:
		fx.reset()
		var dt := 1.0/fps
		fx.draw_frame(w,dt)
		var player_cubes := fx.count
		for kind: int in World.Build.WEAPONS:
			for rank in 3:
				fx.reset()
				var sim := World.new(41037)
				var g := World.Build.Mount.new(kind)
				g.pos = a
				g.rank = rank
				var e := _target(sim,3,b.slide(Vector3.UP)-sim.player)
				g.aim = a.direction_to(e.center())
				var dispatch := func(key,p,q,value): fx.emit(key,p,q,value,sim.arsenal.firing_rank)
				sim.fx.connect(dispatch)
				sim.arsenal._shoot(sim,sim.gear,g,e)
				sim.arsenal._discs(sim,DT)
				sim.fx.disconnect(dispatch)
				fx.draw_frame(sim,dt)
				var shot := fx.pulses.front() as Stage.Effects.Pulse
				_check(shot!=null and shot.life>=shot.full-Stage.Effects.FIRST_FRAME and
						fx.glints>0 and fx.count>player_cubes,
						"empty first frame for %d / %d at %d Hz"%[kind,rank,fps])
		fx.reset()
		var start := a
		for i in 16:
			var tip := start+Vector3.RIGHT*0.41
			fx.emit("spin",start,tip,2)
			start = tip
			# Simulate multiple physics steps between two rendered frames.
			if i%2==0:
				continue
			fx.draw_frame(w,dt)
			_check(fx.disc_heads.size()==1 and fx.disc_heads.has(tip),"stale saw at %d Hz"%fps)
			# A fully modelled cutter and five wake spokes, once per head.
			_check(fx.cutters.visible_instance_count==1 and fx.discs==1 and
				fx.count==player_cubes+fx.pulses.size()+5,"saw omitted or duplicated at %d Hz"%fps)
			_check(fx.glints==2,"missing crescent at %d Hz"%fps)
		fx.draw_frame(w,1.0)
		_check(fx.disc_heads.is_empty() and fx.pulses.is_empty(),"orphan saw")
	fx.emit("scatter",a,b,2,2)
	var cases := 0
	for p in fx.particles:
		if p.casing:
			cases += 1
	_check(cases==2,"paired brass")
	fx.reset()
	for i in Stage.Effects.FULL_DEBRIS:
		fx._debris(a,Vector3.ZERO,0.08,Color.WHITE,0.19)
	for p in fx.particles:
		if p.casing:
			_check(false,"recycled particle retained its shell")
			break
	for i in Stage.Effects.MAX_PULSES+17:
		fx.emit("spin",a+Vector3.FORWARD*i,b+Vector3.FORWARD*i,2)
	_check(fx.disc_heads.size()==Stage.Effects.MAX_PULSES,"saw spill under saturation")
	fx.draw_frame(w,DT)
	_check(fx.cutters.visible_instance_count==Stage.Effects.MAX_PULSES,"saw batch undersized")
	fx.reset()
	_check(fx.disc_heads.is_empty() and not fx.cutters.visible_instance_count,"saw carried into the next run")
	fx.free()
	print("D_SALVO ",World.Build.WEAPONS.size()," guns x 3 ranks, 20, 30, 60, 120 Hz and pool reset ", "FAILED" if failed else "OK")

func _initialize() -> void:
	_run.call_deferred()

func _capture(label: String, scale: float) -> void:
	stage.camera.size = scale
	var at := stage.w.player+Vector3.UP*0.86
	stage.camera.look_at_from_position(at+Stage.EYE,at)
	stage.market.set_process(false)
	for i in 4:
		await RenderingServer.frame_post_draw
	var path := folder.path_join(label+".webp")
	var code := root.get_texture().get_image().save_webp(path,true,0.95)
	failed = failed or code!=OK
	print(label," cubes=",stage.effects.count," quads=",stage.effects.glints," saved=",code==OK)

func _target(w: World, kind: int, offset: Vector3) -> World.Enemy:
	var e := w.summon(kind,w.player+offset)
	e.age = 2.58
	e.dir = -offset.normalized()
	e.hp = 210
	e.max_hp = 210
	return e

func _on_fx(key: String, a: Vector3, b: Vector3, power: float) -> void:
	var rank := stage.w.arsenal.firing_rank
	stage.effects.emit(key,a,b,power,rank)
	stage.accent(key,a,b,power,rank)

func _pose(rank: int, hazards := false) -> void:
	var w := World.new(41037)
	w.player = Vector3.FORWARD*7.5
	w.facing = Vector3.BACK
	w.gear.guns.clear()
	for kind in LOADOUT:
		var g := World.Build.Mount.new(kind)
		g.rank = rank
		w.gear.guns.append(g)
	var targets: Array[World.Enemy] = []
	for i in LOADOUT.size():
		var g := w.gear.guns[i]
		g.pos = w.anchor(i)
		var dir := (g.pos-w.player).slide(Vector3.UP).normalized()
		var e := _target(w,[5,1,0,6,8,3][i],dir*(10.5 if i%3==0 else 9.34))
		g.aim = g.pos.direction_to(e.center())
		g.charge = 1.0
		targets.append(e)
	_target(w,0,Vector3(-9.75,0,-2.5))
	_target(w,2,Vector3(-12.11,0,-3.53))
	_target(w,3,Vector3(-11.91,0,2.4))
	if hazards:
		# Draw active red locks from the same lane geometry used by AI.
		# Charge them before the salvo to test overlap at full brilliance.
		for offset in [Vector3(-0.36,0,-6.0),Vector3(1.23,0,5.71),Vector3(5.74,0,-1.27)]:
			var dash := _target(w,1,offset)
			World.Encounter._windup(w,dash,World.Encounter.Art.DASH)
			for frame in 24:
				World.Encounter.ai(w,dash,DT)
	stage.attach(w)
	w.fx.connect(_on_fx)
	for i in LOADOUT.size():
		w.arsenal._shoot(w,w.gear,w.gear.guns[i],targets[i])
	for j in 16:
		w.arsenal._discs(w,DT)
		w.arsenal._fields(w,DT)
		w.arsenal._missiles(w,DT)
		w.elapsed += DT
		for e in w.enemies:
			e.flash = maxf(0.0,e.flash-DT*8.1)
		for g in w.gear.guns:
			g.recoil = maxf(0.0,g.recoil-DT*(11.0 if g.kind==Gun.WHEEL else 5.4))
			g.pos = w.anchor(w.gear.guns.find(g))
		stage.update(DT)
		if hazards:
			if j==2:
				await _capture("salvo-danger",Stage.CLOSE_VIEW)
			if j==3:
				await _capture("salvo-default",Stage.DEFAULT_VIEW)
			continue
		if j in [1,3,6,15]:
			await _capture("salvo-%d-%02d"%[rank+1,j+1],14.8)
		if j==2:
			await _capture("salvo-%d-macro"%(rank+1),9.18)
	w.fx.disconnect(_on_fx)

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		_check_reuse()
		quit(int(failed))
		return
	DirAccess.make_dir_recursive_absolute(folder)
	stage = Stage.new()
	root.add_child(stage)
	for rank in [0,2]:
		await _pose(rank)
	await _pose(2,true)
	quit(int(failed))
