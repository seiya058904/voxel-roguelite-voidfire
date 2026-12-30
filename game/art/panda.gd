extends "runner.gd"
## Local +Z faces forward. The parent controls translation and uniform scale.

const COAL := Color("171322")
const SOOT := Color("302837")
const SHADOW := Color("100d18")
const FUR := Color("fff8ef")
const SNOW := Color("fffefc")
const SCARLET := Color("e81d22")
const GARNET := Color("9e1021")
const HONEY := Color("ffbc27")
const JADE := Color("00ffd0")
const BRASS := Color("bd620f")
const HIP := 0.352

var smile: MeshInstance3D
var glance: MeshInstance3D
var headset: Node3D
var cloth := ShaderMaterial.new()
var pads: Array[Node3D] = []
var wrists: Array[Node3D] = []


func _ready() -> void:
	phase_offset = 0.5 # Start the stride with the far paw leading.
	torso = K.pivot(self, "Jacket")
	_jacket()
	_face()
	_earpiece()
	for side in [-1, 1]:
		_arm(side)
		_leg(side)
	cloth.shader = preload("jacket.gdshader")
	for part: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		if part.material_override == K.enamel:
			part.material_override = cloth
	pose(0.0)


func _face() -> void:
	head = K.pivot(torso, "Head", Vector3(0, 0.847, 0))
	var fur := K.new()
	var mask := K.new()
	var irises := K.new()
	var pupils := K.new()
	fur.block(Vector3(0, 0.552, -0.02), Vector3(1.537, 1.072, 1.126), FUR, 0.085, Vector3.ZERO, 0.027)
	fur.block(Vector3(0, 0.238, 0.042), Vector3(1.383, 0.451, 1.078), SNOW, 0.079)
	fur.block(Vector3(0, 1.147, -0.068), Vector3(0.296, 0.172, 0.308), SNOW, 0.01)
	fur.block(Vector3(-0.172, 1.093, -0.021), Vector3(0.136, 0.126, 0.218), FUR, 0.008)
	# Layer the dark eye surrounds and separate brow ridges over the white face.
	var patch := PackedVector2Array([
		Vector2(0.118, 0.392), Vector2(0.645, 0.337), Vector2(0.698, 0.38),
		Vector2(0.698, 0.829), Vector2(0.592, 0.884), Vector2(0.118, 0.666)])
	var brow := PackedVector2Array([
		Vector2(0.114, 0.546), Vector2(0.602, 0.81), Vector2(0.602, 0.97), Vector2(0.114, 0.679)])
	for s in [1, -1]:
		fur.block(Vector3(s * 0.749, 0.364, 0.131), Vector3(0.183, 0.435, 0.815), FUR, 0.041)
		fur.block(Vector3(s * 0.677, 0.241, 0.505), Vector3(0.201, 0.239, 0.246), SNOW, 0.028)
		fur.block(Vector3(s * 0.475, 0.242, 0.592), Vector3(0.189, 0.063, 0.026), Color("ffc4b5"), 0.023)
		# Stepped ears with a thin shadow line around the inner block.
		mask.block(Vector3(s * 0.652, 1.14, -0.274), Vector3(0.456, 0.421, 0.285), COAL, 0.013)
		mask.block(Vector3(s * 0.652, 1.347, -0.274), Vector3(0.287, 0.142, 0.276), SOOT, 0.012)
		mask.block(Vector3(s * 0.883, 1.155, -0.274), Vector3(0.141, 0.239, 0.273), COAL, 0.01)
		mask.block(Vector3(s * 0.665, 1.149, -0.129), Vector3(0.263, 0.249, 0.038), SHADOW, 0.036)
		mask.block(Vector3(s * 0.675, 1.128, -0.108), Vector3(0.179, 0.174, 0.026), SOOT, 0.015)
		mask.block(Vector3(s * 0.679, 1.151, -0.085), Vector3(0.118, 0.094, 0.029), Color("753643"), 0.014)
		mask.block(Vector3(s * 0.679, 1.197, -0.077), Vector3(0.064, 0.026, 0.033), Color("b26045"), 0.004)
		if s < 0:
			for outline in [patch, brow]:
				for i in outline.size():
					outline[i].x *= -1
				outline.reverse()
		mask.profile(Vector3(0, 0, 0.579), patch, 0.107, COAL)
		mask.profile(Vector3(0, 0, 0.674), brow, 0.093, SHADOW)
		irises.block(Vector3(s * 0.315, 0.009, 0), Vector3(0.224, 0.271, 0.027), JADE, 0.021)
		pupils.block(Vector3(s * 0.275, 0.007, 0.016), Vector3(0.109, 0.144, 0.024), SHADOW, 0.019)
		pupils.block(Vector3(s * 0.303, 0.049, 0.033), Vector3(0.046, 0.048, 0.013), SNOW, 0.002)
	# Muzzle, nose and open grin are real depth layers, readable from the side.
	fur.block(Vector3(0, 0.24, 0.63), Vector3(0.541, 0.439, 0.245), SNOW, 0.068)
	mask.profile(Vector3(0, 0, 0.781), PackedVector2Array([
		Vector2(-0.084, 0.334), Vector2(0.089, 0.334), Vector2(0.132, 0.425),
		Vector2(-0.132, 0.425)]), 0.096, SHADOW)
	mask.block(Vector3(0, 0.309, 0.767), Vector3(0.037, 0.097, 0.044), SHADOW, 0.003)
	var grin := K.new()
	grin.profile(Vector3.ZERO, PackedVector2Array([
		Vector2(-0.157, -0.151), Vector2(-0.10,-0.197), Vector2(0.084,-0.197),
		Vector2(0.142,-0.172), Vector2(0.211,-0.023), Vector2(-0.219,0.01)]), 0.038, SHADOW)
	grin.block(Vector3(-0.021,-0.148,0.023), Vector3(0.217,0.078,0.019), Color("ff4766"), 0.031)
	grin.block(Vector3(0.116,-0.046,0.024), Vector3(0.054,0.051,0.026), SNOW, 0.015)
	smile = grin.finish(head,"Grin",Vector3(0,0.289,0.759))
	fur.finish(head, "Fur")
	mask.finish(head, "Markings")
	eyes = K.pivot(head, "Eyes", Vector3(0, 0.546, 0.644))
	irises.finish(eyes, "Jade", Vector3.ZERO, K.led(JADE, 1.05))
	glance = pupils.finish(eyes, "Pupils")


