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
const PLANT := 0.2787
const SCALE_IN_GAME := 0.682
# One full stride consists of a grounded straight sweep and a free return.
const STRIDE_M := 1.038*SCALE_IN_GAME/PLANT
const BEATS_PER_M := 1.0/(1.68*STRIDE_M)

var trim := preload("tailor.gd").new()
var handles := preload("wrist_drive.gd").new()
var smile: MeshInstance3D
var glance: MeshInstance3D
var headset: Node3D
var cloth := ShaderMaterial.new()
var pads: Array[Node3D] = []
var wrists: Array[Node3D] = []
var ears: Array[Node3D] = []
var brows: Array[Node3D] = []
var hems: Array[Node3D] = []
var antenna: Node3D
var mood: MeshInstance3D
var cheer: MeshInstance3D
var grit: MeshInstance3D
var dizzy: MeshInstance3D
var pant: MeshInstance3D
var sole_profile := PackedVector2Array()
var kick := Vector2.ZERO
var kick_velocity := Vector2.ZERO
var trailing := Vector2.ZERO
var _trailing_velocity := Vector2.ZERO
var drive := 0.0
var bank := 0.0
var shift := 0.0
var gaze := 0.0
var skid := 0.0
var push := 0.0
var lean := 0.0
var turn_delta := 0.0
var pivot_travel := Vector2.ZERO
var braking_foot := 1
var grounded := [false,false]


func _tailoring() -> void:
	for s in [-1,1]:
		var panel := K.new()
		var seam := K.new()
		var joint := K.pivot(torso,"CoatTail",Vector3(s*0.39,0.243,-0.141))
		hems.append(joint)
		panel.block(Vector3(s*0.123,-0.118,0),Vector3(0.243,0.356,0.843),GARNET,0.045)
		panel.block(Vector3(s*0.182,-0.132,0),Vector3(0.182,0.344,0.898),SCARLET,0.043)
		panel.block(Vector3(s*0.067,-0.092,0.461),Vector3(0.403,0.344,0.216),SCARLET,0.045)
		seam.block(Vector3(s*0.081,-0.251,0.472),Vector3(0.405,0.058,0.239),HONEY,0.013)
		seam.block(Vector3(-s*0.121,-0.097,0.531),Vector3(0.053,0.316,0.112),HONEY,0.009)
		seam.block(Vector3(s*0.242,-0.249,-0.025),Vector3(0.071,0.068,0.933),HONEY,0.01)
		# Stepped clouds on both hem flaps, edged in lacquer.
		for k in 3:
			var p := Vector3(s*(0.033+0.083*k),-0.158+0.036*(k%2),0.578+k*0.004)
			seam.wheel(p,0.064+0.013*(k%2),0.019,Color("ffdcc1"),Vector3.ZERO,8)
			seam.wheel(p+Vector3(s*0.021,-0.019,0.012),0.029,0.011,GARNET)
			seam.block(p+Vector3(s*0.026,-0.044,0.017),Vector3(0.096,0.021,0.012),Color("ffdcc1"),0.005)
		panel.block(Vector3(s*0.079,-0.119,-0.39),Vector3(0.398,0.312,0.226),SCARLET,0.047)
		seam.block(Vector3(s*0.079,-0.258,-0.417),Vector3(0.39,0.059,0.208),HONEY,0.016)
		for k in 3:
			var puff := Vector3(s*(0.007+k*0.083),-0.174+k%2*0.042,-0.507-0.004*k)
			seam.wheel(puff,0.065,0.023,Color("ffdebc"))
			seam.wheel(puff+Vector3(0.018*s,-0.016,-0.012),0.027,0.014,GARNET)
		# The red tool pouch and enamel luck tile follow opposite coat flaps.
		var clasp := Vector3(0.248*s,-0.064,0.245)
		seam.block(clasp,Vector3(0.127,0.174,0.214),BRASS,0.027)
		seam.block(clasp+Vector3.RIGHT*s*0.054,Vector3(0.077,0.101,0.127),COAL,0.02)
		if s<0:
			panel.block(Vector3(-0.301,-0.202,0.114),Vector3(0.212,0.286,0.416),GARNET,0.044)
			seam.block(Vector3(-0.352,-0.158,0.114),Vector3(0.154,0.148,0.435),SCARLET,0.025)
			seam.block(Vector3(-0.433,-0.175,0.114),Vector3(0.05,0.127,0.122),HONEY,0.012)
		else:
			seam.block(Vector3(0.318,-0.117,0.34),Vector3(0.044,0.167,0.041),HONEY,0.009)
			var at := Vector3(0.331,-0.228,0.363)
			var frame := Basis.from_euler(Vector3(0.04,0.51,0.26))
			seam.block(at,Vector3(0.247,0.238,0.09),HONEY,0.024,frame.get_euler())
			seam.block(at+frame.z*0.046,Vector3(0.204,0.194,0.027),SNOW,0.017,frame.get_euler())
			for x in [-1,1]:
				for y in [-1,1]:
					seam.wheel(at+frame*Vector3(0.046*x,0.043*y,0.06),0.033,0.015,SCARLET,frame.get_euler(),6)
		panel.finish(joint,"Fold")
		seam.finish(joint,"Brocade")

