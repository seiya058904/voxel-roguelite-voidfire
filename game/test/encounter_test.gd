extends SceneTree
## Focused regression fixtures. Run with --headless --path game --script res://test/encounter_test.gd.
const World := preload("res://battle/world.gd")
const Fight := preload("res://battle/encounter.gd")
const Foe := preload("res://art/foe.gd")
const DT := 1.0/60.0
var checks := 0
var errors := 0

func _check(pass_test: bool, label: String) -> void:
	checks += 1
	if not pass_test:
		errors += 1
		push_error(label)

func _initialize() -> void:
	_roster()
	_boundaries()
	_status()
	_support()
	_rematches()
	_hazard_timing()
	_boss_exits()
	_phases()
	print("ENCOUNTER_TEST checks=",checks," failures=",errors)
	quit(int(errors>0))

func _world() -> World:
	var w := World.new(41037)
	w.timer = 99.0
	w.gear.guns[0].cooldown = 99.0
	w.player = Vector3.BACK*3.0
	return w

func _roster() -> void:
	var count := Fight.NAMES.size()
	for list in [Fight.HINTS,Fight.TAGS,Fight.RADIUS,Fight.LIFE,Fight.SPEED,Fight.HIT_Y,Fight.DROPS,Foe.NAMES]:
		_check(list.size()==count,"species table length")
	var regular := 0
	var elite := 0
	var bosses := 0
	for kind in count:
		if Fight.is_elite(kind):
			if Fight.is_boss(kind): bosses += 1
			else: elite += 1
		else:
			regular += 1
		var w := _world()
		var e := w.summon(kind,Vector3.ZERO)
		var events := {}
		w.fx.connect(func(key,a,b,power):events[key] = [a,b,power])
		e.cd = 0
		for i in 220:
			w.step(DT,Vector3.ZERO)
			if w.gear.hp==0:
				break
		_check(events.has("hurt") if kind in [0,4,Fight.Kind.SKEWER,Fight.Kind.ROLL,Fight.Kind.FERRET] else events.has("warn"),"active behavior %s"%Fight.NAMES[kind])
		_check(e.p.is_finite() and e.p==e.p.clamp(-w.LIMIT,w.LIMIT),"finite position %s"%Fight.NAMES[kind])
	print("species regular=",regular," elite=",elite," bosses=",bosses)
	_check(regular==30 and elite==10 and bosses==Fight.Regents.PHASES.size()+1,"unique roster")

