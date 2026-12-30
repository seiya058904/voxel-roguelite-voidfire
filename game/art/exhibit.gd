extends SubViewport
## A single, isolated booth. It owns no combat objects, timers or random stream.
const Gun := preload("weapon.gd")
const Part := preload("modules.gd")
const Foe := preload("foe.gd")
const Panda := preload("panda.gd")
enum Subject { WEAPON, MODULE, ENEMY, RESULT }
const K := Foe.Fight.Kind
# Animated envelopes: frame height and focus height in metres. Include every
# moving tip, with fixed framing to avoid a distracting zoom on every attack.
const FRAMES := {
	K.BARGE:Vector2(5.75,1.92), K.BULL:Vector2(4.73,1.41),
	K.WEAVER:Vector2(5.51,1.92), K.STAG:Vector2(6.19,2.49),
	K.ENGINE:Vector2(5.46,1.77), K.ORRERY:Vector2(5.65,2.0),
	K.MASK:Vector2(6.25,2.79)
}
const PANELS := {
	K.FOUNDRY:[Vector2(7.96,2.96),Vector2(8.23,3.1),Vector2(10.77,4.40)],
	K.PEACOCK:[Vector2(7.16,3.1),Vector2(7.38,3.13),Vector2(11.93,3.93)],
	K.ORCA:[Vector2(8.31,3.03),Vector2(8.84,2.84),Vector2(11.1,3.91)],
	K.CONDUCTOR:[Vector2(7.52,2.86),Vector2(7.48,2.85),Vector2(9.94,4.08)],
	K.HOUND:[Vector2(8.61,2.93),Vector2(8.78,3.01),Vector2(8.97,3.09)]
}
var lens := Camera3D.new()
var model: Node3D
var t := 0.0
var identity := Vector3i(-1,-1,-1)
var turn := 0.0
var pitch := 0.0
var inertial := 0.0
var touch := false
var resting := false
var yaw := 0.0
var elevation := 0.0
var anchor := Vector3.ZERO
var span := Vector3.ZERO
var home_size := 0.0
var rest_anchor := Vector3.ZERO

func _init() -> void:
	size = Vector2i(768,512)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = UPDATE_DISABLED
	add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.far = 44
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.TRANSPARENT
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ccdfff")
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.1
	env.ssao_enabled = true
	env.ssao_radius = 0.24
	env.ssao_intensity = 2.8
	env.ssao_light_affect = 0.51
	lens.environment = env

func _ready() -> void:
	_light(Vector3(4,7,5),Color("ffe7c1"),1.85,true)
	_light(Vector3(-7,2,3),Color("ffceda"),0.67)
	_light(Vector3(-3,5,-6),Color("a3e8ff"),1.38)
	_light(Vector3(4,1,-5),Color("ffae67"),1.21)

func _light(at: Vector3,tint: Color,power: float,shadow := false) -> void:
	var light := DirectionalLight3D.new()
	add_child(light)
	light.look_at_from_position(at,Vector3.ZERO)
	light.light_color = tint
	light.light_energy = power
	light.shadow_enabled = shadow
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 25
	light.shadow_normal_bias = 0.23
	light.shadow_bias = 0.006

func retire() -> void:
	if not model:
		return
	model.queue_free()
	model = null
	identity = Vector3i(-1,-1,-1)
	touch = false
	render_target_update_mode = UPDATE_DISABLED

func select(subject: int, id: int, grade: int) -> void:
	if identity == Vector3i(subject,id,grade):
		return
	var same := identity.x == subject and identity.y == id
	retire()
	identity = Vector3i(subject,id,grade)
	t = 0.0
	if not same:
		reset_angle()
	match subject:
		Subject.WEAPON:
			var gun := Gun.new(id)
			gun.set_rank(grade)
			model = gun
			yaw = -0.994
			elevation = 0.49 if id in [3,9,Gun.Gun.BOW,Gun.Gun.HOOK,Gun.Gun.SHEAR] else 0.31
			if id in [Gun.Gun.AEGIS,Gun.Gun.PRISM,Gun.Gun.GATE,Gun.Gun.CLOCK,Gun.Gun.MINE]:
				yaw = -0.536
				elevation = 0.198
			if id in [Gun.Gun.KITE,Gun.Gun.LOOM,Gun.Gun.DAWN,Gun.Gun.LAMP]:
				yaw = -0.657
				elevation = 0.633
			if id in [Gun.Gun.BOW,Gun.Gun.SHEAR]:
				yaw = -0.736
		Subject.MODULE:
			model = Part.new(id)
			yaw = -0.41
			elevation = 0.27
		Subject.ENEMY:
			model = Foe.new(id)
			yaw = -0.374
			elevation = 0.216
			if id>=Foe.Fight.Kind.BARGE:
				yaw = -0.482
				elevation = 0.318
				if id==Foe.Fight.Kind.WEAVER: elevation = 0.421
				if id in [K.STAG,K.MASK,K.FOUNDRY]: yaw = -0.252
				if id==K.PEACOCK: yaw = -0.196
				if id==K.CONDUCTOR: yaw = -0.232
				if id==K.ORCA: yaw = -0.342
				if id==K.HOUND: yaw = -0.419
		Subject.RESULT:
			model = Panda.new()
			model.trim.slots = grade
			yaw = 0.072 if id==1 else -0.359
			elevation = 0.08
	add_child(model)
	_fit()
	render_target_update_mode = UPDATE_ALWAYS

