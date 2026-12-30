extends SceneTree
## Repeat identical 2D commands to verify cached geometry and cold/warm draw cost.
## Run against the identical project with and without changes to ui/craft.gd.
const Display := preload("res://ui/display.gd")
const World := Display.World
const STEPS := ["title","health","damage","boss","shop","upgrade","pause","ending"]
var ui := Display.new()
var trace: FileAccess
var out: String
var draw_start := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	trace = FileAccess.open(out+".csv",FileAccess.WRITE)
	trace.store_line("view,frame,canvas_us,draws")
	ui.w = World.new(41037)
	ui.demo = true
	root.add_child(ui)
	ui.set_process(false)
	ui.draw.connect(func(): draw_start = Time.get_ticks_usec())
	var b := ui.w.gear
	for view in STEPS:
		match view:
			"health":
				ui.menu = false
				ui.w.start_wave()
				for i in range(1,6):
					b.guns.append(World.Build.Mount.new(i))
					b.guns[i].cooldown = b.interval(b.guns[i])*i*0.19
				b.xp = 4
			"damage":
				b.hp = 3
				ui.tray_offset = 287.4
			"boss":
				ui.w.wave = 2
				ui.w.boss = ui.w.summon(3,Vector3.ZERO)
			"shop":
				b.coins = 44
				b.open_shop()
				ui.w.set_phase(World.Phase.SHOP)
			"upgrade":
				b.roll_choices()
				ui.w.set_phase(World.Phase.CHOICE)
			"pause":
				ui.pause = true
			"ending":
				ui.pause = false
				ui.w.set_phase(World.Phase.CLEARED)
		ui.age = 5.0
		for frame in 200:
			ui.queue_redraw()
			await RenderingServer.frame_pre_draw
			trace.store_line("%s,%d,%d,%d" % [view,frame,Time.get_ticks_usec()-draw_start,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
			await RenderingServer.frame_post_draw
			if frame==199:
				var snap := root.get_texture().get_image()
				print(view," ",snap.save_png(out+"-"+view+".png"))
	trace.close()
	quit()
