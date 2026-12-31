extends Node3D
## Lunar market. All layout and shader masks derive from the same playable extent.

const K := preload("kit.gd")
const Stalls := preload("stalls.gd")
const Luna := preload("luna.gd")
const Berths := preload("berths.gd")
const Quay := preload("quay.gd")
const COAL := Color("182037")
const SHADOW := Color("282d49")
const SILVER := Color("4c4860")
const BRASS := Color("d5812c")
const AQUA := Color("1bdaff")
const FIRE := Color("ff6604")

var span := Vector2(68,46)
var half := span * 0.5
var lamps: Array[Node3D] = []
var points: Array[OmniLight3D] = []
var clock := 0.0
var sun := DirectionalLight3D.new()
var atmosphere := Environment.new()
var lights := ShaderMaterial.new()
var berths := Berths.new()
var reflections := MultiMesh.new()
var tiles := ShaderMaterial.new()
var quay := Quay.new()
var gates := preload("moongate.gd").new()
var rim := DirectionalLight3D.new()
var dusk := 0.0
var corona := 0.0
var festival := preload("festival.gd").new()
var tide := preload("tide_clock.gd").new()
var sky := ShaderMaterial.new()
var ocean := ShaderMaterial.new()
const Stations := preload("res://battle/stations.gd")
const Region := preload("lands/region.gd")
const LANDS := [null,preload("lands/forge.gd"),preload("lands/lotus.gd"),preload("lands/polar.gd"),
	preload("lands/rail.gd"),preload("lands/rift.gd")]
var lunar := Node3D.new()
var station := 0
var district: Region
var cache: Dictionary[int,Region] = {}
var hidden := false


func setup(width: float, depth: float) -> void:
	span = Vector2(width, depth)
	half = span * 0.5


func _ready() -> void:
	lunar.name = "MoonMarket"
	add_child(lunar)
	lights.shader = preload("lacquer.gdshader")
	_light_rig()
	_orbit()
	_landing_pad()
	_wet_surface()
	tide.build(lunar,half)
	Luna.new().build(lunar, half)
	berths.build(lunar, lights, half)
	var stalls := Stalls.new()
	var plaza := K.pivot(lunar, "ShopRow", Vector3(0, 0, 8.5 - half.y))
	stalls.build(plaza, lights, half)
	_lanterns(stalls)
	quay.build(lunar, half, lights)
	gates.build(lunar,half,lights,stalls,lamps)
	festival.build(self,half,atmosphere,tiles)
	if DisplayServer.get_name()!="headless" and not OS.has_feature("web"):
		_prime_regions()

func _prime_regions() -> void:
	# Compile the district surfaces once during startup. No hovering, running
	# districts or reflected cameras are needed to exercise these formats.
	var samples := SubViewport.new()
	samples.size = Vector2i(32,32)
	samples.own_world_3d = true
	samples.msaa_3d = get_viewport().msaa_3d
	samples.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(samples)
	var lens := Camera3D.new()
	lens.environment = atmosphere
	lens.position.z = 3
	samples.add_child(lens)
	var key := DirectionalLight3D.new()
	key.shadow_enabled = true
	key.directional_shadow_mode = sun.directional_shadow_mode
	samples.add_child(key)
	Region.Parts._prime()
	for shader in [preload("lands/terrain.gdshader"),preload("glass.gdshader"),
			preload("lands/vault.gdshader"),preload("lands/falls.gdshader"),
			preload("lands/canopy.gdshader"),preload("lands/vortex.gdshader")]:
		var patch := MeshInstance3D.new()
		if shader==preload("lands/terrain.gdshader") or shader==preload("glass.gdshader"):
			patch.mesh = PlaneMesh.new()
			patch.rotation.x = PI/2
		elif shader==preload("lands/canopy.gdshader"):
			patch.mesh = SphereMesh.new()
		else:
			patch.mesh = QuadMesh.new()
		var surface := ShaderMaterial.new()
		surface.shader = shader
		patch.material_override = surface
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		samples.add_child(patch)
	for shader in [preload("lands/lacquer.gdshader"),preload("lands/city.gdshader"),preload("lands/weather.gdshader")]:
		var batch := MultiMeshInstance3D.new()
		var tray := MultiMesh.new()
		tray.transform_format = MultiMesh.TRANSFORM_3D
		tray.use_colors = shader!=preload("lands/weather.gdshader")
		tray.use_custom_data = true
		tray.mesh = Region.Parts.meshes[0] if tray.use_colors else BoxMesh.new()
		tray.instance_count = 1
		tray.set_instance_transform(0,Transform3D.IDENTITY)
		tray.set_instance_custom_data(0,Color(0.5,0.1,0.7,0.08))
		batch.multimesh = tray
		var surface := ShaderMaterial.new()
		surface.shader = shader
		batch.material_override = surface
		samples.add_child(batch)
	await RenderingServer.frame_post_draw
	if is_instance_valid(samples): samples.queue_free()

