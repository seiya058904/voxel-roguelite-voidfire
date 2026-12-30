extends RefCounted
## A mount tugs the matching gauntlet. For multiple mounts on the same
## side the most recent strong stroke wins rather than summing six poses.
const Traverse := preload("traverse.gd")
const REST := Color("00d297")
const READY := Color("ffcc34")
const FLASH := Color("fff599")

class Arm:
	var weight := 0.0
	var pressure := 0.0
	var snap := 0.0
	var follow := 0.0
	var aim := 0.0
	var angle := 0.0
	var light := 0.0
	var demand := Vector4.ZERO
	var prominence := 0.0
	var heat := 0.0
	func offer(power: float, target: Vector4, pulse: float) -> void:
		heat = maxf(heat,pulse)
		if power<=prominence: return
		prominence = power
		demand = target

var arms := [Arm.new(),Arm.new()]
var sockets := [Vector3.ZERO,Vector3.ZERO]
var bands: Array[Node3D] = []
var leds: Array[StandardMaterial3D] = []
var engaged := 0.0

func clear() -> void:
	for i in 2:
		arms[i] = Arm.new()
		bands[i].rotation = Vector3.ZERO
		leds[i].emission = REST
		leds[i].emission_energy_multiplier = 0.78
	engaged = 0.0
	_collect()

func _collect() -> void:
	for i in 2:
		sockets[i] = Vector3.ZERO
		arms[i].prominence = 0.0
		arms[i].heat = 0.0
		arms[i].demand = Vector4.ZERO

func feed(slot: int, drive: Traverse, local: Vector3) -> void:
	var amount := maxf(drive.flash,drive.pressure*0.75)
	var hit := drive.strength*amount
	var prepare := drive.brace*(1.0-drive.flash)
	sockets[slot/3][slot%3] = minf(1.0,amount+0.27*prepare)
	# Hold the original hand through the recoil even if the player is
	# changing facing. A new charge is allowed to choose the other side.
	var origin := drive.arm if drive.age<0.126 else local
	var hand := int(origin.x>0.0) if absf(origin.x)>0.05 else slot%2
	var aim := clampf(origin.z*0.416,-1.0,1.0)
	var weight := minf(1.0,0.62*prepare+hit+0.44*drive.after)
	var lever := Vector4(prepare,hit,drive.after,aim)
	arms[hand].offer(weight,lever,maxf(amount,0.44*prepare))
	if hit>0.61:
		# Large single shots use the other arm for balance.
		arms[1-hand].offer(0.386*hit,Vector4(0.0,0.0,0.614*hit,-0.6),0.257*hit)

func animate(actor, dt: float, movement: float, impact: float, complete: bool) -> void:
	var pack: MeshInstance3D = actor.trim.pack
	pack.set_instance_shader_parameter(&"salvo_left",sockets[0] if not complete else Vector3.ZERO)
	pack.set_instance_shader_parameter(&"salvo_right",sockets[1] if not complete else Vector3.ZERO)
	var turn := 0.0
	var crest := 0.0
	engaged = 0
	for i in 2:
		var arm: Arm = arms[i]
		var side := i*2-1
		var target := arm.demand if not complete else Vector4.ZERO
		var urge := 0.0 if complete else arm.prominence
		var gain := 1.0-exp(-dt*(52.0 if urge>arm.weight else 15.7))
		arm.weight = lerpf(arm.weight,urge,gain)
		arm.pressure = lerpf(arm.pressure,target.x,1.0-exp(-dt*22))
		arm.snap = lerpf(arm.snap,target.y,1.0-exp(-dt*40.5))
		arm.follow = lerpf(arm.follow,target.z,1.0-exp(-dt*20.1))
		arm.aim = lerpf(arm.aim,target.w,1.0-exp(-dt*16.5))
		arm.angle = fposmod(arm.angle+dt*side*(arm.pressure*4.471+arm.snap*17.04),TAU)
		arm.light = lerpf(arm.light,0.0 if complete else arm.heat,1.0-exp(-dt*(66.0 if arm.heat>arm.light else 14.4)))
		bands[i].rotation.y = arm.angle
		leds[i].emission = REST.lerp(READY,smoothstep(0.016,0.4,arm.light)).lerp(FLASH,smoothstep(0.41,1.0,arm.light))
		leds[i].emission_energy_multiplier = 0.78+2.64*arm.light
		var show: float = arm.weight*(1.0-0.418*movement)*(1.0-smoothstep(0.0,0.53,impact))*(1.0-0.71*actor.skid)
		if show<0.002: continue
		var curled := arm.pressure
		var cast := arm.snap
		var tip := Vector3(side*(0.467-0.23*curled+0.091*arm.follow),
			-0.404+0.382*cast-0.119*arm.follow,0.27+0.267*cast+0.212*curled+0.199*arm.aim)
		var pole := Vector3(side*0.43,-1.0,0.12)
		actor._reach(i,actor.arms[i].position+tip,pole,0.368,show)
		actor.wrists[i].rotate_object_local(Vector3.UP,side*(cast*0.675-0.413*curled)*show)
		turn += side*show
		crest = maxf(crest,cast*show)
		engaged = maxf(engaged,show)
	actor.torso.rotation.y += turn*0.164
	actor.head.rotation.y += turn*0.068
	actor.ears[1].rotation.x -= 0.156*crest
	actor.antenna.rotation.x -= 0.274*crest
	actor.brows[0].rotation.z -= 0.123*crest
	actor.brows[1].rotation.z += 0.123*crest
	actor.eyes.scale.y *= 1.0-0.196*crest
	_collect()
