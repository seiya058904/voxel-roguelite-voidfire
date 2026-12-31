extends SceneTree
## Run from the repository root with Godot --headless --path game --script res://test/combat_test.gd
## Boundary fixtures inject a single hazard. Full runs use only player inputs.

const Build := preload("res://battle/build.gd")
const World := preload("res://battle/world.gd")
const Advice := preload("res://ui/advice.gd")
const Pilot := preload("res://battle/pilot.gd")
const Gun := Build.Gun
const MOD := Build.MOD_SLOT
const DT := 1.0 / 60.0
const SEED := 41037

var errors := 0
var checks := 0


func _initialize() -> void:
	_shop()
	_undo()
	_wave_end()
	_overtime()
	_loss()
	_recovery()
	_motion_and_cells()
	_crowd()
	for slam in [false, true]:
		_boundary(slam, false)
		_boundary(slam, true)
	_escape_prompts()
	var trial := _play(SEED, Gun.WHEEL)
	_check(trial == _play(SEED, Gun.WHEEL), "fixed seed and inputs must reproduce the trajectory")
	_check(World.new(SEED).border(0) != World.new(SEED + 1).border(0), "other seed varies spawns")
	for kind in [Gun.RAIL,Gun.ROCKET]:
		_play(SEED, kind)
	print("COMBAT_TEST checks=", checks, " failures=", errors)
	quit(1 if errors else 0)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(label)


func _offer(gear: Build, id: int) -> int:
	# The three weapon offers now come from a larger pool. Use real paid refreshes.
	for attempt in 32:
		var slot := gear.offers.find(id)
		if slot >= 0:
			return slot
		if not gear.reroll():
			break
	_check(false,"no offer for weapon %d" % id)
	return -1


