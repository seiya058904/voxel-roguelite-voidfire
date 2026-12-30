extends "range.gd"
## Direct the real encounter, one attack at a time, in its home region.
## No player weapons or incidental spawns. Both frames share the locked camera.
const E := World.Encounter
const K := E.Kind
var samples := 0

func _run() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.rng.seed = 41037
	app.ui.demo = true
	app.ui.visible = false
	app.act("start")
	await _frame(16)
	app.set_process(false)
	for id in E.Regents.PHASES:
		if not ("--every" in args or str(id) in args): continue
		var visited := {}
		for tier in 3:
			for cycle in 4:
				var kind := await scene(id,tier,cycle,visited)
				visited[kind] = true
		if visited.size()!=4:
			print("FAIL moves ",id," ",visited)
			rc = 1
	print("REGENTS ",samples," poses ", "OK" if not rc else "FAIL")
	quit(rc)

func scene(id: int,tier: int,cycle: int,visited: Dictionary) -> int:
	var field := app.field
	var w := app.w
	w.station = World.Campaign.GUARDIANS.find(id)
	w.wave = 14
	ready_range()
	w.player = Vector3(0,0,3.26)
	mount(0).pos = w.anchor(0)
	var v := target(id,Vector3(1.388,0,-6.313))
	v.cycle = cycle
	v.cd = 0
	v.hp = v.max_hp*[1.0,0.566,0.22][tier]
	v.tier = tier
	w.invincible = 10
	field.attach(w)
	var index := 0
	var after := 0
	var delay := 7
	var kind := -1
	for tick in 200:
		w.elapsed += DT
		w.time += DT
		E.ai(w,v,DT)
		w._hostiles(DT)
		if tick==0:
			kind = v.attack
			if visited.has(kind) and not "--extended" in args: return kind
			match kind:
				E.Art.PLUMES,E.Art.SCATTERSEED,E.Art.COALS,E.Art.HARPOONS: delay = 24
				E.Art.RAILWAY,E.Art.WHISTLE: delay = 48
				E.Art.BARRIER,E.Art.ANCHORS,E.Art.POUNCE: delay = 16
				E.Art.VORTEX: delay = 47
				E.Art.SICKLE,E.Art.FANGS: delay = 35
				E.Art.SNOWFLAKE,E.Art.MINUTE,E.Art.PACKICE: delay = 29
		field.update(DT)
		if "--flight" in args and id==K.HOUND and tier==0 and cycle==0 and tick in [27,53,65,78,85,92]:
			var pos := v.p+Vector3.UP*3.386
			field.camera.size = 11.61
			field.camera.look_at_from_position(pos+Vector3(17,5,13),pos)
			field.effects.draw_frame(w,0)
			await shot("flight%d"%tick,2)
			print("FLIGHT ",tick," lift=",v.lift," phase=",v.wind," position=",v.p)
		if index==1 and v.state!=w.Act.WIND: after += 1
		if index==0 and v.wind<=0.742: continue
		if index==1 and after!=delay: continue
		if index==0 and not field.markers.has(v): rc = 1
		var active := index==1
		var label := ("fire" if active else "prep")+"%d_%d_%d"%[id,tier,cycle]
		index += 1
		samples += 1
		field.market.set_process(false)
		var hero := not active and "--close" in args and cycle==0
		var at := v.p+Vector3.UP*(4.216 if tier==2 else 2.918) if hero else Vector3(0.591,0.49,-1.084)
		field.camera.size = (13.0 if tier==2 else 10.451) if hero else (26.278 if tier==2 else 21.58)
		field.camera.look_at_from_position(at+(Vector3(-6,10,22) if hero else field.EYE),at)
		if "--all" in args or hero or label in args:
			field.effects.draw_frame(w,0)
			await shot(label,5)
		if active: break
	if index<2:
		print("FAIL attack ",id,"/",tier,"/",cycle," never discharged")
		rc = 1
	return kind
