extends Node3D
## Bounded batches. Solids write depth, pickup meshes keep the lightning
## emblem legible, and soft light blends underneath hostile warning decals.
const World := preload("world.gd")
const Combustion := preload("res://art/combustion.gd")
const Form := Combustion.Form
const Gun := World.Build.Gun
const Impact := World.Build.Impact
const CROWNS := {Gun.ROCKET:Form.LOTUS,Gun.MORTAR:Form.FLUE,Gun.FUSE:Form.SQUIB,
	Gun.CLUSTER:Form.CLUSTER,Gun.MINE:Form.MINE}
const Ammunition := preload("res://art/munitions.gd")
const MAX_IN_FLIGHT := 96
const Gunfire := preload("gunfire.gd")
const Brush := Gunfire.Brush
const Mark := Gunfire.Mark
const Kinetic := preload("kinetic_fx.gd")
const Energy := preload("energy_fx.gd")
const Device := preload("device_fx.gd")
const Boost := preload("boost_fx.gd")
const Link := preload("coupling_fx.gd")
const FoeFx := preload("foe_fx.gd")
const Regents := preload("regent_fx.gd")
const Wardens := preload("warden_fx.gd")
const Coast := preload("coast_fx.gd")
const Kit := preload("res://art/kit.gd")
const MAX_CUBES := 6300
const MAX_LIGHTS := 1000
const MAX_CELLS := 192
const MAX_PULSES := 304
const FIRST_FRAME := 1.0/30.0
const FULL_DEBRIS := 850
const LOW_DEBRIS := 260
const LOW_LAMPS := 3
const FLAME := Color(1.0,0.154,0.004,0.95)
const HONEY := Color(1.0,0.43,0.019,0.88)
const RED := Color(1.0,0.003,0.025,0.69)
const JADE := Color(0.003,1.0,0.39,0.77)
const WHITE := Color(1.0,0.88,0.52,0.93)
const PURPLE := Color(0.39,0.027,0.43,0.0)
const MIST := Color(0.37,0.28,0.32,0.0)
const JADE_EDGE := Color(0.008,0.95,0.83,0.49)
const JADE_BLADE := Color(0.03,0.89,0.52,0.51)
const BRASS := Color(0.97,0.45,0.043,0.19)
const INK := Color(0.004,0.018,0.038,0.0)
const GROUND := Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
const PLATE_INK := Basis(Vector3(0.2757716,0.0,-0.2757716),Vector3(0.0,0.049,0.0),Vector3(0.2757716,0.0,0.2757716))
const PLATE_RED := Basis(Vector3(0.1838478,0.0,-0.1838478),Vector3(0.0,0.049,0.0),Vector3(0.1838478,0.0,0.1838478))
const ORB_POOL_BASIS := Basis(Vector3(1.18,0.0,0.0),Vector3(0.0,0.0,-1.4632),Vector3(0.0,1.0,0.0))
const ORB_HALO_COL := Color(RED,0.81)
const ORB_HALO_CUST := Color(0.0,0.0,1.0,0.0)
const ORB_POOL_COL := Color(RED,0.62)
const ORB_POOL_CUST := Color(3.0,0.0,1.0,0.0)
enum Profile { HALO, FLASH, RAIL, LIGHT_POOL, BLAST, WHIRL, MUZZLE, CAPACITOR, CRYSTAL, CRESCENT, SLUG, PRESS, EDGE, FIRE, WAVE, LOTUS, SHIELD, SUN, GATE, DIAL, MINE, RETICLE, SILK, ASH, SUNDIAL, STITCH, TOLL, TICKET, WEB, LUNAR, AURORA, CROSSING, LACQUER,
	GONG, PETAL, SLUICE, FORGE, FLOE, FROZEN, SHUTTER, TIMECARD, PAW, ECLIPSE, NEBULA }
const TONE := {"laser":LASER, "frost":FROST, "arc":VIOLET, "chain":VIOLET,
	"gravity":VIOLET, "scatter":HONEY, "blade":LIME, "mortar":FLAME}
const DURATION := {"laser":0.118, "frost":0.43, "arc":0.18, "chain":0.164,
	"gravity":0.93, "scatter":0.174, "blade":0.126}
const FRAGMENTS := [PURPLE,Color(0.95,0.51,0.35,0),Color(0.48,0.19,0.71,0),RED,
	WHITE,FLAME,FROST,VIOLET,HONEY,LIME,FLAME,WHITE,HONEY,HONEY,
	RED,WHITE,FoeFx.SUGAR,FoeFx.SUGAR,BRASS,MIST,FLAME,FoeFx.REED,LIME,FoeFx.INK,
	FROST,HONEY,FROST,WHITE,RED,BRASS,LASER,VIOLET,FoeFx.INK,HONEY,
	JADE_EDGE,FLAME,LASER,FROST,BRASS,VIOLET,RED,
	FLAME,JADE_EDGE,FROST,BRASS,VIOLET]

class Particle:
	var p: Vector3
	var v: Vector3
	var size: Vector3
	var clr: Color
	var rotation: float
	var axis: Vector3
	var spin: float
	var life: float
	var full: float
	var gravity: float
	var streak: bool
	var casing: bool
	var vapor: bool

class Pulse:
	var kind: String
	var a: Vector3
	var b: Vector3
	var life: float
	var full: float
	var power: float
	var rank: int
	var surface: int
	var ink: Color
	var mount: World.Build.Mount
	var trigger: int
	var group: int

const MAX_LIGHTS_TECH := 384
const MAX_LIGHTS_DISTRICT := 256
static var _dispatch: Dictionary = {}

const VIOLET := Color(0.46,0.066,1,0.76)
const FROST := Color(0.015,0.64,1.0,0.66)
const LASER := Color(1.0,0.06,0.35,0.85)
const LIME := Color(0.37,1.0,0.063,0.85)
var rigs: Dictionary
var hero := Vector3.ZERO
var shake := 0.0
var touch_mode := false
var cell_scale := 1.0
var dart_scale := 1.0
var low := false:
	set(value):
		low = value
		if low:
			# Changing quality mid-burst must respect the new budgets immediately.
			if particles.size() > LOW_DEBRIS:
				particles = particles.slice(-LOW_DEBRIS)
			for i in range(LOW_LAMPS,lights.size()):
				lights[i].visible = false
				lights[i].light_energy = 0.0
var particles: Array[Particle] = []
var pulses: Array[Pulse] = []
var disc_heads: Dictionary[Vector3, Pulse] = {}
var spare_particles: Array[Particle] = []
var spare_pulses: Array[Pulse] = []
var ring_frames: Dictionary = {}
var rng := RandomNumberGenerator.new()
var brush := Brush.new()
var fire := Combustion.new()
var batch := MultiMesh.new()
var arrivals := MultiMesh.new()
var missiles := MultiMesh.new()
var darts := MultiMesh.new()
var dart_count := 0
var shells := MultiMesh.new()
var cutters := MultiMesh.new()
var discs := 0
var m_count := 0
var s_count := 0
var pickups := MultiMesh.new()
var glow := MultiMesh.new()
var glow_tech := MultiMesh.new()
var glow_district := MultiMesh.new()
var glow_tech_node: MultiMeshInstance3D
var glow_district_node: MultiMeshInstance3D
var face := Basis.IDENTITY
var lights: Array[OmniLight3D] = []
var lamp_id := 0
var count := 0
var glints := 0
var glints_core := 0
var glints_tech := 0
var glints_district := 0
var clock := 0.0
var dust := 0.0
var streak := 0
var last_break := -1.0
var soft := ShaderMaterial.new()
var soft_tech := ShaderMaterial.new()
var soft_district := ShaderMaterial.new()

func _init() -> void:
	if _dispatch.is_empty():
		var groups := [Regents.LIFE,Wardens.LIFE,Coast.LIFE,FoeFx.LIFE,Link.LIFE,Boost.LIFE,Device.LIFE,Energy.LIFE,Kinetic.LIFE]
		for gi in groups.size():
			for k in groups[gi]:
				if not _dispatch.has(k):
					_dispatch[k] = gi+1
	# A probe may replace the effects node before it enters the tree.
	add_child(brush)
	add_child(fire)

