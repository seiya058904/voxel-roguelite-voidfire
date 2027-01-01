extends RefCounted
## Attachments share the firing and contact events of their owning gun.
## Deferred impacts stay here until spent. Secondary hits cannot retrigger a link.
const Build := preload("build.gd")
const Gun := Build.Gun
const Chip := Build.Chip
const Encounter := preload("encounter.gd")
const NEXT := preload("kinetics.gd")
const INTAKE_SQ := 36.0

class Cast:
	var id: int
	var weapon: int
	var at: Vector3
	var start: Vector3
	var power: float
	var radius: float
	var life: float
	var age := 0.0
	var tick := 0
	var victim: RefCounted
	var other: RefCounted
	func _init(kind: int,source: int,p: Vector3,force: float,r: float,duration: float) -> void:
		id = kind
		weapon = source
		at = p
		start = p
		power = force
		radius = r
		life = duration
	func path() -> Vector3:
		var t := clampf(age/life,0,1)
		return start.lerp(at,t*t)+Vector3.UP*(sin(t*PI)*1.44)

var active: Array[Cast] = []
var ties: Array[Cast] = []
var rounds := 0
var coolant := 0

func reset() -> void:
	active.clear()
	ties.clear()
	rounds = 0
	coolant = 0

static func _secondary(w,v,weapon: int,power: float,origin: Vector3,force := 0.0) -> void:
	if v.hp<=0: return
	var dir := origin.slide(Vector3.UP).direction_to(v.p)
	w._hit(v,power,dir,force,weapon,true)

func _tie(w,v,gun: int) -> void:
	if v.hp<=0: return
	var other := NEXT._next(w,v,v.p,6.0)
	if not other: return
	# Pairing is one-to-one. New needles replace an older link at either end.
	for i in range(ties.size()-1,-1,-1):
		var c := ties[i]
		if c.victim==v or c.other==v or c.victim==other or c.other==other:
			ties.remove_at(i)
	var bond := Cast.new(Chip.NEEDLE,gun,v.center(),0.3,6,1)
	bond.victim = v
	bond.other = other
	ties.append(bond)
	w.fx.emit("thread",v.center(),other.center(),1.0)

func before(w,g: Build.Mount,v) -> void:
	if w.gear.modules[Chip.NEEDLE] and g.kind in Build.PARTNERS[Chip.NEEDLE]:
		_tie(w,v,g.kind)

static func can_deflect(w,orb) -> bool:
	return orb.hostile and orb.p.slide(Vector3.UP).distance_squared_to(w.player)<=20.25

func fired(w,g: Build.Mount,v,tip: Vector3,dir: Vector3,power: float) -> void:
	var m: PackedInt32Array = w.gear.modules
	if m[Chip.REVERSE] and g.kind in Build.PARTNERS[Chip.REVERSE]:
		var end := tip-dir*9.0
		w.fx.emit("reverse",tip,end,9.0)
		var origin := tip.slide(Vector3.UP)
		for other in w.enemies:
			if other.hp<=0 or other.age<0.16: continue
			var off: Vector3 = other.p-origin
			var d := -off.dot(dir)
			if d>0 and d<=9.0 and absf(off.cross(dir).y)<=0.32+other.radius:
				_secondary(w,other,g.kind,power*0.62,tip,1.26)
	if m[Chip.FAN] and g.kind in Build.PARTNERS[Chip.FAN]:
		var left := 2
		for j in range(w.orbs.size()-1,-1,-1):
			var orb = w.orbs[j]
			if not can_deflect(w,orb):
				continue
			w.fx.emit("deflect",tip,orb.p,1.0)
			w.orbs.remove_at(j)
			left -= 1
			if left==0: break
	if m[Chip.MIRROR] and g.kind in Build.PARTNERS[Chip.MIRROR]:
		var next := NEXT._next(w,v,v.p,5)
		if next:
			w.fx.emit("reflect",v.center(),next.center(),1.0)
			_secondary(w,next,g.kind,power*0.6,v.p)
	if m[Chip.TURBINE] and g.kind in Build.PARTNERS[Chip.TURBINE]:
		for j in range(w.cells.size()-1,-1,-1):
			var cell = w.cells[j]
			if cell.p.distance_squared_to(v.p)<=INTAKE_SQ:
				w.fx.emit("intake",cell.p+Vector3.UP*0.4,w.player+Vector3.UP*0.8,1.0)
				w.collect_cell(j)
	if m[Chip.ECLIPSE] and g.kind in Build.PARTNERS[Chip.ECLIPSE]:
		active.append(Cast.new(Chip.ECLIPSE,g.kind,v.p,power*0.56,2.15,0.62))
	if m[Chip.CRANE] and g.kind in Build.PARTNERS[Chip.CRANE]:
		var target
		var farthest := -1.0
		for other in w.enemies:
			if other.hp<=0 or other.age<0.16: continue
			var d2: float = w.player.distance_squared_to(other.p)
			if d2>farthest and d2<=w.REACH*w.REACH:
				target = other
				farthest = d2
		if target:
			var c := Cast.new(Chip.CRANE,g.kind,target.center(),power*0.68,0,0.34)
			c.start = tip
			c.victim = target
			active.append(c)