func _shop() -> void:
	var gear := Build.new(SEED)
	_check(not gear.sell(0) and not gear.merge(0), "protect the last weapon")
	gear.open_shop()
	var money := gear.coins
	_check(not gear.buy(-1) and not gear.buy(gear.offers.size()) and gear.coins == money, "invalid purchase")
	gear.coins = 0
	_check(not gear.buy(0) and not gear.reroll() and gear.coins == 0, "insufficient funds")
	gear.coins = 1200
	var slot := gear.offers.find(Gun.WHEEL)
	var module := gear.offers[MOD]
	var unlocked := (slot+1)%Build.GUN_SLOTS
	gear.locked[slot] = true
	gear.locked[MOD] = true
	var cost := gear.reroll_cost
	var goods := gear.offers.duplicate()
	_check(gear.reroll() and gear.coins == 1200-cost and gear.reroll_cost > cost
		and not goods.has(gear.offers[unlocked]) and gear.offers[MOD]==module,
		"refresh with a locked module must change more than the order")
	gear.locked.fill(true)
	gear.locked[unlocked] = false
	goods = gear.offers.duplicate()
	money = gear.coins
	var second := gear.reroll_cost
	_check(gear.reroll() and gear.coins == money-second and not goods.has(gear.offers[unlocked]),
		"one unlocked gun can be replaced by another kind")
	gear.locked[MOD] = false
	money = gear.coins
	var third := gear.reroll_cost
	_check(gear.reroll() and gear.coins == money-third and gear.reroll_cost > third, "reroll price")
	_check(gear.offers[slot] == Gun.WHEEL and gear.offers[MOD] != module, "locked gun stays and free module changes")
	gear.locked[MOD] = true
	module = gear.offers[MOD]
	gear.open_shop()
	_check(gear.offers[slot] == Gun.WHEEL and gear.offers[MOD] == module and gear.reroll_cost == cost,
		"locks persist to next shop, price resets")
	money = gear.coins
	gear.locked.fill(true)
	_check(not gear.reroll() and gear.coins == money, "all locked must not charge")
	var new_volley := gear.volley(-1,Gun.WHEEL)
	_check(gear.buy(slot) and not gear.locked[slot] and gear.offers[slot] == -1
		and gear.coins == money - gear.price(Gun.WHEEL), "buy locked gun")
	_check(is_equal_approx(new_volley,gear.volley()), "free-slot volley preview matches purchase")
	_check(not gear.buy(slot), "sold items cannot be bought twice")
	money = gear.coins
	_check(gear.reroll() and Build.WEAPONS.has(gear.offers[slot]) and gear.coins == money - cost
		and gear.offers[MOD] == module, "paid refresh restores the one sold weapon even with all other slots locked")
	_check(gear.buy(MOD) and gear.modules[module - Build.WEAPONS.size()] == 1, "equip shop module")
	gear.locked.fill(false)
	gear.coins = 25000
	_check(gear.merge(1) and gear.guns.size() == 1 and gear.guns[0].rank == 1,
		"merge into the later slot")
	for i in 2:
		_check(gear.buy(_offer(gear,Gun.WHEEL)), "restock same weapon")
	_check(not gear.merge(0), "different ranks cannot merge")
	_check(gear.merge(1) and gear.merge(0) and gear.guns[0].rank == Build.MAX_RANK,
		"two pairs form a top-rank weapon")
	for i in Build.CAPACITY - 1:
		_check(gear.buy(_offer(gear,Gun.RAIL)), "fill inventory")
	# A full three-gun shelf must include an unowned kind against this
	# two-kind rack. Exercise that actual offer without assuming a particular
	# off-build weapon must appear within a fixed number of random rolls.
	_check(gear.reroll(),"stock a complete shelf for a full rack")
	var missing := -1
	for i in Build.GUN_SLOTS:
		if Build.WEAPONS.has(gear.offers[i]) and not gear.has_weapon(gear.offers[i]):
			missing = i
			break
	_check(missing>=0,"real nonmatching offer on a full rack")
	money = gear.coins
	_check(not gear.buy(missing) and gear.coins == money
		and gear.guns.size() == Build.CAPACITY, "full slots must not charge")
	_check(not gear.fuse(missing) and not gear.fuse(-1) and not gear.fuse(gear.offers.size())
		and not gear.fuse(MOD) and gear.coins == money, "no fuse for invalid, module or absent weapon")
	_check(gear.reroll(), "restock with a full loadout")
	slot = _offer(gear,Gun.RAIL)
	gear.locked[slot] = true
	money = gear.coins
	gear.coins = gear.price(Gun.RAIL) - 1
	_check(not gear.fuse(slot) and gear.coins == gear.price(Gun.RAIL) - 1 and gear.locked[slot],
		"insufficient funds for full-slot fusion")
	gear.coins = money
	var fused_volley := gear.volley(-1,Gun.RAIL,gear.match_base(Gun.RAIL))
	_check(gear.fuse(slot) and gear.guns.size() == Build.CAPACITY and gear.guns[1].rank == 1
		and gear.coins == money - gear.price(Gun.RAIL) and gear.offers[slot] == -1 and not gear.locked[slot],
		"full loadout can pay to fuse directly without overfilling")
	_check(is_equal_approx(fused_volley,gear.volley()),"full-slot volley preview replaces the matching weapon")
	_check(gear.undo() and gear.guns.size() == Build.CAPACITY and gear.guns[1].rank == 0
		and gear.coins == money and gear.offers[slot] == Gun.RAIL and gear.locked[slot],
		"undo full-slot fusion restores tier, lock, offer and price")
	var refund := gear.refund(0)
	_check(gear.sell(0) and gear.coins == money + refund and gear.guns.size() == Build.CAPACITY - 1,
		"sell upgraded gun for displayed refund")
	_check(gear.undo() and gear.coins == money and gear.guns.size() == Build.CAPACITY
		and gear.guns[0].rank == Build.MAX_RANK, "undo sale restores original mount and rank")


func _undo() -> void:
	var gear := Build.new(SEED)
	gear.open_shop()
	gear.coins = 200
	gear.hp -= 4
	gear.offers[MOD] = Build.WEAPONS.size() + 3
	var hp := gear.hp
	var maximum := gear.max_hp
	var slot := gear.offers.find(Gun.WHEEL)
	_check(not gear.undo() and gear.buy(MOD) and gear.max_hp == maximum + 3 and gear.hp == hp + 3,
		"armor purchase applies health and unlocks undo")
	gear.locked[slot] = true
	_check(gear.undo() and gear.max_hp == maximum and gear.hp == hp and gear.modules[3] == 0
		and gear.coins == 200 and gear.locked[slot] and not gear.undo(),
		"undo armor exactly once and retain unrelated lock changes")
	_check(gear.buy(slot) and gear.undo() and gear.guns.size() == 1 and gear.coins == 200
		and gear.offers[slot] == Gun.WHEEL and gear.locked[slot], "undo locked weapon purchase")
	_check(gear.buy(slot) and gear.merge(1) and gear.undo() and gear.guns.size() == 2
		and gear.guns[0].rank == 0 and gear.guns[1].rank == 0 and gear.coins == 200 - gear.price(Gun.WHEEL),
		"undo merge restores both original guns without undoing the purchase")
	_check(gear.sell(1) and gear.reroll() and not gear.undo(), "reroll closes previous transaction")
	_check(gear.buy(0), "purchase before leaving shop")
	gear.open_shop()
	_check(not gear.undo(), "transactions cannot be undone in the next shop")


