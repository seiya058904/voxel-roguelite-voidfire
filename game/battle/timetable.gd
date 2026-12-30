extends RefCounted
## The clock and the lighthouse play a pre-scored sequence. Delay, shape and
## direction of every strike are fixed before the player sees the first cue.
const K := preload("species.gd").Id
const Lines := preload("wardens.gd")
const SPEED := 19.37

static func pattern(w,e,d: float) -> int:
	var art = w.Encounter.Art
	if d>18.7*18.7: return art.IDLE
	var row: Array
	if e.kind==K.ORCA:
		match e.tier:
			0: row = [art.HARPOONS,art.PACKICE,art.HARPOONS]
			1: row = [art.ANCHORS,art.HARPOONS,art.PACKICE]
			_: row = [art.SNOWFLAKE,art.ANCHORS,art.PACKICE,art.HARPOONS]
	else:
		match e.tier:
			0: row = [art.BARRIER,art.WHISTLE,art.BARRIER]
			1: row = [art.RAILWAY,art.BARRIER,art.WHISTLE]
			_: row = [art.MINUTE,art.RAILWAY,art.WHISTLE,art.BARRIER]
	return row[e.cycle%row.size()]

static func move(e,d: float,pace: float) -> Vector3:
	var dir: Vector3 = e.dir
	var tangent := dir.cross(Vector3.UP)
	if e.kind==K.ORCA:
		var s := 1 if e.cycle%2 else -1
		return (dir*clampf((d-9.984)*0.408,-0.76,1.38)+tangent*s*0.813)*pace
	var approach := clampf((d-8.614)*0.447,-0.64,1.19)
	return (dir*approach+tangent*cos(e.age*2.394)*0.773)*pace

static func _mark(e,first: int,delay: float) -> void:
	for i in range(first,e.zones.size()):
		e.zones[i].offset = delay

static func _fork(w,e,dir: Vector3,side: Vector3) -> void:
	# The first pair meets at the posted target. The remaining pairs
	# pass through the two flanks, leaving the runner time to change lanes.
	for i in (3 if e.tier==2 else 2):
		var first: int = e.zones.size()
		for s in [-1,1]:
			var start: Vector3 = e.p+side*s*1.945
			if start!=start.clamp(-w.LIMIT,w.LIMIT): start = e.p
			var aim: Vector3 = e.target+side*s*([0.0,4.266,-6.107][i] as float)
			var bearing := start.direction_to(aim)
			if bearing.is_zero_approx(): bearing = dir
			Lines._shot(w,e,start,bearing,9.173+i*0.754,24.71)
		_mark(e,first,0.179*i)

static func _floe(w,e,dir: Vector3,side: Vector3) -> void:
	# March through the locked position. Alternate left and right ice spurs.
	for i in 5:
		var p: Vector3 = e.target+dir*(i-1)*3.276
		var first: int = e.zones.size()
		Lines._place(w,e,p,1.721)
		if e.tier>0 and i in [1,3]:
			var sign_x := 1 if (i==1)==(e.cycle%2==0) else -1
			Lines._place(w,e,p+side*sign_x*7.886,1.813)
		if e.tier==2 and i==2:
			var lead: Vector3 = w.velocity.limit_length(8.79)*1.146
			if lead.length_squared()>17.71:
				Lines._place(w,e,e.target+lead,1.524)
		_mark(e,first,i*0.161)

static func _anchors(w,e,dir: Vector3,side: Vector3) -> void:
	# Leave a diamond of empty deck between the two swinging chains.
	for i in 2:
		var sign_x := 1 if (i==1)==(e.cycle%2==0) else -1
		var v := (dir+side*sign_x).normalized()
		var first: int = e.zones.size()
		var middle: Vector3 = e.target+side*1.462*sign_x
		for s in [-1,1]:
			Lines._segment(w,e,middle+v*2.416*s,middle+v*11.923*s,0.772)
		_mark(e,first,0.259*i)
	if e.tier==2:
		var first: int = e.zones.size()
		Lines._place(w,e,e.target,1.691)
		_mark(e,first,0.561)

