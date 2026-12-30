extends "portraits.gd"
## Run in a desktop renderer with --path game --script <absolute path to this script>.
## -- --verify repeats the renders and compares them with the saved portraits.

const Foe := preload("res://art/foe.gd")
const EXTENT := [1.85,1.85,1.85,5.0,2.65,2.65,2.65,2.65,2.65,2.65,2.65,8.5,6.4,11.0,
	2.71,3.21,2.8,1.73,2.83,
	3.48,2.83,2.8,3.36,3.68,
	2.7,3.57,3.84,2.26,3.42,
	3.28,2.97,3.47,2.85,3.214,
	7.86,6.84,7.61,7.91,7.71,
	8.36,7.92,
	13.4,13.45,
	14.94,14.79,
	15.38
]
const YAW := [-0.707, -0.472, -0.41, -0.376,-0.7,-0.31,-0.86,-0.32,-0.502,-0.35,-0.23,-0.562,-0.47,-0.27,
	-0.388,-0.46,-0.396,-0.461,-0.58,
	-0.454,-0.885,-0.528,-0.275,-0.346,
	-0.838,-0.55,-0.49,-0.598,-0.418,
	-0.615,-0.802,-0.388,-0.371,-0.298,
	-0.561,-0.484,-0.442,-0.366,-0.561,
	-0.464,-0.255,
	-0.366,-0.216,
	-0.424,-0.332,
	-0.421
]
const ELEVATION := [0.396,0.284,0.353,0.192,0.32,0.29,0.52,0.32,0.39,0.57,0.22,0.361,0.26,0.287,
	0.39,0.29,0.15,0.326,0.31,
	0.25,0.29,0.255,0.22,0.208,
	0.298,0.25,0.417,0.235,0.324,
	0.25,0.26,0.27,0.24,0.188,
	0.314,0.31,0.482,0.298,0.348,
	0.314,0.24,
	0.391,0.338,
	0.36,0.326,
	0.334
]
const MOMENT := [0.738,0.206,0.47,0.26,0.44,0.54,0.42,0.74,0.21,0.23,0.31,0.78,0.85,1.68,
	0.313,0.41,0.55,0.49,0.57,
	0.451,0.693,0.632,0.39,0.476,
	0.54,0.53,0.55,0.637,0.614,
	0.335,0.41,0.532,0.571,0.31,
	0.627,0.572,0.63,0.365,0.6,
	0.528,0.643,
	1.962,2.161,
	2.21,2.047,
	2.381
]
const WIND := [0.0,0.18,0.23,0.34,0.0,0.47,0.38,0.38,0.25,0.29,0.34,0.33,0.57,0.34,
	0.45,0.18,0,0,0.26,
	0.22,0.37,0.46,0.524,0.331,
	0.51,0.46,0.17,0,0.37,
	0.51,0.27,0.23,0.29,0.163,
	0.353,0.431,0.272,0.328,0.223,
	0.332,0.331,
	0.538,0.388,
	0.421,0.429,
	0.391
]
const CENTER_Y := [0.49,0.64,1.20,2.11,0.68,0.89,0.95,0.82,0.66,0.61,0.78,1.57,1.96,2.83,
	0.65,1.15,0.84,0.392,0.61,
	0.783,0.629,0.672,0.803,1.129,
	0.72,0.824,1.03,0.61,0.935,
	0.899,0.769,1.104,0.966,0.819,
	1.654,1.452,1.377,1.651,1.471,
	1.784,1.7,
	2.92,3.13,
	3.13,2.99,
	2.73
]


func _shoot() -> void:
	studio.size = HEAD_SIZE
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.msaa_3d = Viewport.MSAA_8X
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	studio.add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.near = 2.0
	lens.far = 21.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.TRANSPARENT
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cad3ff")
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.1
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.38
	env.glow_hdr_threshold = 1.31
	env.ssao_enabled = true
	env.ssao_intensity = 2.75
	env.ssao_light_affect = 0.56
	lens.environment = env
	_sun(Vector3(-4, 7, 5), Color("ffe4bf"), 1.78, true)
	_sun(Vector3(7, 2, 3), Color("ffcad5"), 0.79)
	_sun(Vector3(3, 5, -6), Color("9cceff"), 1.33)
	_sun(Vector3(-4, 1, -5), Color("ffb477"), 1.16)
	var args := OS.get_cmdline_user_args()
	var first := int(args[args.find("--from")+1]) if args.has("--from") else 0
	var last := int(args[args.find("--to")+1]) if args.has("--to") else Foe.NAMES.size()-1
	for i in range(first,last+1):
		var foe := Foe.new(i)
		if i == 3:
			# Draw the mask and hinged jaw without the lion's feet or tail.
			var head := Foe.Parts.new()
			head._lion_mask()
			head._lion_jaw()
			head.surface.index()
			foe.body.mesh = head.surface.commit()
		studio.add_child(foe)
		foe.rotation.y = YAW[i]
		foe.pose(MOMENT[i],WIND[i],0,false,1 if i>=Foe.Fight.Kind.FOUNDRY and i!=Foe.Fight.Kind.CONDUCTOR else 0)
		env.ssao_radius = 0.29 if Foe.Fight.is_elite(i) else 0.115
		var target := Vector3(0, CENTER_Y[i], 0)
		lens.size = EXTENT[i]
		lens.look_at_from_position(target + Vector3(0, 10.0 * ELEVATION[i], 10), target)
		await _frame_silhouette()
		if not await _save("foe%d" % i):
			return
		foe.queue_free()
	quit()


func _frame_silhouette() -> void:
	# The shader articulates the rig on the GPU. Measure the posed alpha silhouette
	# and move the camera before rendering the final image at full resolution.
	for i in 6:
		await RenderingServer.frame_post_draw
	var rect := studio.get_texture().get_image().get_used_rect()
	var offset := Rect2(rect).get_center() - Vector2(studio.size) * 0.5
	var units := lens.size / studio.size.y
	lens.translate_object_local(Vector3(offset.x, -offset.y, 0) * units)
	lens.size = maxi(rect.size.x, rect.size.y) * units / 0.933
