extends RefCounted
## Ice harbor, night rail and the orbital rift. Every segment is locked before
## the release, even for turns and recalled projectiles.
const K := preload("species.gd").Id
const RELOAD := [1.84,2.41,2.11,0.0,2.58,3.36,2.44,2.73,2.93,2.51]
const RECOVER := [0.49,0.63,0.34,0.0,0.36,0.51,0.32,0.54,0.49,0.46]

static func pattern(w,e,d: float) -> int:
	match e.kind:
		K.SKATER:
			if d<=8.2*8.2: return w.Encounter.Art.CARVE
		K.WALRUS:
			if d<=6.4*6.4: return w.Encounter.Art.CHIME
		K.RAY:
			if d<=11.76*11.76: return w.Encounter.Art.RETURN
		K.STAMP:
			if d<=13.0*13.0: return w.Encounter.Art.PUNCH
		K.CRANE:
			if d<=14.0*14.0: return w.Encounter.Art.HASTE
		K.COURIER:
			if d<=10.33*10.33: return w.Encounter.Art.PARCEL
		K.JELLY:
			if d<=12.17*12.17: return w.Encounter.Art.PEARLS
		K.SQUID:
			if d<=11.2*11.2: return w.Encounter.Art.TWIN
		K.SANDS:
			if d<=14.0*14.0: return w.Encounter.Art.ECHO
	return w.Encounter.Art.IDLE

static func move(e,d: float,speed: float) -> Vector3:
	var dir: Vector3 = e.dir
	var side := dir.cross(Vector3.UP)
	match e.kind:
		K.SKATER:
			dir += side*0.54*sin(e.age*4.61)
		K.WALRUS:
			dir *= clampf((d-3.81)*1.29,-0.12,1.0)
		K.RAY:
			dir = dir*clampf((d-7.81)*0.74,-0.47,1.0)+side*(0.722 if e.cycle%2==0 else -0.722)
		K.FERRET:
			dir *= 1.0+e.momentum*1.08
		K.STAMP:
			dir *= clampf((d-8.83)*0.739,-0.51,1.0)
		K.CRANE:
			dir = dir*clampf((d-8.67)*0.642,-0.38,1.0)+side*sin(e.age*3.57)*0.743
		K.COURIER:
			dir = dir*clampf((d-6.47)*0.536,-0.623,1.0)+side*0.847
		K.JELLY:
			dir *= clampf((d-8.34)*0.81,-0.51,1.0)*(1.0+0.42*sin(e.age*3.14))
		K.SQUID:
			dir = dir*clampf((d-7.7)*0.81,-0.51,1.0)-side*cos(e.age*1.07)
		K.SANDS:
			dir *= clampf((d-9.61)*0.68,-0.26,1.0)
	return dir*speed

