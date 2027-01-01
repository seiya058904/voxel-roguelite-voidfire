extends RefCounted
## Opt-in deterministic player for replaying release builds. Uses public game commands.
const World := preload("battle/world.gd")
const Pilot := preload("battle/pilot.gd")
var target_crowd := 0
var cycles := 1
var rounds := 0
var peak_orbs := 0
var stages: Array = []
var profile_id := 0
var trace: Array = []
var probes: Array = []
var worst_pool := 0
var min_crowd := 9999
var clock_start := Time.get_ticks_msec()
var end_wave := 15
var from_wave := 1
var tag := ""
var tick := 0
var wait_ticks := 0
var phase := -1
var shots: Dictionary = {}
var frames := PackedInt32Array()
var host
var fast := false
var recording := false
var stress := false
var film := false
var previous := 0
var peak := 0
var maximum_memory := 0.0
var maximum_video := 0.0
var shop_visits := 0
var choice_visits := 0
var attack_seen := false
var slam_seen := false
var quit_delay := -1
var location: String

func _init(game, args: PackedStringArray) -> void:
	host = game
	fast = "--fast" in args
	recording = "--record" in args
	stress = "--pressure" in args
	film = "--film" in args
	for arg in args:
		if arg.begins_with("--crowd="):
			target_crowd = clampi(int(arg.get_slice("=",1)),0,World.MAX_CROWD-1)
			stress = true
		if arg.begins_with("--cycles="):
			cycles = clampi(int(arg.get_slice("=",1)),1,100)
		if arg.begins_with("--from-wave=") and film:
			from_wave = clampi(int(arg.get_slice("=",1)),1,15)
		if arg.begins_with("--to-wave=") and film:
			end_wave = clampi(int(arg.get_slice("=",1)),from_wave,15)
	location = "user://capture-%d-%d" % [int(Time.get_unix_time_from_system()),OS.get_process_id()]
	DirAccess.make_dir_recursive_absolute(location)
	print("Evidence ",ProjectSettings.globalize_path(location))
	tag = "normal"
	if fast:
		tag = "fast"
		Engine.physics_ticks_per_second *= 5
		Engine.time_scale = 5
		Engine.max_physics_steps_per_frame = 20
	if recording or stress:
		tag = "pressure" if stress else "six-gun-showcase"
	elif film:
		tag = "movie"

func snap(key: String) -> void:
	if shots.has(key) or recording or stress or film or cycles>1 or OS.has_feature("web") or DisplayServer.get_name()=="headless":
		return
	shots[key] = true
	await RenderingServer.frame_post_draw
	var f: Image = host.get_viewport().get_texture().get_image()
	var path := location+"/"+key+".png"
	var err := f.save_png(path)
	previous = 0
	print("Captured ",key," = ",err)

func _refill(w: World) -> void:
	while w.enemies.size()<target_crowd:
		var kind: int = [0,2,0,4,1,0,5,6,7,8,9][profile_id%11]
		var dir := Vector3.RIGHT.rotated(Vector3.UP,profile_id*2.39996)
		var p := (w.player+dir*(5.0+float(profile_id%19)*0.64)).clamp(-World.LIMIT,World.LIMIT)
		w.summon(kind,p)
		profile_id += 1

func _sample(w: World) -> void:
	var elapsed_ms := Time.get_ticks_msec()-clock_start
	if probes.is_empty() or elapsed_ms-probes.back()[0]>=1000:
		probes.append([elapsed_ms, rounds+1, w.wave+1, w.enemies.size(), w.orbs.size(),
			Performance.get_monitor(Performance.OBJECT_COUNT),Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
			Performance.get_monitor(Performance.MEMORY_STATIC),host.field.effects.particles.size(),host.field.effects.pulses.size()])
	if w.boss and World.Encounter.is_boss(w.boss.kind) and not stages.has(w.boss.tier):
		stages.append(w.boss.tier)

