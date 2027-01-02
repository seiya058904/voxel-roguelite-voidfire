extends RefCounted
## One battery per run. World owns hostiles and applies every damage packet.
## Fire control keeps short target locks so six mounts don't rescan a crowd at 60 Hz.
const World := preload("world.gd")
const Build := preload("build.gd")
const Encounter := preload("encounter.gd")
const Gun := Build.Gun
const FAN_REACH := 10.8
const Kinetics := preload("kinetics.gd")
var kinetics := Kinetics.new()
const Elements := preload("elements.gd")
var elements := Elements.new()
const Devices := preload("devices.gd")
var devices := Devices.new()
const Couplings := preload("couplings.gd")
var links := Couplings.new()

class Pulse:
	var kind: int
	var p: Vector3
	var damage: float
	var radius: float
	var delay: float
	var remaining := 1
	var echo := false

class Disc:
	var p: Vector3
	var end: Vector3
	var damage: float
	var rank: int
	var outbound := true
	var hit := {}

var pulses: Array[Pulse] = []
var discs: Array[Disc] = []
var sights: Array[RefCounted] = []
var refresh := PackedFloat32Array()
# Scoped to the synchronous trigger. Event payloads such as beam heat and
# shell travel time remain available independently to the sound and VFX code.
var firing_rank := 0
var firing_mount: Build.Mount
# A delayed blast can arrive long after a different mount has fired.
var burst_source := -1
var burst_echo := false

func reset() -> void:
	firing_mount = null
	firing_rank = 0
	burst_source = -1
	burst_echo = false
	pulses.clear()
	kinetics.reset()
	elements.reset()
	devices.reset()
	links.reset()
	discs.clear()
	sights.resize(Build.CAPACITY)
	sights.fill(null)
	refresh.resize(Build.CAPACITY)
	refresh.fill(0)

func step(w, dt: float) -> void:
	if sights.is_empty():
		reset()
	for mount: Build.Mount in w.gear.guns:
		mount.previous = mount.pos
		mount.previous_aim = mount.aim
	links.step(w,dt)
	_fields(w,dt)
	_discs(w,dt)
	_missiles(w,dt)
	kinetics.step(w,dt)
	elements.step(w,dt)
	devices.step(w,dt)
	var gear: Build = w.gear
	var pos_k := 1.0-exp(-dt*19.0)
	for i in gear.guns.size():
		var g := gear.guns[i]
		g.pos = g.pos.lerp(w.anchor(i),pos_k)
		var fast_recoil := g.kind==Gun.WHEEL or g.kind==Gun.LASER or g.kind==Gun.TWIN
		g.recoil = maxf(0,g.recoil-dt*(11.0 if fast_recoil else 5.4))
		g.cooldown = maxf(0,g.cooldown)-dt
		refresh[i] -= dt
		var e = sights[i]
		if lock_lost(w,e) or not _in_range(w,g.pos,g.kind,e.p,g.rank) or (refresh[i] <= 0 and g.kind != Gun.LASER):
			e = _target(w,g.pos,g.kind,g.cover,g.rank)
			sights[i] = e
			refresh[i] = 0.12 + 0.008*i
		if not e:
			g.heat = 0
			g.focus_id = 0
			g.charge = maxf(0,g.charge-3.0*dt)
			continue
		if g.focus_id != e.get_instance_id():
			g.focus_id = e.get_instance_id()
			g.heat = 0
		var desired := g.pos.direction_to(e.center())
		if desired.is_zero_approx():
			desired = g.aim
		# A 180 degree reversal has no unique slerp axis.
		if g.aim.dot(desired) < -0.999:
			g.aim = g.aim.rotated(Vector3.UP,0.15)
		var turn := 27.0 + (7.0*g.rank if g.cover and g.kind==Gun.WHEEL else 0.0)
		g.aim = g.aim.slerp(desired,1.0-exp(-dt*turn)).normalized()
		if g.cooldown <= 0.27:
			g.charge = minf(1,g.charge+dt*4.8)
		if g.cooldown <= 0 and g.aim.dot(desired) > 0.997 and (g.kind != Gun.RAIL or g.charge >= 1):
			g.aim = desired
			_shoot(w,gear,g,e)

static func lock_lost(w,e) -> bool:
	return not e or e.hp<=0 or (e==w.boss and Encounter.damage_cap(e)<=0.0)

