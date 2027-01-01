extends RefCounted
## One opaque mesh and one emissive mesh form the permanent storefronts.
## Lantern pivots and steam are the only moving parts.

const K := preload("kit.gd")
const TOP := Vector3(-PI / 2, 0, 0)
const WOOD := Color("73303c")
const RED := Color("bf3026")
const DARK := Color("261c32")
const BLACK := Color("161426")
const JADE := Color("15958e")
const GOLD := Color("ffad27")
const BRASS := Color("b9722d")
const LACQUER := Color("332b43")
const TILES := Color("18716b")
const SLATE := Color("0e4245")
const STEEL := Color("68627d")
const FIRE := Color("ff6509")
const LEMON := Color("fff090")
const CYAN := Color("00d9de")
const IVORY := Color("fff8d9")
const STALLS := [
	[-4.65, 3.87, 2.81, 0],
	[-1.91, 1.54, 2.09, 4],
	[0.35, 2.91, 2.56, 2],
	[3.83, 3.79, 2.78, 3],
	[6.22, 0.95, 2.03, 4],
	[8.44, 3.47, 2.75, 5],
]

var solid := K.new()
var neon := K.new()


func build(parent: Node3D, glow: ShaderMaterial, extent: Vector2) -> void:
	for spec in STALLS:
		_shop(spec[0], spec[1], spec[2], spec[3])
	_truck(0.71)
	_service_yard()
	solid.finish(parent, "NightMarket")
	neon.finish(parent, "Storefronts", Vector3.ZERO, glow)
	for x in [-7.38, -3.29, 2.53, 6.21, 10.68]:
		_steam(parent, Vector3(x, 1.244, -8.749))
	for side in [-1, 1]:
		_steam(parent, Vector3((extent.x + 1.32) * side, 0.58, 1.42 * extent.y - 8.5))


func _shop(x: float, width: float, h: float, kind: int) -> void:
	var frame := Color("51232e") if kind != 4 else STEEL
	var half := width * 0.5
	solid.block(Vector3(x, h * 0.50, -10.21), Vector3(width, h, 2.17), DARK, 0.06)
	solid.block(Vector3(x, 0.195, -8.901), Vector3(width, 0.36, 0.73), BLACK, 0.044)
	if kind == 4:
		_coolers(x, width)
		return
	# Warm window light shines through individual backing slats.
	for i in 6:
		var u := x + (i - 2.5) * (width - 0.305) / 6.0
		var light_color := Color("9f470f") if kind == 2 else Color("3b1508")
		neon.block(Vector3(u, 1.39, -9.114), Vector3((width - 0.65) / 6, 1.295, 0.09), light_color)
	for y in [1.28, 1.56, 1.85]:
		solid.block(Vector3(x, y, -9.028), Vector3(width - 0.13, 0.052, 0.074), WOOD)
	for side in [-1, 1]:
		var edge: float = x + side * (half - 0.115)
		solid.block(Vector3(edge, h / 2, -8.988), Vector3(0.191, h, 0.347), frame)
		for y in [0.174, 0.763, h - 0.269]:
			solid.block(Vector3(edge, y, -8.98), Vector3(0.215, 0.096, 0.376), BRASS)
	# Stacked slate roof ending in upturned tips, with a lacquered wooden lip.
	solid.block(Vector3(x, h - 0.09, -9.63), Vector3(width + 0.015, 0.195, 1.885), frame)
	solid.block(Vector3(x, h + 0.041, -9.616), Vector3(width + 0.087, 0.183, 1.908), LACQUER)
	var tile_color := Color("254561") if kind == 0 else Color("5d304b") if kind == 5 else TILES
	solid.block(Vector3(x, h + 0.23, -9.775), Vector3(width - 0.249, 0.273, 1.387), tile_color)
	var count := int(width / 0.255)
	for i in count:
		var u := x + (i - (count - 1) * 0.5) * width / count
		var bend := 0.118 if i == 0 or i == count - 1 else 0.0
		solid.block(Vector3(u, h + 0.225 + bend, -9.439),
			Vector3(0.185, 0.141, 1.642), tile_color if i % 2 else SLATE, 0.024, Vector3(0.244 - bend, 0, 0))
		solid.block(Vector3(u, h + 0.041 + bend * 1.5, -8.642), Vector3(0.149, 0.151, 0.158), BRASS if bend else LACQUER)
	neon.block(Vector3(x, h - 0.197, -8.764), Vector3(width - 0.397, 0.039, 0.064), FIRE)
	if kind == 2:
		_gate(x, h)
		return
	# The stepped serving counter leaves a continuous clear edge at Z = -8.5.
	solid.block(Vector3(x, 0.36, -8.904), Vector3(width - 0.448, 0.517, 0.549), frame)
	solid.block(Vector3(x, 0.601, -8.871), Vector3(width - 0.379, 0.096, 0.671), BLACK)
	solid.block(Vector3(x, 0.654, -8.868), Vector3(width - 0.438, 0.083, 0.664), BRASS)
	for i in 3:
		var u := x + (i - 1) * (width - 0.562) / 3
		solid.block(Vector3(u, 0.304, -8.61), Vector3((width - 0.779) / 3, 0.404, 0.083), DARK)
		if i == 1:
			solid.block(Vector3(u, 0.301, -8.55), Vector3(0.287, 0.287, 0.048), RED, 0.014, Vector3(0, 0, PI / 4))
			neon.block(Vector3(u, 0.301, -8.522), Vector3(0.112, 0.112, 0.026), GOLD, 0.012, Vector3(0, 0, PI / 4))
		else:
			for k in 3:
				solid.block(Vector3(u, 0.197 + k * 0.114, -8.55), Vector3((width - 1.002) / 3, 0.043, 0.037), STEEL)
	_counter(x, kind)
	_sign(x, h, kind)


