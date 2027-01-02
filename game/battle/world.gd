extends RefCounted
## Fixed-step combat simulation. All gameplay positions are on the XZ plane.
const Build := preload("build.gd")
const Chip := Build.Chip
const Boosts := preload("boosts.gd")
enum Phase { FIGHT, CHOICE, SHOP, CLEARED, LOST }
enum Act { WALK, WIND, DASH, RECOVER, SEQUENCE }
const Arsenal := preload("arsenal.gd")
const Encounter := preload("encounter.gd")
const Campaign := preload("campaign.gd")
const Stations := preload("stations.gd")
const ARENA := Vector2(68,46)
const LIMIT := Vector3(ARENA.x*0.5-0.55,0,ARENA.y*0.5-0.55)
const START := Vector3(0,0,-8.5)
const HOVER := 1.08
const BOB := 0.102
const REACH := 14.2
const DURATION := Campaign.DURATION
const INTERVAL := Campaign.INTERVAL
const LIFE := Encounter.LIFE
const RADIUS := Encounter.RADIUS
const SPEED := Encounter.SPEED
const HIT_Y := Encounter.HIT_Y
const PLAYER_R := 0.42
const ACCELERATION := 121.0
const BRAKE := 158.0
const REVERSE := 168.0
const SLAM_RADIUS := 3.45
const MAX_CROWD := 420
const GRID_WIDTH := 40
const CELL_SIZE := 2.0

signal fx(key: String, a: Vector3, b: Vector3, value: float)
signal screen

class Enemy:
	var kind: int
	var radius: float
	var hp: float
	var max_hp: float
	var p: Vector3
	var dir: Vector3
	var impulse := Vector3.ZERO
	var departure := Vector3.ZERO
	var momentum := 0.0
	var haste := 0.0
	var segment := 0
	var echo := Vector3.ZERO
	var age := 0.0
	var cd := 0.5
	var state := Act.WALK
	var delay := 0.0
	var wind := 0.0
	var beat := 0.0
	var flash := 0.0
	var target := Vector3.ZERO
	var cycle := 0
	var slam := false
	var attack := 0
	var tier := 0
	var zones := []
	var guard := 0.0
	var frozen := 0.0
	var etched := 0.0
	var scald := 0.0
	var recorded := 0.0
	var last_gun := -1
	var blade_until := 0.0
	var conduct_until := 0.0
	var voltage := 0.0
	var conductor := -1
	var carrier := false
	var deflected := -1.0
	var lift := 0.0
	var lift_v := 0.0
	func center() -> Vector3:
		return p + Vector3.UP * (HIT_Y[kind] + lift)

class Orb:
	var p: Vector3
	var v: Vector3
	var goal: Enemy
	var time := 0.0
	var damage := 0.0
	var radius := 0.0
	var hostile := false
	var big := false
	var cover := false
	var source := 2
	var turn := Vector3.ZERO
	var home := Vector3.ZERO
	var recalled := false
	var rise := 0.0

	func visible_position() -> Vector3:
		return p+Vector3.UP*rise*(1.0-smoothstep(0.0,0.11,time))

class Cell:
	var p: Vector3
	var amount: int
	var age := 0.0

var arsenal := Arsenal.new()
var boosts := Boosts.new()
var pending: Array[Vector3] = []
var holes := PackedInt32Array()
var links := PackedInt32Array()
var payout := 0
var last_boss := -1
var final_clock := -1.0
var hit_flash := 0.0
var gear: Build
var rng := RandomNumberGenerator.new()
var seed_value: int
var enemies: Array[Enemy] = []
var orbs: Array[Orb] = []
var cells: Array[Cell] = []
var boss: Enemy
var phase := Phase.FIGHT
var station := 0
var wave := 0
var time := 0.0
var elapsed := 0.0
var timer := 0.0
var player := Vector3.ZERO
var previous_player := Vector3.ZERO
var velocity := Vector3.ZERO
var facing := Vector3(0.6,0,0.8)
var invincible := 0.0
var streak := 0
var boss_seen := false
var ending := false
var spawn_lane := 0
var last_hit := -1
# Scoped to the hit signal. Delayed fields and follow-up shots may land on
# the same tick as a different mount's trigger.
var hit_source := -1
var wave_kills := 0

