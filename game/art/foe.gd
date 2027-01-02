extends Node3D
## Feet at Y=0, local +Z toward the player. Geometry is immutable across spawns.

const Fight := preload("res://battle/encounter.gd")
const Parts := preload("hound_mesh.gd")
const RegentMotion := preload("regent_motion.gdshader")
const Motion := preload("foe_motion.gdshader")
const Kind := Fight.Kind
# Walk cycles are authored at each species' nominal speed. Floating and
# spinning machines keep their own oscillator. Large tracked rigs use drive.
const WALKERS := [Kind.MOUSE,Kind.BUN,Kind.LION,Kind.HARE,Kind.CENSER,Kind.CRAB,Kind.FOX,
	Kind.SCARAB,Kind.APE,Kind.FROG,Kind.MANTIS,Kind.SKATER,Kind.WALRUS,Kind.FERRET,Kind.STAMP,
	Kind.CRANE,Kind.BULL,Kind.WEAVER,Kind.STAG,Kind.ORRERY]
const NAMES := [
	&"ClockworkMouse", &"SteamBun", &"Saucer", &"Lion", &"Hare", &"Lantern", &"ShearFish",
	&"Parasol", &"Censer", &"Crab", &"Rattle", &"Fox", &"BellKeeper", &"SolarCrow",
	&"SpinningTop",&"Sparrow",&"SugarTrio",&"SugarWheel",&"ScarletBeetle",
	&"ForgeGorilla",&"KilnSnail",&"LotusFrog",&"BambooMantis",&"SporeMoth",
	&"IceSkater",&"BellWalrus",&"GlacierRay",&"SnowFerret",&"GateCat",
	&"SignalCrane",&"MoonCourier",&"PulseJelly",&"MirrorSquid",&"Hourglass",
	&"LanternBarge",&"ForgeOx",&"PetalSpider",&"AuroraStag",&"RaccoonExpress",
	&"OrreryTurtle",&"Masquerade",
	&"BellDragon",&"LotusRegent",
	&"Icebreaker",&"Timekeeper",
	&"EclipseHound"
]

static var meshes: Dictionary[int, ArrayMesh] = {}
static var enamel: ShaderMaterial
static var regalia: ShaderMaterial
static var families: Dictionary[int,ShaderMaterial] = {}
static var _bank_dt := -1.0
static var _k_small := 0.0
static var _k_big := 0.0

static func web_family(kind: int) -> ShaderMaterial:
	var group := 1
	if kind>=Fight.Kind.BARGE: group = 4
	elif kind>=Fight.Kind.SKATER: group = 3
	elif kind>=Fight.Kind.TOP: group = 2
	elif kind>=Fight.Kind.RATTLE: group = 5
	if not families.has(group):
		var shader := Shader.new()
		shader.code = "#define FAMILY %d\n"%group + Motion.code
		var material := ShaderMaterial.new()
		material.shader = shader
		families[group] = material
	return families[group]

var body := MeshInstance3D.new()
var heading := 0.0
var _previous := 0.0
var _released := -10.0
var _slam := false
var _surface := Vector4.ZERO
var _train := false
var _walk := false
var _dog := false
var _axis := Vector2.ZERO
var _odometer := 0.0
var _stride := 0.0
var _previous_position := Vector3.ZERO
var _small := true
var _solar := false
var _regent := false
var _gesture := 0
var _fold := 0.0
var _held_time := 0.0
var _last_time := -1.0
var _seconds_per_metre := 0.0
var _travelling := false
var _last_heading := 0.0
var _bank := 0.0
var _reaction := Vector3.ZERO
var _give := 1.0
var _airborne := false


static func geometry(kind: int) -> ArrayMesh:
	if not meshes.has(kind):
		var path := "res://baked/foe%d.res"%kind
		meshes[kind] = load(path) if preload("bakery.gd").available(path) else Parts.new().build(kind)
	return meshes[kind]