func _gate(x: float, h: float) -> void:
	solid.block(Vector3(x, 0.317, -8.998), Vector3(2.29, 0.571, 0.254), BLACK)
	for i in 5:
		solid.block(Vector3(x + (i - 2) * 0.49, 1.207, -8.968), Vector3(0.063, 1.96, 0.121), LACQUER)
	for i in 3:
		solid.block(Vector3(x + (i - 1) * 0.608, h - 0.555, -8.659),
			Vector3(0.583, 0.588 - 0.063 * (i % 2), 0.132), RED)
		neon.block(Vector3(x + (i - 1) * 0.608, h - 0.502, -8.58), Vector3(0.184, 0.184, 0.026), GOLD, 0.01, Vector3(0, 0, PI / 4))


func _coolers(x: float, width: float) -> void:
	var count := 2 if width > 1.2 else 1
	for j in count:
		var u := x + (j - (count - 1) * 0.5) * 0.722
		var h := 1.361 + 0.25 * j
		solid.block(Vector3(u, h * 0.5, -8.927), Vector3(0.695, h, 0.53), STEEL, 0.06)
		solid.block(Vector3(u, h * 0.5, -8.617), Vector3(0.581, h * 0.87, 0.102), BLACK)
		solid.block(Vector3(u, h * 0.29, -8.554), Vector3(0.437, h * 0.278, 0.047), LACQUER)
		for i in 4:
			neon.block(Vector3(u, h * 0.531 + i * 0.106, -8.556), Vector3(0.379, 0.034, 0.038), CYAN if i != 3 else GOLD)
		solid.block(Vector3(u, h, -8.946), Vector3(0.47, 0.126, 0.388), LACQUER)
		neon.block(Vector3(u, h + 0.077, -8.946), Vector3(0.28, 0.053, 0.179), CYAN)


