extends RefCounted
## Deployment orders are simulation objects. Effects can show their current
## paths, but dropping a renderer frame can never skip a strike or a pickup.
const Build := preload("build.gd")
const Gun := Build.Gun
const NEXT := preload("kinetics.gd")
const SWEEP := 7.0
const ARM := 0.238
const OPEN := 0.152
const CAST := 0.421
const FOLD := 0.247

class Order:
	var gun: Build.Mount
	var start: Vector3
	var dir: Vector3
	var power: float
	var target: RefCounted
	var pins: Array[RefCounted] = []
	var marks := {}
	var age := 0.0
	var life := 0.0
	var pos := Vector3.ZERO
	var end := Vector3.ZERO
	var heading := Vector3.RIGHT
	var timer := 0.0
	var count := 0
	var side := 1
	var reserve := 0.0
	var arrived := false

	func _init(g: Build.Mount,e,p: Vector3,v: Vector3,damage: float) -> void:
		gun = g
		start = p
		pos = p
		target = e
		end = e.p
		dir = v
		heading = v
		power = damage

	func glide(t: float) -> Vector3:
		var lift := Vector3.UP*1.52+dir.cross(Vector3.UP)*side*1.978
		return start.bezier_interpolate(start+dir*1.78+lift*0.76,end+lift-dir*1.34,end,t)

	func satellite(t: float) -> Vector3:
		var ratio := clampf((t-OPEN)/(life-OPEN),0,1)
		return end+dir*SWEEP*(ratio*2.0-1.0)

	func center() -> Vector3:
		var average := Vector3.ZERO
		for pin in pins:
			average += pin.p
		return average/float(pins.size())

var active: Array[Order] = []

func reset() -> void:
	active.clear()

func shoot(w,g: Build.Mount,e,tip: Vector3,dir: Vector3,power: float) -> void:
	var o := Order.new(g,e,tip,dir,power)
	var key := String(Build.WEAPONS[g.kind][5])
	w.fx.emit(key,tip,e.center(),float(g.rank))
	match g.kind:
		Gun.KITE:
			o.life = 0.415
			o.end = e.center()
			var sibling := NEXT._next(w,e,e.p,7.31)
			var other := Order.new(g,sibling if sibling else e,tip,dir,power)
			other.life = o.life+0.118
			other.end = other.target.center()
			other.side = -1
			active.append(other)
		Gun.FORT:
			o.life = 1.423
			o.timer = 0.253
			o.end = w.player.lerp(e.p,0.57)
		Gun.MINE:
			o.life = 1.5
			o.timer = ARM
			o.end = e.p.move_toward(w.player,0.87)
		Gun.GATE:
			o.life = 0.503
			o.pos = e.p
			# The exit always leads away from the hero, even against an edge.
			var v: Vector3 = w.player.direction_to(e.p)
			if v.is_zero_approx(): v = dir
			o.end = _exit(w,e.p,v)
			o.dir = e.p.direction_to(o.end)
		Gun.CLOCK:
			o.life = CAST
			o.reserve = e.recorded
		Gun.DAWN:
			o.life = 0.585
			o.dir = dir.cross(Vector3.UP)
			o.pos = o.satellite(0)
			if g.rank==2:
				var cross := Order.new(g,e,tip,dir,power*0.54)
				cross.life = o.life
				cross.age = -0.19
				cross.pos = cross.satellite(0)
				active.append(cross)
		Gun.LAMP:
			o.life = 1.182
			o.timer = 0.251
			o.end = e.center()
		Gun.LOOM:
			o.life = FOLD+0.246
			o.pins.append(e)
			while o.pins.size()<3:
				var best: RefCounted
				var max_area := -INF
				for foe in w.enemies:
					if foe.hp<=0 or o.pins.has(foe): continue
					var off: Vector3 = foe.p-e.p
					if off.length_squared()>55.5: continue
					var area := off.length_squared()*0.171
					if o.pins.size()==2:
						var edge: Vector3 = o.pins[1].p-e.p
						area += absf(edge.cross(off).y)
					if area>max_area:
						max_area = area
						best = foe
				if not best: break
				o.pins.append(best)
		_:
			return
	active.append(o)

