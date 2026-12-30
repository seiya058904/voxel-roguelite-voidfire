extends SceneTree
## headless: Godot --headless --path game --script res://test/arsenal_test.gd
## Actual World and fire controller, deterministic target layouts. No AI or player.
const World := preload("res://battle/world.gd")
const Build := World.Build
const Gun := Build.Gun
const DT := 1.0/60.0
const SEED := 41037
var errors := 0
var checks := 0
var impacts: Array[float] = []
var effects := {}

func _initialize() -> void:
	_store()
	_modules()
	_packets()
	_patterns()
	_crossfire()
	_matrix()
	print("ARSENAL ", "PASS" if errors == 0 else "FAIL", " checks=",checks," errors=",errors)
	quit(1 if errors else 0)

func _check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(detail)

func _store() -> void:
	var keys := {}
	var icons := {}
	for kind in Build.WEAPONS:
		var key: StringName = Build.WEAPONS[kind][5]
		var path := Build.icon_path(kind)
		_check(not keys.has(key) and not icons.has(path) and FileAccess.file_exists(path)
			and Build.TONES.has(kind) and Build.MUZZLES.has(kind), "duplicate / missing registry entry %d" % kind)
		keys[key] = true
		icons[path] = true
		var gear := Build.new(SEED,kind)
		gear.open_shop()
		gear.coins = 300
		var slot := gear.offers.find(kind)
		_check(gear.offers.size()==Build.GUN_SLOTS+1 and slot>=0,"first shop pair")
		gear.locked[slot] = true
		var expected := gear.volley(-1,kind)
		_check(gear.buy(slot) and is_equal_approx(expected,gear.volley()),"purchase preview %d" % kind)
		_check(gear.undo() and gear.coins==300 and gear.locked[slot],"undo %d" % kind)
		for n in Build.CAPACITY-1:
			gear.guns.append(Build.Mount.new((kind+n+1)%Build.WEAPONS.size()))
		expected = gear.volley(-1,kind,0)
		_check(not gear.buy(slot) and gear.fuse(slot) and is_equal_approx(gear.volley(),expected),
				"full-slot fusion %d" % kind)
		_check(gear.undo() and gear.guns[0].rank==0 and gear.coins==300,"undo fusion %d" % kind)
		gear.guns[0].rank = 1
		var unit := gear.price(kind)
		var cost := gear.offer_price(kind)
		gear.coins = cost-1
		_check(cost==2*unit and not gear.fuse(slot) and gear.locked[slot] and gear.coins==cost-1,
			"rank III needs a rank II partner at full cost %d" % kind)
		gear.coins = cost
		expected = gear.volley(-1,kind,gear.match_base(kind))
		_check(gear.fuse(slot) and gear.guns.size()==Build.CAPACITY and gear.guns[0].rank==2
			and gear.coins==0 and gear.match_base(kind)==-1 and gear.price(kind)==unit
			and is_equal_approx(expected,gear.volley()),"rank III forecast, cap and unit price %d" % kind)
		_check(gear.undo() and gear.locked[slot] and gear.offers[slot]==kind and gear.coins==cost
			and gear.guns[0].rank==1,"undo commission %d" % kind)
		gear.guns[1].kind = kind
		_check(gear.match_base(kind)==1 and gear.offer_price(kind)==unit and gear.fuse(slot)
			and gear.guns[0].rank==1 and gear.guns[1].rank==1,"rank I gets priority %d" % kind)
		_check(gear.merge(0) and gear.guns[0].rank==2 and gear.match_base(kind)==-1,
			"equal-rank manual combination still works %d" % kind)
		gear.guns[0].rank = 1
		_check(gear.offer_price(kind)==unit and gear.match_base(kind)==-1,
			"spare slot always sells rank I %d" % kind)
		gear.record_damage(kind,23.5)
		_check(gear.sell(0) and gear.damage_for(kind)==23.5 and gear.total_damage()==23.5,
				"sale keeps historical damage %d" % kind)
	var stock := {}
	for mask in 16:
		var b := Build.new(SEED+mask)
		b.open_shop()
		b.coins = 1000
		for i in b.offers.size():
			b.locked[i] = bool(mask & (1<<i))
		for roll in 6:
			var before := b.offers.duplicate()
			var money := b.coins
			var cost := b.reroll_cost
			if mask == 15:
				_check(not b.reroll() and b.offers==before and b.coins==money,"no paid shuffle")
				break
			_check(b.reroll() and b.coins==money-cost and b.reroll_cost==cost+2,"refresh charge")
			for i in b.offers.size():
				var id := b.offers[i]
				_check(b.offers.count(id)==1 and (id==before[i] if b.locked[i] else not before.has(id)),
					"lock / restock mask %d index %d" % [mask,i])
				if i < Build.GUN_SLOTS:
					stock[id] = true
	_check(stock.size()==Build.WEAPONS.size(),"all guns in circulation")

