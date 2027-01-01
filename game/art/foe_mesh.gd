extends "kit.gd"
## Build once per species. UV.x selects an articulated group in foe_motion,
## UV.y stores the local emitter strength. All joints share a single surface.

const SIDE := Vector3(0, PI / 2, 0)
const TOP := Vector3(-PI / 2, 0, 0)
const BLACK := Color("150f27")
const GUN := Color("393145")
const RIM := Color("73627c")
const PLUM := Color("44184d")
const BERRY := Color("792d85")
const PINK := Color("ff158e")
const HOT := Color("ff3134")
const LACQUER := Color("cc1531")
const SCARLET := Color("ff3634")
const WINE := Color("740e2a")
const BRASS := Color("ca6114")
const SUN := Color("ffbf28")
const IVORY := Color("fff1ce")
const BONE := Color("db9d76")
const JADE := Color("00e6ed")
const EMBER := Color("ff5612")
const VIOLET := Color("9245fc")
const MINT := Color("119f99")
const PATINA := Color("185263")
const INK_BLUE := Color("221735")
const INDIGO := Color("39204e")
const APRICOT := Color("ff9229")
const LILAC := Color("f96dff")
# Alpha is a finish selector in foe_enamel. The pass stays opaque.
const CLOISONNE := Color("063944",0.36)
const VERMILION := Color("dc233d",0.36)
const MOONSTONE := Color("fff5df",0.36)
const BURNISHED := Color("d67524",0.17)
const GILDING := Color("ffcb55",0.17)
const MULBERRY_INK := Color("5c1765",0.36)
const PAPER := Color("a530d4",0.64)
const SILK := Color("db1835",0.64)


func build(kind: int) -> ArrayMesh:
	match kind:
		0: _mouse()
		1: _steamer()
		2: _saucer()
		3: _lion()
		4: _hare()
		5: _lantern()
		6: _fish()
		7: _parasol()
		8: _censer()
		9: _crab()
		10: _rattle()
		11: _fox()
		12: _bell()
		13: _crow()
	surface.index()
	return surface.commit()


func _joint(id: int, glow := 0.0) -> void:
	surface.set_uv(Vector2(id, glow))


func _box(x: float, y: float, z: float, w: float, h: float, d: float,
		paint: Color, cut := 0.022, turn := Vector3.ZERO) -> void:
	block(Vector3(x, y, z), Vector3(w, h, d), paint, cut, turn, minf(cut * 0.5, 0.018))


# Stamp an octagonal relief, a tapered stud or a sheet into the same
# surface as the chassis. Share each planar face's normal before indexing.
func _press(at: Vector3, outline: PackedVector2Array, depth: float, paint: Color,
		turn: Vector3, taper: float) -> void:
	var frame := Basis.from_euler(turn)
	var back := PackedVector3Array()
	var front := PackedVector3Array()
	for xy in outline:
		var offset := frame.x*xy.x+frame.y*xy.y
		back.append(at+offset-frame.z*depth*0.5)
		front.append(at+offset*taper+frame.z*depth*0.5)
	surface.set_color(paint)
	for i in outline.size():
		var j := (i+1)%outline.size()
		_wall(back[i],back[j],front[j],front[i])
	for side in [-1.0,1.0]:
		var face := front if side>0.0 else back
		surface.set_normal(frame.z*side)
		for i in range(1,face.size()-1):
			surface.add_vertex(face[0])
			surface.add_vertex(face[i+1] if side>0 else face[i])
			surface.add_vertex(face[i] if side>0 else face[i+1])


func _relief(x: float, y: float, z: float, w: float, h: float, d: float,
		paint: Color, cut := 0.022, turn := Vector3.ZERO) -> void:
	var u := w*0.5
	var v := h*0.5
	var c := minf(cut,minf(u,v)*0.91)
	_press(Vector3(x,y,z),PackedVector2Array([
		Vector2(-u+c,-v),Vector2(u-c,-v),Vector2(u,-v+c),Vector2(u,v-c),
		Vector2(u-c,v),Vector2(-u+c,v),Vector2(-u,v-c),Vector2(-u,-v+c)
	]),d,paint,turn,0.878)


func _stud(at: Vector3, radius: float, depth: float, paint: Color,
		turn := Vector3.ZERO, sides := 8) -> void:
	var edge := PackedVector2Array()
	for i in sides:
		edge.append(Vector2.from_angle((i+0.5)*TAU/sides)*radius)
	_press(at,edge,depth,paint,turn,0.785)


func _strut(a: Vector3,b: Vector3,width: float,paint: Color,thickness := -1.0) -> void:
	var w := width*0.5
	var h := w if thickness<0 else thickness*0.5
	var tilt := Basis(Quaternion(Vector3.BACK,a.direction_to(b))).get_euler()
	_press(a.lerp(b,0.5),PackedVector2Array([Vector2(-w,-h),Vector2(w,-h),
		Vector2(w,h),Vector2(-w,h)]),a.distance_to(b),paint,tilt,0.79)


func _key_loop(at: Vector3,frame: Basis,outer: float,inner: float,depth: float) -> void:
	for i in 8:
		var a := frame*Vector3(cos(i*PI/4),sin(i*PI/4),0)
		var b := frame*Vector3(cos((i+1)*PI/4),sin((i+1)*PI/4),0)
		var f := at+frame.z*depth*0.5
		var r := at-frame.z*depth*0.5
		surface.set_color(GILDING)
		_wall(f+a*outer,f+b*outer,f+b*inner,f+a*inner)
		_wall(r+b*outer,r+a*outer,r+a*inner,r+b*inner)
		_wall(r+a*outer,r+b*outer,f+b*outer,f+a*outer)
		surface.set_color(BURNISHED)
		_wall(r+b*inner,r+a*inner,f+a*inner,f+b*inner)


func _mouse() -> void:
	_joint(0)
	_box(0, 0.377, -0.113, 0.542, 0.362, 0.642, PLUM, 0.056)
	_relief(0, 0.381, -0.119, 0.552, 0.39, 0.098, Color("310f40"))
	_relief(0, 0.533, -0.112, 0.41, 0.119, 0.449, BERRY)
	_box(0, 0.414, 0.263, 0.655, 0.406, 0.412, MULBERRY_INK, 0.054)
	_relief(0, 0.572, 0.26, 0.532, 0.128, 0.381, BERRY)
	_relief(0, 0.39, 0.463, 0.608, 0.236, 0.065, BLACK)
	_relief(0, 0.323, 0.52, 0.543, 0.124, 0.128, IVORY)
	_relief(0, 0.393, 0.571, 0.119, 0.074, 0.078, BLACK, 0.014)
	_relief(0, 0.403, -0.427, 0.207, 0.181, 0.102, GUN)
	_relief(0, 0.612, -0.111, 0.143, 0.067, 0.32, BURNISHED, 0.017)
	_relief(0, 0.647, -0.104, 0.092, 0.057, 0.118, GILDING, 0.012)
	for s in [-1, 1]:
		_joint(0)
		# The split case exposes the spring and three teeth at either side.
		_relief(s*0.149,0.571,-0.107,0.157,0.085,0.349,MULBERRY_INK,0.017)
		for i in 3:
			tile(Vector3(s*0.147,0.614,-0.205+i*0.093),Vector3(0.116,0.046,0.043),
				GILDING if i==1 else BURNISHED,Vector3(-PI/2,s*0.287,0))
		tile(Vector3(s*0.178,0.456,0.518),Vector3(0.064,0.117,0.026),MULBERRY_INK)
		tile(Vector3(s*0.162,0.485,0.536),Vector3(0.036,0.041,0.019),MOONSTONE)
		_relief(s * 0.085, 0.235, 0.528, 0.085, 0.128, 0.073, WHITE, 0.009)
		_relief(s * 0.208, 0.551, 0.483, 0.224, 0.066, 0.072, PLUM, 0.012, Vector3(0, 0, s * 0.23))
		_joint(0, 2.6)
		_relief(s * 0.191, 0.456, 0.496, 0.159, 0.122, 0.04, PINK, 0.009)
		_relief(s * 0.315, 0.452, 0.407, 0.039, 0.116, 0.098, PINK, 0.009)
		_joint(4)
		var angle := Vector3(-0.22, s * 0.12, -s * 0.50)
		_relief(s * 0.239, 0.638, 0.165, 0.143, 0.204, 0.134, PLUM, 0.02, angle)
		_relief(s * 0.322, 0.778, 0.14, 0.256, 0.341, 0.119, BERRY, 0.062, angle)
		_relief(s * 0.331, 0.788, 0.194, 0.173, 0.254, 0.064, Color("ff70b3"), 0.043, angle)
		_joint(0)
		_stud(Vector3(s*0.278,0.407,-0.152),0.108,0.078,BURNISHED,Vector3(0,s*PI*0.5,0))
		_stud(Vector3(s*0.32,0.407,-0.152),0.068,0.028,BLACK,Vector3(0,s*PI*0.5,0),6)
		_stud(Vector3(s*0.338,0.407,-0.152),0.037,0.026,GILDING,Vector3(0,s*PI*0.5,0),6)
		_relief(s*0.066,0.343,0.587,0.062,0.068,0.029,BONE)
		_joint(5)
		for n in 2:
			_strut(Vector3(s*0.17,0.36,0.567),Vector3(s*(0.419+n*0.05),0.29+n*0.084,0.571),
				0.024,GILDING)
		for j in [-1, 1]:
			_joint(1 if s == j else 2)
			_relief(s * 0.212, 0.177, j * 0.27, 0.139, 0.199, 0.132, BONE)
			_relief(s * 0.236, 0.072, j * 0.27 + 0.039, 0.158, 0.144, 0.197, IVORY)
	# Twin hollow bows on a metal spindle.
	_joint(3)
	var start := Vector3(0, 0.47, -0.36)
	var shaft := Basis(Vector3.RIGHT, -0.70)
	block(start + shaft.y * 0.16, Vector3(0.071, 0.35, 0.071), GILDING, 0.01, shaft.get_euler())
	for s in [-1, 1]:
		var centre: Vector3 = start + shaft.y * 0.361 + Vector3.RIGHT * (s * 0.105)
		_key_loop(centre,shaft,0.118,0.058,0.076)
	# The cut crystal remains visible above the visor at the high game angle.
	_joint(0)
	_stud(Vector3(0,0.662,0.287),0.092,0.107,BURNISHED,TOP)
	_joint(6,1.46)
	_stud(Vector3(0,0.742,0.287),0.068,0.107,PINK,Vector3(PI*0.5,0,0),5)
	_stud(Vector3(0,0.835,0.287),0.069,0.085,LILAC,TOP,5)