func _ready() -> void:
	rng.seed = 1677
	fire.setup(MAX_PULSES)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/pulse.gdshader")
	_pool(batch, BoxMesh.new(), mat, MAX_CUBES)
	var entry := ShaderMaterial.new()
	entry.shader = preload("res://art/arrival.gdshader")
	_pool(arrivals,_entry_shape(),entry,World.MAX_CROWD)
	_pool(missiles,Ammunition.missile(),mat,MAX_IN_FLIGHT)
	_pool(darts,_hostile_tip(),mat,2*World.MAX_CROWD)
	_pool(shells,Ammunition.slag(),mat,MAX_IN_FLIGHT)
	_pool(cutters,Ammunition.saw(),mat,MAX_PULSES)
	_pool(pickups, _battery_mesh(), mat, MAX_CELLS)
	soft.shader = preload("res://art/discharge.gdshader")
	soft.render_priority = -10
	soft.set_shader_parameter("apron", World.ARENA*0.5)
	_pool(glow, QuadMesh.new(), soft, MAX_LIGHTS)
	soft_tech.shader = preload("res://art/discharge_tech.gdshader")
	soft_tech.render_priority = -10
	soft_tech.set_shader_parameter("apron", World.ARENA*0.5)
	glow_tech_node = _pool(glow_tech, QuadMesh.new(), soft_tech, MAX_LIGHTS_TECH)
	glow_tech_node.visible = false
	soft_district.shader = preload("res://art/discharge_district.gdshader")
	soft_district.render_priority = -10
	soft_district.set_shader_parameter("apron", World.ARENA*0.5)
	glow_district_node = _pool(glow_district, QuadMesh.new(), soft_district, MAX_LIGHTS_DISTRICT)
	glow_district_node.visible = false
	for i in 7:
		var light := OmniLight3D.new()
		light.light_energy = 0
		light.omni_attenuation = 1.4
		light.visible = false
		add_child(light)
		lights.append(light)

func _pool(pool: MultiMesh, mesh: Mesh, material: Material, capacity: int) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_colors = pool==batch or pool==glow or pool==glow_tech or pool==glow_district
	pool.use_custom_data = pool==glow or pool==glow_tech or pool==glow_district or pool==arrivals
	pool.mesh = mesh
	pool.instance_count = capacity
	pool.visible_instance_count = 0
	pool.custom_aabb = AABB(Vector3(-51,-3,-42), Vector3(102,18,84))
	node.material_override = material
	node.multimesh = pool
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

# The same twelve bevel-free boxes as _ring, with radius stored separately
# from the constant width and height. One transform per arrival instead of 12.
func _entry_shape() -> ArrayMesh:
	var cube := BoxMesh.new().get_mesh_arrays()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var axis := Basis(Vector3.UP,TAU*i/12)
		for v in cube[Mesh.ARRAY_INDEX]:
			var p: Vector3 = cube[Mesh.ARRAY_VERTEX][v]
			var radial := axis.z+axis.x*(p.x*5.65/12)
			surface.set_uv(Vector2(radial.x,radial.z))
			surface.set_normal(axis*cube[Mesh.ARRAY_NORMAL][v])
			surface.add_vertex(axis*Vector3(0,p.y*0.054,p.z*0.056))
	surface.index()
	return surface.commit()

func _hostile_shell() -> SurfaceTool:
	# Local +X points in the projected direction of travel. Deep red lacquer,
	# a black keyline and a forward-facing pearl remain legible against fire.
	var body := Kit.new()
	for layer in 3:
		var k: float = [1.0,0.778,0.412][layer]
		var paint: Color = [Color(0.046,0.002,0.018,0.0),RED,WHITE][layer]
		var pin := Vector3(0.064 if layer==2 else 0.0,0,0.042*layer)
		body.profile(pin,PackedVector2Array([
			Vector2(-0.308,-0.125)*k,Vector2(-0.212,-0.303)*k,Vector2(0.027,-0.265)*k,
			Vector2(0.354,0)*k,Vector2(0.027,0.265)*k,Vector2(-0.212,0.303)*k,
			Vector2(-0.308,0.125)*k]),0.057,paint,Vector3.ZERO,0.006)
	return body.surface

func _hostile_tip() -> ArrayMesh:
	# _shot_axes keeps local +Z aligned with the orthographic camera on
	# every heading. Keep the exact front caps and all visible bevels.
	var data := _hostile_shell().commit_to_arrays()
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var model := SurfaceTool.new()
	model.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		if normals[i].z<=0.0: continue
		model.set_normal(normals[i])
		model.set_color(colors[i])
		model.add_vertex(points[i])
	model.index()
	return model.commit()

func _battery_mesh() -> ArrayMesh:
	var body := Kit.new()
	# A dark rim separates the cell from pale ice. Keep the gold terminal
	# and bolt above the green sleeve in this single instanced mesh.
	body.block(Vector3(0,0,-0.014),Vector3(0.46,0.526,0.20),INK,0.078)
	body.block(Vector3.ZERO,Vector3(0.4,0.464,0.26),Color(0.005,1.0,0.39,0.61),0.068)
	body.block(Vector3(0,0.259,0.068),Vector3(0.222,0.085,0.148),HONEY,0.017)
	body.block(Vector3(0,0,0.132),Vector3(0.316,0.38,0.028),Color(0.001,0.072,0.065,0.065),0.042)
	# Two convex faces meet to form a single stepped lightning strike.
	var glow_gold := Color(1.0,0.89,0.24,0.96)
	body.profile(Vector3(0,0,0.148),PackedVector2Array([
		Vector2(-0.119,-0.026),Vector2(0.015,-0.026),Vector2(0.101,0.16),Vector2(-0.036,0.16)
	]),0.018,glow_gold)
	body.profile(Vector3(0,0,0.151),PackedVector2Array([
		Vector2(-0.084,-0.166),Vector2(0.123,0.034),Vector2(-0.018,0.034)
	]),0.017,glow_gold)
	body.surface.index()
	return body.surface.commit()

func reset() -> void:
	brush.clear()
	fire.clear()
	spare_particles.append_array(particles)
	for q in pulses: q.mount = null
	spare_pulses.append_array(pulses)
	particles.clear()
	pulses.clear()
	disc_heads.clear()
	batch.visible_instance_count = 0
	arrivals.visible_instance_count = 0
	missiles.visible_instance_count = 0
	darts.visible_instance_count = 0
	dart_count = 0
	shells.visible_instance_count = 0
	cutters.visible_instance_count = 0
	pickups.visible_instance_count = 0
	glow.visible_instance_count = 0
	glow_tech.visible_instance_count = 0
	glow_district.visible_instance_count = 0
	if glow_tech_node: glow_tech_node.visible = false
	if glow_district_node: glow_district_node.visible = false
	count = 0
	m_count = 0
	s_count = 0
	discs = 0
	glints = 0
	glints_core = 0
	glints_tech = 0
	glints_district = 0
	shake = 0
	clock = 0.0
	dust = 0.0
	streak = 0
	last_break = -1.0
	lamp_id = 0
	for light in lights:
		light.visible = false
		light.light_energy = 0

func _illuminate(p: Vector3, c: Color, power: float, spread: float) -> void:
	lamp_id = (lamp_id + 1) % (LOW_LAMPS if low else lights.size())
	var lamp := lights[lamp_id]
	lamp.position = p + Vector3.UP*0.2
	lamp.light_color = c
	lamp.light_energy = power
	lamp.omni_range = spread
	lamp.visible = true

func _recycle(q: Pulse) -> void:
	if q.kind=="spin" and disc_heads.get(q.b)==q:
		disc_heads.erase(q.b)
	q.mount = null
	spare_pulses.append(q)

# The opening pulse is emitted synchronously. Latch the mount, never a
# target position, so six copies of the same gun can fire on the same tick.
func latch(g: World.Build.Mount) -> void:
	if pulses.is_empty(): return
	var q: Pulse = pulses.back()
	if q.kind!=g.flash_key() or q.life!=q.full: return
	q.mount = g
	q.trigger = g.ignition

func _pulse(key: String, a: Vector3, b: Vector3, life: float, power: float, rank := 0) -> Pulse:
	if pulses.size() >= MAX_PULSES:
		if key == "impact": return null
		_recycle(pulses.pop_front())
	var q: Pulse = spare_pulses.pop_back() if not spare_pulses.is_empty() else Pulse.new()
	q.kind = key
	q.group = _dispatch.get(key,0)
	q.trigger = 0
	q.a = a
	q.b = b
	q.power = power
	q.rank = rank
	q.life = life
	q.full = life
	if key=="impact":
		q.ink = HONEY
		q.surface = Impact.BRASS
	if key=="spin":
		# Each fixed step continues at the preceding endpoint. Keep every
		# trail segment but only the leading segment carries the metal disc.
		disc_heads.erase(a)
		disc_heads[b] = q
	pulses.append(q)
	return q

