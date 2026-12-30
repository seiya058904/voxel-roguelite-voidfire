extends SceneTree
## Render the real stage at fixed simulation positions. Never use the snapshots
## as frame-time samples; they deliberately stop for readback and compression.
const Main := preload("res://main.gd")
const World := Main.World
class Sample extends "res://main.gd":
	func _save() -> void:
		pass

var app: Main
var args := OS.get_cmdline_user_args()
var rc := 0
var destination := OS.get_environment("VOIDFIRE_REVIEW") if OS.has_environment("VOIDFIRE_REVIEW") else "user://"

func _initialize() -> void:
	_run.call_deferred()

func _frame(count := 4) -> void:
	for i in count:
		await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw

func shot(label: String, wait := 5) -> void:
	await _frame(wait)
	if DisplayServer.get_name()=="headless" or "--no-shots" in args:
		return
	var im := root.get_texture().get_image()
	var error := im.save_png(destination.path_join(label+".png")) if "--png" in args else im.save_webp(destination.path_join(label+".webp"),true,0.92)
	if error != OK or im.get_size()!=Vector2i(1920,1080):
		rc = 1
	var view := root.get_viewport_rid()
	print(label," ",im.get_size()," ",error," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" cpu_ms=",RenderingServer.viewport_get_measured_render_time_cpu(view),
		" gpu_ms=",RenderingServer.viewport_get_measured_render_time_gpu(view),
		" VRAM_MiB=",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0)

func _run() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.rng.seed = 41037
	app.ui.demo = true
	app.ui.visible = "--clean" not in args
	print("Ready ms ",Time.get_ticks_msec())
	if "--skip-menu" not in args:
		await shot("title",36)
		if "--menu" in args:
			for i in 2:
				app.act("start_gun",i+1)
				await shot("weapon%d"%i,50)
			quit(rc)
			return
	app.act("start")
	await shot("landing",24)
	var field := app.field
	var w := app.w
	for i in 268:
		app.advance(1.0/60,Vector3(-0.30,0,0.82) if i<119 else Vector3(0.19,0,-0.13))
		if i%2==1:
			field.update(1.0/30)
	await shot("combat",10)
	field.view = field.FAR_VIEW
	field.camera.size = field.view
	field.focus = Vector3(0,0,-2.15)
	await shot("full",10)
	if "--details" in args:
		field.view = field.CLOSE_VIEW
		field.camera.size = field.view
		for p in [Vector3(0,0,0),Vector3(-18,0,-19),Vector3(29,0,17)]:
			w.player = p
			w.velocity = Vector3.ZERO
			for i in 12:
				app.advance(1.0/60,Vector3.ZERO)
			field.focus = p
			await shot("detail%d"%int(p.x),35)
	quit(rc)
