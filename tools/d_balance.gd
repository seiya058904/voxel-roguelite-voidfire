extends SceneTree
## Replays the same three buyers and three paths against either 0.2.0 or D.
## No gear, XP, health, cost or spawn overrides. Boot in the game project:
## godot --headless --path game --script <absolute path to this file> -- sample 4
const World := preload("res://battle/world.gd")
const Pilot := preload("res://battle/pilot.gd")
const Build := World.Build
const DT := 1.0/60.0
const CONTROLS := ["pilot","weave","rim"]
const GOALS := [
	[0,3,9,4,1,7],
	[1,5,6,7,4,9],
	[2,8,7,6,3,5]
]
const BOOSTS := [[11,0,4,1],[9,8,1,0],[5,10,8,0]]
var errors := 0
var rows := 0
var hits := 0
var loss := 0
var attacked_by := {}
var phases := []
var calls := []
var log_file: FileAccess

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var name := "sample" if args.is_empty() else args[0]
	var count := 4 if args.size()<2 else int(args[1])
	var offset := 0 if args.size()<3 else int(args[2])
	var folder := args[4] if args.size()>4 else ProjectSettings.globalize_path("res://../output/d-balance/")
	DirAccess.make_dir_recursive_absolute(folder)
	if not name.is_valid_filename() or count<=0:
		quit(1)
		return
	log_file = FileAccess.open(folder.path_join(name+".jsonl"), FileAccess.WRITE)
	if not log_file:
		push_error("No write access to output directory")
		quit(1)
		return
	print("Engine ",Engine.get_version_info().string," ",name," x",count," offset ",offset)
	var opening := args.size()>3 and args[3]=="opening"
	var casual := args.size()>3 and args[3]=="casual"
	for trial in range(offset,offset+count):
		if casual:
			for start in 3:
				_run(41037+1707*trial,start,"weave",true)
			continue
		if opening:
			for path in ["pilot","weave","learn"]:
				for start in 3:
					_opening(41037+1707*trial,start,path)
			continue
		for path in CONTROLS:
			for start in 3:
				_run(41037+1707*trial,start,path)
		for start in 3:
			_run(41037+1707*trial,start,"still")
	log_file.close()
	print("CAMPAIGNS ",rows," errors ",errors)
	var expected := 3 if casual else (9 if opening else 12)
	quit(int(errors>0 or rows!=expected*count))

func _opening(seed_id: int, start: int, path: String) -> void:
	var w := World.new(seed_id,start)
	w.start_wave()
	var b := w.gear
	var moves := Vector3.ZERO
	var first := -1.0
	var low := b.hp
	while w.phase in [World.Phase.FIGHT,World.Phase.CHOICE]:
		if w.phase==World.Phase.CHOICE:
			w.level_up(_pick(b,start))
			continue
		if path=="pilot" or roundi(w.time/DT)%9==0:
			moves = Vector3.ZERO if path=="learn" and w.time<3.0 else _direction(w,path)
		w.step(DT,moves)
		if b.coins and first<0:
			first = w.time
		low = mini(low,b.hp)
	var reached := w.phase==World.Phase.SHOP
	if reached and not b.offers.has(start):
		errors += 1
	log_file.store_line(JSON.stringify({"seed":seed_id,"start":start,"control":path,
		"shop":reached,"coins":b.coins,"first":snappedf(first,0.01),"offer":b.offers,
		"starter_cost":b.price(start),"affordable":reached and b.coins>=b.price(start),
		"kills":b.kills,"hp_min":low,"level":b.level}))
	rows += 1

func _observe(key: String, _a: Vector3, _b: Vector3, n: float, w: World) -> void:
	if key=="hurt":
		hits += 1
		loss += int(n)
		attacked_by[w.last_hit] = attacked_by.get(w.last_hit,0)+int(n)
	if key=="warn" and World.Encounter.is_boss(int(n)):
		calls.append([w.boss.tier,w.boss.attack,snappedf(w.time,0.01)])
	if key=="phase" or key=="arrival":
		phases.append(snappedf(w.time,0.01))

func _direction(w: World, path: String) -> Vector3:
	if path=="pilot":
		return Pilot.steer(w)
	if path=="still":
		return Vector3.ZERO
	var t := w.time
	var goal: Vector3
	if path=="rim":
		# Wide ellipse, no collision prediction. Close on an elite in overtime.
		goal = Vector3(23.0*sin(t*0.31),0,-15.5*cos(t*0.31))
	else:
		goal = Vector3(11.5*sin(t*0.48),0,-7.8*cos(t*0.96))
	if w.boss and w.remaining()<=0:
		goal = w.boss.p + Vector3(sin(t),0,cos(t))*5.6
	var move := w.player.direction_to(goal)
	if path=="weave":
		for enemy in w.enemies:
			var reach: float = World.RADIUS[enemy.kind]+1.55
			var d := enemy.p.distance_to(w.player)
			if d<reach:
				move += enemy.p.direction_to(w.player)*(reach-d)*1.6
	# Quantise to one of the eight keyboard directions.
	if move.is_zero_approx():
		return Vector3.ZERO
	var angle := snappedf(atan2(move.z,move.x),PI/4)
	return Vector3(roundf(cos(angle)),0,roundf(sin(angle))).normalized()

func _pick(b: Build, start: int) -> int:
	var order := [3,7,6] if b.hp*2<=b.max_hp else [7]
	order.append_array(BOOSTS[start])
	order.append_array([3,6,2,4,1])
	for mod in order:
		if b.choices.has(mod):
			return b.choices.find(mod)
	return 0

