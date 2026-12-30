extends Node3D
## Positive Z is forward. Torso and head counter-rotate through each stride.

const K := preload("kit.gd")
const THIGH := 0.52
const SHIN := 0.54
const SIDE := Vector3(0, PI / 2, 0)
const TOP := Vector3(-PI / 2, 0, 0)
const HIP_SPAN := 0.243

var torso: Node3D
var head: Node3D
var eyes: Node3D
var streamer: Array[Node3D] = []
var arms: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
var phase_offset := 0.0


func _ready() -> void:
	torso = K.pivot(self, "Chest")
	var body := K.new()
	body.block(Vector3(0, 0.035, 0), Vector3(0.76, 0.32, 0.53), K.IRON, 0.08)
	body.block(Vector3(0, 0.20, 0), Vector3(0.60, 0.19, 0.42), K.INK)
	body.block(Vector3(0, 0.41, 0), Vector3(0.79, 0.49, 0.56), K.WHITE, 0.095)
	body.block(Vector3(0, 0.42, 0.288), Vector3(0.30, 0.27, 0.08), K.ORANGE)
	body.block(Vector3(0, 0.42, 0.334), Vector3(0.16, 0.13, 0.036), K.GOLD)
	body.block(Vector3(0, 0.38, -0.335), Vector3(0.59, 0.48, 0.25), K.BLUE, 0.07)
	body.block(Vector3(0, 0.38, -0.475), Vector3(0.44, 0.28, 0.064), K.INK)
	for i in 3:
		body.block(Vector3(0, 0.29 + 0.09 * i, -0.514), Vector3(0.32, 0.052, 0.06), K.STEEL)
	body.finish(torso, "Reactor")
	_helmet()
	_scarf()
	for side in [-1, 1]:
		_arm(side)
		_leg(side)


func _helmet() -> void:
	head = K.pivot(torso, "Helmet", Vector3(0, 0.87, 0))
	var shell := K.new()
	shell.block(Vector3(0, 0.592, -0.07), Vector3(1.68, 1.24, 1.24), K.WHITE, 0.172, Vector3.ZERO, 0.060)
	# Raised crown and a single blue registration band wrapped over the brow.
	shell.block(Vector3(0, 1.19, -0.024), Vector3(1.23, 0.23, 1.075), K.WHITE, 0.052)
	shell.block(Vector3(0, 1.210, -0.015), Vector3(0.48, 0.24, 1.11), K.BLUE)
	shell.block(Vector3(0, 1.107, 0.56), Vector3(0.48, 0.218, 0.24), K.BLUE, 0.019)
	shell.block(Vector3(0, 0.6, -0.69), Vector3(0.43, 0.53, 0.06), K.PEARL)
	shell.block(Vector3(0, 0.50, -0.729), Vector3(0.29, 0.12, 0.034), K.IRON)
	for side in [-1, 1]:
		shell.block(Vector3(side * 0.853, 0.618, -0.11), Vector3(0.79, 0.85, 0.103), K.PEARL, 0.10, SIDE)
		shell.block(Vector3(side * 0.952, 0.608, -0.11), Vector3(0.706, 0.763, 0.207), K.WHITE, 0.073, SIDE, 0.027)
		shell.block(Vector3(side * 1.062, 0.586, -0.16), Vector3(0.145, 0.31, 0.035), K.ORANGE, 0.02, SIDE)
	# A pylon links the crown to a chunky canted receiver.
	shell.block(Vector3(-0.77, 0.965, -0.34), Vector3(0.23, 0.29, 0.24), K.IRON)
	shell.block(Vector3(-0.825, 1.205, -0.453), Vector3(0.146, 0.571, 0.167), K.ORANGE, 0.019, Vector3(-0.485, 0, 0.18))
	shell.block(Vector3(-0.882, 1.469, -0.595), Vector3(0.20, 0.227, 0.21), K.GOLD, 0.02, Vector3(-0.485, 0, 0.18))
	# White rim, shadow gasket and recessed glass are three distinct layers.
	shell.block(Vector3(0, 0.554, 0.509), Vector3(1.65, 1.134, 0.26), K.WHITE, 0.136, Vector3.ZERO, 0.035)
	shell.block(Vector3(0, 0.544, 0.628), Vector3(1.404, 0.894, 0.066), K.IRON, 0.112)
	shell.finish(head, "Shell")
	var pane := K.new()
	pane.block(Vector3.ZERO, Vector3(1.35, 0.84, 0.065), K.INK, 0.104)
	var glass := ShaderMaterial.new()
	glass.shader = preload("visor.gdshader")
	pane.finish(head, "Visor", Vector3(0, 0.544, 0.667), glass)
	eyes = K.pivot(head, "Eyes", Vector3(0, 0.544, 0.712))
	var retina := K.new()
	var outline := PackedVector2Array([
		Vector2(-0.165, 0.004), Vector2(-0.137, -0.107), Vector2(-0.072, -0.16),
		Vector2(0.067, -0.16), Vector2(0.155, -0.071), Vector2(0.155, 0.174),
		Vector2(0.117, 0.174),
	])
	retina.profile(Vector3(0.315, 0, 0), outline, 0.028, K.CYAN)
	for i in outline.size():
		outline[i].x *= -1
	outline.reverse()
	retina.profile(Vector3(-0.315, 0, 0), outline, 0.028, K.CYAN)
	retina.finish(eyes, "Iris", Vector3.ZERO, K.led(Color("00dfff"), 2.35))