func _steamer() -> void:
	_joint(10)
	_box(0, 0.521, 0, 0.988, 0.458, 0.86, VERMILION, 0.094)
	_box(0, 0.38, 0, 0.89, 0.166, 0.826, LACQUER, 0.043)
	_relief(0, 0.3, 0, 0.775, 0.083, 0.741, BURNISHED)
	_relief(0, 0.735, 0, 1.007, 0.099, 0.843, BURNISHED)
	_relief(0, 0.532, 0.415, 0.856, 0.421, 0.128, LACQUER, 0.039)
	_relief(0, 0.56, 0.471, 0.723, 0.244, 0.053, WINE)
	_relief(0, 0.42, 0.479, 0.658, 0.11, 0.042, BLACK, 0.01)
	for i in 4:
		_relief(-0.209 + 0.14 * i, 0.42, 0.505, 0.117, 0.078, 0.053, IVORY, 0.008)
	for s in [-1, 1]:
		_joint(10)
		_relief(s*0.33,0.516,-0.434,0.099,0.372,0.057,BURNISHED)
		for y in [0.401,0.618]:
			_stud(Vector3(s*0.33,y,-0.473),0.036,0.038,GILDING,Vector3(0,PI,0),6)
		for j in 2:
			tile(Vector3(s*(0.054+j*0.114),0.514,-0.433),Vector3(0.063,0.215,0.052),WINE,
				Vector3(0,PI,s*0.131))
		_relief(s * 0.48, 0.574, -0.044, 0.146, 0.214, 0.34, LACQUER)
		_relief(s * 0.509, 0.587, -0.044, 0.102, 0.099, 0.195, BURNISHED)
		# Pair of brass travel stops slide independently of the rice dome.
		_joint(14)
		_strut(Vector3(s*0.502,0.575,0),Vector3(s*0.599,0.835,0),0.084,BURNISHED)
		_stud(Vector3(s*0.586,0.759,0),0.132,0.098,GILDING,Vector3(0,s*PI/2,0))
		_stud(Vector3(s*0.639,0.759,0),0.073,0.038,WINE,Vector3(0,s*PI/2,0),6)
		_relief(s*0.24,0.693,0.508,0.308,0.061,0.087,GILDING,0.012,Vector3(0,0,s*0.17))
		_joint(10, 2.4)
		_relief(s * 0.189, 0.592, 0.508, 0.217, 0.124, 0.054, HOT, 0.012, Vector3(0, 0, s * 0.13))
		_joint(11 if s > 0 else 12)
		_relief(s * 0.277, 0.23, 0, 0.146, 0.29, 0.143, GUN)
		_box(s * 0.28, 0.086, 0.024, 0.232, 0.172, 0.294, LACQUER)
		_relief(s * 0.28, 0.042, 0.043, 0.246, 0.082, 0.309, WINE)
	_joint(10, 1.85)
	wheel(Vector3(0, 0.789, 0), 0.407, 0.185, HOT, TOP, 12)
	_joint(13)
	_box(0, 0.787, 0, 1.121, 0.198, 0.965, MOONSTONE, 0.052)
	for s in [-1,1]:
		_relief(s*0.48,0.861,-0.023,0.119,0.092,0.201,BURNISHED)
	_box(0, 0.916, 0, 0.897, 0.165, 0.762, WHITE, 0.049)
	_relief(0, 1.003, 0, 0.661, 0.127, 0.614, IVORY)
	for i in 8:
		var a := i * TAU / 8.0
		_relief(sin(a)*0.246,1.045,cos(a)*0.246,0.17,0.142,0.295,
			WHITE,0.041,Vector3(0.374,a,0))
		if i%2==1:
			_relief(sin(a)*0.451,0.897,cos(a)*0.451,0.176,0.058,0.18,
				Color("233c35",0.64),0.018,Vector3(0.535,a,0))
	_joint(15)
	for i in 5:
		var a := i * TAU / 5.0
		_box(sin(a) * 0.121, 1.14, cos(a) * 0.121, 0.117, 0.121, 0.181,
			Color("7ac72b") if i % 2 else Color("219544"), 0.013, Vector3(-0.43, a, 0))


func _saucer() -> void:
	_joint(20)
	wheel(Vector3(0, 1.061, 0), 0.446, 0.239, GUN, TOP, 12)
	wheel(Vector3(0, 1.213, 0), 0.447, 0.111, RIM, TOP, 12)
	wheel(Vector3(0, 1.278, 0), 0.354, 0.126, BLACK, TOP, 12)
	wheel(Vector3(0, 0.936, 0), 0.322, 0.087, BLACK, TOP, 12)
	_joint(20, 2.5)
	wheel(Vector3(0, 0.865, 0), 0.294, 0.116, PINK, TOP, 12)
	wheel(Vector3(0, 0.788, 0), 0.188, 0.055, PINK, TOP)
	_joint(21)
	wheel(Vector3(0, 1.112, 0), 0.621, 0.16, BLACK, TOP, 12)
	for i in 12:
		var a := TAU * i / 12.0
		var rot := Vector3(0, a, 0)
		_joint(21)
		_box(sin(a) * 0.516, 1.13, cos(a) * 0.516, 0.262, 0.162, 0.182, RIM, 0.019, rot)
		if i%2:
			_joint(24)
			_relief(sin(a)*0.48,1.257,cos(a)*0.48,0.176,0.079,0.228,BURNISHED,0.028,
				Vector3(0.31,a,0))
			tile(Vector3(sin(a)*0.479,1.299,cos(a)*0.479),Vector3(0.098,0.128,0.036),
				GILDING,Vector3(-PI/2+0.31,a,0))
		if i % 2 == 0:
			_joint(21, 2.3)
			_relief(sin(a) * 0.546, 1.143, cos(a) * 0.546, 0.112, 0.151, 0.169, PINK, 0.011, rot)
	_joint(22, 1.9)
	wheel(Vector3(0, 1.339, 0), 0.253, 0.243, PINK, TOP)
	_joint(22)
	wheel(Vector3(0, 1.379, 0), 0.281, 0.118, GUN, TOP)
	wheel(Vector3(0, 1.453, 0), 0.224, 0.052, RIM, TOP)
	_joint(22, 2.5)
	wheel(Vector3(0, 1.495, 0), 0.089, 0.054, HOT, TOP)
	for s in [-1,1]:
		_joint(22)
		_relief(s*0.251,1.426,0,0.073,0.289,0.104,BURNISHED,0.014,Vector3(0,0,-s*0.56))
		_joint(22,1.43)
		_relief(s*0.321,1.549,0,0.102,0.102,0.104,PINK,0.019)
	_joint(23)
	_box(0, 0.927, 0.306, 0.284, 0.196, 0.306, PLUM, 0.037)
	_relief(0, 0.925, 0.462, 0.245, 0.166, 0.113, BLACK)
	_joint(25)
	_stud(Vector3(0,0.931,0.543),0.119,0.123,GILDING)
	_joint(25,2.04)
	_stud(Vector3(0,0.931,0.618),0.083,0.046,PINK)
	_joint(22)
	for s in [-1,1]:
		_relief(s*0.115,1.389,0.226,0.199,0.13,0.102,BLACK,0.028,Vector3(0,0,s*0.31))
		_joint(22,1.91)
		_relief(s*0.109,1.385,0.279,0.133,0.062,0.067,HOT,0.016,Vector3(0,0,s*0.28))
		_joint(22)


