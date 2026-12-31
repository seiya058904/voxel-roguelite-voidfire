extends SceneTree
## Deterministic linkage tests, independent of the rendered frame rate.
const World := preload("res://battle/world.gd")
const Build := World.Build
const Advice := preload("res://ui/advice.gd")
const Chip := Build.Chip
const DT := 1.0/60
var errors := 0
var checks := 0
var events := {}

func _initialize() -> void:
	_inventory()
	_compatibility()
	_shop()
	_recovery()
	_travel()
	_triggers()
	_shots()
	print("UPGRADES checks=",checks," failures=",errors)
	quit(int(errors>0))

func check(ok: bool,why: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		print("FAIL ",why)

func sample(modules: Array) -> World:
	events.clear()
	var w := World.new(125)
	w.timer = 300.0
	w.gear.needed = 10000
	w.fx.connect(_cue)
	for id in modules:
		w.gear.modules[id] = 1
	return w

func _cue(key: String,_a: Vector3,_b: Vector3,_amount: float) -> void:
	events[key] = events.get(key,0)+1

func _inventory() -> void:
	var count := Build.MODS.size()
	check(count==Build.LIMITS.size() and count==Build.Upgrades.HUES.size() and count==Advice.STATS.size()
		and count==Chip.size(),"inventory columns")
	var w := sample([])
	var b := w.gear
	check(not b.allowed(Chip.THREAD),"initial thread")
	b.guns.append(Build.Mount.new(0))
	check(not b.allowed(Chip.THREAD),"duplicate mounts")
	b.guns.append(Build.Mount.new(2))
	check(b.allowed(Chip.THREAD),"separate weapons")
	var names := {}
	for i in count:
		var title: String = Build.MODS[i][0]
		check(not names.has(title),"unique "+title)
		names[title] = i
		var state := b.rng.state
		var start := Advice.stat(b,i,false)
		var end := Advice.stat(b,i,true)
		check(start!="" and end!="" and start!=end and Advice.label(b,i)!="","projection "+title)
		check(b.rng.state==state and b.modules[i]==0,"pure preview "+title)
		check(FileAccess.file_exists("res://ui/mod%d.png"%i),"portrait "+title)
	b.hp = 5
	for i in 300:
		b.roll_choices()
		check(b.choices.size()==3 and b.choices[0]!=b.choices[1] and b.choices[0]!=b.choices[2]
			and b.choices[1]!=b.choices[2] and b.choices.all(b.allowed),"three distinct allowed choices")
		check(b.choices.any(func(id): return id in [Chip.GOURD,Chip.ARMOR,Chip.RECOVERY,Chip.PARASOL]),"low hp option")
	b.hp = b.max_hp
	var second := Build.new(120)
	var appearances := {}
	for i in 256:
		second.roll_choices()
		for id in second.choices:
			appearances[id] = true
	for id in count:
		if second.allowed(id):
			check(appearances.has(id),"available option "+str(id))
	b.final_wave = true
	check(not b.allowed(Chip.ABACUS) and not b.allowed(Chip.TOKEN),"no terminal economy")
	b.final_wave = false
	b.xp = b.needed
	b.choices.assign([Chip.QUIVER,Chip.DIE,Chip.RECOVERY])
	var line := Advice.stat(b,Chip.QUIVER,true)
	check(b.choose(0) and line==Advice.stat(b,Chip.QUIVER,false),"on-level arrow preview")

func _compatibility() -> void:
	# Probe every single-mount rack through the same purchase and undo
	# paths as the shop. Do not infer eligibility from the shop's answer.
	const Gun := Build.Gun
	for kind in Build.WEAPONS:
		for rank in 3:
			var b := Build.new(125,kind)
			b.guns[0].rank = rank
			b.open_shop()
			b.coins = 100
			for id in Build.MODS.size():
				var expected := true
				match id:
					Chip.THREAD: expected = false
					Chip.FUSION,Chip.REIGNITE: expected = kind in Build.EXPLOSIVES
					Chip.SHATTER,Chip.SNOW: expected = kind in [Gun.FROST,Gun.SPIRE] or (kind==Gun.HOOK and rank==2)
					Chip.WING: expected = kind in [Gun.THUNDER,Gun.ARC]
					_:
						if Build.PARTNERS.has(id): expected = kind in Build.PARTNERS[id]
				var offer := Build.WEAPONS.size()+id
				b.offers[Build.MOD_SLOT] = offer
				var cost := b.price(offer)
				var bought := b.buy(Build.MOD_SLOT)
				var valid := bought==expected
				if bought:
					valid = valid and b.modules[id]==1 and b.coins==100-cost and b.mod_buys==1
					if not b.undo(): valid = false
				check(valid and b.coins==100 and b.mod_buys==0 and b.modules[id]==0 and b.offers[Build.MOD_SLOT]==offer,
					"purchase and rollback %d/%d/%d"%[kind,rank,id])

func _shop() -> void:
	var b := Build.new(125)
	b.coins = 99
	b.open_shop()
	var token := Build.WEAPONS.size()+Chip.TOKEN
	b.offers[Build.MOD_SLOT] = token
	b.locked[Build.MOD_SLOT] = true
	var balance := b.coins
	check(b.buy(Build.MOD_SLOT) and b.reroll_cost==0,"apply current discount")
	check(b.undo() and b.coins==balance and b.reroll_cost==3 and b.locked[Build.MOD_SLOT],"undo restores discount")
	check(b.buy(Build.MOD_SLOT) and b.reroll(),"first free refresh")
	check(b.reroll_cost==2 and b.coins==balance-Build.MODS[Chip.TOKEN][2] and not b.undo(),"commit refresh")
	check(b.reroll() and b.reroll_cost==4,"refresh staircase")
	b.open_shop()
	check(b.reroll_cost==0,"reset discount per store")
	b = Build.new(15)
	b.modules[Chip.ABACUS] = 1
	for n in 12:
		b.collect(2)
	check(b.coins==26 and b.xp==24 and b.picked==12,"bonus income is not xp or pickups")
	var w := sample([])
	b = w.gear
	w.wave = World.DURATION.size()-2
	w.start_wave()
	b.open_shop()
	var abacus := Build.WEAPONS.size()+Chip.ABACUS
	b.offers[Build.MOD_SLOT] = abacus
	b.locked[Build.MOD_SLOT] = true
	check(b.allowed(Chip.ABACUS),"income can still be spent before final supply")
	b.xp = b.needed
	w._clear_wave()
	check(w.phase==World.Phase.CHOICE and not b.allowed(Chip.ABACUS) and b.allowed(Chip.TOKEN),
		"no stranded income in pre-shop level choices")
	w.level_up(0)
	check(w.phase==World.Phase.SHOP and b.offers[Build.MOD_SLOT]!=abacus and not b.locked[Build.MOD_SLOT],
		"replace an obsolete held offer on the last shelf")
	w.next_wave()
	check(not b.allowed(Chip.ABACUS) and not b.allowed(Chip.TOKEN),"no terminal discounts")
	for profile in [[Build.Gun.ROCKET,Chip.FUSION,Chip.REIGNITE,Chip.COALS],
			[Build.Gun.SPIRE,Chip.SHATTER,Chip.SNOW],[Build.Gun.THUNDER,Chip.WING,Chip.CAPACITOR]]:
		b = Build.new(86,profile[0])
		b.guns.append(Build.Mount.new(Build.Gun.WHEEL))
		b._install(Chip.THREAD)
		for id in profile.slice(1): b._install(id)
		var lost := b.severed_by_sale(0)
		for id in profile.slice(1):
			check(lost.contains(Build.MODS[id][0]),"warn of dormant upgrade "+str(id))
		check(lost.contains(Build.MODS[Chip.THREAD][0]),"warn of lost alternating hits")
		b.guns.append(Build.Mount.new(profile[0]))
		check(b.severed_by_sale(0).is_empty(),"no warning while a backup remains")

func _recovery() -> void:
	var w := sample([Chip.GOURD,Chip.PARASOL,Chip.LION])
	var close := w.summon(0,Vector3.RIGHT*4)
	var far := w.summon(0,Vector3.RIGHT*5.01)
	var charging := w.summon(1,Vector3.LEFT)
	charging.state = World.Act.WIND
	var guard := w.summon(3,Vector3.LEFT*2)
	w.gear.hp = 5
	w._hurt(2,Vector3.RIGHT,0)
	check(w.gear.hp==5 and w.invincible>0 and w.boosts.protected_once and events.has("parasol")
		and not events.has("hurt") and close.frozen==0,"first block")
	w.invincible = 0
	w._hurt(2,Vector3.RIGHT,0)
	check(w.gear.hp==6 and w.boosts.treated and events.get("mend")==1,"rescue")
	check(close.frozen>0 and close.p.x>4.1 and far.frozen==0 and charging.frozen==0 and guard.frozen==0,"counter excludes windup/elite")
	w.invincible = 0
	w._hurt(2,Vector3.RIGHT,0)
	check(w.gear.hp==4 and events.get("mend")==1,"once per wave")
	w.start_wave()
	check(not w.boosts.treated and not w.boosts.protected_once,"next wave")
	w.gear.modules[Chip.PARASOL] = 0
	w.invincible = 0
	w._hurt(4,Vector3.RIGHT,0)
	w.boosts.tick(w,DT,1)
	check(w.gear.hp==0 and events.get("mend")==1,"no posthumous heal")

func _travel() -> void:
	var w := sample([Chip.TRIPOD,Chip.HEART,Chip.SKATES,Chip.SWALLOW])
	var gun := w.gear.guns[0]
	var before := w.interval(gun)
	for tick in 29:
		w.step(DT,Vector3.ZERO)
	check(w.interval(gun)==before,"tripod delay")
	w.step(DT,Vector3.ZERO)
	check(is_equal_approx(w.interval(gun)*1.32,before),"tripod timed")
	w.step(DT,Vector3.RIGHT)
	check(w.interval(gun)==before,"cancel tripod")
	var c := World.Cell.new()
	c.amount = 1
	c.p = w.player
	w.cells.append(c)
	w.collect_cell(0)
	check(is_equal_approx(w.speed(),w.gear.speed()*1.18),"pickup gust")
	for tick in 61:
		w.step(DT,Vector3.ZERO)
	check(is_equal_approx(w.speed(),w.gear.speed()),"gust expires")
	w.player = World.LIMIT
	var so_far := w.boosts.mileage
	for tick in 110:
		w.step(DT,Vector3.RIGHT)
	check(is_equal_approx(so_far,w.boosts.mileage),"walking into a wall adds no distance")
	w.gear.hp = 8
	w.boosts.mileage = 105
	w.boosts.travel = 20
	w.start_wave()
	w.enemies.clear()
	w.timer = 200
	for tick in 52:
		w.step(DT,Vector3.RIGHT)
	check(is_equal_approx(w.chance(),0.42) and w.gear.hp==9 and w.boosts.mileage<3.0,"cross-wave mileage")
	w.gear.modules[Chip.SCOPE] = 5
	check(w.chance()==1.0,"crit cap")
	for tick in 61:
		w.step(DT,Vector3.RIGHT)
	check(w.boosts.sprint==0 and is_equal_approx(w.chance(),0.67),"sprint timeout")

func _triggers() -> void:
	var w := sample([Chip.DIE,Chip.FESTIVAL,Chip.QUIVER,Chip.DRUM])
	for n in 4:
		check(not w.boosts.roll(false,true),"wait for forced crit")
	check(w.boosts.roll(false,true) and w.boosts.misses==0,"guaranteed crit")
	w.boosts.arrows = 6
	w.boosts.combo = 19
	w.boosts.misses = 4
	var lead := w.summon(0,Vector3.RIGHT*2.0)
	lead.hp = 1.0
	for i in 8:
		var other := w.summon(0,lead.p+Vector3.FORWARD*(0.44+i*0.61))
		other.age = 2.0
		other.hp = 1.0
	w._hit(lead,1.0,Vector3.RIGHT,0,0)
	check(events.get("petal")==1 and events.get("tailshot")==3 and events.get("critical")==1,"no recursive area/arrow crits")
	check(events.get("beat")==1 and is_equal_approx(w.boosts.tempo(),1.45),"beat sync")
	check(w.gear.kills==7 and w.gear.damage_for(0)==7 and w.boosts.arrows==0,"secondary damage attributed once")
	for i in 61:
		w.boosts.tick(w,DT,0)
	check(w.boosts.tempo()==1.0,"beat timeout")
	w = sample([Chip.SPYGLASS,Chip.THREAD,Chip.SICKLE,Chip.DRILL])
	var dummy := w.summon(0,Vector3.RIGHT*10)
	dummy.max_hp = 100
	dummy.hp = 100
	check(w.boosts.amplify(w,dummy,10,100,0)==10,"strict first-hit range")
	check(w.boosts.amplify(w,dummy,10,101,0)==20,"long range")
	dummy.hp = 67
	check(is_equal_approx(w.boosts.amplify(w,dummy,10,101,1),12.7),"alternating guns")
	check(w.boosts.amplify(w,dummy,10,101,1)==10,"no same gun bonus")
	dummy.guard = 1
	w._hit(dummy,1,Vector3.ZERO,0,1)
	check(not dummy.guard and events.has("bore"),"pierce guard")
	dummy.hp = 25
	w._hit(dummy,1,Vector3.ZERO,0,1)
	check(dummy.hp>0,"no early execute")
	w._hit(dummy,1,Vector3.ZERO,0,1)
	check(dummy.hp==0 and events.get("harvest")==1,"execute on next hit")
	var elite := w.summon(3,Vector3.RIGHT)
	elite.hp = 121
	elite.max_hp = 1000
	elite.guard = 2
	check(is_equal_approx(w.boosts.amplify(w,elite,10,0,0),11.8) and elite.guard==2,"elite immune to guard break and execution")
	w = sample([Chip.SICKLE])
	var plate := w.summon(World.Encounter.Kind.SCARAB,Vector3.RIGHT*5)
	plate.hp = 8.0
	plate.guard = 1.0
	w._hit(plate,1.0,Vector3.RIGHT,0,0,true)
	check(plate.hp>0 and not events.has("harvest"),"no chained execution")
	w._hit(plate,1.0,Vector3.RIGHT,0,0)
	check(plate.hp==0 and events.get("harvest")==1 and is_equal_approx(w.gear.total_damage(),8),
		"direct execute ignores both guard and frontal armor, no overkill credit")

func _shots() -> void:
	var w := sample([Chip.PENDULUM])
	var orb := World.Orb.new()
	orb.hostile = true
	orb.p = Vector3(4,0.73,0)
	orb.v = Vector3.LEFT*12
	w.orbs.append(orb)
	var forecast := w.orb_motion(Vector3.RIGHT*4,w.player,orb.v,DT)
	w._hostiles(DT)
	check(is_equal_approx(orb.p.x,4+forecast.x) and is_equal_approx(orb.p.x,3.87),"orb follows forecast at edge")
	orb.p.x = 4.01
	w._hostiles(DT)
	check(is_equal_approx(orb.p.x,3.81),"speed outside")
	for tick in 32:
		w._hostiles(DT)
	check(w.gear.hp==11 and w.orbs.is_empty(),"slowed flight still collides")
