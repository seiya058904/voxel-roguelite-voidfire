extends RefCounted
## The reference muzzle crosses the simulation origin on the release frame.
## Subsequent recoil is local to the carrier. Nothing here steers projectiles.
const Build := preload("res://battle/build.gd")
const Gun := Build.Gun
# Receiver travel in metres, muzzle climb and twist in radians, settling time.
# Negative travel is intentional for tools that thrust forward on the strike.
const LOAD := {
	Gun.WHEEL: Vector4(0.103,0.071,0.051,0.104),
	Gun.RAIL: Vector4(0.268,0.137,0.044,0.374),
	Gun.ROCKET: Vector4(0.167,0.222,0.077,0.334),
	Gun.FAN: Vector4(0.301,0.202,0.119,0.307),
	Gun.LASER: Vector4(0.041,0.027,0.081,0.089),
	Gun.ARC: Vector4(0.085,0.064,0.226,0.267),
	Gun.FROST: Vector4(0.142,0.153,-0.161,0.347),
	Gun.GRAVITY: Vector4(-0.098,0.047,0.347,0.539),
	Gun.MORTAR: Vector4(0.267,0.311,-0.08,0.428),
	Gun.BLADE: Vector4(0.081,-0.093,0.29,0.311),
	Gun.TWIN: Vector4(0.088,0.075,0.173,0.081),
	Gun.BOW: Vector4(0.125,0.149,-0.044,0.311),
	Gun.BANK: Vector4(0.114,0.089,0.245,0.26),
	Gun.RAM: Vector4(-0.279,-0.116,0.063,0.426),
	Gun.FUSE: Vector4(0.112,0.281,0.071,0.397),
	Gun.CLUSTER: Vector4(0.263,0.214,-0.11,0.413),
	Gun.HOOK: Vector4(-0.216,-0.076,0.104,0.63),
	Gun.SHEAR: Vector4(-0.133,-0.071,-0.324,0.302),
	Gun.DRAGON: Vector4(0.093,0.105,0.109,0.236),
	Gun.PRISM: Vector4(0.065,0.025,0.314,0.229),
	Gun.THUNDER: Vector4(0.092,0.212,0.155,0.351),
	Gun.SPIRE: Vector4(-0.114,-0.229,0.049,0.342),
	Gun.GONG: Vector4(0.147,0.037,-0.228,0.457),
	Gun.DEW: Vector4(0.136,0.335,-0.137,0.434),
	Gun.SOLAR: Vector4(-0.055,0.111,0.386,0.524),
	Gun.AEGIS: Vector4(-0.138,0.083,-0.209,0.344),
	Gun.KITE: Vector4(-0.071,0.196,0.188,0.347),
	Gun.FORT: Vector4(0.156,0.149,0.068,0.471),
	Gun.MINE: Vector4(-0.123,-0.223,0.203,0.39),
	Gun.GATE: Vector4(-0.05,0.069,-0.368,0.456),
	Gun.CLOCK: Vector4(0.059,0.065,0.288,0.496),
	Gun.DAWN: Vector4(0.134,0.272,-0.133,0.369),
	Gun.LAMP: Vector4(-0.046,0.119,0.243,0.514),
	Gun.LOOM: Vector4(-0.096,-0.153,-0.336,0.421)
}
var serial := 0
var fired_at := -2.0
var age := 2.0
var loadout := Vector4.ZERO
var phase := 1.0
var strength := 0.0
var pressure := 0.0
var after := 0.0
var brace := 0.0
var flash := 0.0
var arm := Vector3.ZERO
var center := Vector3.ZERO
var lateral := Vector3.RIGHT
var heat := 0.0
var spin := 0.0
var last := -1.0
var bank := 0.0

func _init(kind: int) -> void:
	loadout = LOAD[kind]

static func _direction(a: Vector3, b: Vector3, u: float) -> Vector3:
	if u>=1.0: return b
	if u<=0.0: return a
	# A 180-degree retarget used to snap even at u=0, overriding the
	# release axis. Follow the shortest arc, with a stable pole at pi.
	if a.dot(b)<-0.96:
		var normal := a.cross(b)
		if normal.length_squared()<0.000001:
			normal = a.cross(Vector3.UP if absf(a.y)<0.9 else Vector3.RIGHT)
		return a.rotated(normal.normalized(),a.angle_to(b)*u)
	return a.lerp(b,u).normalized()

