extends Node3D
## Build.MODS order. Each assembly faces +Z and is also usable outside the icon studio.

const K := preload("kit.gd")
static var finish: ShaderMaterial
const UP := Vector3(-PI / 2, 0, 0)
const SIDE := Vector3(0, PI / 2, 0)
const COAL := Color("1c1c34")
const STEEL := Color("444a68")
const GOLD := Color("ffc33a")
const BRASS := Color("d77c13")
const RED := Color("f12a2f")
const WINE := Color("a50e2c")
const JADE := Color("08bb81")
const TEAL := Color("00505c")
const BLUE := Color("135be8")
const SKY := Color("47b6ff")
const MINT := Color("04ffba")
const ICE := Color("29eaff")
const NAMES := [&"Overclock", &"Prism", &"Magnet", &"Ceramic", &"Scope", &"Fusion", &"Jets", &"Recovery",
	&"Shatter",&"CopperWing",&"Aftershock",&"Overpressure",
	&"Token",&"Abacus",&"Gourd",&"Parasol",&"IceLion",&"Heart",&"Skates",&"Tripod",&"Swallow",
	&"Quiver",&"Die",&"Drum",&"Spyglass",&"Sickle",&"Thread",&"Drill",&"Firework",&"Pendulum",
	&"Salvo",&"Compass",&"Fan",&"Knives",&"Mirror",&"Transformer",&"Coals",&"Wasp",&"Ice",
	&"Salamander",&"Seed",&"Pump",&"Eclipse",&"Buckler",&"Crane",&"Keep",&"Needle",&"Coolant"]


func _init(kind := 0) -> void:
	name = NAMES[kind]
	var body := K.new()
	match kind:
		0: _coil(body)
		1: _prism(body)
		2: _magnet(body)
		3: _armor(body)
		4: _scope(body)
		5: _rocket(body)
		6: _jets(body)
		7: _capacitor(body)
		8: _hammer(body)
		9: _wing(body)
		10: _reignite(body)
		11: _pressure(body)
		_:
			if kind<preload("res://battle/upgrades.gd").Id.SPLIT:
				preload("charms.gd").new().make(self,kind,body)
			else:
				preload("attachments.gd").new().make(self,kind,body)
	if not finish:
		finish = ShaderMaterial.new()
		finish.shader = preload("tool_steel.gdshader")
	body.finish(self, "Enamel",Vector3.ZERO,finish)


func _light(part: K, tint: Color, energy := 1.65) -> void:
	var lamp := part.finish(self, "Light", Vector3.ZERO, K.led(tint, energy))
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _charm(b: K, p: Vector3) -> void:
	b.block(p - Vector3(0, 0.1, 0), Vector3(0.044, 0.197, 0.046), WINE, 0.009)
	b.wheel(p - Vector3(0, 0.18, 0), 0.086, 0.07, RED)
	b.wheel(p - Vector3(0, 0.18, -0.044), 0.039, 0.056, GOLD)
	b.wheel(p - Vector3(0, 0.288, 0), 0.078, 0.095, MINT, UP)
	b.wheel(p - Vector3(0, 0.356, 0), 0.06, 0.039, GOLD, UP)
	for i in [-1, 0, 1]:
		b.block(p + Vector3(i * 0.061, -0.493, 0), Vector3(0.06, 0.242, 0.088),
				WINE if i == 0 else RED, 0.009, Vector3(0, 0, i * 0.154))


