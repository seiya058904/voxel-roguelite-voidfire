extends RefCounted
## Each active mechanism retains its originating mount, even when another weapon
## fires in the same tick. The renderer reads its moving parts without advancing it.
const Build := preload("build.gd")
const Gun := Build.Gun
const PRESS := 7.4
const SPAN := 8.2
const STICK := 0.54
const REEL := 0.51
const LATCH := 0.084

class Stroke:
	var mount: Build.Mount
	var victim: RefCounted
	var point: Vector3
	var dir: Vector3
	var power: float
	var clock: float
	var duration: float
	var remaining: int
	var struck := {}

	func _init(g: Build.Mount, e, p: Vector3, v: Vector3, strength: float, delay: float, count := 1) -> void:
		mount = g
		victim = e
		point = p
		dir = v
		power = strength
		clock = delay
		duration = delay
		remaining = count

var active: Array[Stroke] = []

func reset() -> void:
	active.clear()

func shoot(w, g: Build.Mount, e, tip: Vector3, dir: Vector3, power: float) -> void:
	match g.kind:
		Gun.TWIN:
			_chamber(w,g,e,power)
			active.append(Stroke.new(g,e,tip,dir,power,0.071-g.rank*0.007,3 if g.rank==2 else 2))
		Gun.BOW:
			_bolt(w,g,tip,dir,power,e)
		Gun.BANK:
			# The marble spends time in flight, and may come back to a previous target.
			var travel := clampf(g.physical_tip().distance_to(e.center())/39.0,0.075,0.32)
			w.fx.emit("bank",tip,e.center(),travel)
			active.append(Stroke.new(g,e,tip,dir,power,travel,3+g.rank))
		Gun.RAM:
			_drive(w,g,tip,dir,power,e)
		Gun.FUSE:
			w.fx.emit("fuse",tip,e.center(),STICK)
			_tag(g,e,power,STICK)
			if g.rank==2:
				var next = _next(w,e,e.p,4.7)
				if next:
					_tag(g,next,power*0.55,STICK+0.24)
					w.fx.emit("wick",e.center(),next.center(),0.14)
		Gun.CLUSTER:
			var travel := 0.35-g.rank*0.039
			var point: Vector3 = e.p
			w.fx.emit("cluster",tip,point,travel)
			active.append(Stroke.new(g,e,point,dir,power,travel))
		Gun.HOOK:
			w.fx.emit("hook",tip,e.center(),REEL)
			w._hit(e,power,-dir,0.72,g.kind)
			var chain := Stroke.new(g,e,e.center(),dir,power,REEL)
			chain.struck[e] = true
			active.append(chain)
		Gun.SHEAR:
			var focus: Vector3 = e.p
			_cut(w,g,tip,focus,dir,power,1.0)
			active.append(Stroke.new(g,e,focus,dir,power,0.133-0.018*g.rank))

func step(w,dt: float) -> void:
	for i in range(active.size()-1,-1,-1):
		var s := active[i]
		s.clock -= dt
		var g := s.mount
		if g.kind==Gun.HOOK and s.clock<REEL-LATCH:
			w.arsenal.firing_rank = g.rank
			_reel(w,s,dt)
			w.arsenal.firing_rank = 0
		elif g.kind==Gun.FUSE:
			s.point = s.victim.center()
			if s.victim.hp<=0:
				s.clock = 0
		if s.clock>0.00001:
			continue
		w.arsenal.firing_rank = g.rank
		var more := false
		match g.kind:
			Gun.TWIN:
				var target = s.victim
				if w.arsenal.lock_lost(w,target) or not w.arsenal._in_range(w,g.pos,g.kind,target.p):
					target = w.arsenal._target(w,g.pos,g.kind,g.cover)
				if target:
					s.victim = target
					_chamber(w,g,target,s.power)
					s.remaining -= 1
					s.clock += s.duration
					more = s.remaining>0
			Gun.BANK:
				more = _deflect(w,s)
			Gun.CLUSTER:
				_shards(w,s)
			Gun.SHEAR:
				if g.rank>0 and s.victim.hp>0:
					s.point = s.point.move_toward(s.victim.p,0.74)
				_cut(w,g,g.pos,s.point,s.dir,s.power,-1.0)
			Gun.FUSE:
				var radius: float = (2.15+0.19*g.rank)*w.gear.blast_scale()
				w.arsenal._explode(w,g.kind,s.point,s.power,radius)
				w.fx.emit("festival",s.point,s.dir,radius)
				for other in active:
					if other==s or other.mount.kind!=Gun.FUSE:
						continue
					if other.victim.p.distance_squared_to(s.victim.p)<pow(radius+0.92+g.rank,2.0):
						other.clock = minf(0.06,other.clock)
		w.arsenal.firing_rank = 0
		if not more:
			active.remove_at(i)

