extends RefCounted
## Context-sensitive hints. All queries are read-only and never consume a run's RNG.
const World := preload("res://battle/world.gd")
const Build := preload("res://battle/build.gd")
const Chip := Build.Chip
const HAZARDS := World.Encounter.NAMES
const HINTS := World.Encounter.HINTS

static func stat(b: Build, id: int, after: bool) -> String:
	var extra := id if after else -1
	var step := int(after)
	var total := 0.0
	match id:
		0:
			for gun in b.guns:
				total += 1.0/b.interval(gun,extra)
			return "%.1f 发/秒" % total
		1: return "%.1f" % b.volley(extra)
		2: return "%.2f m" % b.pickup_radius(extra)
		3: return "%d / %d" % [b.hp+step*3,b.max_hp+step*3]
		4: return "%d%%" % roundi(b.crit_rate(extra)*100)
		5: return "%d%%" % roundi(100*b.blast_scale(extra))
		6: return "%.2f m/s" % b.speed(extra)
		7: return "+%d" % (b.modules[7]+step)
		8: return "+%d%%" % (50*(b.modules[8]+step))
		9:
			if b.has_weapon(Build.Gun.THUNDER) and not b.has_weapon(Build.Gun.ARC):
				return "%.2f m" % (b.storm_width(extra)*2.0)
			return "%d%%" % roundi(b.arc_retention(extra)*100)
		10: return "%d%%" % (40*(b.modules[10]+step))
		11: return "+%d%%" % (40*(b.modules[11]+step))
	# Choice previews use the new level. During a purchase the level is unchanged.
	var enabled := b.modules[id]>0 or after
	if id>=Chip.SPLIT:
		return Build.Upgrades.LINK_VALUES[id-Chip.SPLIT] if enabled else "无"
	var level := b.level+int(b.choices.has(id) and after)
	match id:
		Chip.TOKEN: return "免费" if enabled else "3 枚"
		Chip.ABACUS,Chip.HEART: return "+1" if enabled else "0"
		Chip.GOURD: return "+3" if enabled else "0"
		Chip.PARASOL: return "1 次" if enabled else "0 次"
		Chip.LION: return "1 秒" if enabled else "0 秒"
		Chip.SKATES: return "%d%%" % mini(100,roundi(b.crit_rate()*100)+35*int(enabled))
		Chip.TRIPOD: return "+32%" if enabled else "0%"
		Chip.SWALLOW: return "%.2f m/s" % (b.speed()*(1.18 if enabled else 1.0))
		Chip.QUIVER: return "%.1f" % Build.Upgrades.arrow(level) if enabled else "0"
		Chip.DIE: return "第 5 击" if enabled else "无"
		Chip.DRUM: return "+45%" if enabled else "0%"
		Chip.SPYGLASS: return "200%" if enabled else "100%"
		Chip.SICKLE: return "25%" if enabled else "0%"
		Chip.THREAD: return "+27%" if enabled else "0%"
		Chip.DRILL: return "+18%" if enabled else "0%"
		Chip.FESTIVAL: return "%.1f" % Build.Upgrades.firework(level) if enabled else "0"
		Chip.PENDULUM: return "65%" if enabled else "100%"
	return ""

const STATS := Build.Upgrades.STATS
static func label(b: Build, id: int) -> String:
	if id==9 and b.has_weapon(Build.Gun.THUNDER) and not b.has_weapon(Build.Gun.ARC):
		return "雷网宽度"
	return STATS[id]

static func reason(w: World, id: int) -> String:
	var b := w.gear
	if b.hp*2 <= b.max_hp:
		if id == 3:
			return "低生命 · 立即修复"
		if id == 7:
			return "低生命 · 持续回复"
		if id==Chip.GOURD:
			return "低生命 · 紧急治疗"
		if id==Chip.PARASOL:
			return "抵挡一次伤害"
	match id:
		Chip.TOKEN:
			if w.wave<6: return "多刷新，找同款"
		Chip.ABACUS:
			if w.wave<5: return "积攒电池"
		Chip.LION:
			if b.modules[Chip.SHATTER]: return "受伤后冻住反击"
		Chip.HEART,Chip.SKATES:
			if b.modules[Chip.JETS] or b.modules[Chip.SWALLOW]:
				return "走位回血" if id==Chip.HEART else "移动攒暴击"
		Chip.SWALLOW:
			if b.modules[Chip.MAGNET]: return "磁吸加速"
		Chip.DIE:
			if b.modules[Chip.FESTIVAL]: return "暴击引燃花火"
		Chip.SPYGLASS:
			if b.has_weapon(Build.Gun.RAIL) or b.has_weapon(Build.Gun.BOW): return "远程贯穿"
		Chip.THREAD:
			if b.guns.size()>=3: return "多枪集火"
		Chip.DRILL:
			if w.boss or w.wave>=6: return "突破重甲"
		Chip.FESTIVAL:
			if b.modules[Chip.SCOPE] or b.modules[Chip.DIE]: return "暴击清场"
		Chip.PENDULUM:
			if w.orbs.size()>3: return "减速躲避飞弹"
	if Build.PARTNERS.has(id):
		var gun := b.partner(id)
		if gun>=0: return "联动 · "+Build.WEAPONS[gun][0]
		if id==Chip.SNOW and b.modules[Chip.LION]: return "联动 · 霜狮面"
	if id in [5,10] and b.allowed(id):
		return "扩大爆破范围" if id==5 else "爆破追加余震"
	if id == 8 and b.allowed(id):
		return "冻住后集火"
	if id == 9 and b.allowed(id):
		return "延长电弧链" if b.has_weapon(5) else "拓宽雷网"
	if id == 11 and (b.has_weapon(Build.Gun.SHEAR) or b.has_weapon(Build.Gun.RAM)):
		return "近战连击增伤"
	if id == 11 and b.has_weapon(3):
		return "近身散射增伤"
	if id==6 and w.boss:
		return "加速躲避重击"
	if id==2 and b.modules[7] > 0:
		return "加快拾取回血"
	if id==7 and b.modules[2] > 0 and b.modules[7] == 0:
		return "磁吸回血"
	if id==0 and b.has_weapon(1) and b.modules[0] < 3:
		return "缩短贯轨间隔"
	if id==1 and b.guns.size()>=3:
		return "%d 把武器增伤" % b.guns.size()
	if id==4 and b.has_weapon(0):
		return "连射暴击"
	return ""

