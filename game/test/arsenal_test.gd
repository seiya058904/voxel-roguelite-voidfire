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
	_mechanisms()
	_energy()
	_deployables()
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
	# A complete shelf with no commission is rescued on the next refresh.
	# Vary locks, active slot and the rank needed, including a free refresh.
	for mask in 8:
		for kind in Build.WEAPONS:
			var b := Build.new(SEED+kind,kind)
			b.open_shop()
			b.guns[0].rank = kind%2
			for i in range(1,Build.CAPACITY):
				var g := Build.Mount.new((kind+i)%Build.WEAPONS.size())
				g.rank = Build.MAX_RANK
				b.guns.append(g)
			for i in Build.GUN_SLOTS:
				b.offers[i] = (kind+10+i)%Build.WEAPONS.size()
				b.locked[i] = bool(mask & (1<<i))
			b.locked[Build.MOD_SLOT] = true
			if kind%2: b._install(Build.Chip.TOKEN)
			b.coins = b.reroll_cost
			var before := b.offers.duplicate()
			_check(b.reroll()==(mask!=7) and (mask==7 or (b.offers.has(kind) and b.coins==0)),
				"reroll commission %d/%d"%[kind,mask])
			for i in Build.GUN_SLOTS:
				_check(b.offers[i]==before[i] if b.locked[i] else not before.has(b.offers[i]),
					"rescue respects locks and rotates the full shelf")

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
			var note := Build.action_note(kind,rank)
			_check(not note.is_empty() and note.length()<=30,"rank note %d"%kind)
			var e := _dummy(w,Vector3.BACK*5)
			var gun := w.gear.guns[0]
			_fire(w)
			_advance(w,120)
			var count := 1
			match kind:
				Gun.GRAVITY: count = 5
				Gun.BLADE, Gun.SHEAR: count = 2
				Gun.TWIN: count = 4 if rank==2 else 3
				Gun.DRAGON: count = 3
				Gun.GONG: count = 2 if rank==2 else 1
				Gun.DEW: count = 4
				Gun.SOLAR, Gun.KITE: count = 2
				Gun.FORT: count = 4
				Gun.GATE, Gun.DAWN: count = 2 if rank==2 else 1
			_check(impacts.size()==count,"hits per trigger %d rank %d expected %d had %d" % [kind,rank,count,impacts.size()])
			for index in impacts.size():
				var multiplier := 1.0
				if index==1:
					match kind:
						Gun.GONG: multiplier = 0.56
						Gun.GATE: multiplier = 0.55
						Gun.DAWN: multiplier = 0.54
				_check(is_equal_approx(impacts[index],w.gear.damage(gun)*multiplier),"base preview %d rank %d" % [kind,rank])
			_check(is_equal_approx(w.gear.damage_for(kind),e.max_hp-e.hp) and w.gear.dealt.size()==1,
					"effective loss %d rank %d" % [kind,rank])
			_check(w.orbs.is_empty() and w.arsenal.pulses.is_empty() and w.arsenal.discs.is_empty()
					and w.arsenal.kinetics.active.is_empty() and w.arsenal.elements.active.is_empty()
					and w.arsenal.elements.shields.is_empty() and w.arsenal.devices.active.is_empty(), "cleanup %d rank %d" % [kind,rank])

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
		_check(not b.guns[0].cover and b.guns[1].cover==(kind==Gun.ROCKET),
			"only duplicate rocket pods cover at rank I")
		if kind==Gun.ROCKET:
			w.enemies.clear()
			w.player = Vector3.ZERO
			var distant := _dummy(w,Vector3.RIGHT*7)
			var flanker := _dummy(w,Vector3.LEFT*2.6)
			b.guns[0].pos = Vector3.RIGHT*2+Vector3.UP
			b.guns[1].pos = Vector3.LEFT*2+Vector3.UP
			w.arsenal.step(w,DT)
			_check(w.arsenal.sights[0]==distant and w.arsenal.sights[1]==flanker,
				"rank I lead tracks distant cluster while side pod covers close flank")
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