func _align(axis: Vector3, mount: Build.Mount, dt: float, shot: bool) -> Basis:
	var across := Build.tube_axis(axis)
	# At the pole a gimbal has no natural roll. Transport the previous axle
	# across it, easing back to level only as the muzzle clears the pole.
	if last>=0 and not shot:
		var carry := lateral.slide(axis)
		if carry.length_squared()>0.018:
			carry = carry.normalized()
			var catch_up := clampf(1.0-smoothstep(0.937,0.999,absf(axis.y)),0.0,1.0)
			var distance := carry.signed_angle_to(across,axis)
			across = carry.rotated(axis,clampf(distance,-dt*17.0,dt*17.0)*catch_up)
	elif mount.kind!=Gun.TWIN and absf(axis.y)>0.996 and last>=0:
		var old := lateral.slide(axis)
		if old.length_squared()>0.045: across = old.normalized()
	lateral = across
	return Basis(across,axis.cross(across).normalized(),axis)

func present(gun: Node3D, g: Build.Mount, clock: float, blend: float, slot: int) -> bool:
	var fresh := g.ignition!=serial
	var dt := clampf(clock-last,0.0,0.1) if last>=0.0 else 0.0
	if fresh:
		serial = g.ignition
		fired_at = clock
		heat = minf(1.0,heat+0.367)
	age = maxf(0.0,clock-fired_at)
	phase = clampf(age/loadout.w,0,1)
	var force := 1.0+0.109*g.rank
	strength = clampf(0.16+absf(loadout.x)*2.34+absf(loadout.y)*0.73,0.21,1.0)*force
	# Rapid induction, rebound across neutral, then a softer second return.
	var snap := smoothstep(0.0,0.147,phase)
	var slide := snap*(1.0-smoothstep(0.129,0.566,phase))
	var settle := smoothstep(0.321,0.598,phase)*(1.0-smoothstep(0.598,0.893,phase))
	var twist := smoothstep(0.0,0.218,phase)*(1.0-smoothstep(0.211,0.694,phase))
	pressure = slide*force
	after = settle*force
	flash = 1.0-smoothstep(0.009,0.145,age)
	var ready := maxf(g.charge,1.0-smoothstep(0.0,0.192,phase))
	brace = ready*strength
	var spring := slide-settle*0.206
	var kick := spring*loadout.x
	var climb := loadout.y*(twist-0.253*settle)
	var hand := 1 if slot%2==0 else -1
	if g.kind==Gun.TWIN: hand = 1 if g.stroke%2 else -1
	if g.kind==Gun.HOOK:
		kick += 0.148*sin(PI*smoothstep(0.19,0.52,age))
	if g.kind==Gun.SHEAR:
		var follow := sin(PI*smoothstep(0.102-0.017*g.rank,0.272,age))
		twist -= 1.48*follow
		kick -= 0.11*follow
	heat = move_toward(heat,0.0,dt*1.33)
	spin = fposmod(spin+dt*(3.28+heat*16.7+ready*2.14),TAU)
	# Aim and centre are held at ignition even when a burst changes target
	# inside a step. Blend to the current tracker over the next two frames.
	var unlock := smoothstep(0.0,0.037,age)
	var aim := _direction(g.previous_aim,g.aim,blend)
	var axis := _direction(g.direction,aim,unlock)
	if axis.length_squared()<0.001: axis = Vector3.RIGHT
	axis = axis.normalized()
	var rot := _align(axis,g,dt,fresh)
	center = g.pivot(g.release.lerp(g.previous.lerp(g.pos,blend),unlock),axis)
	var tilt := clampf((g.previous_aim.cross(g.aim)).y*1.883,-0.29,0.29)
	bank = lerpf(bank,tilt,1.0-exp(-dt*23.0))
	var roll := loadout.z*(twist-settle*0.307)*force*hand + bank*unlock
	gun.position = center-axis*kick*force + rot.y*climb*0.314
	# On steep shots the slide runs into its lower stop. A telescopic
	# support counters its downward travel, most visibly on the hammer.
	var long_stroke := g.kind==Gun.RAM or g.kind==Gun.HOOK
	var steep := smoothstep(0.08,0.601,absf(axis.y)) if long_stroke else smoothstep(0.12,0.86,absf(axis.y))
	var extension := 0.337 if long_stroke else 0.117
	gun.position.y += steep*(maxf(0,kick*force*axis.y)+extension*pressure)
	gun.basis = rot*Basis(Vector3.RIGHT,-climb*force)*Basis(Vector3.BACK,roll)
	gun.scale = Vector3.ONE*Build.Mount.gun_scale(g.rank)
	gun.set_rank(g.rank)
	gun.stroke_no = g.stroke
	gun.pose(clock+0.68*slot,slide,ready)
	gun.response(self)
	last = clock
	return fresh