func _wave_end() -> void:
	var w := World.new(SEED)
	w.start_wave()
	w.time = World.DURATION[0] - DT / 2.0
	w.gear.collect(20)
	w.step(DT, Vector3.ZERO)
	_check(w.phase == World.Phase.CHOICE and w.ending, "pending choices before the shop")
	var t := w.time
	w.step(DT, Vector3.FORWARD)
	w.level_up(-1)
	_check(w.time == t and w.gear.level == 1, "pending choices freeze combat")
	for i in 2:
		_check(w.gear.choices.size() == 3 and w.gear.choices.all(w.gear.allowed),
			"three options, no upgrade without its required weapon")
		_check(w.gear.choices.size() == 3 and w.gear.choices.count(w.gear.choices[0]) == 1
			and w.gear.choices[1] != w.gear.choices[2], "no duplicate upgrade card")
		w.level_up(0)
	_check(w.phase == World.Phase.SHOP and w.gear.level == 3 and w.gear.xp == 0,
		"resolve both levels and enter shop once")
	w.next_wave()
	_check(w.wave == 1 and w.phase == World.Phase.FIGHT and w.time == 0.0, "start next wave")


func _overtime() -> void:
	for kind in [3, World.Encounter.FINAL]:
		var w := World.new(SEED)
		w.wave = World.Campaign.CHAMPION.find(kind)
		w.start_wave()
		w.enemies.clear()
		w.time = World.DURATION[w.wave] - DT / 2.0
		var boss := w.summon(kind, w.player + Vector3.RIGHT * 5.0)
		if kind == World.Encounter.FINAL:
			boss.tier = 2
			boss.cycle = 1
			boss.age = 2.0
		boss.hp = 1.0
		w.gear.guns[0].cooldown = 0.23
		w.step(DT, Vector3.ZERO)
		_check(w.remaining() == 0.0 and w.phase == World.Phase.FIGHT and w.boss == boss,
			"time alone cannot clear a champion wave")
		for frame in 180:
			if w.phase == World.Phase.FIGHT:
				w.step(DT, Vector3.ZERO)
			elif w.phase == World.Phase.CHOICE:
				w.level_up(0)
			else:
				break
		var expected := World.Phase.CLEARED if kind == World.Encounter.FINAL else World.Phase.SHOP
		_check(w.phase == expected and w.boss == null and w.gear.kills == 1,
			"killing the last champion clears overtime")


func _loss() -> void:
	var w := World.new(SEED)
	w.start_wave()
	w.enemies.clear()
	w.summon(0, w.player + Vector3.RIGHT * 0.24)
	w.gear.hp = 1
	# A simultaneous twelfth battery must not revive a lethal contact hit.
	w.gear.modules[7] = 1
	w.gear.picked = 11
	var cell := World.Cell.new()
	cell.p = w.player
	cell.amount = 1
	w.cells.append(cell)
	w.invincible = 0.0
	w.step(DT, Vector3.ZERO)
	_check(w.phase == World.Phase.LOST and w.gear.hp == 0, "contact damage causes defeat")
	var t := w.time
	w.step(DT, Vector3.RIGHT)
	w.next_wave()
	_check(w.phase == World.Phase.LOST and w.time == t, "defeat cannot resume")


func _recovery() -> void:
	var w := World.new(SEED)
	var b := w.gear
	w.timer = 100
	b.hp = 2
	b.choices.assign([7,1,3])
	_check(Advice.suggested(w)==3,"low HP favours immediate armour before delayed healing")
	b.choices.assign([7,1,0])
	_check(Advice.suggested(w)==7,"low HP recognises a capacitor without armour")
	b.modules[7] = 1
	b.picked = 10
	b.needed = 99999
	for i in 2:
		var c := World.Cell.new()
		c.amount = 6
		c.p = w.player
		w.cells.append(c)
		w.step(DT,Vector3.ZERO)
		_check(b.hp==2+i and b.coins==6*(i+1),"heal after twelve groups, independent of their value")
	b.modules[6] = 2
	b.open_shop()
	_check(b.hp==8,"market heals three plus one per jet")
	b.open_shop()
	_check(b.hp==b.max_hp,"market healing cannot exceed the health cap")
	b.picked = 23
	b.collect(1)
	_check(b.hp==b.max_hp,"capacitor cannot overheal")


