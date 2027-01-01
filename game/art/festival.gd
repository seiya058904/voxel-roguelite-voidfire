extends RefCounted
## Lantern light, wind and the low-angle display camera for the market.
const K := preload("kit.gd")
const NO_SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const REFLECT := Vector3(1,-1,1)
const AIM := Vector3(24.52,1.53,-16.5)
var front: Node3D
var petals := ShaderMaterial.new()
var petals_close := ShaderMaterial.new()
var veil := ShaderMaterial.new()
var mirror := SubViewport.new()
var reverse := Camera3D.new()
var world: Environment
var deck: ShaderMaterial
var enabled := false
var wind: Node3D
var petals_near: Node3D
var backdrop: Node3D
var bodies: Array[Node3D] = []

func build(parent: Node3D,half: Vector2,env: Environment,tiles: ShaderMaterial) -> void:
	world = env
	deck = tiles
	front = K.pivot(parent,"Moonrise")
	front.visible = false
	# One secondary camera, no HUD and no below-water geometry. The battle
	# never renders the reflection pass.
	mirror.size = Vector2i(960,540)
	mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mirror.handle_input_locally = false
	mirror.gui_disable_input = true
	parent.add_child(mirror)
	mirror.add_child(reverse)
	reverse.cull_mask = 1
	reverse.environment = Environment.new()
	reverse.environment.background_mode = Environment.BG_COLOR
	reverse.environment.background_color = Color("121c35")
	reverse.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	reverse.environment.ambient_light_color = Color("a7bfff")
	reverse.environment.ambient_light_energy = 0.43
	reverse.current = true
	deck.set_shader_parameter(&"mirror",mirror.get_texture())
	# Broad reflections on the gunmetal, gold edging and lacquered ears.
	var anchor := AIM+Vector3(1.32,-0.12,0.0)
	_softbox(anchor+Vector3(-1.74,1.5,2.727),anchor,Vector2(2.75,1.84),Color("ffe7d9"),2.46)
	_softbox(anchor+Vector3(-2.1,1.56,-1.28),anchor,Vector2(1.34,2.7),Color("49eaff"),7.2)
	_softbox(anchor+Vector3(2.26,1.04,0.17),anchor,Vector2(1.48,1.88),Color("ffa04a"),3.2)
	var shafts := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(12.41,6.51)
	shafts.mesh = q
	shafts.position = Vector3(24.85,2.1,-19.54)
	veil.shader = preload("veil.gdshader")
	veil.render_priority = -15
	shafts.material_override = veil
	shafts.cast_shadow = NO_SHADOW
	shafts.layers = 2
	front.add_child(shafts)
	_backdrop()
	wind = K.pivot(parent,"SpringWind")
	_scatter(wind,petals,Vector3(-2.0,0,0),half,154,false)
	petals_near = K.pivot(front,"FallingPetals")
	_scatter(petals_near,petals_close,Vector3(24.1,0,-17.16),Vector2(4.36,2.55),31,true)
	# Move the whole rig only after placing the softboxes in global space.
	front.position.z = 21.0-half.y

func _softbox(at: Vector3, target: Vector3, size: Vector2, hue: Color, power: float) -> void:
	if OS.has_feature("web"):
		# Three broad, tinted pools in the same positions. Avoid compiling
		# the rectangular emitter integral on every lit WebGL material.
		var pool := SpotLight3D.new()
		pool.spot_range = 5.4
		pool.spot_angle = 45.0 + size.length()*4.0
		pool.spot_angle_attenuation = 0.45
		pool.light_color = hue
		pool.light_energy = power*0.72
		front.add_child(pool)
		pool.look_at_from_position(at,target)
		return
	var fill := AreaLight3D.new()
	fill.area_size = size
	fill.area_range = 5.4
	fill.light_color = hue
	fill.light_energy = power
	front.add_child(fill)
	fill.look_at_from_position(at,target)

func _scatter(parent: Node3D,shader: ShaderMaterial,at: Vector3,half: Vector2,count: int,near: bool) -> void:
	var rand := RandomNumberGenerator.new()
	rand.seed = 5208 if near else 7418
	var shape := K.new()
	shape.profile(Vector3.ZERO,PackedVector2Array([Vector2(-0.071,-0.026),Vector2(0.021,-0.059),
		Vector2(0.074,-0.015),Vector2(0.072,0.032),Vector2(-0.041,0.044)]),0.018,K.WHITE,
		Vector3(-PI/2,0,0),0.005)
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = shape.surface.commit()
	m.instance_count = count
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = m
	batch.cast_shadow = NO_SHADOW
	batch.extra_cull_margin = 12.0
	shader.shader = preload("petal.gdshader")
	shader.set_shader_parameter(&"close",near)
	batch.material_override = shader
	batch.layers = 2
	parent.add_child(batch)
	for i in count:
		var start := at + Vector3(rand.randf_range(-half.x,half.x),0,rand.randf_range(-half.y,half.y))
		# Reserve the near layer for the edges of the title diorama.
		# Central petals still flutter between the pilot and the arch.
		if near and absf(start.x-26.31)<2.97:
			start.z = minf(start.z,-18.38-0.27*sin(float(i)))
		var size := rand.randf_range(0.42,0.98) if near else rand.randf_range(0.82,1.64)
		var axis := Basis(Vector3.UP,rand.randf()*TAU).scaled(Vector3.ONE*size)
		m.set_instance_transform(i,Transform3D(axis,start))
		m.set_instance_custom_data(i,Color(rand.randf(),rand.randf_range(3.3,6.38)/size,0,rand.randf()))