func _scarf() -> void:
	var scarf := K.new()
	scarf.block(Vector3(0, 0.732, 0), Vector3(0.879, 0.29, 0.73), K.RED, 0.05)
	scarf.block(Vector3(0, 0.778, 0.037), Vector3(0.941, 0.206, 0.795), K.ORANGE, 0.046, Vector3(0, 0, 0.095))
	scarf.block(Vector3(-0.39, 0.73, -0.345), Vector3(0.34, 0.35, 0.37), K.ORANGE, 0.046)
	scarf.finish(torso, "Scarf")
	var link := K.pivot(torso, "Knot", Vector3(-0.46, 0.77, -0.40))
	link.rotation.y = 0.32
	for i in 6:
		var fold := K.new()
		var width := 0.264 if i < 4 else 0.205
		fold.block(Vector3(0, 0, -0.166), Vector3(0.245, width, 0.410), K.ORANGE if i != 4 else K.GOLD, 0.024)
		fold.block(Vector3(0, -width * 0.44, -0.166), Vector3(0.249, 0.068, 0.405), K.RED, 0.01)
		link = fold.finish(link, "Fold%d" % i, Vector3.ZERO if i == 0 else Vector3(0, 0, -0.334))
		streamer.append(link)


func _arm(side: int) -> void:
	var arm := K.new()
	arm.wheel(Vector3.ZERO, 0.211, 0.285, K.INK, SIDE)
	arm.block(Vector3(0, -0.16, 0), Vector3(0.259, 0.381, 0.28), K.IRON)
	arm.block(Vector3(0, -0.01, 0), Vector3(0.41, 0.396, 0.445), K.ORANGE, 0.077)
	arm.block(Vector3(0, 0.148, -0.025), Vector3(0.335, 0.121, 0.40), K.GOLD)
	var root := arm.finish(torso, "Arm%d" % side, Vector3(side * 0.547, 0.493, 0))
	arms.append(root)
	var hand := K.new()
	hand.wheel(Vector3.ZERO, 0.157, 0.297, K.INK, SIDE)
	hand.block(Vector3(0, -0.13, 0), Vector3(0.344, 0.244, 0.361), K.WHITE, 0.042)
	hand.block(Vector3(0, -0.26, 0), Vector3(0.316, 0.125, 0.321), K.STEEL)
	hand.block(Vector3(0, -0.407, 0), Vector3(0.414, 0.35, 0.414), K.INK, 0.065)
	hand.block(Vector3(-side * 0.171, -0.365, 0.122), Vector3(0.19, 0.165, 0.183), K.IRON)
	for i in 2:
		hand.block(Vector3(side * 0.152, -0.414, -0.087 + 0.176 * i), Vector3(0.156, 0.284, 0.158), K.IRON, 0.032)
	hand.finish(root, "Glove", Vector3(0, -0.326, 0)).rotation.x = -0.819