func _truck(x: float) -> void:
	var paint := Color("aba5ab")
	solid.block(Vector3(x, 0.336, -8.866), Vector3(1.54, 0.364, 0.592), paint)
	solid.block(Vector3(x + 0.162, 0.708, -8.866), Vector3(1.196, 0.519, 0.59), paint, 0.071)
	solid.block(Vector3(x + 0.138, 0.991, -8.866), Vector3(1.127, 0.121, 0.6), STEEL)
	solid.block(Vector3(x - 0.493, 0.728, -8.866), Vector3(0.083, 0.443, 0.586), TILES, 0.01, Vector3(0, 0, -0.451))
	for i in 2:
		solid.block(Vector3(x + i * 0.541 - 0.125, 0.72, -8.572), Vector3(0.427, 0.312, 0.039), BLACK)
		solid.block(Vector3(x + i * 0.541 - 0.125, 0.72, -8.545), Vector3(0.36, 0.235, 0.019), SLATE)
		solid.wheel(Vector3(x + i * 0.985 - 0.508, 0.185, -8.591), 0.201, 0.159, BLACK, Vector3.ZERO, 12)
		solid.wheel(Vector3(x + i * 0.985 - 0.508, 0.185, -8.51), 0.108, 0.032, STEEL)
	neon.block(Vector3(x - 0.746, 0.401, -8.56), Vector3(0.127, 0.109, 0.073), LEMON)
	neon.block(Vector3(x + 0.301, 1.111, -8.874), Vector3(0.275, 0.139, 0.173), FIRE)


func _service_yard() -> void:
	for x in [-7.41, 10.84]:
		for i in 2:
			var u: float = x + 0.441 * i
			solid.block(Vector3(u, 0.346, -8.881), Vector3(0.41, 0.673, 0.614), STEEL)
			solid.block(Vector3(u, 0.352, -8.567), Vector3(0.297, 0.517, 0.061), LACQUER)
			neon.block(Vector3(u, 0.496, -8.53), Vector3(0.172, 0.039, 0.031), FIRE)
		solid.wheel(Vector3(x, 0.916, -8.921), 0.202, 0.471, LACQUER, TOP)
		solid.wheel(Vector3(x, 1.169, -8.921), 0.223, 0.101, STEEL, TOP)


func _counter(x: float, kind: int) -> void:
	var drum_x := x - 1.11
	for j in 2:
		var pot := Vector3(drum_x, 0.762 + j * 0.141, -8.836)
		solid.wheel(pot, 0.299, 0.132, BRASS if kind == 3 else STEEL, TOP)
		solid.wheel(pot + Vector3.UP * 0.069, 0.316, 0.039, DARK if kind == 0 else GOLD, TOP)
	neon.wheel(Vector3(drum_x, 0.986, -8.837), 0.224, 0.022, FIRE, TOP)
	var tray := x + 0.036
	solid.block(Vector3(tray, 0.729, -8.806), Vector3(1.484, 0.073, 0.466), BLACK)
	for i in 7:
		for j in 2:
			var at := Vector3(tray + (i - 3) * 0.204, 0.836, -8.722 - j * 0.17)
			solid.block(at, Vector3(0.183, 0.163, 0.161), IVORY if kind != 5 else RED, 0.039)
			solid.block(at + Vector3.UP * 0.104, Vector3(0.083, 0.069, 0.082), GOLD)
	for i in 3:
		solid.block(Vector3(x + 1.072, 0.762 + i * 0.142, -8.786), Vector3(0.228, 0.131, 0.167), RED if i % 2 else BRASS)


func _stroke(a: Vector2, b: Vector2, z: float, color: Color, weight := 0.052) -> void:
	var mid := (a + b) * 0.5
	neon.block(Vector3(mid.x, mid.y, z), Vector3(a.distance_to(b) + weight * 0.58, weight, 0.052),
		color, 0.013, Vector3(0, 0, (b - a).angle()))