static func _snow(w,e,dir: Vector3) -> void:
	# Six rays branch like a snow crystal. A central hexagon stays empty.
	# Start each arm in sync with the tail of the preceding ring.
	var center: Vector3 = e.target+dir*2.664
	if center!=center.clamp(-w.LIMIT,w.LIMIT): center = e.target
	for i in 6:
		var v := dir.rotated(Vector3.UP,TAU*(i+e.cycle*0.163)/6.0)
		var next := v.rotated(Vector3.UP,PI/3.0)
		var start := center+v*2.893
		var index: int = e.zones.size()
		Lines._segment(w,e,start,center+next*2.893,0.483)
		_mark(e,index,0.0)
		if i==e.cycle%6: continue
		index = e.zones.size()
		Lines._segment(w,e,start,center+v*11.517,0.494)
		_mark(e,index,0.221)
		index = e.zones.size()
		for s in [-1,1]:
			var split := center+v*6.383
			Lines._segment(w,e,split,split+v.rotated(Vector3.UP,s*0.984)*3.173,0.391)
		_mark(e,index,0.453)

static func _barriers(w,e,dir: Vector3,side: Vector3) -> void:
	var x := -1 if e.cycle%2 else 1
	for i in 3:
		var first: int = e.zones.size()
		var center: Vector3 = e.target+dir*(i-1)*4.481+side*x*1.629*(1 if i%2 else -1)
		var slot := 2 if i==1 else 1
		for j in range(-slot,slot+1):
			var p := center+side*8.021*j
			Lines._segment(w,e,p-side*2.377,p+side*2.377,0.674)
		_mark(e,first,i*0.227)

static func _rails(w,e,dir: Vector3,side: Vector3) -> void:
	var count := 0
	for s in [-1,1]:
		# Bow away from the station axis. Shorten at the deck boundary,
		# preserving the arc. Flip the bow inwards if the rim is too close.
		var into := 1.0 if e.tier<2 or s>0 else -1.0
		var center: Vector3 = (e.target+side*s*2.256).clamp(-w.LIMIT,w.LIMIT)
		var start: Vector3 = w.Encounter._end(center,-dir*into,11.942,w.LIMIT).clamp(-w.LIMIT,w.LIMIT)
		var end: Vector3 = w.Encounter._end(center,dir*into,11.942,w.LIMIT).clamp(-w.LIMIT,w.LIMIT)
		var length := start.distance_to(end)
		if length<6.371: continue
		var sag := minf(3.912,0.173*length)*float(s)*into
		var z = w.Encounter.Zone.new(w.Encounter.Form.TRACK,start,end,0.927,sag)
		if not _fits(w,z): z.inner = -z.inner
		for i in 6:
			if _fits(w,z): break
			z.inner *= 0.673
		if not _fits(w,z): continue
		z.offset = 0.211*count
		e.zones.append(z)
		count += 1
	if e.tier==2:
		# Inward bend on the return line leaves an adjacent pocket clear.
		var first: int = e.zones.size()
		Lines._place(w,e,e.target,1.638)
		_mark(e,first,0.291)

static func _fits(w,z) -> bool:
	for i in range(1,16):
		var p: Vector3 = z.rail_point(i/16.0)
		if p!=p.clamp(-w.LIMIT,w.LIMIT): return false
	return true

static func _whistle(w,e,dir: Vector3,side: Vector3) -> void:
	# A signal volley with rests on every third tie.
	for i in 3:
		var first: int = e.zones.size()
		var along := -1 if i%2 else 1
		var origin: Vector3 = e.target-dir*8.726*along
		for j in range(-3,4):
			if (e.cycle+i+j+6)%3==0: continue
			var p := origin+side*j*2.181
			Lines._shot(w,e,p,dir*along,6.473,17.452)
		_mark(e,first,i*0.246)