func _mechanisms() -> void:
	for rank in 3:
		var twin := _fixture(Gun.TWIN,rank)
		var first := _dummy(twin,Vector3.RIGHT*5)
		first.hp = 1
		var second := _dummy(twin,Vector3.FORWARD*6)
		_fire(twin)
		_check(first.hp==0 and second.hp==second.max_hp,"burst has separate trigger times")
		_advance(twin,16)
		_check(second.hp<second.max_hp and effects.twin==(4 if rank==2 else 3),"burst retargets")
		var bow := _fixture(Gun.BOW,rank)
		for j in [4,5,3,6,2,10]:
			_dummy(bow,Vector3.RIGHT*j)
		var stray := _dummy(bow,Vector3(6,0,1.3))
		_fire(bow)
		_check(effects.plume==2+rank and (stray.hp<stray.max_hp)==(rank==2),"pierce and splinter")
		_check(is_equal_approx(impacts[1],impacts[0]*1.34) and bow.enemies[5].hp==bow.enemies[5].max_hp,
				"near-to-far pierce regardless of insertion order")
		var bank := _fixture(Gun.BANK,rank)
		first = _dummy(bank,Vector3.RIGHT*6)
		second = _dummy(bank,Vector3.RIGHT*10)
		_fire(bank)
		_advance(bank,2)
		_check(impacts.is_empty(),"ball flight time")
		_advance(bank,96)
		_check(impacts.size()==3+rank and effects.ricochet==2+rank and first.hp<second.hp,
				"repeated hits alternate with attenuation")
		var ram := _fixture(Gun.RAM,rank)
		first = _dummy(ram,Vector3.RIGHT*5)
		stray = _dummy(ram,Vector3(5,0,3.4))
		ram.velocity = Vector3.RIGHT*Build.BASE_SPEED
		_fire(ram)
		_check(is_equal_approx(impacts.front(),ram.gear.damage(ram.gear.guns[0])*1.48)
				and first.impulse.x>7.9 and (stray.hp<stray.max_hp)==(rank==2),"ram speed and edge wave")
		_check(not ram.arsenal._in_range(ram,Vector3.ZERO,Gun.RAM,Vector3.RIGHT*8)
				and not ram.arsenal._in_range(ram,Vector3.ZERO,Gun.SHEAR,Vector3.RIGHT*9),"short reach")
		var fuse := _fixture(Gun.FUSE,rank)
		first = _dummy(fuse,Vector3.RIGHT*5)
		second = _dummy(fuse,Vector3.RIGHT*12)
		_fire(fuse)
		first.p = second.p
		_advance(fuse,11)
		_check(impacts.is_empty() and fuse.arsenal.kinetics.active[0].point==first.center(),"tag follows")
		first.hp = 0
		_advance(fuse,1)
		_check(effects.festival==1 and second.hp<second.max_hp,"tag triggers on early kill")
		for kind in [Gun.FUSE,Gun.CLUSTER]:
			var carrier := _fixture(kind,rank)
			_check(carrier.gear.allowed(5) and carrier.gear.allowed(10),"new explosive synergies")
			_dummy(carrier,Vector3.RIGHT*5)
			carrier.gear.modules[10] = 1
			_fire(carrier)
			_advance(carrier,90)
			_check(impacts.size()==2 and is_equal_approx(impacts[1],impacts[0]*0.4),"one delayed echo")
		var cluster := _fixture(Gun.CLUSTER,rank)
		first = _dummy(cluster,Vector3.RIGHT*5)
		for j in 11:
			_dummy(cluster,first.p+Vector3.RIGHT.rotated(Vector3.UP,TAU*j/11)*4.21)
		_fire(cluster)
		_advance(cluster,36)
		_check(impacts.size()==6+rank*2 and effects.spall==5+rank*2,"distinct outer targets")
		var hook := _fixture(Gun.HOOK,rank)
		first = _dummy(hook,Vector3.RIGHT*10)
		second = _dummy(hook,Vector3.RIGHT*7)
		var locked := _dummy(hook,Vector3.RIGHT*8)
		locked.state = World.Act.WIND
		var heavy := hook.summon(3,Vector3.RIGHT*6)
		heavy.age = 2
		_fire(hook)
		_advance(hook,4)
		_check(first.p.x==10,"hook latches before pulling")
		_advance(hook,40)
		_check(first.p.x>=3.39 and first.p.x<4 and second.p.x>=3.39 and second.p.x<4
				and (second.frozen>0)==(rank==2),"stand-off after reel")
		_check(locked.p.x==8 and heavy.p.x==6 and impacts.size()==4,"windups and elites stay put")
		var shear := _fixture(Gun.SHEAR,rank)
		first = _dummy(shear,Vector3.RIGHT*6)
		second = _dummy(shear,first.p+Vector3.RIGHT.rotated(Vector3.UP,0.89)*1.9)
		_fire(shear)
		var after := second.hp
		_advance(shear,24)
		_check(after<second.max_hp and second.hp==after and effects.cut==2 and impacts.size()==3,
				"crossing cuts only double-hit their intersection")
		_check(shear.arsenal.firing_rank==0,"delayed stages release rank context")
	var chain := _fixture(Gun.FUSE,2)
	_dummy(chain,Vector3.RIGHT*5)
	_dummy(chain,Vector3.RIGHT*8.9)
	_fire(chain)
	_advance(chain,38)
	_check(effects.festival==2 and chain.arsenal.kinetics.active.is_empty(),"a second tag ignites early")
	var restart := _fixture(Gun.FUSE)
	_dummy(restart,Vector3.RIGHT*5)
	_fire(restart)
	restart.start_wave()
	_check(restart.arsenal.kinetics.active.is_empty(),"wave transition releases tags and mounts")