func _neon_path(center: Vector2, points: PackedVector2Array, color: Color, thickness := 0.046) -> void:
	for i in range(1, points.size()):
		_stroke(center + points[i - 1], center + points[i], -8.543, color, thickness)


func _sign(x: float, h: float, kind: int) -> void:
	var y := h - 0.849
	var z := -8.556
	var center := Vector2(x, y)
	var at := Vector3(x, y, z - 0.085)
	var w := 1.804 if kind != 5 else 1.49
	solid.block(at - Vector3.BACK * 0.089, Vector3(w + 0.227, 1.42, 0.205), BLACK, 0.065)
	neon.block(at, Vector3(w + 0.089, 1.327, 0.059), Color("ff7109"), 0.058)
	solid.block(at + Vector3.BACK * 0.04, Vector3(w, 1.216, 0.047), Color("441625"), 0.057)
	for side in [-1, 1]:
		for row in [-1, 1]:
			neon.block(at + Vector3((w * 0.5 + 0.014) * side, 0.644 * row, 0.077), Vector3(0.092, 0.091, 0.043), GOLD)
	if kind == 0:
		_neon_path(center, PackedVector2Array([
			Vector2(-0.477, 0.063), Vector2(-0.388, -0.15), Vector2(-0.229, -0.32),
			Vector2(0.225, -0.32), Vector2(0.389, -0.15), Vector2(0.477, 0.063),
			Vector2(-0.477, 0.063)]), LEMON)
		_stroke(center + Vector2(-0.19, -0.415), center + Vector2(0.19, -0.415), z, GOLD)
		for i in 2:
			_stroke(center + Vector2(-0.021 + i * 0.122, 0.081), center + Vector2(0.357 + i * 0.206, 0.465), z, LEMON, 0.052)
		for i in 4:
			var q := center + Vector2(-0.427 + 0.116 * i, 0.087)
			_neon_path(q, PackedVector2Array([Vector2.ZERO, Vector2(0.056, 0.082), Vector2(0.116, 0.0)]), GOLD, 0.033)
	elif kind == 3:
		_neon_path(center, PackedVector2Array([
			Vector2(-0.061, 0.286), Vector2(-0.26, 0.224), Vector2(-0.426, 0.074),
			Vector2(-0.477, -0.106), Vector2(-0.406, -0.234), Vector2(-0.232, -0.329),
			Vector2(0.245, -0.329), Vector2(0.406, -0.234), Vector2(0.477, -0.106),
			Vector2(0.426, 0.074), Vector2(0.26, 0.224), Vector2(0.061, 0.286),
			Vector2(0.125, 0.435), Vector2.ZERO + Vector2(0, 0.389),
			Vector2(-0.126, 0.435), Vector2(-0.061, 0.286)]), LEMON)
		for i in [-1, 0, 1]:
			_stroke(center + Vector2(0.047 * i, 0.238), center + Vector2(0.155 * i, 0.048), z, LEMON, 0.044)
		_stroke(center + Vector2(-0.264, -0.214), center + Vector2(0.264, -0.214), z, GOLD, 0.032)
	else:
		_neon_path(center, PackedVector2Array([
			Vector2(-0.343, 0.189), Vector2(0.327, 0.189), Vector2(0.327, 0.087),
			Vector2(-0.343, 0.087), Vector2(-0.343, 0.189)]), LEMON)
		_neon_path(center, PackedVector2Array([
			Vector2(-0.273, 0.072), Vector2(-0.214, -0.434), Vector2(0.189, -0.434),
			Vector2(0.274, 0.072)]), LEMON)
		_neon_path(center, PackedVector2Array([Vector2(0, 0.2), Vector2(0.122, 0.46), Vector2(0.373, 0.46)]), GOLD, 0.076)
		_stroke(center + Vector2(-0.177, -0.089), center + Vector2(0.171, -0.089), z, GOLD, 0.035)
		for i in 3:
			neon.wheel(Vector3(x + (i - 1) * 0.113, y - 0.219 - 0.092 * (i % 2), z + 0.013), 0.053, 0.022, LEMON)


