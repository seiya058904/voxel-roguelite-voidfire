extends RefCounted
## Market toys, metalworks and wetland fauna. NPCs never own simulation timers.
## Keep the common attack lifecycle in Encounter so every locked zone can be
## previewed, dodged and tested by the same geometry code.
const Kind := preload("species.gd").Id
const LOCAL := [[Kind.TOP,Kind.SPARROW,Kind.SKEWER], [Kind.SCARAB,Kind.APE,Kind.KILN],
	[Kind.FROG,Kind.MANTIS,Kind.MOTH], [Kind.SKATER,Kind.WALRUS,Kind.RAY,Kind.FERRET],
	[Kind.STAMP,Kind.CRANE,Kind.COURIER], [Kind.JELLY,Kind.SQUID,Kind.SANDS]]
const RELOAD := [0.66,1.94,0.0,0.0,2.27,1.58,2.56,3.51,1.42,2.74]
const RECOVER := [0.36,0.25,0.0,0.0,0.84,0.76,0.53,0.58,0.52,0.46]

static func pattern(w,e,d: float) -> int:
	match e.kind:
		Kind.TOP:
			if d<=2.39*2.39: return w.Encounter.Art.WHIRL
		Kind.SPARROW:
			if d<=12.2*12.2: return w.Encounter.Art.CROSS
		Kind.SCARAB:
			if d<=7.2*7.2 and e.dir.dot(e.p.direction_to(w.player))>0.93:
				return w.Encounter.Art.DASH
		Kind.APE:
			if d<=8.2*8.2: return w.Encounter.Art.LEAP
		Kind.KILN:
			if d<=9.6*9.6: return w.Encounter.Art.SPILL
		Kind.FROG:
			if d<=14.0*14.0: return w.Encounter.Art.BLOOM
		Kind.MANTIS:
			if d<=4.31*4.31: return w.Encounter.Art.SCISSORS
		Kind.MOTH:
			if d<=12.64*12.64: return w.Encounter.Art.POLLEN
	return w.Encounter.Art.IDLE

static func steer(w,e,dt: float) -> void:
	var aim: Vector3 = e.p.direction_to(w.player)
	if (e.kind not in [Kind.ROLL,Kind.SCARAB,Kind.FERRET] or (e.kind==Kind.FERRET and e.momentum>0.5)) or e.dir.is_zero_approx():
		e.dir = aim
		return
	var d := 1.72 if e.kind==Kind.SCARAB else 2.47
	if not aim.is_zero_approx():
		var delta: float = e.dir.signed_angle_to(aim,Vector3.UP)
		e.dir = e.dir.rotated(Vector3.UP,clampf(delta,-d*dt,d*dt)).normalized()
	if e.kind==Kind.ROLL:
		var aligned: bool = e.dir.dot(aim)>0.74
		e.momentum = move_toward(e.momentum,1.0 if aligned else 0.0,dt*(0.94 if aligned else 1.88))

static func move(e,dist: float,pace: float) -> Vector3:
	var dir: Vector3 = e.dir
	var side := dir.cross(Vector3.UP)
	match e.kind:
		Kind.TOP:
			dir += side*0.71*cos(e.age*4.67)
		Kind.SPARROW:
			dir = dir*clampf((dist-7.5)*0.58,-0.72,1.0)+side*0.67*sin(e.age*1.91)
		Kind.SKEWER:
			dir *= 0.69+0.62*pow(absf(cos(e.age*5.71)),3)
		Kind.ROLL:
			dir *= 0.61+0.74*e.momentum
		Kind.KILN:
			dir *= clampf((dist-5.0)*0.53,-0.23,1.0)
		Kind.FROG:
			dir = dir*clampf((dist-7.3)*0.75,-0.6,1.0)+side*0.23
			dir *= 0.21+1.47*maxf(0.0,sin(e.age*6.15))
		Kind.MANTIS:
			dir += side*clampf((dist-3.4)*0.55,0,0.89)*(-1 if e.cycle%2 else 1)
		Kind.MOTH:
			dir = dir*clampf((dist-8.8)*0.52,-0.63,1.0)+side*cos(e.age*1.27)
	return dir*pace