func _boundaries() -> void:
	var damage_zones := 0
	var projectiles := 0
	var missing := []
	var attacks := {}
	for kind in Fight.NAMES.size():
		if kind in [0,4,Fight.Kind.SKEWER,Fight.Kind.ROLL,Fight.Kind.FERRET]: continue
		for tier in (3 if Fight.is_boss(kind) else 1):
			for cycle in (4 if Fight.is_elite(kind) else 1):
				var w := _world()
				if kind in [5,Fight.Kind.TOP]: w.player.z = 2.0
				var e := w.summon(kind,Vector3.ZERO)
				e.age = 3
				e.tier = tier
				e.cycle = cycle
				e.cd = 0.0
				if kind in [3,11,12] and cycle>=2:
					e.hp = e.max_hp*0.42
				w.step(DT,Vector3.ZERO)
				_check(e.state==World.Act.WIND and not e.zones.is_empty(),"windup geometry kind=%s cycle=%d"%[kind,cycle])
				if e.zones.is_empty():
					continue
				attacks[e.attack] = true
				var locked: Vector3 = e.target
				var zones := e.zones.duplicate()
				var hp := w.gear.hp
				var velocity := []
				for z: Fight.Zone in zones:
					_check(z.a==z.a.clamp(-w.LIMIT,w.LIMIT) and z.b==z.b.clamp(-w.LIMIT,w.LIMIT),"locked footprint in bounds")
					if z.form==Fight.Form.SHOT:
						projectiles += 1
						velocity.append(z.velocity)
						_check(z.velocity.normalized().dot(z.a.direction_to(z.b))>0.99999,"projectile heading follows warning")
						continue
					if z.form==Fight.Form.SUPPORT:
						_check(is_inf(z.clearance(z.a,w.PLAYER_R)),"support is non-damaging")
						continue
					damage_zones += 1
					if z.form==Fight.Form.COURSE:
						for u in [0.125,0.5,0.875]:
							var cross := Vector3.UP.cross(z.orbit.tangent(u))
							for s in [-1,1]:
								for delta in [-0.02,0.02]:
									var p: Vector3 = z.orbit.at(u)+cross*float(s)*(z.radius+w.PLAYER_R+delta)
									_check((z.clearance(p,w.PLAYER_R)<0)==(delta<0),"both comet edges")
									_check(is_finite(z.orbit.arrival(p,w.PLAYER_R,0.0))==(delta<0),"arrival agrees")
						continue
					if z.form==Fight.Form.TRACK:
						var cross := Vector3.UP.cross(z.a.direction_to(z.b))*signf(z.inner)
						var half_way := z.rail_point(0.5)
						_check(z.a.is_equal_approx(z.rail_point(0.0)) and z.b.is_equal_approx(z.rail_point(1.0)),"track endpoints")
						for s in [-1,1]:
							for delta in [-0.02,0.02]:
								var p: Vector3 = half_way+cross*float(s)*(z.radius+w.PLAYER_R+delta)
								_check((z.clearance(p,w.PLAYER_R)<0)==(delta<0),"both rail edges")
						continue
					if z.form==Fight.Form.PETAL:
						var normal := z.a.direction_to(z.b).cross(Vector3.UP)
						var middle := z.a.lerp(z.b,0.5)
						_check(z.clearance(middle,w.PLAYER_R)>0,"petal center clear")
						for s in [-1,1]:
							for delta in [-0.02,0.02]:
								var p: Vector3 = middle+normal*(z.inner+z.radius+w.PLAYER_R+delta)*float(s)
								_check((z.clearance(p,w.PLAYER_R)<0)==(delta<0),"outer petal edge")
						for tip in [z.a,z.b]:
							_check(z.clearance(tip,w.PLAYER_R)<0,"petal caps")
						continue
					if z.form in [Fight.Form.RING,Fight.Form.GONG]:
						var radial := Vector3.RIGHT
						if z.form==Fight.Form.GONG:
							radial = z.axis.cross(Vector3.UP)
							for s in [-1,1]:
								var gap := z.a+z.axis*((z.inner+z.radius)*0.5)*float(s)
								_check(z.clearance(gap,w.PLAYER_R)>0,"bell gates stay clear")
						for delta in [-0.02,0.02]:
							var inside: Vector3 = z.a+radial*(z.inner-w.PLAYER_R+delta)
							var outside: Vector3 = z.a+radial*(z.radius+w.PLAYER_R+delta)
							_check((z.clearance(inside,w.PLAYER_R)<0)==(delta>0),"inner edge")
							_check((z.clearance(outside,w.PLAYER_R)<0)==(delta<0),"outer edge")
						continue
					var center := z.a.lerp(z.b,0.5)
					var side := Vector3.RIGHT if z.a==z.b else z.a.direction_to(z.b).cross(Vector3.UP)
					for offset in [-0.02,0.02]:
						var at: Vector3 = center+side*(z.radius+w.PLAYER_R+offset)
						_check((z.clearance(at,w.PLAYER_R)<0)==(offset<0),"danger boundary kind=%s"%kind)
					for end in [z.a,z.b]:
						_check(z.clearance(end,w.PLAYER_R)<0,"endpoint caps included")
				w.player = Vector3(5,0,-6)
				e.frozen = 2.0
				for f in 100:
					Fight.ai(w,e,DT)
					if e.state!=World.Act.WIND:
						break
					_check(w.gear.hp==hp and e.target==locked and e.zones==zones and w.orbs.is_empty(),"locked warning remains stationary and harmless")
				_check(e.state!=World.Act.WIND,"freeze does not postpone a locked tell")
				for f in 137:
					if e.state not in [World.Act.DASH,World.Act.SEQUENCE]:
						break
					Fight.ai(w,e,DT)
				_check(e.state==World.Act.RECOVER and e.zones.is_empty(),"strike ends warning")
				_check(w.orbs.size()==velocity.size(),"one projectile per heading")
				for i in w.orbs.size():
					var orb := w.orbs[i]
					_check(orb.hostile and orb.source==kind and orb.v==velocity[i],"shot angle and owner")
	for art in Fight.Art.values():
		if art!=Fight.Art.IDLE and not attacks.has(art):
			missing.append(Fight.ARTS[art])
	_check(missing.is_empty(),"all unique attacks %s"%[missing])
	print("attack patterns=",attacks.size()," footprints=",damage_zones," shot headings=",projectiles)
	for kind in [5,7,9,11,12,13]:
		for offset in [-0.02,0.02]:
			var w := _world()
			if kind==5: w.player.z = 2.0
			var e := w.summon(kind,Vector3.ZERO)
			e.age = 2.0
			e.cd = 0.0
			e.cycle = int(kind==11)
			Fight.ai(w,e,DT)
			var z: Fight.Zone = e.zones[e.zones.size()/2]
			var side := Vector3.RIGHT if z.a==z.b else z.a.direction_to(z.b).cross(Vector3.UP)
			if kind==12:
				# The three bells overlap along X by the player's radius.
				side = Vector3.BACK
			w.player = z.a.lerp(z.b,0.5)+side*(z.radius+w.PLAYER_R+offset)
			var hp := w.gear.hp
			for f in 100:
				Fight.ai(w,e,DT)
				if e.state!=World.Act.WIND: break
			_check((w.gear.hp<hp)==(offset<0),"actual hit at ±2cm kind=%s offset=%f"%[kind,offset])