func _coil(b: K) -> void:
	var core := K.new()
	core.wheel(Vector3.ZERO, 0.295, 1.02, ICE, UP, 12)
	for s in [-1, 1]:
		b.block(Vector3(0.59, s * 0.493, 0), Vector3(0.231, 0.181, 0.479), GOLD)
		b.block(Vector3(0.681, s * 0.631, 0), Vector3(0.289, 0.165, 0.749), BRASS, 0.048)
		b.block(Vector3(0.733, s * 0.712, 0), Vector3(0.32, 0.092, 0.642), COAL, 0.03)
		for i in [-1, 0, 1]:
			core.block(Vector3(0.729, s * 0.765, i * 0.176), Vector3(0.177, 0.036, 0.106), ICE, 0.011)
			core.block(Vector3(0.729, s * 0.352 + i * 0.142, 0.364), Vector3(0.165, 0.1, 0.072), ICE, 0.021)
	b.block(Vector3(0.736, 0, 0), Vector3(0.382, 1.358, 0.733), STEEL, 0.095)
	b.block(Vector3(0.923, 0, 0), Vector3(0.09, 1.422, 0.696), COAL, 0.041)
	b.block(Vector3(0.661, 0, 0.364), Vector3(0.228, 0.24, 0.139), GOLD)
	for s in [-1, 1]:
		b.wheel(Vector3(0, s * 0.48, 0), 0.426, 0.125, BLUE, UP)
		b.wheel(Vector3(0, s * 0.567, 0), 0.5, 0.14, COAL, UP)
		b.wheel(Vector3(0, s * 0.62, 0), 0.511, 0.076, GOLD, UP)
		b.wheel(Vector3(0, s * 0.68, 0), 0.37, 0.085, STEEL, UP)
		core.wheel(Vector3(0, s * 0.738, 0), 0.243, 0.06, ICE, UP)
	# Continuous square-section copper helix, with flat facets and chamfered edges.
	var profile := PackedVector2Array([Vector2(0.34, -0.06), Vector2(0.435, -0.06),
			Vector2(0.465, -0.037), Vector2(0.465, 0.037), Vector2(0.435, 0.06),
			Vector2(0.34, 0.06), Vector2(0.315, 0.035), Vector2(0.315, -0.035)])
	var prev := PackedVector3Array()
	for i in 49:
		var a := TAU * i / 12.0
		var row := PackedVector3Array()
		for p in profile:
			row.append(Vector3(p.x * cos(a), p.y + (i - 24) * 0.02, p.x * sin(a)))
		if i:
			for j in row.size():
				var n := (j + 1) % row.size()
				b.surface.set_color(Color("ffac32") if j == 3 else Color("de5508"))
				b._tri(prev[j], prev[n], row[n])
				b._tri(prev[j], row[n], row[j])
		prev = row
	_light(core, ICE, 1.16)


func _prism(b: K) -> void:
	var facets := K.new()
	var rim := PackedVector3Array([Vector3(-0.65, -0.31, 0), Vector3(0.65, -0.31, 0),
			Vector3(0.6, -0.065, 0), Vector3(0.09, 0.82, 0), Vector3(-0.09, 0.82, 0), Vector3(-0.6, -0.065, 0)])
	var gem := PackedVector3Array([Vector3(-0.34, -0.15, 0.31), Vector3(0.34, -0.15, 0.31), Vector3(0, 0.5, 0.31)])
	var colors := ["ff929c", "fc2763", "ff80b4", "ffbfdc", "ff3d97", "9d0041"]
	var inside := [0, 1, 1, 2, 2, 0]
	for i in 6:
		var n := (i + 1) % 6
		facets.surface.set_color(Color(colors[i]))
		facets._tri(rim[i], rim[n], gem[inside[i]])
		if inside[i] != inside[n]:
			facets.surface.set_color(Color("f80e74") if i != 4 else Color("ff89af"))
			facets._tri(rim[n], gem[inside[n]], gem[inside[i]])
		facets._tri(rim[n], rim[i], Vector3(0, 0, -0.28))
	var peak := Vector3(-0.089, 0.038, 0.393)
	for i in 3:
		facets.surface.set_color(Color(["ff8bba", "fc006e", "c20056"][i]))
		facets._tri(gem[i], gem[(i + 1) % 3], peak)
	var cut := K.enamel.duplicate() as StandardMaterial3D
	cut.emission_enabled = true
	cut.emission = Color("e80057")
	cut.emission_energy_multiplier = 0.19
	var stone := facets.finish(self, "Trillion", Vector3(0, 0.528, 0), cut)
	stone.rotation.z = PI
	stone.scale = Vector3(1.21, 0.87, 1)
	var glint := K.new()
	for i in 3:
		var a := gem[i]
		var axis := gem[(i + 1) % 3] - a
		var roll := Vector3(0, 0, atan2(axis.y, axis.x))
		glint.block(a + axis * 0.5, Vector3(axis.length(), 0.012, 0.019), K.WHITE, 0.003, roll)
		var ray := rim[[0, 1, 3][i]] - a
		glint.wheel(a + ray * 0.5, 0.009, ray.length(), K.WHITE, Basis.looking_at(ray).get_euler())
	glint.finish(stone, "Edges", Vector3.ZERO, K.led(Color("ff67c2"), 2.63))
	b.wheel(Vector3(0, -0.52, 0), 0.581, 0.213, STEEL, UP)
	b.wheel(Vector3(0, -0.633, 0), 0.556, 0.076, BRASS, UP)
	b.wheel(Vector3(0, -0.371, 0), 0.241, 0.123, GOLD, UP)
	var pad := K.new()
	pad.wheel(Vector3(0, -0.308, 0), 0.178, 0.054, RED, UP)
	_light(pad, Color("fc0b59"), 3.1)
	b.block(Vector3(0, -0.527, 0.495), Vector3(0.542, 0.231, 0.148), GOLD, 0.057)
	var power := K.new()
	power.block(Vector3(0, -0.527, 0.569), Vector3(0.394, 0.116, 0.055), MINT)
	for s in [-1, 1]:
		var slope := Vector3(0, 0, -s * 0.843)
		b.block(Vector3(s * 0.432, -0.231, 0), Vector3(0.153, 0.591, 0.245), GOLD, 0.038, slope)
		b.block(Vector3(s * 0.611, 0.026, 0), Vector3(0.174, 0.306, 0.265), GOLD, 0.038)
		power.block(Vector3(s * 0.432, -0.231, 0.125), Vector3(0.045, 0.418, 0.039), MINT, 0.016, slope)
	_light(power, MINT)


