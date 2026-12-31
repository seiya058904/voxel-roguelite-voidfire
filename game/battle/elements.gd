extends RefCounted
## Fields advance in game seconds. Each activation keeps its own contacts so
## two independent copies deal damage even when their visual effects overlap.
const Build := preload("build.gd")
const Gun := Build.Gun
const BREATH := 9.5
const RIDGE := 11.4
const WAVE_RADIUS := 9.0
const ORBIT_TIME := 0.87
const INTERCEPT := 2.83
const BEATS := 4
const COOL := 0.37
const LINGER := 0.42

class Field:
	var gun: Build.Mount
	var center: Vector3
	var dir: Vector3
	var power: float
	var age := 0.0
	var tick := 0
	var target: RefCounted
	var other: RefCounted
	var contacts := {}
	var second := {}
	var targets: Array[RefCounted] = []
	var radius := 0.0
	var life := 0.0

	func _init(g: Build.Mount,at: Vector3,heading: Vector3,amount: float) -> void:
		gun = g
		center = at
		dir = heading
		power = amount

	func orbital(time: float,opposite: bool) -> Vector3:
		var ratio := clampf(time/ORBIT_TIME,0.0,1.0)
		var r := radius*(1.0-smoothstep(0.37,1,ratio))
		return center+dir.rotated(Vector3.UP,ratio*TAU*1.1+(PI if opposite else 0.0))*r

var active: Array[Field] = []
var shields: Array[Field] = []

func reset() -> void:
	active.clear()
	shields.clear()

func shoot(w,g: Build.Mount,e,tip: Vector3,dir: Vector3,power: float) -> void:
	var f := Field.new(g,e.p,dir,power)
	f.target = e
	match g.kind:
		Gun.DRAGON:
			var origin := g.pos.slide(Vector3.UP)
			var reach := BREATH+1.64 if g.rank==2 else BREATH
			var end := origin+dir*reach
			f.radius = 2.97+0.47*g.rank
			w.fx.emit("dragon",tip,end+Vector3.UP*0.65,f.radius*reach/BREATH)
			for v in w.enemies:
				if v.hp<=0: continue
				var offset: Vector3 = v.p-origin
				var d := offset.dot(dir)
				if d<0 or d>reach or absf(offset.cross(dir).y)>0.36+v.radius+f.radius*d/BREATH:
					continue
				f.targets.append(v)
			f.life = 0.51
			_burn(w,f)
		Gun.PRISM:
			_prism(w,f,tip)
			return
		Gun.THUNDER:
			f.other = _pole(w,e,dir)
			f.life = 0.28-0.05*g.rank
			w.fx.emit("thunder",tip,e.center(),f.life)
			if f.other:
				w.fx.emit("polarize",e.center(),f.other.center(),f.life)
		Gun.SPIRE:
			f.center = g.pos.slide(Vector3.UP)
			f.life = 0.382
			w.fx.emit("spire",tip,f.center+dir*RIDGE,f.life)
			_spike(w,f)
		Gun.GONG:
			f.center = w.player
			f.radius = WAVE_RADIUS+g.rank*0.85
			f.life = 0.424 if g.rank<2 else 0.818
			w.fx.emit("gong",tip,f.center+Vector3.UP*0.72,f.radius)
		Gun.DEW:
			f.life = 0.926
			f.radius = 2.21+0.254*g.rank
			w.fx.emit("dew",tip,f.center,f.radius)
			_drip(w,f)
		Gun.SOLAR:
			f.radius = 3.1+g.rank*0.5
			f.life = ORBIT_TIME
			w.fx.emit("solar",tip,e.center(),f.radius)
		Gun.AEGIS:
			f.life = 0.48+0.04*g.rank
			f.tick = 1+g.rank
			f.center = w.player
			w.fx.emit("aegis",tip,e.center(),f.life)
			w._hit(e,power,dir,1.38,g.kind)
			shields.append(f)
			return
		_:
			return
	active.append(f)

func step(w,dt: float) -> void:
	for i in range(shields.size()-1,-1,-1):
		var shield := shields[i]
		shield.age += dt
		shield.center = w.player
		if shield.age>=shield.life:
			w.arsenal.links.expire(w,shield)
			shields.remove_at(i)
	for i in range(active.size()-1,-1,-1):
		var f := active[i]
		var g := f.gun
		w.arsenal.firing_rank = g.rank
		var previous := f.age
		f.age += dt
		match g.kind:
			Gun.DRAGON:
				if f.tick<3 and f.age>=0.164*f.tick:
					_burn(w,f)
			Gun.THUNDER:
				if f.age>=f.life:
					_storm(w,f)
			Gun.SPIRE:
				var count := 6+g.rank
				while f.tick<count and f.age>=f.tick*(f.life/count):
					_spike(w,f)
			Gun.GONG:
				_wave(w,f,previous)
			Gun.DEW:
				if f.tick<BEATS and f.age>=0.236*f.tick:
					_drip(w,f)
			Gun.SOLAR:
				_orbit(w,f,previous,dt)
		w.arsenal.firing_rank = 0
		if f.age>=f.life:
			active.remove_at(i)

