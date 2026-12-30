extends "portraits.gd"
## Desktop Godot: --path game --script <absolute path to this script> [-- --verify]
## Build.MODS order. The same studio light rig is shared by all views.

const Module := preload("res://art/modules.gd")
const Build := preload("res://battle/build.gd")
const SIZE := Vector2i(256, 256)
const VIEWS := [
	Vector3(0, 36, -90), Vector3(0, -14, 1), Vector3(0, -22, -5), Vector3(0, 15, -3),
	Vector3(0, -45, 0), Vector3(0, 0, -45), Vector3(17, -18, -9), Vector3(0, -24, 6),
	Vector3(0, -22,-27), Vector3(8, -13, 4), Vector3(0, -24, 0), Vector3(0, -30,-14),
	Vector3(-4,-17,-5), Vector3(0,-18,7), Vector3(0,-18,-8), Vector3(6,-21,-23), Vector3(0,-15,5),
	Vector3(0,-15,5), Vector3(0,-18,7), Vector3(0,-22,0), Vector3(0,-18,-13), Vector3(0,-16,-15),
	Vector3(-3,-34,-8), Vector3(16,-22,10), Vector3(-18,-55,3), Vector3(0,-22,0), Vector3(16,-21,23),
	Vector3(23,-40,0), Vector3(0,-9,0), Vector3(0,-19,0),
	Vector3(0,-18,-3),Vector3(0,-18,7),Vector3(0,-12,3),Vector3(0,-16,1),Vector3(-4,-12,-14),
	Vector3(0,-22,5),Vector3(10,-21,-6),Vector3(0,-42,9),Vector3(-6,-16,6),Vector3(-7,-14,0),
	Vector3(-4,-18,8),Vector3(0,-38,-5),Vector3(0,-26,8),Vector3(0,-19,1),Vector3(16,26,3),
	Vector3(0,-29,3),Vector3(0,-12,-24),Vector3(-4,-21,-7),
]


func _shoot() -> void:
	assert(VIEWS.size() == Build.MODS.size())
	studio.size = SIZE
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
	env.ambient_light_color = Color("cddaff")
	env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.1
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.36
	env.glow_hdr_threshold = 1.42
	env.ssao_enabled = true
	env.ssao_radius = 0.235
	env.ssao_intensity = 2.9
	env.ssao_light_affect = 0.61
	lens.environment = env
	_sun(Vector3(4, 7, 5), Color("ffe6c7"), 1.94, true)
	_sun(Vector3(-7, 2, 3), Color("ffcee2"), 0.55)
	_sun(Vector3(-3, 5, -6), Color("84d7ff"), 1.55)
	_sun(Vector3(4, 1, -5), Color("ffad60"), 1.31)
	var args := OS.get_cmdline_user_args()
	var first := int(args[args.find("--from")+1]) if args.has("--from") else 0
	var last := int(args[args.find("--to")+1]) if args.has("--to") else VIEWS.size()-1
	for i in range(first,last+1):
		var model := Module.new(i)
		studio.add_child(model)
		model.rotation_degrees = VIEWS[i]
		lens.look_at_from_position(Vector3(0, 2.83, 10), Vector3.ZERO)
		_fit(model)
		if not await _save("mod%d" % i):
			return
		model.free()
	quit()


func _fit(model: Node3D) -> void:
	var bounds := Rect2()
	for part: MeshInstance3D in model.get_children():
		var to_view := lens.global_transform.affine_inverse() * part.global_transform
		for vertex in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var p: Vector3 = to_view * vertex
			bounds = bounds.expand(Vector2(p.x, p.y))
	lens.size = maxf(bounds.size.x, bounds.size.y) / 0.868
	var middle := bounds.get_center()
	lens.translate_object_local(Vector3(middle.x, middle.y, 0))
