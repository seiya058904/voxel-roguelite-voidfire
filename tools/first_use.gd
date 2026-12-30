extends SceneTree
## Measure frame-to-frame intervals including menus and wave entry. Run with the
## exported pack, --max-fps 120 --disable-vsync -- --replay --cycles=2 <file.csv>.
## The cycle count disables captures. Stop after one normal run and a 10 s fixture.
const Main := preload("res://main.gd")
const World := Main.World
var host: Main
var log_file: FileAccess
var last_time := 0
var begin := 0
var previous_world: World
var known := {}
var marks := PackedStringArray()
var index := 0
var supplement := false
var finished := false

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	var args := OS.get_cmdline_user_args()
	if "--replay" not in args or "--cycles=2" not in args or DisplayServer.get_name()=="headless":
		quit(1)
		return
	log_file = FileAccess.open(args[-1],FileAccess.WRITE)
	log_file.store_line("frame,elapsed_us,delta_us,fixture,wave,phase,count,canvas,mesh,surface,draw,specialization,new_events")
	begin = Time.get_ticks_usec()
	host = Main.new()
	root.add_child(host)
	print("main_ready_us ",Time.get_ticks_usec()-begin)
	RenderingServer.frame_post_draw.connect(_record)

func _mark(key: String) -> void:
	if not known.has(key):
		marks.append(key)
		known[key] = true

func _cue(key: String, _a: Vector3,_b: Vector3,_amount: float) -> void:
	_mark("fx-"+key)

func _record() -> void:
	if finished:
		return
	var now := Time.get_ticks_usec()
	var w := host.w
	if previous_world != w:
		w.fx.connect(_cue)
		previous_world = w
	var phase: String = "TITLE" if host.ui.menu else World.Phase.keys()[w.phase]
	_mark(phase)
	if phase=="FIGHT":
		_mark("wave-%d"%(w.wave+1))
	for g in w.gear.guns:
		_mark("gun-%d"%g.kind)
	for e in w.enemies:
		_mark("foe-%d"%e.kind)
	var delta := 0 if last_time==0 else now-last_time
	log_file.store_line("%d,%d,%d,%d,%d,%s,%d,%d,%d,%d,%d,%d,%s"%[
		index,now-begin,delta,int(supplement),w.wave+1,phase,w.enemies.size(),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW),
		Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION),
		"|".join(marks)])
	marks.clear()
	index += 1
	last_time = now
	if not supplement and w.phase==World.Phase.CLEARED and host.replay.wait_ticks>36:
		supplement = true
		_extra.call_deferred()
	elif supplement and w.phase==World.Phase.FIGHT and w.wave==2 and w.time>=10:
		finished = true
		log_file.close()
		print("OBSERVED ",index," frames ",known.keys())
		var ok := true
		for i in World.Build.WEAPONS:
			ok = ok and known.has("gun-%d"%i)
		for i in World.Encounter.NAMES.size():
			ok = ok and known.has("foe-%d"%i)
		quit(0 if ok else 1)
	elif w.phase==World.Phase.LOST:
		quit(1)

func _extra() -> void:
	host.act("start")
	var w := host.w
	w.gear.guns.clear()
	for kind in [2,3,6,7,9,0]:
		w.gear.guns.append(World.Build.Mount.new(kind))
	w.gear.needed = 99999
	w.gear.hp = 99
	w.gear.max_hp = 99
	host.replay.target_crowd = 90
	host.replay.stress = true
	w.wave = 2
	w.start_wave()
	host.field.attach(w)