static func _burn(w,f: Field) -> void:
	f.tick += 1
	for v in f.targets:
		if v.hp<=0: continue
		w._hit(v,f.power,f.dir,0.28,Gun.DRAGON)
		if f.tick>1:
			w.fx.emit("coal",v.center(),f.dir,float(f.tick))
		# One cloud per frozen contact, even if two dragons breathe together.
		if v.frozen>0 and v.scald<=0:
			v.scald = COOL
			w.fx.emit("steam",v.center(),Vector3.UP,1.84)
			for enemy in w.enemies:
				if enemy==v or enemy.hp<=0: continue
				if v.p.distance_squared_to(enemy.p)<pow(1.84+enemy.radius,2):
					# First two overlapping clouds from this breath hit in
					# full. Additional contacts keep their flash and impulse
					# but no longer multiply damage linearly per neighbour.
					var overlaps: int = f.contacts.get(enemy,0)
					f.contacts[enemy] = overlaps+1
					w._hit(enemy,f.power*1.52/maxi(1,overlaps),v.p.direction_to(enemy.p),3.1,Gun.DRAGON)

static func _prism(w,f: Field,tip: Vector3) -> void:
	var e := f.target
	var rank := f.gun.rank
	var origin: Vector3 = e.center()
	w.fx.emit("prism",tip,origin,float(rank))
	w._hit(e,f.power,f.dir,1.1,Gun.PRISM)
	var split := 2 if rank==0 else 3
	f.contacts[e] = true
	for i in split:
		var beam := f.dir.rotated(Vector3.UP,[0.64,-0.64,0.0][i])
		var score := -INF
		var next: RefCounted
		for v in w.enemies:
			if v.hp<=0 or f.contacts.has(v): continue
			var off: Vector3 = v.p-e.p
			var front := off.dot(beam)
			if off.length_squared()>67.24 or front<0: continue
			var weight := front-absf(off.cross(beam).y)*1.84
			if weight>score:
				score = weight
				next = v
		if next:
			beam = e.p.direction_to(next.p)
		var end := origin+beam*8.2
		if next:
			end.y = next.center().y
			if rank<2:
				end = next.center()
		w.fx.emit("spectrum",origin,end,float(i))
		if not next: continue
		f.contacts[next] = true
		w._hit(next,f.power*0.67,beam,0.75,Gun.PRISM)
		if rank<2: continue
		for v in w.enemies:
			if v.hp<=0 or f.contacts.has(v): continue
			var off: Vector3 = v.p-e.p
			var d := off.dot(beam)
			if d>0 and d<8.2 and absf(off.cross(beam).y)<v.radius+0.169:
				f.contacts[v] = true
				w._hit(v,f.power*0.67,beam,0.75,Gun.PRISM)

static func _pole(w,e,dir: Vector3) -> RefCounted:
	var best := -INF
	var pole: RefCounted
	for v in w.enemies:
		if v==e or v.hp<=0: continue
		var offset: Vector3 = v.p-e.p
		if offset.length_squared()>54.76: continue
		var distance := offset.length()
		var score := distance+0.36*absf(offset.cross(dir).y)+minf(2.0,v.hp*0.08)
		if score>best:
			pole = v
			best = score
	return pole

static func _storm(w,f: Field) -> void:
	var a: Vector3 = f.target.p
	var b: Vector3 = f.other.p if f.other else a
	var width: float = w.gear.storm_width()
	var rank := f.gun.rank
	w.fx.emit("bolt",a,b,width)
	for v in w.enemies:
		if v.hp<=0: continue
		var closest := a if a.is_equal_approx(b) else Geometry3D.get_closest_point_to_segment(v.p,a,b)
		if closest.distance_squared_to(v.p)>pow(width+v.radius,2):
			continue
		var direct: bool = v==f.target or v==f.other
		w._hit(v,f.power*(1.0 if direct else 0.68),f.dir,1.91,Gun.THUNDER)
	if rank==2 and f.other:
		# Arc from the surviving pole to the closest unmarked body.
		var nearest: RefCounted
		var reach := 4.8*4.8
		for v in w.enemies:
			if v==f.target or v==f.other or v.hp<=0: continue
			var d := b.distance_squared_to(v.p)
			if d<reach:
				reach = d
				nearest = v
		if nearest:
			w.fx.emit("chain",f.other.center(),nearest.center(),float(rank))
			w._hit(nearest,f.power*0.82,b.direction_to(nearest.p),0.91,Gun.THUNDER)

