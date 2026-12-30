extends SceneTree
## Studio view. The cameras and captions are diagnostic, every rig comes from the game.
const Weapon := preload("res://art/weapon.gd")
const Build := Weapon.Build
var halo := Color("81ffe3")
var rigs: Array[Weapon] = []
var font := SystemFont.new()
var overlay := CanvasLayer.new()

func _initialize() -> void:
	_run.call_deferred()

func _caption(c: Color, fs: int, x: float, y: float, width: float, s: String) -> Label:
	var label := Label.new()
	label.position=Vector2(x,y)
	label.size.x = width
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = s
	label.add_theme_color_override("font_color",c)
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",fs)
	overlay.add_child(label)
	return label

func _sun(origin: Vector3,color: Color,energy: float) -> void:
	var light := DirectionalLight3D.new()
	root.add_child(light)
	light.light_color = color
	light.light_energy = energy
	light.look_at_from_position(origin,Vector3.ZERO)

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	var lens := Camera3D.new()
	root.add_child(lens)
	lens.position = Vector3(0,0,18)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 6.6
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("081826")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cad3ff")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.1
	env.glow_enabled = true
	env.glow_intensity = 0.48
	env.glow_hdr_threshold = 1.31
	env.ssao_enabled = true
	env.ssao_radius=0.26
	env.ssao_intensity=2.75
	lens.environment = env
	_sun(Vector3(4,7,5),Color("ffe4bf"),1.75)
	_sun(Vector3(-7,2,3),Color("ffcad5"),0.69)
	_sun(Vector3(-3,5,-6),Color("9cceff"),1.14)
	_sun(Vector3(4,1,-5),Color("ffb477"),1.16)
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"])
	font.font_weight = 700
	root.add_child(overlay)
	var title := _caption(Color("ffcf76"),48,0,39,1920,"")
	for kind in Build.WEAPONS:
		var gun := Weapon.new(kind)
		rigs.append(gun)
		root.add_child(gun)
		var col: int = kind%5
		var row: int = kind/5
		gun.position = Vector3((col-2)*2.28,1.38-row*2.81,0)
		var rise := 0.30
		if kind in [Weapon.Gun.FAN,Weapon.Gun.BLADE]: rise = 0.54
		gun.basis = Basis(Vector3.RIGHT,rise)*Basis(Vector3.UP,0.79 if kind==Weapon.Gun.FAN else 1.04)
		gun.pose(0.67,0.0,0.77)
		_caption(Build.TONES[kind],32,780+(col-2)*2.28*1080/6.6,482+row*460,360,Build.WEAPONS[kind][0])
	var folder := ProjectSettings.globalize_path("res://../output/armory/")
	DirAccess.make_dir_recursive_absolute(folder)
	for rank in 3:
		for gun in rigs:
			gun.set_rank(rank)
		title.text = "月面夜市    /    %s 阶浮枪"%Build.STARS[rank]
		for frame in 6:
			await RenderingServer.frame_post_draw
		var path := folder.path_join("rack-%d.png"%(rank+1))
		if root.get_texture().get_image().save_png(path)!=OK:
			quit(1)
			return
		print("STUDIO ",path," models=",rigs.size())
	quit()
