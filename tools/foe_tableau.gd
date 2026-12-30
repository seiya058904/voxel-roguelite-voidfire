extends SceneTree
## Desktop renderer only. Diagnostic camera and isolated creatures. These are
## posed in-game models and actual locked attacks, not campaign stills.
const World := preload("res://battle/world.gd")
const Stage := preload("res://battle/stage.gd")
const Fight := preload("res://battle/encounter.gd")
const DT := 1.0/60.0
var stage: Stage
var failed := false

func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Use the desktop renderer for foe_tableau.gd")
		quit(1)
		return
	call_deferred("_run")

func _capture(label: String,at: Vector3,eye: Vector3,size: float) -> void:
	stage.camera.size = size
	stage.camera.look_at_from_position(at+eye,at)
	for i in 6:
		await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../output/")
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("foe-c-%s.png"%label)
	var result := root.get_texture().get_image().save_png(path)
	failed = failed or result!=OK
	print("Tableau ",label," saved=",result==OK," path=",path)

func _creature(w: World,kind: int,pos: Vector3) -> World.Enemy:
	var e := w.summon(kind,pos)
	e.age = 1.58 + kind*0.049
	e.dir = Vector3(-pos.x*0.046-0.27,0,1.0).normalized()
	return e

func _run() -> void:
	stage = Stage.new()
	root.add_child(stage)
	var ridge := Vector3.FORWARD*(World.ARENA.y*0.5-9.9)
	var w := World.new(41037)
	w.player = Vector3.BACK*12
	for i in 4:
		_creature(w,[3,11,13,12][i],ridge+Vector3([-8.43,-3.79,3.17,9.56][i],0,0))
	for i in 10:
		_creature(w,i if i<3 else i+1,ridge+Vector3((i-4.5)*2.13,0,4.28))
	stage.attach(w)
	stage.market.set_process(false)
	for model in stage.barrels.values(): model.hide()
	await _capture("patrol",ridge+Vector3(0,1.63,0.24),Vector3(0,13.6,23),14.1)
	for tier in 3:
		w = World.new(41037)
		w.wave = 14
		w.player = ridge + Vector3(1.6,0,6.8)
		var e := _creature(w,Fight.FINAL,ridge)
		e.cd = 0.0
		e.tier = tier
		e.hp = e.max_hp * [0.85,0.48,0.24][tier]
		Fight.ai(w,e,DT)
		while e.state==World.Act.WIND and e.wind < 0.79:
			Fight.ai(w,e,DT)
		stage.attach(w)
		stage.market.set_process(false)
		for m in stage.barrels.values(): m.hide()
		await _capture("tier%d"%tier,ridge+Vector3(0,1.55,1.73),Vector3(0,14.9,22),12.38)
		if tier==2:
			for i in 52:
				Fight.ai(w,e,DT)
				w._hostiles(DT)
				stage.update(DT)
			await _capture("feathers",ridge+Vector3(0,1.55,1.73),Vector3(0,14.9,22),12.38)
	quit(int(failed))