static func _chamber(w,g: Build.Mount,e,power: float) -> void:
	g.stroke += 1
	var aim := g.pos.direction_to(e.center())
	if not aim.is_zero_approx():
		g.aim = aim
	g.discharge()
	var axis := Build.tube_axis(g.aim)
	var offset := axis*Build.Mount.gun_scale(g.rank)*(-0.194 if g.stroke%2 else 0.194)
	var tip := g.muzzle_origin()+offset
	# This may be a follow-up in a later simulation step.
	w.arsenal.firing_mount = g
	w.fx.emit("twin",tip,e.center(),float(g.stroke%2))
	w.arsenal.firing_mount = null
	w._hit(e,power,g.aim.slide(Vector3.UP).normalized(),1.34,g.kind)

static func _bolt(w,g: Build.Mount,tip: Vector3,dir: Vector3,power: float,e) -> void:
	var start := g.pos.slide(Vector3.UP)
	var finish := start+dir*18.0
	var y: float = e.center().y
	var victims: Array[RefCounted] = []
	var distances := PackedFloat32Array()
	for v in w.enemies:
		if v.hp<=0: continue
		var offset: Vector3 = v.p-start
		var d := offset.dot(dir)
		if d<0 or d>18 or absf(offset.cross(dir).y)>v.radius+0.18+0.11*g.rank:
			continue
		var order := distances.bsearch(d)
		if order<3+g.rank:
			distances.insert(order,d)
			victims.insert(order,v)
			if victims.size()>3+g.rank:
				victims.pop_back()
				distances.resize(victims.size())
	if victims.size()==3+g.rank:
		finish = start+dir*(distances[distances.size()-1]+0.45)
	w.fx.emit("bow",tip,finish+Vector3.UP*y,power)
	for i in victims.size():
		var v := victims[i]
		w._hit(v,power*(1.0+0.34*i),dir,2.6+0.58*i,g.kind)
		if i>0:
			w.fx.emit("plume",v.center(),dir,float(i))
			if g.rank==2:
				# The upgraded tip splits at each successive perforation.
				var neighbor = _next(w,v,v.p,2.45,victims)
				if neighbor:
					w.fx.emit("wick",v.center(),neighbor.center(),0.095)
					w._hit(neighbor,power*0.54,v.p.direction_to(neighbor.p),1.96,g.kind)

static func _next(w,except,p: Vector3,reach: float,skip: Array=[]) -> RefCounted:
	var best := reach*reach
	var chosen: RefCounted
	for v in w.enemies:
		if v==except or v.hp<=0 or skip.has(v):
			continue
		var d := p.distance_squared_to(v.p)
		if d<best:
			chosen = v
			best = d
	return chosen

static func _deflect(w,s: Stroke) -> bool:
	var g := s.mount
	var e := s.victim
	var p: Vector3 = e.center()
	if e.hp>0:
		w._hit(e,s.power,s.point.direction_to(p).slide(Vector3.UP).normalized(),1.02,g.kind)
		s.power *= 0.84 if g.rank<2 else 0.94
	s.remaining -= 1
	w.fx.emit("ping",p,s.point,float(3+g.rank-s.remaining))
	if s.remaining<=0:
		return false
	var next = _next(w,e,e.p,5.7+0.4*g.rank)
	if not next:
		return false
	s.point = p
	s.victim = next
	s.duration = clampf(p.distance_to(next.center())/37.0,0.075,0.21)
	s.clock += s.duration
	w.fx.emit("ricochet",p,next.center(),s.duration)
	return true

static func _drive(w,g: Build.Mount,tip: Vector3,dir: Vector3,power: float,e) -> void:
	var origin := g.pos.slide(Vector3.UP)
	var end: Vector3 = origin+dir*minf(PRESS,origin.distance_to(e.p)+0.65)
	var rush := clampf(w.velocity.dot(dir)/Build.BASE_SPEED,0.0,1.0)
	var width := 1.74+0.25*g.rank+0.37*rush
	w.fx.emit("ram",tip,end,width)
	var reach := end.distance_to(origin)
	for v in w.enemies:
		if v.hp<=0: continue
		var offset: Vector3 = v.p-origin
		var along := offset.dot(dir)
		var edge: float = absf(offset.cross(dir).y)-v.radius
		if along<-v.radius or along>reach+1.26+v.radius:
			continue
		if edge<=width*(0.47+0.53*minf(1.0,along/reach)):
			w._hit(v,power*(1.0+0.48*rush),dir,6.5+1.5*rush,g.kind)
		elif g.rank==2 and edge<=width+1.35 and along>reach-1.6:
			w._hit(v,power*0.68,end.direction_to(v.p),5.1,g.kind)
			w.fx.emit("spall",end+Vector3.UP*0.19,v.center(),1.0)