func _modules() -> void:
	var b := Build.new(SEED,Gun.ROCKET)
	b.open_shop()
	b.coins = 300
	var id := Build.WEAPONS.size()+10
	b.offers[Build.MOD_SLOT] = id
	var first := b.price(id)
	_check(b.buy(Build.MOD_SLOT) and b.mod_buys==1 and b.coins==300-first
		and b.price(id)==first+Build.MOD_INCREMENT and not b.allowed(10),"single-use module, progressive price")
	_check(b.undo() and b.mod_buys==0 and b.coins==300 and b.price(id)==first and b.allowed(10),
			"restore price and cap on undo")
	b.guns.append(Build.Mount.new(Gun.WHEEL))
	b.locked[Build.MOD_SLOT] = true
	_check(b.sell(0) and not b.allowed(10) and not b.buy(Build.MOD_SLOT) and b.undo() and b.allowed(10),
			"losing a prerequisite disables a locked offer")
	var free := Build.new(SEED)
	_check(not free.allowed(5) and not free.allowed(8) and not free.allowed(9) and not free.allowed(10),
			"gate all synergies")
	for k in [Gun.FROST,Gun.MORTAR,Gun.ARC]:
		free.guns.append(Build.Mount.new(k))
	_check(free.allowed(5) and free.allowed(8) and free.allowed(9) and free.allowed(10),"enable synergies")
	free.modules[8] = 1
	free.modules[11] = 1
	_check(is_equal_approx(free.impact_bonus(true,20.25),1.9) and is_equal_approx(free.impact_bonus(false,20.26),1.0),
			"frozen and close-range conditions")
	for i in Build.MODS.size():
		free.modules[i] = Build.LIMITS[i]
	free.roll_choices()
	_check(free.choices == [3],"a nearly exhausted pool never repeats or hangs")
	free.xp = free.needed
	_check(not free.choose(1) and free.choose(0) and free.mod_buys==0,"free upgrade preserves prices")
	free.open_shop()
	free.coins = 99
	for i in Build.GUN_SLOTS:
		free.locked[i] = true
	_check(not free.reroll() and free.coins==99, "do not charge to restock the only remaining module")
	free.modules[0] -= 1
	free.roll_choices()
	_check(free.choices.size()==2 and free.choices.has(0) and free.choices.has(3) and free.reroll(),
			"two remaining options")

func _capture(key: String, _a: Vector3, _b: Vector3, value: float) -> void:
	effects[key] = effects.get(key,0)+1
	if key in ["hit","critical"]:
		impacts.append(value*0.5 if key=="critical" else value)

func _fixture(kind: int, rank := 0) -> World:
	impacts.clear()
	effects.clear()
	var w := World.new(SEED,kind)
	w.fx.connect(_capture)
	w.arsenal.reset()
	w.gear.guns[0].rank = rank
	w.gear.guns[0].pos = Vector3.UP
	return w

func _dummy(w: World, p: Vector3) -> World.Enemy:
	var e := w.summon(0,p)
	e.age = 1
	e.hp = 1000000
	e.max_hp = e.hp
	return e

func _fire(w: World) -> void:
	var g := w.gear.guns[0]
	var e := w.enemies[0]
	g.aim = g.pos.direction_to(e.center())
	w.arsenal._shoot(w,w.gear,g,e)
	g.cooldown = 999

func _advance(w: World, ticks: int) -> void:
	for i in ticks:
		w.elapsed += DT
		w.arsenal.step(w,DT)

