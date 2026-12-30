extends "wardens_test.gd"
## Real health gates, recovery, frontier cases of curved attacks and escape.
## This also exercises the last stage after multi-million damage per tick.
const Sound := preload("res://audio/mixer.gd")

func _score() -> void:
	for k in E.Regents.PHASES:
		_check(Sound.REGENT.COURT.has(k),"intro / exit assigned")
		for key in Sound.REGENT.COURT[k]:
			_check(Sound.REGENT.LIFE.has(key),"complete stage cue "+key)
	for key in Sound.REGENT.LIFE:
		_check(Sound.CUES.has(key),"scheduled sound "+key)
		var clip := load("res://audio/"+key+".wav") as AudioStreamWAV
		_check(clip and clip.mix_rate==48000 and clip.get_length()>0.12,"playable sound "+key)

func _run() -> void:
	_score()
	var visited := {}
	for site in W.Stations.NAMES.size():
		var k := C.champion(site,14)
		var w := W.new(9413,0,site)
		w.wave = 14
		w.start_wave()
		w.time = C.arrive(14)
		w._spawn(DT)
		_check(E.is_boss(k) and w.boss and w.boss.kind==k,"station boss")
		_check(w.wave_name()==E.NAMES[k] and w.last_boss==k and C.scout(site,14)==k,"announcement")
		_check(w.boss.max_hp==C.champion_health(k),"displayed HP")
		visited[k] = true
	_check(visited.size()==1+E.Regents.PHASES.size(),"all bosses in campaign")
	_curve()
	for k in E.Regents.PHASES:
		_gate(k)
		_routes(k)
	print("REGENTS checks=",checks," failures=",errors)
	quit(int(errors>0))

func _trial(k: int) -> W:
	var w := W.new(41037,0,C.GUARDIANS.find(k))
	w.wave = 14
	w.start_wave()
	w.enemies.clear()
	w.timer = 999
	w.invincible = 0
	w.gear.guns[0].cooldown = 999.0
	return w

func _curve() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var plane := PlaneMesh.new()
	var markers := {}
	var bank := Marker.Bank.new()
	plane.size = Vector2.ONE
	plane.material = ShaderMaterial.new()
	plane.material.shader = preload("res://art/warning.gdshader")
	for k in [K.FOUNDRY,K.PEACOCK]:
		for i in 12:
			var w := _trial(k)
			w.player = Vector3.ZERO
			var axis := Vector3.BACK.rotated(Vector3.UP,TAU*i/12.0)
			var e := w.summon(k,-axis*10)
			e.tier = 2
			e.age = 2
			E._windup(w,e,E.Art.CARILLON if k==K.FOUNDRY else E.Art.ROSETTE)
			Marker.sync(holder,markers,e,plane,bank)
			_check(e.zones.size()==(2 if k==K.FOUNDRY else 6),"full contour")
			_check(markers[e].parts.size()==e.zones.size(),"all curves drawn")
			for j in e.zones.size():
				var z: E.Zone = e.zones[j]
				var panel: MeshInstance3D = markers[e].parts[j]
				var wide := panel.scale.x*0.5
				var long := panel.scale.z*0.5
				var h: float = panel.get_instance_shader_parameter(&"aperture")
				var length: float = panel.get_instance_shader_parameter(&"extent")
				var forward := panel.basis.z.normalized()
				var side := panel.basis.x.normalized()
				if z.form==E.Form.GONG:
					_check(is_equal_approx(wide,z.radius) and is_equal_approx(wide*h,z.inner),"ring shader radii")
					_check(forward.dot(z.axis)>0.9999 and is_equal_approx(length*wide,z.gong_opening()),"aligned gate")
					var mid := (z.radius+z.inner)*0.5
					var phi := asin(z.gong_opening()/mid)
					var end := z.a+forward*mid*cos(phi)+side*mid*sin(phi)
					var tangent := forward*sin(phi)-side*cos(phi)
					for delta in [-0.02,0.02]:
						var contact: Vector3 = end+tangent*(mid-z.inner+w.PLAYER_R+delta)
						_check((z.clearance(contact,w.PLAYER_R)<0)==(delta<0),"rounded bell gate")
				elif z.form==E.Form.PETAL:
					_check(is_equal_approx(wide*h,z.radius) and is_equal_approx(wide*(1.0-h),z.inner),"stroke and sagitta")
					_check(is_equal_approx(long,(length+h)*wide) and forward.dot(z.a.direction_to(z.b))>0.9999,"petal direction")
					var at := z.a.lerp(z.b,0.5)
					for s in [-1.0,1.0]:
						for delta in [-0.02,0.02]:
							var p: Vector3 = at+side*s*(z.inner-z.radius-w.PLAYER_R+delta)
							_check((z.clearance(p,w.PLAYER_R)<0)==(delta>0),"petal inner edge")
			Marker.retire(markers,e,bank)
	holder.free()

