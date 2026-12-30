extends RefCounted
## Final encounters for the stations. Trap geometry is locked once at windup.
## The renderer consumes these zones, never a second reconstruction of aim.
const K := preload("species.gd").Id
const Tracks := preload("wardens.gd")
const Line := preload("timetable.gd")
const Eclipse := preload("eclipse.gd")
const PHASES := {
	K.FOUNDRY: ["双锤","熔喉","天钟"],
	K.PEACOCK: ["含苞","开屏","万华"],
	K.ORCA: ["鸣笛","破冰","极昼"],
	K.CONDUCTOR: ["检票","换乘","零点"],
	K.HOUND: ["逐月","衔星","吞天"]
}

const COURT := {
	K.FOUNDRY:["kindle","shatterbell"],
	K.PEACOCK:["arise","blossomfall"],
	K.ORCA:["foghorn","glacierfall"],
	K.CONDUCTOR:["stationbell","lastcall"],
	K.HOUND:["starhowl","darkfall"]
}

static func delayed(k: int) -> bool:
	return k in [K.ORCA,K.CONDUCTOR,K.HOUND]

static func play(w,e,dt: float) -> bool:
	return Eclipse.play(w,e,dt) if e.kind==K.HOUND else Line.play(w,e,dt)

static func pattern(w,e,d: float) -> int:
	if e.kind==K.HOUND: return Eclipse.pattern(w,e,d)
	if e.kind in [K.ORCA,K.CONDUCTOR]: return Line.pattern(w,e,d)
	var art = w.Encounter.Art
	if d>18.1*18.1: return art.IDLE
	var row: Array
	match e.kind:
		K.FOUNDRY:
			match e.tier:
				0: row = [art.TONGS,art.POUR,art.TONGS,art.COALS]
				1: row = [art.POUR,art.COALS,art.TONGS]
				_: row = [art.CARILLON,art.COALS,art.POUR,art.TONGS]
		K.PEACOCK:
			match e.tier:
				0: row = [art.LILIES,art.PLUMES,art.LILIES]
				1: row = [art.PLUMES,art.SCATTERSEED,art.LILIES]
				_: row = [art.ROSETTE,art.SCATTERSEED,art.PLUMES,art.LILIES]
		_: return art.IDLE
	return row[e.cycle%row.size()]

static func motion(w,e,dist: float,speed: float) -> Vector3:
	if e.kind==K.HOUND: return Eclipse.move(e,dist,speed)
	if e.kind in [K.ORCA,K.CONDUCTOR]: return Line.move(e,dist,speed)
	var heading: Vector3 = e.dir
	var lateral := heading.cross(Vector3.UP)
	match e.kind:
		K.FOUNDRY:
			# The smelter pivots on its ring, only slowly tracking the runner.
			var close := clampf((dist-10.71)*0.419,-0.56,1.22)
			var across := 0.492*sin(e.age*1.25) if e.tier>0 else 0.0
			return (heading*close+lateral*across)*speed
		K.PEACOCK:
			var circle := 0.753 if e.cycle%2 else -0.753
			return (heading*clampf((dist-9.18)*0.463,-0.92,1.26)+lateral*circle)*speed
	return heading*speed

static func _hammer(w,e,axis: Vector3,side: Vector3) -> void:
	# One hammer fixes the player's last position, the other trails it by
	# several metres. Alternate which side is open.
	var s := -1 if e.cycle%4<2 else 1
	var gap := 5.236 if e.tier==0 else 5.991
	Tracks._place(w,e,e.target,2.308)
	var point: Vector3 = e.target+side*gap*s-axis*0.743
	if point!=point.clamp(-w.LIMIT,w.LIMIT): point = e.target-side*gap*s
	Tracks._place(w,e,point,2.089)
	if e.tier>=1:
		for z in e.zones.duplicate():
			for i in 3:
				var ray := axis.rotated(Vector3.UP,i*TAU/3.0+PI*0.35)
				Tracks._shot(w,e,z.a,ray,4.45+0.472*i,8.13)

static func _lava(w,e,dir: Vector3,side: Vector3) -> void:
	for s in [-1,1]:
		var ray := dir.rotated(Vector3.UP,s*0.202)
		var start: Vector3 = e.p+side*s*0.887
		Tracks._segment(w,e,start,start+ray*21.3,0.856)
		if e.tier==2:
			# A second V diverges further out, keeping both channels open.
			var far: Vector3 = start+dir*3.46+side*s*2.641
			Tracks._segment(w,e,far,far+ray.rotated(Vector3.UP,s*0.401)*17.5,0.58)
	if e.tier>0: Tracks._place(w,e,e.target,1.968)

static func _coals(w,e,dir: Vector3,side: Vector3) -> void:
	# Eject coals in crossing volleys from the two forge mouths.
	for s in [-1,1]:
		var muzzle: Vector3 = e.p+side*s*3.37
		if muzzle!=muzzle.clamp(-w.LIMIT,w.LIMIT): muzzle = e.p
		var axis: Vector3 = muzzle.direction_to(e.target)
		if axis.is_zero_approx(): axis = dir
		for i in range(-2,3):
			if i==(s if e.tier<2 else -s): continue
			var ray := axis.rotated(Vector3.UP,i*0.301)
			Tracks._shot(w,e,muzzle,ray,5.728+0.719*absf(i),21.24)