func _packets() -> void:
	for kind in Build.WEAPONS:
		for rank in 3:
			var w := _fixture(kind,rank)
			var e := _dummy(w,Vector3.BACK*5)
			var gun := w.gear.guns[0]
			_fire(w)
			_advance(w,120)
			var count := 5 if kind == Gun.GRAVITY else (2 if kind == Gun.BLADE else 1)
			_check(impacts.size()==count,"hits per trigger %d rank %d expected %d had %d" % [kind,rank,count,impacts.size()])
			for value in impacts:
				_check(is_equal_approx(value,w.gear.damage(gun)),"base preview %d rank %d" % [kind,rank])
			_check(is_equal_approx(w.gear.damage_for(kind),e.max_hp-e.hp) and w.gear.dealt.size()==1,
					"effective loss %d rank %d" % [kind,rank])
			_check(w.orbs.is_empty() and w.arsenal.pulses.is_empty() and w.arsenal.discs.is_empty(),
					"cleanup %d rank %d" % [kind,rank])

func _patterns() -> void:
	for rank in 3:
		var rail_width := _fixture(Gun.RAIL,rank)
		var threshold: float = World.RADIUS[0]+0.14+0.09*rank
		_dummy(rail_width,Vector3.BACK*4)
		_dummy(rail_width,Vector3(threshold-0.01,0,5))
		_dummy(rail_width,Vector3(threshold+0.01,0,6))
		_fire(rail_width)
		_check(impacts.size()==2 and rail_width.enemies[1].hp<1e6 and rail_width.enemies[2].hp==1e6,
			"rail radius follows the rank")
		var shot := _fixture(Gun.ROCKET,rank)
		var recoil := []
		var source := shot.arsenal
		shot.fx.connect(func(key,_a,_b,_value):
			if key=="salvo": recoil.append(source.firing_rank))
		_dummy(shot,Vector3.BACK*5)
		shot.gear.modules[5] = 1
		_fire(shot)
		_check(recoil==[rank] and source.firing_rank==0 and is_equal_approx(shot.orbs[0].radius,(2.06+rank*0.19)*1.35),
			"trigger rank scoped to event, blast synergy follows radius")
		var w := _fixture(Gun.FAN,rank)
		_dummy(w,Vector3.BACK*5)
		var half := deg_to_rad(26.0+rank*5)
		_dummy(w,Vector3.BACK.rotated(Vector3.UP,half-0.01)*10.7)
		_dummy(w,Vector3.BACK.rotated(Vector3.UP,half+0.01)*4)
		_dummy(w,Vector3.BACK*10.9)
		_dummy(w,Vector3.FORWARD*2)
		_fire(w)
		_check(impacts.size()==2 and w.enemies[1].impulse.length()>4,"fan sector and knockback")
		for conductor in [0,1]:
			w = _fixture(Gun.ARC,rank)
			w.gear.modules[9] = conductor
			for i in 9:
				_dummy(w,Vector3.BACK*(1.0+i))
			_fire(w)
			var jumps: int = 3+rank+2*conductor
			_check(impacts.size()==jumps+1 and effects.arc==1 and effects.chain==jumps,"arc tiers with and without conductor")
			for i in impacts.size():
				_check(is_equal_approx(impacts[i],impacts[0]*pow(0.84 if conductor else 0.76,i)),"chain attenuation")
	var rail := _fixture(Gun.RAIL)
	for p in [Vector3.BACK*4,Vector3.BACK*16.8,Vector3.FORWARD,Vector3.BACK*18,Vector3(0.58,0,5)]:
		_dummy(rail,p)
	_fire(rail)
	_check(impacts.size()==2,"finite rail ray")
	var laser := _fixture(Gun.LASER)
	var target := _dummy(laser,Vector3.BACK*6)
	_advance(laser,100)
	_check(impacts.size()>10 and is_equal_approx(impacts.back(),impacts.front()*1.8),"beam saturates")
	target.hp = 0
	_dummy(laser,Vector3.RIGHT*4)
	impacts.clear()
	_advance(laser,30)
	_check(not impacts.is_empty() and is_equal_approx(impacts.front(),laser.gear.damage(laser.gear.guns[0])),
			"beam cools on target change")
	var cold := _fixture(Gun.FROST)
	var a := _dummy(cold,Vector3.BACK*4)
	var b := _dummy(cold,Vector3.BACK*6)
	var c := _dummy(cold,Vector3.BACK*7)
	_fire(cold)
	_check(a.frozen>0 and b.frozen>0 and c.frozen==0,"freeze footprint")
	var well := _fixture(Gun.GRAVITY)
	_dummy(well,Vector3.BACK*5)
	var mobile := _dummy(well,Vector3(2,0,5))
	var locked := _dummy(well,Vector3(-2,0,5))
	locked.state = World.Act.WIND
	_fire(well)
	_advance(well,1)
	_check(mobile.impulse.x<0 and locked.impulse==Vector3.ZERO,"gravity protects telegraphs")
	var bomb := _fixture(Gun.MORTAR)
	bomb.gear.modules[10] = 1
	var lead := _dummy(bomb,Vector3.BACK*6)
	var follower := _dummy(bomb,Vector3.BACK*7)
	_fire(bomb)
	lead.p = Vector3.RIGHT*6
	_advance(bomb,27)
	_check(impacts.is_empty(),"mortar flight time")
	_advance(bomb,1)
	_check(lead.hp==lead.max_hp and follower.hp<follower.max_hp,"shell does not home")
	_advance(bomb,27)
	_check(impacts.size()==2 and is_equal_approx(impacts[1],impacts[0]*0.4),"single delayed aftershock")
	var salvo := _fixture(Gun.ROCKET)
	var first := _dummy(salvo,Vector3.BACK*5)
	var second := _dummy(salvo,Vector3.RIGHT*5)
	_fire(salvo)
	first.hp = 0
	_advance(salvo,90)
	_check(second.hp<second.max_hp and salvo.orbs.is_empty(),"missile reacquires living target")
	var packed := _fixture(Gun.MORTAR)
	for kind in [Gun.GRAVITY,Gun.ROCKET,Gun.BLADE,Gun.FAN,Gun.LASER]:
		packed.gear.guns.append(Build.Mount.new(kind))
	_dummy(packed,Vector3.BACK*6)
	_advance(packed,180)
	_check(packed.gear.dealt.size()==6,"all six fire")
	packed.start_wave()
	_check(packed.arsenal.discs.is_empty() and packed.arsenal.pulses.is_empty() and packed.orbs.is_empty()
		and packed.gear.guns[5].heat == 0,"no cross-wave effects")