func _ready() -> void:
	phase_offset = 0.5 # Start the stride with the far paw leading.
	torso = K.pivot(self, "Jacket")
	_jacket()
	_face()
	_earpiece()
	_tailoring()
	for side in [-1, 1]:
		_arm(side)
		_leg(side)
	_foot_profile()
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
	fur.block(Vector3(0, 0.552, -0.02), Vector3(1.537, 1.117, 1.126), FUR, 0.148, Vector3.ZERO, 0.049)
	fur.block(Vector3(0, 0.238, 0.042), Vector3(1.383, 0.451, 1.078), SNOW, 0.079)
	# Layer the dark eye surrounds and separate brow ridges over the white face.
	var patch := PackedVector2Array([
		Vector2(0.118, 0.392), Vector2(0.645, 0.337), Vector2(0.698, 0.38),
		Vector2(0.684, 0.746), Vector2(0.574, 0.792), Vector2(0.118, 0.704)])
	var brow := PackedVector2Array([
		Vector2(0.136, 0.712), Vector2(0.536, 0.878), Vector2(0.525, 0.974), Vector2(0.137, 0.817)])
	for s in [1, -1]:
		fur.block(Vector3(s * 0.749, 0.364, 0.131), Vector3(0.183, 0.435, 0.815), FUR, 0.041)
		fur.block(Vector3(s * 0.677, 0.241, 0.505), Vector3(0.201, 0.239, 0.246), SNOW, 0.028)
		fur.block(Vector3(s * 0.475, 0.242, 0.592), Vector3(0.189, 0.063, 0.026), Color("ffc4b5"), 0.023)
		var outer := K.new()
		# Stepped ears with a thin shadow line around the inner block.
		outer.block(Vector3(s * 0.652, 1.14, -0.274), Vector3(0.456, 0.421, 0.285), COAL, 0.013)
		outer.block(Vector3(s * 0.652, 1.347, -0.274), Vector3(0.287, 0.142, 0.276), SOOT, 0.012)
		outer.block(Vector3(s * 0.883, 1.155, -0.274), Vector3(0.141, 0.239, 0.273), COAL, 0.01)
		outer.block(Vector3(s * 0.665, 1.149, -0.129), Vector3(0.263, 0.249, 0.038), SHADOW, 0.036)
		outer.block(Vector3(s * 0.675, 1.128, -0.108), Vector3(0.179, 0.174, 0.026), SOOT, 0.015)
		outer.block(Vector3(s * 0.679, 1.151, -0.085), Vector3(0.118, 0.094, 0.029), Color("753643"), 0.014)
		outer.block(Vector3(s * 0.679, 1.197, -0.077), Vector3(0.064, 0.026, 0.033), Color("b26045"), 0.004)
		var ear := K.pivot(head,"Ear",Vector3(s*0.631,0.958,-0.284))
		outer.finish(ear,"Auricle",-ear.position)
		ears.append(ear)
		if s < 0:
			for outline in [patch, brow]:
				for i in outline.size():
					outline[i].x *= -1
				outline.reverse()
		mask.profile(Vector3(0, 0, 0.579), patch, 0.107, COAL)
		var ridge := K.new()
		ridge.profile(Vector3(0,0,0.61),brow,0.089,SHADOW,Vector3.ZERO,0.018)
		var pivot := K.pivot(head,"Brow",Vector3(s*0.33,0.813,0.61))
		ridge.finish(pivot,"Arch",-pivot.position)
		brows.append(pivot)
		irises.block(Vector3(s * 0.337, 0.009, 0), Vector3(0.21, 0.257, 0.027), JADE, 0.021)
		pupils.block(Vector3(s * 0.319, -0.009, 0.016), Vector3(0.108, 0.168, 0.024), SHADOW, 0.019)
		pupils.block(Vector3(s * 0.349, 0.051, 0.033), Vector3(0.065, 0.062, 0.013), SNOW, 0.002)
		pupils.block(Vector3(s * 0.296, -0.054, 0.032), Vector3(0.027, 0.03, 0.008), Color("37bbab"), 0.005)
	# Muzzle, nose and open grin are real depth layers, readable from the side.
	fur.block(Vector3(0, 0.24, 0.602), Vector3(0.576, 0.439, 0.179), SNOW, 0.09)
	mask.profile(Vector3(0, 0, 0.732), PackedVector2Array([
		Vector2(-0.084, 0.334), Vector2(0.089, 0.334), Vector2(0.132, 0.425),
		Vector2(-0.132, 0.425)]), 0.096, SHADOW)
	mask.block(Vector3(0, 0.309, 0.708), Vector3(0.037, 0.097, 0.044), SHADOW, 0.003)
	var grin := K.new()
	grin.profile(Vector3.ZERO, PackedVector2Array([
		Vector2(-0.157, -0.151), Vector2(-0.10,-0.197), Vector2(0.084,-0.197),
		Vector2(0.142,-0.172), Vector2(0.211,-0.023), Vector2(-0.219,0.01)]), 0.038, SHADOW)
	grin.block(Vector3(-0.021,-0.148,0.023), Vector3(0.217,0.078,0.019), Color("ff4766"), 0.031)
	grin.block(Vector3(0.116,-0.046,0.024), Vector3(0.054,0.051,0.026), SNOW, 0.015)
	smile = grin.finish(head,"Grin",Vector3(0,0.289,0.702))
	var ouch := K.new()
	var smile_eyes := K.new()
	var offline := K.new()
	for s in [-1,1]:
		for k in [-1,1]:
			offline.block(Vector3(s*0.349,0.0,0.0),Vector3(0.251,0.046,0.024),JADE,
				0.011,Vector3(0,0,k*0.76))
			ouch.block(Vector3(s*0.349,k*0.061,0.0),Vector3(0.211,0.053,0.025),FUR,
				0.011,Vector3(0,0,s*k*0.58))
			smile_eyes.block(Vector3(s*0.343+k*0.063,0.027,0.0),Vector3(0.066,0.19,0.024),FUR,
				0.02,Vector3(0,0,k*0.76))
	mood = ouch.finish(head,"Flinch",Vector3(0,0.546,0.654),K.led(FUR,1.5))
	cheer = smile_eyes.finish(head,"Delight",Vector3(0,0.536,0.654),K.led(JADE,1.65))
	dizzy = offline.finish(head,"Dizzy",Vector3(0,0.546,0.654),K.led(JADE,1.57))
	var teeth := K.new()
	teeth.block(Vector3.ZERO,Vector3(0.406,0.12,0.028),SHADOW,0.042)
	teeth.block(Vector3(0,-0.003,0.015),Vector3(0.352,0.077,0.021),SNOW,0.029)
	for s in [-1,1]:
		teeth.block(Vector3(0.139*s,0.011,0.028),Vector3(0.022,0.059,0.009),Color("856774"),0.003,Vector3(0,0,-0.277*s))
	grit = teeth.finish(head,"Grit",Vector3(0,0.209,0.71))
	var tongue := K.new()
	tongue.block(Vector3(0,-0.042,0),Vector3(0.184,0.149,0.049),Color("f72c61"),0.043,Vector3(0.087,0,0.094))
	tongue.block(Vector3(0.005,-0.053,0.027),Vector3(0.019,0.097,0.018),Color("a71143"),0.007,Vector3(0.087,0,0.094))
	pant = tongue.finish(head,"Pant",Vector3(-0.026,0.147,0.745))
	fur.finish(head, "Fur")
	mask.finish(head, "Markings")
	eyes = K.pivot(head, "Eyes", Vector3(0, 0.546, 0.644))
	irises.finish(eyes, "Jade", Vector3.ZERO, K.led(JADE, 1.05))
	glance = pupils.finish(eyes, "Pupils")