func _lion() -> void:
	# The central chassis remains exposed below the segmented festival cape.
	_joint(30)
	_box(0, 1.338, -0.265, 2.008, 1.369, 2.308, WINE, 0.214)
	_box(0, 0.829, -0.224, 1.604, 0.526, 1.963, GUN, 0.097)
	_box(0, 1.7, -0.33, 2.094, 1.26, 2.213, LACQUER, 0.316)
	for j in 3:
		var z := -1.194 + 0.517 * j
		var y := 2.257 + 0.105 * j
		_box(0, y - 0.201, z, 2.209, 0.718, 0.497, LACQUER if j % 2 else WINE, 0.277)
		_box(0, y + 0.12, z, 1.548, 0.202, 0.463, SCARLET if j != 1 else LACQUER, 0.088)
		_box(0, y + 0.225, z, 0.554, 0.118, 0.476, SUN, 0.054)
		_box(0, y + 0.296, z, 0.239, 0.081, 0.326, WINE)
		for s in [-1, 1]:
			_box(s * 0.948, y + 0.022, z, 0.647, 0.209, 0.443, LACQUER,
				0.077, Vector3(0, 0, -s * 0.7))
			_box(s * 0.993, y + 0.103, z, 0.481, 0.117, 0.158, SUN,
				0.039, Vector3(0, 0, -s * 0.7))
			_box(s * 1.008, y - 0.525, z, 0.441, 0.969, 0.433, LACQUER, 0.108)
			_box(s * 1.049, y - 0.834, z, 0.454, 0.138, 0.449, SUN)
			_box(s * 1.113, y - 1.011, z, 0.311, 0.246, 0.34, WINE, 0.062)
	_joint(33)
	_box(0, 1.52, -1.529, 0.572, 0.512, 0.668, BRASS, 0.088, Vector3(0.37, 0, 0))
	_box(0, 1.814, -1.796, 0.512, 0.658, 0.421, LACQUER, 0.095, Vector3(-0.28, 0, 0))
	_box(0, 2.088, -1.784, 0.637, 0.243, 0.542, SUN, 0.064)
	_box(0, 2.299, -1.83, 0.797, 0.392, 0.626, IVORY, 0.132)
	_box(0, 2.483, -1.779, 0.436, 0.251, 0.467, WHITE, 0.075)
	for s in [-1, 1]:
		_lion_leg(s, true)
		_lion_leg(s, false)
	_lion_mask()
	_lion_jaw()


func _lion_leg(s: int, front: bool) -> void:
	var part := (34 if front else 36) + (1 if s < 0 else 0)
	var x := s * (1.129 if front else 1.044)
	var z := 0.985 if front else -1.034
	var sign_z := 1.0 if front else -1.0
	_joint(part)
	wheel(Vector3(x, 0.89, z - sign_z * 0.269), 0.383, 0.589, GUN, SIDE)
	_box(x, 0.714, z - sign_z * 0.131, 0.703, 0.562, 0.788, LACQUER,
		0.113, Vector3(sign_z * 0.609, 0, 0))
	_box(x, 0.537, z + sign_z * 0.073, 0.781, 0.223, 0.688, SUN, 0.068)
	_box(x, 0.358, z + 0.047, 0.611, 0.348, 0.625, GUN, 0.084)
	_box(x, 0.216, z + 0.165, 0.806, 0.416, 0.594, BLACK, 0.07)
	for j in 3:
		var dx := x + (j - 1) * 0.267
		var dz := z + (0.487 if j == 1 else 0.41)
		_joint(part)
		_box(dx, 0.201, dz, 0.253, 0.392, 0.439, GUN, 0.046)
		_box(dx, 0.372, dz - 0.075, 0.187, 0.132, 0.248, SUN)
		_box(dx, 0.154, dz + 0.158, 0.234, 0.282, 0.191, BRASS, 0.047)
		_joint(part, 2.1)
		_box(dx, 0.105, dz + 0.258, 0.17, 0.171, 0.063, Color("ff9b1c"))


func _lion_mask() -> void:
	_joint(31)
	_box(0, 2.102, 0.483, 2.521, 1.827, 1.514, WINE, 0.319)
	_box(0, 2.303, 0.87, 2.474, 1.427, 1.078, LACQUER, 0.25)
	_box(0, 2.86, 0.658, 2.08, 0.381, 1.194, SCARLET, 0.147)
	_box(0, 1.327, 1.126, 1.849, 0.831, 0.497, BLACK, 0.113)
	_box(0, 1.614, 1.312, 2.318, 0.367, 0.479, WINE, 0.125)
	for s in [-1, 1]:
		_lion_side(s)
		_lion_eye(s)
	# A bright forehead pearl framed by a low, tiered cloud crown.
	_joint(31)
	_box(0, 2.875, 1.227, 0.704, 0.459, 0.552, WINE, 0.117)
	_box(0, 3.073, 1.009, 0.56, 0.245, 0.566, SUN, 0.082)
	_box(0, 3.239, 0.87, 0.337, 0.231, 0.363, LACQUER, 0.054)
	_box(0, 3.372, 0.852, 0.187, 0.113, 0.268, SCARLET)
	wheel(Vector3(0, 2.771, 1.461), 0.338, 0.208, SUN)
	wheel(Vector3(0, 2.771, 1.575), 0.248, 0.084, LACQUER)
	_joint(31, 1.58)
	_box(0, 2.771, 1.638, 0.201, 0.201, 0.099, JADE, 0.023, Vector3(0, 0, PI / 4.0))
	_box(0, 3.131, 1.178, 0.32, 0.159, 0.327, JADE)
	# Two flared nostrils over a stepped ivory moustache.
	_joint(31)
	_box(0, 1.971, 1.53, 0.803, 0.383, 0.377, LACQUER, 0.072)
	_box(0, 1.987, 1.722, 0.462, 0.206, 0.167, SUN, 0.048)
	_box(0, 1.745, 1.616, 1.075, 0.242, 0.353, IVORY, 0.043)
	for s in [-1, 1]:
		_box(s * 0.386, 1.987, 1.705, 0.296, 0.246, 0.218, SCARLET, 0.064)
		_box(s * 0.393, 1.982, 1.822, 0.111, 0.132, 0.061, BLACK)
		_box(s * 0.7, 1.698, 1.577, 0.484, 0.308, 0.39, WHITE, 0.044)
		_box(s * 1.014, 1.69, 1.477, 0.331, 0.384, 0.443, IVORY, 0.068)
		_box(s * 1.173, 1.77, 1.382, 0.203, 0.289, 0.371, WHITE)
		_box(s * 0.548, 1.463, 1.538, 0.181, 0.326, 0.184, WHITE, 0.017)
		for j in 2:
			_box(s*1.215,1.524-j*0.176,1.525,0.723,0.096,0.118,SUN,0.016,Vector3(0,-s*0.281,s*(0.23-j*0.33)))


func _lion_side(s: int) -> void:
	_joint(31)
	# Folded ear, three overlapping tufts and the powered cheek hinge.
	var out := Vector3(0, 0, -s * 0.42)
	_box(s * 1.013, 2.915, 0.281, 0.769, 0.598, 0.649, IVORY, 0.182, out)
	_box(s * 1.052, 2.934, 0.542, 0.561, 0.39, 0.313, WINE, 0.117, out)
	_box(s * 1.015, 2.918, 0.677, 0.346, 0.179, 0.143, SCARLET, 0.067, out)
	for i in 3:
		var z := -0.373 + 0.384 * i
		# Stagger the overlapping plates to avoid coplanar cheek faces.
		var edge := 1.091 + i * 0.034
		_box(s * edge, 1.892 + i * 0.13, z, 0.541, 1.187, 0.521, LACQUER if i != 1 else WINE,
			0.127, Vector3(0.417, 0, 0))
		_box(s * (edge + 0.039), 1.576 + i * 0.13, z - 0.154, 0.551, 0.199, 0.533, SUN,
			0.052, Vector3(0.417, 0, 0))
		_box(s * (edge + 0.062), 1.323 + i * 0.13, z - 0.263, 0.454, 0.432, 0.456, WINE,
			0.107, Vector3(0.417, 0, 0))
	wheel(Vector3(s * 1.246, 2.074, 0.777), 0.534, 0.302, GUN, SIDE)
	wheel(Vector3(s * 1.425, 2.074, 0.777), 0.457, 0.198, SUN, SIDE)
	wheel(Vector3(s * 1.508, 2.074, 0.777), 0.298, 0.115, BRASS, SIDE)
	wheel(Vector3(s * 1.554, 2.074, 0.777), 0.222, 0.065, BLACK, SIDE)
	_joint(31, 1.94)
	_box(s * 1.597, 2.074, 0.777, 0.086, 0.27, 0.25, JADE, 0.017)


