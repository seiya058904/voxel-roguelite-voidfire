extends RefCounted
## Each champion has two attacks with complementary escape routes. Only
## the train's three carriages advance together across multiple lanes.
const K := preload("species.gd").Id
const RECOVER := [0.39,0.667,0.446,0.491,0.621,0.591,0.453]
const RELOAD := [0.573,0.42,0.536,0.482,0.67,0.651,0.583]
const COACH_GAP := 5.35
const COACH_RADIUS := 0.74

static func pattern(w,e,d: float) -> int:
	if d>18.4*18.4: return w.Encounter.Art.IDLE
	var second: bool = e.cycle%2==1
	match e.kind:
		K.BARGE: return w.Encounter.Art.FESTOON if second else w.Encounter.Art.BROADSIDE
		K.BULL: return w.Encounter.Art.FORGE if second else w.Encounter.Art.FURROW
		K.WEAVER: return w.Encounter.Art.HATCH if second else w.Encounter.Art.WEB
		K.STAG: return w.Encounter.Art.RIME if second else w.Encounter.Art.ANTLER
		K.ENGINE: return w.Encounter.Art.SIGNALBOX if second else w.Encounter.Art.FREIGHT
		K.ORRERY: return w.Encounter.Art.TRANSIT if second else w.Encounter.Art.ORBIT
		K.MASK: return w.Encounter.Art.SWAP if second else w.Encounter.Art.FAN
	return w.Encounter.Art.IDLE

static func move(e,d: float,speed: float) -> Vector3:
	var dir: Vector3 = e.dir
	var side := dir.cross(Vector3.UP)
	match e.kind:
		K.BARGE:
			dir = dir*clampf((d-8.71)*0.683,-0.612,1.0)+side*0.763*sin(e.age*1.93)
		K.BULL:
			if e.cycle%2: dir *= 1.312
		K.WEAVER:
			dir = dir*clampf((d-9.56)*0.652,-0.375,1.0)+side*(0.676 if e.cycle%2 else -0.676)
		K.STAG:
			dir = dir*clampf((d-9.83)*0.782,-0.829,1.0)+side*cos(e.age*2.61)*0.856
		K.ENGINE:
			dir = dir*clampf((d-10.0)*0.38,-0.747,1.0)
		K.ORRERY:
			dir = dir*clampf((d-7.68)*0.379,-0.493,1.0)+side*0.319
		K.MASK:
			dir = dir*clampf((d-7.179)*0.538,-0.413,1.0)+side*0.739*cos(e.age*1.395)
	return dir*speed

static func _segment(w,e,a: Vector3,b: Vector3,r: float) -> void:
	# Clip a full line against the rectangular deck rather than bending a
	# corner web inward. The segment may start outside the playable area.
	var ab := b-a
	var lo := 0.0
	var hi := 1.0
	for axis in [0,2]:
		if absf(ab[axis])<0.0001:
			if absf(a[axis])>w.LIMIT[axis]: return
			continue
		var n: float = (-w.LIMIT[axis]-a[axis])/ab[axis]
		var f: float = (w.LIMIT[axis]-a[axis])/ab[axis]
		lo = maxf(lo,minf(n,f))
		hi = minf(hi,maxf(n,f))
	if hi<=lo: return
	var from := a.lerp(b,lo).clamp(-w.LIMIT,w.LIMIT)
	var to := a.lerp(b,hi).clamp(-w.LIMIT,w.LIMIT)
	if from.distance_squared_to(to)>0.01:
		e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.BEAM,from,to,r))

static func _shot(w,e,start: Vector3,heading: Vector3,speed: float,length: float) -> void:
	if start!=start.clamp(-w.LIMIT,w.LIMIT): return
	var tip: Vector3 = w.Encounter._end(start,heading,length,w.LIMIT).clamp(-w.LIMIT,w.LIMIT)
	if tip.distance_squared_to(start)<0.01: return
	var z = w.Encounter.Zone.new(w.Encounter.Form.SHOT,start,tip,w.Encounter.SHOT_RADIUS)
	z.velocity = heading*speed
	e.zones.append(z)