func _earpiece() -> void:
	# A single brass receiver leaves both ear silhouettes intact from above.
	var shell := K.new()
	var jade := K.new()
	var at := Vector3(0.794,0.644,-0.136)
	shell.wheel(at,0.347,0.14,COAL,SIDE,10)
	shell.wheel(at + Vector3.RIGHT*0.075,0.313,0.119,BRASS,SIDE,10)
	shell.wheel(at + Vector3.RIGHT*0.123,0.266,0.077,HONEY,SIDE,10)
	shell.wheel(at + Vector3.RIGHT*0.155,0.206,0.051,SHADOW,SIDE,10)
	jade.wheel(at + Vector3.RIGHT*0.203,0.115,0.041,JADE,SIDE,10)
	shell.block(Vector3(0.817,0.444,0.057),Vector3(0.067,0.108,0.287),COAL,0.019)
	shell.block(Vector3(0.844,0.405,0.267),Vector3(0.082,0.146,0.278),HONEY,0.03)
	shell.block(Vector3(0.852,0.401,0.368),Vector3(0.093,0.141,0.154),COAL,0.024)
	jade.block(Vector3(0.89,0.414,0.354),Vector3(0.027,0.065,0.087),JADE,0.01)
	headset = K.pivot(head,"Receiver")
	for i in 10:
		var a := i*TAU/10.0
		var spoke := at+Vector3(0.147,cos(a)*0.285,sin(a)*0.285)
		shell.block(spoke,Vector3(0.094,0.066,0.075),HONEY if i%2 else BRASS,0.012,Vector3(a,0,0))
		if i%2==0:
			shell.wheel(spoke+Vector3.RIGHT*0.053,0.019,0.016,COAL,SIDE,6)
	shell.wheel(at+Vector3.RIGHT*0.181,0.159,0.031,BRASS,SIDE,10)
	for i in 5:
		var angle := TAU*(i+0.5)/5.0
		var led := at+Vector3(0.204,0.179*cos(angle),0.179*sin(angle))
		shell.block(led,Vector3(0.041,0.049,0.079),HONEY,0.01,Vector3(angle,0,0))
	# Short cloth-covered cable from the headset into the raised strap.
	shell.block(Vector3(0.794,0.722,-0.463),Vector3(0.119,0.097,0.267),SOOT,0.024,Vector3(0.19,0,0))
	shell.block(Vector3(0.792,0.731,-0.525),Vector3(0.145,0.127,0.054),BRASS,0.019)
	antenna = K.pivot(headset,"Aerial",Vector3(0.874,0.857,-0.32))
	var pole := K.new()
	pole.block(Vector3(0,0.086,0),Vector3(0.143,0.253,0.131),SCARLET)
	pole.wheel(Vector3.UP*0.333,0.032,0.488,HONEY,TOP)
	pole.wheel(Vector3.UP*0.22,0.057,0.071,BRASS,TOP)
	pole.wheel(Vector3.UP*0.554,0.061,0.091,HONEY,TOP)
	pole.finish(antenna,"Mast")
	var beacon := K.new()
	beacon.wheel(Vector3.UP*0.60,0.044,0.037,JADE,TOP)
	beacon.finish(antenna,"Beacon",Vector3.ZERO,K.led(JADE,1.48))
	trim.optics(head,shell)
	shell.finish(headset,"Brass")
	jade.finish(headset,"Charge",Vector3.ZERO,K.led(JADE,1.39))


