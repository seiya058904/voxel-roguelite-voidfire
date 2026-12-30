extends RefCounted
## The hound chases the moon. A lunge and several footfalls introduce the
## stagger. Two circular blades then rehearse the chase for the final spiral.
const Arc := preload("orbit_path.gd")
const Lines := preload("wardens.gd")
const SPAN := 1.972
const TWIST := 5.531
const INNER := 1.594
const OUTER := 11.331
const FANG_TIME := 0.164

static func pattern(w,e,d: float) -> int:
	if d>18.644*18.644: return w.Encounter.Art.IDLE
	var A = w.Encounter.Art
	var row: Array
	match e.tier:
		0: row = [A.POUNCE,A.FANGS,A.POUNCE]
		1: row = [A.SICKLE,A.POUNCE,A.FANGS]
		_: row = [A.VORTEX,A.FANGS,A.SICKLE,A.POUNCE]
	return row[e.cycle%row.size()]

static func move(e,dist: float,speed: float) -> Vector3:
	var dir: Vector3 = e.dir
	var lean := sin(1.57*e.age)
	var recoil := clampf((dist-9.477)*0.413,-1.29,1.47)
	return (dir*recoil+dir.cross(Vector3.UP)*lean*0.935)*speed

static func _print(w,e,p: Vector3,r: float,when: float) -> void:
	if p!=p.clamp(-w.LIMIT,w.LIMIT): return
	var z = w.Encounter.Zone.new(w.Encounter.Form.DISK,p,p,r)
	z.offset = when
	z.axis = e.dir
	e.zones.append(z)

static func _pounce(w,e,d: Vector3,right: Vector3) -> void:
	e.departure = e.p
	var landing: Vector3 = e.target-d*2.629
	e.echo = landing.clamp(-w.LIMIT,w.LIMIT)
	for s in [-1.0,1.0]:
		_print(w,e,e.target+right*1.326*s,1.612,0.0)
	# The path beyond the landing is a staggered trail, not a homing shot.
	var side := -1.0 if e.cycle%2 else 1.0
	for i in (5 if e.tier>0 else 3):
		var sign_x := side*(-1.0 if i%2 else 1.0)
		var turn := side*(0.027+0.063*i)
		var p: Vector3 = e.target+d.rotated(Vector3.UP,turn)*3.017*(i+1)+right*sign_x*0.75
		_print(w,e,p,1.477,0.142*(i+1))

static func _fangs(w,e,d: Vector3,right: Vector3) -> void:
	# The two halves of a jaw close tooth by tooth, with a missing pair
	# on the copper side. The row facing the edge can be shortened safely.
	var open := 1 if e.cycle%2 else -1
	for i in 4:
		var lane: int = [0,1,-1,-2][i]
		var p: Vector3 = e.target+right*(lane*open*2.972)
		for s in [-1,1]:
			var path: Vector3 = (d+right*0.099*lane*s).normalized()
			var dist := 6.738-absf(lane)*0.924
			var point: Vector3 = p-path*s*dist
			var before: int = e.zones.size()
			Lines._shot(w,e,point,path*s,7.964+i*0.563,dist*2.0)
			if before<e.zones.size(): e.zones[-1].offset = FANG_TIME*i
	if e.tier==2:
		_print(w,e,e.target+right*open*5.994,1.416,0.436)

static func _course(w,e,path: Arc,delay: float) -> void:
	var z = w.Encounter.Zone.new(w.Encounter.Form.COURSE,path.hub,path.hub,path.width)
	z.offset = delay
	z.axis = path.radial
	z.orbit = path
	e.zones.append(z)

static func _sickles(w,e,d: Vector3,right: Vector3) -> void:
	var beat := -1.0 if e.cycle%2 else 1.0
	var reach := 5.21
	for i in 2:
		var sign_x := beat*(1.0 if i==0 else -1.0)
		var aim: Vector3 = e.target+d*i*2.967
		var center: Vector3 = (aim+right*sign_x*reach).clamp(-w.LIMIT,w.LIMIT)
		if center.distance_to(aim)<3.9:
			center = (aim-right*sign_x*reach).clamp(-w.LIMIT,w.LIMIT)
		var r := center.distance_to(aim)
		if r<3.9: continue
		var sweep := 3.651*sign_x
		var axis := center.direction_to(aim).rotated(Vector3.UP,-0.5*sweep)
		_course(w,e,Arc.new(center,axis,r,r,sweep,1.037,0.756),i*0.346)
	if e.tier==2:
		_print(w,e,e.target-d*4.81,1.741,0.519)