func _lion_eye(s: int) -> void:
	var x := s * 0.692
	var look := Vector3(-0.223, 0, 0)
	_joint(31)
	wheel(Vector3(x, 2.254, 1.393), 0.523, 0.351, WINE, look, 12)
	wheel(Vector3(x, 2.277, 1.536), 0.472, 0.233, BRASS, look, 12)
	_joint(31, 1.56)
	wheel(Vector3(x, 2.289, 1.621), 0.401, 0.133, Color("ff9c16"), look, 12)
	_joint(31)
	wheel(Vector3(x - s * 0.041, 2.312, 1.68), 0.262, 0.137, LACQUER, look)
	wheel(Vector3(x - s * 0.078, 2.319, 1.738), 0.168, 0.115, BLACK, look)
	_joint(31, 0.98)
	_box(x - s * 0.102, 2.352, 1.796, 0.078, 0.083, 0.053, SUN, 0.014)
	_joint(38)
	# Raised ends keep the direction of the gaze legible from a high camera.
	_box(s * 0.546, 2.557, 1.608, 0.555, 0.196, 0.241, WINE, 0.037, Vector3(0, 0, s * 0.522))
	_box(s * 0.382, 2.553, 1.587, 0.247, 0.282, 0.316, IVORY, 0.048)
	_box(s * 0.586, 2.689, 1.563, 0.346, 0.262, 0.336, WHITE, 0.037)
	_box(s * 0.827, 2.765, 1.498, 0.322, 0.242, 0.407, IVORY, 0.042)
	_box(s * 1.063, 2.778, 1.367, 0.299, 0.254, 0.471, WHITE, 0.051)
	_box(s * 1.244, 2.683, 1.268, 0.194, 0.277, 0.319, IVORY, 0.044)


func _lion_jaw() -> void:
	_joint(32)
	_box(0, 1.054, 1.236, 1.792, 0.336, 0.93, WINE, 0.127)
	_box(0, 0.956, 1.492, 1.557, 0.212, 0.544, IVORY, 0.055)
	_box(0, 1.136, 1.457, 0.997, 0.25, 0.563, LACQUER, 0.052)
	for i in range(-3,4):
		var lock := Vector3(0.133*i,0.812+0.032*absi(i),1.723)
		var sweep := Vector3(-0.157,0,0.078*i)
		tile(lock,Vector3(0.128,0.42-0.031*absi(i),0.131),IVORY,sweep)
		tile(lock+Vector3(0,-0.066,0.058),Vector3(0.065,0.119,0.041),GILDING,sweep)
	for s in [-1, 1]:
		_box(s * 0.811, 1.243, 1.084, 0.237, 0.444, 0.67, BRASS, 0.069)
		_box(s * 0.683, 1.161, 1.498, 0.146, 0.237, 0.191, WHITE)
		_box(s * 0.825, 1.045, 1.453, 0.237, 0.211, 0.382, WHITE, 0.041)
	_joint(32, 2.3)
	_box(0, 1.156, 1.739, 0.688, 0.091, 0.08, HOT)

# The late-night patrol. Distinct joints carry each silhouette's visual cue:
# ears, a fuse, split tail fins, a folding canopy, a lid, saw jaws or beaters.
func _hare() -> void:
	_joint(40)
	_box(0,0.422,0.02,0.502,0.419,0.71,IVORY,0.08)
	_box(0,0.55,0.264,0.63,0.433,0.51,MOONSTONE,0.072)
	_relief(0,0.715,0.437,0.164,0.171,0.157,VERMILION,0.027,Vector3(0,0,PI/4))
	tile(Vector3(0,0.724,0.52),Vector3(0.091,0.091,0.042),GILDING,Vector3(0,0,PI/4))
	_relief(0,0.548,0.498,0.545,0.25,0.09,WINE,0.075)
	_box(0,0.43,-0.39,0.222,0.225,0.16,APRICOT,0.044)
	_relief(0,0.49,0.546,0.076,0.092,0.068,SCARLET,0.022)
	for s in [-1,1]:
		_joint(40,2.6)
		_relief(s*0.15,0.577,0.56,0.137,0.082,0.04,HOT,0.012,Vector3(0,0,s*0.21))
		_joint(40)
		_relief(s*0.193,0.668,0.534,0.236,0.052,0.08,BURNISHED,0.012,Vector3(0,0,s*0.255))
		_stud(Vector3(s*0.303,0.60,0.18),0.099,0.095,VERMILION,Vector3(0,s*PI/2,0))
		tile(Vector3(s*0.348,0.60,0.18),Vector3(0.085,0.085,0.036),GILDING,Vector3(0,s*PI/2,PI/4))
		_joint(44 if s>0 else 45)
		_strut(Vector3(s*0.282,0.417,0.141),Vector3(s*0.326,0.269,0.35),0.121,VERMILION)
		_relief(s*0.315,0.307,0.36,0.175,0.164,0.192,GILDING)
		_relief(s*0.323,0.284,0.452,0.105,0.114,0.074,MOONSTONE)
		_joint(40)
		wheel(Vector3(s*0.362,0.51,-0.17),0.146,0.381,INDIGO)
		wheel(Vector3(s*0.362,0.51,-0.22),0.156,0.137,GILDING)
		_joint(40,2.3)
		wheel(Vector3(s*0.362,0.51,-0.368),0.092,0.101,EMBER)
		_joint(43,1.34)
		_relief(s*0.362,0.51,-0.486,0.124,0.122,0.221,APRICOT,0.029)
		_joint(41 if s>0 else 46)
		var rake := Vector3(-0.78,0,-s*0.32)
		_box(s*0.225,0.929,-0.067,0.216,0.857,0.191,IVORY,0.072,rake)
		_relief(s*0.229,1.008,0.013,0.116,0.67,0.073,LACQUER,0.043,rake)
		for j in 2:
			tile(Vector3(s*0.229,1.008,0.013)+Basis.from_euler(rake)*Vector3(0,0.087-j*0.118,0.043),
				Vector3(0.089,0.048,0.041),GILDING,rake)
		_box(s*0.308,1.188,-0.32,0.202,0.17,0.193,GILDING,0.039,rake)
		_joint(42)
		wheel(Vector3(s*0.276,0.281,-0.124),0.196,0.153,WINE,SIDE)
		wheel(Vector3(s*0.346,0.281,-0.124),0.126,0.075,GILDING,SIDE)
		_box(s*0.237,0.148,-0.22,0.184,0.282,0.249,LACQUER)
		_box(s*0.237,0.095,-0.157,0.234,0.19,0.39,IVORY,0.034)


func _lantern() -> void:
	# Bulging silk shell with a hot belly and a shaded upper shoulder.
	_joint(50,1.06)
	_stud(Vector3(0,1.039,0),0.532,0.313,Color("ed3524",0.64),TOP,12)
	_joint(50,1.54)
	_stud(Vector3(0,0.737,0),0.534,0.362,Color("ff7119",0.64),Vector3(PI/2,0,0),12)
	_joint(50)
	for i in 8:
		var a := (i+0.5)*TAU/8.0
		var axis := Vector3(sin(a),0,cos(a))
		var rim := axis*0.518+Vector3.UP*0.894
		_strut(axis*0.398+Vector3.UP*0.536,rim,0.064,SILK)
		_strut(rim,axis*0.394+Vector3.UP*1.191,0.069,SILK)
		tile(axis*0.409+Vector3.UP*1.194,Vector3(0.091,0.143,0.058),GILDING,Vector3(0,a,0))
		if i not in [0,7]:
			tile(rim+axis*0.034,Vector3(0.128,0.128,0.041),BURNISHED,Vector3(0,a,PI/4))
			tile(rim+axis*0.056,Vector3(0.079,0.079,0.028),GILDING,Vector3(0,a,PI/4))
	wheel(Vector3(0,1.199,0),0.417,0.139,WINE,TOP)
	wheel(Vector3(0,1.297,0),0.327,0.087,GILDING,TOP)
	wheel(Vector3(0,0.511,0),0.397,0.112,WINE,TOP)
	wheel(Vector3(0,0.436,0),0.291,0.091,GILDING,TOP)
	_relief(0,0.84,0.488,0.695,0.283,0.099,WINE,0.071)
	_stud(Vector3(0,1.075,0.461),0.104,0.081,GILDING)
	_stud(Vector3(0,1.075,0.512),0.059,0.043,VERMILION)
	_stud(Vector3(0,1.349,0),0.186,0.094,GUN,TOP)
	for s in [-1,1]:
		_relief(s*0.108,1.045,0.486,0.18,0.081,0.058,GILDING,0.039,Vector3(0,0,-s*0.22))
	for s in [-1,1]:
		_joint(50,2.4)
		_relief(s*0.172,0.865,0.549,0.227,0.093,0.046,GILDING,0.015,Vector3(0,0,s*0.22))
		_joint(51)
		_relief(s*0.088,0.251,0,0.107,0.317,0.113,LACQUER)
		_relief(s*0.088,0.103,0,0.123,0.066,0.137,APRICOT)
	_joint(52)
	_strut(Vector3(0,1.364,0),Vector3(0.055,1.529,0),0.085,BLACK)
	_strut(Vector3(0.051,1.513,0),Vector3(0.21,1.567,0),0.077,BURNISHED)
	_joint(52,2.5)
	_relief(0.213,1.569,0,0.126,0.139,0.131,APRICOT,0.018,Vector3(0,0,0.59))
	_joint(53,1.93)
	for i in 5:
		var ray := Vector3(cos(i*TAU/5),sin(i*TAU/5),0)
		var tip := Vector3(0.213,1.569,0)
		_strut(tip+ray*0.104,tip+ray*0.19,0.029,GILDING)