func _debris(p: Vector3, v: Vector3, size: float, c: Color, duration: float, gravity := 0.0, streak := false, casing := false, vapor := false) -> void:
	if particles.size() >= (LOW_DEBRIS if low else FULL_DEBRIS):
		return
	var part: Particle = spare_particles.pop_back() if not spare_particles.is_empty() else Particle.new()
	part.p = p
	part.v = v
	part.clr = c
	part.rotation = rng.randf_range(-PI,PI)
	part.axis = Vector3(0.0,0.6,0.8)
	part.spin = 7.0
	part.life = duration
	part.full = duration
	part.size = Vector3.ONE*size
	part.gravity = gravity
	part.streak = streak
	part.casing = casing
	part.vapor = vapor
	particles.append(part)

func _eject(a: Vector3, b: Vector3, paired := false) -> void:
	var forward := a.direction_to(b)
	var side := forward.cross(Vector3.UP).normalized()
	var chamber := a-forward*0.76+side*0.291
	for i in (2 if paired else 1):
		var v := side*rng.randf_range(2.9,4.6)+Vector3.UP*rng.randf_range(2.4,4.2)-forward*(1.37+i*0.95)
		_debris(chamber,v,1.36 if paired else 1.0,Color(0.97,0.48,0.023,0.21),rng.randf_range(0.76,0.94),20.0,false,true)

func _spray(p: Vector3, vel: Vector3, n: int, c: Color, big := false) -> void:
	for i in (ceili(n*0.5) if low else n):
		var d := Vector3(rng.randf_range(-1,1),rng.randf_range(0.2,1.55),rng.randf_range(-1,1))
		var size := rng.randf_range(0.09,0.26) if big else rng.randf_range(0.055,0.14)
		_debris(p,vel+d*rng.randf_range(1.5,4.7),size,c,rng.randf_range(0.35,0.69) if big else rng.randf_range(0.13,0.33),19.0)

func _sparks(p: Vector3, bias: Vector3, n: int, speed: float, c: Color) -> void:
	var amount := ceili(n*0.5) if low else n
	var phase := rng.randf_range(0,TAU)
	for i in amount:
		var a := TAU*i/amount + phase
		var v := Vector3(cos(a),rng.randf_range(0.04,0.98),sin(a))
		v = (bias+v).normalized()*speed*rng.randf_range(0.59,1.25)
		_debris(p,v,rng.randf_range(0.046,0.094),c,rng.randf_range(0.127,0.259),17.0,true)

func emit(key: String, a: Vector3, b: Vector3, power: float, rank := 0, boss := -1,
		source := -1, echo := false) -> void:
	var grp: int = _dispatch.get(key,0)
	if grp != 0:
		match grp:
			1: Regents.emit(self,key,a,b,power)
			2: Wardens.emit(self,key,a,b,power)
			3: Coast.emit(self,key,a,b,power)
			4: FoeFx.emit(self,key,a,b,power)
			5: Link.emit(self,key,a,b,power)
			6: Boost.emit(self,key,a,b,power)
			7: Device.emit(self,key,a,b,power,rank)
			8: Energy.emit(self,key,a,b,power,rank)
			9: Kinetic.emit(self,key,a,b,power,rank)
		return
	if key=="phase" and World.Encounter.is_boss(boss):
		_pulse("unseal",a+Vector3.UP*World.HIT_Y[boss],b,0.284,power)
	if (key=="arrival" or key=="phase") and Regents.COURT.has(boss):
		Regents.emit(self,Regents.COURT[boss][0],a,b,0.0 if key=="arrival" else power)
		return
	match key:
		"round","rail","salvo":
			var jade := key == "rail"
			_pulse(key,a,b,0.209 if jade else 0.108,power,rank)
			_illuminate(a,JADE if jade else FLAME,3.4 if jade else 2.1,2.95)
			_sparks(a,a.direction_to(b)*1.34,7 if jade else 4,5.59,JADE if jade else HONEY)
			if jade:
				shake = maxf(shake,0.047)
			elif key=="round":
				_eject(a,b)
		"hit","critical":
			var crit := key == "critical"
			var force := 0.38 + 0.24 * smoothstep(4.0,33.0,power)
			var surface := World.Build.impact(source)
			var tint := HONEY
			if surface==Impact.CINDER:
				tint = FLAME.lerp(HONEY,0.29)
			elif surface!=Impact.BRASS:
				var tone: Color = World.Build.TONES[source]
				tint = Color(tone.srgb_to_linear(),0.69)
			_sparks(a,b*0.64,7 if crit else 4,6.8 if crit else 5.7,tint)
			var hit := _pulse("impact",a,b,0.233 if crit else 0.131,force*(1.48 if crit else 1.0),int(crit))
			if hit:
				hit.surface = surface
				hit.ink = tint
		"break":
			var is_boss := World.Encounter.is_elite(int(power))
			var paint: Color = FRAGMENTS[int(power)]
			streak = streak+1 if clock-last_break<0.49 else 1
			last_break = clock
			# Carry fragments along the finishing blow. The next colour is
			# the destroyed chassis, not another generic orange explosion.
			var kick := b*(2.81+0.21*mini(streak,6))
			FoeFx.fracture(self,int(power),a,kick,paint,is_boss)
			_spray(a,b*0.85,25 if is_boss else 6,HONEY)
			if not is_boss and streak%3==0:
				_pulse("chainbreak",a,b,0.285,minf(1.6,0.83+0.036*streak))
				_sparks(a,b*1.39,8,9.0,WHITE)
			_illuminate(a,FLAME,3 if is_boss else 0.9,2.35)
			if is_boss:
				_pulse("burst",a,b,0.723,3.8,Form.PYRE)
				shake = 0.19
				_pulse("nova",a,b,1.04,7.0 if World.Encounter.is_boss(int(power)) else 4.0)
				if Regents.COURT.has(int(power)):
					Regents.emit(self,Regents.COURT[int(power)][1],a,b,power)
				elif World.Encounter.is_boss(int(power)):
					_pulse("sunbreak",a,b,1.12,9.5)
					_illuminate(a,FLAME,7.0,10.0)
				_sparks(a,b,63,16.0,HONEY)
				_spray(a,Vector3.UP*4,27,Color(0.16,0.07,0.12,0),true)
		"burst","slam":
			_pulse(key,a,b,(0.589 if echo else 0.651) if key=="burst" else 0.345,power,CROWNS.get(source,Form.FLUE))
			pulses.back().trigger = int(echo)
			_illuminate(a,FLAME,5.2,4.35)
			_sparks(a,Vector3.ZERO,18,10.0,FLAME)
			_spray(a,Vector3.UP,9,HONEY)
			_spray(a,Vector3.UP,9,MIST,true)
			shake = maxf(shake,0.12 if key == "slam" else 0.078)
		"hurt":
			shake = 0.163
			_spray(a+Vector3.UP*0.7,Vector3.UP,9,RED)
		"pickup":
			_spray(a+Vector3.UP*0.42,Vector3.UP,3,JADE)
			_pulse("pickup",a,b,0.22,0.57)
		"laser","frost","arc","chain","gravity","scatter","blade","mortar":
			var tone: Color = TONE[key]
			var life: float = power if key=="mortar" else DURATION[key]
			_pulse(key,a,b,life,power,rank)
			if key!="chain":
				_illuminate(a,tone,2.45,2.92)
				_sparks(a,a.direction_to(b),8 if key!="laser" else 3,6.4,tone)
			if key in ["frost","gravity","arc"]:
				_illuminate(b,tone,3.1,3.25)
			if key=="scatter":
				shake = maxf(shake,0.068)
				_eject(a,b,true)
			elif key=="mortar":
				_eject(a,b)
		"vortex":
			_sparks(a,Vector3.UP,6,3.0,VIOLET)
		"spin":
			_pulse(key,a,b,0.092,power)
		"edict":
			_pulse(key,a,b,0.30,power)
			_sparks(b,Vector3.ZERO,16,8.0,RED)
			shake = maxf(shake,0.1)
		"call":
			_pulse("bell",a,b,0.43,power)
		"arrival","phase":
			_pulse("nova",a,b,1.16,5.5+power*0.09)
			_pulse("corona",a,b,1.07 if key=="arrival" else 0.87,0.0 if key=="arrival" else power)
			_illuminate(a,HONEY,6.3,7.2)
			_sparks(a,Vector3.UP,54,10.0,HONEY)
			shake = maxf(shake,0.18)
		"zap":
			_sparks(a,a.direction_to(b),4,4.7,RED)
		"lion":
			shake = 0.20
			_spray(a,Vector3.UP,34,HONEY,true)