func _magnet(b: K) -> void:
	_charm(b, Vector3(0.719, -0.013, -0.148))
	b.wheel(Vector3(0.679, 0, -0.187), 0.093, 0.12, GOLD, SIDE)
	b.block(Vector3(0, 0, -0.235), Vector3(1.03, 1.034, 0.413), COAL, 0.165)
	b.block(Vector3(0, 0.026, -0.064), Vector3(0.869, 0.824, 0.107), STEEL, 0.129)
	b.block(Vector3(0, 0.535, -0.312), Vector3(0.54, 0.26, 0.162), BRASS, 0.073)
	b.block(Vector3(0, 0.509, -0.218), Vector3(0.31, 0.124, 0.12), COAL)
	b.block(Vector3(0, -0.359, 0.142), Vector3(1.216, 0.536, 0.432), RED, 0.22, Vector3.ZERO, 0.042)
	b.block(Vector3(0, -0.144, 0.189), Vector3(0.56, 0.27, 0.35), COAL, 0.106)
	for s in [-1, 1]:
		b.block(Vector3(s * 0.441, -0.016, 0.142), Vector3(0.334, 0.691, 0.432), RED, 0.055)
		b.block(Vector3(s * 0.441, 0.339, 0.142), Vector3(0.356, 0.08, 0.455), GOLD, 0.027)
		b.block(Vector3(s * 0.441, 0.486, 0.142), Vector3(0.334, 0.216, 0.413), K.WHITE, 0.046)
		b.block(Vector3(s * 0.441, 0.593, 0.145), Vector3(0.216, 0.034, 0.293), K.PEARL, 0.011)
		b.block(Vector3(s * 0.574, -0.127, -0.256), Vector3(0.207, 0.509, 0.365), WINE, 0.067)
		b.wheel(Vector3(s * 0.377, -0.381, 0.36), 0.069, 0.056, GOLD)
	var field := K.new()
	for i in 2:
		field.block(Vector3(0, 0.105 + i * 0.125, 0), Vector3(0.284, 0.064, 0.036), ICE, 0.013)
	_light(field, ICE)