func _visit(index: int) -> void:
	if not cache.has(index):
		var path := "res://baked/land%d.scn"%index
		var land: Region
		if preload("bakery.gd").available(path):
			land = (load(path) as PackedScene).instantiate()
			land.restore(festival.mirror.get_texture())
		else:
			land = LANDS[index].new()
			land.setup(index,half,festival.mirror.get_texture())
		land.visible = false
		add_child(land)
		land.assemble(0)
		if cache.size()>=2:
			var old: int = cache.keys()[0]
			cache[old].queue_free()
			cache.erase(old)
		cache[index] = land
	else:
		# Bring a revisited district to the end of the two-entry cache.
		var existing := cache[index]
		cache.erase(index)
		cache[index] = existing

func travel(index: int) -> void:
	if index==station or index<0 or index>=LANDS.size():
		return
	station = index
	lunar.visible = station==0
	if district:
		district.visible = false
		district = null
	if station>0:
		_visit(station)
		district = cache[station]
		district.advance(clock)
		district.visible = true
		district.sunset(Vector2.ZERO)
	else:
		tiles.set_shader_parameter(&"eclipse",Vector2.ZERO)
		tide.sunset(Vector2.ZERO)
	dusk = 0.0
	corona = 0.0
	sun.light_color = Stations.LIGHT[station]
	rim.light_color = Stations.RIM[station]
	atmosphere.tonemap_exposure = 1.02
	atmosphere.ambient_light_color = Color("d1d1ff")

func covered(value: bool) -> void:
	hidden = value
	set_process(not value)
	festival.mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if festival.enabled and not value else SubViewport.UPDATE_DISABLED

func display(show: bool) -> void:
	festival.display(show)
	festival.veil.set_shader_parameter(&"ray_tint",Stations.SHAFTS[station])
	festival.veil.set_shader_parameter(&"intensity",Stations.DUST[station])
	festival.backdrop.visible = station==0
	festival.petals_near.visible = station==0
	festival.wind.visible = station==0 and not show
	atmosphere.fog_light_color = Stations.FOG[station]
	if district:
		district.display(show)
	gates.moon.visible = not show
	gates.dials[0].visible = not show
	quay.display(show)
	sun.light_energy = 1.28 if show else 1.48
	rim.light_energy = 1.47 if show else 0.82
	lights.set_shader_parameter(&"intensity",2.35 if show else 3.3)

func _light_rig() -> void:
	var world := WorldEnvironment.new()
	add_child(world)
	world.environment = atmosphere
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color("101435")
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("d1d1ff")
	atmosphere.ambient_light_energy = 0.46
	atmosphere.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	atmosphere.tonemap_white = 4.6
	atmosphere.tonemap_exposure = 1.02
	atmosphere.ssao_enabled = true
	atmosphere.ssao_radius = 0.64
	atmosphere.ssao_intensity = 3.5
	atmosphere.ssao_power = 1.7
	atmosphere.ssao_light_affect = 0.59
	atmosphere.glow_enabled = true
	atmosphere.glow_normalized = true
	atmosphere.glow_intensity = 0.62
	atmosphere.glow_strength = 1.06
	atmosphere.glow_hdr_threshold = 1.14
	add_child(sun)
	sun.look_at_from_position(Vector3(6.3, 8.0, 3.0), Vector3.ZERO)
	sun.light_energy = 1.48
	sun.light_color = Color("ffe2cb")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.036
	sun.shadow_normal_bias = 0.41
	sun.shadow_blur = 0.86
	add_child(rim)
	rim.look_at_from_position(Vector3(-7, 3.5, -5), Vector3.ZERO)
	rim.light_color = Color("90c3ff")
	rim.light_energy = 0.82
	for x in [-4.65, -1.885, 0.0, 3.83, 6.31, 8.44, -13.08, 12.99, -17.16, 17.06,-27.67,-23.83,23.83,27.67]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 1.58, -half.y + 0.385)
		lamp.omni_range = 4.35
		lamp.light_color = AQUA if x == 6.31 or x == -1.885 else Color("ff8c37")
		lamp.light_energy = 2.36
		lunar.add_child(lamp)
		points.append(lamp)