func _jacket() -> void:
	var body := K.new()
	body.block(Vector3(0, 0.07, 0), Vector3(1.029, 0.331, 0.659), COAL, 0.094)
	body.block(Vector3(0, 0.448, 0), Vector3(1.173, 0.68, 0.718), GARNET, 0.081)
	body.block(Vector3(0, 0.443, 0.367), Vector3(0.548, 0.543, 0.089), FUR)
	body.block(Vector3(0, 0.718, 0.011), Vector3(0.91, 0.277, 0.804), COAL, 0.061)
	body.block(Vector3(0, 0.429, 0.409), Vector3(0.014, 0.39, 0.014), K.PEARL, 0.002)
	for i in 3:
		var y := 0.298 + i * 0.151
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
	trim.mount(torso,body)
	# Four golden petals and a ruby center echo the fastenings on the weapon.
	for i in 4:
		var offset := Vector3(cos(i * PI / 2), sin(i * PI / 2), 0) * 0.079
		body.wheel(Vector3(-0.462, 0.414, 0.425) + offset, 0.059, 0.032, HONEY)
		body.wheel(Vector3(-0.462, 0.414, 0.443) + offset, 0.032, 0.014, GARNET)
	body.wheel(Vector3(-0.462, 0.414, 0.454), 0.043, 0.022, HONEY)
	# Retaining latches and a six-point repair socket on the belt.
	for s in [-1,1]:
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
	# An armoured shoulder rolls over the red sleeve; the gold piping
	# follows its leading edge instead of floating with the glove.
	sleeve.block(Vector3(0,0.078,0.033),Vector3(0.531,0.184,0.55),GARNET,0.073)
	sleeve.block(Vector3(0,0.093,0.053),Vector3(0.5,0.179,0.559),SCARLET,0.061)
	sleeve.block(Vector3(0,0.035,0.316),Vector3(0.425,0.047,0.046),BRASS,0.011)
	sleeve.block(Vector3(0.131*side,0.102,0.337),Vector3(0.061,0.122,0.029),HONEY,0.009)
	for i in 2:
		sleeve.block(Vector3(-0.086*side,0.188,0.16-i*0.165),Vector3(0.171,0.038,0.069),GARNET,0.009)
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
	var cuff := hand.finish(arm, "Cuff", Vector3(0, -0.376, 0))
	wrists.append(cuff)
	var band := K.new()
	var core := K.new()
	for y in [-0.029,-0.147]:
		band.wheel(Vector3.UP*y,0.374,0.045,HONEY,TOP,12)
	core.wheel(Vector3.UP*-0.086,0.369,0.082,JADE,TOP,12)
	for i in 6:
		var a := TAU*(i+0.5)/6.0
		band.block(Vector3(0.36*sin(a),-0.087,0.36*cos(a)),Vector3(0.076,0.13,0.052),BRASS,0.009,Vector3(0,a,0))
	handles.bands.append(band.finish(cuff,"Gyroscope"))
	handles.leds.append(K.led(handles.REST,0.78))
	core.finish(cuff,"Inlay",Vector3.ZERO,handles.leds.back())


func _leg(side: int) -> void:
	var thigh := K.new()
	thigh.block(Vector3(0, -0.209, 0), Vector3(0.447, 0.484, 0.454), COAL, 0.055)
	thigh.block(Vector3(0, -0.412, 0), Vector3(0.461, 0.156, 0.451), SOOT, 0.025)
	var hip := thigh.finish(self, "Hip%d" % side, Vector3(side * HIP, 0, 0))
	thighs.append(hip)
	var shin := K.new()
	shin.wheel(Vector3.ZERO, 0.198, 0.421, SHADOW, SIDE)
	shin.block(Vector3(0, -0.21, 0), Vector3(0.472, 0.409, 0.464), COAL)
	shin.block(Vector3(0,-0.016,0.177),Vector3(0.458,0.263,0.201),SOOT,0.051)
	shin.block(Vector3(0,-0.048,0.269),Vector3(0.427,0.128,0.078),COAL,0.039)
	shin.block(Vector3(0,-0.081,0.31),Vector3(0.219,0.027,0.029),BRASS,0.007)
	shin.wheel(Vector3(side*0.228,-0.053,0.066),0.116,0.06,BRASS,SIDE)
	shin.wheel(Vector3(side*0.252,-0.053,0.066),0.078,0.052,SHADOW,SIDE,6)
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
	for s in [-1,1]:
		glow.block(Vector3(s*0.317,-0.15,0.094),Vector3(0.035,0.073,0.598),JADE,0.014)
	for i in 3:
		glow.block(Vector3(0,-0.242,0.257-i*0.239),Vector3(0.43,0.018,0.068),JADE,0.006)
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


