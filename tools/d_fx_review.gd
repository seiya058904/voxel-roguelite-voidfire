extends SceneTree
## Posed in-engine detail views. The models, locked casts, particle batches
## and illumination come from the game. These are not campaign captures.
const World := preload("res://battle/world.gd")
const Stage := preload("res://battle/stage.gd")
const Gun := preload("res://art/weapon.gd")
const Fight := World.Encounter
const DT := 1.0/60
var stage: Stage
var folder := ProjectSettings.globalize_path("res://../output/d-fx")
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _capture(label: String, at: Vector3, scale: float, eye := Stage.EYE) -> void:
	stage.camera.size = scale
	stage.camera.look_at_from_position(at+eye,at)
	stage.effects.draw_frame(stage.w,0)
	stage.market.set_process(false)
	for i in 5:
		await RenderingServer.frame_post_draw
	var path := folder.path_join(label+".webp")
	var result := root.get_texture().get_image().save_webp(path,true,0.95)
	failed = failed or result!=OK
	print("Detail ",label," saved=",result==OK)

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	stage = Stage.new()
	root.add_child(stage)
	var w := World.new(41037)
	w.player = Vector3.BACK*13
	stage.attach(w)
	var rigs: Array[Gun] = []
	for kind in World.Build.WEAPONS:
		var gun := Gun.new(kind)
		rigs.append(gun)
		stage.root.add_child(gun)
		gun.position = Vector3((kind%5-2)*2.57,1.17,-3.0+kind/5*4.2)
		gun.basis = Basis(Vector3.RIGHT,0.16)*Basis(Vector3.UP,1.02)
	for rank in 3:
		for gun in rigs:
			gun.set_rank(rank)
			gun.pose(0.74,0.0,0.91)
		await _capture("rank-%d"%(rank+1),Vector3(0,1.29,-0.86),7.54,Vector3(0,13,20))
	var ridge := Vector3.FORWARD*11.5
	w = World.new(41037)
	w.player = Vector3.BACK*12
	for kind in Fight.NAMES.size():
		var x := [-9.2,-7.13,-5.11,-10.29,-3.03,-1.02,1.01,3.14,5.17,7.21,9.08,-5.68,9.78,2.69]
		var p := ridge+Vector3(x[kind],0,0 if Fight.is_elite(kind) else 4.87)
		var foe := w.summon(kind,p)
		foe.age = 2.37+0.089*kind
		foe.dir = Vector3(-0.33,0,1).normalized()
	stage.attach(w)
	for model in stage.barrels.values():
		model.hide()
	await _capture("patrol",ridge+Vector3(0,2.14,0.62),14.71,Vector3(0,11.78,21))
	for i in 4:
		var tier := mini(i,2)
		w = World.new(41037)
		w.wave = 14
		w.player = ridge+Vector3(1.54,0,6.72) if i<3 else ridge+Vector3(0,0,-4.1)
		var boss := w.summon(Fight.FINAL,ridge)
		boss.age = 2.79
		boss.tier = tier
		boss.hp *= [0.86,0.48,0.24][tier]
		Fight._windup(w,boss,[Fight.Art.SEAL,Fight.Art.CORONA,Fight.Art.FEATHER,Fight.Art.CORONA][i])
		for j in 48:
			Fight.ai(w,boss,DT)
		stage.attach(w)
		for model in stage.barrels.values():
			model.hide()
		stage.market.sunset(tier,1.0)
		await _capture("solar-%d"%(i+1),ridge+Vector3(0,1.24,0.24),14.84,Vector3(0,14.85,22))
		if i==2:
			stage.effects.emit("break",boss.center(),Vector3.FORWARD,Fight.FINAL)
			boss.hp = 0
			w.enemies.clear()
			w.boss = null
			w.elapsed = boss.age
			for j in 18:
				w.final_clock = (j+1)*DT
				stage.update(DT)
			await _capture("sunbreak",ridge+Vector3(0,2.65,0.23),17.72,Vector3(0,14.85,22))
	w = World.new(41037)
	w.player = Vector3.ZERO
	stage.attach(w)
	for model in stage.barrels.values():
		model.hide()
	var labels := ["rail","scatter","laser","arc","frost","gravity"]
	for i in labels.size():
		var dir := Vector3.BACK.rotated(Vector3.UP,TAU*i/6+0.21)
		var origin := w.player+dir*2.33+Vector3.UP*1.03
		var end := w.player+dir*8.99+Vector3.UP*0.63
		stage.effects.emit(labels[i],origin,end,[2.0,2.0,0.88,2.0,2.56,3.78][i],2)
		stage.effects.emit("critical",end,dir,38)
	for j in 4:
		stage.effects.draw_frame(w,DT)
	await _capture("discharge",Vector3.UP*0.73,17.21)
	quit(int(failed))
