extends SceneTree
## Fixed, mixed six-gun loadout for isolating the marginal effect of a single
## upgrade. This fixture intentionally makes no claim about shop availability.
const World := preload("res://battle/world.gd")
const Pilot := preload("res://battle/pilot.gd")
const Build := World.Build
const DT := 1.0/60.0
const RACK := [1,2,3,5,6,8]
const LOAD := [3,3,1,2,3,0,1,0,0,0,0,0]
const MIXES := [[0,3,9,4,1,7],[1,5,6,7,4,9],[2,8,7,6,3,5]]

# Test-only paired ablation. The normal game always uses Build.
class EarlierWing extends Build:
	func arc_retention(_preview := -1) -> float:
		return 0.76

class Trial extends World:
	var close_packets := 0
	var frozen_packets := 0
	var extra_jumps := 0
	var follow := 0
	var loss := 0
	var first_pick := -1.0

	func _hit(e: Enemy, raw: float, dir: Vector3, force: float, weapon: int) -> void:
		if e.hp>0:
			if player.distance_squared_to(e.p)<=Build.CLOSE_RANGE*Build.CLOSE_RANGE:
				close_packets += 1
			if e.frozen>0:
				frozen_packets += 1
		super._hit(e,raw,dir,force,weapon)

	func event(key: String, _a: Vector3, _b: Vector3, value: float) -> void:
		match key:
			"arc": follow = 0
			"chain":
				follow += 1
				if follow>3+int(value):
					extra_jumps += 1
			"hurt": loss += int(value)
			"pickup":
				if first_pick<0:
					first_pick = time

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(1)
		return
	var f := FileAccess.open(args[0],FileAccess.WRITE)
	if not f:
		push_error("Cannot open module study file")
		quit(1)
		return
	var invalid := 0
	if args.size()>1 and args[1]=="wing":
		# Reproduce the six initial cases, then evaluate thirty held-out seeds.
		for trial in range(60):
			if trial>=6 and trial<30:
				continue
			for branch in ["none","earlier","release"]:
				var data := _trial(41037+1707*trial,-1 if branch=="none" else 9,-1,branch=="earlier")
				data.branch = branch
				if not data.valid:
					invalid += 1
				f.store_line(JSON.stringify(data))
			f.flush()
		f.close()
		print("WING trials 108 invalid ",invalid)
		quit(int(invalid>0))
		return
	var extremes := args.size()>1 and args[1]=="extreme"
	for trial in 6:
		for index in (Build.WEAPONS.size()+MIXES.size() if extremes else Build.MODS.size()+1):
			var data := _trial(41037+1707*trial,-1,index) if extremes else _trial(41037+1707*trial,index-1)
			if not data.valid:
				invalid += 1
			f.store_line(JSON.stringify(data))
			f.flush()
		print("Trial finished seed ",41037+1707*trial)
	f.close()
	print("EXTREMES " if extremes else "MODULES ",6*(Build.WEAPONS.size()+MIXES.size() if extremes else Build.MODS.size()+1)," invalid ",invalid)
	quit(int(invalid>0))

func _trial(seed_id: int, mod: int, preset := -1, earlier := false) -> Dictionary:
	var w := Trial.new(seed_id)
	if earlier:
		w.gear = EarlierWing.new(seed_id ^ 0x75A)
	var b := w.gear
	b.guns.clear()
	var layout := RACK.duplicate()
	if preset>=Build.WEAPONS.size():
		layout = MIXES[preset-Build.WEAPONS.size()]
	elif preset>=0:
		layout.fill(preset)
	var spend := 0
	for kind in layout:
		var g := Build.Mount.new(kind)
		g.rank = 2 if preset>=0 or kind in [1,3,5] else 1
		spend += b.price(kind)*(1<<g.rank)
		b.guns.append(g)
	var valid := true
	for id in LOAD.size():
		for n in LOAD[id]:
			valid = _add(b,id) and valid
	if preset<0:
		b.hp -= 3
	if mod>=0:
		valid = _add(b,mod) and valid
	b.needed = 99999
	w.wave = 14
	w.fx.connect(w.event)
	w.start_wave()
	for tick in 60*180:
		w.step(DT,Pilot.steer(w))
		if w.phase!=World.Phase.FIGHT:
			break
	w.fx.disconnect(w.event)
	return {
		"seed":seed_id,"module":mod,"levels":Array(b.modules),"hp":b.hp,"rack":layout,
		"preset":preset,"list_price":spend,
		"outcome":World.Phase.keys()[w.phase],"seconds":snappedf(w.time,0.01),
		"valid":valid and w.phase in [World.Phase.CLEARED,World.Phase.LOST],
		"damage":b.dealt,"kills":b.kills,"loss":w.loss,"picked":b.picked,
		"close_packets":w.close_packets,"frozen_packets":w.frozen_packets,
		"extra_jumps":w.extra_jumps,"first_pick":snappedf(w.first_pick,0.01),
		"boss_left":snappedf(w.boss.hp,0.1) if w.boss else 0.0
	}

func _add(b: Build, id: int) -> bool:
	b.choices.assign([id])
	b.xp = b.needed
	return b.choose(0)