func _earpiece() -> void:
	# A single brass receiver leaves both ear silhouettes intact from above.
	var shell := K.new()
	var jade := K.new()
	var at := Vector3(0.776,0.598,-0.232)
	shell.wheel(at,0.274,0.116,COAL,SIDE,10)
	shell.wheel(at + Vector3.RIGHT*0.075,0.231,0.085,BRASS,SIDE,10)
	shell.wheel(at + Vector3.RIGHT*0.123,0.194,0.065,HONEY,SIDE,10)
	shell.wheel(at + Vector3.RIGHT*0.155,0.146,0.035,SHADOW,SIDE,10)
	jade.wheel(at + Vector3.RIGHT*0.174,0.093,0.032,JADE,SIDE,10)
	shell.block(Vector3(0.817,0.444,0.057),Vector3(0.067,0.108,0.287),COAL,0.019)
	shell.block(Vector3(0.844,0.405,0.267),Vector3(0.082,0.146,0.278),HONEY,0.03)
	shell.block(Vector3(0.852,0.401,0.368),Vector3(0.093,0.141,0.154),COAL,0.024)
	jade.block(Vector3(0.89,0.414,0.354),Vector3(0.027,0.065,0.087),JADE,0.01)
	headset = K.pivot(head,"Receiver")
	shell.finish(headset,"Brass")
	jade.finish(headset,"Charge",Vector3.ZERO,K.led(JADE,1.39))