func pose(time: float, run := 1.0, hurt := 0.0, steps := -1.0) -> void:
	var movement := clampf(run, 0.0, 1.0)
	position.x = 0.0
	for i in 2:
		thighs[i].rotation = Vector3.ZERO
		boots[i].rotation = Vector3.ZERO
	super.pose(time if steps<0 else steps,movement,time)
	if steps>=0:
		# Blinks and silk do not speed up when the boots are upgraded.
		eyes.scale.y = clampf(absf(fposmod(time+1.9,3.28)-1.64)/0.066,0.11,1.0)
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
	torso.rotation.x += shift*0.137+drive*0.182+kick.y+push*0.221-skid*0.156
	torso.rotation.z -= lean*0.146
	torso.rotation.y += lean*0.177
	torso.rotation.z -= bank*0.214+kick.x
	torso.rotation.y += gaze*0.18
	head.rotation.y += gaze*0.32+bank*0.179
	head.rotation.x -= shift*0.094+drive*0.147+0.59*kick.y+push*0.116-skid*0.163
	head.rotation.z += lean*0.062
	head.rotation.y += lean*0.214
	head.rotation.z += bank*0.137+0.46*kick.x
	trim.animate(time,movement,kick,impact)
	_expression(time,movement,impact)
	smile.scale.y = lerpf(0.955 + stretch*0.076,0.543,movement) * (1.0 - impact * 0.816)
	for i in 2:
		arms[i].position = Vector3((2*i-1)*0.753,0.588,0)
		arms[i].rotation.z = (2 * i - 1) * (lerpf(0.223 + stretch*0.021, 0.675, movement) + impact * 0.218)
		arms[i].rotation.x = lerpf(0.038 - stretch*0.098, arms[i].rotation.x * 0.76, movement)
		arms[i].rotation.y += bank*(0.352-0.1*i)
		arms[i].rotation.z += bank*0.185+(2*i-1)*absf(kick.y)*0.74
		arms[i].rotation.x += 0.21*shift - 0.38*impact - absf(kick.x)*0.67
		var side := 2*i-1
		arms[i].rotation.z += side*(0.671*skid+0.145*absf(lean))-0.128*lean
		arms[i].rotation.x += side*0.452*lean-0.17*push
		wrists[i].rotation = Vector3(0,0,0.273*bank)
		wrists[i].rotation.x = lerpf(-0.643 + stretch*0.073,-0.945,movement) - impact*0.41
		wrists[i].rotation.x += 0.364*skid+0.271*movement*clampf(arms[i].rotation.x,-0.92,1.0)
	_contacts()

func _contacts() -> void:
	for i in 2:
		var sole := thighs[i].transform * shins[i].transform * boots[i].position
		pads[i].position = Vector3(sole.x,0.015-position.y,sole.z+0.058)
		var ground := 1.0 - smoothstep(0.26,0.779,position.y+sole.y)
		pads[i].scale = Vector3(0.741,1.0,0.856) * (0.375 + ground*0.625)


func reset_motion() -> void:
	trim.reset()
	handles.clear()
	kick = Vector2.ZERO
	kick_velocity = Vector2.ZERO
	trailing = Vector2.ZERO
	_trailing_velocity = Vector2.ZERO
	drive = 0.0
	bank = 0.0
	shift = 0.0
	gaze = 0.0
	skid = 0.0
	push = 0.0
	lean = 0.0
	braking_foot = 1
	grounded.fill(false)
	turn_delta = 0.0
	pivot_travel = Vector2.ZERO

func impulse(local: Vector3, amount: float, hurt := false) -> void:
	if not hurt: trim.glow = minf(0.771,trim.glow+amount*0.131)
	var force := Vector2(local.x,local.z)
	if force.length_squared()<0.02:
		force = Vector2(0,-0.5)
	kick_velocity = (kick_velocity+force.normalized()*amount).limit_length(11.0 if hurt else 5.2)

