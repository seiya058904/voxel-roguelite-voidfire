extends "range.gd"
## Each champion commits both attacks with the real 60 Hz combat controller.
## Disable spawning and firing to isolate silhouette and telegraph readability.
const E := World.Encounter
const K := E.Kind
var samples := 0

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.rng.seed = 41037
	app.ui.demo = true
	app.ui.visible = false
	app.act("start")
	await _frame(16)
	app.set_process(false)
	for id in range(K.BARGE,K.MASK+1):
		for cycle in 2:
			await scene(id,cycle)
	print("PARADE ",samples," poses ", "OK" if not rc else "FAIL")
	quit(rc)

func scene(id: int,cycle: int) -> void:
	var field := app.field
	var w := app.w
	w.station = (id-K.BARGE)%World.Stations.NAMES.size()
	w.wave = 11 if id!=K.MASK else 13
	ready_range()
	w.player = Vector3(0,0,3.67)
	mount(0).pos = w.anchor(0)
	var focus := w.player+Vector3(1.59,0,-8.651)
	var v := target(id,focus)
	v.cycle = cycle
	v.cd = 0
	v.hp = v.max_hp*0.39
	w.invincible = 10
	field.attach(w)
	var index := 0
	var after := 0
	var delay := 6
	var pose := "%d_%d"%[id,cycle]
	for tick in 152:
		w.elapsed += DT
		w.time += DT
		E.ai(w,v,DT)
		w._hostiles(DT)
		if v.attack==E.Art.FREIGHT:
			w.player.x = move_toward(w.player.x,3.02,DT*6.17)
		field.update(DT)
		if index==1 and v.state!=w.Act.WIND: after += 1
		if index==0 and v.attack in [E.Art.FREIGHT,E.Art.FURROW,E.Art.TRANSIT,E.Art.BROADSIDE]: delay = 25
		if not ((index==0 and v.wind>=0.766) or after==delay): continue
		if index==0 and not field.markers.has(v): rc = 1
		var active := index==1
		var label := ("fire" if active else "prep")+pose
		index += 1
		samples += 1
		field.market.set_process(false)
		if "--all" in args or label in args:
			var at := Vector3(0.58,0.74,-0.19)
			field.camera.size = 19.66 if id!=K.ORRERY else 23.67
			field.camera.look_at_from_position(at+field.EYE,at)
			await shot(label,6)
		if active: break
	if index<2:
		print("FAIL attack ",id,"/",cycle," never discharged")
		rc = 1
