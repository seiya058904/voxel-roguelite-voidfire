extends Node3D
## Independent diorama outside the walkable rectangle. Environment animation is
## clocked by Market, so both views and the reflection stop on the same frame.
const Parts := preload("blocks.gd")
const Stations := preload("res://battle/stations.gd")
const TOP := Parts.TOP
const SIDE := Parts.SIDE
const HORIZONTAL := Basis(Vector3.RIGHT,-PI/2)
const IRON := Color("25344e")
const BLACK := Color("11182e")
const BLUE := Color("465877")
const COPPER := Color("bd6035")
const BRASS := Color("dc9956")
const HONEY := Color("ffb33c")
const WHITE := Color("f1edd9")
@export_storage var half := Vector2.ZERO
@export_storage var site := 0
@export_storage var ground := ShaderMaterial.new()
@export_storage var cover := ShaderMaterial.new()
@export_storage var weather := ShaderMaterial.new()
@export_storage var cosmos := ShaderMaterial.new()
@export_storage var canopy := ShaderMaterial.new()
@export var close_sky: MeshInstance3D
@export var wide_sky: MeshInstance3D
var rng := RandomNumberGenerator.new()
var assembly: Array[Callable] = []
var portrait := false
var step_time := 0.0
@export var lamps: Array[OmniLight3D] = []

func setup(index: int,extent: Vector2,mirror: Texture2D) -> void:
	site = index
	name = Stations.KEYS[site]
	half = extent
	rng.seed = 925073+site*39
	ground.shader = preload("terrain.gdshader")
	ground.set_shader_parameter(&"mirror",mirror)
	_plane(ground,"Inlay",0.0)
	if site!=Stations.Site.POLAR:
		cover.shader = preload("../glass.gdshader")
		cover.render_priority = -90
		_plane(cover,"Glazing",-0.002)
	wide_sky = _sky(false,cosmos)
	close_sky = _sky(true,canopy)
	var shade: Color = [IRON,BLACK,Color("16383c"),Color("334f74"),Color("141437"),Color("151434")][site]
	var ridge: Color = [BRASS,COPPER,Color("6a9675"),Color("a4c1de"),Color("415376"),Color("59477c")][site]
	_platform(shade,ridge,Stations.COLORS[site])
	_weather()
	_schedule()
	display(false)

func restore(mirror: Texture2D) -> void:
	ground.set_shader_parameter(&"mirror",mirror)
	for node: MultiMeshInstance3D in find_children("*","MultiMeshInstance3D",true,false):
		var batch := node.multimesh
		if batch.has_meta(&"instances"):
			batch.buffer = batch.get_meta(&"instances")
			batch.remove_meta(&"instances")

func _plane(material: ShaderMaterial,label: String,y: float) -> void:
	var flat := MeshInstance3D.new()
	flat.name = label
	var plane := PlaneMesh.new()
	plane.size = half*2.0
	flat.mesh = plane
	flat.layers = 2
	flat.cast_shadow = Parts.NO_SHADOW
	material.set_shader_parameter(&"district",site)
	material.set_shader_parameter(&"bounds",half)
	flat.material_override = material
	flat.position.y = y
	add_child(flat)

func _sky(near: bool,material: ShaderMaterial) -> MeshInstance3D:
	var sky := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(188,144)
	sky.mesh = q
	sky.cast_shadow = Parts.NO_SHADOW
	var view := Vector3(0,20,19).normalized()
	if near:
		sky.position = Vector3(24.5,1.1,-61)
	else:
		sky.position = -view*52
		sky.basis = Basis(Vector3.RIGHT,view.cross(Vector3.RIGHT),view)
	material.shader = preload("vault.gdshader")
	material.set_shader_parameter(&"district",site)
	material.set_shader_parameter(&"portrait",near)
	sky.material_override = material
	add_child(sky)
	return sky