func _gate(k: int) -> void:
	var w := _trial(k)
	w.player = Vector3.BACK*8
	w.invincible = 99
	var events := []
	var casts := []
	var record := func(key,a,b,n):
		if key in ["arrival","phase","break"]: events.append([key,int(n)])
		if key=="warn" and int(n)==k: casts.append(w.boss.attack)
	w.fx.connect(record)
	var e := w.summon(k,Vector3.ZERO)
	var visible := 0
	for i in 960:
		w.step(DT,Vector3.ZERO)
		if e.tier==2 and e.state==W.Act.RECOVER and e.cycle==1: visible += 1
		if e.tier==2 and e.state==W.Act.WALK and e.cycle==1: break
		w._hit(e,1e6,Vector3.RIGHT,2.0,0)
		var hp: float = e.max_hp*E.THRESHOLDS[e.tier] if e.tier<2 else 1.0
		_check(is_equal_approx(e.hp,hp) and w.boss==e,"no skipping a stage")
	_check(casts.size()==3 and casts[0]!=casts[1] and casts[0]!=casts[2] and casts[1]!=casts[2],"three distinct attacks")
	_check(visible>=50 and E.damage_cap(e)==e.hp,"final move visible through recovery")
	w._hit(e,1.0e6,Vector3.RIGHT,2.0,0)
	_check(events==[["arrival",k],["phase",1],["phase",2],["break",k]],"single transitions")
	_check(w.boss==null and w.final_clock==0.0,"death starts correctly")
	for i in 72: w.step(DT,Vector3.ZERO)
	_check(w.phase==W.Phase.CLEARED,"final victory")
	w.fx.disconnect(record)
	print(E.NAMES[k]," openers=",casts," recovery=",visible)

func _routes(k: int) -> void:
	var stats := [0,0,0]
	var limit := W.LIMIT
	for at: Vector3 in [Vector3.ZERO,Vector3(0,0,limit.z),Vector3(limit.x,0,0),limit]:
		for delta: Vector3 in [Vector3.LEFT*0.51,Vector3(-4,0,-4),Vector3.LEFT*11]:
			for incoming: Vector3 in [Vector3.ZERO,Vector3.BACK,Vector3.LEFT]:
				for tier in 3:
					for cycle in 4:
						var n := _try(at,delta,incoming,k,tier,cycle)
						stats[0] += 1
						stats[1] += int(n>=8)
						stats[2] += int(n<0)
						_check(n>=0,"escape %s/%s.%s at %s from %s moving %s"%[E.NAMES[k],tier,cycle,at,delta,incoming])
	print(E.NAMES[k]," trials/turn/failed ",stats)

func _try(at: Vector3,delta: Vector3,incoming: Vector3,k: int,tier: int,cycle: int) -> int:
	for option in 24:
		var w := _trial(k)
		w.player = at
		w.velocity = incoming*w.gear.speed()
		var e := w.summon(k,at+delta)
		e.age = 2.0
		e.cycle = cycle
		e.tier = tier
		e.hp = e.max_hp*[1.0,0.56,0.22][tier]
		E._windup(w,e,E._pattern(w,e))
		var hp := w.gear.hp
		var first := Vector3.RIGHT.rotated(Vector3.UP,PI/4*(option%8))
		var change := 0 if option<8 else (1 if option<16 else -1)
		var last := first.rotated(Vector3.UP,PI/4*change)
		var ticks := ceili(e.delay/DT)
		var tail := 80 if e.zones.any(func(z): return z.form==E.Form.SHOT) else 4
		if E.Regents.delayed(k):
			for z: E.Zone in e.zones:
				var time := z.offset
				if z.form==E.Form.TRACK:
					time += (z.rail_length()+z.TRAIN_LENGTH)/E.Regents.Line.SPEED
				elif z.form==E.Form.COURSE:
					time += z.orbit.span*(1.0+z.orbit.pad)
				tail = maxi(tail,ceili(time/DT)+(82 if z.form==E.Form.SHOT else 5))
		for tick in ticks+tail:
			w.step(DT,incoming if tick<12 else (first if tick<ticks/2+6 else last))
			if w.gear.hp!=hp: break
		if w.gear.hp==hp: return option
	return -1