static func _whirlpool(w,e,d: Vector3) -> void:
	# Align one arm with the locked target. Near the edge, turn both
	# arms about an interior centre so most of the course remains visible.
	var toward: Vector3 = e.target.direction_to(Vector3.ZERO)
	if toward.is_zero_approx(): toward = -d
	var middle: Vector3 = e.target+toward*6.176
	if minf(w.LIMIT.x-absf(e.target.x),w.LIMIT.z-absf(e.target.z))>11.8:
		middle = e.target-d*6.176
	middle = middle.clamp(-w.LIMIT,w.LIMIT)
	var turn := TWIST*(-1.0 if e.cycle%2 else 1.0)
	var cross_at := (OUTER-middle.distance_to(e.target))/(OUTER-INNER)
	var first := middle.direction_to(e.target).rotated(Vector3.UP,-turn*cross_at)
	e.echo = middle
	for i in 2:
		var v := first if i==0 else -first
		_course(w,e,Arc.new(middle,v,OUTER,INNER,turn,SPAN,0.653),0)
	# The centre bursts one beat before the two comets fade out.
	_print(w,e,middle,1.937,1.811)

static func lock(w,e,side: Vector3) -> void:
	var A = w.Encounter.Art
	e.slam = false
	e.beat = 0.0
	if e.attack==A.POUNCE:
		e.delay = 1.409
		_pounce(w,e,e.dir,side)
	elif e.attack==A.FANGS:
		e.delay = 1.175
		_fangs(w,e,e.dir,side)
	elif e.attack==A.SICKLE:
		e.delay = 1.281
		_sickles(w,e,e.dir,side)
	else:
		e.delay = 1.574
		_whirlpool(w,e,e.dir)
	if e.zones.is_empty(): _print(w,e,e.target,1.757,0.0)

static func jump(e) -> void:
	var phase := clampf((e.wind-0.496)/0.504,0.0,1.0)
	e.p = e.departure.lerp(e.echo,smoothstep(0.0,1.0,phase))
	e.lift = phase*(1.0-phase)*10.67
	e.lift_v = 0.0

static func _sweep(w,e,z) -> void:
	var path: Arc = z.orbit
	var time := maxf(0.0,e.beat-z.offset)
	if z.cursor<=0.0:
		w.fx.emit("stardive" if path.start!=path.finish else "crescent",path.at(0),path.hub,path.width)
	var prev := maxf(0.0,z.cursor-path.pad)
	z.cursor = maxf(0.000001,time/path.span)
	var tip := minf(1.0,z.cursor)
	if path.closest(w.player,prev,tip)<=w.PLAYER_R:
		w._hurt(3,path.at(tip),e.kind)
	if z.cursor>=1.0+path.pad:
		z.spent = true
		w.fx.emit("afterstar",path.at(1),path.hub,path.width)

static func play(w,e,dt: float) -> bool:
	var pending := false
	e.beat += dt
	var shots := 0
	var E = w.Encounter
	for z in e.zones:
		if z.spent: continue
		if z.offset>e.beat+0.00001:
			pending = true
			continue
		if z.form==E.Form.COURSE:
			_sweep(w,e,z)
			if not z.spent: pending = true
			continue
		if z.form==E.Form.SHOT:
			E._fire(w,e,z)
			shots += 1
		else:
			if z.clearance(w.player,w.PLAYER_R)<=0:
				w._hurt(3,e.p,e.kind)
			var key := "starfall"
			if e.attack==E.Art.POUNCE: key = "pounce" if z.offset==0 else "pad"
			w.fx.emit(key,z.a,z.axis,z.radius)
		z.spent = true
	if shots: w.fx.emit("fangs",e.center(),e.target,shots)
	return not pending
