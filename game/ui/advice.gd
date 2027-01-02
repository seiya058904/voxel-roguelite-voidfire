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

static var _dirs: Array[Vector3] = []
static var _px := PackedFloat32Array()
static var _pz := PackedFloat32Array()

static func _impact(e: World.Enemy,at: Vector3) -> float:
	if (e.state!=World.Act.WIND and e.state!=World.Act.SEQUENCE) or e.kind==2: return INF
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
		if (e.state!=World.Act.WIND and e.state!=World.Act.SEQUENCE) or e.kind==2:
			continue
		var due := _impact(e,w.player)
		if due<soon:
			soon = due
			danger = e
	if not danger:
		return Vector3.ZERO
	if _dirs.is_empty():
		for i in 8:
			_dirs.append(Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8))
	var speed := w.speed()
	var base := w.gear.speed()
	var dt := 1.0/60.0
	var steps := floori(minf(soon,1.65)/dt)
	var duration := steps*dt
	var stride := maxi(steps,1)
	if _px.size() < 8*stride:
		_px.resize(8*stride)
		_pz.resize(8*stride)
	var vel_norm := w.velocity.normalized()
	var gust_time := w.boosts.gust
	var lim_x := World.LIMIT.x
	var lim_z := World.LIMIT.z
	var accel_fast := dt*World.ACCELERATION*maxf(1.0,speed/Build.BASE_SPEED)
	var rev_fast := dt*World.REVERSE*maxf(1.0,speed/Build.BASE_SPEED)
	var accel_base := dt*World.ACCELERATION*maxf(1.0,base/Build.BASE_SPEED)
	var rev_base := dt*World.REVERSE*maxf(1.0,base/Build.BASE_SPEED)
	var gust_ticks := ceili(gust_time/dt) if gust_time>0.0 else 0
	var p0x := w.player.x
	var p0z := w.player.z
	var v0x := w.velocity.x
	var v0z := w.velocity.z

	# Compute only the 8 endpoints and bounding boxes first (fast-forwarding
	# constant-velocity segments in O(1)), then expand per-tick paths lazily
	# only for the top surviving candidate(s) that actually overlap an orb.
	var cand_idx := PackedInt32Array()
	var cand_score := PackedFloat32Array()
	var cand_ax := PackedFloat32Array()
	var cand_az := PackedFloat32Array()
	var cand_minx := PackedFloat32Array()
	var cand_maxx := PackedFloat32Array()
	var cand_minz := PackedFloat32Array()
	var cand_maxz := PackedFloat32Array()
	for i in 8:
		var dir := _dirs[i]
		var dx_dir := dir.x
		var dz_dir := dir.z
		var vx := v0x
		var vz := v0z
		var px := p0x
		var pz := p0z
		var pmin_x := px
		var pmax_x := px
		var pmin_z := pz
		var pmax_z := pz
		var tick := 0
		while tick < steps:
			var boosted := tick<gust_ticks
			var spd := speed if boosted else base
			var tx := dx_dir*spd
			var tz := dz_dir*spd
			var dvx := tx-vx
			var dvz := tz-vz
			var dv2 := dvx*dvx+dvz*dvz
			if dv2<=1e-12:
				var seg_end := mini(steps,gust_ticks) if boosted else steps
				var rem := seg_end-tick
				var end_x := px+vx*dt*rem
				var end_z := pz+vz*dt*rem
				if absf(end_x)<lim_x and absf(end_z)<lim_z:
					px = end_x
					pz = end_z
					if px<pmin_x: pmin_x = px
					elif px>pmax_x: pmax_x = px
					if pz<pmin_z: pmin_z = pz
					elif pz>pmax_z: pmax_z = pz
					tick = seg_end
					continue
			var reverse := (dx_dir*vx + dz_dir*vz) < 0.0
			var step_max := (rev_fast if reverse else accel_fast) if boosted else (rev_base if reverse else accel_base)
			if dv2<=step_max*step_max or dv2==0.0:
				vx = tx
				vz = tz
			else:
				var inv := step_max/sqrt(dv2)
				vx += dvx*inv
				vz += dvz*inv
			px = clampf(px+vx*dt,-lim_x,lim_x)
			pz = clampf(pz+vz*dt,-lim_z,lim_z)
			if absf(px)>=lim_x and vx*px>0.0: vx = 0.0
			if absf(pz)>=lim_z and vz*pz>0.0: vz = 0.0
			if px<pmin_x: pmin_x = px
			elif px>pmax_x: pmax_x = px
			if pz<pmin_z: pmin_z = pz
			elif pz>pmax_z: pmax_z = pz
			tick += 1
		var at := Vector3(px,0.0,pz)
		var gap := distance_to_area(at,danger)
		if gap<0.11 or (px-p0x)*dx_dir+(pz-p0z)*dz_dir<0.08:
			continue
		var safe := true
		for e in w.enemies:
			if e==danger or e.kind==2:
				continue
			var body_r: float = World.RADIUS[e.kind]+0.65
			var edx := px-e.p.x
			var edz := pz-e.p.z
			if edx*edx+edz*edz<body_r*body_r or ((e.state==World.Act.WIND or e.state==World.Act.SEQUENCE) and distance_to_area(at,e)<0.18):
				safe = false
				break
		if not safe:
			continue
		var score := gap+dir.dot(vel_norm)*0.36
		# Insert in descending score order (ties broken by lower i).
		var pos := cand_idx.size()
		cand_idx.append(i)
		cand_score.append(score)
		cand_ax.append(px)
		cand_az.append(pz)
		cand_minx.append(pmin_x)
		cand_maxx.append(pmax_x)
		cand_minz.append(pmin_z)
		cand_maxz.append(pmax_z)
		while pos>0 and score>cand_score[pos-1]:
			cand_idx[pos] = cand_idx[pos-1]
			cand_score[pos] = cand_score[pos-1]
			cand_ax[pos] = cand_ax[pos-1]
			cand_az[pos] = cand_az[pos-1]
			cand_minx[pos] = cand_minx[pos-1]
			cand_maxx[pos] = cand_maxx[pos-1]
			cand_minz[pos] = cand_minz[pos-1]
			cand_maxz[pos] = cand_maxz[pos-1]
			pos -= 1
		cand_idx[pos] = i
		cand_score[pos] = score
		cand_ax[pos] = px
		cand_az[pos] = pz
		cand_minx[pos] = pmin_x
		cand_maxx[pos] = pmax_x
		cand_minz[pos] = pmin_z
		cand_maxz[pos] = pmax_z
	if cand_idx.is_empty():
		return Vector3.ZERO
	var crossing: Array[World.Orb] = []
	for orb in w.orbs:
		if orb.hostile:
			var rlim: float = (orb.v.length()+speed)*duration+3.0
			if orb.p.distance_squared_to(w.player) <= rlim*rlim:
				crossing.append(orb)
	if crossing.is_empty() or steps==0:
		# Even at steps==0 check endpoint orb distance (<0.82).
		if crossing.is_empty():
			return _dirs[cand_idx[0]]
	var hit_r := World.PLAYER_R+World.Encounter.SHOT_RADIUS+0.09
	var hit_r_sq := hit_r*hit_r
	var end_r_sq := 0.82*0.82
	var has_pendulum: bool = w.gear.modules[Chip.PENDULUM]>0
	if not has_pendulum:
		# Precompute per-orb trajectory bounds and endpoints once across all candidates.
		var n_orb := crossing.size()
		var o_ray := PackedByteArray()
		var o_end_leg := PackedByteArray()
		var o_x0 := PackedFloat32Array()
		var o_z0 := PackedFloat32Array()
		var o_vx := PackedFloat32Array()
		var o_vz := PackedFloat32Array()
		var o_ex := PackedFloat32Array()
		var o_ez := PackedFloat32Array()
		var o_minx := PackedFloat32Array()
		var o_maxx := PackedFloat32Array()
		var o_minz := PackedFloat32Array()
		var o_maxz := PackedFloat32Array()
		var ray_paths: Dictionary = {}
		o_ray.resize(n_orb)
		o_end_leg.resize(n_orb)
		o_x0.resize(n_orb)
		o_z0.resize(n_orb)
		o_vx.resize(n_orb)
		o_vz.resize(n_orb)
		o_ex.resize(n_orb)
		o_ez.resize(n_orb)
		o_minx.resize(n_orb)
		o_maxx.resize(n_orb)
		o_minz.resize(n_orb)
		o_maxz.resize(n_orb)
		for j in n_orb:
			var orb := crossing[j]
			var ox := orb.p.x
			var oz := orb.p.z
			if orb.source==World.Encounter.Kind.RAY:
				o_ray[j] = 1
				var leg := int(orb.recalled)
				var rpx := PackedFloat32Array()
				var rpz := PackedFloat32Array()
				var rleg := PackedByteArray()
				rpx.resize(steps+1)
				rpz.resize(steps+1)
				rleg.resize(steps)
				rpx[0] = ox
				rpz[0] = oz
				var ominx := ox
				var omaxx := ox
				var ominz := oz
				var omaxz := oz
				var cur := Vector3(ox,0.0,oz)
				for tick in steps:
					rleg[tick] = leg
					if leg<2:
						var nxt := w.orb_next(orb,cur,cur,dt,leg==1)
						if nxt.is_equal_approx(orb.turn if leg==0 else orb.home):
							leg += 1
						cur = nxt
					rpx[tick+1] = cur.x
					rpz[tick+1] = cur.z
					if cur.x<ominx: ominx = cur.x
					elif cur.x>omaxx: omaxx = cur.x
					if cur.z<ominz: ominz = cur.z
					elif cur.z>omaxz: omaxz = cur.z
				o_end_leg[j] = leg
				o_ex[j] = cur.x
				o_ez[j] = cur.z
				o_minx[j] = ominx
				o_maxx[j] = omaxx
				o_minz[j] = ominz
				o_maxz[j] = omaxz
				ray_paths[j] = [rpx,rpz,rleg]
			else:
				o_ray[j] = 0
				o_end_leg[j] = int(orb.recalled)
				var ovx := orb.v.x*dt
				var ovz := orb.v.z*dt
				var oex := ox+ovx*steps
				var oez := oz+ovz*steps
				o_x0[j] = ox
				o_z0[j] = oz
				o_vx[j] = ovx
				o_vz[j] = ovz
				o_ex[j] = oex
				o_ez[j] = oez
				o_minx[j] = minf(ox,oex)
				o_maxx[j] = maxf(ox,oex)
				o_minz[j] = minf(oz,oez)
				o_maxz[j] = maxf(oz,oez)
		for ci in cand_idx.size():
			var blocked := false
			var ax_end := cand_ax[ci]
			var az_end := cand_az[ci]
			for j in n_orb:
				if o_end_leg[j]!=2:
					var edx := ax_end-o_ex[j]
					var edz := az_end-o_ez[j]
					if edx*edx+edz*edz<end_r_sq:
						blocked = true
						break
			if blocked:
				continue
			var pminx := cand_minx[ci]-hit_r
			var pmaxx := cand_maxx[ci]+hit_r
			var pminz := cand_minz[ci]-hit_r
			var pmaxz := cand_maxz[ci]+hit_r
			var filled := false
			for j in n_orb:
				if o_maxx[j]<pminx or o_minx[j]>pmaxx or o_maxz[j]<pminz or o_minz[j]>pmaxz:
					continue
				if not filled:
					filled = true
					var cdir := _dirs[cand_idx[ci]]
					var cx_dir := cdir.x
					var cz_dir := cdir.z
					var cvx := v0x
					var cvz := v0z
					var cpx := p0x
					var cpz := p0z
					for tick in steps:
						var boosted := tick<gust_ticks
						var spd := speed if boosted else base
						var reverse := (cx_dir*cvx + cz_dir*cvz) < 0.0
						var step_max := (rev_fast if reverse else accel_fast) if boosted else (rev_base if reverse else accel_base)
						var tx := cx_dir*spd
						var tz := cz_dir*spd
						var dvx := tx-cvx
						var dvz := tz-cvz
						var dv2 := dvx*dvx+dvz*dvz
						if dv2<=step_max*step_max or dv2==0.0:
							cvx = tx
							cvz = tz
						else:
							var inv := step_max/sqrt(dv2)
							cvx += dvx*inv
							cvz += dvz*inv
						cpx = clampf(cpx+cvx*dt,-lim_x,lim_x)
						cpz = clampf(cpz+cvz*dt,-lim_z,lim_z)
						if absf(cpx)>=lim_x and cvx*cpx>0.0: cvx = 0.0
						if absf(cpz)>=lim_z and cvz*cpz>0.0: cvz = 0.0
						_px[tick] = cpx
						_pz[tick] = cpz
				if o_ray[j]==0:
					var ox := o_x0[j]
					var oz := o_z0[j]
					var ovx := o_vx[j]
					var ovz := o_vz[j]
					var ab2 := ovx*ovx+ovz*ovz
					var inv_ab2 := 1.0/ab2 if ab2>1e-12 else 0.0
					for tick in steps:
						var px := _px[tick]
						var pz := _pz[tick]
						var dx := px-ox
						var dz := pz-oz
						if inv_ab2>0.0:
							var t := clampf((dx*ovx+dz*ovz)*inv_ab2,0.0,1.0)
							dx -= ovx*t
							dz -= ovz*t
						if dx*dx+dz*dz<hit_r_sq:
							blocked = true
							break
						ox += ovx
						oz += ovz
				else:
					var rp: Array = ray_paths[j]
					var rpx: PackedFloat32Array = rp[0]
					var rpz: PackedFloat32Array = rp[1]
					var rleg: PackedByteArray = rp[2]
					for tick in steps:
						if rleg[tick]==2: break
						var ox := rpx[tick]
						var oz := rpz[tick]
						var abx := rpx[tick+1]-ox
						var abz := rpz[tick+1]-oz
						var ab2 := abx*abx+abz*abz
						var dx := _px[tick]-ox
						var dz := _pz[tick]-oz
						if ab2>1e-12:
							var t := clampf((dx*abx+dz*abz)/ab2,0.0,1.0)
							dx -= abx*t
							dz -= abz*t
						if dx*dx+dz*dz<hit_r_sq:
							blocked = true
							break
				if blocked:
					break
			if not blocked:
				return _dirs[cand_idx[ci]]
		return Vector3.ZERO
	# Pendulum active: orb speed depends on player proximity, still prune by score & inline 2D math.
	var n_orb := crossing.size()
	var pos_x := PackedFloat32Array()
	var pos_z := PackedFloat32Array()
	var legs := PackedByteArray()
	pos_x.resize(n_orb)
	pos_z.resize(n_orb)
	legs.resize(n_orb)
	for ci in cand_idx.size():
		var blocked := false
		var cdir := _dirs[cand_idx[ci]]
		var cx_dir := cdir.x
		var cz_dir := cdir.z
		var cvx := v0x
		var cvz := v0z
		var cpx := p0x
		var cpz := p0z
		for tick in steps:
			var boosted := tick<gust_ticks
			var spd := speed if boosted else base
			var reverse := (cx_dir*cvx + cz_dir*cvz) < 0.0
			var step_max := (rev_fast if reverse else accel_fast) if boosted else (rev_base if reverse else accel_base)
			var tx := cx_dir*spd
			var tz := cz_dir*spd
			var dvx := tx-cvx
			var dvz := tz-cvz
			var dv2 := dvx*dvx+dvz*dvz
			if dv2<=step_max*step_max or dv2==0.0:
				cvx = tx
				cvz = tz
			else:
				var inv := step_max/sqrt(dv2)
				cvx += dvx*inv
				cvz += dvz*inv
			cpx = clampf(cpx+cvx*dt,-lim_x,lim_x)
			cpz = clampf(cpz+cvz*dt,-lim_z,lim_z)
			if absf(cpx)>=lim_x and cvx*cpx>0.0: cvx = 0.0
			if absf(cpz)>=lim_z and cvz*cpz>0.0: cvz = 0.0
			_px[tick] = cpx
			_pz[tick] = cpz
		for j in n_orb:
			pos_x[j] = crossing[j].p.x
			pos_z[j] = crossing[j].p.z
			legs[j] = int(crossing[j].recalled)
		for tick in steps:
			var px := _px[tick]
			var pz := _pz[tick]
			for j in n_orb:
				if legs[j]==2: continue
				var ox := pos_x[j]
				var oz := pos_z[j]
				var orb := crossing[j]
				var pdx := ox-px
				var pdz := oz-pz
				var scale := dt*0.65 if pdx*pdx+pdz*pdz<=16.0 else dt
				var bx: float
				var bz: float
				if orb.source!=World.Encounter.Kind.RAY:
					bx = ox+orb.v.x*scale
					bz = oz+orb.v.z*scale
				else:
					var goal := orb.home if legs[j]==1 else orb.turn
					var gx := goal.x-ox
					var gz := goal.z-oz
					var g2 := gx*gx+gz*gz
					var step_len := orb.v.length()*scale
					if g2<=step_len*step_len or g2==0.0:
						bx = goal.x
						bz = goal.z
						legs[j] += 1
					else:
						var inv := step_len/sqrt(g2)
						bx = ox+gx*inv
						bz = oz+gz*inv
						if absf(bx-goal.x)<1e-4 and absf(bz-goal.z)<1e-4:
							legs[j] += 1
				pos_x[j] = bx
				pos_z[j] = bz
				var abx := bx-ox
				var abz := bz-oz
				var ab2 := abx*abx+abz*abz
				var dx := px-ox
				var dz := pz-oz
				if ab2>1e-12:
					var t := clampf((dx*abx+dz*abz)/ab2,0.0,1.0)
					dx -= abx*t
					dz -= abz*t
				if dx*dx+dz*dz<hit_r_sq:
					blocked = true
					break
			if blocked:
				break
		if blocked:
			continue
		var ax_end := cand_ax[ci]
		var az_end := cand_az[ci]
		for j in n_orb:
			if legs[j]!=2:
				var edx := ax_end-pos_x[j]
				var edz := az_end-pos_z[j]
				if edx*edx+edz*edz<end_r_sq:
					blocked = true
					break
		if not blocked:
			return _dirs[cand_idx[ci]]
	return Vector3.ZERO