static func _bells(w,e,reach: float,dir: Vector3) -> void:
	var d := clampf(reach,6.287,13.7)
	var slit := 1 if e.cycle%8==0 else -1
	for i in 2:
		var distance := d+i*4.829
		var face := dir.rotated(Vector3.UP,(0.844-i*1.386)*slit)
		var band = w.Encounter.Zone.new(w.Encounter.Form.GONG,e.p,e.p,distance+0.962,distance-0.962)
		band.axis = face
		e.zones.append(band)

static func _lilies(w,e,axis: Vector3) -> void:
	for i in (2 if e.tier==0 else 3):
		var ray := axis.rotated(Vector3.UP,TAU*(i+0.125*e.cycle)/3.0)
		var p: Vector3 = e.target+ray*3.619
		if p!=p.clamp(-w.LIMIT,w.LIMIT): continue
		e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.RING,p,p,4.262,2.865))
	if e.zones.is_empty():
		e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.RING,e.target,e.target,4.262,2.865))

static func _feathers(w,e,axis: Vector3,side: Vector3) -> void:
	# Seven quills leave from their own roots, instead of a single origin.
	var count := 2 if e.tier==0 else 3
	for i in range(-count,count+1):
		var p: Vector3 = e.p+side*i*0.836
		var ray := axis.rotated(Vector3.UP,0.198*i)
		Tracks._shot(w,e,p,ray,6.87-absf(i)*0.521,20.86)
	if e.tier>=1:
		for s in [-1,1]:
			var point: Vector3 = e.target+side*s*4.421
			Tracks._place(w,e,point,1.475)

static func _seeds(w,e,dir: Vector3) -> void:
	var n := 8 if e.tier==1 else 10
	for i in n:
		if i==0 or i==n/2: continue
		var radial := dir.rotated(Vector3.UP,TAU*i/n+e.cycle*0.286)
		var a: Vector3 = e.target+radial*(6.291+1.672*(i%2))
		var direction := -radial.rotated(Vector3.UP,0.301)
		Tracks._shot(w,e,a,direction,5.276,13.841)

static func _flower(w,e,dir: Vector3) -> void:
	# The petals remain hollow. Curvature is encoded by the sagitta, taken
	# from a chord clipped against the play area, with a minimum clear center.
	for i in 6:
		var v := dir.rotated(Vector3.UP,(i+0.186*e.cycle)*TAU/6.0)
		var tip: Vector3 = w.Encounter._end(e.target,v,11.61,w.LIMIT).clamp(-w.LIMIT,w.LIMIT)
		var distance: float = e.target.distance_to(tip)
		if distance<5.6: continue
		var width := minf(2.006,distance*0.215)
		e.zones.append(w.Encounter.Zone.new(w.Encounter.Form.PETAL,e.target,tip,0.334,width))

static func lock(w,e,side: Vector3) -> void:
	if e.kind==K.HOUND:
		Eclipse.lock(w,e,side)
		return
	if e.kind in [K.ORCA,K.CONDUCTOR]:
		Line.lock(w,e,side)
		return
	var A = w.Encounter.Art
	var dir: Vector3 = e.dir
	var reach: float = e.p.distance_to(w.player)
	e.slam = false
	if e.attack==A.TONGS:
		e.delay = 1.268
		e.slam = true
		_hammer(w,e,dir,side)
	elif e.attack==A.POUR:
		e.delay = 1.281
		_lava(w,e,dir,side)
	elif e.attack==A.COALS:
		e.delay = 1.088
		_coals(w,e,dir,side)
	elif e.attack==A.CARILLON:
		e.delay = 1.533
		_bells(w,e,reach,dir)
	elif e.attack==A.LILIES:
		e.delay = 1.456
		e.slam = true
		_lilies(w,e,dir)
	elif e.attack==A.PLUMES:
		e.delay = 1.189
		_feathers(w,e,dir,side)
	elif e.attack==A.SCATTERSEED:
		e.delay = 1.373
		_seeds(w,e,dir)
	elif e.attack==A.ROSETTE:
		e.delay = 1.574
		_flower(w,e,dir)
	if e.zones.is_empty(): w.Encounter._disk(e,e.target,1.796)

static func release(w,e) -> void:
	var E = w.Encounter
	var A = w.Encounter.Art
	var shots := 0
	for z in e.zones:
		match z.form:
			E.Form.SHOT:
				E._fire(w,e,z)
				shots += 1
			E.Form.GONG:
				w.fx.emit("carillon",z.a,Vector3(z.axis.x,z.inner,z.axis.z),z.radius)
			E.Form.PETAL:
				w.fx.emit("rosette",z.a,z.b,z.inner)
			E.Form.RING:
				w.fx.emit("lilies",z.a,Vector3(z.inner,0,0),z.radius)
			E.Form.DISK:
				var key := "tongs" if e.kind==K.FOUNDRY else "waterdrop"
				w.fx.emit(key,z.a,z.b,z.radius)
			E.Form.BEAM:
				w.fx.emit("sluice",z.a,z.b,z.radius)
	if shots>0:
		var cue := "coals"
		if e.attack==A.PLUMES: cue = "plumes"
		if e.attack==A.SCATTERSEED: cue = "scatterseed"
		w.fx.emit(cue,e.center(),e.target,e.kind)