func _cube(pos: Vector3, size: Vector3, color: Color, axes := Basis.IDENTITY) -> void:
	if count == MAX_CUBES:
		return
	batch.set_instance_transform(count,Transform3D(axes.scaled_local(size),pos))
	batch.set_instance_color(count,color)
	count += 1

func _light(p: Vector3, axes: Basis, size: Vector2, color: Color, energy: float, shape: Profile, phase := 0.0, inner := 0.0) -> void:
	if glints >= MAX_LIGHTS or energy <= 0.01:
		return
	# Leave transparent bleed around the pressure front at its full radius.
	if shape==Profile.BLAST: size *= 1.17
	var plane := axes.scaled_local(Vector3(size.x,size.y,1))
	var xf := Transform3D(plane,p)
	var col := Color(color,energy)
	var custom := Color(float(shape),phase,float(color==RED),inner)
	if shape <= Profile.EDGE:
		glow.set_instance_transform(glints_core,xf)
		glow.set_instance_color(glints_core,col)
		glow.set_instance_custom_data(glints_core,custom)
		glints_core += 1
	elif shape <= Profile.STITCH:
		if glints_tech >= MAX_LIGHTS_TECH:
			return
		glow_tech.set_instance_transform(glints_tech,xf)
		glow_tech.set_instance_color(glints_tech,col)
		glow_tech.set_instance_custom_data(glints_tech,custom)
		glints_tech += 1
	else:
		if glints_district >= MAX_LIGHTS_DISTRICT:
			return
		glow_district.set_instance_transform(glints_district,xf)
		glow_district.set_instance_color(glints_district,col)
		glow_district.set_instance_custom_data(glints_district,custom)
		glints_district += 1
	glints += 1

func _pool_light(p: Vector3, size: float, c: Color, energy: float) -> void:
	var floor_at := Vector3(p.x,0.018,p.z)
	_light(floor_at,GROUND,Vector2(size,size*1.24),c,energy,Profile.LIGHT_POOL)

static func _align_z_scaled(dir: Vector3, width: float, span: float) -> Basis:
	var x: Vector3
	if absf(dir.x) < 0.9:
		x = Vector3(0.0,dir.z,-dir.y).normalized()
	else:
		x = Vector3(-dir.z,0.0,dir.x).normalized()
	var y := dir.cross(x)
	return Basis(x*width,y*width,dir*span)

func _line(p: Vector3, target: Vector3, width: float, color: Color) -> void:
	if count == MAX_CUBES:
		return
	var d := target-p
	var d2 := d.length_squared()
	if d2<0.00001:
		return
	var span := sqrt(d2)
	var dir := d/span
	batch.set_instance_transform(count,Transform3D(_align_z_scaled(dir,width,span),(p+target)*0.5))
	batch.set_instance_color(count,color)
	count += 1

func _ring(p: Vector3, radius: float, color: Color, thick: float, pieces: int) -> void:
	if not ring_frames.has(pieces):
		var frames: Array[Basis] = []
		for i in pieces:
			frames.append(Basis(Vector3.UP,TAU*i/pieces))
		ring_frames[pieces] = frames
	var dimensions := Vector3(5.65*radius/pieces,0.054,thick)
	for rot: Basis in ring_frames[pieces]:
		_cube(p + rot.z*radius,dimensions,color,rot)

func _shot_axes(direction: Vector3) -> Basis:
	var projected := direction-face.z*direction.dot(face.z)
	if projected.length_squared()<0.0001:
		return face
	var x := projected.normalized()
	return Basis(x,face.z.cross(x),face.z)

func _muzzle(q: Pulse, t: float, dir: Vector3, tint: Color) -> void:
	# A frozen frame must never extend a muzzle flame over a whole vortex.
	var age := t*q.full
	var life := 0.106+0.008*q.rank
	if age>=life:
		return
	var gain := 1.0-smoothstep(0.022,life,age)
	var radius := (1.0+0.118*q.rank)*sqrt(gain)
	if q.kind=="scatter":
		radius *= 1.34
	var mouth := q.a
	var gun: Node3D
	if q.mount:
		# Older pulse keeps its trajectory. Only the latest discharge
		# on each receiver can light its barrel.
		if q.trigger!=q.mount.ignition: return
		gun = rigs.get(q.mount)
		if not is_instance_valid(gun): return
		mouth = gun.firing_tip()
		dir = gun.global_basis.z.normalized()
	var shape := Vector2(1.34,1.225) if q.kind in ["rail","laser","arc","salvo","frost"] else Vector2(1.722,1.372)
	_light(mouth+dir*0.086,_shot_axes(dir),shape*radius,tint,gain,Profile.MUZZLE)
	Gunfire.flash(self,q,gun,mouth,dir,tint,age,gain,radius)

func _discharge(q: Pulse, t: float) -> void:
	var delta := q.b-q.a
	var span := delta.length()
	if span < 0.004:
		return
	var dir := delta/span
	var rail := q.kind == "rail"
	var tint := JADE if rail else FLAME
	var fade := 1.0-t
	var amp := (1.0+0.094*q.power)*sqrt(fade)
	var mouth := q.a+dir*0.055
	_muzzle(q,t,dir,tint)
	_pool_light(mouth,2.05,tint,fade*0.31)
	if rail:
		Gunfire.rail(self,q,t,dir,span)
		# Orient the sheet along the real 3D shot so a model in front still
		# hides the beam. Derive its width axis from the camera to avoid twist.
		var flank := face.z.cross(dir).normalized()
		if flank.is_zero_approx():
			flank = face.y
		var frame := Basis(dir,flank,dir.cross(flank))
		_light(q.a.lerp(q.b,0.5),frame,Vector2(span,1.11+0.21*q.power),JADE,
			1.0-smoothstep(0.09,1.0,t),Profile.CAPACITOR,t)
		if q.rank>0:
			# The parallel wakes bracket the upgraded hit lane, both
			# measured from the same ground-space direction as the shot.
			var offset := dir.cross(Vector3.UP).normalized()*(0.14+0.09*q.rank)
			for sign_x in [-1,1]:
				var edge: Vector3 = offset*sign_x
				_ribbon(q.a+edge,q.b+edge,JADE,0.43,fade*0.51,t)
			if q.rank==2:
				for i in 6:
					var center := q.a.lerp(q.b,(i+0.43+t*0.53)/6.0)
					var wing := offset*(1.57+0.78*t)
					_line(center-wing-dir*0.36,center-offset*0.77,0.066*fade,JADE)
					_line(center+wing-dir*0.36,center+offset*0.77,0.066*fade,JADE)
		# Small chips drift out of the beam as its energy dissipates.
		for i in (4 if low else 9):
			var u := (i+0.201+t*0.671)/(4.0 if low else 9.0)
			var offset := sin(4.5*i+0.51)*(0.078+0.32*t)
			var at := q.a.lerp(q.b,u)+flank*offset
			_cube(at,Vector3.ONE*0.094*amp,JADE,frame)
		for i in 8:
			var a := TAU*i/8+t*0.649
			var normal := flank.rotated(dir,a)
			var at := mouth+normal*(0.14+0.497*t)+dir*t*(0.81+0.31*(i%3))
			var end := at+(dir*(0.256+0.082*(i%3))+normal*(0.143+0.216*t))*amp
			brush.stroke(Mark.GLASS,at,end,0.068*amp,JADE,fade,t)
	elif q.kind == "round":
		# Successive slugs retract at impact instead of overshooting the target.
		var axes := _shot_axes(dir)
		for i in 3:
			var u := t*1.57+0.051-i*0.253
			if u <= 0.0 or u >= 1.0:
				continue
			var head := q.a+delta*u
			var tail := head-dir*minf(0.43-0.051*i+q.rank*0.12,span*u)
			_line(tail,head,0.095-i*0.009+q.rank*0.019,HONEY)
			_line(head.lerp(tail,0.32),head,0.102-i*0.008+q.rank*0.018,WHITE)
			var wake := minf(span*u,1.24+q.rank*0.295)
			_light(head-dir*wake*0.41,axes,Vector2(wake,0.889),FLAME,0.91,Profile.SLUG)
			if q.rank==2:
				var wing := axes.y*0.112
				_line(head.lerp(tail,0.49)+wing,tail-dir*0.34,0.041,FLAME)
				_line(head.lerp(tail,0.49)-wing,tail-dir*0.34,0.041,FLAME)
	elif q.kind=="salvo":
		for i in 2+q.rank*2:
			var away := face.x.rotated(dir,TAU*i/(2+q.rank*2))
			var jet := mouth-dir*(0.21+t*0.63)+away*(0.21+t*0.21)
			_line(jet,jet-dir*0.48*fade,0.104*fade,HONEY)