func _in_range(w, origin: Vector3, kind: int, p: Vector3, rank := 0) -> bool:
	if kind==Gun.GONG:
		return w.player.distance_squared_to(p)<=pow(Elements.WAVE_RADIUS+0.85*rank,2)+0.00002
	var reach := _local_reach(kind,rank)
	if reach>0:
		return p.distance_squared_to(Vector3(origin.x,0,origin.z)) <= reach*reach
	return p.distance_squared_to(w.player) <= w.REACH*w.REACH

static func _local_reach(kind: int, rank := 0) -> float:
	match kind:
		Gun.FAN: return FAN_REACH
		Gun.RAM: return Kinetics.PRESS
		Gun.SHEAR: return Kinetics.SPAN
		Gun.DRAGON: return Elements.BREATH+1.64 if rank==2 else Elements.BREATH
		Gun.SPIRE: return Elements.RIDGE
	return 0.0

func _target(w: World, origin: Vector3, kind: int, cover := false, rank := 0) -> RefCounted:
	var candidate: RefCounted
	var best := -INF
	var player: Vector3 = w.player
	var reach_sq: float = pow(Elements.WAVE_RADIUS+0.85*rank,2)+0.00002 if kind==Gun.GONG else w.REACH*w.REACH
	var reach := _local_reach(kind,rank)
	var local_sq := reach*reach
	var use_local := reach>0.0
	origin.y = 0
	# A guardian can finish a committed attack while locked to a phase
	# threshold. Use this window to clear its escort. Damage resistance on
	# entry and after a phase change still allows targeting the guardian.
	var protected = w.boss if w.boss and Encounter.damage_cap(w.boss)<=0.0 else null
	for e in w.enemies:
		if e.hp <= 0 or e.age < 0.16 or e==protected:
			continue
		var d2 := player.distance_squared_to(e.p)
		var near := origin.distance_squared_to(e.p)
		if (near > local_sq) if use_local else (d2 > reach_sq):
			continue
		var weight := -d2*0.65-near*0.35
		match kind:
			Gun.WHEEL:
				if cover:
					weight = -near*0.87-d2*0.13
			Gun.ROCKET, Gun.MORTAR, Gun.GRAVITY, Gun.FUSE, Gun.CLUSTER, Gun.DEW, Gun.SOLAR, Gun.THUNDER, Gun.DAWN, Gun.LOOM, Gun.LAMP:
				# The lead launcher keeps its long-range lock. Extra rocket
				# pods and upgraded mortar copies guard their own side.
				if cover:
					weight = -near*0.78-d2*0.22+0.35*minf(38,e.hp)
				else:
					weight = -absf(d2-48.0) + 1.2*minf(38,e.hp) - near*0.08
			Gun.HOOK:
				weight = -absf(d2-82.0)-near*0.07+minf(28.0,e.hp)
			Gun.RAIL, Gun.BLADE, Gun.BOW, Gun.SPIRE:
				weight += minf(e.hp,38.0)*0.65
			Gun.LASER, Gun.CLOCK:
				weight += minf(e.hp,145.0)
			Gun.DRAGON:
				if e.frozen>0: weight += 17.0
			Gun.FROST:
				if e.frozen > 0:
					weight -= 60.0
		if weight > best:
			best = weight
			candidate = e
	# Without an escort, holding every trigger also disables the player's
	# shield, deflector and battery collection at the peak of a boss attack.
	if not candidate and protected and protected.hp>0 and protected.age>=0.16:
		if _in_range(w,origin,kind,protected.p,rank) and support_target(w,kind,protected):
			return protected
	return candidate

static func support_target(w,kind: int,v) -> bool:
	if kind==Gun.AEGIS: return true
	if kind==Gun.LAMP: return Devices.nearest_cell(w,v.center())>=0
	if w.gear.modules[Build.Chip.FAN] and kind in Build.PARTNERS[Build.Chip.FAN]:
		for orb in w.orbs:
			if Couplings.can_deflect(w,orb): return true
	if w.gear.modules[Build.Chip.TURBINE] and kind in Build.PARTNERS[Build.Chip.TURBINE]:
		for cell in w.cells:
			if cell.p.distance_squared_to(v.p)<=Couplings.INTAKE_SQ: return true
	return false

