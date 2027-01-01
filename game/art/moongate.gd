extends Node3D
## The two ferry gates share one set of meshes. The train passes behind their
## open centres. All geometry and all shafts of steam stay beyond the north lip.
const K := preload("kit.gd")
const FERRY_X := 25.75
const TOP := Vector3(-PI/2,0,0)
const INK := Color("191828")
const JADE := Color("10726c")
const DARK := Color("09414d")
const BRONZE := Color("a95820")
const GOLD := Color("ffb638")
const WOOD := Color("902c23")
const SILK := Color("e8280a")
const AMBER := Color("ff961f")
@export var moon: MeshInstance3D
var mass := K.new()
var glow := K.new()
@export var cogs: Array[Node3D] = []
@export var dials: Array[Node3D] = []

func build(half: Vector2, lights: ShaderMaterial, stalls: RefCounted, lamps: Array[Node3D]) -> void:
	var pier := K.pivot(self,"LanternFerry",Vector3(FERRY_X,0,-half.y))
	_arch()
	for s in [-1,1]:
		_inn(float(s))
		_cart(float(s))
		_lights(float(s))
		_festoons(float(s))
	var coat := K.enamel.duplicate() as StandardMaterial3D
	coat.metallic = 0.27
	coat.roughness = 0.39
	mass.finish(pier,"JadeAndBrass",Vector3.ZERO,coat)
	glow.finish(pier,"PaperLights",Vector3.ZERO,lights).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var west := pier.duplicate() as Node3D
	west.position.x *= -1
	add_child(west)
	var gear := K.new()
	gear.wheel(Vector3.ZERO,0.395,0.16,BRONZE,Vector3.ZERO,16)
	gear.wheel(Vector3(0,0,0.088),0.34,0.03,INK,Vector3.ZERO,16)
	for i in 12:
		var a := TAU*i/12
		var point := Vector3(cos(a),sin(a),0)
		gear.block(point*0.41,Vector3(0.14,0.115,0.145),GOLD,0.02,Vector3(0,0,a))
		if i%2==0:
			gear.block(point*0.21+Vector3.BACK*0.107,Vector3(0.345,0.064,0.053),BRONZE,0.02,Vector3(0,0,a))
	gear.wheel(Vector3(0,0,0.13),0.10,0.09,GOLD)
	var cog := gear.finish(pier,"Escapement",Vector3(1.49,3.50,-0.80))
	var stars := K.new()
	var rim := K.new()
	# The portal contains a small rotating copper orrery above the stairs.
	for i in 36:
		var a := TAU*i/36
		var axis := Vector3(cos(a),sin(a),0)
		rim.block(axis*1.07,Vector3(0.046,0.189,0.051),BRONZE,0.005,Vector3(0,0,a))
		if i%3==0:
			stars.block(axis*1.024,Vector3(0.137,0.031,0.023),AMBER,0.005,Vector3(0,0,a))
		if i%12==0:
			rim.wheel(axis*1.07,0.129,0.077,GOLD)
			stars.wheel(axis*1.07+Vector3.BACK*0.051,0.073,0.038,AMBER)
	var dial := K.pivot(pier,"TideDial",Vector3(0,1.98,-1.923))
	rim.finish(dial,"HourScale",Vector3.ZERO,coat)
	stars.finish(dial,"HourLights",Vector3.ZERO,lights)
	dials.append(dial)
	var wax := K.new()
	for i in 13:
		var y := (i-6)*0.096
		var left := -sqrt(0.403-y*y)
		var right := minf(-left,0.313-sqrt(maxf(0.0,0.341-pow(y-0.12,2))))
		if right>left:
			wax.block(Vector3((left+right)*0.5,1.914+y,-2.02),Vector3(right-left,0.094,0.09),Color("df872a"),0.009)
	for point in [Vector2(0.24,1.87),Vector2(0.61,2.15),Vector2(0.38,2.29)]:
		wax.block(Vector3(point.x,point.y,-2.01),Vector3(0.113,0.112,0.08),Color("8ff2f5"),0.006,Vector3(0,0,PI/4))
	moon = wax.finish(pier,"AmberMoon",Vector3.ZERO,lights)
	west.add_child(moon.duplicate())
	var west_dial := dial.duplicate() as Node3D
	west.add_child(west_dial)
	dials.append(west_dial)
	for gate in [pier,west]:
		if gate==west:
			var other := cog.duplicate() as Node3D
			gate.add_child(other)
			cogs.append(other)
		else:
			cogs.append(cog)
		for s in [-1,1]:
			stalls._steam(gate,Vector3(3.64*s,1.144,-0.37),1.24)
			for j in 4:
				var lantern := lamps[0].duplicate() as Node3D
				lantern.position = Vector3(s*(2.49+1.04*j),2.95+0.104*(j-1.5)*(j-1.5),-0.14)
				lantern.scale *= 1.18 if j%2==0 else 0.85
				lamps.append(lantern)
				gate.add_child(lantern)
	mass = null
	glow = null