func _init(value: int, start_gun: int = 0, site := 0) -> void:
	station = clampi(site,0,Stations.NAMES.size()-1)
	holes.resize(GRID_WIDTH*30)
	links.resize(MAX_CROWD)
	seed_value = value
	rng.seed = value
	gear = Build.new(value ^ 0x75A, start_gun)

func wave_name(index := -1) -> String:
	var i := wave if index<0 else index
	return Stations.ARRIVAL[station] if i==0 else Campaign.shift(station,i)

func remaining() -> float:
	return maxf(0,DURATION[wave]-time)

func set_phase(mode: int) -> void:
	phase = mode
	screen.emit()

func start_wave() -> void:
	gear.undo_state.clear()
	gear.final_wave = wave==DURATION.size()-1
	boosts.enter()
	wave_kills = 0
	arsenal.reset()
	pending.clear()
	payout = 0
	streak = 0
	boss_seen = false
	last_boss = -1
	hit_flash = 0.0
	final_clock = -1.0
	time = 0
	timer = 0
	ending = false
	invincible = 1.1
	boss = null
	player = START
	previous_player = START
	velocity = Vector3.ZERO
	facing = Vector3(0.6,0,0.8)
	enemies.clear()
	cells.clear()
	orbs.clear()
	var mounted := {}
	for i in gear.guns.size():
		var g := gear.guns[i]
		# Parallel rockets defend a flank from their first rank. Fusing back
		# to one pod restores the lead launcher's long-range preference.
		g.cover = mounted.has(g.kind) and (g.kind==Build.Gun.ROCKET or
			(g.rank>0 and g.kind in [Build.Gun.WHEEL,Build.Gun.MORTAR]))
		mounted[g.kind] = true
		g.pos = anchor(i)
		g.aim = Vector3(g.pos.x,0,g.pos.z).normalized()
		g.previous = g.pos
		g.previous_aim = g.aim
		g.ignition = 0
		g.cooldown = 0.1 + 0.05*i
		g.charge = 0
		g.recoil = 0
		g.focus_id = 0
		g.heat = 0
	for i in 8 + wave * 2:
		var point := border(i%4)
		var team: Array = Campaign.PACKS[wave]
		var kind: int = 0 if i < 6 or wave==0 else team[i%team.size()]
		summon(kind,player.lerp(point,0.70+0.06*(i%4)))

	set_phase(Phase.FIGHT)

func next_wave() -> void:
	if phase == Phase.SHOP and wave < DURATION.size()-1:
		wave += 1
		start_wave()

func level_up(index: int) -> void:
	if phase == Phase.CHOICE and gear.choose(index):
		resume()

func resume() -> void:
	if gear.xp >= gear.needed:
		gear.roll_choices()
		set_phase(Phase.CHOICE)
	elif ending:
		gear.open_shop()
		set_phase(Phase.SHOP)
	else:
		set_phase(Phase.FIGHT)

func _clear_wave() -> void:
	ending = true
	arsenal.reset()
	pending.clear()
	orbs.clear()
	enemies.clear()
	for c in cells:
		gear.collect(c.amount)
	cells.clear()
	gear.last_supply = wave==DURATION.size()-2
	if wave == DURATION.size()-1:
		set_phase(Phase.CLEARED)
	else:
		resume()

func border(side: int, intercept := false) -> Vector3:
	# Deploy around the player. Rotate blocked spawns inward at corners.
	var heading := atan2(velocity.z,velocity.x) if intercept else side*PI/2
	for attempt in 8:
		var a := heading+attempt*PI/2 + rng.randf_range(-0.74,0.74)
		var distance := rng.randf_range(11.6,14.6) if intercept else rng.randf_range(13.8,18.2)
		var p := player + Vector3(cos(a),0,sin(a))*distance
		p = p.clamp(-LIMIT,LIMIT)
		if p.distance_squared_to(player) > 108.0:
			return p
	return player + (Vector3.RIGHT if player.x < 0 else Vector3.LEFT)*14