func _orbit() -> void:
	# The planet is a shaded sphere behind the deck. This basis matches the
	# camera at (0, 20, 19), so the horizon keeps a clean silhouette.
	var view := Vector3(0, 20, 19).normalized()
	var up := view.cross(Vector3.RIGHT)
	var backdrop := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(112, 82)
	backdrop.mesh = sheet
	backdrop.position = -view * 38
	backdrop.basis = Basis(Vector3.RIGHT, up, view)
	var field := sky
	field.shader = preload("sky.gdshader")
	var center := Vector2(-13.784, 5.344 + half.y * view.y)
	field.set_shader_parameter("center", center)
	backdrop.material_override = field
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lunar.add_child(backdrop)
	var planet := MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 3.722
	orb.height = 7.444
	planet.mesh = orb
	planet.position = -view * 25.0 + up * center.y + Vector3.RIGHT * center.x
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.shader = preload("planet.gdshader")
	planet.material_override = ocean
	lunar.add_child(planet)
	# A tilted annulus really passes behind the planet along the northern arc.
	# A sloped plane instead of a flat billboard resolves the occluded sector.
	var rings := MeshInstance3D.new()
	var belt := PlaneMesh.new()
	belt.size = Vector2(18.7,18.7)
	rings.mesh = belt
	rings.position = planet.position
	rings.basis = Basis(Vector3.RIGHT, up, view) * Basis(Vector3.BACK,0.15) * Basis(Vector3.RIGHT,0.117)
	rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dust := ShaderMaterial.new()
	dust.shader = preload("orbit.gdshader")
	rings.material_override = dust
	lunar.add_child(rings)


func _landing_pad() -> void:
	var floor_node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = span
	floor_node.layers = 2
	floor_node.mesh = plane
	tiles.shader = preload("deck.gdshader")
	tiles.set_shader_parameter("bounds", half)
	floor_node.material_override = tiles
	lunar.add_child(floor_node)
	var shell := K.new()
	var power := K.new()
	shell.block(Vector3(0, -2.52, 0), Vector3(span.x + 0.46, 0.58, span.y + 0.63), COAL, 0.16)
	for side in [-1,1]:
		shell.block(Vector3(side*(half.x+0.24),-1.16,0),Vector3(0.78,2.23,span.y+1.01),COAL,0.109)
		shell.block(Vector3(0,-1.16,side*(half.y+0.25)),Vector3(span.x,2.23,0.79),COAL,0.109)
	# Break the front apron into ribbed, bolted sections over a warm service line.
	for i in int(half.x):
		var x := 1.0 - half.x + 2.0 * i
		shell.block(Vector3(x, -0.234, half.y + 0.41), Vector3(1.975, 0.52, 0.807), SHADOW, 0.07)
		shell.block(Vector3(x, -0.477, half.y + 0.83), Vector3(1.735, 0.233, 0.097), COAL)
		power.block(Vector3(x, -0.521, half.y + 0.892), Vector3(1.695, 0.058, 0.04), FIRE)
		shell.block(Vector3(x, -1.073, half.y + 0.608), Vector3(1.73, 0.715, 0.242), SHADOW, 0.12)
		for n in 4:
			shell.block(Vector3(x + 0.20 * n - 0.30, -1.11, half.y + 0.729), Vector3(0.128, 0.321, 0.089), COAL, 0.013, Vector3(0, 0, -0.24))
		shell.block(Vector3(x, 0.108, half.y + 0.306), Vector3(1.965, 0.222, 0.398), SILVER, 0.044)
		shell.block(Vector3(x, 0.223, half.y + 0.315), Vector3(1.61, 0.038, 0.234), SHADOW)
		if i % 2 == 0:
			power.block(Vector3(x, 0.242, half.y + 0.323), Vector3(1.314, 0.024, 0.079), FIRE)
		if i % 3 == 0:
			_dock_clamp(shell, power, Vector3(x, 0, half.y + 0.438), Vector3.ZERO)
	# Side rails sit outside the visible collision boundary.
	for side in [-1, 1]:
		var count := ceili(half.y)
		for i in count:
			var z := (i + 0.5 - count * 0.5) * span.y / count
			shell.block(Vector3(side * (half.x + 0.327), 0.078, z), Vector3(0.565, 0.161, 1.89), SHADOW)
			shell.block(Vector3(side * (half.x + 0.396), 0.168, z), Vector3(0.281, 0.153, 1.832), SILVER)
			power.block(Vector3(side * (half.x + 0.203), 0.169, z), Vector3(0.076, 0.061, 1.804), FIRE)
			if i % 2 == 0:
				_sconce(shell, power, Vector3(side * (half.x + 0.363), 0, z))
			else:
				shell.block(Vector3(side * (half.x + 0.365), 0.166, z), Vector3(0.601, 0.381, 0.196), SHADOW)
				shell.block(Vector3(side * (half.x + 0.365), 0.388, z), Vector3(0.602, 0.123, 0.224), SILVER)
	for sign in [-1, 1]:
		for i in maxi(0, roundi((half.x - 19.29) / 1.655)):
			var x: float = sign * (half.x - 0.72 - 1.655 * i)
			if absf(absf(x)-gates.FERRY_X)<1.83:
				continue
			shell.block(Vector3(x, 0.133, -half.y - 0.257), Vector3(1.671, 0.259, 0.398), SHADOW)
			shell.block(Vector3(x + 0.719, 0.292, -half.y - 0.266), Vector3(0.253, 0.38, 0.415), SILVER)
			power.block(Vector3(x - 0.18, 0.245, -half.y - 0.165), Vector3(1.15, 0.069, 0.104), FIRE)
		_sconce(shell, power, Vector3(sign * (half.x - 0.01), 0.0, -half.y - 0.279))
	var matte := K.enamel.duplicate() as StandardMaterial3D
	matte.roughness = 0.65
	shell.finish(lunar, "ServiceDeck", Vector3.ZERO, matte).layers = 2
	power.finish(lunar, "PositionLights", Vector3.ZERO, lights)