func _energy() -> void:
	for rank in 3:
		var flame := _fixture(Gun.DRAGON,rank)
		var root_target := _dummy(flame,Vector3.RIGHT*3.2)
		root_target.frozen = 0.8
		var stray := _dummy(flame,Vector3(2,0,1.78))
		var edge := _dummy(flame,Vector3.RIGHT*10.91)
		_check(flame.arsenal._in_range(flame,Vector3.ZERO,Gun.DRAGON,edge.p,rank)==(rank==2),
			"rank III auto-aim uses extended breath")
		_fire(flame)
		_fire(flame)
		_advance(flame,32)
		_check(effects.steam==1 and effects.dragon==2 and effects.coal==(8 if rank==2 else 4)
				and stray.hp<stray.max_hp and (edge.hp<edge.max_hp)==(rank==2),
				"one steam cloud across overlapping burns")
		var pack := _fixture(Gun.DRAGON,rank)
		for j in 4:
			_dummy(pack,Vector3(5,0,0.38*j)).frozen = 0.6
		_fire(pack)
		var normalized := 0.0
		for amount in impacts: normalized += amount/pack.gear.damage(pack.gear.guns[0])
		_check(effects.steam==4 and impacts.size()==16 and is_equal_approx(normalized,4*(1+1.52*2.5)),
			"all steam contacts survive; third overlapping cloud deals half")
		var gem := _fixture(Gun.PRISM,rank)
		root_target = _dummy(gem,Vector3.RIGHT*4)
		for bearing in [0.64,-0.64,0.0]:
			for meters in [2.3,5.1]:
				_dummy(gem,root_target.p+Vector3.RIGHT.rotated(Vector3.UP,bearing)*meters)
		stray = _dummy(gem,Vector3.LEFT*2)
		_fire(gem)
		_check(impacts.size()==[3,4,7][rank] and effects.spectrum==[2,3,3][rank] and stray.hp==stray.max_hp,
				"spectrum distinct rays with independent pierces")
		for conductor in [0,1]:
			var storm := _fixture(Gun.THUNDER,rank)
			_check(storm.gear.allowed(9),"thunder unlocks conductor")
			storm.gear.modules[9] = conductor
			root_target = _dummy(storm,Vector3.RIGHT*3)
			edge = _dummy(storm,Vector3.RIGHT*9.9)
			var bridge := _dummy(storm,Vector3.RIGHT*8.5)
			stray = _dummy(storm,Vector3(5,0,1.88))
			_fire(storm)
			_advance(storm,10)
			_check(impacts.is_empty(),"lightning lead time")
			_advance(storm,10)
			_check(effects.bolt==1 and root_target.hp<root_target.max_hp and edge.hp<edge.max_hp
					and bridge.hp<bridge.max_hp and (stray.hp<stray.max_hp)==(conductor==1)
					and effects.get("chain",0)==int(rank==2),"two poles with arc width")
			var same := _fixture(Gun.THUNDER,rank)
			_dummy(same,Vector3.RIGHT*5)
			_dummy(same,Vector3.RIGHT*5)
			_fire(same)
			_advance(same,35)
			_check(effects.bolt==1 and impacts.size()==2,"coincident storm poles")
		var ridge := _fixture(Gun.SPIRE,rank)
		_check(ridge.gear.allowed(8),"ice unlock")
		root_target = _dummy(ridge,Vector3.RIGHT*5.83)
		edge = _dummy(ridge,Vector3(11.2,0,2.65))
		_fire(ridge)
		_advance(ridge,26)
		_check(root_target.frozen>0 and (edge.frozen>0)==(rank==2) and impacts.size()==1+int(rank==2)
				and effects.icepeak==6+rank,"one hit per ice ridge and terminal fan")
		var bell := _fixture(Gun.GONG,rank)
		root_target = _dummy(bell,Vector3.RIGHT*(9.0+0.85*rank))
		root_target.radius = 0.001
		_check(bell.arsenal._target(bell,Vector3.ZERO,Gun.GONG,false,rank)==root_target,
				"gong auto-aim reaches its last millimeter")
		_fire(bell)
		_advance(bell,25)
		_check(impacts.is_empty(),"sound front in transit")
		_advance(bell,1)
		_check(impacts.size()==(2 if rank==2 else 1),"tick straddling the return visits the rim")
		var acid := _fixture(Gun.DEW,rank)
		root_target = _dummy(acid,Vector3.RIGHT*4)
		_dummy(acid,Vector3.RIGHT*6.18)
		stray = _dummy(acid,Vector3.RIGHT*8.12)
		root_target.guard = 1.0
		acid._hit(root_target,10,Vector3.RIGHT,0,Gun.WHEEL)
		_fire(acid)
		acid._hit(root_target,10,Vector3.RIGHT,0,Gun.WHEEL)
		_check(is_equal_approx(impacts.front(),6.0) and is_equal_approx(impacts.back(),10.0*0.87*1.15)
				and (stray.etched>0)==(rank==2),"corrosion weakens guard and extends from near contacts")
		_advance(acid,43)
		_check(effects.bubble==4,"acid ticks")
		var stars := _fixture(Gun.SOLAR,rank)
		root_target = _dummy(stars,Vector3.RIGHT*5)
		_fire(stars)
		var orbit = stars.arsenal.elements.active.front()
		root_target.p += Vector3.BACK*4.5
		_advance(stars,2)
		_check(orbit.center.z>0.22 and orbit.center.z<0.251 and orbit.contacts.is_empty() and orbit.second.is_empty(),
				"limited tracking speed")
		_advance(stars,52)
		_check(orbit.contacts.has(root_target) and orbit.second.has(root_target) and impacts.size()==2
				and effects.sunset==1,"solar bodies remember distinct hits")
		var guard := _fixture(Gun.AEGIS,rank)
		_dummy(guard,Vector3.RIGHT*7)
		_fire(guard)
		_fire(guard)
		var dummy := World.Orb.new()
		dummy.p = Vector3.RIGHT*1.45
		dummy.goal = guard.enemies.front()
		guard.orbs.append(dummy)
		for i in 3+2*rank:
			var shot := World.Orb.new()
			shot.hostile = true
			shot.p = Vector3.RIGHT*3.0
			shot.v = Vector3.LEFT*18
			guard.orbs.append(shot)
		guard._hostiles(DT)
		_check(guard.orbs.size()==2 and guard.orbs.has(dummy) and effects.parry==2+2*rank
				and guard.arsenal.elements.shields.is_empty(),"shield never catches friendly shots or pays twice")
		_fire(guard)
		_advance(guard,35)
		_check(guard.arsenal.elements.shields.is_empty(),"unspent charges expire")
		_fire(guard)
		guard.start_wave()
		_check(guard.arsenal.elements.shields.is_empty() and guard.arsenal.firing_rank==0,"clear shield on wave exit")

