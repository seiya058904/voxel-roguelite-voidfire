extends "range.gd"
## Stage the actual models, shadows and effects at repeatable inspection distances.
const Fight := World.Encounter
const K := Fight.Kind

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.rng.seed = 41037
	app.ui.demo = true
	app.ui.visible = false
	app.act("start")
	await _frame(15)
	app.set_process(false)
	var kinds: Array[int] = []
	for arg in args:
		if arg.is_valid_int(): kinds.append(int(arg))
	if kinds.is_empty(): kinds.assign(K.values())
	for offset in range(0,kinds.size(),5):
		var group := kinds.slice(offset,offset+5)
		ready_range()
		var w := app.w
		var field := app.field
		mount(0).pos = w.anchor(0)
		var focus := w.player+Vector3.FORWARD*5
		for i in group.size():
			var k: int = group[i]
			var p := focus+Vector3((i-0.5*(group.size()-1))*2.35,0,0.378*(i%2))
			var v := target(k,p)
			v.dir = Vector3(-0.289,0,1.0).normalized()
		field.attach(w)
		field.market.set_process(false)
		for j in 3:
			w.elapsed += 0.33
			for v in w.enemies:
				v.age += 0.33
				v.wind = 0.856 if j==1 else 0.0
				if v.kind==K.FERRET:
					v.wind = 0.0
					v.momentum = [0.0,0.32,1.0][j]
			field.update(DT)
			field.market.set_process(false)
			field.camera.size = 7.01
			field.camera.look_at_from_position(focus+Vector3(-2.51,4.11,11),focus+Vector3.UP*0.926)
			await shot("group%d_%d"%[group[0],j],5)
	for k in kinds:
		if "--act%d"%k in args:
			await scene(k)
	print("CAST ",kinds.size()," ", "PASS" if rc==0 else "FAIL")
	quit(rc)

func scene(k: int) -> void:
	ready_range()
	var w := app.w
	var field := app.field
	mount(0).pos = w.anchor(0)
	var dist := 2.1 if k==K.TOP else (3.68 if k==K.MANTIS else 5.3)
	var focus := w.player+Vector3.FORWARD*dist
	var origin := w.player
	var v := target(k,focus)
	v.cd = 0
	w.invincible = 10
	if k in [K.FROG,K.CRANE]:
		for i in 3:
			var e := target(i,focus+Vector3.RIGHT.rotated(Vector3.UP,i*1.61)*2.42)
			e.hp = 329
	if k==K.SANDS:
		v.cycle = 1
		v.echo = w.player+Vector3(-3.8,0,-4.0)
	field.attach(w)
	var index := 0
	for j in 145:
		w.elapsed += DT
		Fight.ai(w,v,DT)
		if k==K.APE and v.wind>0.206:
			w.player = w.player.move_toward(origin+Vector3.RIGHT*4,DT*7.1)
		field.update(DT)
		var capture := (index==0 and v.wind>0.647) or (index==1 and v.wind==0)
		if not capture: continue
		if index==1:
			for i in 5:
				w.elapsed += DT
				Fight.ai(w,v,DT)
				w._hostiles(DT)
				field.update(DT)
		field.camera.size = 15.3
		var at := origin.lerp(focus,0.472)+Vector3.UP*0.314
		field.camera.look_at_from_position(at+field.EYE,at)
		field.market.set_process(false)
		await shot("attack%d_%d"%[k,index],4)
		index += 1
		if index==2: break
	if index<2:
		rc = 1
		print("FAIL no two stages for ",k)