func _blast(q: Pulse, t: float) -> void:
	var base := Vector3(q.a.x,0.03,q.a.z)
	var slam := q.kind=="slam"
	var tint := RED if slam else FLAME
	# Damage range and timing of the ground signal stay independent of smoke.
	var u := t if slam else minf(1.0,t*q.full/(0.52 if q.rank==Form.PYRE else 0.425))
	var fade := 1.0-u
	_light(base,GROUND,Vector2.ONE*(q.power*2.0),tint,1.0-smoothstep(0.12,1,u),Profile.BLAST,u)
	_light(q.a,face,Vector2.ONE*(3.38+u*1.93),tint,fade*fade*(1.0 if slam else 0.47),Profile.FLASH)
	if slam: return
	var echo := q.trigger!=0
	var size := minf(q.power*0.78,2.41)*(0.73 if echo else 1.0)
	var at := q.a+Vector3.UP*maxf(0.0,0.35-q.a.y)
	fire.crown(at,face,size,t,q.rank,echo)
	if u<0.59:
		var fan := q.rank in [Form.LOTUS,Form.SQUIB]
		for i in 12:
			var a := i*2.39996
			var radius := q.power*(0.269+0.934*u)*(0.91+0.139*sin(a*3.0))
			var away := Vector3(cos(a),0,sin(a))
			if fan: away *= Vector3(1.27,1.0,0.71)
			var tip := at+away*radius+Vector3.UP*u*(0.739+(1.07 if fan else 3.97)*absf(sin(i*0.7)))
			var tail := tip-at.direction_to(tip)*q.power*(0.311+0.133*sin(a))*fade
			brush.stroke(Mark.SPARK,tail,tip,0.194*fade,HONEY,fade+0.266,t,0.366*sin(a))
			_light(tip,face,Vector2.ONE*0.863,FLAME,fade*0.59,Profile.HALO)
			if not low and i<8:
				_light(at.lerp(tip,0.577),face,Vector2.ONE*1.59,FLAME,fade*fade*0.28,Profile.HALO)

func _ribbon(a: Vector3, b: Vector3, color: Color, width: float, gain: float, phase: float) -> void:
	var d := a.direction_to(b)
	var cross := face.z.cross(d).normalized()
	if cross.is_zero_approx():
		return
	var axes := Basis(d,cross,d.cross(cross))
	_light(a.lerp(b,0.5),axes,Vector2(a.distance_to(b),width),color,gain,Profile.RAIL,phase)