func _arch() -> void:
	for i in 26:
		var a := (i-12.5)*TAU/32
		var v := Vector3(sin(a),cos(a),0)
		var mid := Vector3(0,2.14,-1.29)+v*1.94
		var rot := Vector3(0,0,-a)
		mass.block(mid,Vector3(0.401,0.61,0.532),JADE if i%2 else DARK,0.025,rot)
		mass.block(mid+v*0.302,Vector3(0.454,0.174,0.591),BRONZE,0.019,rot)
		mass.block(mid+v*0.30+Vector3.BACK*0.30,Vector3(0.432,0.109,0.058),GOLD,0.019,rot)
		mass.block(mid-v*0.31,Vector3(0.331,0.121,0.56),GOLD,0.023,rot)
		if i%3==0:
			mass.block(mid+Vector3.BACK*0.297,Vector3(0.171,0.482,0.117),BRONZE,0.025,rot)
			glow.wheel(mid+Vector3.BACK*0.363,0.056,0.026,AMBER)
		else:
			glow.block(mid-v*0.175+Vector3.BACK*0.28,Vector3(0.315,0.028,0.05),AMBER,0.005,rot)
	for i in 5:
		var step := Vector3(0,0.045+i*0.121,-0.22-i*0.38)
		mass.block(step,Vector3(3.19,0.155,0.402),DARK if i%2 else JADE)
		mass.block(step+Vector3(0,0.055,0.195),Vector3(3.208,0.029,0.023),BRONZE)
		for s in [-1,1]:
			mass.block(step+Vector3(s*1.30,0.082,0),Vector3(0.055,0.02,0.383),GOLD)
	mass.block(Vector3(0,4.4,-1.3),Vector3(0.694,0.443,0.70),BRONZE)
	mass.block(Vector3(0,4.4,-0.918),Vector3(0.32,0.32,0.12),JADE,0.014,Vector3(0,0,PI/4))
	glow.wheel(Vector3(0,4.4,-0.839),0.094,0.04,AMBER)

func _lights(s: float) -> void:
	var at := Vector3(s*1.92,0,-0.56)
	mass.block(at+Vector3.UP*0.56,Vector3(0.75,1.12,0.72),DARK)
	mass.block(at+Vector3(0,0.56,0.36),Vector3(0.43,0.43,0.087),JADE,0.02,Vector3(0,0,PI/4))
	mass.wheel(at+Vector3(0,0.56,0.422),0.117,0.065,GOLD)
	glow.block(at+Vector3.UP*1.516,Vector3(0.431,0.71,0.422),Color("ffb947"))
	for h in [0.1,1.12,1.87]:
		mass.block(at+Vector3.UP*h,Vector3(0.821,0.142,0.79),BRONZE)
	for k in [-1,1]:
		mass.block(at+Vector3(0.219*k,1.515,0.214),Vector3(0.067,0.698,0.065),WOOD)
	mass.block(at+Vector3.UP*1.988,Vector3(0.65,0.129,0.627),JADE)
	mass.block(at+Vector3.UP*2.096,Vector3(0.294,0.121,0.288),GOLD)