static func _exit(w,p: Vector3,v: Vector3) -> Vector3:
	var best := p
	var score: float = w.player.distance_squared_to(p)
	for angle: float in [0.0,0.91,-0.91,1.76,-1.76]:
		var at := (p+v.rotated(Vector3.UP,angle)*6.4).clamp(-w.LIMIT,w.LIMIT)
		var weight: float = w.player.distance_squared_to(at)
		if weight>score and at.distance_squared_to(p)>6.25:
			best = at
			score = weight
	return best

func step(w,dt: float) -> void:
	for i in range(active.size()-1,-1,-1):
		var o := active[i]
		var before := o.age
		o.age += dt
		if o.age<0.0: continue
		w.arsenal.firing_rank = o.gun.rank
		match o.gun.kind:
			Gun.KITE: _flight(w,o)
			Gun.FORT: _sentry(w,o,dt)
			Gun.MINE: _trap(w,o)
			Gun.GATE:
				if before<OPEN and o.age>=OPEN: _fold(w,o)
			Gun.CLOCK:
				if o.age>=o.life or o.target.hp<=0: _replay(w,o)
			Gun.DAWN:
				if o.age>=OPEN: _scan(w,o)
			Gun.LAMP: _courier(w,o,dt)
			Gun.LOOM: _tension(w,o)
		w.arsenal.firing_rank = 0
		if o.age>=o.life: active.remove_at(i)

static func _flight(w,o: Order) -> void:
	var to := o.life-0.106
	if o.age>=to and o.count>0: return
	if o.target.hp<=0 and o.age<to*0.74:
		var next := NEXT._next(w,o.target,o.end.slide(Vector3.UP),6.33)
		if next:
			o.target = next
	if o.target.hp>0: o.end = o.target.center()
	var p := o.glide(clampf(o.age/to,0,1))
	var was := o.pos.slide(Vector3.UP)
	var now := p.slide(Vector3.UP)
	if not p.is_equal_approx(o.pos):
		o.heading = o.pos.direction_to(p)
	o.pos = p
	if o.gun.rank==2 and not was.is_equal_approx(now):
		for v in w.enemies:
			if v.hp<=0 or v==o.target or o.marks.has(v): continue
			var at := Geometry3D.get_closest_point_to_segment(v.p,was,now)
			if at.distance_squared_to(v.p)<pow(0.34+v.radius,2):
				o.marks[v] = true
				w._hit(v,o.power*0.46,o.dir,0.45,Gun.KITE)
	if o.age>=to:
		o.count = 1
		w.fx.emit("dive",o.pos,o.heading,float(o.side))
		w._hit(o.target,o.power,o.dir,1.05,Gun.KITE)

static func _sentry(w,o: Order,dt: float) -> void:
	var ratio := clampf(o.age/0.227,0,1)
	o.pos = o.start.lerp(o.end,ratio)+Vector3.UP*sin(ratio*PI)*1.29
	if ratio>=1.0:
		w.arsenal.links.landing(w,o)
	if o.count>=4: return
	if o.age<o.timer:
		if o.target and o.target.hp>0:
			var face := o.end.direction_to(o.target.p)
			if not face.is_zero_approx():
				o.heading = o.heading.lerp(face,1.0-exp(-dt*16.0)).normalized()
		return
	var reach := 8.5+o.gun.rank
	o.target = NEXT._next(w,null,o.end,reach)
	if not o.target:
		o.timer += 0.067
		return
	o.timer += 0.313
	o.count += 1
	var v := o.target
	o.heading = o.end.direction_to(v.p)
	if o.heading.is_zero_approx(): o.heading = o.dir
	var at := o.end+Vector3.UP*0.78
	for j in (2 if o.gun.rank==2 else 1):
		if j:
			v = NEXT._next(w,o.target,o.end,reach)
			if not v: break
		var side := o.heading.cross(Vector3.UP)*(-0.126 if (o.count+j)%2 else 0.126)
		var barrel := at+side+o.heading*0.627
		w.fx.emit("sentry",barrel,v.center(),float(j))
		w._hit(v,o.power*(0.72 if j else 1.0),o.end.direction_to(v.p),0.82,Gun.FORT)

