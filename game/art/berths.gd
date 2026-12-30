extends RefCounted
## Moored courier ships below the south apron, and air scrubbers built into
## the east and west spurs. No geometry crosses the walking surface.

const K := preload("kit.gd")
const TOP := Vector3(-PI / 2, 0, 0)
const HULL := Color("313047")
const SHADOW := Color("151528")
const SILVER := Color("79758f")
const COPPER := Color("bd6028")
const WHITE := Color("cec6b7")
const GLOW := Color("11dfff")
const RED := Color("db3023")
const JADE := Color("118883")
const AMBER := Color("ff850f")

var solids := K.new()
var beacons := K.new()
var fans: Array[Node3D] = []


func build(parent: Node3D, lights: ShaderMaterial, extent: Vector2) -> void:
	var blades := K.new()
	for i in 7:
		var yaw := TAU * i / 7
		blades.block(Vector3(0.285 * sin(yaw), 0, 0.285 * cos(yaw)),
			Vector3(0.103, 0.068, 0.316), SILVER, 0.015, Vector3(0, yaw + 0.314, 0))
	var matte := K.enamel.duplicate() as StandardMaterial3D
	matte.roughness = 0.64
	var fan_mesh := blades.finish(parent, "Rotor",Vector3.ZERO,matte)
	for s in [-1, 1]:
		_shuttle(Vector3(9 * s, -0.415, extent.y + 2.144), JADE if s < 0 else RED)
		for z in [-0.42 * extent.y, 0.42 * extent.y]:
			var anchor := Vector3((extent.x + 1.325) * s, -0.063, z)
			solids.block(anchor, Vector3(1.419, 3.59, 0.67), HULL, 0.123, TOP)
			solids.block(anchor + Vector3.DOWN * 0.18, Vector3(1.575, 0.678, 3.82), SHADOW, 0.123)
			for i in [-1, 1]:
				var at := anchor + Vector3(0, 0.249, 0.811 * i)
				solids.wheel(at, 0.694, 0.21, COPPER, TOP, 12)
				solids.wheel(at + Vector3.UP * 0.071, 0.615, 0.193, HULL, TOP, 12)
				beacons.wheel(at + Vector3.UP * 0.163, 0.546, 0.029, GLOW, TOP, 12)
				solids.wheel(at + Vector3.UP * 0.199, 0.51, 0.051, SHADOW, TOP, 12)
				solids.wheel(at + Vector3.UP * 0.269, 0.177, 0.131, COPPER, TOP)
				var fan: MeshInstance3D = fan_mesh if fans.is_empty() else fan_mesh.duplicate()
				if not fan.get_parent():
					parent.add_child(fan)
				fan.position = at + Vector3.UP * 0.267
				fans.append(fan)
			for i in 3:
				solids.block(anchor + Vector3(0.729 * s, 0.16, (i - 1) * 1.489),
					Vector3(0.284, 0.241, 0.394), COPPER)
		_freight(Vector3((extent.x - 5.4) * s, -0.422, extent.y + 1.83))
	_bridge(extent.y)
	solids.finish(parent, "Moorings",Vector3.ZERO,matte)
	beacons.finish(parent, "Navigation", Vector3.ZERO, lights)