func lantern(parent: Node3D, material: ShaderMaterial) -> Node3D:
	var hook := K.pivot(parent, "Lantern")
	var metal := K.new()
	var silk := K.new()
	metal.block(Vector3(0, -0.109, 0), Vector3(0.04, 0.25, 0.041), BLACK)
	for y in [-0.219, -0.803]:
		metal.wheel(Vector3(0, y, 0), 0.173, 0.099, BRASS, TOP)
	silk.wheel(Vector3(0, -0.517, 0), 0.226, 0.522, Color("d62406"), TOP)
	silk.wheel(Vector3(0, -0.517, 0), 0.266, 0.361, Color("fa4107"), TOP)
	silk.wheel(Vector3(0, -0.517, 0), 0.282, 0.202, Color("ff6513"), TOP)
	for y in [-0.393, -0.628]:
		silk.wheel(Vector3(0, y, 0), 0.273, 0.031, FIRE, TOP)
	for y in [-0.273,-0.761]:
		metal.wheel(Vector3(0,y,0),0.235,0.028,GOLD,TOP)
	# Slender ribs follow the facets of the paper shade.
	for i in 8:
		var a := TAU*(i+0.5)/8.0
		var radial := Vector3(sin(a),0,cos(a))
		metal.block(radial*0.273-Vector3.UP*0.517,Vector3(0.014,0.369,0.018),WOOD,0.003,Vector3(0,a,0),0.003)
		for s in [-1,1]:
			metal.block(radial*0.253+Vector3.UP*(s*0.206-0.517),Vector3(0.015,0.106,0.019),BRASS,0.003,Vector3(-s*0.49,a,0),0.003)
	for side in [-1,1]:
		metal.block(Vector3(0.158*side,-0.52,0.209),Vector3(0.019,0.39,0.027),WOOD)
		metal.block(Vector3(0.058*side,-0.986,0),Vector3(0.024,0.219,0.043),GOLD)
	metal.block(Vector3(0, -0.946, 0), Vector3(0.103, 0.214, 0.112), RED)
	metal.wheel(Vector3(0,-0.87,0),0.086,0.041,GOLD,TOP)
	metal.wheel(Vector3(0,-1.042,0),0.068,0.037,JADE,TOP)
	silk.block(Vector3(-0.075, -0.459, 0.261), Vector3(0.043, 0.218, 0.035), GOLD)
	metal.finish(hook, "Tassel")
	silk.finish(hook, "Silk", Vector3.ZERO, material)
	return hook


func _steam(parent: Node3D, at: Vector3, size := 1.0) -> void:
	var plume := GPUParticles3D.new()
	plume.position = at
	plume.amount = 9
	plume.lifetime = 1.48
	plume.preprocess = 1.37
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var steam := ParticleProcessMaterial.new()
	steam.direction = Vector3(0.177, 1, 0.10)
	steam.gravity = Vector3(0.154, 0.267, 0.035)
	steam.spread = 13.0
	steam.initial_velocity_min = 0.696 * size
	steam.initial_velocity_max = 1.139 * size
	steam.scale_min = 0.071 * size
	steam.scale_max = 0.194 * size
	var alpha := Gradient.new()
	alpha.colors = PackedColorArray([Color(1, 0.85, 0.7, 0), Color(1, 0.83, 0.71, 0.54), Color(1, 1, 1, 0)])
	alpha.offsets = PackedFloat32Array([0.0, 0.139, 1.0])
	var ramp := GradientTexture1D.new()
	ramp.gradient = alpha
	steam.color_ramp = ramp
	plume.process_material = steam
	var puff := BoxMesh.new()
	var vapor := StandardMaterial3D.new()
	vapor.vertex_color_use_as_albedo = true
	vapor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = vapor
	plume.draw_pass_1 = puff
	parent.add_child(plume)