func _trap(w,o: Order) -> void:
	var ratio := minf(1,o.age/o.timer)
	o.pos = o.start.lerp(o.end,ratio)+Vector3.UP*(1.395*sin(ratio*PI)+0.141)
	if o.age<o.timer: return
	w.arsenal.links.landing(w,o)
	var trigger := 1.6+0.2*o.gun.rank
	if o.age<o.life:
		var fired := false
		for v in w.enemies:
			if v.hp>0 and o.end.distance_squared_to(v.p)<=pow(trigger+v.radius,2):
				fired = true
				break
		if not fired: return
	var r: float = (2.52 if o.count==0 else 1.88)*w.gear.blast_scale()
	w.fx.emit("cash",o.pos,o.dir,r)
	w.arsenal._explode(w,Gun.MINE,o.pos,o.power,r)
	o.life = 0
	if o.gun.rank==2 and o.count==0:
		var next := Order.new(o.gun,o.target,o.pos,o.dir,o.power*0.58)
		next.end = (o.end+o.dir*4.1).clamp(-w.LIMIT,w.LIMIT)
		next.life = 1.5
		next.timer = ARM
		next.count = 1
		active.append(next)

static func _fold(w,o: Order) -> void:
	var r := 1.98+o.gun.rank*0.217
	for v in w.enemies:
		if v.hp<=0: continue
		var inside: bool = v.p.distance_to(o.pos)<r+v.radius
		if not inside and v.p.distance_to(o.end)>=r+v.radius: continue
		w._hit(v,o.power,o.dir,0.76,Gun.GATE)
		if not inside or v.hp<=0 or v.state!=w.Act.WALK or w.Encounter.is_elite(v.kind):
			continue
		if w.player.distance_squared_to(v.p)>42.25: continue
		var at: Vector3 = (o.end+(v.p-o.pos)*0.63).clamp(-w.LIMIT,w.LIMIT)
		if at.distance_squared_to(w.player)<v.p.distance_squared_to(w.player)+2.0: continue
		w.fx.emit("transit",v.center(),at+Vector3.UP*w.HIT_Y[v.kind],0.0)
		v.p = at
		if o.gun.rank==2:
			w._hit(v,o.power*0.55,o.dir,2.9,Gun.GATE)

static func _replay(w,o: Order) -> void:
	o.life = 0.0
	var v := o.target
	var ratio := 0.24+0.08*o.gun.rank
	var bonus := clampf((v.recorded-o.reserve)*ratio,0,1.4*o.power)
	if v.hp<=0:
		if o.gun.rank<2: return
		v = NEXT._next(w,v,v.p,6.04)
		if not v: return
	var p: Vector3 = v.center()
	var back := o.end
	# Guard scripted attacks and large enemies. Only unwind a nearby walk
	# that does not drop an enemy directly on the moving pilot.
	if v==o.target and v.state==w.Act.WALK and not w.Encounter.is_elite(v.kind):
		if back.distance_to(w.player)>1.74 and back.distance_to(v.p)<6.82:
			v.p = back
			v.impulse = Vector3.ZERO
	w.fx.emit("rewind",p,v.center(),bonus/o.power)
	w._hit(v,o.power+bonus,o.dir,1.13,Gun.CLOCK)

static func _scan(w,o: Order) -> void:
	var p := o.satellite(o.age)
	var width := 1.021+o.gun.rank*0.192
	for v in w.enemies:
		if v.hp<=0 or o.marks.has(v): continue
		var at := p if o.pos.is_equal_approx(p) else Geometry3D.get_closest_point_to_segment(v.p,o.pos,p)
		if v.p.distance_squared_to(at)<pow(width+v.radius,2):
			o.marks[v] = true
			w._hit(v,o.power,o.dir,2.1,Gun.DAWN)
			w.fx.emit("sunmark",v.center(),o.dir,1.0)
	o.pos = p