func _crossfire() -> void:
	for kind in [Gun.WHEEL,Gun.ROCKET,Gun.MORTAR]:
		var w := World.new(SEED,kind)
		var b := w.gear
		b.guns.append(Build.Mount.new(kind))
		w.start_wave()
		_check(not b.guns[0].cover and not b.guns[1].cover,"two unranked guns retain base targeting")
		b.guns[0].rank = 2
		b.guns[1].rank = 1
		w.start_wave()
		w.enemies.clear()
		w.player = Vector3.ZERO
		var origin := Vector3.LEFT*2
		var far := _dummy(w,Vector3.RIGHT*(0.5 if kind==Gun.WHEEL else 7.0))
		var near := _dummy(w,Vector3.LEFT*3.0)
		_check(not b.guns[0].cover and b.guns[1].cover,"one lead, one covering copy")
		_check(w.arsenal._target(w,origin,kind)==far and w.arsenal._target(w,origin,kind,true)==near,
			"complementary locks for upgraded duplicates")
		b.guns.remove_at(0)
		w.start_wave()
		_check(not b.guns[0].cover,"rebuild targeting after a sale or fusion")

func _matrix() -> void:
	# Keep the dummies alive. Test both a single durable target and incoming groups.
	# This measures damage ceilings at fixed geometry, not live campaign balance.
	for kind in Build.WEAPONS:
		var rows := []
		for crowd in [false,true]:
			for rank in 3:
				var w := _fixture(kind,rank)
				_dummy(w,Vector3.BACK*6)
				if crowd:
					for i in 6:
						_dummy(w,Vector3((i%3-1)*1.2,0,4.5+floorf(i/3.0)*3.0))
				_advance(w,12*60)
				rows.append(snappedf(w.gear.total_damage()/12.0,0.1))
		_check(rows[0]>0 and rows[2]>rows[1] and rows[1]>rows[0] and rows[5]>rows[4] and rows[4]>rows[3],
				"rank improves output %d" % kind)
		print("FIXED_DPS ",Build.WEAPONS[kind][5]," single_I_II_III / cluster_I_II_III ",rows)