func _deployables() -> void:
	for rank in 3:
		var birds := _fixture(Gun.KITE,rank)
		var front := _dummy(birds,Vector3.RIGHT*8)
		var flank := _dummy(birds,Vector3(7,0,3))
		_fire(birds)
		_advance(birds,19)
		_check(front.hp<front.max_hp and flank.hp==flank.max_hp,"staggered dive")
		_advance(birds,11)
		_check(flank.hp<flank.max_hp and effects.dive==2,"squad splits locks")
		var tower := _fixture(Gun.FORT,rank)
		front = _dummy(tower,Vector3.RIGHT*5)
		flank = _dummy(tower,Vector3(8,0,2))
		_fire(tower)
		_fire(tower)
		_advance(tower,15)
		_check(impacts.is_empty(),"tower deploys before firing")
		_advance(tower,1)
		_check(front.hp<front.max_hp and (flank.hp<flank.max_hp)==(rank==2),"second barrel")
		front.hp = 0
		tower.player += Vector3.LEFT*10
		var old := flank.hp
		_advance(tower,65)
		_check(flank.hp<old and effects.sentry==(10 if rank==2 else 8),"independent sentries and local retarget")
		var traps := _fixture(Gun.MINE,rank)
		_check(traps.gear.allowed(5) and traps.gear.allowed(10),"fire core and echo")
		front = _dummy(traps,Vector3.RIGHT*8)
		_fire(traps)
		front.p += Vector3.BACK*6
		_advance(traps,60)
		_check(impacts.is_empty() and traps.arsenal.devices.active.size()==1,"trap waits after landing")
		front.p -= Vector3.BACK*6
		_advance(traps,1)
		_check(impacts.size()==1 and effects.cash==1 and traps.arsenal.devices.active.size()==int(rank==2),"trap opens on crossing")
		_advance(traps,92)
		_check(effects.cash==(2 if rank==2 else 1) and traps.arsenal.devices.active.is_empty(),"no recursive secondary mine")
		var gate := _fixture(Gun.GATE,rank)
		front = _dummy(gate,Vector3.RIGHT*5)
		flank = _dummy(gate,Vector3(5,0,1))
		flank.state = World.Act.WIND
		var elite := gate.summon(3,Vector3.RIGHT*4.6)
		elite.age = 2.0
		_fire(gate)
		_advance(gate,10)
		_check(front.p.x>10 and flank.p.x==5 and is_equal_approx(elite.p.x,4.6)
				and effects.transit==1,"gate preserves telegraphs and large bodies")
		var barrier := _fixture(Gun.GATE,rank)
		barrier.player = World.LIMIT-Vector3(3.6,0,1)
		front = _dummy(barrier,World.LIMIT)
		_fire(barrier)
		_advance(barrier,12)
		_check(front.p==front.p.clamp(-World.LIMIT,World.LIMIT) and barrier.player.distance_to(front.p)>3.71,
				"corner exit clamped and safe")
		var dial := _fixture(Gun.CLOCK,rank)
		front = _dummy(dial,Vector3.RIGHT*6)
		_fire(dial)
		_fire(dial)
		front.p += Vector3.BACK*3
		dial._hit(front,19.0,Vector3.RIGHT,0,Gun.WHEEL)
		var damage := front.max_hp-front.hp
		_advance(dial,26)
		var expected := dial.gear.damage(dial.gear.guns[0])+damage*(0.24+rank*0.08)
		_check(front.p.is_equal_approx(Vector3.RIGHT*6) and impacts.size()==3 and is_equal_approx(impacts[1],expected)
				and is_equal_approx(impacts[2],expected),"clock cannot replay itself")
		var credit := _fixture(Gun.CLOCK,rank)
		front = _dummy(credit,Vector3.RIGHT*5)
		front.hp = 1000
		flank = _dummy(credit,Vector3.RIGHT*7)
		_fire(credit)
		credit._hit(front,2000.0,Vector3.RIGHT,0,Gun.WHEEL)
		_advance(credit,31)
		_check((flank.hp<flank.max_hp)==(rank==2) and (rank!=2 or is_equal_approx(impacts.back(),credit.gear.damage(credit.gear.guns[0])*2.4)),
				"capped transfer from a dead lock")
		var beam := _fixture(Gun.DAWN,rank)
		front = _dummy(beam,Vector3.RIGHT*6)
		flank = _dummy(beam,Vector3(6,0,5))
		var cross := _dummy(beam,Vector3.RIGHT*10)
		_fire(beam)
		_advance(beam,9)
		_check(impacts.is_empty(),"orbital mark")
		_advance(beam,49)
		_check(front.hp<front.max_hp and flank.hp<flank.max_hp and (cross.hp<cross.max_hp)==(rank==2)
				and effects.sunmark==(4 if rank==2 else 2),"two distinct sweep axes")
		var lamp := _fixture(Gun.LAMP,rank)
		front = _dummy(lamp,Vector3.RIGHT*6)
		for j in 3:
			var c := World.Cell.new()
			c.p = front.p+Vector3.BACK*0.86*j
			c.amount = 2
			lamp.cells.append(c)
		_fire(lamp)
		_advance(lamp,77)
		_check(lamp.cells.size()==2-rank and lamp.gear.coins==2+2*rank and lamp.gear.xp==lamp.gear.coins
				and effects.pickup==1+rank and effects.lantern==1+rank,"courier credits real cells")
		var silk := _fixture(Gun.LOOM,rank)
		front = _dummy(silk,Vector3.RIGHT*3)
		_dummy(silk,Vector3(9,0,0))
		_dummy(silk,Vector3(3,0,6))
		flank = _dummy(silk,Vector3(4.8,0,1.71))
		var edge := _dummy(silk,Vector3.RIGHT*5)
		_fire(silk)
		_advance(silk,17)
		_check(impacts.size()==4 and edge.hp<edge.max_hp and flank.hp==flank.max_hp,"thread perimeter distinct hits")
		_advance(silk,19)
		_check((flank.hp<flank.max_hp)==(rank==2) and effects.pluck==1,"third-rank inner triangle")
	var lost := _fixture(Gun.FORT)
	var victim := _dummy(lost,Vector3.RIGHT*7)
	_fire(lost)
	victim.hp = 0
	_advance(lost,59)
	_check(impacts.is_empty(),"empty emplacement holds fire")
	lost.start_wave()
	_check(lost.arsenal.devices.active.is_empty(),"deployment state clears across waves")