func _jacket() -> void:
	var body := K.new()
	body.block(Vector3(0, 0.07, 0), Vector3(1.029, 0.331, 0.659), COAL, 0.094)
	body.block(Vector3(0, 0.448, 0), Vector3(1.173, 0.68, 0.718), GARNET, 0.081)
	body.block(Vector3(0, 0.443, 0.367), Vector3(0.548, 0.543, 0.089), FUR)
	body.block(Vector3(0, 0.718, 0.011), Vector3(0.91, 0.277, 0.804), COAL, 0.061)
	body.block(Vector3(0, 0.429, 0.409), Vector3(0.014, 0.39, 0.014), K.PEARL, 0.002)
	for i in 2:
		var y := 0.324 + i * 0.177
		body.block(Vector3(0, y, 0.431), Vector3(0.295, 0.069, 0.052), HONEY, 0.013)
		for s in [-1, 1]:
			body.block(Vector3(s * 0.123, y, 0.451), Vector3(0.069, 0.098, 0.053), K.GOLD, 0.009)
	body.block(Vector3(0, 0.164, 0.021), Vector3(1.191, 0.179, 0.833), SHADOW)
	body.block(Vector3(0, 0.164, 0.454), Vector3(0.298, 0.178, 0.072), HONEY, 0.019)
	body.block(Vector3(0, 0.164, 0.495), Vector3(0.188, 0.088, 0.025), COAL, 0.008)
	body.block(Vector3(0.039, 0.164, 0.515), Vector3(0.121, 0.039, 0.017), K.GOLD, 0.006)
	for s in [-1, 1]:
		body.block(Vector3(s * 0.443, 0.461, 0), Vector3(0.381, 0.678, 0.829), SCARLET, 0.065)
		body.block(Vector3(s * 0.275, 0.438, 0.42), Vector3(0.071, 0.633, 0.055), HONEY, 0.011)
		body.block(Vector3(s * 0.476, 0.155, 0.425), Vector3(0.312, 0.075, 0.037), HONEY, 0.011)
		body.block(Vector3(s * 0.502, 0.159, 0.451), Vector3(0.074, 0.087, 0.036), K.GOLD, 0.011)
		body.block(Vector3(s * 0.468, 0.701, 0.129), Vector3(0.393, 0.144, 0.651), GARNET)
		body.block(Vector3(s * 0.389, 0.461, -0.528), Vector3(0.105, 0.459, 0.308), HONEY, 0.018)
		body.block(Vector3(s * 0.463, 0.551, -0.509), Vector3(0.141, 0.119, 0.147), K.GOLD, 0.021)
	# Three charge slits keep the rear silhouette legible in the overhead view.
	body.block(Vector3(0, 0.451, -0.462), Vector3(0.828, 0.724, 0.329), GARNET, 0.094)
	body.block(Vector3(0, 0.451, -0.63), Vector3(0.676, 0.596, 0.116), SCARLET, 0.068)
	body.block(Vector3(0, 0.451, -0.698), Vector3(0.543, 0.453, 0.112), COAL, 0.045)
	for h in [0.176, 0.722]:
		body.block(Vector3(0, h, -0.689), Vector3(0.345, 0.078, 0.085), HONEY, 0.016)
	var vents := K.new()
	for i in 3:
		vents.block(Vector3(0, 0.32 + 0.132 * i, -0.755), Vector3(0.367, 0.082, 0.041), JADE, 0.014)
	vents.finish(torso, "Backpack", Vector3.ZERO, K.led(JADE, 1.42))
	# Four golden petals and a ruby center echo the fastenings on the weapon.
	for i in 4:
		var offset := Vector3(cos(i * PI / 2), sin(i * PI / 2), 0) * 0.079
		body.wheel(Vector3(-0.462, 0.414, 0.425) + offset, 0.059, 0.032, HONEY)
		body.wheel(Vector3(-0.462, 0.414, 0.443) + offset, 0.032, 0.014, GARNET)
	body.wheel(Vector3(-0.462, 0.414, 0.454), 0.043, 0.022, HONEY)
	# Retaining latches and a six-point repair socket on the belt.
	for s in [-1,1]:
		body.block(Vector3(s*0.487,0.716,-0.598),Vector3(0.171,0.183,0.246),BRASS)
		body.block(Vector3(s*0.482,0.509,-0.693),Vector3(0.112,0.424,0.102),HONEY)
		body.block(Vector3(s*0.501,0.777,0.239),Vector3(0.276,0.078,0.347),SCARLET,0.047)
	body.wheel(Vector3(0.466,0.452,0.442),0.105,0.073,HONEY,Vector3.ZERO,6)
	body.wheel(Vector3(0.466,0.452,0.478),0.047,0.042,COAL,Vector3.ZERO,6)
	body.block(Vector3(0.463,0.355,0.451),Vector3(0.064,0.156,0.033),HONEY,0.014)
	body.finish(torso, "BroideredCoat")