func _shop(b: Build, start: int, stats: Dictionary) -> void:
	# Aim at six distinct guns. Lock expensive upgrades for the next market.
	var goals: Array = GOALS[start]
	for attempt in 24:
		var bought := false
		var full := b.guns.size()==Build.CAPACITY
		for kind in goals:
			var slot := b.offers.find(kind)
			if slot<0 or (full and b.match_base(kind)<0) or (not full and b.has_weapon(kind)):
				continue
			var cost: int = b.call("offer_price",kind) if b.has_method("offer_price") else b.price(kind)
			if b.coins<cost:
				if not b.locked[slot]:
					b.locked[slot] = true
					stats.locks += 1
				continue
			var before := b.coins
			bought = b.fuse(slot) if full else b.buy(slot)
			if not bought or b.coins!=before-cost:
				errors += 1
			stats.gun_cost += before-b.coins
			break
		if bought:
			continue
		var mod := b.offers[Build.MOD_SLOT]
		if full and mod>=0 and b.allowed(mod-Build.WEAPONS.size()) and b.coins>=b.price(mod):
			var before := b.coins
			if not b.buy(Build.MOD_SLOT):
				errors += 1
			stats.mod_cost += before-b.coins
			continue
		if b.coins>=b.reroll_cost+25 and b.reroll_cost<=9:
			var before := b.coins
			if b.reroll():
				stats.reroll_cost += before-b.coins
				stats.rerolls += 1
				continue
		return
	errors += 1

func _unplanned(b: Build, ledger: Dictionary) -> void:
	# One pass, left to right, accepting any affordable gun or upgrade.
	# No refreshes, locks, sales or manual merges.
	for i in b.offers.size():
		var before := b.coins
		if i==Build.MOD_SLOT:
			b.buy(i)
			ledger.mod_cost += before-b.coins
		else:
			if b.guns.size()==Build.CAPACITY:
				b.fuse(i)
			else:
				b.buy(i)
			ledger.gun_cost += before-b.coins

func _run(seed_id: int, start: int, path: String, casual := false) -> void:
	var w := World.new(seed_id,start)
	var b := w.gear
	hits = 0
	loss = 0
	attacked_by = {}
	phases = []
	calls = []
	var listener := _observe.bind(w)
	w.fx.connect(listener)
	w.start_wave()
	var ledger := {"locks":0,"gun_cost":0,"mod_cost":0,"reroll_cost":0,"rerolls":0}
	var waves := []
	var full_at := 0
	var first_iii := 0
	var moves := Vector3.ZERO
	var peak := 0
	var steps := 0
	var occupancy := 0
	var hp_min := b.hp
	var prev_hits := 0
	var previous := b.kills
	var boss_start := -1.0
	var boss_kill := -1.0
	var total_income := 0
	var wallet := 0
	for frame in 60*1050:
		match w.phase:
			World.Phase.FIGHT:
				if path=="pilot" or steps%9==0:
					moves = _direction(w,path)
				w.step(DT,moves)
				hp_min = mini(hp_min,b.hp)
				peak = maxi(peak,w.enemies.size())
				occupancy += w.enemies.size()
				steps += 1
				if w.boss and boss_start<0:
					boss_start = w.time
				elif not w.boss and boss_start>=0 and boss_kill<0:
					boss_kill = w.time-boss_start
			World.Phase.CHOICE:
				w.level_up(0 if casual else _pick(b,start))
			_:
				var rack := []
				for g in b.guns:
					rack.append([g.kind,g.rank+1])
					if g.rank==Build.MAX_RANK and first_iii==0:
						first_iii = w.wave+1
				if rack.size()==Build.CAPACITY and full_at==0:
					full_at = w.wave+1
				total_income += b.coins-wallet
				waves.append({"wave":w.wave+1,"rack":rack,"modules":Array(b.modules),
					"seconds":snappedf(w.time,0.01),"boss_sec":snappedf(boss_kill,0.01),
					"kills":b.kills-previous,"hp_min":hp_min,"hits":hits-prev_hits,
					"peak":peak,"mean":snappedf(float(occupancy)/steps,0.1),"income":b.coins-wallet,
					"wallet":wallet,"level":b.level})
				if w.phase!=World.Phase.SHOP:
					break
				if casual:
					_unplanned(b,ledger)
				else:
					_shop(b,start,ledger)
				wallet = b.coins
				previous = b.kills
				prev_hits = hits
				hp_min = b.hp
				steps = 0
				occupancy = 0
				peak = 0
				boss_start = -1.0
				boss_kill = -1.0
				w.next_wave()
	var spent: int = ledger.gun_cost+ledger.mod_cost+ledger.reroll_cost
	if (w.phase not in [World.Phase.CLEARED,World.Phase.LOST] or total_income-spent!=b.coins
			or b.coins<0 or (w.phase==World.Phase.CLEARED and (phases.size()!=3 or waves.size()!=15))):
		errors += 1
	var row := {"seed":seed_id,"start":start,"control":path,"outcome":World.Phase.keys()[w.phase],
		"wave":w.wave+1,"hp":b.hp,"max_hp":b.max_hp,"hits":hits,"damage_taken":loss,
		"hurt_by":attacked_by,"kills":b.kills,"elapsed":snappedf(w.elapsed,0.01),
		"six_at":full_at,"first_iii":first_iii,"income":total_income,"coins":b.coins,
		"ledger":ledger,"damage":b.dealt,"phases":phases,"calls":calls,"waves":waves}
	log_file.store_line(JSON.stringify(row))
	log_file.flush()
	w.fx.disconnect(listener)
	rows += 1
	print(rows," ",seed_id," ",start," ",path," ",row.outcome," wave=",w.wave+1,
		" hp=",b.hp," full=",full_at," iii=",first_iii," coins=",b.coins)