func _shoot(w: World, gear: Build, g: Build.Mount, e) -> void:
	firing_rank = g.rank
	var tip := g.muzzle_origin()
	var force := Vector3(g.aim.x,0,g.aim.z).normalized()
	if force.is_zero_approx():
		force = Vector3.RIGHT
	g.cooldown += w.interval(g)
	if g.kind!=Gun.TWIN: g.discharge()
	g.charge = 0
	var power := gear.damage(g)
	var ray := Vector3(g.pos.x,0,g.pos.z)
	links.before(w,g,e)
	firing_mount = g
	match g.kind:
		Gun.WHEEL:
			w.fx.emit("round",tip,e.center(),g.rank)
			w._hit(e,power,force,0.92+0.46*g.rank,g.kind)
		Gun.RAIL:
			var end: Vector3 = ray + force*17.0 + Vector3.UP*e.center().y
			var width := 0.14+0.09*g.rank
			w.fx.emit("rail",tip,end,g.rank)
			for victim in w.enemies:
				var v: Vector3 = victim.p - ray
				var along := v.dot(force)
				if victim == e or (along >= 0 and along < 17 and absf(v.cross(force).y) <= w.RADIUS[victim.kind] + width):
					w._hit(victim,power,force,3.8,g.kind)
		Gun.ROCKET:
			var missile = w.Orb.new()
			missile.p = g.physical_tip()
			missile.rise = tip.y-missile.p.y
			missile.v = g.aim*8.0 + Vector3.UP*5.6
			missile.goal = e
			missile.cover = g.cover
			missile.damage = power
			missile.radius = gear.blast_radius(-1,g.rank)
			w.orbs.append(missile)
			w.fx.emit("salvo",tip,e.p,g.rank)
		Gun.FAN:
			# One hit per enemy, including those overlapping several visible traces.
			var angle := cos(deg_to_rad(26.0+g.rank*5.0))
			w.fx.emit("scatter",tip,ray+force*FAN_REACH+Vector3.UP*0.62,g.rank)
			for victim in w.enemies:
				var v: Vector3 = victim.p-ray
				if victim == e or (v.length_squared() <= FAN_REACH*FAN_REACH and v.dot(force) >= v.length()*angle):
					w._hit(victim,power,v.normalized(),4.6,g.kind)
		Gun.LASER:
			w.fx.emit("laser",tip,e.center(),g.heat)
			w._hit(e,power*(1.0+0.8*g.heat),force,0.0,g.kind)
			g.heat = minf(1,g.heat+0.10+0.02*g.rank)
		Gun.ARC:
			_chain(w,tip,e,power,g.rank,3+g.rank+gear.modules[9]*2)
		Gun.FROST:
			var radius := 2.28 + 0.14*g.rank
			w.fx.emit("frost",tip,e.center(),radius)
			for victim in w.enemies:
				if victim.hp > 0 and e.p.distance_to(victim.p) < radius + w.RADIUS[victim.kind]:
					w._hit(victim,power,force,0.12,g.kind)
					victim.frozen = maxf(victim.frozen,0.39+0.07*g.rank)
		Gun.GRAVITY:
			var radius := 3.3 + 0.24*g.rank
			w.fx.emit("gravity",tip,e.p,radius)
			_schedule(g.kind,e.p,power,radius,0.0,5)
		Gun.MORTAR:
			var travel := 0.46 - g.rank*0.04
			w.fx.emit("mortar",tip,e.p,travel)
			_schedule(g.kind,e.p,power,2.85*gear.blast_scale(),travel)
		Gun.BLADE:
			var disc := Disc.new()
			disc.p = g.pos
			disc.end = ray + force*16 + Vector3.UP*0.7
			disc.damage = power
			disc.rank = g.rank
			discs.append(disc)
			w.fx.emit("blade",tip,disc.end,g.rank)
		_:
			if g.kind>=Gun.KITE:
				devices.shoot(w,g,e,tip,force,power)
			elif g.kind>=Gun.DRAGON:
				elements.shoot(w,g,e,tip,force,power)
			else:
				kinetics.shoot(w,g,e,tip,force,power)
	firing_mount = null
	links.fired(w,g,e,tip,force,power)
	firing_rank = 0

func _chain(w: World, a: Vector3, enemy, power: float, rank: int, jumps: int) -> void:
	var struck := {}
	var retention: float = w.gear.arc_retention()
	for i in jumps+1:
		var next: Vector3 = enemy.center()
		w.fx.emit("arc" if i == 0 else "chain",a,next,rank)
		var at: Vector3 = enemy.p
		var force := Vector3(next.x-a.x,0,next.z-a.z).normalized()
		w._hit(enemy,power,force,0.54,Gun.ARC)
		if i == jumps:
			break
		struck[enemy] = true
		a = next
		power *= retention
		enemy = null
		var best := 4.65*4.65
		for victim in w.enemies:
			if victim.hp <= 0 or struck.has(victim):
				continue
			var d := at.distance_squared_to(victim.p)
			if d < best:
				enemy = victim
				best = d
		if not enemy:
			break

