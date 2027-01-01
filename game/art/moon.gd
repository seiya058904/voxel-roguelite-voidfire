extends Node3D
## The export bakes the same coastline built by the editor. The camera,
## environment, reflection target and shader clocks remain per viewport.
const K := preload("kit.gd")
const Stalls := preload("stalls.gd")
const Luna := preload("luna.gd")
const Berths := preload("berths.gd")
const Quay := preload("quay.gd")
const COAL := Color("182037")
const SHADOW := Color("282d49")
const SILVER := Color("4c4860")
const BRASS := Color("d5812c")
const FIRE := Color("ff6604")

const Gates := preload("moongate.gd")
@export var lamps: Array[Node3D] = []
@export var berths: Berths
@export var quay: Quay
@export var gates: Gates
@export_storage var lights := ShaderMaterial.new()
var half: Vector2

func build(extent: Vector2) -> void:
	name = "MoonMarket"
	half = extent
	lights.shader = preload("lacquer.gdshader")
	berths = Berths.new()
	quay = Quay.new()
	gates = Gates.new()
	for group in [berths,quay,gates]:
		add_child(group)
	_apron()
	Luna.new().build(self, half)
	berths.build(lights, half)
	var stalls := Stalls.new()
	var plaza := K.pivot(self, "ShopRow", Vector3(0, 0, 8.5 - half.y))
	stalls.build(plaza, lights, half)
	_lanterns(stalls)
	quay.build(half, lights)
	gates.build(half,lights,stalls,lamps)

func advance(clock: float) -> void:
	quay.move(clock)
	gates.move(clock)
	berths.spin(clock)
	for i in lamps.size():
		lamps[i].rotation.z = 0.116 * sin(2.12 * clock + i * 1.719)

func _apron() -> void:
	var span := half*2.0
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
			if absf(absf(x)-Gates.FERRY_X)<1.83:
				continue
			shell.block(Vector3(x, 0.133, -half.y - 0.257), Vector3(1.671, 0.259, 0.398), SHADOW)
			shell.block(Vector3(x + 0.719, 0.292, -half.y - 0.266), Vector3(0.253, 0.38, 0.415), SILVER)
			power.block(Vector3(x - 0.18, 0.245, -half.y - 0.165), Vector3(1.15, 0.069, 0.104), FIRE)
		_sconce(shell, power, Vector3(sign * (half.x - 0.01), 0.0, -half.y - 0.279))
	var matte := K.enamel.duplicate() as StandardMaterial3D
	matte.roughness = 0.65
	shell.finish(self, "ServiceDeck", Vector3.ZERO, matte).layers = 2
	power.finish(self, "PositionLights", Vector3.ZERO, lights)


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
	var anchor: Node3D = stalls.lantern(self, lights)
	for x in [-18.99, -15.23, -11.13, -7.95, -6.441, -2.905, -2.412, 2.14, 5.45, 6.886, 10.12, 10.782, 14.94, 18.92]:
		var lamp: Node3D = anchor if lamps.is_empty() else anchor.duplicate()
		if not lamp.get_parent():
			add_child(lamp)
		lamp.position = Vector3(x, 2.286 + 0.098 * sin(4.2 * x), -half.y - 0.263)
		lamps.append(lamp)