static func lock(w,e,side: Vector3) -> void:
	match e.kind:
		Kind.TOP:
			e.delay = 0.69
			w.Encounter._disk(e,e.p,2.37)
		Kind.SPARROW:
			e.delay = 0.89
			e.target = (w.player+w.velocity*0.20).clamp(-w.LIMIT,w.LIMIT)
			for s in [-1,1]:
				var start: Vector3 = w.Encounter._end(e.p,side*s,1.56,w.LIMIT)
				var ray := start.direction_to(e.target)
				if ray.is_zero_approx(): ray = e.dir
				var end: Vector3 = w.Encounter._end(start,ray,15.0,w.LIMIT)
				if start.distance_squared_to(end)<0.0036: continue
				var z = w.Encounter.Zone.new(w.Encounter.Form.SHOT,start,end,w.Encounter.SHOT_RADIUS)
				z.velocity = ray*7.8
				e.zones.append(z)
		Kind.APE:
			e.delay = 1.14
			e.departure = e.p
			e.target = (w.player+w.velocity*0.22).clamp(-w.LIMIT,w.LIMIT)
			w.Encounter._disk(e,e.target,2.47)
		Kind.KILN:
			e.delay = 1.05
			for i in range(1,4):
				var p: Vector3 = w.Encounter._end(e.p,e.dir,3.05*i,w.LIMIT)
				if e.zones.is_empty() or p.distance_squared_to(e.zones.back().a)>2.25:
					w.Encounter._disk(e,p,1.42+0.07*i)
		Kind.FROG:
			e.delay = 0.97
			e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.SUPPORT,e.p,e.p,4.86))
		Kind.MANTIS:
			e.delay = 0.85
			e.target = w.Encounter._end(e.p,e.dir,4.53,w.LIMIT)
			for s in [-1,1]:
				var start: Vector3 = w.Encounter._end(e.p,side*s,2.31,w.LIMIT)
				e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.BEAM,start,e.target,0.431))
		Kind.MOTH:
			e.delay = 1.18
			var axis: Vector3 = w.velocity.normalized() if w.velocity.length_squared()>0.64 else e.dir
			for s in [-1,1]:
				# Do not collapse the clear centre at a boundary.
				var p: Vector3 = w.Encounter._end(w.player,axis.cross(Vector3.UP)*s,2.88,w.LIMIT)
				if p.distance_squared_to(w.player)>5.3:
					w.Encounter._disk(e,p,1.64)

static func leap(e) -> void:
	var u := clampf((e.wind-0.31)/0.69,0.0,1.0)
	e.p = e.departure.lerp(e.target,smoothstep(0.0,1.0,u))
	e.lift = 9.74*u*(1.0-u)
	e.lift_v = 0

static func bloom(w,e,r: float) -> void:
	var remaining := 4
	for v in w.enemies:
		if v==e or v.hp<=0 or v.hp>=v.max_hp or w.Encounter.is_elite(v.kind): continue
		if v.p.distance_squared_to(e.p)>r*r: continue
		v.hp = minf(v.max_hp,v.hp+v.max_hp*0.21)
		w.fx.emit("petals",e.center(),v.center(),1.0)
		remaining -= 1
		if not remaining: break
	w.fx.emit("croak",e.p,e.p,r)

static func split(w,e) -> void:
	var side: Vector3 = e.dir.cross(Vector3.UP)
	if side.is_zero_approx(): side = Vector3.RIGHT
	for s in [-1,1]:
		var point: Vector3 = (e.p+side*0.88*s).clamp(-w.LIMIT,w.LIMIT)
		if point.distance_squared_to(w.player)<2.56:
			var clear: Vector3 = w.player.direction_to(point)
			if clear.is_zero_approx(): clear = side*s
			point = (w.player+clear*1.81).clamp(-w.LIMIT,w.LIMIT)
			if point.distance_squared_to(w.player)<2.56:
				point = w.player+w.player.direction_to(Vector3.ZERO)*2.35+side*s*0.42
		w.queue_add(Kind.ROLL,point.clamp(-w.LIMIT,w.LIMIT))
	w.fx.emit("sugar",e.center(),side,1.0)