func _init(kind: int = 0) -> void:
	_small = not Fight.is_elite(kind)
	if _small:
		_give = clampf(0.51/Fight.RADIUS[kind],0.7,1.2)
	_train = kind==Fight.Kind.ENGINE
	_dog = kind==Fight.Kind.HOUND
	_walk = _dog or kind==Fight.Kind.CONDUCTOR
	if kind in WALKERS:
		_seconds_per_metre = 1.0/Fight.SPEED[kind]
	_solar = Fight.is_boss(kind)
	_regent = Fight.Regents.PHASES.has(kind)
	if not enamel and not OS.has_feature("web"):
		enamel = ShaderMaterial.new()
		enamel.shader = Motion
	body.name = NAMES[kind]
	body.mesh = geometry(kind)
	if _regent and not regalia:
		regalia = ShaderMaterial.new()
		regalia.shader = RegentMotion
	body.material_override = regalia if _regent else enamel
	if not _regent and OS.has_feature("web"):
		body.material_override = web_family(kind)
	body.extra_cull_margin = 1.85 if not _small else (0.69 if kind>=Fight.Kind.TOP else 0.4)
	add_child(body)


func reset_pose() -> void:
	_previous = 0.0
	_released = -10.0
	_held_time = 0.0
	_travelling = false
	_odometer = 0.0
	_last_time = -1.0
	if _bank!=0.0:
		_bank = 0.0
		body.set_instance_shader_parameter(&"corner",0.0)
	_axis = Vector2.ZERO
	_stride = 0.0
	_airborne = false
	if _reaction != Vector3.ZERO:
		_reaction = Vector3.ZERO
		body.set_instance_shader_parameter(&"reaction",_reaction)
	if _dog: body.set_instance_shader_parameter(&"muzzle",0.0)
	if _fold != 0.0:
		_fold = 0.0
		body.set_instance_shader_parameter(&"fold",0.0)
	# Keep the old parameter cache until pose compares it to the new enemy.
	pose(0.0,0.0,0.0)
	_last_time = -1.0


func protect_player(player: Vector3,eye: Vector3) -> void:
	# Fold the halo towards the crow's back when it is between the camera
	# and the player. The projected distance is independent of camera zoom.
	var delta := position-player
	if _dog:
		# Give the space between the forepaws to the player on touchdown.
		var chin := delta+basis.z.normalized()*2.643
		var tilt := 1.0-smoothstep(1.06,2.027,chin.length())
		body.set_instance_shader_parameter(&"muzzle",tilt)
	var up := Vector3(0,eye.z,-eye.y).normalized()
	var across := Vector2(delta.x,delta.dot(up)+2.43)
	var amount := smoothstep(0.45,1.88,delta.z)*(1.0-smoothstep(1.77,3.76,across.length()))
	if not is_equal_approx(amount,_fold):
		_fold = amount
		body.set_instance_shader_parameter(&"fold",amount)


func _impact(t: float, flash: float, impulse: Vector3, lift: float) -> void:
	# Offset the upper body in the shot direction. Actual lift and travel
	# stay entirely with the simulation. Compress on the first planted beat.
	var response := _reaction
	var dt := maxf(0.0,t-_last_time)
	if flash>0.0 and impulse.length_squared()>0.001:
		var force := _give*0.125/maxf(0.01,basis.z.length())
		response.x = impulse.dot(basis.x)*force
		response.y = impulse.dot(basis.z)*force
	else:
		response.x = move_toward(response.x,0.0,dt*4.4)
		response.y = move_toward(response.y,0.0,dt*4.4)
	if lift>0.001:
		_airborne = true
		response.z = -minf(1.0,lift*4.0)
	elif _airborne:
		_airborne = false
		response.z = _give
	else:
		response.z = move_toward(response.z,0.0,dt*7.2)
	if _reaction != response:
		_reaction = response
		body.set_instance_shader_parameter(&"reaction",_reaction)