func _arm(side: int) -> void:
	var sleeve := K.new()
	sleeve.block(Vector3(0, -0.134, 0), Vector3(0.474, 0.519, 0.557), GARNET, 0.079)
	sleeve.block(Vector3(0, -0.066, 0.014), Vector3(0.49, 0.399, 0.561), SCARLET, 0.07)
	sleeve.block(Vector3(0, -0.331, 0), Vector3(0.482, 0.075, 0.539), COAL, 0.021)
	sleeve.wheel(Vector3(side*0.201,-0.108,0),0.183,0.15,GARNET,SIDE)
	sleeve.wheel(Vector3(side*0.275,-0.108,0),0.142,0.043,HONEY,SIDE)
	sleeve.wheel(Vector3(side*0.301,-0.108,0),0.079,0.031,SHADOW,SIDE,6)
	var arm := sleeve.finish(torso, "Shoulder%d" % side, Vector3(side * 0.753, 0.588, 0))
	arms.append(arm)
	var hand := K.new()
	hand.block(Vector3(0, -0.081, 0), Vector3(0.494, 0.241, 0.539), FUR, 0.041)
	hand.block(Vector3(0, -0.331, 0), Vector3(0.436, 0.374, 0.481), COAL, 0.048)
	hand.block(Vector3(0, -0.307, 0.217), Vector3(0.38, 0.177, 0.112), BRASS, 0.037)
	hand.block(Vector3(0, -0.289, 0.285), Vector3(0.259, 0.042, 0.024), HONEY, 0.008)
	hand.wheel(Vector3(side*0.232,-0.304,0),0.174,0.093,BRASS,SIDE)
	hand.wheel(Vector3(side*0.29,-0.304,0),0.139,0.065,HONEY,SIDE)
	hand.wheel(Vector3(side*0.327,-0.304,0),0.079,0.048,SHADOW,SIDE,6)
	hand.wheel(Vector3(side*0.354,-0.304,0),0.043,0.027,JADE,SIDE,6)
	hand.block(Vector3(-side * 0.184, -0.302, 0.143), Vector3(0.164, 0.192, 0.182), SHADOW)
	for i in 3:
		hand.block(Vector3(side * 0.122, -0.438, -0.139 + 0.143 * i), Vector3(0.18, 0.237, 0.132), SOOT, 0.023)
		hand.block(Vector3(side * 0.196, -0.485, -0.139 + 0.143 * i), Vector3(0.094, 0.106, 0.112), HONEY, 0.021)
	hand.block(Vector3(0,-0.204,0),Vector3(0.459,0.066,0.504),BRASS,0.011)
	hand.block(Vector3(0,-0.079,0.275),Vector3(0.258,0.147,0.057),COAL,0.031)
	hand.block(Vector3(0,-0.082,0.311),Vector3(0.154,0.077,0.029),JADE,0.014)
	wrists.append(hand.finish(arm, "Cuff", Vector3(0, -0.376, 0)))


func _leg(side: int) -> void:
	var thigh := K.new()
	thigh.block(Vector3(0, -0.209, 0), Vector3(0.447, 0.484, 0.454), COAL, 0.055)
	thigh.block(Vector3(0, -0.412, 0), Vector3(0.461, 0.156, 0.451), SOOT, 0.025)
	var hip := thigh.finish(self, "Hip%d" % side, Vector3(side * HIP, 0, 0))
	thighs.append(hip)
	var shin := K.new()
	shin.wheel(Vector3.ZERO, 0.198, 0.421, SHADOW, SIDE)
	shin.block(Vector3(0, -0.21, 0), Vector3(0.472, 0.409, 0.464), COAL)
	shin.block(Vector3(0, -0.252, 0), Vector3(0.527, 0.229, 0.516), SCARLET)
	shin.block(Vector3(0, -0.341, 0), Vector3(0.548, 0.081, 0.548), HONEY, 0.012)
	shins.append(shin.finish(hip, "Knee", Vector3(0, -THIGH, 0)))
	var boot := K.new()
	boot.block(Vector3(0, -0.146, 0.071), Vector3(0.634, 0.189, 0.879), SHADOW, 0.041)
	boot.block(Vector3(0, 0.022, 0.062), Vector3(0.624, 0.244, 0.834), FUR, 0.066)
	boot.block(Vector3(0, 0.121, -0.025), Vector3(0.581, 0.179, 0.642), FUR)
	boot.block(Vector3(0, -0.059, 0.464), Vector3(0.646, 0.301, 0.163), SOOT, 0.054)
	boot.block(Vector3(0, -0.057, 0.542), Vector3(0.478, 0.198, 0.044), SHADOW, 0.026)
	boot.wheel(Vector3(0, -0.013, -0.337), 0.206, 0.165, BRASS)
	boot.wheel(Vector3(0, -0.013, -0.419), 0.161, 0.046, COAL)
	for i in 3:
		boot.block(Vector3(0, -0.23, -0.223 + 0.272 * i), Vector3(0.552, 0.041, 0.198), SOOT, 0.01)
	boots.append(boot.finish(shins[-1], "Pump", Vector3(0, -SHIN, 0)))
	var glow := K.new()
	glow.block(Vector3(0, -0.054, 0.565), Vector3(0.372, 0.099, 0.02), JADE, 0.011)
	glow.block(Vector3(0, -0.245, 0.33), Vector3(0.331, 0.012, 0.148), JADE, 0.004)
	glow.wheel(Vector3(0, -0.013, -0.443), 0.114, 0.033, JADE)
	glow.finish(boots[-1], "Jets", Vector3.ZERO, K.led(JADE, 2.0))
	var pad := MeshInstance3D.new()
	pad.mesh = PlaneMesh.new()
	var shade := ShaderMaterial.new()
	shade.shader = preload("panda_shadow.gdshader")
	shade.render_priority = -27
	pad.material_override = shade
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pad)
	pads.append(pad)


