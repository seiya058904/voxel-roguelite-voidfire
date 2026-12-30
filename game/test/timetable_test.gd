extends "wardens_test.gd"
## A train is continuous between frames. An ice spike only hits once, on its
## own beat. Test the same zones in damage, advice and pooled 3D markers.
const Advice := preload("res://ui/advice.gd")
const Line := E.Regents.Line

func _run() -> void:
	_tracks()
	_offsets()
	_crossfire()
	_next_beat()
	_gates()
	print("TIMETABLE checks=",checks," failures=",errors)
	quit(int(errors>0))

func _demo(k: int) -> W:
	var w := _held()
	w.wave = 14
	w.station = C.GUARDIANS.find(k)
	w.player = Vector3.ZERO
	var e := w.summon(k,Vector3.FORWARD*9.8)
	e.age = 3
	e.tier = 2
	e.hp *= 0.224
	e.cycle = 1
	return w

func _tracks() -> void:
	var train := E.Form.TRACK
	for sign_x in [-1.0,1.0]:
		for scale in [0.5,1.0,1.387]:
			for speed in [1.0/20,1.0/60,1.0/120]:
				var w := _demo(K.CONDUCTOR)
				var e := w.boss
				var z := E.Zone.new(train,Vector3.FORWARD*10*scale,
					Vector3.BACK*10*scale,0.927,3.5*sign_x*scale)
				e.zones = [z]
				e.state = W.Act.SEQUENCE
				w.player = z.rail_point(0.61)
				var advertised := Advice._impact(e,w.player)
				var run := 0.0
				var hp := w.gear.hp
				var tick := 0.0
				var count := 0
				while not z.spent and count<400:
					var before := z.remaining_rail()
					Line.play(w,e,speed)
					_check(z.remaining_rail()>=before,"tail advances")
					count += 1
					run += speed
					if w.gear.hp<hp and tick==0: tick = run
				_check(tick>=advertised-0.006 and tick<=advertised+speed+0.003,"forecast arrival")
				_check(z.spent and is_inf(Advice._impact(e,w.player)),"expired trains free the lane")
				_check(w.gear.hp==hp-3,"one swept hit")
				_check(absf(run-(z.rail_length()+z.TRAIN_LENGTH)/Line.SPEED)<speed+0.0001,"constant rail speed")
				for s in [-1.0,1.0]:
					for error in [-0.02,0.02]:
						for q in [0.13,0.5,0.88]:
							var test := _demo(K.CONDUCTOR)
							var rail := E.Zone.new(train,z.a,z.b,z.radius,z.inner)
							var position := rail.rail_point(q)
							var tangent := position.direction_to(rail.rail_point(q+0.0001))
							var normal := Vector3.UP.cross(tangent)
							test.player = position+normal*s*(z.radius+test.PLAYER_R+error)
							test.boss.zones = [rail]
							for i in 360:
								if Line.play(test,test.boss,speed): break
							_check((test.gear.hp<hp)==(error<0.0),"arc ±2 cm across rates")

