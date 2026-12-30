extends SceneTree
## Run with the Godot desktop renderer: --path game --script <absolute path to this script>
## Each icon is a fresh, transparent 3D render of the same rig used in battle.
## Optional trailing arguments -- --verify compare the PNGs without writing.

const Panda := preload("res://art/panda.gd")
const Weapon := preload("res://art/weapon.gd")
const HEAD_SIZE := Vector2i(512, 512)
const GUN_SIZE := Vector2i(768, 512)

var studio := SubViewport.new()
var lens := Camera3D.new()


func _initialize() -> void:
	if DisplayServer.get_name() == "headless" or not RenderingServer.get_rendering_device():
		push_error("Portrait rendering needs a real GPU and display.")
		quit(1)
		return
	call_deferred("_shoot")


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
	env.ambient_light_energy = 0.39
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.1
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.37
	env.glow_hdr_threshold = 1.31
	env.ssao_enabled = true
	env.ssao_radius = 0.26
	env.ssao_intensity = 2.75
	env.ssao_light_affect = 0.56
	lens.environment = env
	_sun(Vector3(4, 7, 5), Color("ffe4bf"), 1.75, true)
	_sun(Vector3(-7, 2, 3), Color("ffcad5"), 0.69)
	_sun(Vector3(-3, 5, -6), Color("9cceff"), 1.14)
	_sun(Vector3(4, 1, -5), Color("ffb477"), 1.16)
	var args := OS.get_cmdline_user_args()
	var first := int(args[args.find("--from")+1]) if args.has("--from") else -1
	var last := int(args[args.find("--to")+1]) if args.has("--to") else Weapon.Build.WEAPONS.size()-1
	if first<0 and not await _hero():
		return
	studio.size = GUN_SIZE
	for i in Weapon.Build.WEAPONS:
		if i<first or i>last:
			continue
		if not await _weapon(i):
			return
	quit()

func _hero() -> bool:
	var panda := Panda.new()
	studio.add_child(panda)
	panda.pose(0, 0)
	panda.rotation.y = -0.348
	lens.size = 2.292
	lens.look_at_from_position(Vector3(0.103, 3.064, 10), Vector3(0.103, 2.511, 0))
	if not await _save("panda"):
		return false
	panda.queue_free()
	return true

func _weapon(i: int) -> bool:
	var gun := Weapon.new(i)
	studio.add_child(gun)
	# The three orbits have different periods. Avoid photographing
	# the brass equator almost edge-on.
	gun.pose(2.43 if i==Weapon.Gun.GRAVITY else 0.575, 0.0, 0.735)
	gun.rotation.y = 1.045 if i != 0 else 0.966
	var rise := 1.92
	if i == Weapon.Gun.FAN:
		gun.rotation.y = 0.74
		rise = 4.65
	elif i == Weapon.Gun.BLADE:
		gun.rotation.y = 1.19
		rise = 6.4
	elif i == Weapon.Gun.GRAVITY:
		gun.rotation.y = 0.91
	elif i in [Weapon.Gun.BOW,Weapon.Gun.HOOK,Weapon.Gun.SHEAR]:
		gun.rotation.y = 0.806 if i!=Weapon.Gun.HOOK else 1.015
		rise = 6.94
	elif i in [Weapon.Gun.LOOM,Weapon.Gun.KITE,Weapon.Gun.LAMP,Weapon.Gun.DAWN]:
		gun.rotation.y = 0.72
		rise = 6.23 if i!=Weapon.Gun.KITE else 7.9
	elif i in [Weapon.Gun.AEGIS,Weapon.Gun.PRISM,Weapon.Gun.CLOCK,Weapon.Gun.GATE,Weapon.Gun.MINE]:
		gun.rotation.y = 0.614
		rise = 2.61
	elif i in [Weapon.Gun.GONG,Weapon.Gun.DRAGON]:
		gun.rotation.y = 0.924
		rise = 3.15 if i==Weapon.Gun.GONG else 2.13
	elif i>=Weapon.Gun.TWIN:
		gun.rotation.y = 0.918
		rise = 4.42
	lens.look_at_from_position(Vector3(0, rise, 10), Vector3.ZERO)
	_fit(gun)
	if not await _save(Weapon.Build.icon_path(i).get_file().get_basename()):
		return false
	gun.queue_free()
	return true

func _sun(at: Vector3, tint: Color, energy: float, shadows := false) -> void:
	var sun := DirectionalLight3D.new()
	studio.add_child(sun)
	sun.look_at_from_position(at, Vector3.ZERO)
	sun.light_color = tint
	sun.light_energy = energy
	sun.shadow_enabled = shadows
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 15
	sun.shadow_normal_bias = 0.28
	sun.shadow_bias = 0.008
	sun.shadow_blur = 1.3


func _fit(gun: Node3D) -> void:
	# Frame the projected vertices, including rotating muzzles and hanging silk.
	var bounds := Rect2()
	for mesh_node: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
		if not mesh_node.is_visible_in_tree():
			continue
		var to_camera := lens.global_transform.affine_inverse() * mesh_node.global_transform
		var vertices: PackedVector3Array = mesh_node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for point in vertices:
			var p := to_camera * point
			bounds = bounds.expand(Vector2(p.x, p.y))
	lens.size = maxf(bounds.size.y / 0.936, bounds.size.x / GUN_SIZE.aspect() / 0.91)
	var middle := bounds.get_center()
	lens.translate_object_local(Vector3(middle.x, middle.y, 0))


func _save(label: String) -> bool:
	for i in 8:
		await RenderingServer.frame_post_draw
	var pixels := studio.get_texture().get_image()
	var used := pixels.get_used_rect()
	var path := "res://ui/%s.png" % label
	var safe_area := Rect2i(Vector2i.ZERO, studio.size).grow(-4)
	var clipped := used.position.y < 4 or (label != "panda" and not safe_area.encloses(used))
	var coverage := maxf(float(used.size.x)/studio.size.x,float(used.size.y)/studio.size.y)
	if pixels.get_size() != studio.size or coverage < 0.8 or clipped:
		push_error("Invalid render for %s, used %s" % [path, used])
		quit(1)
		return false
	if "--verify" in OS.get_cmdline_user_args():
		var saved := Image.new()
		var status := saved.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
		if status != OK or saved.get_size() != studio.size or saved.get_data() != pixels.get_data():
			push_error("Render differs from " + path)
			quit(1)
			return false
		print("Verified ", path, " ", studio.size, " bounds ", used)
		return true
	if pixels.save_png(path) != OK:
		push_error("Could not save " + path)
		quit(1)
		return false
	print("Rendered ", path, " ", studio.size, " bounds ", used)
	return true