func _fish() -> void:
	_joint(60)
	_box(0,0.899,0,0.57,0.506,0.897,VERMILION,0.101)
	_box(0,1.089,-0.011,0.474,0.211,0.667,APRICOT,0.074)
	for s in [-1,1]:
		for i in 2:
			tile(Vector3(s*0.11,1.195,0.097+0.117*i),Vector3(0.144,0.063,0.047),
				GILDING if i else VERMILION,Vector3(-PI/2,s*0.512,0))
	_box(0,0.923,0.346,0.649,0.369,0.375,IVORY,0.082)
	_relief(0,0.906,0.524,0.413,0.286,0.096,WINE,0.065)
	_joint(64)
	_stud(Vector3(0,0.909,0.586),0.138,0.092,GILDING)
	_joint(64,2.25)
	_stud(Vector3(0,0.909,0.63),0.087,0.057,HOT)
	for s in [-1,1]:
		_joint(65 if s>0 else 66)
		_strut(Vector3(s*0.112,0.895,0.591),Vector3(s*0.255,0.802,0.667),0.033,GILDING)
		_strut(Vector3(s*0.255,0.802,0.667),Vector3(s*0.389,0.851,0.605),0.027,BURNISHED)
	for i in 3:
		_joint(60)
		_relief(0,1.15+(2-i)*0.039,-0.276+i*0.153,0.1,0.291,0.115,SCARLET,0.016,Vector3(-0.59,0,0))
	for s in [-1,1]:
		_joint(60)
		wheel(Vector3(s*0.292,0.973,0.311),0.166,0.168,WINE,SIDE)
		_joint(60,2.1)
		wheel(Vector3(s*0.385,0.973,0.311),0.091,0.038,GILDING,SIDE)
		_joint(60)
		for i in 3:
			_relief(s*0.273,0.916,0.13-0.14*i,0.091,0.251,0.156,
				MOONSTONE if i==0 else (GILDING if i==1 else VERMILION),0.04,Vector3(-0.489,0,0))
		_joint(61)
		_box(s*0.124,0.9,-0.5,0.211,0.252,0.389,WINE,0.02,Vector3(0,-s*0.66,0))
		_box(s*0.259,0.94,-0.694,0.23,0.168,0.314,APRICOT,0.041,Vector3(0,-s*0.58,0))
		_relief(s*0.353,0.927,-0.774,0.089,0.243,0.256,MOONSTONE,0.037,Vector3(-0.24,-s*0.64,0))
		_joint(62 if s == 1 else 63)
		_relief(s*0.411,0.901,-0.071,0.488,0.112,0.298,EMBER,0.031,Vector3(0,s*0.51,0))
		_relief(s*0.59,0.914,-0.21,0.273,0.092,0.127,IVORY,0.024,Vector3(0,s*0.51,0))
		_relief(s*0.524,0.965,-0.089,0.306,0.081,0.116,GILDING,0.017,Vector3(0,s*0.51,0))


func _parasol() -> void:
	_joint(70)
	_relief(0,0.535,0,0.095,0.964,0.103,BURNISHED)
	_strut(Vector3(0,0.84,0),Vector3(0,1.348,0),0.074,GILDING)
	_relief(0.116,0.068,0,0.318,0.117,0.13,GILDING)
	_box(0,0.752,0,0.525,0.376,0.54,INDIGO,0.102)
	wheel(Vector3(0,0.761,0.274),0.173,0.127,BLACK)
	_joint(73)
	_stud(Vector3(0,0.767,0.339),0.142,0.093,GILDING)
	_joint(73,2.24)
	_stud(Vector3(0,0.767,0.39),0.094,0.054,LILAC)
	_joint(71)
	# Fold each paper gore toward a valley. The underside and hem close
	# against the same edge so the paper reads at low inspection angles.
	var apex := Vector3(0,1.348,0)
	var hem := Vector3.DOWN*0.047
	for i in 16:
		var a := TAU*i/16
		var b := TAU*(i+1)/16
		var edge := Vector3(sin(a),0,cos(a))*(0.637 if i%2 else 0.732)
		var next := Vector3(sin(b),0,cos(b))*(0.732 if i%2 else 0.637)
		edge.y = 0.963 if i%2 else 1.05
		next.y = 1.05 if i%2 else 0.963
		surface.set_color(PAPER if i%4<2 else Color("511e85",0.64))
		_tri(apex,edge,next)
		surface.set_color(INDIGO)
		_tri(apex+hem,next+hem,edge+hem)
		surface.set_color(MOONSTONE)
		_wall(edge,edge+hem,next+hem,next)
		if not i%2:
			_strut(apex,edge,0.046,BURNISHED)
			_strut(edge.lerp(apex,0.08)+Vector3.UP*0.018,edge.lerp(apex,0.38)+Vector3.UP*0.018,0.052,GILDING)
		else:
			var crest := edge.lerp(apex,0.29)
			tile(crest+Vector3.UP*0.061,Vector3(0.167,0.167,0.065),GILDING,Vector3(-1.025,a,PI/4))
			tile(crest+Vector3.UP*0.089,Vector3(0.106,0.106,0.052),MULBERRY_INK,Vector3(-1.025,a,PI/4))
	_stud(Vector3(0,1.289,0),0.223,0.134,MULBERRY_INK,TOP)
	wheel(Vector3(0,1.371,0),0.096,0.14,GILDING,TOP)
	for i in 8:
		var a := i*TAU/8
		_joint(71)
		_relief(sin(a)*0.713,1.028,cos(a)*0.713,0.126,0.105,0.134,GILDING,0.012,Vector3(0,a,0))
		if i%2:
			_joint(72)
			_relief(sin(a)*0.713,0.863,cos(a)*0.713,0.093,0.299,0.087,SILK)
			_relief(sin(a)*0.713,0.703,cos(a)*0.713,0.123,0.092,0.118,GILDING,0.019)
			_relief(sin(a)*0.713,0.615,cos(a)*0.713,0.157,0.13,0.126,PINK,0.045,Vector3(0,a,0))
		else:
			_relief(sin(a)*0.358,1.214,cos(a)*0.358,0.14,0.062,0.143,IVORY,0.025,Vector3(0,a+PI/4,0))


func _censer() -> void:
	_joint(80)
	_box(0,0.619,0,1.035,0.66,0.92,CLOISONNE,0.113)
	_relief(0,0.42,0,1.064,0.134,0.95,BURNISHED)
	_relief(0,0.922,0,1.19,0.14,1.071,GILDING)
	_relief(0,0.664,0.468,0.794,0.276,0.13,INK_BLUE,0.058)
	for i in range(-2,3):
		var plate := Vector3(i*0.17,0.672,-0.462)
		tile(plate,Vector3(0.131,0.237,0.048),BURNISHED,Vector3(0,PI,0))
		tile(plate+Vector3.FORWARD*0.027,Vector3(0.077,0.144,0.031),CLOISONNE,Vector3(0,PI,0))
	for s in [-1,1]:
		_joint(80,2.11)
		_relief(s*0.204,0.679,0.538,0.22,0.119,0.058,APRICOT,0.015)
		_joint(80)
		_relief(s*0.455,0.667,0.451,0.119,0.402,0.141,BURNISHED,0.034)
		_relief(s*0.329,0.809,0.523,0.223,0.078,0.092,GILDING,0.022,Vector3(0,0,s*0.21))
		_stud(Vector3(s*0.56,0.751,0),0.168,0.22,MINT,Vector3(0,s*PI/2,0))
		_joint(84 if s>0 else 85)
		_key_loop(Vector3(s*0.649,0.909,0),Basis(Vector3.UP,PI/2),0.245,0.137,0.126)
		_relief(s*0.657,1.135,0,0.164,0.149,0.185,CLOISONNE,0.024)
		for l in [-1,1]:
			_joint(81 if l == s else 82)
			_box(0.377*s,0.203,0.31*l,0.23,0.346,0.229,PATINA)
			_relief(0.377*s,0.078,0.31*l,0.267,0.148,0.263,GILDING)
	# The cage telescopes from inside the brass collar into the moving lid.
	_joint(86,0.95)
	_stud(Vector3(0,1.027,0),0.375,0.12,Color("cd59fb"),TOP,12)
	_joint(86)
	for i in 8:
		var axis := Vector3(sin(i*TAU/8),0,cos(i*TAU/8))
		_strut(axis*0.382+Vector3.UP*0.967,axis*0.326+Vector3.UP*1.087,0.056,GILDING)
	_joint(83)
	_box(0,1.073,0,0.891,0.189,0.83,MINT,0.088)
	_stud(Vector3(0,1.213,0),0.26,0.173,CLOISONNE,TOP)
	_key_loop(Vector3(0,1.415,0),Basis.IDENTITY,0.175,0.083,0.153)
	for i in 4:
		var rot := Basis(Vector3.UP,PI*0.5*i)
		_stud(Vector3.UP*1.169+rot.z*0.321,0.102,0.087,BURNISHED,TOP)
		_joint(83,1.8)
		_stud(Vector3.UP*1.212+rot.z*0.321,0.051,0.049,LILAC,TOP)
		_joint(83)