func _backdrop() -> void:
	backdrop = K.pivot(front,"DistantTerraces")
	var night := K.new()
	var under := K.new()
	var windows := K.new()
	for i in 12:
		var h := 0.61+0.65*sin(i*7.04)+0.63*cos(i*2.91)
		var at := Vector3(12.77+i*2.26,h-0.57,-31.2-(i%3)*3.43)
		var stories := 2+i%3
		var length := 0.77+0.06*(i%4)
		under.block(at+Vector3.DOWN*3.11,Vector3(1.83,6.25,1.9),Color("162944"),0.24)
		for j in 3:
			under.block(at+Vector3((j-1)*0.61,-3.21-0.39*sin(i+j),0.86),
				Vector3(0.69,6.3,0.89),Color("203e54"),0.138)
		for j in stories:
			var floor_at := at+Vector3.UP*(0.85*j)
			var width := length-0.093*j
			night.block(floor_at,Vector3(1.43*width,0.83,1.1),Color("382637"),0.031)
			night.block(floor_at+Vector3.UP*0.385,Vector3(2.22*width,0.14,1.53),Color("074157"))
			for k in 5:
				var x := (k-2)*0.274*width
				windows.block(floor_at+Vector3(x,0.063,0.553),
					Vector3(width*0.186,0.31,0.035),Color("ffac36") if (k+i)%3 else Color("eb6037"))
			for s in [-1,1]:
				night.block(floor_at+Vector3(s*0.95*width,0.46,0.0),
					Vector3(0.606*width,0.143,1.54),Color("175469"),0.032,Vector3(0,0,s*0.3))
				windows.block(floor_at+Vector3(s*0.99*width,0.26,0.638),Vector3(0.08,0.23,0.09),Color("ea4826"))
		night.block(at+Vector3.UP*(stories*0.85-0.279),Vector3(0.169,0.711,0.181),Color("a37939"))
	var lit := ShaderMaterial.new()
	lit.shader = preload("lacquer.gdshader")
	lit.set_shader_parameter(&"intensity",2.01)
	for piece in [night.finish(backdrop,"DistantRoofs"),under.finish(backdrop,"SteppedRock"),
			windows.finish(backdrop,"Lanterns",Vector3.ZERO,lit)]:
		piece.cast_shadow = NO_SHADOW
	var sky := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(61,36)
	sky.mesh = plane
	sky.position = Vector3(25.5,2.14,-54)
	var sky_paint := ShaderMaterial.new()
	sky_paint.shader = preload("sky.gdshader")
	sky_paint.set_shader_parameter(&"center",Vector2(4.4,2.93))
	sky.material_override = sky_paint
	sky.cast_shadow = NO_SHADOW
	backdrop.add_child(sky)
	var moon := MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 3.56
	orb.height = 7.12
	moon.mesh = orb
	moon.position = Vector3(26.44,3.74,-42)
	moon.rotation = Vector3(-0.13,-0.06,-0.36)
	var dye := ShaderMaterial.new()
	dye.shader = preload("planet.gdshader")
	moon.material_override = dye
	moon.cast_shadow = NO_SHADOW
	backdrop.add_child(moon)
	bodies.assign([sky,moon])

func display(show: bool) -> void:
	if enabled==show:
		return
	enabled = show
	front.visible = show
	wind.visible = not show
	deck.set_shader_parameter(&"portrait",show)
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if show else SubViewport.UPDATE_DISABLED
	world.fog_enabled = show
	world.fog_mode = Environment.FOG_MODE_DEPTH
	world.fog_depth_begin = 9.5
	world.fog_depth_end = 33.5
	world.fog_depth_curve = 0.87
	world.fog_density = 0.518
	world.fog_light_color = Color("1b5085")
	world.fog_light_energy = 0.67
	world.ambient_light_energy = 0.37 if show else 0.46

func look(camera: Camera3D,t: float) -> void:
	var aim := front.position + AIM + Vector3(0.037*sin(0.48*t),0.014*sin(0.78*t),0.0)
	var from := aim+Vector3(0.167*sin(t*0.38),0.534+0.068*sin(0.46*t),8.21+0.061*sin(0.68*t))
	camera.fov = 28.3
	camera.look_at_from_position(from,aim)
	reverse.fov = camera.fov
	reverse.look_at_from_position(from*REFLECT,aim*REFLECT)

func move(t: float) -> void:
	if enabled:
		veil.set_shader_parameter(&"clock",t)
		for body in bodies:
			body.material_override.set_shader_parameter(&"clock",t)
		petals_close.set_shader_parameter(&"clock",t)
	else:
		petals.set_shader_parameter(&"clock",t)