func pose(time: float, run := 1.0, hurt := 0.0) -> void:
	var movement := clampf(run, 0.0, 1.0)
	super.pose(time, movement)
	var impact := clampf(hurt,0.0,1.0)
	cloth.set_shader_parameter("hit",impact)
	var idle := 1.0 - movement
	var stretch := idle * sin(time * 3.6)
	torso.rotation *= movement
	torso.rotation.y -= 0.152 * movement
	torso.rotation.y += 0.033 * sin(time * 1.8) * idle
	head.rotation.x = lerpf(-0.138, head.rotation.x, movement)
	head.rotation.y = lerpf(0.046 * sin(time * 1.8), head.rotation.y + 0.152, movement)
	head.rotation.x += stretch * 0.028 + impact * 0.158
	head.rotation.z = head.rotation.z * movement - impact * 0.136 + 0.042 * stretch
	torso.rotation.x -= impact * 0.272
	eyes.scale.y *= 1.0 - 0.84 * impact
	glance.position.x = 0.016 * idle * sin(time * 2.7)
	smile.scale.y = lerpf(0.955 + stretch*0.076,0.543,movement) * (1.0 - impact * 0.816)
	for i in 2:
		arms[i].rotation.z = (2 * i - 1) * (lerpf(0.223 + stretch*0.021, 0.675, movement) + impact * 0.218)
		arms[i].rotation.x = lerpf(0.038 - stretch*0.098, arms[i].rotation.x * 0.76, movement)
		wrists[i].rotation.x = lerpf(-0.643 + stretch*0.073,-0.945,movement) - impact*0.41
		var sole := thighs[i].transform * shins[i].transform * boots[i].position
		pads[i].position = Vector3(sole.x,0.015-position.y,sole.z+0.058)
		var ground := 1.0 - smoothstep(0.26,0.779,position.y+sole.y)
		pads[i].scale = Vector3(0.58,1.0,0.721) * (0.375 + ground*0.625)


func inspect_gun(time: float) -> void:
	# A short greeting directed at the gun, layered onto the idle stance.
	var beat := fposmod(time,7.0)
	var lift := smoothstep(1.48,2.05,beat)*(1.0-smoothstep(2.98,3.74,beat))
	head.rotation.y += lift*0.72
	head.rotation.x -= lift*0.082
	torso.rotation.y += lift*0.21
	arms[1].rotation.z += lift*(0.99+sin(beat*8.1)*0.094)
	arms[1].rotation.x -= lift*0.56
	wrists[1].rotation.z -= lift*0.36

func _stride(index: int, p: float, run: float) -> void:
	# The 1.038-unit stance sweep at 0.682 scale and 1.68 * 1.67 cycles/sec
	# covers 7.125 m/s when the grounded phase spans 27.87% of one stride.
	const PLANT := 0.2787
	var phase := p * 0.36 / PLANT if p < PLANT else 0.36 + (p-PLANT) * 0.64 / (1.0-PLANT)
	super._stride(index,phase,run)


func _place_foot(index: int, f: Vector3) -> void:
	# The wider pumps need a shallower roll than the runner's short shoes.
	f.z *= 0.68
	f.y = maxf(f.y,0.251*cos(f.z) + maxf(0.511*sin(f.z),-0.367*sin(f.z)))
	super._place_foot(index, f)