func _armor(b: K) -> void:
	var shield := PackedVector2Array([Vector2(0, -0.762), Vector2(0.515, -0.345), Vector2(0.636, 0.295),
			Vector2(0.217, 0.549), Vector2(-0.217, 0.549), Vector2(-0.636, 0.295), Vector2(-0.515, -0.345)])
	b.profile(Vector3.ZERO, shield, 0.461, BLUE, Vector3.ZERO, 0.052)
	b.block(Vector3(0, 0.512, 0), Vector3(0.659, 0.257, 0.47), COAL, 0.061)
	b.block(Vector3(0, 0.536, 0.21), Vector3(0.626, 0.1, 0.133), GOLD, 0.027)
	for s in [-1, 1]:
		var slope := Vector3(0, 0, s * 0.481)
		b.block(Vector3(s * 0.579, 0.336, 0), Vector3(0.358, 0.693, 0.557), K.WHITE, 0.093, slope, 0.033)
		b.block(Vector3(s * 0.69, 0.128, 0), Vector3(0.357, 0.082, 0.599), GOLD, 0.027, slope)
		b.wheel(Vector3(s * 0.525, 0.381, 0.279), 0.114, 0.036, BLUE)
		b.wheel(Vector3(s * 0.532, 0.391, 0.293), 0.061, 0.038, K.WHITE)
		b.wheel(Vector3(s * 0.511, 0.381, 0.307), 0.038, 0.04, BLUE)
		b.block(Vector3(s * 0.651, 0.279, 0.282), Vector3(0.162, 0.063, 0.041), BLUE, 0.025, slope)
		b.block(Vector3(s * 0.282, 0.171, 0.282), Vector3(0.542, 0.286, 0.135), K.WHITE, 0.054, slope)
		b.block(Vector3(s * 0.262, -0.258, 0.266), Vector3(0.569, 0.251, 0.133), K.PEARL, 0.067, slope)
		b.block(Vector3(s * 0.199, -0.441, 0.229), Vector3(0.449, 0.143, 0.084), K.WHITE, 0.035, slope)
	b.wheel(Vector3(0, 0.003, 0.375), 0.373, 0.143, GOLD)
	b.wheel(Vector3(0, 0.003, 0.455), 0.294, 0.077, TEAL)
	b.wheel(Vector3(0, 0.003, 0.511), 0.239, 0.083, JADE)
	b.block(Vector3(0, -0.521, 0.283), Vector3(0.338, 0.181, 0.126), GOLD, 0.053)
	b.block(Vector3(0, -0.521, 0.345), Vector3(0.184, 0.103, 0.045), STEEL, 0.025)
	var gem := K.new()
	gem.block(Vector3(0, 0.003, 0.558), Vector3(0.186, 0.186, 0.046), MINT, 0.013, Vector3(0, 0, PI / 4))
	_light(gem, MINT)


func _scope(b: K) -> void:
	_charm(b, Vector3(0.429, -0.131, -0.27))
	b.wheel(Vector3(0, 0, -0.126), 0.362, 1.089, COAL)
	b.wheel(Vector3(0, 0, -0.62), 0.415, 0.232, BRASS)
	b.wheel(Vector3(0, 0, -0.736), 0.43, 0.123, GOLD)
	b.wheel(Vector3(0, 0, -0.267), 0.401, 0.229, STEEL)
	b.wheel(Vector3(0, 0.39, -0.269), 0.17, 0.117, BRASS, UP)
	b.wheel(Vector3(0, 0.488, -0.269), 0.213, 0.122, GOLD, UP)
	b.wheel(Vector3(0, 0.553, -0.269), 0.13, 0.069, COAL, UP)
	for s in [-1, 1]:
		b.wheel(Vector3(s * 0.382, 0, -0.271), 0.172, 0.088, GOLD, SIDE)
		b.wheel(Vector3(s * 0.448, 0, -0.271), 0.124, 0.074, TEAL, SIDE)
		b.wheel(Vector3(s * 0.49, 0, -0.271), 0.077, 0.063, MINT, SIDE)
	b.block(Vector3(0, -0.429, -0.092), Vector3(0.398, 0.27, 0.622), STEEL, 0.039)
	b.block(Vector3(0, -0.574, -0.092), Vector3(0.613, 0.139, 0.743), COAL, 0.056)
	b.wheel(Vector3(0, 0, 0.272), 0.523, 0.511, GOLD, Vector3.ZERO, 12)
	b.wheel(Vector3(0, 0, 0.465), 0.543, 0.083, BRASS, Vector3.ZERO, 12)
	b.wheel(Vector3(0, 0, 0.561), 0.572, 0.136, GOLD, Vector3.ZERO, 12)
	b.wheel(Vector3(0, 0, 0.627), 0.469, 0.067, COAL, Vector3.ZERO, 12)
	b.wheel(Vector3(0, 0, 0.675), 0.392, 0.053, WINE, Vector3.ZERO, 12)
	b.wheel(Vector3(0, 0, 0.704), 0.316, 0.036, RED, Vector3.ZERO, 12)
	b.wheel(Vector3(0, 0, 0.724), 0.143, 0.044, WINE)
	var reticle := K.new()
	for i in 4:
		var a := i * PI / 2.0
		reticle.block(Vector3(cos(a) * 0.216, sin(a) * 0.216, 0.743), Vector3(0.249, 0.047, 0.031),
				K.WHITE, 0.01, Vector3(0, 0, a))
	reticle.wheel(Vector3(0, 0, 0.758), 0.048, 0.026, K.WHITE)
	reticle.block(Vector3(-0.166, 0.181, 0.735), Vector3(0.098, 0.057, 0.04), K.WHITE, 0.013, Vector3(0, 0, 0.712))
	_light(reticle, Color("ffdfaf"), 1.51)