func _leg(side: int) -> void:
	var thigh := K.new()
	thigh.block(Vector3(0, -0.155, 0), Vector3(0.275, 0.319, 0.272), K.INK)
	thigh.block(Vector3(0, -0.299, 0), Vector3(0.363, 0.281, 0.386), K.WHITE)
	var hip := thigh.finish(self, "Hip%d" % side, Vector3(side * HIP_SPAN, 0, 0))
	thighs.append(hip)
	var leg := K.new()
	leg.wheel(Vector3.ZERO, 0.153, 0.358, K.IRON, SIDE)
	leg.block(Vector3(0, -0.144, 0), Vector3(0.373, 0.21, 0.372), K.ORANGE)
	leg.block(Vector3(0, -0.039, 0.137), Vector3(0.297, 0.25, 0.164), K.ORANGE, 0.042)
	leg.block(Vector3(0, -0.331, 0), Vector3(0.406, 0.265, 0.414), K.WHITE, 0.06)
	leg.block(Vector3(0, -0.478, 0), Vector3(0.279, 0.202, 0.31), K.IRON)
	shins.append(leg.finish(hip, "Knee", Vector3(0, -THIGH, 0)))
	var boot := K.new()
	boot.block(Vector3(0, -0.157, 0.075), Vector3(0.47, 0.152, 0.671), K.INK, 0.035)
	boot.block(Vector3(0, -0.047, 0.074), Vector3(0.461, 0.172, 0.661), K.IRON, 0.033)
	boot.block(Vector3(0, 0.029, 0.078), Vector3(0.463, 0.203, 0.619), K.WHITE, 0.048)
	boot.block(Vector3(0, 0.095, -0.032), Vector3(0.4, 0.16, 0.395), K.WHITE)
	boot.block(Vector3(0, 0.012, -0.234), Vector3(0.307, 0.106, 0.064), K.ORANGE)
	for i in 3:
		boot.block(Vector3(0, -0.232, -0.153 + 0.224 * i), Vector3(0.397, 0.038, 0.158), K.IRON, 0.01)
	boots.append(boot.finish(shins[-1], "Boot", Vector3(0, -SHIN, 0)))


func pose(time: float, run := 1.0, breath := -1.0) -> void:
	var phase := fposmod(time * 1.68 + 0.934 + phase_offset, 1.0)
	var a := phase * TAU
	var bounce := cos((phase - 0.18) * TAU * 2)
	position.y = lerpf(1.232 + 0.013 * sin((time if breath<0 else breath) * 3.6), 1.054 - 0.078 * bounce, run)
	torso.rotation = Vector3(0.118 + bounce * 0.018, 0.138 * cos(a - 1.04), 0.043 * sin(a))
	head.rotation = Vector3(-0.231 - 0.024 * bounce, -0.264 - 0.102 * cos(a - 1.04), -0.042 * sin(a))
	var blink := absf(fposmod(time + 1.9, 3.28) - 1.64)
	eyes.scale.y = clampf(blink / 0.066, 0.11, 1.0)
	for i in streamer.size():
		streamer[i].rotation.x = 0.40 * sin(time * 15.83 - 0.73 - i * 1.17) + (0.16 if i == 0 else 0.0)
		streamer[i].rotation.y = 0.103 * sin(a - 1.21 * i)
	for i in 2:
		var leg_phase := fposmod(phase + i * 0.5, 1.0)
		arms[i].rotation = Vector3(0.90 * cos(leg_phase * TAU + 0.37) - 0.03, 0, (2 * i - 1) * 0.193)
		_stride(i, leg_phase, run)


func _stride(index: int, p: float, run: float) -> void:
	# Plant the sole, recover heel first, then extend. The knee is solved
	# analytically to keep both rigid links the same length throughout.
	var f: Vector3 # ankle travel along Z, height above deck, foot pitch
	if p < 0.36:
		f = Vector3(0.519 - p * 2.883, 0.251, 0)
	elif p < 0.64:
		var t := (p - 0.36) / 0.28
		f = Vector3(-0.519 - sin(t * PI) * 0.366, 0.251 + 0.505 * sin(t * PI / 2), 1.212 * sin(t * PI / 1.86))
	else:
		var t := (p - 0.64) / 0.36
		f = Vector3(-0.519 + 1.038 * t + 0.36 * sin(t * PI), 0.756 - t * 0.505, 1.204 * (1.0 - t) - 0.931 * sin(PI * t))
	# Blend in ankle space, then solve. Interpolating knee angles sinks soles.
	_place_foot(index, Vector3(0, 0.251, 0).lerp(f, run))


func _place_foot(index: int, f: Vector3) -> void:
	var down := position.y - f.y
	var d := clampf(Vector2(f.x, down).length(), 0.1, THIGH + SHIN - 0.001)
	var spread := acos(clampf((THIGH * THIGH + d * d - SHIN * SHIN) / (2 * THIGH * d), -1, 1))
	var hip := -atan2(f.x, down) - spread
	var bend := acos(clampf((d * d - THIGH * THIGH - SHIN * SHIN) / (2 * THIGH * SHIN), -1, 1))
	thighs[index].rotation.x = hip
	shins[index].rotation.x = bend
	boots[index].rotation.x = f.z - hip - bend