func _motion_and_cells() -> void:
	var w := World.new(SEED)
	_check(World.ARENA==Vector2(68,46) and w.gear.speed()==7.8,"arena and base movement")
	for stacks in [0,2]:
		w.gear.modules[2] = stacks
		w.gear.modules[6] = stacks
		var speed := w.gear.speed()
		var direction := Vector3(1,0,1).normalized()
		var v := Vector3.ZERO
		for tick in 4:
			v = World.steer(v,direction,speed,DT)
		_check(is_equal_approx(v.length(),speed),"four-tick start with and without upgrades")
		for tick in 3:
			v = World.steer(v,Vector3.ZERO,speed,DT)
		_check(v.is_zero_approx(),"three-tick brake with and without upgrades")
		var next := World.wall_slide(World.LIMIT,Vector3(speed,0,-speed))
		_check(next==Vector3.FORWARD*speed,"keep the tangential component along the wall")
		w.player = World.LIMIT
		w.velocity = direction*speed
		w.timer = 10.0
		w.step(DT,direction)
		_check(w.velocity.is_zero_approx(),"no phantom movement into a corner")
		w.step(DT,-direction)
		_check(w.player.x<World.LIMIT.x and w.player.z<World.LIMIT.z,"reverse away in one tick")
		var cell := World.Cell.new()
		cell.p = w.player+Vector3.LEFT*(w.gear.pickup_radius()-0.01)
		cell.amount = 2
		w.cells.append(cell)
		var coins := w.gear.coins
		for tick in 22:
			w.step(DT,Vector3.ZERO)
		_check(w.cells.is_empty() and w.gear.coins==coins+2,"nearby cell arrives and pays once")
	var distant := World.Cell.new()
	distant.p = -World.LIMIT
	distant.amount = 1
	w.cells.append(distant)
	for tick in 4*60:
		w.step(DT,Vector3.ZERO)
	_check(w.cells.size()==1 and distant.p==-World.LIMIT,"leave time for manual pickup")
	for tick in 3*60:
		w.step(DT,Vector3.ZERO)
	_check(w.cells.is_empty() and w.gear.coins==5,"recall from the opposite corner")


func _crowd() -> void:
	var w := World.new(SEED)
	w.start_wave()
	w.streak = 8  # Incoming group has three members, but only one slot remains.
	w.timer = 0.0
	for i in World.MAX_CROWD - 1 - w.enemies.size():
		w.summon(0, Vector3((i%28)*1.2-16,0,floori(i/28.0)*1.2-9))
	w.step(DT, Vector3.ZERO)
	_check(w.enemies.size() == World.MAX_CROWD, "truncate the group at the crowd limit")
	w.timer = 0.0
	w.step(DT, Vector3.ZERO)
	_check(w.enemies.size() == World.MAX_CROWD, "full crowd rejects subsequent spawns")
	w.wave = World.Campaign.CHAMPION.find(3)
	w.start_wave()
	w.time = World.Campaign.arrive(w.wave)-DT*2
	w.streak = 8
	for i in World.MAX_CROWD - 2 - w.enemies.size():
		w.summon(0, Vector3((i%28)*1.2-16,0,floori(i/28.0)*1.2-9))
	w.step(DT, Vector3.ZERO)
	_check(w.enemies.size() == World.MAX_CROWD - 1 and not w.boss_seen,
		"late wave reserves a slot for the lion")
	w.time = World.Campaign.arrive(w.wave)
	w.step(DT, Vector3.ZERO)
	_check(w.boss_seen and w.boss != null and w.enemies.size() == World.MAX_CROWD,
		"the boss enters even at capacity without overflowing")
	for corner in [World.LIMIT, -World.LIMIT,World.LIMIT*Vector3(-1,0,1),World.LIMIT*Vector3(1,0,-1)]:
		w.player = corner
		var safe := true
		for i in 80:
			var point := w.border(i % 4)
			safe = safe and point == point.clamp(-World.LIMIT, World.LIMIT)
			safe = safe and point.distance_to(w.player) > 9.0
		_check(safe, "spawn inside the arena and away from a cornered player")