func _platform(wall: Color,edge: Color,marker: Color) -> void:
	var hull := Parts.new()
	hull.box(Vector3(0,-2.64,0),Vector3(half.x*2.0+1,0.39,half.y*2.0+1),wall)
	for side in [-1,1]:
		hull.box(Vector3(0,-1.28,side*(half.y+0.19)),Vector3(half.x*2.0+0.94,2.51,0.71),wall)
		hull.box(Vector3(side*(half.x+0.19),-1.28,0),Vector3(0.71,2.51,half.y*2.0),wall)
		for i in int(half.y):
			var p := Vector3(side*(half.x+0.28),0,i*2.0-half.y+1)
			hull.box(p,Vector3(0.71,0.24,1.97),edge)
			hull.box(p+Vector3(0,0.139,0),Vector3(0.31,0.076,1.83),wall)
			hull.box(p+Vector3(0,0.183,0),Vector3(0.083,0.028,1.46),marker,Vector3.ZERO,1.07)
			if i%4==0:
				hull.box(p+Vector3.UP*0.113,Vector3(0.77,0.48,0.81),wall)
				hull.box(p+Vector3.UP*0.43,Vector3(0.55,0.36,0.62),marker,Vector3.ZERO,1.61)
				hull.box(p+Vector3.UP*0.67,Vector3(0.69,0.147,0.78),edge)
		for i in int(half.x):
			var p := Vector3(i*2.0-half.x+1,0,side*(half.y+0.31))
			hull.box(p,Vector3(1.98,0.33,0.71),edge)
			hull.box(p+Vector3.UP*0.173,Vector3(1.72,0.091,0.43),wall)
			if i%3==0:
				hull.box(p+Vector3.UP*0.236,Vector3(1.51,0.065,0.17),marker,Vector3.ZERO,1.39)
			if side==1:
				hull.box(p+Vector3(0,-1.06,0.37),Vector3(1.93,1.69,0.52),edge)
				hull.box(p+Vector3(0,-0.88,0.46),Vector3(1.62,0.86,0.46),wall)
				hull.box(p+Vector3(0,-0.86,0.71),Vector3(1.33,0.14,0.11),marker,Vector3.ZERO,0.76)
	hull.spawn(self,"CarouselDeck",Vector3.ZERO,false,2)

func _weather() -> void:
	var motes := MultiMesh.new()
	motes.transform_format = MultiMesh.TRANSFORM_3D
	motes.use_custom_data = true
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	motes.mesh = cube
	motes.instance_count = 450
	var buffer := PackedFloat32Array()
	for i in motes.instance_count:
		var p := Vector3(rng.randf_range(-half.x-6,half.x+6),0,rng.randf_range(-half.y-5,half.y))
		var size := rng.randf_range(0.028,0.082)
		if site==1:
			if i%3==0: p.x = signf(p.x)*(half.x+rng.randf_range(0.3,3.5))
			else: p.z = -half.y+rng.randf_range(-3.8,0.76)
		if i>400:
			p = Vector3(rng.randf_range(20.01,30.96),0,-rng.randf_range(17.43,22.97))
			size *= 0.5
		var pose := Basis.from_euler(Vector3(rng.randf(),rng.randf(),rng.randf())*PI)
		var extra := Color(rng.randf(),rng.randf_range(0.128,0.351),rng.randf(),size)
		Parts.append_instance(buffer,Transform3D(pose,p),Color.WHITE,extra,false)
	Parts.upload(motes,buffer)
	var node := MultiMeshInstance3D.new()
	node.multimesh = motes
	node.layers = 2
	node.extra_cull_margin = 9
	node.cast_shadow = Parts.NO_SHADOW
	weather.shader = preload("weather.gdshader")
	weather.set_shader_parameter(&"district",site)
	node.material_override = weather
	add_child(node)

func lamp(at: Vector3,color: Color,power: float,radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.omni_range = radius
	light.light_color = color
	light.light_energy = power
	light.light_specular = 0.64
	lamps.append(light)
	add_child(light)
	return light

func display(near: bool) -> void:
	portrait = near
	wide_sky.visible = not near
	close_sky.visible = near
	ground.set_shader_parameter(&"portrait",near)

func sunset(eclipse: Vector2) -> void:
	for surface in [canopy,cosmos,ground,cover]:
		if surface.shader:
			surface.set_shader_parameter(&"eclipse",eclipse)

func advance(t: float) -> void:
	step_time = t
	ground.set_shader_parameter(&"clock",t)
	weather.set_shader_parameter(&"clock",t)
	if cover.shader:
		cover.set_shader_parameter(&"clock",t)
	(canopy if portrait else cosmos).set_shader_parameter(&"clock",t)
	_motion(t)

func assemble(deadline: int) -> void:
	while not assembly.is_empty():
		var work: Callable = assembly.pop_front()
		work.call()
		if deadline>0 and Time.get_ticks_usec()>=deadline:
			break

func _schedule() -> void:
	assembly.append(_build)

func _build() -> void:
	pass

func _motion(_t: float) -> void:
	pass