func _next_beat() -> void:
	for art in [E.Art.PACKICE,E.Art.ANCHORS,E.Art.SNOWFLAKE,E.Art.BARRIER,E.Art.MINUTE,E.Art.RAILWAY]:
		var w := _demo(K.ORCA if art<E.Art.BARRIER else K.CONDUCTOR)
		var e := w.boss
		E._windup(w,e,art)
		var holder := Node3D.new()
		root.add_child(holder)
		var markers := {}
		var bank := Marker.Bank.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE
		plane.material = ShaderMaterial.new()
		plane.material.shader = preload("res://art/warning.gdshader")
		var zones := e.zones.duplicate()
		var duration := 0.0
		var first := false
		var later := false
		var previous := -1.0
		while duration<5.0:
			Marker.sync(holder,markers,e,plane,bank)
			if e.state==W.Act.RECOVER: break
			var node = markers[e]
			_check(zones.size()==node.parts.size(),"all beats visible")
			for i in zones.size():
				var z: E.Zone = zones[i]
				var piece: MeshInstance3D = node.parts[i]
				_check(piece.visible!=z.spent,"retire just this beat")
				_check(is_equal_approx(piece.get_instance_shader_parameter(&"delay_beat"),z.offset),"pooled cue timing")
				if z.form==E.Form.TRACK:
					var reach: float = piece.get_instance_shader_parameter(&"extent")
					var aperture: float = piece.get_instance_shader_parameter(&"aperture")
					var passed: float = piece.get_instance_shader_parameter(&"passed")
					_check(is_equal_approx(passed,z.remaining_rail()) or z.spent,"tail marker")
					_check(is_equal_approx(reach*piece.scale.x*signf(z.inner),z.a.distance_to(z.b)),"chord")
					_check(is_equal_approx(piece.scale.x*aperture,z.radius*2.0),"track gauge")
				if z.spent: _check(is_inf(z.clearance(z.a,0)),"no phantom hazard")
				if e.state==W.Act.SEQUENCE:
					if z.offset==0: first = true
					if z.offset>0 and z.spent: later = true
					_check(z.spent==(e.beat+0.00001>=z.offset) or z.form==E.Form.TRACK,"time to beat")
			if e.state==W.Act.SEQUENCE:
				_check(e.beat>previous,"sequence monotone")
				previous = e.beat
			E.ai(w,e,DT)
			duration += DT
		_check(first and (later or art==E.Art.MINUTE),"multiple landings "+E.ARTS[art])
		_check(e.state==W.Act.RECOVER and markers.is_empty(),"end at last release")
		holder.free()

func _gates() -> void:
	# Even crossing the damage gate cannot remove a track already shown.
	var w := _demo(K.CONDUCTOR)
	var e := w.boss
	e.tier = 1
	e.hp = e.max_hp*0.499
	E._windup(w,e,E.Art.RAILWAY)
	var rails := e.zones.duplicate()
	_check(rails.size()==2,"departures")
	for tick in 260:
		w._hit(e,1.0e6,Vector3.RIGHT,2.0,0)
		E.ai(w,e,DT)
		if e.tier==2: break
		_check(e.hp>0,"train still in flight")
	_check(rails.all(func(z): return z.spent) and e.tier==2,"phase change after tail")

func _offsets() -> void:
	# A 211 ms stagger is not divisible by any tested simulation tick.
	# Check the first physical contact at the near and far sides of an arc.
	for rate in [20,60,120]:
		var dt: float = 1.0/rate
		for bend in [-3.373,3.373]:
			for u in [0.0,0.31,0.667,1.0]:
				for lateral in [-1.299,-0.052,0.0,0.464,1.232]:
					var w := _demo(K.CONDUCTOR)
					var e := w.boss
					var z := E.Zone.new(E.Form.TRACK,Vector3.FORWARD*8,Vector3.BACK*11,0.927,bend)
					e.zones = [z]
					e.state = W.Act.SEQUENCE
					z.offset = 0.211
					var tangent := z.rail_point(u-0.001).direction_to(z.rail_point(u+0.001))
					w.player = z.rail_point(u)+Vector3.UP.cross(tangent)*lateral
					var advertised := Advice._impact(e,w.player)
					var hp := w.gear.hp
					var time := 0.0
					for tick in rate*3:
						time += dt
						Line.play(w,e,dt)
						if w.gear.hp<hp: break
					_check(w.gear.hp==hp-3 and time>=advertised-0.0001 and time<advertised+dt+0.0001,
						"late train, edge contact %d %s %s %s vs %s"%[rate,u,lateral,time,advertised])

func _crossfire() -> void:
	for reach in [2.0,4.0,7.0,9.0,12.0,16.0]:
		for i in 16:
			var w := _demo(K.ORCA)
			var e := w.boss
			e.dir = Vector3.BACK.rotated(Vector3.UP,TAU*i/16.0)
			e.p = -e.dir*reach
			E._windup(w,e,E.Art.HARPOONS)
			var count := 0
			for z in e.zones:
				if z.offset>0: continue
				count += 1
				var hit := Geometry3D.get_closest_point_to_segment(w.player,z.a,z.b)
				_check(hit.distance_squared_to(w.player)<0.00001,"first pair converges")
			_check(count==2,"two posted flippers")