func _special(q: Pulse, t: float) -> void:
	var f := 1.0-t
	var dir := q.a.direction_to(q.b)
	var base := Vector3(q.b.x,0.035,q.b.z)
	var space := smoothstep(1.4,5.0,hero.distance_to(base))
	var gain := f*(0.54+0.46*space)
	if q.kind!="chain" and TONE.has(q.kind):
		_muzzle(q,t,dir,TONE[q.kind])
	match q.kind:
		"laser":
			Gunfire.laser(self,q,t,dir)
			_ribbon(q.a,q.b,LASER,1.0+q.power*0.68,sqrt(gain),t)
			if q.rank>0:
				var across := face.z.cross(dir).normalized()
				for i in q.rank+1:
					var u := (i+t)/(q.rank+1)
					var p := q.a.lerp(q.b,u)
					var iris := across*(0.19+0.18*q.power)
					for side: int in [-1,1]:
						brush.stroke(Mark.GLASS,p,p+iris*side-dir*0.183,0.114,LASER,f,t)
				if q.rank==2:
					var fork := across*(0.22+0.08*q.power)
					_ribbon(q.a+fork,q.b,LASER,0.43,gain*0.63,t)
					_ribbon(q.a-fork,q.b,LASER,0.43,gain*0.63,t)
			_light(q.b,face,Vector2.ONE*(1.35+q.power),LASER,gain*(0.42 if q.b.y>1.45 else 1.0),Profile.FLASH)
			_pool_light(q.b,2.75,LASER,0.41*gain)
		"arc","chain":
			var last := q.a
			var steps := clampi(ceili(q.a.distance_to(q.b)*2.4),5,25)
			var side := face.z.cross(dir).normalized()
			var arc_width := (0.057+0.009*q.power)*sqrt(f)
			var arc_color := VIOLET.lerp(WHITE,0.54)
			for i in range(1,steps+1):
				var u := float(i)/steps
				var jitter := (sin(71.0*i+11.0*q.a.z+floorf(t*3.4)*1.5)+0.47*sin(9.7*i))*0.235
				var at := q.a.lerp(q.b,u)+side*jitter*sin(PI*u)
				_line(last,at,arc_width,arc_color)
				_ribbon(last,at,VIOLET,0.96,gain*0.7,t)
				if i%5==2 and i<steps-1:
					var splay := side*(1.0 if i%2 else -1.0)*(0.38+0.103*q.rank+absf(jitter))
					var elbow := at+splay*0.66+dir*(0.16+jitter)
					var joint := at+splay*(0.57+jitter)+dir*0.45
					var tip := at+splay+dir*(0.82+0.61*jitter)
					_line(at,elbow,0.053*f,arc_color)
					_line(elbow,joint,0.048*f,VIOLET)
					_line(joint,tip,0.032*f,arc_color)
					if q.rank==2 and q.kind=="arc":
						_line(elbow,elbow+splay*(0.41+jitter)-dir*0.26,0.036*f,VIOLET)
						_ribbon(at,elbow,VIOLET,0.62,gain*0.61,t)
						_ribbon(joint,tip,VIOLET,0.43,gain*0.51,t)
				last = at
			_light(q.b,face,Vector2.ONE*1.88,VIOLET,gain,Profile.FLASH)
		"gravity":
			if t<0.16:
				_ribbon(q.a,q.b,VIOLET,1.25,gain,t*6.0)
			var inhale := 1.0-smoothstep(0.084,0.371,t)
			if inhale>0.0:
				for side: int in [-1,1]:
					var whirl := 0.47*side+t*3.35
					var radius := (1.49+q.rank*0.217)*(1.0-t*2.21)
					var place := q.a+dir*0.317
					brush.stamp(Mark.WHORL,place,face,radius,radius,VIOLET,inhale,whirl,side*0.071)
					var orbit := (face.x*sin(whirl*5.731)+face.y*cos(whirl*5.731))*radius*0.42
					brush.stamp(Mark.GLASS,place+orbit,face,0.209,0.294,Gunfire.ORCHID,inhale)
			_light(base,GROUND,Vector2.ONE*q.power*2,VIOLET,(0.52+space*0.44)*smoothstep(0.0,0.05,t)*minf(1.0,f*6),Profile.WHIRL,t*3)
			if q.rank>0:
				# Pulses follow the five 0.2 s hits of a real vortex.
				var pulse := fposmod(t*q.full,0.2)*5
				var eye := base+Vector3.UP*0.327
				_cube(eye,Vector3.ONE*(0.36+0.27*pow(1.0-pulse,2))*minf(1,f*4),INK,Basis(Vector3.UP,clock*4))
				if q.rank==2:
					_light(base,GROUND,Vector2.ONE*q.power*1.45,VIOLET,gain*0.48,Profile.BLAST,pulse)
			for i in 17:
				var u := fposmod(t*1.7+i*0.13,1)
				var rot := Basis(Vector3.UP,i*2.39-t*8.0)
				var at := base+rot.z*q.power*(1.0-u)*0.82+Vector3.UP*(0.08+u*u*0.83)
				_cube(at,Vector3(0.28,0.061,0.09)*sin(PI*u),VIOLET.lerp(WHITE,0.32),rot)
		"frost":
			_ribbon(q.a,q.b,FROST,1.15,maxf(0,1-5*t),t*4.0)
			if t<0.38:
				var frame := _shot_axes(dir)
				for i in 3+2*q.rank:
					var u := t*4.1-i*0.083
					if u<=0.0 or u>=1.0:
						continue
					var wing := (1.0 if i%2 else -1.0)*(0.23+0.078*i) if i>0 else 0.0
					var p := q.a.lerp(q.b,u)+frame.y*wing*sin(PI*u)
					var size := Vector2(1.61,0.67) if i==0 else Vector2(0.86,0.33)
					_light(p,frame*Basis(Vector3.BACK,wing*cos(PI*u)),size,FROST,gain,Profile.CRYSTAL)
			_light(base,GROUND,Vector2.ONE*q.power*2,FROST,gain,Profile.BLAST,t)
			if q.rank>0:
				for i in 6:
					var axis := Basis(Vector3.UP,TAU*i/6.0)
					var reach := q.power*smoothstep(0.0,0.26,t)
					var tip := base+axis.z*reach*0.91
					_line(base,tip,0.057*f,FROST)
					if q.rank==2:
						var stem := base.lerp(tip,0.59)
						_line(stem,stem+(axis.z+axis.x)*0.423,0.063*f,FROST)
						_line(stem,stem+(axis.z-axis.x)*0.423,0.063*f,FROST)
			for i in 12:
				var rot := Basis(Vector3.UP,i*2.399)*Basis(Vector3.RIGHT,0.31)
				var span := 0.45+0.55*absf(sin(19.0*i))
				var h := span*minf(1.0,t*8.0)*sqrt(f)*(0.65+space*0.85)
				var at := base+rot.z*(q.power*span*0.8)
				at.y = h*0.46
				_cube(at,Vector3(0.17,h,0.21),FROST,rot)
				_cube(at+rot.y*h*0.46,Vector3(0.09,h*0.36,0.12),FROST.lerp(WHITE,0.58),rot)
				if i%2==0 and h>0.032:
					_light(at+rot.y*h*0.51,_shot_axes(rot.y+rot.z*0.51),Vector2(0.94,0.42)*h,FROST,gain,Profile.CRYSTAL)
		"mortar":
			var at := q.a.lerp(q.b,t)+Vector3.UP*12.8*t*f
			Gunfire.mortar(self,q,t,at)
			var hot := Basis(Vector3.UP,8*t)*Basis(Vector3.RIGHT,4.08*t)
			if s_count<MAX_IN_FLIGHT:
				shells.set_instance_transform(s_count,Transform3D(hot.scaled_local(Vector3.ONE*(1.0+q.rank*0.114)),at))
				s_count+=1
			else:
				_cube(at,Vector3.ONE*0.41,HONEY,hot)
			_light(at-face.z*0.348,face,Vector2.ONE*2.1,FLAME,0.91,Profile.FLASH)
			_ring(base,0.62-0.26*t,HONEY,0.042,12)
			for i in q.rank:
				var pose := Basis(Vector3.UP,8*t+i*PI/2)*Basis(Vector3.RIGHT,0.64+i*0.71)
				brush.lens(at,pose.z,0.39+0.06*i,HONEY,0.858,t,0.18)
			for i in 4:
				var u := maxf(t-i*0.053,0)
				_light(q.a.lerp(q.b,u)+Vector3.UP*12.8*u*(1-u),face,Vector2.ONE*(1.15-i*0.14),FLAME,0.66-i*0.11,Profile.HALO)
		"scatter":
			var angle := deg_to_rad(26+5*q.power)
			var n := 7+2*int(q.power)
			for i in n:
				var end := q.a+(q.b-q.a).rotated(Vector3.UP,lerpf(-angle,angle,float(i)/(n-1)))
				var spread := 0.5+0.5*sin(i*2.395)
				var tip := q.a.lerp(end,minf(1,t*(1.09+0.37*spread)))
				var tail := q.a.lerp(tip,t*0.92+0.15*spread*f)
				var aim := q.a.direction_to(end)
				var span := tail.distance_to(tip)
				var tip_length := minf(span,1.731+0.444*spread)
				var bright := 0.791+0.179*spread
				var taper := 1.0-smoothstep(0.66,1.0,t)
				var red := Color(0.99,0.065,0.009,0.686)
				var primary := roundi((n-1)*roundf(i*4.0/(n-1))/4.0)==i
				brush.stroke(Mark.THREAD,tail,tip-aim*tip_length*(0.37 if primary else 0.23),0.081*taper,red,taper,t)
				if primary:
					var curl := (float(i)/(n-1)-0.5)*1.42
					brush.stroke(Mark.FEATHER,tip-aim*tip_length,tip,0.534*bright*taper,HONEY,0.983*taper,t,curl)
				else:
					brush.stroke(Mark.GLASS,tip-aim*tip_length*0.59,tip,0.173*taper,HONEY,0.824*taper)
				_light(tip,face,Vector2.ONE*1.04,HONEY,gain*0.591,Profile.HALO)
				if q.rank>0:
					var edge := q.a.direction_to(end)
					var flare := edge.cross(Vector3.UP)*(0.054+0.026*spread)
					var tail_end := tip-edge*(0.21+0.19*spread)
					brush.stroke(Mark.GLASS,tail_end+flare*2.82,tip,0.09*taper,WHITE,taper)
					if q.rank==2:
						brush.stroke(Mark.GLASS,tail_end-flare*2.82,tip,0.076*taper,HONEY,taper)
		"spin":
			_line(q.a,q.b,0.146*f,JADE_BLADE)
			# Guarantee a visible blade on the first render even below 30 Hz.
			if q.life>=q.full-FIRST_FRAME and disc_heads.get(q.b)==q:
				var r := 0.46+0.06*q.power
				var spin := clock*(26.0+q.power*2.0)
				var rolling := Basis(Vector3.UP,spin)*Basis(Vector3.RIGHT,0.118*sin(spin*0.26))
				if discs < MAX_PULSES:
					cutters.set_instance_transform(discs,Transform3D(rolling.scaled(Vector3.ONE*(r/0.55)),q.b))
					discs += 1
				if q.power>=2:
					for i in 5:
						var rot := Basis(Vector3.UP,spin+TAU*i/5)
						var edge := q.b+rot.z*r
						_line(edge,edge-rot.z*r*0.73,0.093,JADE_BLADE)
				_light(q.b,face,Vector2.ONE*1.88,JADE,gain*0.57,Profile.HALO)
				var heading := q.a.direction_to(q.b)
				if heading.length_squared()>0.0001:
					var flank := Vector3.UP.cross(heading).normalized()
					if not flank.is_zero_approx():
						var plane := Basis(heading,flank,heading.cross(flank))
						var center := q.b+Vector3.UP*0.088
						brush.stamp(Mark.MOON,center,plane,r*2.827,r*2.914,LIME,0.972,t)
						for hand: int in [-1,1]:
							var end := center+flank*r*hand*0.661
							brush.stroke(Mark.GLASS,end-heading*1.36*gain,end,0.098,Gunfire.MIRROR,0.759*gain)
				_light(q.b+Vector3.UP*0.07,GROUND,Vector2.ONE*r*4.72,JADE,gain,Profile.CRESCENT,fposmod(clock*1.72,1.0))
		"edict":
			_ribbon(q.a+Vector3.UP*0.4,q.b+Vector3.UP*0.4,RED,3.7*q.power,f,t)
			_line(q.a+Vector3.UP*0.2,q.b+Vector3.UP*0.2,0.21*f,HONEY)
		"chainbreak":
			# Echo the square-cornered brass seal on a third quick kill.
			var center := q.a+Vector3.UP*(0.19+0.87*t)
			for i in 4:
				var axis := face*Basis(Vector3.BACK,i*PI/2+PI/4)
				var tip := center+axis.y*q.power*(0.22+0.56*t)
				_line(tip,tip+(axis.x-axis.y)*0.27*f,0.084*f,HONEY)
				_line(tip,tip-(axis.x+axis.y)*0.27*f,0.084*f,HONEY)
		"corona":
			# Bronze rods land in sequence, split, then collapse inwards.
			for i in 24:
				var phase := i*TAU/24.0
				var axis := Basis(Vector3.UP,phase+0.32*t)
				var h := 0.68+0.63*absf(cos(phase*4.0))
				var p := q.a+axis.z*(3.69+2.45*(f if q.power>1.0 else t))
				p.y = 0.118+h*0.67*sin(t*PI)+2.67*f*f
				if q.power==1.0:
					p.x += signf(axis.z.x)*1.63*t
				_cube(p,Vector3(0.124,h,0.142)*sin(t*PI),HONEY,axis)
				_pool_light(p,1.92,FLAME,gain*0.45)
		"sunbreak":
			var foot := Vector3(q.a.x,0.055,q.a.z)
			for arc in 3:
				var u := clampf((t-arc*0.107)*1.37,0,1)
				if u>0 and u<1:
					var span := q.power-1.18*arc
					var rad := span*(1.0-(1.0-u)*(1.0-u))
					var center := foot+Vector3.UP*(arc*0.29+1.07*u)
					_light(center,GROUND,Vector2.ONE*span*2,HONEY,(1.0-u)*1.24,Profile.BLAST,u)
					_ring(center,rad,HONEY.lerp(WHITE,0.5*u),0.155*(1.0-u),72)
			for side in [-1.0,1.0]:
				for i in 19:
					var edge := Vector3(side,0.29+0.43*absf(sin(i*4.3)),-0.27+0.41*sin(i)).normalized()
					var distance := (1.6+t*(5.9+7.6*absf(sin(0.2+i))))*(0.65+0.47*absf(cos(7*i)))
					var a := q.a+edge*distance+Vector3.DOWN*(5.2*t*t)
					_line(a,a+edge*f*(1.24 if i%3==0 else 0.58),0.21*f,HONEY.lerp(WHITE,0.36))
					_light(a,face,Vector2.ONE*1.98*f,FLAME,0.75*f,Profile.HALO)
		"nova","bell":
			var color := HONEY if q.kind=="nova" else VIOLET
			_light(q.a+Vector3.UP*0.12,GROUND,Vector2.ONE*q.power*2.0,color,f,Profile.BLAST,t)
			if q.kind == "nova":
				for i in 21:
					var rot := Basis(Vector3.UP,i*TAU/21+0.32*t)
					var p := q.a+rot.z*(q.power*(1.0-f*f))+Vector3.UP*(0.24+1.08*absf(sin(i*4.1)))*f
					_cube(p,Vector3(0.12,0.16,1.14)*f,HONEY,rot)
					_light(p,face,Vector2.ONE*2.1,FLAME,f,Profile.HALO)