func summon(kind: int, p: Vector3) -> Enemy:
	var e := Enemy.new()
	e.kind = kind
	e.radius = RADIUS[kind]
	e.p = p
	e.dir = p.direction_to(player)
	e.hp = LIFE[kind] * Campaign.LIFE_SCALE[wave]
	e.cd = rng.randf_range(0.55,1.2)
	if kind == 2 and wave >= 1:
		e.cd = rng.randf_range(0.23,0.56)
	enemies.append(e)
	if Encounter.is_elite(kind):
		if Campaign.champion(station,wave) == kind:
			e.hp = Campaign.CHAMPION_HP[wave]
		else:
			e.hp = LIFE[kind]
		e.cd = 0.38
		boss = e
		boss_seen = true
		last_boss = kind
		fx.emit("arrival" if Encounter.is_boss(kind) else "lion",p,p,kind)
	e.max_hp = e.hp
	return e

func queue_add(kind: int, point: Vector3) -> void:
	if enemies.size()+pending.size() < _capacity():
		pending.append(Vector3(point.x,kind,point.z))

func _capacity() -> int:
	return MAX_CROWD - int(not boss_seen and Campaign.champion(station,wave)>=0)

func _spawn(dt: float) -> void:
	var chief: int = Campaign.champion(station,wave)
	if chief >= 0 and not boss_seen and time >= Campaign.arrive(wave):
		var p := player + Vector3(-10.6 if player.x > 0 else 10.6,0,-4 if player.z > 0 else 4)
		summon(chief,p)
	timer -= dt
	var capacity := _capacity()
	capacity -= pending.size()
	if timer > 0 or enemies.size()>=capacity:
		return
	var progress: float = time/DURATION[wave]
	timer = INTERVAL[wave] * lerpf(1.14,0.78,progress)
	if wave>=3 and chief<0:
		# Two pushes per non-elite wave, with a return to the regular spawn
		# cadence in between. Leave the introductory waves unchanged.
		if fmod(time,13.0)>=7.5:
			timer *= 0.68
	if wave == 14 and boss and boss.tier==2:
		timer *= 1.32
	var pack: Array = Campaign.PACKS[wave]
	var kind: int = pack[rng.randi_range(0,pack.size()-1)]
	kind = Campaign.leader(station,wave,streak,kind,boss.tier if boss else -1)
	if wave==0 and time<7:
		kind = 0
	if streak % 4 == 0:
		spawn_lane = rng.randi_range(0,3)
	# Three groups press one edge. Once the rack is filling, let the fourth
	# approach the running line instead of always falling in behind the player.
	var intercept := wave>=3 and streak%4==3 and velocity.length_squared()>4.0
	var at := border(spawn_lane if streak%4<3 else (spawn_lane+2)%4,intercept)
	var outward := player.direction_to(at)
	var side := outward.cross(Vector3.UP)
	var count := mini(Campaign.pack_size(wave,streak),capacity-enemies.size())
	for i in count:
		var offset := side*float((i+1)/2)*(1.12 if i%2 else -1.12)
		if wave>=3 and count>=4 and i>0 and station!=Stations.Site.MARKET:
			var slot := Campaign.formation(station,i)
			offset = side*slot.x+outward*slot.y
		var flank := 4 if wave>=6 and i==3 else 0
		if i==1:
			flank = Campaign.flank(station,wave,streak,flank)
		elif i==4:
			flank = Campaign.ESCORT[wave]
		summon(kind if i==0 else flank,(at+offset).clamp(-LIMIT,LIMIT))
	streak += 1

func _hurt(n: int, p: Vector3, source: int) -> void:
	if invincible > 0.0 or gear.hp <= 0:
		return
	if boosts.absorb(self,p):
		return
	last_hit = source
	gear.hp = maxi(0,gear.hp-n)
	invincible = 0.85
	hit_flash = 1.0
	velocity += Vector3(p.x,0,p.z).direction_to(player) * 4
	fx.emit("hurt",player,p,n)
	boosts.respond(self)