static func _place(w,e,p: Vector3,r: float) -> void:
	if p==p.clamp(-w.LIMIT,w.LIMIT): w.Encounter._disk(e,p,r)

static func lock(w,e,side: Vector3) -> void:
	var E = w.Encounter
	e.slam = e.cycle%2==1
	var dir: Vector3 = e.dir
	var reach: float = e.p.distance_to(w.player)
	var center: Vector3 = e.target
	var hot: bool = e.hp<e.max_hp*0.5
	match e.kind:
		K.BARGE:
			if e.attack==E.Art.BROADSIDE:
				e.delay = 0.932
				# The lantern batteries pitch out. Preserve a central gap even
				# at the closest point in the volley.
				for s in [-1,1]:
					var muzzle: Vector3 = e.p+side*s*1.37
					for i in (4 if hot else 3):
						var heading := dir.rotated(Vector3.UP,s*(0.034+i*0.143))
						_shot(w,e,muzzle,heading,7.745-0.585*i,18.71)
			else:
				e.delay = 1.184
				for i in range(-2,3):
					_place(w,e,center+side*i*4.07+dir*absf(i%2)*1.91,1.522)
		K.BULL:
			e.slam = e.attack==E.Art.FORGE
			if not e.slam:
				e.delay = 1.117
				e.target = E._end(e.p,dir,clampf(reach+2.512,5.32,18.9),w.LIMIT).clamp(-w.LIMIT,w.LIMIT)
				e.zones.append(E.Zone.new(E.Form.LANE,e.p,e.target,e.radius))
				for s in [-1,1]:
					for i in (3 if hot else 2):
						_shot(w,e,e.target,side.rotated(Vector3.UP,0.448*i*s)*s,6.71,10.17)
			else:
				e.delay = 1.243
				# Hammer down two channels. The center is clear until the
				# distant end of the channels meets the final strike.
				for s in [-1,1]:
					var p: Vector3 = e.p+side*s*2.194
					_segment(w,e,p,p+dir*(reach+1.29),0.754)
				_place(w,e,center,1.814)
		K.WEAVER:
			if e.attack==E.Art.WEB:
				e.delay = 1.267
				var tilt := 0.374 if e.cycle%4 else -0.374
				for i in 3:
					var ray := dir.rotated(Vector3.UP,tilt+i*TAU/3.0)
					var across := ray.cross(Vector3.UP)
					_segment(w,e,center+ray*0.51-across*6.09,center+ray*0.51+across*6.09,0.407)
					if hot: _place(w,e,center-ray*6.517,1.314)
			else:
				e.delay = 1.182
				for i in 3:
					var radial := dir.rotated(Vector3.UP,TAU*i/3.0)
					_place(w,e,center+radial*4.162,1.757)
				_place(w,e,center,1.239)
		K.STAG:
			if e.attack==E.Art.ANTLER:
				e.delay = 1.272
				var stem: Vector3 = e.p+dir*clampf(reach*0.413,0.56,6.34)
				_segment(w,e,e.p,stem,0.544)
				for s in [-1,1]:
					var horn := dir.rotated(Vector3.UP,0.587*s)
					var fork := stem+horn*3.49
					_segment(w,e,stem,stem+horn*(reach*0.632+4.64),0.471)
					_segment(w,e,fork,fork+dir*8.232,0.407)
					if hot: _segment(w,e,fork,fork+side*s*3.529,0.422)
			else:
				e.delay = 1.317
				for s in [-1,1]:
					var origin: Vector3 = center+side*s*3.664
					if origin==origin.clamp(-w.LIMIT,w.LIMIT):
						e.zones.append(E.Zone.new(E.Form.RING,origin,origin,4.873,2.813))
				if e.zones.is_empty(): _place(w,e,center,2.276)
		K.ENGINE:
			if e.attack==E.Art.FREIGHT:
				e.delay = 1.361
				e.departure = e.p
				e.target = E._end(e.p,dir,clampf(reach+3.72,6.274,19.46),w.LIMIT).clamp(-w.LIMIT,w.LIMIT)
				e.zones.append(E.Zone.new(E.Form.LANE,e.p,e.target,e.radius))
				for s in [-1,1]:
					var start: Vector3 = e.p+side*s*COACH_GAP
					if start!=start.clamp(-w.LIMIT,w.LIMIT): continue
					var end: Vector3 = E._end(start,dir,e.p.distance_to(e.target),w.LIMIT).clamp(-w.LIMIT,w.LIMIT)
					if end.distance_squared_to(start)>0.01:
						e.zones.append(E.Zone.new(E.Form.LANE,start,end,COACH_RADIUS))
			else:
				e.delay = 1.166
				for i in range(-2,3):
					if i==(-1 if e.cycle%4==1 else 1): continue
					var at := center+dir*i*3.189
					_segment(w,e,at-side*6.27,at+side*6.27,0.529)
		K.ORRERY:
			if e.attack==E.Art.ORBIT:
				e.delay = 1.379
				var r := clampf(reach,4.82,10.64)
				e.zones.append(E.Zone.new(E.Form.RING,e.p,e.p,r+1.116,r-1.109))
				var satellites := 7 if hot else 5
				for i in satellites:
					var arc := dir.rotated(Vector3.UP,TAU*(i+0.5)/satellites)
					_place(w,e,e.p+arc*(r-3.021),0.753)
			else:
				e.delay = 1.277
				for i in 9:
					var ray := dir.rotated(Vector3.UP,TAU*i/9.0+0.221)
					_shot(w,e,center+ray*7.067,-ray,5.219+0.157*(i%3),14.164)
		K.MASK:
			if e.attack==E.Art.FAN:
				e.delay = 1.356
				var step := 1 if e.cycle%4 else -1
				# Blank panel on each fan is the nearest safe sector.
				for i in 12:
					if i in [posmod(2*step,12),posmod(-3*step,12),6]: continue
					var heading := dir.rotated(Vector3.UP,TAU*i/12.0)
					_segment(w,e,e.p,e.p+heading*21.12,0.524)
			else:
				e.delay = 1.28
				var far := -1.0
				for i in 3:
					var spoke := dir.rotated(Vector3.UP,TAU*i/3.0+0.716)
					var mark: Vector3 = E._end(center,spoke,5.191,w.LIMIT).clamp(-w.LIMIT,w.LIMIT)
					var dist := center.distance_squared_to(mark)
					if dist<6.25: continue
					if dist>far:
						far = dist
						e.echo = mark
					_place(w,e,mark,2.158)
				_place(w,e,center,1.429)
				if far<0: e.echo = e.p
	if e.zones.is_empty(): E._disk(e,e.target,1.94)

