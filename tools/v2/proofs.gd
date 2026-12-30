extends "magazine.gd"
## Same angle and distance for easy side-by-side shape comparison. The timer
## runs in exact simulation steps. Real frames are read only at chosen poses.
const KEY := [2,3,12,3,2,2,4,6,10,8]
var most := 0

func _study(kind: int, grade: int) -> void:
	var f := app.field
	var w := app.w
	ready_range()
	w.facing = Vector3(0.687,0,0.728).normalized()
	if "--front" in args: w.facing = Vector3(0.107,0,0.947).normalized()
	var mount_a := mount(kind)
	mount_a.rank = grade
	mount_a.pos = w.anchor(0)
	var ray := Vector3(1,0,-0.101).normalized()
	var at := mount_a.pos.slide(Vector3.UP)+ray*8.87
	var dummy := target(9,at)
	dummy.hp = 5000
	if kind==Gun.ARC:
		target(6,at+Vector3(1.09,0,-3.56))
		target(7,at+Vector3(-0.07,0,2.53))
	mount_a.aim = mount_a.pos.direction_to(dummy.center())
	f.attach(w)
	for i in 15: _step(DT,true)
	fire(mount_a,dummy)
	var moment: int = KEY[kind] if kind<KEY.size() else 4
	var label := String(World.Build.WEAPONS[kind][5])
	for i in 42:
		_step(DT,false)
		most = maxi(most,f.effects.brush.count)
		if f.effects.brush.overflow!=0: rc=1
		if i==moment or ("--more" in args and i in [0,1,3,6,8,11,17,23,31]):
			var p := w.player+Vector3(5.39,1.06,0.437)
			var scale := 8.33 if kind==Gun.FAN else 7.712
			await _camera("%s%d_%d"%[label,grade,i],p,scale,Vector3(0,7.0,7.75))
		if i==moment and "--play" in args:
			await _camera("%s%d_play"%[label,grade],w.player+Vector3.UP*0.73,f.DEFAULT_VIEW,f.EYE)
	await _frame(1)

func _run() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	app = Sample.new()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.ui.demo = true
	app.ui.visible = false
	app.rng.seed = 41037
	app.act("start")
	live = DisplayServer.get_name()!="headless" and "--no-shots" not in args
	var grade := 2 if "--gold" in args else 0
	for id in args:
		if id.is_valid_int():
			await _study(int(id),grade)
	print("PROOFS brush instances peak ",most," overflow ",app.field.effects.brush.overflow)
	quit(rc)
