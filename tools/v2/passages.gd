extends SceneTree
## Deterministic campaign sampling. Print raw rows to the caller's log only.
## No real profile, purchase overrides, or changes to the simulation clock.
const W := preload("res://battle/world.gd")
const Pilot := preload("res://battle/pilot.gd")
const STEP := 1.0/60
const HEADER := "seed,site,opener,wave,phase,sim_s,wave_s,survival_s,chief,chief_s,casts,injury,hp,max_hp,level,kills,total_kills,local_kills,payout,coins,rerolls,spent,peak,mounts,modules"
var verdict := 0
var wins := 0
var plays := 0
var stats := {}
var receipts := {}
var subject: W

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sites := range(W.Stations.NAMES.size())
	var openers := range(3)
	var seeds := []
	for item in args:
		if item.is_valid_int(): seeds.append(int(item))
		if item.begins_with("--site="): sites = [int(item.get_slice("=",1))]
		if item.begins_with("--opener="): openers = [int(item.get_slice("=",1))]
	if seeds.is_empty(): seeds.append(41037)
	print("ROW ",HEADER)
	for value in seeds:
		for site in sites:
			for opener in openers:
				play(value,site,opener)
	print("PASSAGES games=",plays," cleared=",wins," sources=",receipts," errors=",verdict)
	quit(verdict)

func cue(key,a,b,value) -> void:
	if key=="hurt":
		stats.injury += int(value)
		var kind := subject.last_hit
		var source := str(kind)
		if subject.boss and subject.boss.kind==kind:
			var chief := subject.boss
			source = W.Encounter.Art.keys()[chief.attack]
			if chief.state==W.Act.DASH and chief.attack==W.Encounter.Art.FREIGHT:
				source += "_nose" if b.is_equal_approx(chief.p) else "_coach"
		receipts[source] = receipts.get(source,0)+int(value)
		print("HIT %s,%s,%s,%s,%s,%s"%[subject.seed_value,subject.station,subject.wave+1,snappedf(subject.time,0.01),source,value])
	if key=="break":
		var id := int(value)
		if id>=W.Encounter.Kind.TOP and not W.Encounter.is_elite(id): stats.local += 1
	if key=="warn" and W.Encounter.is_elite(int(value)): stats.casts += 1

func _row(w: W,opener: int) -> void:
	var b := w.gear
	var guns := PackedStringArray()
	for g in b.guns: guns.append("%d.%d"%[g.kind,g.rank+1])
	var parts := PackedStringArray()
	for id in b.modules.size():
		if b.modules[id]: parts.append("%d.%d"%[id,b.modules[id]])
	var row := [w.seed_value,w.station,opener,w.wave+1,W.Phase.keys()[w.phase],
		snappedf(w.elapsed,0.01),snappedf(w.time,0.01),W.DURATION[w.wave],w.last_boss,
		snappedf(stats.frames*STEP,0.01),stats.casts,stats.injury,b.hp,b.max_hp,b.level,
		w.wave_kills,b.kills,stats.local,w.payout,b.coins,stats.rerolls,0,stats.peak,"|".join(guns),"|".join(parts)]
	if w.phase==W.Phase.SHOP:
		stats.shop = row
	else:
		print("ROW ",",".join(PackedStringArray(row)))

func _metrics() -> void:
	stats = {"frames":0,"casts":0,"injury":0,"peak":0,"rerolls":0,"local":0}

func play(value: int,site: int,opener: int) -> void:
	var w := W.new(value,opener,site)
	subject = w
	var b := w.gear
	_metrics()
	w.fx.connect(cue)
	w.start_wave()
	plays += 1
	for frame in 60*1080:
		match w.phase:
			W.Phase.FIGHT:
				w.step(STEP,Pilot.steer(w))
				stats.peak = maxi(stats.peak,w.enemies.size())
				if w.boss: stats.frames += 1
				if w.phase in [W.Phase.SHOP,W.Phase.LOST,W.Phase.CLEARED]:
					_row(w,opener)
			W.Phase.CHOICE:
				w.level_up(Pilot.choice(b))
				if w.phase==W.Phase.SHOP: _row(w,opener)
			W.Phase.SHOP:
				var cmd := Pilot.purchase(b,opener)
				var ok := true
				match cmd[0]:
					"buy": ok = b.buy(cmd[1])
					"fuse": ok = b.fuse(cmd[1])
					"merge": ok = b.merge(cmd[1])
					"refresh":
						ok = b.reroll()
						stats.rerolls += 1
					"next":
						var row: Array = stats.shop
						row[20] = stats.rerolls
						row[21] = row[19]-b.coins
						print("ROW ",",".join(PackedStringArray(row)))
						_metrics()
						w.next_wave()
					_: ok = false
				if not ok:
					push_error("Transaction failed "+str(cmd))
					verdict = 1
					return
			W.Phase.CLEARED:
				wins += 1
				return
			W.Phase.LOST: return
	push_error("No campaign ending seed=%d site=%d opener=%d"%[value,site,opener])
	verdict = 1