func move_body(dt: float,run: float,turn: float,throttle: float,look: float,brake := 0.0,angle := 0.0) -> void:
	# A critically damped two-axis harness. It can be hit again mid-recovery
	# without starting another clip or delaying the first moving frame.
	trim.step(dt,run,turn)
	if brake>0.31 and skid<0.15: braking_foot = 0 if grounded[0] else 1
	skid = lerpf(skid,brake,1.0-exp(-dt*(68.0 if brake>skid else 12.9)))
	push = lerpf(push,maxf(0.0,throttle),1.0-exp(-dt*(58.0 if throttle>push else 18.2)))
	lean = lerpf(lean,angle,1.0-exp(-dt*(37.0 if absf(angle)>absf(lean) else 16.3)))
	var spring := kick_velocity+kick*19.0
	var decay := exp(-19.0*dt)
	kick = (kick+spring*dt)*decay
	kick_velocity = (kick_velocity-spring*19.0*dt)*decay
	drive = lerpf(drive,run,1.0-exp(-dt*26.0))
	bank = lerpf(bank,turn,1.0-exp(-dt*17.0))
	shift = lerpf(shift,throttle,1.0-exp(-dt*21.0))
	gaze = lerpf(gaze,look,1.0-exp(-dt*12.0))
	# The aerial, ear tips and belt settle after the torso. Closed-form
	# underdamped response keeps the overshoot bounded across long frames.
	var target := Vector2(bank*0.184+lean*0.213+kick.x,skid*0.24-push*0.146+kick.y)
	var offset := trailing-target
	var sine := sin(15.0*dt)/15.0
	var cosine := cos(15.0*dt)
	var envelope := exp(-9.0*dt)
	trailing = target+envelope*((cosine+9.0*sine)*offset+sine*_trailing_velocity)
	_trailing_velocity = envelope*((cosine-9.0*sine)*_trailing_velocity-306.0*sine*offset)

func _expression(time: float, run: float, impact: float) -> void:
	mood.visible = impact>0.51
	grit.visible = impact>0.35
	smile.visible = not grit.visible
	dizzy.visible = false
	pant.visible = false
	eyes.visible = not mood.visible
	cheer.visible = false
	var beat := sin(4.7*time)
	var twitch := smoothstep(0.65,0.99,cos(time*1.63+0.4))
	var flick := sin(time*35.0)*pow(twitch,3.0)
	var glance_at := tanh(5.0*sin(time*1.12))
	glance.position.x = 0.019*(1.0-run)*glance_at + 0.038*clampf(gaze,-0.6,0.6)
	glance.position.y = 0.011*cos(time*1.34)*(1.0-run)
	antenna.rotation = Vector3(-0.37-run*0.52+0.054*beat+kick.y,-0.084, -0.17+bank*0.23+0.027*flick)
	antenna.rotation.x += trailing.y
	antenna.rotation.z += trailing.x
	for i in 2:
		var s := 1-2*i
		ears[i].rotation.z = -s*(0.089+0.027*beat+0.43*impact+0.038*run)+0.073*flick+0.47*trailing.x
		ears[i].rotation.x = -0.19*run+0.045*sin(time*8.0-0.55*i)-kick.y+0.67*trailing.y
		brows[i].rotation.z = s*(-0.18+run*0.118+impact*0.21)
		brows[i].position.y = 0.813+0.024*beat+0.063*twitch*float(i)-0.024*run
		hems[i].rotation = Vector3(0.076+0.23*run+0.117*run*sin(time*10.556+s*1.34)-kick.y*0.5,
			0.043*s*run+bank*0.141+0.416*trailing.x, -s*(0.16+0.14*run+0.037*beat)+bank*0.108-0.395*trailing.x)

func _stance(spread: float, offset: float, y: float, step: float) -> void:
	# Solve the out-of-plane angle first, then reuse the two-link leg solver.
	# Unroll the boot so both feet stay flat while the hips shift sideways.
	position.y = y
	position.x = offset
	var down := y-0.251
	for i in 2:
		var s := 2*i-1
		var out := s*spread-offset
		var roll := atan2(out,down)
		var z := -s*step
		var reach := Vector2(out,down).length()
		position.y = reach+0.251
		super._place_foot(i,Vector3(z,0.251,0))
		var hip := thighs[i].rotation.x
		var bend := shins[i].rotation.x
		var flare := Basis(Vector3.BACK,roll)
		thighs[i].basis = flare*Basis(Vector3.RIGHT,hip)
		boots[i].basis = Basis(Vector3.RIGHT,-hip-bend)*flare.inverse()*Basis(Vector3.UP,s*0.252)
	position.y = y
	_contacts()

func inspect_gun(time: float) -> void:
	# Guard, acknowledge the receiver, return to guard. One continuous breath.
	var beat := fposmod(time,8.8)
	var signal_in := smoothstep(2.44,2.98,beat)*(1.0-smoothstep(4.08,4.75,beat))
	var glance_in := smoothstep(2.23,2.69,beat)*(1.0-smoothstep(3.97,4.56,beat))
	var nod := smoothstep(3.22,3.35,beat)*(1.0-smoothstep(3.36,3.67,beat))
	var swing := sin(time*2.69)
	var reach := (1.0-signal_in)*smoothstep(0.0,0.49,beat)*(1.0-smoothstep(8.14,8.8,beat))
	_stance(0.49-0.14*signal_in,0.061*swing+0.039*signal_in,0.981+0.019*swing+0.139*signal_in,0.181)
	torso.rotation = Vector3(0.097+0.045*swing,-0.117+0.16*signal_in,0.079+0.084*reach)
	head.rotation = Vector3(-0.11+nod*0.189+0.018*swing,-0.172*reach+0.033*glance_in,-0.116-0.137*glance_in)
	glance.position.x = -0.021+0.044*glance_in
	brows[0].position.y += 0.057*glance_in
	ears[0].rotation.x -= 0.314*glance_in
	antenna.rotation.z -= 0.148*nod
	arms[0].rotation = Vector3(-0.658-0.212*reach,0.14,-0.96+0.46*signal_in+0.04*swing)
	wrists[0].rotation = Vector3(-0.63+0.27*reach,0.27,0.014+0.063*cos(time*3.3))
	arms[1].rotation = Vector3(-0.4,0.089,0.81+0.05*swing)
	wrists[1].rotation = Vector3(-0.87,-0.19,-0.096)
	if signal_in>0.0:
		_listen(signal_in)
	smile.scale.y *= 0.83-0.57*glance_in

