extends SceneTree
## Logic only. The same script also runs against 2.0.0.
## Natural campaign purchases are measured separately in tools/v2/passages.gd.
const W := preload("res://battle/world.gd")
const B := W.Build
const Gun := B.Gun
const Chip := B.Chip
const DT := 1.0/60.0
const TRIALS := 2048
var errors := 0
var cues := {}

func _initialize() -> void:
	for missing in [1,3,6]:
		for locks in [0,1]:
			_shelves(missing,locks)
	for kind in [Gun.DRAGON,Gun.LOOM]:
		for rank in 3:
			for kit in [false,true]:
				_link(kind,rank,kit)
	print("BALANCE errors=",errors)
	quit(int(errors>0))

func _matches(b: B) -> bool:
	for i in B.GUN_SLOTS:
		if b.match_base(b.offers[i])>=0: return true
	return false

func _shelves(missing: int,locks: int) -> void:
	var hits := [0,0,0,0]
	var spent := 0
	for index in TRIALS:
		var b := B.new(41037+index,index%B.WEAPONS.size())
		b.open_shop()
		for i in range(1,B.CAPACITY):
			b.guns.append(B.Mount.new((index+i*5)%B.WEAPONS.size()))
		for i in B.CAPACITY:
			b.guns[i].rank = 1 if i<missing else 2
		# Let the compulsory first-shop match leave the exclusion window.
		for stop in 3: b.open_shop()
		var first := _matches(b)
		if first:
			hits[0] += 1
			continue
		b.coins = 100
		b.locked[0] = locks>0
		var locked := b.offers[0]
		for attempt in range(1,4):
			if not b.reroll() or (locks and b.offers[0]!=locked):
				errors += 1
				break
			if _matches(b):
				hits[attempt] += 1
				break
		spent += 100-b.coins
	print("SHELF targets=",missing," locks=",locks," first_hits=",hits,
		" misses=",TRIALS-hits.reduce(func(a,b): return a+b)," fee=",spent)

func _cue(key: String,_a: Vector3,_b: Vector3,_amount: float) -> void:
	cues[key] = cues.get(key,0)+1

func _link(kind: int,rank: int,kit: bool) -> void:
	# Same seed, shape and target health. Only the partner condition changes.
	# No chase, XP, movement or critical-rate upgrade. Retain natural criticals.
	var w := W.new(41037,kind)
	var gear := w.gear
	var g := gear.guns[0]
	g.rank = rank
	g.pos = Vector3.UP
	g.aim = Vector3.RIGHT
	w.player = Vector3.ZERO
	w.arsenal.reset()
	w.fx.connect(_cue)
	cues.clear()
	for offset in [Vector3.ZERO,Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,
			Vector3.FORWARD,Vector3(1,0,1),Vector3(-1,0,-1)]:
		var e := w.summon(0,Vector3.RIGHT*6+offset*1.25)
		e.age = 1.0
		e.hp = 1.0e6
		e.max_hp = e.hp
	if kit and kind==Gun.LOOM: gear._install(Chip.NEEDLE)
	if kit and kind==Gun.DRAGON:
		# One real ice cannon impact, excluded from credited damage.
		var frost := B.Mount.new(Gun.FROST)
		frost.pos = g.pos
		frost.aim = g.aim
		w.arsenal._shoot(w,gear,frost,w.enemies[0])
	# Restore the critical stream to match the dry run.
	w.rng.seed = 41037
	w.arsenal._shoot(w,gear,g,w.enemies[0])
	g.cooldown = 999
	for tick in 60:
		w.elapsed += DT
		for e in w.enemies:
			e.frozen = maxf(0,e.frozen-DT)
			e.scald = maxf(0,e.scald-DT)
		w.arsenal.step(w,DT)
	if kit and not cues.has("steam" if kind==Gun.DRAGON else "thread"):
		errors += 1
	print("LINK ",B.WEAPONS[kind][5]," rank=",rank+1," kit=",kit,
		" damage=",snappedf(gear.damage_for(kind),0.01)," steam=",cues.get("steam",0),
		" thread=",cues.get("thread",0))