func hit(w,e,weapon: int,raw: float,actual: float) -> void:
	var m: PackedInt32Array = w.gear.modules
	for tie in ties:
		if tie.victim!=e and tie.other!=e: continue
		var partner = tie.other if tie.victim==e else tie.victim
		if partner.hp>0 and tie.victim.p.distance_squared_to(tie.other.p)<=100.0:
			w.fx.emit("thread",e.center(),partner.center(),0.5)
			_secondary(w,partner,tie.weapon,actual*tie.power,e.p)
		break
	if m[Chip.SPLIT] and weapon in Build.PARTNERS[Chip.SPLIT]:
		rounds += 1
		if rounds>=3:
			rounds = 0
			var used := []
			for i in 2:
				var next := NEXT._next(w,e,e.p,5,used)
				if not next: break
				used.append(next)
				w.fx.emit("split",e.center(),next.center(),1.0)
				_secondary(w,next,weapon,raw*0.65,e.p,0.56)
	if e.hp<=0:
		_spread(w,e,weapon,m)
		return
	if m[Chip.CAPACITOR]:
		if e.conduct_until>w.elapsed:
			e.conduct_until = 0.0
			w.fx.emit("discharge",e.center()+Vector3.UP*2.38,e.center(),1.0)
			_secondary(w,e,e.conductor,e.voltage,e.p)
		if weapon in Build.PARTNERS[Chip.CAPACITOR] and e.hp>0:
			e.conduct_until = w.elapsed+1.2
			e.voltage = raw*0.55
			e.conductor = weapon
	if m[Chip.DUET] and weapon in Build.PARTNERS[Chip.DUET] and e.hp>0:
		if e.blade_until>w.elapsed:
			e.blade_until = 0
			w.fx.emit("duet",e.center(),w.player,1.0)
			_secondary(w,e,weapon,raw*0.8,w.player,0.83)
		else:
			e.blade_until = w.elapsed+1.2
	if m[Chip.NEWT] and weapon in Build.PARTNERS[Chip.NEWT] and not e.carrier and e.hp>0:
		e.carrier = true
		var c := Cast.new(Chip.NEWT,weapon,e.p,raw*0.68,1.723,0.42)
		c.victim = e
		active.append(c)

static func _spread(w,e,weapon: int,m: PackedInt32Array) -> void:
	if m[Chip.SNOW] and (e.frozen>0 or weapon in Build.PARTNERS[Chip.SNOW]):
		var visible := false
		for other in w.enemies:
			if other.hp<=0 or other.age<0.16 or other.state!=w.Act.WALK or Encounter.is_elite(other.kind): continue
			if e.p.distance_squared_to(other.p)<=5.76:
				visible = visible or other.frozen<0.4
				other.frozen = maxf(other.frozen,0.46)
		if visible:
			w.fx.emit("snowfall",e.p,e.center(),2.4)
	if m[Chip.SPROUT] and (e.etched>0 or weapon==Gun.DEW):
		for i in 2:
			var seed
			var best := INF
			for other in w.enemies:
				if other.hp<=0 or other.etched>=1.0 or other.age<0.16: continue
				var d2: float = e.p.distance_squared_to(other.p)
				if d2>4.5*4.5: continue
				var score := d2+(21.0 if other.etched>0 else 0.0)
				if score<best:
					best = score
					seed = other
			if not seed: break
			seed.etched = 1.0
			w.fx.emit("seed",e.center(),seed.center(),1.0)