func _festoons(side: float) -> void:
	# A slack red silk cord, twisted gold binding and weighted bell between
	# each pair of lanterns. The true suspension points follow the same curve.
	var previous := Vector3.ZERO
	for i in 25:
		var u := i/8.0
		var at := Vector3(side*(2.49+1.04*u),2.95+0.104*(u-1.5)*(u-1.5)-0.108*absf(sin(PI*u)),-0.14)
		if i>0:
			var length := at.distance_to(previous)
			var twist := atan2((at.y-previous.y)*side,absf(at.x-previous.x))
			mass.block((at+previous)*0.5,Vector3(length+0.026,0.034,0.04),
				BRONZE if i%4==0 else SILK,0.005,Vector3(0,0,twist),0.004)
		if i%8==4:
			mass.block(at-Vector3.UP*0.088,Vector3(0.025,0.18,0.026),SILK)
			mass.wheel(at-Vector3.UP*0.199,0.049,0.102,GOLD,TOP)
			mass.wheel(at-Vector3.UP*0.244,0.071,0.028,BRONZE,TOP)
			glow.wheel(at-Vector3.UP*0.271,0.023,0.043,AMBER,TOP)
		previous = at
	for n in 3:
		var p := Vector3(side*(3.56+0.37*n),2.43,-0.91)
		for k in [-1,1]:
			mass.block(p+Vector3(k*0.088,0.025,0.024),Vector3(0.032,0.29,0.042),WOOD,0.005,Vector3(0,0,k*0.69))

func _inn(s: float) -> void:
	var x := 4.13*s
	mass.block(Vector3(x,1.46,-1.99),Vector3(3.381,3.58,1.89),INK)
	for i in 5:
		var u := x+(i-2)*0.638
		glow.block(Vector3(u,1.674,-1.028),Vector3(0.559,2.59,0.068),Color("a74011") if i%2 else Color("e5681c"))
		mass.block(Vector3(u,1.718,-0.963),Vector3(0.05,2.69,0.075),WOOD)
	for y in [0.467,0.96,1.45,1.96,2.565,3.054]:
		mass.block(Vector3(x,y,-0.913),Vector3(3.43,0.074,0.105),WOOD)
	for n in 17:
		var t := (n-8.0)/8.0
		var h := 3.312 + 0.51*pow(absf(t),4.0)
		var u := x+t*1.75
		mass.block(Vector3(u,h,-1.764),Vector3(0.221,0.227,2.527),JADE if n%2 else DARK,0.043,Vector3(0.291,0,0))
		mass.block(Vector3(u,h-0.274,-0.543),Vector3(0.196,0.158,0.252),GOLD if n%4==0 else BRONZE)
		if absf(t)>0.95:
			mass.block(Vector3(u,h+0.12,-1.764),Vector3(0.092,0.128,2.60),GOLD,0.03,Vector3(0.291,0,0))

func _cart(s: float) -> void:
	var at := Vector3(3.65*s,0,-0.40)
	mass.block(at+Vector3.UP*0.52,Vector3(1.937,0.614,0.666),WOOD)
	for i in [-1,1]:
		mass.block(at+Vector3(0.861*i,1.16,-0.242),Vector3(0.091,1.523,0.094),BRONZE)
		var hub := at+Vector3(0.715*i,0.21,0.361)
		mass.wheel(hub,0.245,0.134,INK)
		mass.wheel(hub+Vector3.BACK*0.07,0.174,0.045,BRONZE)
		mass.wheel(hub+Vector3.BACK*0.104,0.078,0.047,GOLD)
	mass.block(at+Vector3.UP*0.809,Vector3(2.053,0.106,0.771),BRONZE)
	for i in 6:
		mass.block(at+Vector3((i-2.5)*0.347,1.92,-0.15),Vector3(0.344,0.113,0.893),SILK if i%2 else WOOD,0.03,Vector3(0.25,0,0))
	for i in [-1,0,1]:
		var tray := at+Vector3(0.554*i,0.976,0)
		mass.wheel(tray,0.253,0.217,Color("ca7321"),TOP)
		mass.wheel(tray+Vector3.UP*0.087,0.262,0.041,GOLD,TOP)
		mass.wheel(tray+Vector3.UP*0.161,0.172,0.117,K.WHITE,TOP)
		mass.wheel(tray+Vector3.UP*0.238,0.093,0.057,K.WHITE,TOP)

func move(t: float) -> void:
	for gear in cogs:
		gear.rotation.z = (t*0.38+sin(t*2.0)*0.061)
	for dial in dials:
		dial.rotation.z = -t*0.247