static func _minute(w,e,dir: Vector3) -> void:
	# The hour strikes once, then the second hand ticks through three
	# numbered slots. A player can cross an extinguished arm immediately.
	var p: Vector3 = (e.target+dir*4.297).clamp(-w.LIMIT,w.LIMIT)
	var aim: Vector3 = p.direction_to(e.target)
	if aim.is_zero_approx(): aim = -dir
	var s := 1 if e.cycle%8<4 else -1
	for i in 4:
		var q := -1.0 if i==0 else float(i-1)
		var a := aim.rotated(Vector3.UP,q*PI/6.0*s)
		var first: int = e.zones.size()
		Lines._segment(w,e,p,p+a*(7.693 if i==0 else 10.291),0.676 if i==0 else 0.55)
		_mark(e,first,maxf(0,(i-1)*0.287))
	e.echo = p
	var first: int = e.zones.size()
	Lines._place(w,e,p,1.243)
	_mark(e,first,0.0)

static func lock(w,e,side: Vector3) -> void:
	var A = w.Encounter.Art
	var d: Vector3 = e.dir
	e.slam = false
	e.beat = 0.0
	if e.attack==A.HARPOONS:
		e.delay = 1.113
		_fork(w,e,d,side)
	elif e.attack==A.PACKICE:
		e.delay = 1.266
		_floe(w,e,d,side)
	elif e.attack==A.ANCHORS:
		e.delay = 1.317
		_anchors(w,e,d,side)
	elif e.attack==A.SNOWFLAKE:
		e.delay = 1.474
		_snow(w,e,d)
	elif e.attack==A.BARRIER:
		e.delay = 1.226
		_barriers(w,e,d,side)
	elif e.attack==A.RAILWAY:
		e.delay = 1.284
		_rails(w,e,d,side)
	elif e.attack==A.WHISTLE:
		e.delay = 1.136
		_whistle(w,e,d,side)
	elif e.attack==A.MINUTE:
		e.delay = 1.482
		_minute(w,e,d)
	if e.zones.is_empty(): w.Encounter._disk(e,e.target,1.597)

static func _train(w,e,z,dt: float) -> void:
	if z.cursor<=0.0: w.fx.emit("departures",z.a,z.b,e.kind)
	var length: float = z.rail_length()
	var start: float = z.remaining_rail()
	z.cursor += maxf(SPEED*dt,0.00001)
	var end := clampf(z.cursor/length,0.0,1.0)
	if z.track_gap(w.player,start,end)<=w.PLAYER_R:
		w._hurt(3,z.rail_point(end),e.kind)
	if z.cursor>=length+z.TRAIN_LENGTH:
		w.fx.emit("terminal",z.b,z.a,e.kind)
		z.spent = true

static func play(w,e,dt: float) -> bool:
	var A = w.Encounter.Art
	var shots := 0
	var pending := 0
	e.beat += dt
	for z in e.zones:
		if z.spent: continue
		if z.offset>e.beat+0.00001:
			pending += 1
			continue
		if z.form==w.Encounter.Form.TRACK:
			_train(w,e,z,minf(dt,maxf(0.0,e.beat-z.offset)))
			pending += int(not z.spent)
			continue
		if z.form==w.Encounter.Form.SHOT:
			w.Encounter._fire(w,e,z)
			shots += 1
		else:
			if z.clearance(w.player,w.PLAYER_R)<=0:
				w._hurt(3,e.p,e.kind)
			var key := "packice" if e.kind==K.ORCA else "platform"
			if z.form==w.Encounter.Form.BEAM:
				if e.attack==A.ANCHORS: key = "anchors"
				elif e.attack==A.SNOWFLAKE: key = "snowflake"
				elif e.attack==A.MINUTE: key = "strikehour"
				elif e.attack==A.BARRIER: key = "barrier"
			w.fx.emit(key,z.a,z.b,z.radius)
		z.spent = true
	if shots>0:
		w.fx.emit("harpoons" if e.kind==K.ORCA else "whistle",e.center(),e.target,shots)
	return pending==0