const EAR_CONTACT := Vector3(1.184,0.494,0.002)

func _listen(weight: float) -> void:
	# Two links to the lower rim of the brass receiver. Bias the elbow
	# forwards so the glove does not pass behind the cheek during the nod.
	arms[1].position.y += 0.149*weight
	_reach(1,head.transform*EAR_CONTACT,Vector3(1.21,-0.76,1.25),0.363,weight)

func _reach(i: int, target: Vector3, bias: Vector3, b: float, weight: float) -> void:
	var arm := arms[i]
	var cuff := wrists[i]
	var delta := target-arm.position
	var a := cuff.position.length()
	var distance := clampf(delta.length(),0.1,a+b-0.001)
	var dir := delta.normalized()
	var pole := bias.slide(dir).normalized()
	var along := (a*a-b*b+distance*distance)/(2.0*distance)
	var elbow := dir*along+pole*sqrt(maxf(0.0,a*a-along*along))
	var shoulder := Basis(Quaternion(Vector3.DOWN,elbow.normalized()))
	var glove := Basis(Quaternion(Vector3.DOWN,(dir*distance-elbow).normalized()))
	arm.basis = arm.basis.slerp(shoulder,weight)
	cuff.basis = cuff.basis.slerp(shoulder.inverse()*glove,weight)

func finish_pose(time: float, win: bool, clock := -1.0) -> float:
	# The victory jump has its own cue, but the scarf, expression and
	# aerial can continue on the clock of the last combat pose.
	var continuous := clock if win and clock>=0.0 else time
	pose(continuous,0.0)
	if not win:
		_sit(time)
		return 0.0
	# Brace, lift one knee, and punch the air. The fist follows the shoulder
	# through a softer second arc as the boots land and the knees absorb it.
	var t := clampf((time-0.124)/0.605,0.0,1.0)
	var lift := 4.0*t*(1.0-t)
	var crouch := sin(PI*clampf(time/0.14,0,1))+sin(PI*clampf((time-0.713)/0.261,0,1))
	var swing := smoothstep(0.102,0.367,time)
	var release := smoothstep(0.468,0.813,time)
	var pump := swing-release*0.379+release*0.137*sin((time-0.882)*5.42)
	var tuck := smoothstep(0.0,0.461,lift)
	var lean := swing*0.071+lift*0.083
	_stance(0.21-0.077*lift,0.042*release,1.18-0.19*crouch,0.112)
	eyes.visible = time<0.114
	cheer.visible = not eyes.visible
	torso.rotation = Vector3(0.174*crouch-0.072*lift,0.182*lift, -lean-0.076*pump)
	head.rotation.x -= lift*0.129
	head.rotation.z += pump*0.215
	brows[0].position.y += 0.064*lift
	arms[0].rotation = Vector3(-0.17-0.223*pump,0.11,-0.299-1.681*pump)
	wrists[0].rotation = Vector3(-0.43+0.336*pump,-0.18,-0.736*pump)
	arms[1].rotation = Vector3(-0.123+0.34*lift,-0.29,0.321+0.751*swing-0.39*release)
	wrists[1].rotation = Vector3(-0.763-0.432*release,-0.346,0.063*release)
	arms[0].position.x -= swing*0.107
	_reach(0,Vector3(-1.434,0.511+0.566*pump+0.023*lift,0.199+0.093*release),Vector3(-1,-0.387,0.21),0.447,swing)
	antenna.rotation.x += lift*0.439-crouch*0.347
	if tuck>0.0:
		thighs[0].rotation.x -= tuck*(0.367+0.517*lift)
		shins[0].rotation.x += tuck*0.58
		boots[0].rotation.x += lift*0.495
		thighs[1].rotation.x += lift*0.353
		shins[1].rotation.x += lift*0.503
		boots[1].rotation.x -= lift*0.58
		_contacts()
	for pad in pads:
		pad.position.y -= lift*0.71/0.682
	trim.animate(continuous,0.0,kick,0.0,0.0,lift)
	return lift*0.71

func _foot_profile() -> void:
	# The heel jets extend past the tread. Project their outer hull once so
	# rolling the pumps back onto their heels keeps the whole boot grounded.
	var points := PackedVector2Array()
	for m: MeshInstance3D in [boots[0],boots[0].get_child(0)]:
		for p: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			points.append(Vector2(p.z,p.y))
	sole_profile = Geometry2D.convex_hull(points)