func _dock_clamp(shell: RefCounted, power: RefCounted, at: Vector3, angle: Vector3) -> void:
	var basis_local := Basis.from_euler(angle)
	shell.block(at + Vector3.UP * 0.135, Vector3(0.734, 0.49, 0.792), COAL, 0.08, angle)
	shell.block(at + Vector3.UP * 0.364, Vector3(0.53, 0.178, 0.707), BRASS, 0.045, angle)
	shell.block(at + Vector3.UP * 0.433, Vector3(0.325, 0.078, 0.562), SHADOW, 0.023, angle)
	power.block(at + Vector3.UP * 0.474, Vector3(0.194, 0.038, 0.225), FIRE, 0.008, angle)
	for s in [-1, 1]:
		shell.block(at + basis_local * Vector3(s * 0.393, 0.147, 0), Vector3(0.142, 0.375, 0.641), SILVER, 0.025, angle)


func _sconce(shell: RefCounted, power: RefCounted, at: Vector3) -> void:
	shell.block(at, Vector3(0.68, 0.31, 0.67), COAL)
	power.block(at + Vector3.UP * 0.291, Vector3(0.546, 0.281, 0.481), Color("ffad19"))
	for x in [-1, 1]:
		for z in [-1, 1]:
			shell.block(at + Vector3(0.24 * x, 0.304, 0.224 * z), Vector3(0.083, 0.345, 0.077), BRASS)
	shell.block(at + Vector3.UP * 0.46, Vector3(0.648, 0.105, 0.604), SILVER)
	shell.block(at + Vector3.UP * 0.523, Vector3(0.365, 0.044, 0.317), SHADOW)
	power.block(at + Vector3.UP * 0.547, Vector3(0.181, 0.005, 0.172), FIRE)


func _lanterns(stalls: RefCounted) -> void:
	var anchor: Node3D = stalls.lantern(lunar, lights)
	for x in [-18.99, -15.23, -11.13, -7.95, -6.441, -2.905, -2.412, 2.14, 5.45, 6.886, 10.12, 10.782, 14.94, 18.92]:
		var lamp: Node3D = anchor if lamps.is_empty() else anchor.duplicate()
		if not lamp.get_parent():
			lunar.add_child(lamp)
		lamp.position = Vector3(x, 2.286 + 0.098 * sin(4.2 * x), -half.y - 0.263)
		lamps.append(lamp)