func _shuttle(at: Vector3, enamel: Color) -> void:
	# Broad swept wings, twin intake nacelles and the raised central cockpit.
	solids.block(at, Vector3(4.26, 0.414, 1.531), HULL, 0.166, Vector3.ZERO, 0.093)
	solids.block(at + Vector3.UP * 0.21, Vector3(3.597, 0.307, 1.32), enamel, 0.152)
	solids.block(at + Vector3(0, 0.181, -0.172), Vector3(1.498, 0.644, 2.458), WHITE, 0.186, Vector3.ZERO, 0.15)
	solids.block(at + Vector3(0, 0.344, -0.16), Vector3(1.272, 0.437, 2.22), enamel, 0.128)
	solids.block(at + Vector3(0, 0.443, -0.615), Vector3(1.032, 0.58, 1.063), SHADOW, 0.163, Vector3.ZERO, 0.094)
	solids.block(at + Vector3(0, 0.618, -0.59), Vector3(0.866, 0.299, 0.888), Color("214664"), 0.121)
	beacons.block(at + Vector3(0, 0.761, -0.933), Vector3(0.551, 0.024, 0.079), GLOW)
	for i in 4:
		solids.block(at + Vector3(0, 0.576, 0.046 + i * 0.159), Vector3(0.79, 0.083, 0.086), HULL)
	for s in [-1, 1]:
		var engine := at + Vector3(1.497 * s, 0.075, 0.019)
		solids.block(engine, Vector3(0.688, 0.604, 2.015), WHITE, 0.106, Vector3.ZERO, 0.09)
		solids.block(engine + Vector3(0, 0.066, -0.355), Vector3(0.76, 0.667, 0.929), enamel, 0.104)
		solids.wheel(engine + Vector3(0, 0, 1.015), 0.39, 0.365, COPPER)
		solids.wheel(engine + Vector3(0, 0, 1.243), 0.345, 0.188, SHADOW)
		beacons.wheel(engine + Vector3(0, 0, 1.366), 0.251, 0.107, GLOW)
		solids.block(engine + Vector3(0, 0.33, 0.455), Vector3(0.468, 0.131, 0.789), SHADOW)
		for i in 3:
			beacons.block(engine + Vector3(0, 0.408, 0.242 + 0.207 * i), Vector3(0.316, 0.038, 0.079), GLOW)
		beacons.block(engine + Vector3(0, 0.391, -0.528), Vector3(0.459, 0.042, 0.081), AMBER)
		solids.block(engine + Vector3(0.662 * s, 0.134, 0.44), Vector3(0.333, 0.351, 0.835), HULL)
		beacons.block(engine + Vector3(0.667 * s, 0.323, 0.29), Vector3(0.203, 0.032, 0.23), AMBER)


func _bridge(edge: float) -> void:
	solids.block(Vector3(0, -1.121, edge + 2.342), Vector3(6.077, 0.749, 3.95), SHADOW, 0.155)
	for i in 8:
		solids.block(Vector3(0, -0.262 - 0.063 * i, edge + 0.981 + 0.401 * i),
			Vector3(5.528, 0.21, 0.449), HULL, 0.048)
	for s in [-1, 1]:
		solids.block(Vector3(s * 2.73, -0.266, edge + 2.313), Vector3(0.424, 0.496, 3.406), SILVER)
		for i in 4:
			beacons.block(Vector3(s * 2.734, -0.006, edge + 1.153 + 0.77 * i), Vector3(0.153, 0.034, 0.399), AMBER)
			solids.block(Vector3(s * 1.46, -0.153 - 0.064 * i, edge + 1.051 + 0.399 * i),
				Vector3(0.49, 0.025, 0.171), COPPER, 0.016, Vector3(0, s * 0.43, 0))


func _freight(at: Vector3) -> void:
	solids.block(at + Vector3.DOWN * 0.496, Vector3(4.347, 0.62, 2.055), HULL)
	for i in 4:
		var p := at + Vector3((i - 1.5) * 1.04, 0.134, i % 2 * 0.326)
		solids.block(p, Vector3(0.912, 0.77, 1.296), COPPER if i % 2 else SILVER, 0.098)
		for s in [-1, 1]:
			solids.block(p + Vector3(0.289 * s, 0, 0), Vector3(0.107, 0.816, 1.331), HULL)
		beacons.block(p + Vector3(0, 0.388, 0), Vector3(0.287, 0.04, 0.077), AMBER)


func spin(time: float) -> void:
	for i in fans.size():
		fans[i].rotation.y = time * (2.7 if i % 2 == 0 else -3.1)