func _tag(g: Build.Mount,e,power: float,delay: float) -> void:
	active.append(Stroke.new(g,e,e.center(),Vector3.UP,power,delay))

static func _shards(w,s: Stroke) -> void:
	var g := s.mount
	var radius: float = (1.91+g.rank*0.18)*w.gear.blast_scale()
	w.arsenal._explode(w,g.kind,s.point,s.power,radius)
	var tip := s.point+Vector3.UP*0.69
	var pieces := 5+g.rank*2
	var skip := []
	for v in w.enemies:
		if v.p.distance_squared_to(s.point)<pow(radius+v.radius,2.0):
			skip.append(v)
	for i in pieces:
		var next = _next(w,null,s.point,4.68+radius,skip)
		if not next:
			break
		skip.append(next)
		var dir := s.point.direction_to(next.p)
		w.fx.emit("spall",tip,next.center(),float(i))
		w._hit(next,s.power*0.59,dir,2.4,g.kind)
		if g.rank==2:
			for v in w.enemies:
				if v.hp<=0 or v==next or skip.has(v): continue
				var rel: Vector3 = v.p-next.p
				if rel.length_squared()<4.0 and rel.dot(dir)>0.0 and absf(rel.cross(dir).y)<v.radius+0.23:
					w.fx.emit("spall",next.center(),v.center(),float(i))
					w._hit(v,s.power*0.46,dir,1.71,g.kind)
					skip.append(v)
					break

static func _reel(w,s: Stroke,dt: float) -> void:
	# Retreat towards a stand-off point, never into the player's collision hull.
	var line: Vector3 = s.point.slide(Vector3.UP)
	var end: Vector3 = w.player
	var d := line.distance_to(end)
	var near := maxf(0.0,d-3.65)
	var next := line.move_toward(end,minf(near,dt*maxf(14,near/maxf(s.clock,dt))))
	s.point = next+Vector3.UP*move_toward(s.point.y,0.64,dt*3.5)
	var g := s.mount
	for v in w.enemies:
		if v.hp<=0: continue
		if not s.struck.has(v):
			var mark := line if line.is_equal_approx(next) else Geometry3D.get_closest_point_to_segment(v.p,line,next)
			if mark.distance_squared_to(v.p)>pow(v.radius+0.43+0.17*g.rank,2):
				continue
			s.struck[v] = true
			w._hit(v,s.power*(0.58+0.08*g.rank),-s.dir,1.38,g.kind)
		if not w.Encounter.is_elite(v.kind) and v.state==w.Act.WALK:
			var room: float = v.p.distance_to(end)-3.4
			if room>0.0:
				v.p = v.p.move_toward(next,minf(room,dt*19.0))
				v.impulse *= 0.65
			if g.rank==2 and room<=0.53:
				v.frozen = maxf(v.frozen,0.47)

static func _cut(w,g: Build.Mount,tip: Vector3,center: Vector3,dir: Vector3,power: float,sign_x: float) -> void:
	var diagonal := dir.rotated(Vector3.UP,sign_x*0.89)
	var radius := 2.48+g.rank*0.44
	var a := center-diagonal*radius
	var b := center+diagonal*radius
	if sign_x>0:
		w.fx.emit("shear",tip,center+Vector3.UP*0.58,radius)
	w.fx.emit("cut",a+Vector3.UP*0.61,b+Vector3.UP*0.61,sign_x)
	for e in w.enemies:
		if e.hp<=0: continue
		var nearest := Geometry3D.get_closest_point_to_segment(e.p,a,b)
		if e.p.distance_squared_to(nearest)<=pow(e.radius+0.57+0.092*g.rank,2.0):
			w._hit(e,power,diagonal,0.27 if sign_x>0 else 2.35,g.kind)
			if sign_x>0 and g.rank==2 and not w.Encounter.is_elite(e.kind):
				e.impulse = e.p.direction_to(center)*minf(7.8,e.p.distance_to(center)*9.0)