func _draw_pulse(q: Pulse) -> void:
	var t := 1.0-q.life/q.full
	if q.group != 0:
		match q.group:
			1: Regents.draw(self,q,t)
			2: Wardens.draw(self,q,t)
			3: Coast.draw(self,q,t)
			4: FoeFx.draw(self,q,t)
			5: Link.draw(self,q,t)
			6: Boost.draw(self,q,t)
			7: Device.draw(self,q,t)
			8: Energy.draw(self,q,t)
			9: Kinetic.draw(self,q,t)
		return
	match q.kind:
		"unseal":
			Regents.ward(self,q.a,t)
		"impact":
			# Put the spark on the visible hide, not inside the enemy's hull.
			var at := q.a+face.z*(1.76 if q.a.y>1.4 else 0.588)-q.b*minf(0.59,q.a.y*0.32)
			var radius := q.power*(1.0-t)*(0.39 if q.a.y>1.4 else (0.92 if q.rank else 0.773))
			var frame := _shot_axes(q.b)
			var tint := q.ink
			_light(at,frame,Vector2(5.68,3.89)*radius,tint,1.0-t,Profile.MUZZLE)
			fire.splinters(at,frame,q.power*(1.37 if q.a.y>1.4 else 1.67),t,q.surface,tint)
			if q.rank:
				fire.crack(at,frame,q.power*(0.78 if q.a.y>1.4 else 1.09),t)
				var slash := (frame.x+frame.y*0.57)*radius
				_line(at-slash,at+slash,0.096*(1.0-t),WHITE)
				_line(at-frame.y*radius*0.69,at+frame.y*radius*0.69,0.079*(1.0-t),HONEY)
			_pool_light(q.a,q.power*4.3,tint,0.28*(1.0-t))
		"round","rail","salvo":
			_discharge(q,t)
		"burst","slam":
			_blast(q,t)
		"pickup":
			_pool_light(q.a,1.65+0.91*t,JADE,q.power*(1.0-t))
		_:
			_special(q,t)

func _cells(w: World) -> void:
	var limit := mini(w.cells.size(),MAX_CELLS)
	for i in limit:
		var c := w.cells[i]
		var phase := c.age*6.0
		var rise := sin(phase)
		var pos := c.p+Vector3.UP*(0.473+0.095*rise+0.22*(cell_scale-1.0))
		# Let the hit flash peak before the pickup unfolds in the same spot.
		var size := (1.08 if c.amount>1 else 0.965)*(0.40+0.60*smoothstep(0.0,0.13,c.age))
		var spin := Basis(Vector3.UP,sin(phase*0.48)*(0.208 if touch_mode else 0.391))
		var orientation := face*spin*Basis(Vector3.RIGHT,0.312+rise*0.045)
		pickups.set_instance_transform(i,Transform3D(orientation.scaled_local(Vector3.ONE*(size*cell_scale)),pos))
		_light(pos,face,Vector2.ONE*size*1.28*lerpf(1.0,cell_scale,0.52),JADE,0.286+rise*0.064,Profile.HALO)
	pickups.visible_instance_count = limit

func _projectile(o: World.Orb) -> void:
	var d := o.v.normalized()
	if o.hostile:
		var size := 0.358 if o.big else 0.32
		var ox := o.p.x
		var oy := o.p.y
		var oz := o.p.z
		var hdx := ox-hero.x
		var hdy := oy-hero.y
		var hdz := oz-hero.z
		if hdx*hdx+hdy*hdy+hdz*hdz<64.0 and count+2<=MAX_CUBES:
			batch.set_instance_transform(count,Transform3D(PLATE_INK,Vector3(ox,0.075,oz)))
			batch.set_instance_color(count,INK)
			count += 1
			batch.set_instance_transform(count,Transform3D(PLATE_RED,Vector3(ox,0.11,oz)))
			batch.set_instance_color(count,RED)
			count += 1
		if o.source>=World.Encounter.Kind.FOUNDRY:
			Regents.shot(self,o,d)
		elif o.source>=World.Encounter.Kind.BARGE:
			Wardens.shot(self,o,d)
		elif o.source==World.Encounter.Kind.RAY:
			var side := d.cross(Vector3.UP)
			for s in [-1,1]:
				var tip := o.p+d*0.142
				_line(tip,tip-d*0.433+side*s*0.403,0.124,HONEY if o.recalled else FROST)
			if not o.recalled and o.turn.distance_squared_to(o.p)<9.0:
				_ring(o.turn+Vector3.UP*0.074,0.354,RED,0.064,8)
		if o.source==World.Encounter.FINAL:
			var side := d.cross(Vector3.UP)
			for sign_x in [-1,1]:
				_line(o.p-d*0.12,o.p-d*0.81+side*sign_x*0.19,0.085,HONEY)
		# The combat camera is orthographic. Lift the head along the view ray
		# so even a wing or a six-gun volley cannot swallow an incoming shot.
		# Its origin in screen space, shadow and all hit tests stay unchanged.
		var head := o.p+face.z*8.0
		if dart_count<darts.instance_count:
			var scale := dart_scale*(1.16 if o.big else 1.0)
			darts.set_instance_transform(dart_count,Transform3D(_shot_axes(d).scaled_local(Vector3.ONE*scale),head))
			dart_count += 1
		else:
			_cube(head,Vector3.ONE*size,RED)
			_cube(head+face.z*0.182,Vector3.ONE*size*0.53,WHITE)
		if count<MAX_CUBES:
			batch.set_instance_transform(count,Transform3D(_align_z_scaled(d,0.134,0.64),o.p-d*0.32))
			batch.set_instance_color(count,RED)
			count += 1
		if glints+2<=MAX_LIGHTS:
			glow.set_instance_transform(glints_core,Transform3D(face.scaled_local(Vector3(1.68,1.68,1.0)),o.p))
			glow.set_instance_color(glints_core,ORB_HALO_COL)
			glow.set_instance_custom_data(glints_core,ORB_HALO_CUST)
			glints_core += 1
			glow.set_instance_transform(glints_core,Transform3D(ORB_POOL_BASIS,Vector3(ox,0.018,oz)))
			glow.set_instance_color(glints_core,ORB_POOL_COL)
			glow.set_instance_custom_data(glints_core,ORB_POOL_CUST)
			glints_core += 1
			glints += 2
		else:
			_light(o.p,face,Vector2.ONE*1.68,RED,0.81,Profile.HALO)
			_pool_light(o.p,1.18,RED,0.62)
	else:
		var rocket := o.visible_position()
		Gunfire.rocket(self,rocket,d,o.time)
		if m_count<MAX_IN_FLIGHT:
			var roll := Basis(Vector3.BACK,o.time*8.862)
			var frame := Basis(Quaternion(Vector3.BACK,d)) if not d.is_zero_approx() else Basis.IDENTITY
			missiles.set_instance_transform(m_count,Transform3D(frame*roll,rocket))
			m_count+=1
		else:
			_line(rocket-d*0.24,rocket+d*0.27,0.238,FLAME)
		_line(rocket-d*(0.92+0.131*sin(o.time*74)),rocket-d*0.32,0.118,FLAME)
		_line(rocket-d*0.569,rocket-d*0.32,0.157,WHITE)
		_light(rocket-d*0.455,face,Vector2.ONE*1.35,FLAME,0.758,Profile.FLASH)
		_pool_light(rocket,1.92,FLAME,0.269)

