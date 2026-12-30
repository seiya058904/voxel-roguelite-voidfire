extends SceneTree
## Run Godot --headless --path game --script <absolute path to tools/route_matrix.gd>.
## Public World commands for campaign trials. Direct inventory injection only in
## the separate gun tests. Simulation time excludes menus, hit stop and slow motion.
const World := preload("res://battle/world.gd")
const Pilot := preload("res://battle/pilot.gd")
const Build := World.Build
const DT := 1.0/60.0
const SEEDS := [41037,42744]
const MODS := [3,4,1,2,3,0,1,0,0,0,0,0]
const MIXES := {
	"barrage":[2,5,8,2,7,6], "element":[4,5,7,6,1,9],
	"kinetic":[0,1,3,9,0,4], "hybrid":[0,8,4,5,8,1]
}
const FIRE := ["round","rail","salvo","scatter","laser","arc","frost","gravity","mortar","blade"]
var shots := 0
var hits := 0
var events := 0
var raw_loss := 0
var rows := 0
var errors := 0
var output: FileAccess

func _initialize() -> void:
	var folder := ProjectSettings.globalize_path("res://../output/routes/")
	DirAccess.make_dir_recursive_absolute(folder)
	output = FileAccess.open(folder.path_join("runs.jsonl"),FileAccess.WRITE)
	if not output:
		push_error("Cannot create runs.jsonl")
		quit(1)
		return
	for seed_id in SEEDS:
		for mode in ["still","skip","guns","regular"]:
			_run(mode,World.new(seed_id),"campaign")
	var layouts := {}
	for kind in Build.WEAPONS:
		var rack := []
		rack.resize(Build.CAPACITY)
		rack.fill(kind)
		layouts[Build.WEAPONS[kind][5]] = rack
	layouts.merge(MIXES)
	for seed_id in SEEDS:
		for label in layouts:
			for wave in [-1,0,8,13,15]:
				var w := World.new(seed_id)
				w.gear.guns.clear()
				for kind in layouts[label]:
					var gun := Build.Mount.new(kind)
					gun.rank = 1
					w.gear.guns.append(gun)
				w.gear.modules = PackedInt32Array(MODS)
				w.gear.max_hp = 12+MODS[3]*3
				w.gear.hp = w.gear.max_hp
				w.gear.needed = 99999
				w.wave = maxi(0,wave-1)
				_run(label,w,"single" if wave<0 else ("pack" if wave==0 else "fixed"))
	output.close()
	print("ROUTES ",rows," errors ",errors)
	quit(1 if errors or rows!=SEEDS.size()*(4+layouts.size()*5) else 0)

func _capture(key: String,_a: Vector3,_b: Vector3,value: float) -> void:
	if key in FIRE:
		shots += 1
	elif key in ["hit","critical"]:
		hits += 1
	elif key=="hurt":
		events += 1
		raw_loss += int(value)

func _targets(w: World, packed: bool) -> void:
	# Equal, stationary dummies allow all shots to land without overkill.
	w.enemies.clear()
	for i in (7 if packed else 1):
		var at := Vector3(0,0,6)
		if i>0:
			at = Vector3(((i-1)%3-1)*1.4,0,4.5 if i<=3 else 7.5)
		var e := w.summon(0,w.player+at)
		e.hp = 1000000.0
		e.max_hp = e.hp
		e.age = 1.0
	for tick in 12*60:
		w.elapsed += DT
		w.arsenal.step(w,DT)

func _trade(w: World, mode: String) -> void:
	if mode=="skip":
		w.next_wave()
		return
	var b := w.gear
	var cmd := Pilot.purchase(b)
	if mode=="guns" and cmd[0]=="buy" and cmd[1]==Build.MOD_SLOT:
		# Same merge/reroll preference as Pilot, skipping the module offer.
		for i in b.guns.size():
			if b.pair(i)>=0 and b.guns[i].rank>0 and b.coins>=28:
				b.merge(i)
				return
		if b.reroll_cost<=9 and b.coins>=b.reroll_cost+25 and b.reroll():
			return
		w.next_wave()
		return
	match cmd[0]:
		"buy": b.buy(cmd[1])
		"fuse": b.fuse(cmd[1])
		"merge": b.merge(cmd[1])
		"refresh": b.reroll()
		_: w.next_wave()

func _run(label: String,w: World,mode: String) -> void:
	shots = 0
	hits = 0
	events = 0
	raw_loss = 0
	var b := w.gear
	var peak := 0
	var phases := []
	var chiefs := []
	var entered := -1.0
	var outcome := "limit"
	var six_at := 0
	var hp_open := b.hp
	w.fx.connect(_capture)
	w.start_wave()
	if mode in ["single","pack"]:
		_targets(w,mode=="pack")
		outcome = "dummy"
		peak = w.enemies.size()
	else:
		for tick in (60*1050 if mode=="campaign" else 60*180):
			match w.phase:
				World.Phase.FIGHT:
					if not six_at and b.guns.size()==Build.CAPACITY:
						six_at = w.wave+1
					w.step(DT,Vector3.ZERO if label=="still" else Pilot.steer(w))
					peak = maxi(peak,w.enemies.size())
					if w.boss:
						if entered<0:
							entered = w.time
						if World.Encounter.is_boss(w.boss.kind) and not phases.has(w.boss.tier):
							phases.append(w.boss.tier)
					elif entered>=0:
						chiefs.append([w.wave+1,snappedf(w.time-entered,0.001)])
						entered = -1.0
				World.Phase.CHOICE:
					w.level_up(Pilot.choice(b))
				World.Phase.SHOP:
					if mode=="fixed":
						outcome = "survived"
						break
					_trade(w,label)
				_:
					outcome = World.Phase.keys()[w.phase]
					break
	var rack := []
	var theoretical := 0.0
	for gun in b.guns:
		rack.append([gun.kind,gun.rank+1])
		theoretical += 1.0/b.interval(gun)
	# Opening a shop heals the player. Compare HP before this heal. Fixed
	# fixtures have no on-pickup healing, no level-ups and no previous shops.
	var hp := maxi(0,hp_open-raw_loss) if mode=="fixed" else b.hp
	var data := {
		"mode":mode,"label":label,"seed":w.seed_value,"outcome":outcome,
		"wave":0 if outcome=="dummy" else w.wave+1,"seconds":snappedf(w.elapsed,0.001),
		"peak":peak,"rack":rack,"six_at":six_at,"modules":Array(b.modules),"module_buys":b.mod_buys,
		"hp":hp,"hp_max":b.max_hp,"hurt_events":events,"kills":b.kills,"coins":b.coins,
		"shots":shots,"hits":hits,"fire_hz":snappedf(shots/w.elapsed,0.001),
		"end_nominal_hz":snappedf(theoretical,0.001),"dps":snappedf(b.total_damage()/w.elapsed,0.1),
		"damage":b.dealt,"phases":phases,"chief_kill_seconds":chiefs,
		"chief_left":snappedf(w.boss.hp,0.1) if w.boss else 0.0
	}
	if shots<=0 or hits<=0 or (label=="guns" and b.mod_buys>0) or (outcome=="CLEARED" and phases!=[0,1,2]):
		errors += 1
		push_error("Invalid trial "+JSON.stringify(data))
	output.store_line(JSON.stringify(data))
	output.flush()
	rows += 1
	print(mode," ",label," ",w.seed_value," ",outcome," wave ",data.wave," hp ",hp," kills ",b.kills,
		" dps ",data.dps," Hz ",data.fire_hz," chief ",chiefs)