func _status() -> void:
	for kind in [0,3]:
		var w := _world()
		var e := w.summon(kind,Vector3.ZERO)
		e.cd = 2.0
		e.frozen = 0.6
		for i in 20:
			w.step(DT,Vector3.ZERO)
		_check(e.p.is_zero_approx()==(kind==0),"ordinary freeze, elite slowdown")
		for i in 20:
			w.step(DT,Vector3.ZERO)
		_check(e.frozen<=0 and not e.p.is_zero_approx(),"frost expires")

func _support() -> void:
	for kind in [8,10,12]:
		var w := _world()
		w.player = Vector3.BACK*7.0
		var e := w.summon(kind,Vector3.ZERO)
		var near := w.summon(0,Vector3.RIGHT*2.0)
		var far := w.summon(0,Vector3.LEFT*6.0)
		e.cd = 0
		e.cycle = 2 if kind==12 else 0
		for i in 88: Fight.ai(w,e,DT)
		_check((near.guard>0)==(kind!=10) and far.guard<=0,"guard allies in range only")
		_check(w.pending.size()==(0 if kind==8 else (4 if kind==12 else 2)),"summon count")
		for point in w.pending:
			_check(Vector3(point.x,0,point.z).distance_to(w.player)>=3.5,"no summon on player")
		var before := w.enemies.size()
		var added := w.pending.size()
		w.step(DT,Vector3.ZERO)
		_check(w.enemies.size()==before+added and w.pending.is_empty(),"commit queued summons once")

func _rematches() -> void:
	for wave in [2,11]:
		var w := _world()
		w.wave = wave
		var lion := w.summon(3,Vector3.ZERO)
		Fight._windup(w,lion,Fight.Art.DASH)
		_check(lion.zones.size()==(7 if wave==11 else 1),"rematch reveals all landing shots")
	for cycle in [0,2]:
		var w := _world()
		w.wave = 13
		var fox := w.summon(11,Vector3.ZERO)
		fox.cycle = cycle
		Fight._windup(w,fox,Fight.Art.VOLLEY)
		var max_gap := 0.0
		for i in range(1,fox.zones.size()):
			var gap: float = fox.zones[i].velocity.angle_to(fox.zones[i-1].velocity)
			_check(gap>0.27,"no doubled shot in a split fan")
			max_gap = maxf(max_gap,gap)
		_check(fox.zones.size()==7 and max_gap>0.55,"one broad opening, same shot count")

func _hazard_timing() -> void:
	var w := _world()
	w.wave = 14
	w.player = Vector3.BACK*11.0
	var boss := w.summon(Fight.FINAL,Vector3.ZERO)
	boss.age = 2.0
	boss.tier = 1
	Fight._windup(w,boss,Fight.Art.FEATHER)
	var heading: Fight.Zone = boss.zones[0]
	_check(heading.b.distance_to(heading.a)>11.0,"feather heading reaches distant player")
	Fight._windup(w,boss,Fight.Art.SEAL)
	var umbrella := w.summon(7,Vector3.RIGHT*2.0)
	Fight._windup(w,umbrella,Fight.Art.RAIN)
	_check(umbrella.delay-boss.delay>0.24,"predicted rain and seal do not land together")
	boss.state = World.Act.WALK
	boss.cd = 0.4
	w.player = boss.p
	var before := w.gear.hp
	Fight.ai(w,boss,DT)
	_check(w.gear.hp==before,"cross behind a folding wing without an unannounced hit")