static func _spike(w,f: Field) -> void:
	var count := 6+f.gun.rank
	var dx := RIDGE/count
	var a := f.center+f.dir*f.tick*dx
	var b := a+f.dir*dx
	var width := 0.66+0.19*f.gun.rank
	f.tick += 1
	var fan := f.gun.rank==2 and f.tick==count
	if fan: width += 1.67
	w.fx.emit("icepeak",a,b,width)
	for v in w.enemies:
		if v.hp<=0 or f.contacts.has(v): continue
		var point := Geometry3D.get_closest_point_to_segment(v.p,a,b)
		if point.distance_squared_to(v.p)>pow(v.radius+width,2):
			continue
		f.contacts[v] = true
		w._hit(v,f.power,f.dir,0.84,Gun.SPIRE)
		v.frozen = maxf(v.frozen,0.48+0.083*f.gun.rank)

static func _wave(w,f: Field,previous: float) -> void:
	const OUT := 0.424
	if previous<OUT and f.age>OUT and f.gun.rank==2:
		_sweep(w,f,previous,OUT)
		previous = OUT
	_sweep(w,f,previous,f.age)

static func _sweep(w,f: Field,previous: float,current: float) -> void:
	var up := 0.424
	var back := current>up and f.gun.rank==2
	var r := f.radius*clampf(current/up if not back else (f.life-current)/(f.life-up),0,1)
	var before := f.radius*clampf(previous/up if previous<up else (f.life-previous)/(f.life-up),0,1)
	var inner := minf(r,before)
	var outer := maxf(r,before)
	var marks: Dictionary = f.second if back else f.contacts
	if f.tick==0 and back:
		f.tick += 1
		w.fx.emit("resound",f.center,f.dir,f.radius)
	for v in w.enemies:
		if v.hp<=0 or marks.has(v): continue
		var d := f.center.distance_to(v.p)
		if d>outer+v.radius or d<inner-v.radius: continue
		marks[v] = true
		var force := lerpf(5.5,1.57,clampf(d/f.radius,0,1))
		w._hit(v,f.power*(0.56 if back else 1.0),f.center.direction_to(v.p),force*(0.37 if back else 1.0),Gun.GONG)

static func _drip(w,f: Field) -> void:
	f.tick += 1
	w.fx.emit("bubble",f.center,f.dir,f.radius)
	var spread := f.gun.rank==2
	if spread: f.targets.clear()
	for v in w.enemies:
		if v.hp<=0 or f.center.distance_squared_to(v.p)>=pow(f.radius+v.radius,2):
			continue
		w._hit(v,f.power,f.dir,0.09,Gun.DEW)
		v.etched = maxf(v.etched,LINGER)
		if spread and f.targets.size()<4: f.targets.append(v)
	if not spread: return
	for v in w.enemies:
		if v.hp<=0 or v.etched>0.0: continue
		for source in f.targets:
			if v.p.distance_squared_to(source.p)<4.41:
				w.fx.emit("sprout",source.center(),v.center(),1.0)
				v.etched = LINGER
				w._hit(v,f.power,f.dir,0.22,Gun.DEW)
				break

static func _orbit(w,f: Field,previous: float,dt: float) -> void:
	var origin := f.center
	if f.target.hp>0:
		f.center = origin.move_toward(f.target.p,dt*7.4)
	for j in 2:
		var marks := f.contacts if j==0 else f.second
		var from := f.orbital(previous,j==1)+origin-f.center
		var to := f.orbital(f.age,j==1)
		var dir := from.direction_to(to)
		for v in w.enemies:
			if v.hp<=0 or marks.has(v): continue
			var p := from if from.is_equal_approx(to) else Geometry3D.get_closest_point_to_segment(v.p,from,to)
			if p.distance_squared_to(v.p)<=pow(v.radius+0.51,2):
				marks[v] = true
				w._hit(v,f.power,dir,1.05,Gun.SOLAR)
	if f.age<f.life: return
	w.fx.emit("sunset",f.center,f.dir,f.radius)
	if f.gun.rank==2:
		for v in w.enemies:
			if v.hp<=0: continue
			var d := f.center.distance_to(v.p)
			if d>=2.21 and d<=f.radius+v.radius:
				w._hit(v,f.power,f.center.direction_to(v.p),3.56,Gun.SOLAR)

func intercept(w,orb,at: Vector3) -> bool:
	if at.distance_squared_to(w.player)>INTERCEPT*INTERCEPT:
		return false
	# Consume a charge from the oldest live iris. One shot never spends two
	# shields. Ground warnings, collisions and boss slams remain dangerous.
	var shield := shields[0]
	var g := shield.gun
	shield.tick -= 1
	if shield.tick<=0: shields.pop_front()
	var to = w.arsenal._target(w,at,Gun.AEGIS)
	var impact := at+Vector3.UP*0.88
	var point: Vector3 = to.center() if to else impact-orb.v.normalized()*1.43
	w.arsenal.firing_rank = g.rank
	w.fx.emit("parry",impact,point,float(shield.tick))
	if to:
		w._hit(to,shield.power*1.28,at.direction_to(to.p),3.2,Gun.AEGIS)
	w.arsenal.firing_rank = 0
	return true