func speed() -> float:
	return gear.speed()*(1.18 if boosts.gust>0 else 1.0)

func chance() -> float:
	return minf(1.0,gear.crit_rate()+(0.35 if boosts.sprint>0 else 0.0))

func interval(g: Build.Mount) -> float:
	return maxf(1.0/60.0,gear.interval(g)/boosts.tempo())

func _hit(e: Enemy, raw: float, dir: Vector3, force: float, weapon: int, secondary := false) -> void:
	if e.hp<=0 or raw<=0 or Encounter.damage_cap(e)<=0:
		return
	var crit := not secondary and boosts.roll(rng.randf()<chance(),gear.modules[Chip.DIE]>0)
	var d2 := player.distance_squared_to(e.p)
	var power := raw if secondary else raw * gear.impact_bonus(e.frozen>0,d2)
	if not secondary:
		power = boosts.amplify(self,e,power,d2,weapon)
	if e.etched>0 and weapon!=Build.Gun.DEW:
		power *= 1.15
	if e.guard > 0:
		power *= 0.20 if Encounter.is_boss(e.kind) else (0.87 if e.etched>0 else 0.60)
	if (e.kind==Encounter.Kind.SCARAB and e.state!=Act.RECOVER and e.etched<=0
			and not gear.modules[Chip.DRILL] and e.dir.dot(-dir.normalized())>0.46):
		power *= 0.47
		force *= 0.25
		if e.age>e.deflected+0.127:
			fx.emit("carapace",e.center(),e.dir,1.0)
			e.deflected = e.age
	# Execute only direct hits and only after armor. A frontal plate could
	# otherwise leave the victim alive even though the harvest cue had fired.
	if not secondary and gear.modules[Chip.SICKLE] and e.hp*4<e.max_hp and not Encounter.is_elite(e.kind):
		fx.emit("harvest",e.center(),player,1.0)
		power = e.hp
	var amount := minf(Encounter.damage_cap(e),power * (2.0 if crit else 1.0))
	if amount<=0:
		return
	gear.record_damage(weapon,amount)
	if weapon!=Build.Gun.CLOCK:
		e.recorded += amount
	e.hp -= amount
	e.flash = 1.0
	if not Encounter.is_elite(e.kind) and e.state == Act.WALK:
		e.impulse = (e.impulse+dir*force).limit_length(8.0)
		if force>3.3:
			e.lift_v = maxf(e.lift_v,force*0.86)
	var previous := hit_source
	hit_source = weapon
	fx.emit("critical" if crit else "hit",e.center(),dir,amount)
	hit_source = previous
	if e.hp <= 0:
		gear.kills += 1
		wave_kills += 1
		_reward(e)
		fx.emit("break",e.center(),dir,e.kind)
		if e.kind==Encounter.Kind.SKEWER:
			Encounter.District.split(self,e)
		if e == boss:
			boss = null
			if Encounter.is_boss(e.kind):
				final_clock = 0
		boosts.finish(self,e,crit,weapon,secondary)
	if not secondary and final_clock<0:
		arsenal.links.hit(self,e,weapon,raw,amount)

func _reward(e: Enemy) -> void:
	# Tokens refill with the wave clock. Banked rewards catch up on later kills.
	var budget: int = Campaign.PAYOUT[wave]
	var due := mini(budget,2+floori(budget*time/DURATION[wave]))-payout
	var amount := mini(due,Encounter.DROPS[e.kind])
	if Encounter.is_elite(e.kind):
		amount = maxi(0,amount)+6
	if amount <= 0:
		return
	payout += mini(maxi(0,due),Encounter.DROPS[e.kind])
	var c := Cell.new()
	c.amount = amount
	c.p = e.p
	cells.append(c)

func _overlap(a: Enemy,b: Enemy,reach: float) -> void:
	var v := b.p-a.p
	var d2 := v.length_squared()
	var shift := (v.normalized() if d2>0.00001 else Vector3.RIGHT)*(reach-sqrt(d2))*0.45
	if a.state == Act.WALK:
		a.p -= shift
	if b.state == Act.WALK:
		b.p += shift