func _particles(w: World, dt: float) -> void:
	dust -= dt
	if dust <= 0 and dt > 0:
		dust = 0.041
		for orb in w.orbs:
			if not orb.hostile:
				var trail := orb.visible_position()-orb.v.normalized()*0.68
				_debris(trail,Vector3.UP*0.72,0.826,Gunfire.SALT,0.33,0.0,false,false,true)
				if not low:
					_debris(trail,Vector3.DOWN*0.7,0.094,HONEY,0.19)
	# Keep integration local and submit one transform per piece. A streak
	# uses the same endpoints and basis as _line without two script calls per spark.
	for i in range(particles.size()-1,-1,-1):
		var p := particles[i]
		var remaining := p.life-dt
		p.life = remaining
		if remaining <= 0:
			spare_particles.append(p)
			particles[i] = particles.back()
			particles.pop_back()
			continue
		var v := p.v
		var at := p.p+v*dt
		var gravity := p.gravity
		at.y -= 0.5*gravity*dt*dt
		v.y -= gravity*dt
		if at.y<0.05 and dt>0:
			at.y = 0.05
			if v.y<0:
				v *= Vector3(0.69,-0.39,0.69)
				p.spin *= 0.49
		p.p = at
		p.v = v
		var fade := sqrt(remaining/p.full)
		var frame: Transform3D
		if p.streak:
			if count>=MAX_CUBES: continue
			var line := v*(0.042*fade)
			var line2 := line.length_squared()
			if line2<0.00001: continue
			var span := sqrt(line2)
			var width := p.size.x*fade
			frame = Transform3D(_align_z_scaled(line/span,width,span),at-line*0.5)
		elif p.vapor:
			var age := 1.0-remaining/p.full
			var width := p.size.x*(0.637+0.662*age)
			var tilt := face*Basis(Vector3.BACK,p.rotation*0.246)
			brush.stamp(Mark.SLIP,at,tilt,width*0.573,width,p.clr,fade*0.814,age,p.rotation)
			continue
		elif p.casing:
			p.rotation += dt*14.0
			var rot := Basis(Vector3.UP,p.rotation)*Basis(Vector3.RIGHT,sin(p.rotation*1.72)*minf(1.0,at.y*5))
			var k := p.size.x*smoothstep(0.0,0.19,remaining)
			_cube(at,Vector3(0.112,0.112,0.251)*k,p.clr,rot)
			_cube(at+rot.z*0.11*k,Vector3(0.137,0.137,0.046)*k,HONEY,rot)
			_cube(at-rot.z*0.129*k,Vector3(0.083,0.083,0.011)*k,INK,rot)
			continue
		else:
			var angle := p.rotation+dt*p.spin
			p.rotation = angle
			frame = Transform3D(Basis(p.axis,angle).scaled_local(p.size*fade),at)
		if count>=MAX_CUBES: continue
		batch.set_instance_transform(count,frame)
		batch.set_instance_color(count,p.clr)
		count += 1

func draw_frame(w: World, dt: float, marker := Vector3.INF) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		face = camera.global_basis
		# Increase contrast at overview scale. Keep the physical contact
		# marker and warnings in world units, independent of display size.
		var wide := smoothstep(24.0,45.0,camera.size)
		cell_scale = lerpf(1.15,1.35,smoothstep(17.0,24.6,camera.size))+0.51*wide if touch_mode else 1.0+0.19*wide
		dart_scale = 1.0+wide*(0.3 if touch_mode else 0.11)
	hero = w.player if marker==Vector3.INF else marker
	brush.begin(face,hero)
	fire.begin(hero)
	var focus_pt := hero+Vector3.UP*0.91
	soft.set_shader_parameter(&"hero_focus",focus_pt)
	clock += dt
	count = 0
	dart_count = 0
	m_count = 0
	s_count = 0
	discs = 0
	glints = 0
	glints_core = 0
	glints_tech = 0
	glints_district = 0
	shake = move_toward(shake,0,dt*0.74)
	for lamp in lights:
		if lamp.visible:
			lamp.light_energy *= exp(-dt*18.0)
			lamp.visible = lamp.light_energy > 0.095
	# Reserve the first slots for actors and projectile tells on heavy frames.
	var outer := INK if marker!=Vector3.INF and w.final_clock<0 else JADE_EDGE
	_ring(hero+Vector3.UP*0.033,0.762,outer,0.098,24)
	var yaw := atan2(face.z.x,face.z.z)
	for i in 4:
		var r := Basis(Vector3.UP,yaw+PI*0.5*i+PI*0.25)
		# Only four trimmed chevrons project above enemies. The full turn
		# dial lives at foot level so it cannot obscure red projectiles.
		for s: int in [-1,1]:
			var foot := hero+r.z*0.984+r.x*(s*0.097)+face.z*9.0
			var trim := r*Basis(Vector3.UP,s*0.557)
			_cube(foot,Vector3(0.274,0.05,0.169),INK,trim)
			_cube(foot+face.z*0.119,Vector3(0.208,0.052,0.08),WHITE if w.hit_flash>0.1 else JADE,trim)
	for o in w.orbs:
		_projectile(o)
	for g in w.gear.guns:
		if rigs.has(g): Gunfire.vent(self,g,rigs[g])
	Kinetic.held(self,w.arsenal.kinetics.active)
	Energy.held(self,w.arsenal.elements)
	Device.held(self,w.arsenal.devices)
	Boost.held(self,w)
	Link.held(self,w)
	if w.boss and World.Encounter.is_boss(w.boss.kind) and World.Encounter.damage_cap(w.boss)<=0.0:
		Regents.ward(self,w.boss.center(),0.0)
	var entering := 0
	for e in w.enemies:
		if e.kind>=World.Encounter.Kind.FOUNDRY:
			Regents.held(self,w,e)
		elif e.kind>=World.Encounter.Kind.BARGE:
			Wardens.held(self,w,e)
		elif e.haste>0 or (e.state!=World.Act.WALK and (e.kind==World.Encounter.Kind.SPARROW or e.kind>=World.Encounter.Kind.SKATER)):
			Coast.held(self,w,e)
		if e.conduct_until>w.elapsed or e.blade_until>w.elapsed:
			Link.mark(self,e,w.elapsed)
		if e.age < 0.48:
			var radius: float = World.RADIUS[e.kind]*(1.65-e.age)
			var at := e.p+Vector3.UP*0.041
			if entering<World.MAX_CROWD:
				arrivals.set_instance_transform(entering,Transform3D(Basis.IDENTITY,at))
				arrivals.set_instance_custom_data(entering,Color(radius,0,0))
				entering += 1
			else:
				_ring(at,radius,Color(0.98,0.06,0.26,0.4),0.056,12)
	arrivals.visible_instance_count = entering
	for i in range(pulses.size()-1,-1,-1):
		var q := pulses[i]
		# A slow frame should still present the leading edge of a new shot.
		q.life -= minf(dt,FIRST_FRAME) if q.life == q.full else dt
		if q.life <= 0:
			_recycle(q)
			pulses[i] = pulses.back()
			pulses.pop_back()
		else:
			_draw_pulse(q)
	_cells(w)
	_particles(w,dt)
	brush.end()
	fire.end()
	missiles.visible_instance_count = m_count
	darts.visible_instance_count = dart_count
	shells.visible_instance_count = s_count
	cutters.visible_instance_count = discs
	batch.visible_instance_count = count
	glow.visible_instance_count = glints_core
	glow_tech.visible_instance_count = glints_tech
	if glints_tech > 0:
		if glow_tech_node and not glow_tech_node.visible:
			glow_tech_node.visible = true
		soft_tech.set_shader_parameter(&"hero_focus",focus_pt)
	glow_district.visible_instance_count = glints_district
	if glints_district > 0:
		if glow_district_node and not glow_district_node.visible:
			glow_district_node.visible = true
		soft_district.set_shader_parameter(&"hero_focus",focus_pt)