func _schedule(kind: int, p: Vector3, damage: float, radius: float, delay: float, count := 1, echo := false) -> void:
	var field := Pulse.new()
	field.kind = kind
	field.p = p
	field.damage = damage
	field.radius = radius
	field.delay = delay
	field.remaining = count
	field.echo = echo
	pulses.append(field)

func _explode(w: World, kind: int, p: Vector3, damage: float, radius: float, echo := false) -> void:
	var at := Vector3(p.x,0,p.z)
	var hits := 0
	for e in w.enemies:
		if e.hp>0 and e.p.distance_to(at) < radius + w.RADIUS[e.kind]:
			hits += 1
			w._hit(e,damage,at.direction_to(e.p),4.5,kind)
	var previous := burst_source
	var repeat := burst_echo
	burst_source = kind
	burst_echo = echo
	w.fx.emit("burst",p,Vector3.UP,radius)
	burst_source = previous
	burst_echo = repeat
	if not echo:
		links.blast(w,kind,at,damage,radius,hits)
	if not echo and w.gear.modules[10]:
		_schedule(kind,p,damage*0.4,radius,0.45,1,true)

func _fields(w: World,dt: float) -> void:
	for i in range(pulses.size()-1,-1,-1):
		var field := pulses[i]
		field.delay -= dt
		if field.delay > 0.00001:
			continue
		if field.kind == Gun.GRAVITY:
			w.fx.emit("vortex",field.p,field.p,field.radius)
			for e in w.enemies:
				var d := field.p.distance_to(e.p)
				if e.hp > 0 and d < field.radius + w.RADIUS[e.kind]:
					var pull: Vector3 = e.p.direction_to(field.p)
					w._hit(e,field.damage,pull,0.0,field.kind)
					if e.state == w.Act.WALK and e != w.boss:
						e.impulse = pull*minf(7.0,d*5.0)
		else:
			_explode(w,field.kind,field.p,field.damage,field.radius,field.echo)
		field.remaining -= 1
		if field.remaining == 0:
			pulses.remove_at(i)
		else:
			field.delay += 0.2

func _discs(w: World, dt: float) -> void:
	for i in range(discs.size()-1,-1,-1):
		var disc := discs[i]
		var from := Vector3(disc.p.x,0,disc.p.z)
		var dest: Vector3 = disc.end if disc.outbound else w.player+Vector3.UP
		var to := disc.p.move_toward(dest,dt*(26.0+disc.rank*3))
		w.fx.emit("spin",disc.p,to,disc.rank)
		disc.p = to
		to.y = 0
		var stationary := from.is_equal_approx(to)
		var center := from.lerp(to,0.5)
		var span := from.distance_to(to)*0.5 + 0.481 + 0.06*disc.rank
		for e in w.enemies:
			# Reject only points beyond a bounding sphere around the swept disc.
			var bound: float = span+World.RADIUS[e.kind]
			if e.hp <= 0 or center.distance_squared_to(e.p)>bound*bound or disc.hit.has(e):
				continue
			var nearest := from if stationary else Geometry3D.get_closest_point_to_segment(e.p,from,to)
			if e.p.distance_to(nearest) <= w.RADIUS[e.kind]+0.48+0.06*disc.rank:
				disc.hit[e] = true
				w._hit(e,disc.damage,from.direction_to(to),0.93,Gun.BLADE)
		if disc.p.is_equal_approx(dest):
			if disc.outbound:
				disc.outbound = false
				disc.hit.clear()
			else:
				discs.remove_at(i)

func _missiles(w: World, dt: float) -> void:
	for i in range(w.orbs.size()-1,-1,-1):
		var o = w.orbs[i]
		if o.hostile:
			continue
		o.time += dt
		if o.goal.hp <= 0:
			var another := _target(w,o.p,Gun.ROCKET,o.cover)
			if another:
				o.goal = another
		var dest: Vector3 = o.goal.center()
		o.v = o.v.lerp(o.p.direction_to(dest)*15.5,dt*9.0)
		o.p += o.v*dt
		if o.p.distance_squared_to(dest) < 0.28 or o.time >= 1.65:
			_explode(w,Gun.ROCKET,o.p,o.damage,o.radius)
			w.orbs.remove_at(i)