func _separate() -> void:
	# Register only earlier enemies. One extra pass handles the larger elite.
	holes.fill(-1)
	var chief: Enemy
	for i in enemies.size():
		var e := enemies[i]
		if Encounter.is_elite(e.kind):
			chief = e
			continue
		var gx := clampi(int((e.p.x+34)/CELL_SIZE)+2,1,GRID_WIDTH-2)
		var gz := clampi(int((e.p.z+24)/CELL_SIZE)+2,1,28)
		var slot := gz*GRID_WIDTH + gx
		# Traverse the same 3x3 neighbours in insertion order without allocating
		# a three-element array for each enemy on each physics tick.
		for row in range(slot-GRID_WIDTH,slot+GRID_WIDTH+1,GRID_WIDTH):
			for k in range(row-1,row+2):
				var j := holes[k]
				while j>=0:
					var earlier := enemies[j]
					var reach := earlier.radius+e.radius
					if e.p.distance_squared_to(earlier.p)<reach*reach:
						_overlap(earlier,e,reach)
					j = links[j]
		links[i] = holes[slot]
		holes[slot] = i
	if chief:
		for other in enemies:
			var reach := chief.radius+other.radius
			if chief != other and chief.p.distance_squared_to(other.p)<reach*reach:
				_overlap(chief,other,reach)

func anchor(i: int) -> Vector3:
	var count := gear.guns.size()
	var a := TAU*i/count + (0.46 if count < 3 else 0.0) + sin(elapsed*1.25)*0.11
	var spread := count >= 5
	return player + Vector3(cos(a)*(2.52 if spread else 2.1),HOVER+sin(3.6*elapsed+2.0*i)*BOB,sin(a)*(2.82 if spread else 2.16))

func orb_motion(origin: Vector3,at: Vector3,v: Vector3,dt: float) -> Vector3:
	var motion := v*dt
	if gear.modules[Chip.PENDULUM] and origin.distance_squared_to(at)<=16.0:
		motion *= 0.65
	return motion

# A returning blade stops on its marked endpoint for the turn. The hint
# solver advances these same two legs on its own state, without mutating Orb.
func orb_next(o: Orb,origin: Vector3,at: Vector3,dt: float,recalled: bool) -> Vector3:
	var travel := orb_motion(origin,at,o.v,dt)
	if o.source!=Encounter.Kind.RAY:
		return origin+travel
	return origin.move_toward(o.home if recalled else o.turn,travel.length())

func _hostiles(dt: float) -> void:
	var hit_rad := PLAYER_R+Encounter.SHOT_RADIUS
	for i in range(orbs.size()-1,-1,-1):
		var o := orbs[i]
		if not o.hostile:
			continue
		var prev := Vector3(o.p.x,0,o.p.z)
		o.time += dt
		var end := orb_next(o,prev,player,dt,o.recalled)
		o.p = end+Vector3.UP*move_toward(o.p.y,0.76,dt*1.5)
		var at := prev if prev.is_equal_approx(end) else Geometry3D.get_closest_point_to_segment(player,prev,end)
		if not arsenal.elements.shields.is_empty() and arsenal.elements.intercept(self,o,at):
			orbs.remove_at(i)
			# A parry can kill the guardian. The victory beat starts now,
			# before another projectile in the same step can damage the pilot.
			if final_clock>=0: return
		elif at.distance_to(player) <= hit_rad:
			_hurt(2 if o.big else 1,o.p,o.source)
			orbs.remove_at(i)
			if gear.hp<=0: return
		elif o.source==Encounter.Kind.RAY and end.is_equal_approx(o.home if o.recalled else o.turn):
			if o.recalled:
				orbs.remove_at(i)
			else:
				o.recalled = true
				o.v = -o.v
				fx.emit("shave",o.p,o.v.normalized(),0.64)
		elif absf(o.p.x)>LIMIT.x+0.55 or absf(o.p.z)>LIMIT.z+0.55 or o.time>12:
			orbs.remove_at(i)

