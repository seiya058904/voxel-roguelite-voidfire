extends SceneTree
const World := preload("res://battle/world.gd")
const E := World.Encounter
const K := E.Kind
const Fx := preload("res://battle/effects.gd")
const WarningRig := preload("res://art/foe_warning.gd")
const Pilot := preload("res://ui/advice.gd")
const DT := 1.0/60
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(pass_case: bool,label: String) -> void:
	checks += 1
	if not pass_case:
		failures += 1
		if failures<9: print("FAIL ",label)

func run() -> void:
	var times: Array[int] = []
	for slow in [false,true]:
		times.append(_recall(slow))
	check(times[1]>times[0],"pendulum actually delays the return")
	_lanes()
	_mechanics()
	_markers()
	print("COAST cases=",checks," failures=",failures," outward and return ticks=",times)
	quit(int(failures>0))

func _recall(slow: bool) -> int:
	var w := World.new(94)
	w.gear.modules[World.Chip.PENDULUM] = int(slow)
	var ray := w.summon(K.RAY,Vector3.LEFT*7)
	E._windup(w,ray,E.Art.RETURN)
	E._strike(w,ray)
	var blade := w.orbs.front() as World.Orb
	var aim := blade.v
	var end := blade.turn
	w.player += Vector3.FORWARD*1.7
	var trap := w.summon(7,Vector3.FORWARD*6)
	E._windup(w,trap,E.Art.RAIN)
	var start := blade.p
	var hp := w.gear.hp
	Pilot.escape(w)
	check(blade.p==start and blade.v==aim and not blade.recalled,"immutable prediction")
	var turn := false
	var n := 0
	while not w.orbs.is_empty() and n<300:
		var at := blade.p.slide(Vector3.UP)
		var expected := w.orb_next(blade,at,w.player,DT,turn)
		w._hostiles(DT)
		n += 1
		check(blade.p.slide(Vector3.UP).is_equal_approx(expected),"matching step")
		if not turn and blade.recalled:
			check(blade.v==-aim and expected.is_equal_approx(end),"exact turn")
			turn = true
	check(turn and blade.p.slide(Vector3.UP).is_equal_approx(blade.home) and w.gear.hp==hp,"full circuit at safe distance")
	w.player = Vector3.ZERO
	E._windup(w,ray,E.Art.RETURN)
	E._strike(w,ray)
	blade = w.orbs.front()
	w.player = Vector3.FORWARD*2.1
	for i in 250:
		if blade.recalled: w.player = Vector3.ZERO
		w._hostiles(DT)
		if w.orbs.is_empty(): break
	check(w.gear.hp==hp-1 and blade.recalled,"damage on the way back")
	return n

func _lanes() -> void:
	for wall: Vector3 in [Vector3.ZERO,World.LIMIT,-World.LIMIT,Vector3.LEFT*World.LIMIT.x]:
		for i in 8:
			var w := World.new(243)
			w.player = wall
			w.velocity = Vector3.RIGHT.rotated(Vector3.UP,i*PI*0.25)*7.1
			var start := (w.player-w.velocity).clamp(-w.LIMIT,w.LIMIT)
			if start.distance_squared_to(w.player)<0.26:
				start = wall.move_toward(Vector3.ZERO,4.81)
			for k in range(K.SKATER,K.SANDS+1):
				if k==K.FERRET: continue
				var v := w.summon(k,start)
				var art := E.Coast.pattern(w,v,9.0)
				E._windup(w,v,art)
				for zone: E.Zone in v.zones:
					check(zone.a.is_equal_approx(zone.a.clamp(-w.LIMIT,w.LIMIT)) and zone.b.is_equal_approx(zone.b.clamp(-w.LIMIT,w.LIMIT)),"zone stays in bounds "+str(k))
					if k==K.STAMP: check(zone.clearance(v.target,w.PLAYER_R)>0.6,"square inside is safe")
					if k==K.WALRUS: check(zone.clearance(v.p,w.PLAYER_R)>1.84,"inner ring refuge")
					if k==K.JELLY:
						var p := Geometry3D.get_closest_point_to_segment(w.player,zone.a,zone.b)
						check(p.distance_to(w.player)>w.PLAYER_R+E.SHOT_RADIUS,"clear centre between pearl lanes")
	var w := World.new(123)
	var walrus := w.summon(K.WALRUS,Vector3.ZERO)
	var hp := w.gear.hp
	for d in [0.0,2.19,2.24,3.71,6.0,6.08]:
		w.invincible = 0.0
		w.gear.hp = hp
		w.player = Vector3.RIGHT*d
		E._windup(w,walrus,E.Art.CHIME)
		E._strike(w,walrus)
		check((w.gear.hp<hp)==(d>2.22 and d<6.039),"annulus contact "+str(d))