func _crab() -> void:
	_joint(90)
	_box(0,0.451,0,1.041,0.465,0.81,WINE,0.078)
	_relief(0,0.67,-0.074,0.892,0.136,0.662,LACQUER,0.058)
	_relief(0,0.736,-0.134,0.54,0.081,0.423,SCARLET)
	_relief(0,0.483,0.402,0.516,0.222,0.117,BLACK,0.047)
	for i in 5:
		_relief((i-2)*0.084,0.492,0.469,0.061,0.135,0.037,GILDING,0.019)
	for s in [-1,1]:
		_joint(90)
		_relief(s*0.193,0.77,-0.159,0.398,0.082,0.088,GILDING,0.028,Vector3(0,-s*0.51,0))
		for i in 3:
			tile(Vector3(s*0.134,0.778,-0.237+0.109*i),Vector3(0.164,0.057,0.045),WINE,
				Vector3(-PI/2,-s*0.44,0))
		tile(Vector3(s*0.032,0.812,-0.239),Vector3(0.061,0.071,0.039),MOONSTONE,TOP)
		_joint(97)
		_relief(s*0.246,0.722,0.236,0.161,0.361,0.148,GUN)
		wheel(Vector3(s*0.237,0.86,0.267),0.156,0.217,BLACK)
		_joint(97,2.29)
		wheel(Vector3(s*0.237,0.867,0.385),0.091,0.061,GILDING)
		for j in 3:
			_joint(91 if (j+s)%2 == 0 else 92)
			_relief(s*0.591,0.228,-0.34+0.242*j,0.119,0.502,0.165,APRICOT,0.036,Vector3(0,0,s*0.57))
		_joint(93 if s == 1 else 94)
		_box(s*0.587,0.562,0.387,0.499,0.164,0.217,GUN)
		_box(s*0.793,0.508,0.537,0.376,0.38,0.373,VERMILION,0.077)
		_relief(s*0.793,0.692,0.528,0.247,0.087,0.151,GILDING,0.036)
		_relief(s*0.793,0.733,0.528,0.127,0.063,0.109,WINE,0.018)
		_box(s*0.882,0.518,0.748,0.162,0.233,0.346,LACQUER,0.03,Vector3(0,s*0.145,0))
		_joint(95 if s>0 else 96)
		_relief(s*0.671,0.512,0.745,0.129,0.209,0.347,MOONSTONE,0.016,Vector3(0,-s*0.118,0))
		for i in 3:
			_relief(s*0.737,0.512,0.703+0.067*i,0.068,0.137,0.053,BURNISHED,0.021,Vector3(0,s*0.42,0))


func _rattle() -> void:
	_joint(100)
	_box(0,0.301,0,0.203,0.481,0.199,BURNISHED)
	wheel(Vector3(0,0.087,0),0.343,0.173,GUN,TOP)
	wheel(Vector3(0,0.181,0),0.296,0.093,VERMILION,TOP)
	_joint(101)
	wheel(Vector3(0,0.886,0),0.552,0.517,LACQUER,Vector3.ZERO,12)
	wheel(Vector3(0,0.886,0),0.495,0.587,GILDING,Vector3.ZERO,12)
	_joint(104)
	wheel(Vector3(0,0.886,0),0.427,0.641,Color("ffefcc",0.64),Vector3.ZERO,12)
	for i in 6:
		var a := i*TAU/6
		tile(Vector3(0.205*sin(a),0.886+0.205*cos(a),-0.321),Vector3(0.114,0.253,0.041),
			VERMILION,Vector3(0,PI,a+0.33))
	_stud(Vector3(0,0.886,-0.334),0.128,0.066,BURNISHED,Vector3(0,PI,0))
	_stud(Vector3(0,0.886,-0.375),0.087,0.042,GILDING,Vector3(0,PI,0))
	_relief(0,0.858,0.329,0.221,0.234,0.064,VERMILION,0.016,Vector3(0,0,PI/4))
	_stud(Vector3(0,0.858,0.374),0.069,0.049,GILDING)
	_joint(101)
	for j in 8:
		var a := j*TAU/8
		_relief(0.518*sin(a),0.886+0.518*cos(a),0,0.114,0.113,0.455,BURNISHED,0.02,Vector3(0,0,-a))
		_stud(Vector3(0.467*sin(a),0.886+0.467*cos(a),0.293),0.043,0.048,BURNISHED,Vector3.ZERO,6)
	for s in [-1,1]:
		_joint(105 if s>0 else 106)
		_relief(s*0.155,1.472,0,0.329,0.178,0.193,SILK,0.045,Vector3(0,0,s*0.29))
		_relief(s*0.346,1.388,0.047,0.243,0.164,0.157,GILDING,0.031,Vector3(0,0,-s*0.48))
		_joint(104)
		_relief(s*0.157,0.697,0.332,0.239,0.056,0.038,BURNISHED,0.016,Vector3(0,0,s*0.36))
		_relief(s*0.173,1.036,0.319,0.227,0.122,0.069,WINE,0.015,Vector3(0,0,s*0.42))
		_joint(104,2.03)
		_relief(s*0.181,1.042,0.357,0.166,0.063,0.045,HOT,0.01,Vector3(0,0,s*0.42))
		_joint(102 if s == 1 else 103)
		_relief(s*0.604,0.877,0.044,0.507,0.067,0.064,GILDING)
		_box(s*0.861,0.877,0.044,0.193,0.226,0.212,WINE,0.043)
		_relief(s*0.903,0.877,0.044,0.078,0.246,0.23,SCARLET,0.024)


func _fox() -> void:
	_joint(110)
	_box(0,1.082,-0.22,1.6,1.08,1.86,INDIGO,0.19)
	_box(0,1.55,-0.146,1.43,0.56,1.27,LACQUER,0.14)
	_box(0,1.21,0.42,1.72,0.63,0.49,IVORY,0.11)
	_box(0,1.467,0.35,1.94,0.223,0.539,LACQUER,0.047)
	_box(0,1.19,0.781,0.271,0.37,0.152,SUN,0.041,Vector3(0,0,PI/4))
	_joint(111)
	_box(0,1.94,0.618,1.831,1.202,0.962,IVORY,0.24)
	_box(0,2.026,1.021,1.755,0.821,0.296,WHITE,0.153)
	_box(0,1.701,1.178,0.622,0.364,0.431,IVORY,0.102)
	_box(0,1.793,1.403,0.296,0.168,0.174,INK_BLUE,0.051)
	_box(0,2.37,1.176,0.348,0.339,0.101,LACQUER,0.031,Vector3(0,0,PI/4))
	_joint(111,1.7)
	_box(0,2.37,1.239,0.162,0.173,0.082,APRICOT,0.016,Vector3(0,0,PI/4))
	for s in [-1,1]:
		var tilt := Vector3(0,0,s*0.327)
		_joint(111)
		_box(s*0.456,2.045,1.156,0.644,0.206,0.156,WINE,0.058,tilt)
		_box(s*0.481,2.222,1.148,0.425,0.074,0.113,LACQUER,0.024,tilt)
		_box(s*0.687,1.825,1.123,0.294,0.101,0.131,LACQUER,0.033,tilt)
		_strut(Vector3(s*0.235,1.908,1.187),Vector3(s*0.803,2.112,1.182),0.057,BURNISHED)
		for i in 2:
			tile(Vector3(s*(0.471+0.164*i),1.729,1.141),Vector3(0.082,0.185,0.107),
				VERMILION,Vector3(0,0,s*0.517))
		for i in 3:
			_box(s*(0.914-i*0.137),1.947-i*0.189,0.769,0.574,0.267,0.426,WHITE,0.061,tilt)
		_joint(111,2.9)
		_box(s*0.457,2.042,1.25,0.356,0.093,0.067,LILAC,0.029,tilt)
		_joint(111)
		tile(Vector3(s*0.463,2.043,1.284),Vector3(0.071,0.138,0.036),MULBERRY_INK,tilt)
		_joint(112 if s > 0 else 113)
		var ear := Vector3(-0.193,0,-s*0.437)
		_box(s*0.827,2.619,0.583,0.658,1.034,0.392,IVORY,0.171,ear)
		_box(s*0.925,2.774,0.743,0.349,0.694,0.194,WINE,0.118,ear)
		_box(s*1.027,3.063,0.471,0.31,0.476,0.306,LACQUER,0.094,ear)
		_box(s*1.121,3.207,0.426,0.219,0.389,0.214,IVORY,0.069,ear)
		_joint(111)
		wheel(Vector3(s*0.984,1.671,0.875),0.121,0.112,SUN)
		_box(s*0.984,1.484,0.862,0.124,0.255,0.133,LACQUER)
		_box(s*0.984,1.29,0.862,0.212,0.212,0.132,SUN,0.027,Vector3(0,0,PI/4))
		_joint(111,1.05)
		_box(s*0.984,1.29,0.941,0.104,0.104,0.077,LILAC,0.012,Vector3(0,0,PI/4))
		for j in [-1,1]:
			_joint(114 if s == j else 115)
			_box(s*0.617,0.559,j*0.599,0.427,0.854,0.43,INDIGO,0.093)
			_box(s*0.622,0.382,j*0.599,0.482,0.181,0.49,SUN,0.052)
			_box(s*0.633,0.177,j*0.599+0.11,0.452,0.348,0.621,IVORY,0.061)
			_box(s*0.633,0.102,j*0.599+0.219,0.475,0.191,0.481,LACQUER,0.068)
	for i in 5:
		var tail := 117+signi(i-2)
		_joint(tail)
		var a := (i-2)*0.46
		var tilt := Vector3(-0.661,0.0,-a)
		var pose := Basis.from_euler(tilt)
		var base := Vector3(0.371*a,1.133+0.064*absf(a),-0.917+0.125*absf(a))
		var p := base+pose.y*1.524
		block(base+pose.y*0.347,Vector3(0.336,0.971,0.388),WINE,0.071,tilt)
		var fan := PackedVector2Array([
			Vector2(-0.117,-1.273),Vector2(0.121,-1.273),Vector2(0.537,-0.232),
			Vector2(0.492,0.434),Vector2(0.382,0.816),Vector2(-0.166,1.386),
			Vector2(-0.507,0.343),Vector2(-0.539,-0.187)
		])
		profile(p,fan,0.648,IVORY,tilt,0.075)
		profile(p+pose.z*0.297,fan,0.183,WHITE,tilt,0.063)
		var at := p+pose.y*0.337+pose.z*0.407
		_joint(tail,0.13)
		block(at+pose.x*0.088,Vector3(0.332,0.094,0.061),LACQUER,0.015,tilt)
		block(at+pose.x*0.206+pose.y*0.132,Vector3(0.093,0.322,0.068),LACQUER,0.012,tilt)
		block(at+pose.y*0.242,Vector3(0.486,0.112,0.075),LACQUER,0.014,tilt)
		block(at-pose.x*0.197,Vector3(0.092,0.571,0.071),LACQUER,0.013,tilt)
		block(at-pose.x*0.28-pose.y*0.247,Vector3(0.251,0.091,0.08),LACQUER,0.016,tilt)
		profile(p+pose.z*0.378,PackedVector2Array([
			Vector2(-0.304,0.936),Vector2(0.181,1.013),Vector2(-0.166,1.386)
		]),0.105,LACQUER,tilt,0.017)