static func nearest_cell(w,at: Vector3) -> int:
	var best := 9.64*9.64
	var index := -1
	for i in w.cells.size():
		var d := at.distance_squared_to(w.cells[i].p)
		if d<best:
			best = d
			index = i
	return index

static func _courier(w,o: Order,dt: float) -> void:
	var p := o.pos
	if o.count==0:
		if o.target.hp>0:
			o.end = o.target.center()
		o.pos = o.glide(clampf(o.age/o.timer,0,1))
		if o.age>=o.timer:
			w._hit(o.target,o.power,o.dir,1.09,Gun.LAMP)
			o.count = 1
			o.timer = o.age+0.064
	elif o.age<0.94 and o.count<=1+o.gun.rank:
		if o.age>=o.timer:
			var index := nearest_cell(w,o.pos)
			if index<0:
				o.timer = o.age+0.064
			else:
				var to: Vector3 = w.cells[index].p+Vector3.UP*0.63
				o.pos = o.pos.move_toward(to,dt*24.8)
				if o.pos.distance_squared_to(to)<0.33:
					w.collect_cell(index)
					o.count += 1
					var v := NEXT._next(w,null,o.pos,10.6)
					var full := o.count==4
					if v:
						w.fx.emit("lantern",o.pos,v.center(),float(o.count))
						w._hit(v,0.42*o.power,o.dir,0.54,Gun.LAMP)
						if full:
							for other in w.enemies:
								if other==v or other.hp<=0 or v.p.distance_squared_to(other.p)>12.25:
									continue
								w.fx.emit("lantern",v.center(),other.center(),4.0)
								w._hit(other,0.42*o.power,o.dir,0.54,Gun.LAMP)
					o.timer = o.age+0.079
		else:
			o.pos += Vector3.UP*dt*2.62
	else:
		o.pos = o.pos.move_toward(o.gun.pos,dt*32.8)
		if o.pos.distance_squared_to(o.gun.pos)<0.13:
			o.life = 0
	if not p.is_equal_approx(o.pos): o.heading = p.direction_to(o.pos)

static func _tension(w,o: Order) -> void:
	if o.age<FOLD: return
	var mid := o.center()
	if o.count==0:
		o.count = 1
		for v in w.enemies:
			if v.hp<=0: continue
			var touched := false
			for j in o.pins.size():
				var a: Vector3 = o.pins[j].p
				var b: Vector3 = o.pins[(j+1)%o.pins.size()].p
				var p := a if a.is_equal_approx(b) else Geometry3D.get_closest_point_to_segment(v.p,a,b)
				if p.distance_squared_to(v.p)<pow(v.radius+0.48+0.06*o.gun.rank,2):
					touched = true
					break
			if touched:
				w._hit(v,o.power,v.p.direction_to(mid),2.73,Gun.LOOM)
		w.fx.emit("pluck",mid+Vector3.UP*0.86,o.dir,float(o.pins.size()))
	if o.age<o.life or o.gun.rank!=2 or o.pins.size()<3: return
	var a: Vector3 = o.pins[0].p
	var b: Vector3 = o.pins[1].p
	var c: Vector3 = o.pins[2].p
	if absf((a-b).cross(c-b).y)<0.13: return
	for v in w.enemies:
		if v.hp<=0: continue
		var pos: Vector3 = v.p
		var u := (b-a).cross(pos-a).y
		var h := (c-b).cross(pos-b).y
		var k := (a-c).cross(pos-c).y
		if minf(u,minf(h,k))>=-0.001 or maxf(u,maxf(h,k))<=0.001:
			w._hit(v,o.power*0.62,pos.direction_to(mid),2.83,Gun.LOOM)