func measure() -> void:
	var w: World = host.w
	var now := Time.get_ticks_usec()
	_sample(w)
	if previous > 0:
		frames.append(now-previous)
	previous = now if not host.ui.menu and w.phase == World.Phase.FIGHT and w.time>1.5 else 0
	if frames.size()%60 == 0:
		maximum_memory = maxf(maximum_memory,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0)
		maximum_video = maxf(maximum_video,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0)
	if quit_delay>=0:
		quit_delay -= 1
		if quit_delay == 0:
			_finish()
		return
	if host.ui.menu:
		if tick>=43:
			snap("title")
	elif phase != w.phase:
		# A World.step can finish a wave after before_step(). The waiting counter
		# still belongs to the previous phase until the next simulation tick.
		return
	elif w.phase == World.Phase.FIGHT:
		peak = maxi(peak,w.enemies.size())
		peak_orbs = maxi(peak_orbs,w.orbs.size())
		if w.time>1.5:
			min_crowd = mini(min_crowd,w.enemies.size())
		worst_pool = maxi(worst_pool,host.field.effects.count)
		if w.wave==14:
			if w.boss and w.boss.age>0.7 and w.boss.age<1.2:
				snap("sunrise")
			if w.boss and w.boss.wind>0.51:
				snap("eclipse-%d"%w.boss.tier)
			if w.final_clock>0.28:
				snap("eclipse-wings")
			if w.final_clock>0.52:
				snap("last-light")
		if w.wave==8 and w.time>10.8:
			snap("bells")
		if w.wave==5 and w.time>9.9:
			snap("fox")
		if w.wave==10 and w.time>16.4:
			snap("overdrive")
		if w.wave==13 and w.time>13.6:
			snap("rush")
		if w.wave == 0 and w.time>4.0:
			snap("first")
		if w.wave == 0 and w.time>12.0:
			snap("market")
		if w.wave == 1 and w.time>8.5:
			snap("second")
		if w.gear.guns.size()==6 and w.time>3.85:
			snap("six")
		if w.wave == 2 and w.time>17.9:
			snap("overview")
		if w.wave == 12 and w.time>19.5:
			snap("late")
		if w.boss:
			attack_seen = attack_seen or w.boss.state == World.Act.DASH
			slam_seen = slam_seen or (w.boss.slam and w.boss.state==World.Act.RECOVER)
			if w.boss.wind > 0.42:
				snap("stomp" if w.boss.slam else "lion")
			if w.boss.wind > 0.83:
				snap("ring" if w.boss.slam else "charge")
		if (recording or stress) and w.time>= (36.0 if stress else 25.5):
			quit_delay = 4
	elif w.phase == World.Phase.CHOICE and wait_ticks > 28:
		snap("choice")
		if w.wave == 2:
			snap("late-choice")
	elif w.phase == World.Phase.SHOP and wait_ticks > 38:
		snap("shop")
		if w.wave == 1:
			snap("second-shop")
		if w.wave == 13:
			snap("final-shop")
	elif w.phase == World.Phase.CLEARED or w.phase == World.Phase.LOST:
		if wait_ticks>(165 if film else 64):
			print("COMPLETE ",rounds+1," ",World.Phase.keys()[w.phase]," hp ",w.gear.hp," kills ",w.gear.kills," time ",w.elapsed)
			trace.append([rounds+1,w.gear.hp,w.gear.kills,w.elapsed,w.gear.total_damage(),stages.duplicate()])
			rounds += 1
			if rounds<cycles and w.phase==World.Phase.CLEARED:
				host.act("retry",0)
				phase = -1
				stages.clear()
				return
			snap("end")
			if film:
				host.sound.shutdown()
			quit_delay = 6

func _film_start() -> void:
	# Deterministically replay earlier chapters without drawing or mixing.
	# No gear, times or enemy HP are assigned here.
	var w: World = host.w
	host.skipping = true
	host.sound.mute(true)
	while w.wave+1<from_wave and w.phase!=World.Phase.LOST:
		match w.phase:
			World.Phase.FIGHT:
				host.advance(1.0/60.0,Pilot.steer(w))
			World.Phase.CHOICE: host.act("choice",Pilot.choice(w.gear))
			World.Phase.SHOP:
				var cmd := Pilot.purchase(w.gear)
				host.act(cmd[0],cmd[1])
			_: break
	host.skipping = false
	host.sound.mute(false)
	host.field.attach(w)
	host.sound.scene(w.wave,false)
	host.ui.changed()
	host.ui.hurt = 0
	host.ui.wave_blink = 1.5

