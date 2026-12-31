extends SceneTree
## Drop tests, deployment safety, front armour and scarce secondary targets.
const World := preload("res://battle/world.gd")
const E := World.Encounter
const K := E.Kind
const Fx := preload("res://battle/effects.gd")
const DT := 1.0/60
var checks := 0
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,why: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors<13: print("FAIL ",why)

func run() -> void:
	_groups()
	_beetle()
	_split()
	_range()
	_deaths()
	print("DISTRICT checks=",checks," failures=",errors)
	quit(int(errors!=0))

func make() -> World:
	var w := World.new(38821)
	w.gear.guns[0].cooldown = 999.0
	w.timer = 999.0
	return w

func _groups() -> void:
	var intro := {}
	var shapes := {}
	for site in World.Stations.NAMES.size():
		var slots: Array[Vector2] = [Vector2.ZERO]
		for i in range(1,8):
			var offset := World.Campaign.formation(site,i)
			for seen in slots:
				check(offset.distance_squared_to(seen)>1.0,"separated formation positions")
			slots.append(offset)
		check(not shapes.has(slots),"district-specific formation")
		shapes[slots] = true
		var pack := World.new(41037,0,site)
		pack.wave = 12
		pack.streak = 4
		pack._spawn(1.0/60)
		check(pack.enemies.size()==slots.size(),"unchanged wave 13 pack size")
		var anchor := pack.enemies[0].p
		var away := anchor.normalized()
		for i in pack.enemies.size():
			var position := anchor+away.cross(Vector3.UP)*slots[i].x+away*slots[i].y
			check(pack.enemies[i].p.is_equal_approx(position),"formation applied to live spawn")
		var escorts := {}
		for tier in 3:
			var w := World.new(38821,0,site)
			w.wave = 14
			w.start_wave()
			w.summon(World.Campaign.champion(site,w.wave),Vector3.RIGHT*10).tier = tier
			w.streak = 13
			var before := w.enemies.size()
			w._spawn(1.0/60)
			var id := w.enemies[before].kind
			check(id in World.Campaign.District.LOCAL[site] and not escorts.has(id),"guardian-specific escort")
			check(w.enemies.size()==before+World.Campaign.pack_size(14,13),"unchanged escort size")
			escorts[id] = true
		for wave in World.DURATION.size():
			for n in 29:
				var leader := World.Campaign.leader(site,wave,n,0)
				check(not E.is_elite(leader) and (leader==0 or wave>=2),"champions and first waves excluded")
				intro[leader] = true
	for id in range(K.TOP,K.SANDS+1):
		if id!=K.ROLL:
			check(intro.has(id),"roster unreachable "+str(id))

func _beetle() -> void:
	var w := make()
	var e := w.summon(K.SCARAB,Vector3.RIGHT*5)
	w._hit(e,10,Vector3.RIGHT,0,0,true)
	check(is_equal_approx(e.max_hp-e.hp,4.7),"front plate")
	var hp := e.hp
	w._hit(e,10,Vector3.FORWARD,0,0,true)
	check(is_equal_approx(hp-e.hp,10),"exposed side")
	e.state = w.Act.RECOVER
	hp = e.hp
	w._hit(e,10,Vector3.RIGHT,0,0,true)
	check(is_equal_approx(hp-e.hp,10),"exposed after charge")
	e.state = w.Act.WALK
	e.etched = 0.46
	hp = e.hp
	w._hit(e,4,Vector3.RIGHT,0,0,true)
	check(is_equal_approx(hp-e.hp,4.6),"corrosion strips plate")
	w.player = Vector3.RIGHT*12
	var dir := e.dir
	E.ai(w,e,DT)
	check(absf(dir.angle_to(e.dir))<=1.73*DT,"beetle cannot snap turn")