func _boss_exits() -> void:
	# A single committed cast. Keep the current movement for 200 ms and
	# then use digital directions, optionally turning once by 45 degrees.
	var cases := 0
	var turns := 0
	for at: Vector3 in [Vector3.ZERO,Vector3(0,0,20),Vector3(31,0,0),Vector3(31,0,20)]:
		for delta: Vector3 in [Vector3(-0.5,0,0),Vector3(-4,0,-4),Vector3(-11,0,0)]:
			for incoming: Vector3 in [Vector3.ZERO,Vector3.BACK,Vector3.LEFT]:
				for tier in 3:
					for art in [Fight.Art.SEAL,Fight.Art.CORONA,Fight.Art.FEATHER]:
						var exit_route := _dodge(at,delta,incoming,tier,art)
						cases += 1
						turns += int(exit_route>=8)
						_check(exit_route>=0,"no route at %s from %s moving %s tier=%d attack=%s" % [at,delta,incoming,tier,art])
	print("boss evasion fixtures=",cases," required a turn=",turns)

func _dodge(at: Vector3, delta: Vector3, incoming: Vector3, tier: int, art: int) -> int:
	for option in 24:
		var w := _world()
		w.wave = 14
		w.player = at
		w.velocity = incoming*w.gear.speed()
		var e := w.summon(Fight.FINAL,at+delta)
		e.age = 2.0
		e.tier = tier
		Fight._windup(w,e,art)
		var before := w.gear.hp
		var heading := Vector3.RIGHT.rotated(Vector3.UP,PI/4*(option%8))
		var turn := 0 if option<8 else (1 if option<16 else -1)
		var next := heading.rotated(Vector3.UP,PI/4*turn)
		var ticks := ceili(e.delay/DT)
		for tick in ticks+(75 if art==Fight.Art.FEATHER else 2):
			w.step(DT,incoming if tick<12 else (heading if tick<ticks/2+6 else next))
			if w.gear.hp!=before:
				break
		if w.gear.hp==before:
			return option
	return -1

func _phases() -> void:
	var w := _world()
	w.wave = World.DURATION.size()-1
	var e := w.summon(Fight.FINAL,Vector3.ZERO)
	var transitions := []
	var attacks := []
	w.fx.connect(func(key,_a,_b,value):
		if key=="phase": transitions.append(int(value))
		if key=="warn": attacks.append(e.attack))
	var visible := 0
	for i in 720:
		w.step(DT,Vector3.ZERO)
		if e.tier==2 and not w.orbs.is_empty():
			visible += 1
		if e.tier<2:
			w._hit(e,1.0e6,Vector3.RIGHT,2.0,0)
			_check(is_equal_approx(e.hp,e.max_hp*Fight.THRESHOLDS[e.tier]),"one high hit cannot skip a phase")
		elif e.cycle==0 or e.state!=World.Act.WALK:
			w._hit(e,1.0e6,Vector3.RIGHT,2.0,0)
			_check(e.hp==1 and w.boss==e,"survive burst until the last phase lands")
		if e.tier==2 and e.state==World.Act.WALK and e.cycle>0:
			break
	_check(transitions==[1,2],"one transition per health gate")
	_check(attacks==[Fight.Art.SEAL,Fight.Art.CORONA,Fight.Art.FEATHER],"distinct opening in each phase")
	_check(Fight.damage_cap(e)==e.hp and not w.orbs.is_empty(),"unlock only after final shot")
	_check(visible>=50,"final feathers survive release tick and travel for a full recovery")
	print("boss phases=",transitions," openers=",attacks," final shot ticks before unlock=",visible)
	w._hit(e,1.0e6,Vector3.RIGHT,2.0,0)
	_check(w.boss==null and w.final_clock==0,"final kill starts outro")
	for i in 72: w.step(DT,Vector3.ZERO)
	_check(w.phase==World.Phase.CLEARED,"victory follows final death animation")