func _rocket(b: K) -> void:
	b.wheel(Vector3(0, 0.138, 0), 0.342, 0.729, RED, UP)
	b.wheel(Vector3(0, 0.463, 0), 0.351, 0.096, GOLD, UP)
	b.wheel(Vector3(0, 0.581, 0), 0.295, 0.154, RED, UP)
	b.wheel(Vector3(0, 0.715, 0), 0.217, 0.141, RED, UP)
	b.wheel(Vector3(0, 0.828, 0), 0.114, 0.098, K.ORANGE, UP)
	b.wheel(Vector3(0, -0.149, 0), 0.357, 0.083, K.WHITE, UP)
	b.wheel(Vector3(0, -0.298, 0), 0.273, 0.209, COAL, UP)
	b.wheel(Vector3(0, -0.408, 0), 0.316, 0.083, GOLD, UP)
	b.wheel(Vector3(0, 0.171, 0.313), 0.181, 0.078, GOLD)
	b.wheel(Vector3(0, 0.171, 0.36), 0.122, 0.063, WINE)
	var fire := K.new()
	fire.wheel(Vector3(0, 0.171, 0.395), 0.084, 0.041, GOLD)
	for s in [-1, 1]:
		b.block(Vector3(s * 0.367, -0.172, -0.017), Vector3(0.21, 0.601, 0.243), WINE, 0.064, Vector3(0, 0, s * 0.45))
		b.block(Vector3(s * 0.462, -0.312, 0), Vector3(0.169, 0.408, 0.261), RED, 0.058)
		b.block(Vector3(s * 0.469, -0.456, 0), Vector3(0.183, 0.091, 0.27), GOLD, 0.019)
		b.block(Vector3(s * 0.169, -0.598, 0), Vector3(0.161, 0.337, 0.199), K.ORANGE)
	b.block(Vector3(0, -0.763, 0), Vector3(0.292, 0.677, 0.229), K.ORANGE, 0.086)
	b.block(Vector3(0, -0.641, 0.205), Vector3(0.084, 0.351, 0.066), K.WHITE, 0.04)
	fire.block(Vector3(0, -0.677, 0.12), Vector3(0.169, 0.465, 0.149), GOLD, 0.05)
	fire.block(Vector3(0, -0.531, 0), Vector3(0.403, 0.209, 0.381), GOLD, 0.081)
	_light(fire, Color("ff9605"), 3.15)


func _jets(b: K) -> void:
	b.block(Vector3(0, 0.135, -0.159), Vector3(0.782, 0.568, 0.582), COAL, 0.08)
	b.block(Vector3(0, 0.317, -0.118), Vector3(0.21, 0.548, 0.373), GOLD, 0.046)
	var blast := K.new()
	for s in [-1, 1]:
		var slope := Vector3(0, 0, -s * 0.628)
		b.block(Vector3(s * 0.584, 0.367, -0.232), Vector3(0.295, 0.879, 0.264), BLUE, 0.065, slope)
		b.block(Vector3(s * 0.684, 0.502, -0.097), Vector3(0.133, 0.428, 0.058), SKY, 0.032, slope)
		b.block(Vector3(s * 0.521, 0.244, -0.205), Vector3(0.327, 0.102, 0.371), GOLD, 0.032, slope)
		b.block(Vector3(s * 0.684, 0.269, -0.188), Vector3(0.162, 0.601, 0.217), K.WHITE, 0.054, slope)
		var p := Vector3(s * 0.346, -0.109, 0)
		b.wheel(p + Vector3(0, 0, -0.185), 0.324, 0.803, BLUE)
		b.wheel(p + Vector3(0, 0, -0.509), 0.347, 0.085, GOLD)
		b.wheel(p + Vector3(0, 0, 0.034), 0.357, 0.179, SKY)
		b.wheel(p + Vector3(0, 0, 0.133), 0.347, 0.145, BLUE)
		b.wheel(p + Vector3(0, 0, 0.241), 0.301, 0.15, COAL)
		b.wheel(p + Vector3(0, 0, 0.349), 0.334, 0.111, STEEL)
		b.wheel(p + Vector3(0, 0, 0.39), 0.339, 0.064, GOLD)
		b.wheel(p + Vector3(0, 0, 0.408), 0.268, 0.069, COAL)
		blast.wheel(p + Vector3(0, 0, 0.461), 0.201, 0.11, ICE)
		blast.wheel(p + Vector3(0, 0, 0.58), 0.139, 0.165, ICE)
		blast.wheel(p + Vector3(0, 0, 0.708), 0.071, 0.134, ICE)
	_light(blast, ICE, 2.18)