func _split() -> void:
	for at in [Vector3.ZERO,World.LIMIT,-World.LIMIT,Vector3(0,0,-World.LIMIT.z)]:
		var w := make()
		w.player = at
		var e := w.summon(K.SKEWER,at)
		w._hit(e,1000,Vector3.RIGHT,0,0)
		check(w.pending.size()==2,"creates two and only two children")
		w.step(DT,Vector3.ZERO)
		check(w.enemies.size()==2 and w.pending.is_empty(),"drains both")
		for v in w.enemies:
			check(v.kind==K.ROLL and v.p.distance_to(w.player)>1.38,"safe first frame")
			check(v.p==v.p.clamp(-World.LIMIT,World.LIMIT),"child in bounds")
			w._hit(v,1000,Vector3.RIGHT,0,0)
		check(w.pending.is_empty(),"cannot split grandchildren")
	var capped := make()
	capped.wave = 2
	for i in World.MAX_CROWD-3:
		capped.summon(0,Vector3(i%23*1.25-13.5,0,floori(i/23.0)*1.25-11))
	var last := capped.summon(K.SKEWER,Vector3.LEFT*18)
	capped._hit(last,1000,Vector3.RIGHT,0,0)
	check(capped.pending.size()==1,"one slot after champion reservation")
	capped.time = World.Campaign.arrive(capped.wave)
	capped.timer = 0
	capped.step(DT,Vector3.ZERO)
	check(capped.boss and capped.enemies.size()<=World.MAX_CROWD and capped.pending.is_empty(),"champion, regular pack and split cannot overflow")

func _range() -> void:
	var w := make()
	var v := w.summon(K.APE,Vector3.RIGHT*5)
	v.cd = 0
	var hp := w.gear.hp
	E.ai(w,v,DT)
	var mark := v.target
	w.player = Vector3.FORWARD*4
	var peak := 0.0
	for i in 72:
		E.ai(w,v,DT)
		peak = maxf(peak,v.lift)
	check(v.lift==0 and peak>2.3 and v.p.distance_to(mark)<0.001 and w.gear.hp==hp,"leap commits to original landing")
	w = make()
	var frog := w.summon(K.FROG,Vector3.RIGHT*4)
	frog.hp = 1
	for kind in [0,0,0,0,0,3]:
		w.summon(kind,frog.p+Vector3.FORWARD*1.17).hp = 1
	var far := w.summon(0,frog.p+Vector3.RIGHT*4.87)
	far.hp = 1
	E.District.bloom(w,frog,4.86)
	check(w.enemies.filter(func(e): return e.hp>1).size()==4,"maximum four healed")
	check(w.boss.hp==1 and frog.hp==1 and far.hp==1,"no boss or self heal")
	for corner in [Vector3.ZERO,World.LIMIT,-World.LIMIT]:
		for angle in 12:
			w = make()
			w.player = corner
			w.velocity = Vector3.RIGHT.rotated(Vector3.UP,TAU*angle/12.0)*7.1
			v = w.summon(K.MOTH,w.player+Vector3(1,0,-1))
			E._windup(w,v,E.Art.POLLEN)
			check(E.clearance(w.player,v,w.PLAYER_R)>0.0,"corridor open at wall")

func _deaths() -> void:
	var f := Fx.new()
	root.add_child(f)
	var w := make()
	w.fx.connect(func(key,p,q,n): f.emit(key,p,q,n))
	check(E.NAMES.size()==f.FRAGMENTS.size(),"all species carry matching debris")
	for id in E.NAMES.size():
		f.reset()
		var v := w.summon(id,Vector3.BACK*4)
		v.age = 4
		v.tier = 2
		v.cycle = 5
		w._hit(v,1.0,Vector3.RIGHT,0.12,0)
		f.draw_frame(w,DT)
		check(f.glints>0 and f.particles.size()>0,"visible hit "+str(id))
		w._hit(v,100000.0,Vector3.RIGHT,0,0)
		f.draw_frame(w,DT)
		check(v.hp<=0 and f.particles.size()>=7,"visible break "+str(id))
		w.enemies.clear()
		w.final_clock = -1
		f.draw_frame(w,2.0)
		check(f.pulses.is_empty() and f.particles.is_empty(),"pooled after break "+str(id))
	for key in Fx.FoeFx.LIFE.keys()+Fx.Coast.LIFE.keys()+Fx.Wardens.LIFE.keys()+Fx.Regents.LIFE.keys():
		for rate in [20,60,120]:
			f.reset()
			f.draw_frame(w,0.0)
			var idle := f.count
			f.emit(key,Vector3.BACK,Vector3.RIGHT,2.01)
			f.draw_frame(w,1.0/rate)
			check(f.count>idle or f.glints>0,"attack effect "+key)
			f.draw_frame(w,1.0)
			check(f.pulses.is_empty() and f.particles.is_empty(),"released "+key)
	f.free()