func _wet_surface() -> void:
	var light_sheet := PlaneMesh.new()
	light_sheet.size = Vector2.ONE
	var material := ShaderMaterial.new()
	material.shader = preload("reflected_light.gdshader")
	material.set_shader_parameter("extent", half)
	# Resolve before the translucent telegraphs so warnings retain their contrast.
	material.render_priority = -20
	light_sheet.material = material
	reflections.transform_format = MultiMesh.TRANSFORM_3D
	reflections.use_colors = true
	reflections.mesh = light_sheet
	reflections.instance_count = 176
	reflections.visible_instance_count = 0
	reflections.custom_aabb = AABB(Vector3(-half.x, -0.2, -half.y), Vector3(span.x, 0.4, span.y))
	var batch := MultiMeshInstance3D.new()
	batch.name = "ReflectedLight"
	batch.layers = 2
	batch.multimesh = reflections
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)


func reflect_units(guns: Array, enemies: Array, cells: Array, rigs: Dictionary = {}) -> void:
	var slot := 0
	for g in guns:
		if slot == reflections.instance_count:
			break
		var jet: Vector3 = g.pos - g.aim * (0.08 if g.kind == 2 else 0.225)
		var glow: float = 0.48 + 0.18 * g.charge + 0.21 * g.recoil
		if rigs.has(g):
			var mount: Node3D = rigs[g]
			jet = mount._jet.global_position
			glow += mount.carrier.pressure*0.144
		_reflect(slot, jet, 1.23, 2.14, Color(0.005, 0.86, 0.69, glow))
		slot += 1
	for e in enemies:
		if slot == reflections.instance_count:
			break
		if e.kind != 2 or e.hp <= 0:
			continue
		var glow: float = (0.67 + 0.14 * e.wind) * smoothstep(0.0, 0.28, e.age)
		_reflect(slot, e.p, 1.61, 2.61, Color(0.98, 0.006, 0.391, glow))
		slot += 1
	for c in cells:
		if slot == reflections.instance_count:
			break
		_reflect(slot, c.p, 0.906, 1.407, Color(0.012, 0.82, 0.297, 0.428 + 0.033 * sin(c.age * 6)))
		slot += 1
	reflections.visible_instance_count = slot


func _reflect(slot: int, point: Vector3, width: float, depth: float, tint: Color) -> void:
	var frame := Basis.from_scale(Vector3(width, 1, depth))
	var place := Vector3(point.x, 0.012, point.z + depth * 0.137)
	reflections.set_instance_transform(slot, Transform3D(frame, place))
	reflections.set_instance_color(slot, tint)


func sunset(tier: int, delta: float, reset := false) -> void:
	# Warm brass, copper dusk, then a dark plum eclipse. The final shock
	# travels through the ground in simulation time, even during slow motion.
	if reset:
		if dusk==0.0 and corona==0.0:
			return
		dusk = 0.0
		corona = 0.0
	elif tier==3:
		dusk = 1.0-smoothstep(0.0,0.74,delta)
		corona = sin(PI*smoothstep(0.04,1.12,delta))
	elif delta>0.0:
		dusk = lerpf(dusk,[0.26,0.58,1.0][tier],1-exp(-delta*4.7))
	else:
		return
	sun.light_color = Stations.LIGHT[station].lerp(Color("ff945a"),minf(1,dusk*1.96)).lerp(Color("ffa8ab"),smoothstep(0.58,1.0,dusk))
	sun.light_energy = 1.48-0.49*dusk+corona*0.87
	rim.light_color = Stations.RIM[station].lerp(Color("ff9441"),dusk)
	rim.light_energy = 0.82+0.79*dusk
	atmosphere.ambient_light_color = Color("d1d1ff").lerp(Color("b8a1ff"),dusk)
	atmosphere.tonemap_exposure = 1.02-0.13*dusk+0.12*corona
	if district:
		district.sunset(Vector2(dusk,corona))
		return
	tiles.set_shader_parameter(&"eclipse",Vector2(dusk,corona))
	tide.sunset(Vector2(dusk,corona))
	lights.set_shader_parameter(&"intensity",3.3-1.73*dusk+0.74*corona)

func _process(dt: float) -> void:
	if hidden:
		return
	clock += dt
	if district:
		district.advance(clock)
		if festival.enabled:
			festival.move(clock)
		return
	tiles.set_shader_parameter("clock",clock)
	tide.advance(clock)
	festival.move(clock)
	sky.set_shader_parameter(&"clock",clock)
	ocean.set_shader_parameter(&"clock",clock)
	quay.move(clock)
	gates.move(clock)
	berths.spin(clock)
	for i in lamps.size():
		lamps[i].rotation.z = 0.116 * sin(2.12 * clock + i * 1.719)
	for i in points.size():
		points[i].light_energy = 2.36 + 0.12 * sin(5.0 * clock + i * 1.787) - dusk*0.85