func _bell() -> void:
	_joint(120)
	wheel(Vector3(0,1.644,0),1.086,1.537,PATINA,TOP,12)
	wheel(Vector3(0,0.977,0),1.243,0.399,MINT,TOP,12)
	wheel(Vector3(0,0.775,0),1.368,0.246,BRASS,TOP,12)
	wheel(Vector3(0,0.694,0),1.39,0.136,SUN,TOP,12)
	wheel(Vector3(0,2.291,0),1.173,0.229,BRASS,TOP,12)
	wheel(Vector3(0,2.449,0),0.895,0.217,MINT,TOP,12)
	wheel(Vector3(0,2.617,0),0.62,0.153,SUN,TOP,12)
	wheel(Vector3(0,1.364,0),1.125,0.109,BRASS,TOP,12)
	_box(0,2.877,0,0.257,0.572,0.261,PATINA,0.044)
	_box(0,3.146,0,0.373,0.379,0.358,SUN,0.079,Vector3(0,0,PI/4))
	for i in 12:
		var a := i*TAU/12
		var spin := Vector3(0,a,0)
		_joint(120)
		_box(sin(a)*1.156,0.977,cos(a)*1.156,0.16,0.361,0.18,PATINA,0.021,spin)
		tile(Vector3(sin(a)*1.251,0.978,cos(a)*1.251),Vector3(0.123,0.166,0.061),GILDING,Vector3(0,a,PI/4))
		if i >= 2 and i <= 10:
			_box(sin(a)*1.02,1.811,cos(a)*1.02,0.286,0.47,0.15,BRASS,0.05,spin)
			_joint(120,2.1)
			_box(sin(a)*1.113,1.818,cos(a)*1.113,0.12,0.317,0.069,APRICOT,0.021,spin)
		_joint(121)
		_box(sin(a)*0.918,2.713,cos(a)*0.918,0.559,0.21,0.944,WINE,0.068,Vector3(0.257,a,0))
		_box(sin(a)*1.331,2.637,cos(a)*1.331,0.549,0.157,0.224,LACQUER,0.036,spin)
		_box(sin(a)*1.391,2.602,cos(a)*1.391,0.421,0.084,0.216,SUN,0.019,spin)
		var rib := Vector3(0.257,a,0)
		tile(Vector3(sin(a)*0.928,2.819,cos(a)*0.928),Vector3(0.135,0.068,0.628),BURNISHED,rib)
	_joint(120)
	_box(0,1.809,1.017,1.583,0.721,0.304,INK_BLUE,0.166)
	_box(0,1.621,1.213,0.34,0.353,0.226,BRASS,0.047,Vector3(0,0,PI/4))
	for s in [-1,1]:
		var tilt := Vector3(0,0,s*0.31)
		_joint(120)
		_box(s*0.471,2.103,1.155,0.89,0.221,0.199,SUN,0.042,tilt)
		_joint(120,2.44)
		_box(s*0.416,1.853,1.192,0.471,0.163,0.143,HOT,0.041,tilt)
		_joint(122 if s > 0 else 123)
		_box(s*1.223,1.412,0.151,0.286,0.74,0.452,LACQUER,0.077,tilt)
		_box(s*1.289,1.124,0.183,0.298,0.172,0.469,SUN,0.034,tilt)
		_box(s*1.535,1.44,0.275,0.235,1.255,0.247,WINE,0.061,tilt)
		wheel(Vector3(s*1.427,1.871,0.311),0.448,0.833,PATINA,SIDE)
		wheel(Vector3(s*1.429,1.871,0.311),0.461,0.333,SUN,SIDE)
		_box(s*1.712,0.936,0.275,0.391,0.439,0.384,LACQUER,0.062,tilt)
		_box(s*1.501,1.889,0.763,0.28,0.28,0.127,BRASS,0.038,Vector3(0,0,PI/4))
		_joint(122 if s>0 else 123,1.09)
		_box(s*1.501,1.889,0.851,0.137,0.137,0.103,APRICOT,0.025,Vector3(0,0,PI/4))
	_joint(124)
	wheel(Vector3(0,0.533,0),0.214,0.462,BRASS,TOP)
	wheel(Vector3(0,0.253,0),0.411,0.313,SUN,TOP)
	_joint(124,2.42)
	wheel(Vector3(0,0.12,0),0.274,0.15,APRICOT,TOP)


func _crow() -> void:
	# A black sun held by two articulated golden wings. Three clawed feet read
	# from underneath the bronze chest at the high gameplay camera angle.
	_joint(130)
	_box(0,1.851,-0.077,2.185,1.826,1.846,INK_BLUE,0.43)
	_box(0,2.473,-0.244,2.651,0.737,1.351,INDIGO,0.224)
	for i in 4:
		var y := 1.015+i*0.273
		_box(0,y,0.192+i*0.087,1.176+i*0.356,0.436,1.027,BRASS,0.191)
		_box(0,y+0.067,0.219+i*0.091,1.214+i*0.359,0.365,1.026,INDIGO,0.164)
	wheel(Vector3(0,1.744,1.027),0.531,0.227,BRASS,Vector3.ZERO,12)
	wheel(Vector3(0,1.744,1.17),0.401,0.139,WINE,Vector3.ZERO,12)
	_joint(130,3.19)
	wheel(Vector3(0,1.744,1.244),0.314,0.081,APRICOT,Vector3.ZERO,12)
	_box(0,1.744,1.319,0.228,0.222,0.087,SUN,0.032,Vector3(0,0,PI/4))
	_joint(130)
	wheel(Vector3(0,1.744,1.306),0.211,0.069,INK_BLUE,Vector3.ZERO,12)
	for i in 3:
		_joint(134+i)
		var x := (i-1)*0.921
		var z := 1.184 if i == 1 else 0.39
		_box(x,0.869,z,0.314,0.677,0.317,BRASS,0.067)
		_box(x,0.612,z,0.407,0.221,0.417,SUN,0.071)
		for j in [-1,0,1]:
			var shift := 0.38 if j == 0 else 0.256
			_box(x+j*0.193,0.493,z+shift,0.164,0.223,0.61,APRICOT,0.046,Vector3(0,j*0.241,0))
			_box(x+j*0.241,0.387,z+shift+0.246,0.135,0.304,0.158,BLACK,0.023,Vector3(0.349,j*0.241,0))
	for i in 5:
		_joint(137)
		var a := (i-2)*0.35
		_box(sin(a)*1.474,1.254,-cos(a)*1.476,0.53,0.317,2.117,INDIGO,0.068,Vector3(0.056,-a,0))
		_box(sin(a)*2.456,1.19,-cos(a)*2.458,0.496,0.32,0.311,LACQUER,0.063,Vector3(0.056,-a,0))
		_box(sin(a)*2.673,1.233,-cos(a)*2.669,0.387,0.267,0.199,SUN,0.056,Vector3(0.056,-a,0))
	_crow_mask()
	for s in [-1,1]:
		_crow_wing(s)
	_crow_halo()


