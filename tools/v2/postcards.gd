extends "review.gd"
## Photograph the actual dioramas, no HUD or image retouching. Re-author only
## the requested cards, e.g. -Options @('3','--save').
const POSES := [
	[Vector3(25.13,2.13,-11.46),Vector3(25.71,1.6,-20.94),52.0,2.81],
	[Vector3(8.36,2.19,-10.12),Vector3(10.13,2.0,-22.62),56.0,1.37],
	[Vector3(17.32,5.69,-13.6),Vector3(13.42,1.41,-23.49),61.0,2.24],
	[Vector3(23.21,2.98,-8.61),Vector3(24.79,1.65,-25.1),57.0,1.26],
	[Vector3(33.06,1.81,-13.41),Vector3(24.89,1.04,-24.2),49.0,3.18],
	[Vector3(25.24,1.72,-13.84),Vector3(25.33,1.71,-24.0),36.0,2.31]
]
func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.ui.demo = true
	app.ui.visible = false
	app.set_physics_process(false)
	app.set_process(false)
	var field := app.field
	var m := field.market
	var cam := field.camera
	m.set_process(false)
	field.root.visible = false
	field.actor.visible = false
	var sites: Array[int] = []
	for arg in args:
		if arg.is_valid_int():
			sites.append(int(arg))
	if sites.is_empty():
		sites.assign(range(POSES.size()))
	if "--save" in args:
		DirAccess.make_dir_recursive_absolute("res://ui/maps")
	for site in sites:
		var pose: Array = POSES[site]
		app.act("station",site)
		m.clock = pose[3]
		m._process(0.0)
		m.festival.front.visible = site==0
		m.festival.petals_near.visible = site==0
		m.atmosphere.fog_depth_begin = 13.0
		m.atmosphere.fog_depth_end = 47.0
		m.atmosphere.fog_density = 0.426
		cam.fov = pose[2]
		cam.look_at_from_position(pose[0],pose[1])
		m.festival.reverse.fov = cam.fov
		m.festival.reverse.look_at_from_position(pose[0]*m.festival.REFLECT,pose[1]*m.festival.REFLECT)
		await _frame(10)
		if DisplayServer.get_name()=="headless":
			continue
		var im := root.get_texture().get_image()
		if im.get_size()!=Vector2i(1920,1080):
			push_error("expected 1080p")
			quit(1)
			return
		var card := im.get_region(Rect2i(720,0,480,1080))
		var key := str(World.Stations.KEYS[site])
		var path := "res://ui/maps/" if "--save" in args else destination
		var err := card.save_webp(path.path_join(key+".webp"),true,0.946)
		if err!=OK: rc = 1
		print(key," ",err)
	quit(rc)