func _pickups(dt: float) -> void:
	var reach := gear.pickup_radius()
	var reach_sq := reach*reach
	var px := player.x
	var pz := player.z
	for i in range(cells.size()-1,-1,-1):
		var c := cells[i]
		c.age += dt
		var dx := c.p.x-px
		var dz := c.p.z-pz
		var d2 := dx*dx+dz*dz
		if d2>=reach_sq and c.age<=4.2:
			continue
		var distance := sqrt(d2)
		# Tether stragglers faster on the long return from the other end of
		# the arena. Capture on the crossing tick, even while running away.
		var travel := dt*clampf(18.0+distance*1.45,19.2,42.0)
		if distance>0.62+travel:
			c.p = c.p.move_toward(player,travel)
			continue
		collect_cell(i)

func collect_cell(index: int) -> void:
	var c := cells[index]
	cells.remove_at(index)
	var income := gear.coins
	var health := gear.hp
	gear.collect(c.amount)
	if gear.modules[Chip.COOLANT]:
		arsenal.links.pickup(self)
	if gear.modules[Chip.SWALLOW]:
		boosts.gust = 1.0
	if gear.hp>health:
		fx.emit("mend",player,player,gear.hp-health)
	fx.emit("pickup",player,c.p,gear.coins-income)

static func steer(current: Vector3, input: Vector3, speed: float, dt: float) -> Vector3:
	var force := BRAKE if input.is_zero_approx() else (REVERSE if input.dot(current)<0 else ACCELERATION)
	# Preserve the stock response time after stacking movement upgrades.
	return current.move_toward(input.limit_length()*speed,dt*force*maxf(1.0,speed/Build.BASE_SPEED))

static func wall_slide(at: Vector3, motion: Vector3) -> Vector3:
	if absf(at.x)>=LIMIT.x and motion.x*at.x>0:
		motion.x = 0
	if absf(at.z)>=LIMIT.z and motion.z*at.z>0:
		motion.z = 0
	return motion

func step(dt: float, input: Vector3) -> void:
	if phase != Phase.FIGHT:
		return
	if final_clock>=0:
		final_clock += dt
		if final_clock >= 1.15:
			_clear_wave()
		return
	time += dt
	elapsed += dt
	invincible -= dt
	hit_flash = maxf(0,hit_flash-dt*4.0)
	previous_player = player
	velocity = steer(velocity,input,speed(),dt)
	velocity.y = 0
	player = (player+velocity*dt).clamp(-LIMIT,LIMIT)
	velocity = wall_slide(player,velocity)
	if input.length_squared()>0.02:
		facing = input.normalized()
	boosts.tick(self,dt,previous_player.distance_to(player))
	if remaining()>0:
		_spawn(dt)
	_separate()
	for e in enemies:
		e.etched = maxf(0,e.etched-dt)
		e.scald = maxf(0,e.scald-dt)
		if e.lift_v!=0 or e.lift>0:
			e.lift = maxf(0.0,e.lift+e.lift_v*dt)
			e.lift_v = e.lift_v-dt*22 if e.lift>0 else 0.0
		Encounter.ai(self,e,dt)
	if gear.hp>0:
		arsenal.step(self,dt)
	# Attacks can split targets and enemy support can summon in the same
	# physics tick. Drain once, after both producers and before the next pack.
	for point in pending:
		summon(int(point.y),Vector3(point.x,0,point.z))
	pending.clear()
	if final_clock<0 and gear.hp>0:
		_hostiles(dt)
	if final_clock>=0:
		orbs.clear()
		enemies.clear()
		arsenal.reset()
		return
	if gear.hp>0:
		_pickups(dt)
	for i in range(enemies.size()-1,-1,-1):
		if enemies[i].hp<=0:
			enemies.remove_at(i)
	if gear.hp<=0:
		set_phase(Phase.LOST)
	elif remaining()<=0 and boss==null:
		_clear_wave()
	elif gear.xp>=gear.needed:
		resume()