func _crow_mask() -> void:
	_joint(131)
	_box(0,2.808,0.698,2.041,1.592,1.446,INK_BLUE,0.343)
	_box(0,3.317,0.721,1.643,0.774,1.136,INDIGO,0.183)
	_box(0,2.764,1.391,1.96,0.612,0.316,WINE,0.179)
	for s in [-1,1]:
		var tilt := Vector3(-0.18,0,s*0.386)
		_joint(131)
		_box(s*0.617,3.032,1.522,1.028,0.299,0.292,BRASS,0.085,tilt)
		_box(s*0.617,3.119,1.616,1.132,0.193,0.264,SUN,0.042,tilt)
		for j in 3:
			var x: float = s*(0.848+j*0.183)
			var y := 2.376+0.22*j
			_box(x,y,0.934-j*0.215,0.507,0.53,0.974,BRASS,0.12,Vector3(-0.409,-s*0.467,0))
			_box(x,y+0.062,0.971-j*0.216,0.531,0.451,0.963,INDIGO,0.102,Vector3(-0.409,-s*0.467,0))
		var crest := Vector3(-0.771,0,-s*0.439)
		_box(s*0.502,3.548,0.619,0.321,1.291,0.439,WINE,0.069,crest)
		_box(s*0.605,3.819,0.498,0.289,0.916,0.287,LACQUER,0.044,crest)
		_box(s*0.751,4.072,0.254,0.164,0.494,0.219,SCARLET,0.037,crest)
		_joint(131)
		_box(s*0.553,2.793,1.572,0.803,0.296,0.179,BLACK,0.059,tilt)
		_joint(131,1.46)
		_box(s*0.553,2.793,1.667,0.613,0.161,0.109,JADE,0.043,tilt)
		_joint(131,1.72)
		_box(s*0.443,2.761,1.722,0.129,0.137,0.067,IVORY,0.026)
	_joint(131)
	_box(0,2.671,1.699,0.747,0.396,0.883,APRICOT,0.092,Vector3(0.172,0,0))
	_box(0,2.487,2.052,0.449,0.394,0.356,SUN,0.096,Vector3(0.371,0,0))
	_box(0,2.334,2.171,0.284,0.256,0.217,BRASS,0.048)
	_box(0,3.842,0.672,0.436,1.226,0.574,LACQUER,0.082,Vector3(-0.486,0,0))
	_box(0,4.241,0.482,0.283,0.918,0.411,SCARLET,0.056,Vector3(-0.486,0,0))
	_box(0,3.731,1.061,0.183,0.601,0.222,SUN,0.052,Vector3(-0.486,0,0))
	_box(0,4.152,0.817,0.145,0.839,0.157,SUN,0.034,Vector3(-0.486,0,0))
	_box(0,3.427,1.303,0.587,0.614,0.323,BRASS,0.102,Vector3(-0.244,0,PI/4))
	_joint(131,2.32)
	_box(0,3.432,1.496,0.317,0.326,0.153,HOT,0.048,Vector3(-0.244,0,PI/4))
	_joint(138)
	_box(0,2.362,1.681,0.525,0.214,0.637,BRASS,0.071)


func _crow_wing(s: int) -> void:
	var joint := 132 if s > 0 else 133
	_joint(joint)
	wheel(Vector3(s*1.361,2.375,0.137),0.533,0.828,BRASS)
	wheel(Vector3(s*1.361,2.375,0.478),0.419,0.376,SUN)
	wheel(Vector3(s*1.361,2.375,0.642),0.301,0.172,INK_BLUE)
	_joint(joint,2.07)
	_box(s*1.361,2.375,0.746,0.254,0.273,0.082,EMBER,0.017,Vector3(0,0,PI/4))
	_joint(joint)
	_box(s*2.295,2.566,0.103,1.878,0.447,0.722,INDIGO,0.123,Vector3(0,-s*0.14,s*0.207))
	_box(s*2.336,2.759,0.054,1.924,0.169,0.811,SUN,0.047,Vector3(0,-s*0.14,s*0.207))
	_box(s*2.02,2.689,0.367,0.322,0.453,0.256,LACQUER,0.053,Vector3(0,0,-s*0.49))
	_box(s*2.315,2.995,0.299,0.51,0.218,0.289,LACQUER,0.052,Vector3(0,0,s*0.482))
	# The wing lantern hangs from a bronze key plate and swings independently.
	_joint(142 if s>0 else 143)
	_box(s*2.622,2.039,0.619,0.113,1.453,0.122,WINE)
	wheel(Vector3(s*2.622,1.37,0.619),0.219,0.454,LACQUER,TOP)
	for j in [-1,1]:
		wheel(Vector3(s*2.622,1.37+j*0.23,0.619),0.182,0.081,SUN,TOP)
		_box(s*2.622+j*0.059,0.919,0.619,0.087,0.454,0.107,SCARLET,0.012,Vector3(0,0,j*0.098))
	_joint(142 if s>0 else 143,1.12)
	wheel(Vector3(s*2.622,1.37,0.619),0.235,0.286,APRICOT,TOP)
	for i in 6:
		joint = (150 if s>0 else 156)+i
		var a: float = -s*(1.042+i*0.264)
		var tilt := Vector3(0.09,-s*(0.29-i*0.023),a)
		var span := 2.44-i*0.079+(0.23 if i%2==0 else 0.0)
		var base := Vector3(s*(2.542-0.171*i),2.709-i*0.114,0.136-i*0.054)
		var axis := Basis.from_euler(tilt).y
		_joint(joint)
		block(base+axis*(span*0.4),Vector3(0.523,span*0.86,0.424),INK_BLUE,0.113,tilt)
		block(base+axis*(span*0.21),Vector3(0.56,span*0.16,0.489),LACQUER,0.058,tilt)
		block(base+axis*(span*0.57),Vector3(0.453,span*0.45,0.466),INDIGO,0.068,tilt)
		var plane := Basis.from_euler(tilt)
		for j in 3:
			var stripe := base+plane*Vector3(s*0.112,span*(0.417+0.115*j),0.245)
			tile(stripe,Vector3(0.183,0.072,0.057),GILDING if j==2 else BURNISHED,
				(plane*Basis(Vector3.BACK,s*0.631)).get_euler())
		# The two bevel shoulders must stay convex for both mirrored wings.
		var tip := PackedVector2Array([Vector2(-0.227,-0.206),Vector2(0.227,-0.206),
			Vector2(0.197,0.115),Vector2(s*0.037,0.487),Vector2(-0.197,0.115)])
		_joint(joint,0.31)
		profile(base+axis*(span*0.828),tip,0.461,SUN,tilt,0.034)
		_joint(joint,0.92)
		block(base+axis*(span*0.618)+Vector3.BACK*0.249,Vector3(0.095,span*0.383,0.062),APRICOT,0.016,tilt)


func _crow_halo() -> void:
	# Split solar disc with counterweight studs. All twenty-four wedges share
	# one pivot in the motion shader and one draw with the body.
	var center := Vector3(0,2.981,-0.975)
	for i in 24:
		var a := TAU*(i+0.5)/24.0
		var tilt := Vector3(0,0,a)
		var ray := Basis.from_euler(tilt).y
		var joint := 140 if ray.x>0.0 else 139
		_joint(joint,0.17)
		block(center+ray*1.997,Vector3(0.521,0.301,0.225),BRASS,0.037,tilt)
		_joint(joint,1.27)
		block(center+ray*1.876,Vector3(0.495,0.097,0.264),APRICOT,0.017,tilt)
		_joint(joint,0.66)
		block(center+ray*2.097,Vector3(0.547,0.07,0.253),SUN,0.017,tilt)
		if i%3 == 1:
			# Stepped square meanders on the outer bronze wheel.
			var mid := center+ray*2.334
			var tangent := Basis.from_euler(tilt).x
			_joint(joint,0.33)
			for s in [-1,1]:
				block(mid+tangent*0.207*s,Vector3(0.083,0.411,0.181),SUN,0.014,tilt)
			block(mid+ray*0.18,Vector3(0.486,0.102,0.169),SUN,0.014,tilt)
			_joint(joint,1.96)
			block(mid,Vector3(0.167,0.172,0.215),EMBER,0.017,Vector3(0,0,a+PI/4))
	_joint(141)
	wheel(center,1.882,0.144,Color("170724"),Vector3.ZERO,24)