func _mechanics() -> void:
	var w := World.new(97)
	var ferret := w.summon(K.FERRET,Vector3.LEFT*9)
	var slow := E._movement(w,ferret,9.0).length()
	ferret.hp = ferret.max_hp*0.5
	for i in 18: E.ai(w,ferret,DT)
	check(ferret.momentum==1 and E._movement(w,ferret,9.0).length()>slow*1.95,"break out of shell")
	ferret.hp = ferret.max_hp
	E.ai(w,ferret,DT)
	check(ferret.momentum==1,"healing cannot rewind broken shell")
	var crane := w.summon(K.CRANE,Vector3.LEFT*5)
	for i in 6:
		var ally := w.summon(K.HARE,crane.p+Vector3.LEFT)
		if i==0: ally.frozen = 0.5
	w.summon(K.LION,crane.p+Vector3.BACK*1.26)
	E.Coast.rally(w,crane,5.239)
	check(w.enemies.filter(func(v):return v.haste>0).size()==4 and w.boss.haste==0,"bounded boost, no elite")
	check(w.enemies[2].haste==0 and crane.haste==0,"neither frozen nor caster")
	var watch := w.summon(K.SANDS,Vector3.BACK*6)
	E._windup(w,watch,E.Art.ECHO)
	var initial := w.player
	check(watch.zones.size()==1,"no invented history")
	E._strike(w,watch)
	w.player += Vector3.RIGHT*4
	E._windup(w,watch,E.Art.ECHO)
	check(watch.zones.size()==2 and watch.zones[1].a==initial and watch.zones[1].b==w.player,"echo between marked points")

func _markers() -> void:
	var w := World.new(811)
	var bank := WarningRig.Bank.new()
	var parent := Node3D.new()
	root.add_child(parent)
	var plane := PlaneMesh.new()
	plane.material = ShaderMaterial.new()
	plane.material.shader = preload("res://art/warning.gdshader")
	var markers := {}
	var v := w.summon(K.SKATER,Vector3.LEFT*6)
	E._windup(w,v,E.Art.CARVE)
	WarningRig.sync(parent,markers,v,plane,bank)
	check(markers[v].parts.size()==2,"two lane preview")
	var turn: Vector3 = v.zones[0].b
	E._strike(w,v)
	for i in 85:
		var old := v.p
		E.ai(w,v,DT)
		WarningRig.sync(parent,markers,v,plane,bank)
		if v.segment==1:
			check(v.p.is_equal_approx(turn) and not markers[v].parts[0].visible and markers[v].parts[1].visible,"marker drops exactly at bend")
			break
		check(v.p.distance_to(turn)<old.distance_to(turn),"first leg")
	for i in 85:
		if v.state!=w.Act.DASH: break
		E.ai(w,v,DT)
		WarningRig.sync(parent,markers,v,plane,bank)
	check(v.state==w.Act.RECOVER and markers.is_empty() and v.p.is_equal_approx(v.target),"recovers at end")
	parent.free()