static func progress(e,at: Vector3) -> float:
	return e.departure.distance_to(at)/maxf(0.001,e.departure.distance_to(e.target))

static func convoy(w,e,dt: float) -> bool:
	var to: Vector3 = e.p.move_toward(e.target,dt*17.723)
	var before := progress(e,e.p)
	var after := progress(e,to)
	for z in e.zones:
		var a: Vector3 = z.a.lerp(z.b,before)
		var b: Vector3 = z.a.lerp(z.b,after)
		var near: Vector3 = a if a.is_equal_approx(b) else Geometry3D.get_closest_point_to_segment(w.player,a,b)
		if near.distance_to(w.player)<z.radius+w.PLAYER_R: w._hurt(3,a,e.kind)
	e.p = to
	return to.is_equal_approx(e.target)

static func release(w,e) -> void:
	var E = w.Encounter
	if e.attack==E.Art.SWAP:
		w.fx.emit("curtain",e.center(),e.echo+Vector3.UP*E.HIT_Y[K.MASK],1.0)
		e.p = e.echo
		e.dir = e.p.direction_to(w.player)
	if e.attack==E.Art.HATCH:
		for z in e.zones:
			if z.a.distance_squared_to(w.player)>=9.0:
				w.queue_add(K.MANTIS if e.hp<e.max_hp*0.5 else K.MOUSE,z.a)
	if e.attack in [E.Art.FREIGHT,E.Art.FURROW]:
		w.fx.emit("departure" if e.kind==K.ENGINE else "stampede",e.p,e.target,e.kind)