func before_step() -> Vector3:
	tick += 1
	var w: World = host.w
	if quit_delay>=0:
		return Vector3.ZERO
	if host.ui.menu:
		if tick>= (1 if from_wave>1 else (125 if film else 66)):
			host.act("start",0)
			w = host.w
			if from_wave>1:
				_film_start()
			if recording or stress:
				if target_crowd:
					w.gear.guns.clear()
					for i in [3,4,5,6,7,8]:
						var g := World.Build.Mount.new(i)
						g.rank = 2
						w.gear.guns.append(g)
				else:
					for i in [1,2,0,1,2]:
						w.gear.guns.append(World.Build.Mount.new(i))
				w.wave = 2
				w.start_wave()
				host.field.attach(w)
				w.gear.needed = 99999
				if stress:
					if target_crowd==0:
						for i in 50:
							w.summon(i%3,w.border(i%4))
					w.gear.hp = 999
					w.gear.max_hp = 999
		else:
			return Vector3.ZERO
	if w.phase != phase:
		phase = w.phase
		wait_ticks = 0
		if film:
			print("MOVIE ",tick," ",World.Phase.keys()[phase]," wave ",w.wave+1)
		if phase == World.Phase.CHOICE:
			choice_visits += 1
		if phase == World.Phase.SHOP:
			shop_visits += 1
	wait_ticks += 1
	if w.phase == World.Phase.FIGHT:
		if target_crowd:
			_refill(w)
		if not (stress or recording):
			var overview := w.wave in [2,8,13] and w.time>15.0 and w.time<20.5
			host.field.view = host.field.FAR_VIEW if overview else host.field.DEFAULT_VIEW
		return Pilot.steer(w)
	if w.phase == World.Phase.CHOICE:
		var index := Pilot.choice(w.gear)
		if wait_ticks>25:
			host.ui.keyboard = "choice"+str(index)
		if wait_ticks>(95 if film else 40):
			host.act("choice",index)
	elif w.phase == World.Phase.SHOP:
		if film and w.wave+1==end_wave and wait_ticks>=40:
			host.sound.shutdown()
			quit_delay=6
			return Vector3.ZERO
		if film and w.wave==0 and wait_ticks<=232:
			var same := w.gear.offers.find(w.gear.guns[0].kind)
			match wait_ticks:
				31: host.ui.keyboard = "buy"+str(same)
				61: host.act("buy",same)
				96: host.act("slot",1)
				128: host.ui.keyboard = "undo0"
				171: host.act("undo")
				204: host.ui.keyboard = ""
			# Undo leaves the same wallet and shelf for the normal route.
			return Vector3.ZERO
		var period := 51 if film else 16
		var spent := wait_ticks-(232 if film and w.wave==0 else 0)
		if spent>29:
			var cmd := Pilot.purchase(w.gear)
			host.ui.keyboard = cmd[0]+str(cmd[1])
			if (spent-29)%period==0:
				host.act(cmd[0],cmd[1])
	return Pilot.steer(w) if w.phase==World.Phase.FIGHT else Vector3.ZERO

func _finish() -> void:
	var w: World = host.w
	var report := {"mode":tag,"gpu":RenderingServer.get_video_adapter_name(),"seed":w.seed_value,
		"phase":World.Phase.keys()[w.phase],"level":w.gear.level,"hp":w.gear.hp,"kills":w.gear.kills,
		"guns":w.gear.guns.size(),"wave":w.wave+1,"shops":shop_visits,"choices":choice_visits,
		"charge_seen":attack_seen,"stomp_seen":slam_seen,"peak_crowd":peak,"steps":tick,"elapsed":w.elapsed,
		"memory_static_peak_mib":maximum_memory,"video_peak_mib":maximum_video,"frames":frames.size()}
	if not frames.is_empty():
		var a := frames.duplicate()
		a.sort()
		for k in [50,95,99,100]:
			report["p%d_ms"%k] = a[ceili(k*a.size()/100.0)-1]/1000.0
		var slow := 0
		var worst := 0
		var count := ceili(0.01*a.size())
		var total := 0
		for i in count:
			worst += a[a.size()-1-i]
		for d in a:
			total += d
			if d>16666:
				slow += 1
		report["over_16_67ms"] = slow
		report["average_fps"] = 1.0e6*a.size()/maxi(1,total)
		report["low_1pct_fps"] = 1.0e6*count/maxi(1,worst)
	report["crowd_floor"] = target_crowd
	report["peak_orbs"] = peak_orbs
	report["peak_batch"] = worst_pool
	report["min_crowd"] = min_crowd
	report["cycles"] = rounds
	report["boss_phases"] = stages
	report["wall_ms"] = Time.get_ticks_msec()-clock_start
	print("REPLAY ",JSON.stringify(report))
	report["trace"] = trace
	report["probes"] = probes
	report["frame_us"] = frames
	var file := FileAccess.open(location+"/run.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report))
	host.get_tree().quit(0 if recording or stress or (film and w.wave+1==end_wave and w.phase==World.Phase.SHOP) or w.phase==World.Phase.CLEARED else 1)
