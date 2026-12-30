extends SceneTree
## Reuse this exact file with both Windows PCKs. Do not load player preferences.
## Same population at the start of every step. No wave director, no pickups UI
## interruptions. Both versions retain real simulation, shots, models and audio.
const Main := preload("res://main.gd")
const World := preload("res://battle/world.gd")
var host: Main
var samples := PackedInt32Array()
var prior_usec := 0
var active := false
var frames := 0
var spawned := 0
var before := 0
var lowest := 999
var peak_orbs := 0
var peak_vram := 0
var path: String
var done := false

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	path = OS.get_cmdline_user_args()[0]
	# Setting --replay detaches preferences. Replace only the steering layer.
	host = Main.new()
	root.add_child(host)
	host.replay = null
	host.set_physics_process(false)
	host.set_process_input(false)
	host.set_process_unhandled_input(false)
	host.ui.demo = true
	host.ui.menu = false
	host.w = World.new(41037)
	var w := host.w
	host.ui.w = w
	for kind in [1,2,0,1,2]:
		w.gear.guns.append(World.Build.Mount.new(kind))
	w.wave = 2
	w.fx.connect(host._effect)
	w.screen.connect(host._phase)
	w.start_wave()
	w.enemies.clear()
	w.player = Vector3(0,0,-5.0)
	w.gear.hp = 999
	w.gear.max_hp = 999
	w.gear.needed = 999999
	w.boss_seen = true
	w.timer = 1000
	host.field.view = 22.6
	host.field.attach(w)
	host.sound.track(true)
	active = true
	before = Time.get_ticks_usec()

func _physics_process_custom() -> void:
	var w := host.w
	while w.enemies.size()<60:
		var angle := 2.399963*spawned
		var radius := 8.5+float(spawned%8)*0.59
		var pos := Vector3(cos(angle),0,sin(angle))*radius
		w.summon(spawned%3,pos)
		spawned += 1
	var theta := frames/60.0*0.57
	var target := Vector3(cos(theta)*7.6,0,sin(theta)*5.4)
	# Same positional path and per-tick distance, even though native speed differs.
	w.player = target
	var velocity := Vector3(-sin(theta)*7.6,0,cos(theta)*5.4)*0.57
	w.velocity = velocity
	w.step(1.0/60,velocity/w.gear.speed())
	peak_orbs = maxi(peak_orbs,w.orbs.size())
	lowest = mini(lowest,w.enemies.size())
	frames += 1
	if frames == 60*26:
		done = true

func _physics_process(_delta: float) -> bool:
	if active and not done:
		_physics_process_custom()
	return false

func _process(_delta: float) -> bool:
	if not active:
		return false
	if frames>120:
		var now := Time.get_ticks_usec()
		if prior_usec:
			samples.append(now-prior_usec)
		prior_usec = now
		peak_vram = maxi(peak_vram,int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))
	if done:
		var f := FileAccess.open(path,FileAccess.WRITE)
		f.store_string(JSON.stringify({"frame_us":samples,"steps":frames,"spawned":spawned,"min_alive_after":lowest,
			"wave":3,"crowd_before":60,"guns":6,"kills":host.w.gear.kills,"peak_orbs":peak_orbs,
			"elapsed":host.w.elapsed,"wall_us":Time.get_ticks_usec()-before,"video_bytes":peak_vram,
			"gpu":RenderingServer.get_video_adapter_name(),"version":ProjectSettings.get_setting("application/config/version")}))
		f.close()
		print("MATCHED ",frames," ",samples.size()," ",host.w.gear.kills)
		quit()
	return false