func blast(w,weapon: int,p: Vector3,power: float,radius: float,count: int) -> void:
	if w.gear.modules[Chip.COALS]:
		active.append(Cast.new(Chip.COALS,weapon,p,power*0.18,radius*0.72,0.9))
	if w.gear.modules[Chip.WASP] and count<2:
		var victim := NEXT._next(w,null,p,7)
		if victim:
			w.fx.emit("wasp",p+Vector3.UP*0.64,victim.center(),1.0)
			_secondary(w,victim,weapon,power*0.52,p,1.63)

func pickup(w) -> void:
	coolant += 1
	if coolant<3: return
	coolant = 0
	var wait := 0.0
	var target: Build.Mount
	for g in w.gear.guns:
		if g.cooldown>wait:
			target = g
			wait = g.cooldown
	if target:
		target.cooldown = maxf(0.0,wait-0.45)
		w.fx.emit("chill",w.player+Vector3.UP*0.61,target.pos,1.0)

static func expire(w,shield) -> void:
	if not w.gear.modules[Chip.QUIET]: return
	var exclude := []
	for i in shield.tick:
		var victim := NEXT._next(w,null,w.player,w.REACH,exclude)
		if not victim: victim = NEXT._next(w,null,w.player,w.REACH)
		if not victim: break
		exclude.append(victim)
		var from: Vector3 = w.player+Vector3.UP*1.12+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/3)
		w.fx.emit("feather",from,victim.center(),1.0)
		_secondary(w,victim,Gun.AEGIS,shield.power*0.50,from,0.73)

static func landing(w,order) -> void:
	if not w.gear.modules[Chip.KEEP] or order.arrived: return
	order.arrived = true
	var center: Vector3 = order.end
	w.fx.emit("bastion",center,order.dir,5.0)
	for v in w.enemies:
		if v.hp<=0 or v.age<0.16: continue
		var delta: Vector3 = (v.p-center).abs()
		if minf(delta.x,delta.z)<=0.19+v.radius and maxf(delta.x,delta.z)<=5.0:
			_secondary(w,v,order.gun.kind,order.power*0.64,center,1.37)

static func _apply(w,c: Cast,key: String) -> void:
	w.fx.emit(key,c.at,Vector3.UP,c.radius)
	for v in w.enemies:
		if v.hp<=0 or v.age<0.16: continue
		if c.at.distance_squared_to(v.p)<=pow(c.radius+v.radius,2):
			_secondary(w,v,c.weapon,c.power,c.at)

func step(w,dt: float) -> void:
	for i in range(ties.size()-1,-1,-1):
		var tie := ties[i]
		tie.age += dt
		if tie.age>=tie.life or tie.victim.hp<=0 or tie.other.hp<=0 or tie.victim.p.distance_squared_to(tie.other.p)>100:
			ties.remove_at(i)
	for i in range(active.size()-1,-1,-1):
		var c := active[i]
		c.age += dt
		var done := c.age+0.000001>=c.life
		match c.id:
			Chip.COALS:
				while c.tick<3 and c.age+0.000001>=float(c.tick+1)*0.3:
					_apply(w,c,"cinder")
					c.tick += 1
			Chip.NEWT:
				c.at = c.victim.p
				if done:
					c.victim.carrier = false
					_apply(w,c,"seedfire")
			Chip.ECLIPSE:
				if done: _apply(w,c,"eclipse")
			Chip.CRANE:
				if c.victim.hp<=0:
					c.victim = NEXT._next(w,null,c.at,5)
					if not c.victim:
						active.remove_at(i)
						continue
				c.at = c.victim.center()
				if done:
					w.fx.emit("feather",c.path()+Vector3.UP*0.57,c.at,1.0)
					_secondary(w,c.victim,c.weapon,c.power,c.start,1.39)
		if done:
			active.remove_at(i)