func _capacitor(b: K) -> void:
	_charm(b, Vector3(0.714, 0.246, -0.151))
	b.block(Vector3(0.643, 0.268, -0.172), Vector3(0.231, 0.189, 0.236), GOLD)
	b.block(Vector3(0, -0.053, 0), Vector3(1.001, 1.075, 0.689), TEAL, 0.132, Vector3.ZERO, 0.05)
	b.block(Vector3(0, -0.056, 0), Vector3(1.102, 0.881, 0.731), JADE, 0.116, Vector3.ZERO, 0.047)
	b.block(Vector3(0, -0.069, 0.347), Vector3(0.734, 0.734, 0.092), TEAL, 0.159)
	for s in [-1, 1]:
		b.block(Vector3(0, s * 0.526 - 0.061, 0), Vector3(1.133, 0.162, 0.771), STEEL, 0.061)
		b.block(Vector3(0, s * 0.421 - 0.061, 0), Vector3(1.112, 0.061, 0.752), MINT, 0.024)
		b.wheel(Vector3(s * 0.291, 0.604, 0), 0.201, 0.147, COAL, UP)
		b.wheel(Vector3(s * 0.291, 0.736, 0), 0.147, 0.154, GOLD, UP)
		b.block(Vector3(s * 0.386, -0.582, 0), Vector3(0.139, 0.205, 0.821), GOLD)
		b.block(Vector3(s * 0.386, 0.424, 0), Vector3(0.139, 0.205, 0.821), GOLD)
		for i in 3:
			b.block(Vector3(s * 0.545, 0.163 - 0.221 * i, 0), Vector3(0.49, 0.09, 0.062), TEAL, 0.025, SIDE)
	var mark := K.new()
	mark.block(Vector3(0, -0.062, 0.421), Vector3(0.554, 0.189, 0.086), K.WHITE, 0.022)
	mark.block(Vector3(0, -0.062, 0.425), Vector3(0.189, 0.554, 0.086), K.WHITE, 0.022)
	_light(mark, Color("e0fff6"), 1.23)


func _hammer(b: K) -> void:
	b.wheel(Vector3(0,-0.254,0),0.143,1.257,COAL,UP)
	b.wheel(Vector3(0,-0.791,0),0.198,0.145,GOLD,UP)
	for i in 3:
		b.wheel(Vector3(0,-0.588+i*0.18,0),0.165,0.089,SKY,UP)
	b.block(Vector3(0,0.35,0),Vector3(1.395,0.618,0.628),BLUE,0.081)
	var snow := K.new()
	for s in [-1,1]:
		b.block(Vector3(s*0.482,0.35,0),Vector3(0.159,0.753,0.741),GOLD,0.044)
		b.block(Vector3(s*0.66,0.35,0),Vector3(0.218,0.661,0.652),K.WHITE,0.043)
		snow.block(Vector3(s*0.778,0.35,0),Vector3(0.094,0.516,0.515),ICE,0.025)
	b.wheel(Vector3(0,0.35,0.319),0.358,0.097,COAL)
	b.wheel(Vector3(0,0.35,0.375),0.303,0.072,BLUE)
	for i in 3:
		snow.block(Vector3(0,0.35,0.43),Vector3(0.473,0.057,0.052),K.WHITE,0.019,Vector3(0,0,i*PI/3))
	_light(snow,ICE)


