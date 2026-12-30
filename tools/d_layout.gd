extends "input_test.gd"
## Rendered, packaged layout fixture. The root viewport stays at its shipped
## design resolution. OS pixel sizes vary. This does not emulate system DPI.
class Fixture extends "res://main.gd":
	func _save() -> void:
		pass

const SIZES := [Vector2i(1024,768),Vector2i(1280,720),Vector2i(1600,900),
	Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(2560,1080),Vector2i(3840,2160)]
var folder: String
var dimensions: Vector2i

func _inspect(label: String) -> void:
	await _frames(15)
	var transform := root.get_final_transform()
	var viewport := Rect2(Vector2.ZERO,Vector2(root.size)).grow(1)
	var safe: bool = app.ui.zones.size()>0
	for zone in app.ui.zones:
		var area: Rect2 = transform*zone.bounds
		safe = safe and viewport.encloses(area) and area.size.y>=20
	_check(safe,"%s zones=%d within window, min height 20 px" % [label,app.ui.zones.size()])
	if dimensions in [SIZES[0],SIZES[-2],SIZES[-1]]:
		await RenderingServer.frame_post_draw
		var path := folder.path_join("%dx%d-%s.png" % [dimensions.x,dimensions.y,label])
		_check(root.get_texture().get_image().save_png(path)==OK,"capture "+label)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--replay" not in args or DisplayServer.get_name()=="headless":
		quit(2)
		return
	folder = args[-1]
	DirAccess.make_dir_recursive_absolute(folder)
	app = Fixture.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.replay = null
	app.ui.demo = false
	app.rng.seed = 41037
	for requested in SIZES:
		root.size = requested
		await _frames(8)
		dimensions = root.size
		print("Requested ",requested," actual ",dimensions," logical ",root.get_visible_rect().size," transform ",root.get_final_transform()," DPI ",DisplayServer.screen_get_dpi())
		_check(dimensions==requested and root.get_visible_rect().size.is_equal_approx(Vector2(1920,1080)),"window and logical sizes")
		await _inspect("title")
		await _press("start_gun",1)
		_check(app.ui.starting==1,"select railgun")
		await _press("start")
		_check(not app.ui.menu and app.w.phase==World.Phase.FIGHT,"enter via start button")
		await _press("pause")
		_check(app.ui.pause,"pause from top-right corner")
		await _inspect("pause")
		await _press("pause")
		_check(not app.ui.pause,"resume")
		app.w.enemies.clear()
		app.w.time = World.DURATION[0]
		app.advance(1.0/60,Vector3.ZERO)
		app.w.gear.coins = 150
		await _inspect("shop")
		await _press("lock",3)
		_check(app.w.gear.locked[3],"lock rightmost item")
		await _press("buy",0)
		_check(app.w.gear.guns.size()==2,"buy on the left")
		await _press("undo")
		_check(app.w.gear.guns.size()==1 and app.w.gear.coins==150,"undo from tray")
		await _press("next")
		_check(app.w.wave==1 and app.w.phase==World.Phase.FIGHT,"advance from bottom right")
		app.act("home")
		app.act("start_gun",0)
	_finish()