static func lock(w,e,side: Vector3) -> void:
	match e.kind:
		K.SKATER:
			e.delay = 1.017
			var bend: Vector3 = e.p.lerp(w.player,0.46)
			var first: Vector3 = w.Encounter._end(bend,side*signi(1-2*(e.cycle%2)),2.401,w.LIMIT)
			if first.distance_squared_to(bend)<2.25:
				first = w.Encounter._end(bend,-side*signi(1-2*(e.cycle%2)),2.401,w.LIMIT)
			var dir := first.direction_to(w.player)
			e.target = w.Encounter._end(w.player,dir,2.13,w.LIMIT)
			e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.LANE,e.p,first,e.radius))
			e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.LANE,first,e.target,e.radius))
		K.WALRUS:
			e.delay = 1.11
			e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.RING,e.p,e.p,5.619,2.64))
		K.RAY:
			e.delay = 0.896
			w.Encounter._shot(w,e,0,8.61,clampf(e.p.distance_to(w.player)+2.17,5.04,13.93))
		K.STAMP:
			e.delay = 1.172
			e.target = (w.player+w.velocity*0.37).clamp(-w.LIMIT,w.LIMIT)
			for i in 4:
				var axis := [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK][i] as Vector3
				var across := axis.cross(Vector3.UP)
				var center: Vector3 = w.Encounter._end(e.target,axis,2.473,w.LIMIT)
				if e.target.distance_squared_to(center)<4.21: continue
				var a: Vector3 = w.Encounter._end(center,across,2.473,w.LIMIT)
				var b: Vector3 = w.Encounter._end(center,-across,2.473,w.LIMIT)
				e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.BEAM,a,b,0.391))
		K.CRANE:
			e.delay = 1.046
			e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.SUPPORT,e.p,e.p,5.239))
		K.COURIER:
			e.delay = 1.216
			e.departure = e.p
			e.echo = w.Encounter._end(e.p,side,5.113,w.LIMIT)
			if e.echo.distance_squared_to(e.p)<6.0:
				e.echo = w.Encounter._end(e.p,-side,5.113,w.LIMIT)
			e.target = (w.player+w.velocity*0.594).clamp(-w.LIMIT,w.LIMIT)
			w.Encounter._disk(e,e.target,2.128)
		K.JELLY:
			e.delay = 1.035
			for i in [-2,-1,1,2]:
				var from: Vector3 = w.Encounter._end(e.p,side*signi(i),absf(i)*1.49,w.LIMIT)
				if from.distance_squared_to(e.p)<pow(absf(i)*1.49-0.23,2): continue
				var tip: Vector3 = w.Encounter._end(from,e.dir,14.3,w.LIMIT)
				if from.distance_squared_to(tip)<0.0036: continue
				var z = w.Encounter.Zone.new(w.Encounter.Form.SHOT,from,tip,w.Encounter.SHOT_RADIUS)
				z.velocity = e.dir*(5.21+0.71*absf(i))
				e.zones.append(z)
		K.SQUID:
			e.delay = 1.275
			e.echo = w.Encounter._end(w.player,side*(1 if e.cycle%2 else -1),6.431,w.LIMIT)
			if e.echo.distance_squared_to(w.player)<5.0:
				e.echo = w.Encounter._end(w.player,side*(-1 if e.cycle%2 else 1),6.431,w.LIMIT)
			for start: Vector3 in [e.p,e.echo]:
				var dir := start.direction_to(w.player)
				w.Encounter._beam(w,e,start,dir,start.distance_to(w.player)+3.54,0.486)
		K.SANDS:
			e.delay = 1.19
			w.Encounter._disk(e,e.target,1.84)
			if e.cycle>0 and e.echo.distance_squared_to(e.target)>0.64:
				e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.BEAM,e.echo,e.target,0.573))

static func carve(w,e,dt: float) -> bool:
	var z = e.zones[e.segment]
	var end: Vector3 = e.p.move_toward(z.b,dt*12.9)
	var near: Vector3 = e.p if e.p.is_equal_approx(end) else Geometry3D.get_closest_point_to_segment(w.player,e.p,end)
	if near.distance_to(w.player)<e.radius+w.PLAYER_R:
		w._hurt(2,e.p,e.kind)
	e.p = end
	if e.p.is_equal_approx(z.b):
		if e.segment==1: return true
		e.segment = 1
		e.dir = e.p.direction_to(e.target)
		w.fx.emit("shave",e.p,e.dir,1.0)
	return false

static func unfurl(w,e,dt: float) -> void:
	if e.momentum==0 and e.hp*2.0>e.max_hp: return
	if e.momentum==0: w.fx.emit("shell",e.center(),e.dir,1.0)
	e.momentum = minf(1.0,e.momentum+dt*4.32)

static func rally(w,e,r: float) -> void:
	var left := 4
	for v in w.enemies:
		if v==e or v.hp<=0 or w.Encounter.is_elite(v.kind) or v.p.distance_squared_to(e.p)>r*r:
			continue
		if v.state!=w.Act.WALK or v.frozen>0 or v.haste>0: continue
		v.haste = 2.13
		w.fx.emit("express",e.center(),v.center(),1.0)
		left -= 1
		if not left: break
	w.fx.emit("signal",e.p,e.p,r)