func pose(t: float, windup: float, flash: float, slam := false, tier := 0, guard := 0.0,
		frozen := 0.0, shed := 0.0, gesture := 0, impulse := Vector3.ZERO, lift := 0.0) -> void:
	if _small and (flash>0.0 or _reaction!=Vector3.ZERO or lift>0.001):
		_impact(t,flash,impulse,lift)
	if _regent and gesture!=_gesture:
		_gesture = gesture
		body.set_instance_shader_parameter(&"gesture",gesture)
	var dt := t-_last_time
	if _last_time>=0.0 and dt>0.0:
		# Hold footsteps while frozen. The final locked windup and the release
		# always run on encounter time, even while the legs are stationary.
		var held := _small and frozen>0.0 and windup==0.0
		if held:
			_held_time += dt
		elif _seconds_per_metre>0.0 and windup==0.0 and lift<=0.0:
			var dx := position.x-_previous_position.x
			var dz := position.z-_previous_position.z
			var d2 := dx*dx+dz*dz
			var distance := sqrt(d2) if d2>0.0 else 0.0
			# A stationary bestiary preview plays the authored loop. After a
			# real step, bound the rate on obstruction, teleports and knockback.
			_travelling = _travelling or d2>1e-8
			if _travelling:
				_held_time += dt-clampf(distance*_seconds_per_metre,dt*0.19,dt*1.66)
		if not held and (heading!=_last_heading or _bank!=0.0):
			var turn := angle_difference(_last_heading,heading)
			var limit := 0.082 if _small else 0.043
			var target := clampf(0.012*turn/dt,-limit,limit)*(1.0-windup)
			if dt!=_bank_dt:
				_bank_dt = dt
				_k_small = 1.0-exp(-dt*12.0)
				_k_big = 1.0-exp(-dt*7.5)
			var lean := lerpf(_bank,target,_k_small if _small else _k_big)
			if absf(lean)<0.001: lean = 0.0
			if lean!=_bank:
				_bank = lean
				body.set_instance_shader_parameter(&"corner",lean)
	_last_heading = heading
	if _seconds_per_metre>0.0:
		_previous_position = position
	if _walk and dt!=0.0:
		var travel := 0.0
		if _last_time>=0 and t>_last_time:
			var delta := position-_previous_position
			if _dog:
				delta.y = 0.0
				if gesture==1 and windup>=0.45: delta = Vector3.ZERO
				if not delta.is_zero_approx():
					var aim := basis.orthonormalized().transposed()*delta.normalized()
					_axis = _axis.lerp(Vector2(aim.x,aim.z),1.0-exp(-29.0*(t-_last_time)))
					body.set_instance_shader_parameter(&"trot_axis",_axis)
			travel = delta.length()
			_odometer += minf(travel,0.35)*3.167
		else:
			_odometer = 0.0
		_previous_position = position
		var strength := smoothstep(0.0,1.4,travel/maxf(0.001,t-_last_time))
		_stride = lerpf(_stride,strength,1.0-exp(-maxf(0.0,t-_last_time)*14.2))
		body.set_instance_shader_parameter(&"drive",_odometer)
		body.set_instance_shader_parameter(&"stride",_stride)
	if _train and dt!=0.0:
		if _last_time>=0 and t>_last_time:
			var delta := position-_previous_position
			_odometer += delta.dot(basis.z.normalized())/0.431
		else:
			_odometer = 0.0
		_previous_position = position
		body.set_instance_shader_parameter(&"drive",_odometer)
	_last_time = t
	# The final beat of a telegraph drives the jaw snap, stomp and barrel kick.
	if t < _released:
		_released = -10.0
	if _previous > 0.55 and windup < 0.1:
		_released = t
	if _slam != slam:
		_slam = slam
		body.set_instance_shader_parameter(&"slam", slam)
	var phase := float(tier)
	if _solar and tier>0 and shed<=0.0:
		phase -= smoothstep(0.23,0.93,guard)
	var status := Vector4(phase,clampf(guard*4.0,0.0,1.0),clampf(frozen*7.0,0.0,1.0),shed)
	if _surface != status:
		_surface = status
		body.set_instance_shader_parameter(&"status", status)
	_previous = windup
	var elapsed := minf(1.0, t - _released)
	body.set_instance_shader_parameter(&"motion", Vector4(t-_held_time, windup, flash, elapsed))