func _wing(b: K) -> void:
	var light := K.new()
	var purple := Color("6635be")
	for s in [-1,1]:
		var rot := Vector3(0,0,s*0.46)
		b.block(Vector3(s*0.436,0.045,-0.101),Vector3(0.593,0.725,0.306),STEEL,0.076,rot)
		for i in 3:
			var p := Vector3(s*(0.622-i*0.072),0.372-i*0.261,0)
			b.block(p,Vector3(0.708-i*0.138,0.263,0.342),GOLD,0.051,rot)
			b.block(p+Vector3.BACK*0.167,Vector3(0.652-i*0.138,0.162,0.078),K.WHITE,0.042,rot)
	b.block(Vector3.ZERO,Vector3(0.863,0.863,0.502),COAL,0.106,Vector3(0,0,PI/4))
	b.block(Vector3(0,0,0.208),Vector3(0.727,0.727,0.142),GOLD,0.088,Vector3(0,0,PI/4))
	b.block(Vector3(0,0,0.274),Vector3(0.604,0.604,0.127),purple,0.073,Vector3(0,0,PI/4))
	for s in [-1,1]:
		light.block(Vector3(s*0.035,s*0.134,0.365),Vector3(0.089,0.394,0.062),K.WHITE,0.022,Vector3(0,0,-0.827))
	light.block(Vector3(0,0,0.367),Vector3(0.334,0.087,0.065),K.WHITE,0.018)
	_light(light,Color("ddbaff"),1.93)


func _reignite(b: K) -> void:
	var flame := K.new()
	b.block(Vector3(0,-0.119,-0.064),Vector3(1.412,0.634,0.631),WINE,0.108)
	for s in [-1,1]:
		var x: float = s*0.358
		var p := Vector3(x,-0.208,0)
		b.wheel(p,0.356,0.832,COAL,UP)
		b.wheel(p+Vector3.UP*0.379,0.389,0.129,GOLD,UP)
		b.wheel(p+Vector3.DOWN*0.364,0.382,0.126,BRASS,UP)
		b.wheel(p+Vector3.DOWN*0.488,0.289,0.158,RED,UP)
		b.wheel(p+Vector3.UP*0.488,0.255,0.141,STEEL,UP)
		for i in 3:
			flame.block(Vector3(x+0.131*(i-1),-0.208,0.32),Vector3(0.076,0.403,0.093),K.ORANGE,0.018)
		var r := Vector3(0,0,s*0.282)
		b.block(Vector3(x,0.514,0),Vector3(0.324,0.485,0.224),K.ORANGE,0.073,r)
		b.block(Vector3(x*1.205,0.674,0),Vector3(0.158,0.326,0.149),RED,0.048,Vector3(0,0,-s*0.32))
		flame.block(Vector3(x,0.431,0.104),Vector3(0.159,0.311,0.111),GOLD,0.045,r)
	_light(flame,Color("ff860e"),2.42)


func _pressure(b: K) -> void:
	b.block(Vector3(0,-0.356,-0.103),Vector3(0.879,0.545,0.596),STEEL,0.065)
	b.block(Vector3(0,-0.574,-0.103),Vector3(1.013,0.19,0.737),GOLD,0.035)
	b.block(Vector3(0,-0.747,-0.1),Vector3(1.074,0.213,0.774),WINE,0.076)
	b.block(Vector3(0,0.118,-0.087),Vector3(1.091,0.836,0.704),COAL,0.142)
	var heat := K.new()
	for i in 4:
		var x := (i-1.5)*0.302
		var y := 0.442-absf(i-1.5)*0.083
		b.block(Vector3(x,y,-0.021),Vector3(0.284,0.51,0.794),RED,0.073)
		b.block(Vector3(x,y+0.026,0.354),Vector3(0.281,0.274,0.14),GOLD,0.044)
		b.block(Vector3(x,y-0.236,0.267),Vector3(0.279,0.203,0.332),WINE,0.037)
		heat.block(Vector3(x,y+0.026,0.438),Vector3(0.149,0.063,0.046),K.ORANGE,0.013)
	var r := Vector3(0,0,-0.772)
	b.block(Vector3(-0.338,-0.098,0.286),Vector3(0.388,0.754,0.353),RED,0.073,r)
	b.block(Vector3(-0.204,0.026,0.296),Vector3(0.396,0.102,0.365),GOLD,0.022,r)
	heat.block(Vector3(0,-0.693,0.319),Vector3(0.574,0.097,0.062),K.ORANGE,0.024)
	_light(heat,Color("ff903f"),2.56)