func _sit(time: float) -> void:
	var fall := smoothstep(0.023,0.456,time)
	var slump := smoothstep(0.274,0.69,time)
	var breath := sin(4.513*time)*slump
	var bounce := sin(PI*clampf((time-0.45)/0.204,0,1))
	position.y = 1.211-0.849*fall+0.069*bounce
	var tilt := -1.241*fall
	var ankle := 0.0
	for point in sole_profile:
		ankle = maxf(ankle,point.x*sin(tilt)-point.y*cos(tilt))
	# The hips slide down as the boots swing out. Solve both legs at
	# the actual heel height, with the knees opening to clear the gloves.
	for i in 2:
		var s := i*2-1
		super._place_foot(i,Vector3(0.994*fall,ankle,tilt))
		thighs[i].rotation.y = s*(0.114+0.514*fall)
		arms[i].position = arms[i].position.lerp(Vector3(s*0.57,0.465,0.358),slump)
		arms[i].position.y += 0.129*sin(PI*slump)
		arms[i].rotation = Vector3(-0.049-0.526*slump,-s*0.343*slump,
			s*(0.231+0.596*fall-1.168*slump+0.071*bounce))
		wrists[i].rotation = Vector3(-0.459+0.342*slump,0,-s*0.176*slump)
		ears[i].rotation.z -= (1-2*i)*0.583*slump
		hems[i].rotation.x -= 0.43*fall
	torso.rotation.x = 0.074*fall+0.176*slump-0.19*bounce+0.013*breath
	torso.rotation.z = 0.048*fall
	for i in 2:
		var aim := Vector3((i*2-1)*0.289,0.311-position.y,0.924)
		_reach(i,torso.basis.inverse()*aim,Vector3(0.409*(i*2-1),0.11,1.0),0.419,slump)
	head.rotation = Vector3(-0.081+0.198*slump+0.197*bounce+0.018*breath,0.146*slump,0.214*slump)
	antenna.rotation.x -= 0.524*slump+0.187*bounce
	eyes.visible = false
	dizzy.visible = fall>=0.864
	mood.visible = not dizzy.visible
	grit.visible = mood.visible
	smile.visible = dizzy.visible
	smile.scale.y = 0.76
	pant.visible = dizzy.visible
	pant.scale.y = maxf(0.11,slump+0.163*breath)
	_contacts()
	trim.animate(time,0.0,kick,0.0,slump)
	trim.settle(torso.basis,position.y)

func _stride(index: int, p: float, run: float) -> void:
	# Lower the hips before solving the links, keeping planted feet on the floor.
	if index==0:
		position.y -= 0.228*skid+0.117*absf(lean)+0.068*push
	var planted := p<PLANT and run>0.29
	# Counter the arc swept by the supporting hip while its boot is planted.
	# Release it through the swing, never adding distance to the gait clock.
	if planted and grounded[index]:
		pivot_travel[index] = clampf(pivot_travel[index]+turn_delta*HIP_SPAN*(2*index-1),-0.146,0.146)
	else:
		pivot_travel[index] = 0.0
	grounded[index] = planted
	var phase := p * 0.36 / PLANT if p < PLANT else 0.36 + (p-PLANT) * 0.64 / (1.0-PLANT)
	super._stride(index,phase,run)


func _place_foot(index: int, f: Vector3) -> void:
	# The wider pumps need a shallower roll than the runner's short shoes.
	# More toe clearance in recovery without lifting the planted phase.
	f.x += pivot_travel[index]
	if skid>0.0001:
		var lead := index==braking_foot
		f.x = lerpf(f.x,0.357 if lead else -0.216,skid)
		f.z = lerpf(f.z,-0.196 if lead else 0.0,skid)
		f.y = lerpf(f.y,0.251,skid)
	f.y += maxf(0.0,f.y-0.251)*0.19
	f.z *= 0.68
	f.y = maxf(f.y,0.251*cos(f.z) + maxf(0.511*sin(f.z),-0.367*sin(f.z)))
	if (skid<0.0001 and absf(lean)<0.0001) or position.y-f.y<0.07:
		super._place_foot(index, f)
		return
	# Brace on a wider triangle under load. Re-solve in the splayed plane,
	# then counter-roll the ankle to keep the full tread against the floor.
	var y := position.y
	var down := y-f.y
	var side := 2*index-1
	var spread := side*(skid*0.258+absf(lean)*0.062)*smoothstep(0.07,0.39,down)
	var roll := atan2(spread,maxf(0.05,down))
	position.y = Vector2(down,spread).length()+f.y
	super._place_foot(index, f)
	position.y = y
	var hip := thighs[index].rotation.x
	var bend := shins[index].rotation.x
	var flare := Basis(Vector3.BACK,roll)
	var toe := side*(0.415*skid+0.214*absf(lean))*smoothstep(0.07,0.39,down)
	thighs[index].basis = flare*Basis(Vector3.RIGHT,hip)
	boots[index].basis = Basis(Vector3.RIGHT,-hip-bend)*flare.inverse()*Basis(Vector3.UP,toe)*Basis(Vector3.RIGHT,f.z)