static func suggested(w: World) -> int:
	for id in [3,Chip.GOURD,7,Chip.PARASOL,8,9,10,11,5,6,2,0,1,4]:
		if w.gear.choices.has(id) and not reason(w,id).is_empty():
			return id
	for id in w.gear.choices:
		if not reason(w,id).is_empty():
			return id
	return -1

static func distance_to_area(p: Vector3, e: World.Enemy) -> float:
	return World.Encounter.clearance(p,e,World.PLAYER_R)

static func _impact(e: World.Enemy,at: Vector3) -> float:
	if e.state not in [World.Act.WIND,World.Act.SEQUENCE] or e.kind==2: return INF
	var lead := -e.beat if e.state==World.Act.SEQUENCE else e.delay*(1-e.wind)
	var earliest := INF
	for z: World.Encounter.Zone in e.zones:
		if z.clearance(at,World.PLAYER_R)>=0: continue
		var due := lead+z.offset
		if z.form==World.Encounter.Form.TRACK:
			due += z.rail_entry(at,World.PLAYER_R)/World.Encounter.Regents.Line.SPEED
		elif z.form==World.Encounter.Form.COURSE:
			due += z.orbit.arrival(at,World.PLAYER_R,maxf(0.0,z.cursor-z.orbit.pad))
		earliest = minf(earliest,maxf(0.0,due))
	return earliest

static func escape(w: World) -> Vector3:
	# Only suggest an exit inside a locked danger zone, never during a safe pass.
	var danger: World.Enemy
	var soon := INF
	for e in w.enemies:
		var due := _impact(e,w.player)
		if due<soon:
			soon = due
			danger = e
	if not danger:
		return Vector3.ZERO
	var speed := w.speed()
	var base := w.gear.speed()
	var dt := 1.0/60.0
	var steps := floori(minf(soon,1.65)/dt)
	var duration := steps*dt
	var crossing: Array[World.Orb] = []
	for orb in w.orbs:
		if orb.hostile and orb.p.distance_to(w.player) <= (orb.v.length()+speed)*duration+3.0:
			crossing.append(orb)
	var best := -INF
	var result := Vector3.ZERO
	# Match the eight digital inputs and integrate the same acceleration as World.step.
	for i in 8:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8)
		var velocity := w.velocity
		var at := w.player
		var blocked := false
		var positions := PackedVector3Array()
		var legs := PackedByteArray()
		for orb in crossing:
			positions.append(Vector3(orb.p.x,0,orb.p.z))
			legs.append(int(orb.recalled))
		for tick in steps:
			velocity = World.steer(velocity,dir,speed if tick*dt<w.boosts.gust else base,dt)
			at = (at+velocity*dt).clamp(-World.LIMIT,World.LIMIT)
			velocity = World.wall_slide(at,velocity)
			# The game advances the player first, then sweeps each hostile orb.
			for j in crossing.size():
				if legs[j]==2: continue
				var a := positions[j]
				var orb := crossing[j]
				var b := w.orb_next(orb,a,at,dt,legs[j]==1)
				if orb.source==World.Encounter.Kind.RAY and b.is_equal_approx(orb.turn if not legs[j] else orb.home):
					legs[j] += 1
				positions[j] = b
				var nearest := a if a.is_equal_approx(b) else Geometry3D.get_closest_point_to_segment(at,a,b)
				if at.distance_to(nearest)<World.PLAYER_R+World.Encounter.SHOT_RADIUS+0.09:
					blocked = true
					break
			if blocked:
				break
		if blocked:
			continue
		var gap := distance_to_area(at,danger)
		if gap<0.11 or (at-w.player).dot(dir)<0.08:
			continue
		var safe := true
		for e in w.enemies:
			if e==danger or e.kind==2:
				continue
			if (e.state in [World.Act.WIND,World.Act.SEQUENCE] and distance_to_area(at,e)<0.18) or at.distance_to(e.p)<World.RADIUS[e.kind]+0.65:
				safe = false
				break
		if not safe:
			continue
		for j in positions.size():
			if legs[j]!=2 and at.distance_to(positions[j])<0.82:
				safe = false
				break
		var score := gap+dir.dot(w.velocity.normalized())*0.36
		if safe and score>best:
			best = score
			result = dir
	return result