func _boundary(slam: bool, inside: bool) -> void:
	var w := World.new(SEED)
	w.start_wave()
	w.enemies.clear()
	w.timer = 10.0
	w.gear.guns[0].cooldown = 10.0
	w.invincible = 0.0
	w.player = Vector3.RIGHT * 4.0
	var lion := w.summon(3, Vector3.ZERO)
	lion.cd = 0
	lion.cycle = 1 if slam else 0
	w.step(DT, Vector3.ZERO)
	_check(lion.state == World.Act.WIND and lion.slam == slam, "lion enters correct warning")
	var locked := lion.target
	var width: float = (World.SLAM_RADIUS if slam else World.RADIUS[3]) + World.PLAYER_R
	var offset := width + (-0.02 if inside else 0.02)
	w.player = lion.p + Vector3(0 if slam else 4.0, 0, offset)
	var before := w.gear.hp
	for frame in 180:
		if lion.state == World.Act.RECOVER:
			break
		w.step(DT, Vector3.ZERO)
		if lion.state == World.Act.WIND and (w.gear.hp != before or lion.target != locked):
			_check(false, "telegraph moved or applied early damage")
			break
	_check(lion.state == World.Act.RECOVER and lion.target == locked, "strike follows locked aim")
	_check(before - w.gear.hp == (3 if inside else 0),
		"lion hazard boundary slam=%s inside=%s" % [slam, inside])


func _escape_prompts() -> void:
	# Follow each suggested direction in the real simulation until the lion lands.
	# In particular, a full-speed reversal must account for braking distance.
	var cases := 0
	var prompted := 0
	var hits := []
	var full := Build.new(SEED).speed()
	for speed in [-full,-5.7,0.0,5.7,full]:
		for distance in [1.8, 2.3, 3.0, 3.4, 3.8]:
			for seconds_left in [0.1, 0.2, 0.25, 0.3, 0.4, 0.5, 0.6]:
				cases += 1
				var w := World.new(SEED)
				w.timer = 10.0
				w.player = Vector3.RIGHT * distance
				w.velocity = Vector3.RIGHT * speed
				w.gear.guns[0].cooldown = 10.0
				var boss := w.summon(3, Vector3.ZERO)
				World.Encounter._windup(w,boss,World.Encounter.Art.STOMP)
				boss.wind = 1.0 - seconds_left / boss.delay
				var dir := Advice.escape(w)
				if dir.is_zero_approx():
					continue
				prompted += 1
				var before := w.gear.hp
				for frame in 60:
					w.step(DT, dir)
					if boss.state != World.Act.WIND:
						break
				if w.gear.hp < before or boss.state != World.Act.RECOVER:
					hits.append([speed, distance, seconds_left, dir])
	print("slam fixtures=", cases, " prompts=", prompted, " failed=", hits.size())
	_check(prompted > 0 and prompted < cases, "offer escapes only when reachable")
	_check(hits.is_empty(), "following an immediate escape hint must avoid a lone slam %s" % [hits])


func _play(seed_value: int, kind: int) -> Array:
	var w := World.new(seed_value, kind)
	w.start_wave()
	var stores := 0
	var trail := []
	var peak := 0
	var phases := {}
	var b := w.gear
	for frame in 60 * 1050:
		match w.phase:
			World.Phase.FIGHT:
				w.step(DT, Pilot.steer(w))
				peak = maxi(peak, w.enemies.size())
				if w.boss and w.boss.kind == World.Encounter.FINAL:
					phases[w.boss.tier] = true
				if frame % 120 == 0:
					trail.append([w.wave, w.player, w.gear.hp, w.gear.kills, w.gear.coins,
						w.enemies.size(), w.rng.state, w.gear.rng.state])
			World.Phase.CHOICE:
				trail.append(w.gear.choices.duplicate())
				w.level_up(Pilot.choice(b))
			World.Phase.SHOP:
				var cmd := Pilot.purchase(b,kind)
				trail.append([b.offers.duplicate(),cmd])
				var ok := true
				match cmd[0]:
					"buy": ok = b.buy(cmd[1])
					"fuse": ok = b.fuse(cmd[1])
					"merge": ok = b.merge(cmd[1])
					"refresh": ok = b.reroll()
					"next":
						stores += 1
						w.next_wave()
					_: ok = false
				if not ok:
					_check(false,"failed transaction %s" % [cmd])
					break
			_:
				break
	_check(stores == World.DURATION.size()-1 and w.wave == stores and w.gear.level > 1,
		"full campaign and all shop exits, gun %d" % kind)
	_check(peak <= World.MAX_CROWD and w.gear.guns.size() == Build.CAPACITY,
		"bounded enemy count and full loadout, gun %d" % kind)
	_check(w.phase == World.Phase.CLEARED and w.boss_seen and w.boss == null and phases.size()==3,
		"must reach all phases and defeat the final boss, gun %d" % kind)
	print("run seed=", seed_value, " start=", kind, " phase=", World.Phase.keys()[w.phase],
		" seconds=", snappedf(w.elapsed, 0.01), " shops=", stores, " peak=", peak,
		" guns=", w.gear.guns.size(), " hp=", w.gear.hp, " level=", w.gear.level, " kills=", w.gear.kills)
	return trail