func _fit() -> void:
	# The frame must survive rotation and anticipation. Use the whole assembly,
	# including silk, muzzles and the broadest pair of wings.
	var bounds := AABB()
	var first := true
	var parts := model.find_children("*","MeshInstance3D",true,false)
	var steep := model is Gun and elevation>0.55
	var projected := AABB()
	var view := Basis(Vector3.RIGHT,elevation)*Basis(Vector3.UP,yaw)
	var swings: Array[Basis] = []
	if steep:
		for bias: float in [-0.17,0.0,0.17]:
			swings.append(view*Basis(Vector3.UP,bias))
	for sample in (7 if model is Gun else 1):
		if model is Gun:
			model.pose(sample*0.31,1.0 if sample==1 else 0.0,1.0 if sample in [2,4,6] else 0.0)
		for part: MeshInstance3D in parts:
			if not part.is_visible_in_tree() or not part.mesh:
				continue
			var box := part.global_transform * part.get_aabb()
			bounds = box if first else bounds.merge(box)
			if steep:
				for angle in swings:
					var plane := (Transform3D(angle,Vector3.ZERO)*part.global_transform)*part.get_aabb()
					projected = plane if first else projected.merge(plane)
					first = false
			first = false
	anchor = bounds.get_center()
	span = bounds.size
	home_size = maxf(span.y*1.40,maxf(span.z,span.x)*0.90)
	if model is Gun:
		home_size = maxf(home_size,span.y*1.12+0.71*sin(elevation)+0.15)
		if identity.z==2:
			anchor.y += 0.084
			home_size *= 1.088
		if steep:
			# Project the individual moving pieces at both ends of the idle
			# arc. A low, wide wing extends upward as the camera pitches down.
			anchor = view.inverse()*projected.get_center()
			home_size = maxf(projected.size.y,projected.size.x/size.aspect())*1.076
	if model is Foe:
		anchor.y += 0.10
		home_size = maxf(home_size,span.y+0.68)
		if model._solar:
			anchor = Vector3(0,3.46,0)
			home_size = 8.08
		if PANELS.has(identity.y):
			var view_frame: Vector2 = PANELS[identity.y][identity.z]
			anchor.y = view_frame.y
			home_size = view_frame.x
		elif FRAMES.has(identity.y):
			var frame: Vector2 = FRAMES[identity.y]
			anchor.y = frame.y
			home_size = frame.x
	if identity.x == Subject.RESULT:
		home_size = 4.74
		anchor = Vector3(0.055,2.111 if identity.y == 1 else 1.546,0)
	rest_anchor = bounds.get_center() if model is Gun else anchor
	lens.size = home_size

func reset_angle() -> void:
	pitch = 0
	turn = 0
	inertial = 0
	resting = false
	touch = false

func swivel(delta: Vector2) -> void:
	turn += delta.x*0.008
	inertial = clampf(delta.x*0.34,-2.8,2.8)
	pitch = clampf(pitch+delta.y*0.004,-0.68,0.68)
	resting = true

func animate(dt: float, moving: bool) -> void:
	if not model:
		return
	t += dt
	var play := t if moving else 1.04
	var idle := 0.0 if resting or touch or not moving else 0.17*sin(t*0.98)
	if not touch and moving:
		turn += inertial*dt
		inertial *= exp(-dt*8.0)
	model.rotation.y = yaw + turn + idle
	var theta := elevation+pitch
	var center := model.basis*(anchor if not resting else rest_anchor)
	if resting:
		var c := absf(cos(model.rotation.y))
		var s := absf(sin(model.rotation.y))
		var vertical := span.y*cos(theta)+(span.x*s+span.z*c)*absf(sin(theta))
		lens.size = maxf(home_size,maxf(vertical,(span.x*c+span.z*s)/size.aspect())*1.11)
		if model is Foe and (FRAMES.has(identity.y) or PANELS.has(identity.y)):
			lens.size = maxf(lens.size,home_size+0.52+absf(sin(theta))*0.37)
			if identity.y==K.ORCA:
				# The tail bends through a larger arc when viewed from below.
				lens.size = maxf(lens.size,home_size+0.938+0.661*absf(sin(theta)))
				center += model.basis.z*(-1.089*smoothstep(0.52,1.04,theta))
	else:
		lens.size = home_size
	lens.look_at_from_position(center+Vector3(0,sin(theta),cos(theta))*15,center)
	if model is Gun:
		var phase := fmod(play,2.26)
		var kick := 1.0-smoothstep(0.0,0.39,phase) if moving else 0.0
		model.pose(play,kick,smoothstep(1.30,2.26,phase))
	elif model is Foe:
		var cycle := fmod(play,3.61)
		var wind := smoothstep(1.54,2.4,cycle) if cycle<2.4 else 0.0
		var other: bool = identity.y<Foe.Fight.Kind.BARGE or int(play/3.61)%2==0
		var action := 0.0
		if identity.y==Foe.Fight.Kind.FERRET:
			action = smoothstep(0.54,1.33,cycle)*(1.0-smoothstep(2.9,3.61,cycle))
		elif identity.y in [Foe.Fight.Kind.ENGINE,Foe.Fight.Kind.BULL] and not other:
			action = smoothstep(2.4,2.61,cycle)*(1.0-smoothstep(3.04,3.45,cycle))
		var gesture := (4 if identity.z==2 else 1+identity.z) if other else (3 if identity.z>0 else 2)
		model.pose(play+1.54,wind,0.0,other,identity.z,0,0,action,gesture)
		if identity.y==Foe.Fight.Kind.ENGINE:
			model.body.set_instance_shader_parameter(&"drive",play*3.168+TAU*smoothstep(2.4,3.257,cycle))
	elif model is Panda:
		var lift: float = model.finish_pose(play,identity.y == 1)
		model.position.y += lift
		for foot in model.pads:
			foot.position.y += lift*(1.0/0.682-1.0)
	else:
		model.position.y = 0.036*sin(play*2.3)
