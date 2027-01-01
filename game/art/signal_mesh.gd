extends "regent_mesh.gd"
## Lighthouse 720–779 and stationmaster 780–839. Their tools turn into
## the geometry of each new attack: flipper, anchor, signal and clock hand.
const ABYSS := Color("0a1532")
const MARINE := Color("163365")
const AQUA := Color("49dffb")
const SAIL := Color("e0eeff")
const LIGHT := Color("fffab1")
const WAX := Color("fb283a")
const PAVILION := Color("780c28")
const OVERCOAT := Color("172449")
const WOOL := Color("30325a")
const RAIL_RED := Color("c10b2a")

func build(kind: int) -> ArrayMesh:
	if kind<K.ORCA: return super.build(kind)
	match kind:
		K.ORCA: _whale()
		K.CONDUCTOR: _stationmaster()
	surface.index()
	return surface.commit()

# A six-facet crystal with a deep blue root and a white edge. Fractional
# vertex alpha marks the frozen glaze, without putting it on a second pass.
func _ice_crystal(p: Vector3,axis: Basis,r: float,h: float) -> void:
	var top := p+axis.y*h+axis.x*r*0.28
	var bottom := p-axis.y*h*0.137
	var belt := PackedVector3Array()
	for i in 6:
		var step := i*TAU/6.0
		belt.append(p+axis*Vector3(cos(step)*r,h*(0.351+0.087*(i%2)),sin(step)*r*0.777))
	for i in 6:
		var b := belt[(i+1)%6]
		var a := belt[i]
		surface.set_color(Color([AQUA,ICE,GLAZE,BOREAL,AQUA,ICE][i],0.47))
		_tri(top,b,a)
		surface.set_color(Color([POLAR,BOREAL,ICE,INLET,BOREAL,POLAR][i],0.47))
		_tri(bottom,a,b)
		if i%2==0:
			_bar(a,top,0.043,GLAZE)
			_bar(a,b,0.032,GLAZE)

func _whale() -> void:
	_joint(720)
	_box(0,2.116,-0.213,3.818,2.128,3.13,ABYSS,0.794)
	_box(0,2.312,0.179,3.891,2.177,2.416,MARINE,0.789)
	_box(0,2.19,0.721,3.822,2.109,2.534,ABYSS,0.802)
	_box(0,2.211,1.276,3.62,2.018,2.261,ABYSS,0.752)
	_box(0,2.272,1.934,3.41,1.737,1.656,ABYSS,0.648)
	_box(0,2.284,2.451,3.046,1.516,1.234,MARINE,0.571)
	_box(0,2.251,2.846,2.811,1.358,0.829,ABYSS,0.517)
	_box(0,1.985,3.136,2.241,0.859,0.466,ABYSS,0.268)
	_box(0,1.267,0.026,3.426,1.146,3.36,SAIL,0.454)
	_box(0,0.891,0.032,2.478,0.571,2.817,FROST,0.243)
	_box(0,0.596,0,1.842,0.21,1.793,BRASS,0.086)
	# Curved upper lip and lower dental arc are separate.
	_box(0,1.644,3.124,2.461,0.193,0.581,BEAK,0.077)
	_box(0,1.517,3.122,2.439,0.106,0.492,COPPER,0.046)
	_box(0,1.492,1.78,2.764,1.471,0.687,DEEP,0.368)
	_joint(720,1.487)
	_box(0,1.447,2.169,2.036,0.984,0.319,ICE,0.403)
	_joint(720,2.036)
	wheel(Vector3(0,1.397,2.318),0.455,0.216,GLAZE)
	_joint(721)
	_box(0,1.067,2.367,2.846,0.843,1.547,SAIL,0.362)
	_box(0,1.138,2.792,2.314,0.752,1.14,SNOW,0.237)
	_box(0,1.466,2.688,2.373,0.139,1.055,DEEP,0.052)
	for i in 5:
		_box((i-2)*0.38,1.141,3.362,0.374,0.648-0.027*absf(i-2),0.174,
			FROST if i%2 else SNOW,0.061)
	for s in [-1,1]:
		_joint(721)
		_box(1.316*s,1.35,2.489,0.466,0.961,1.477,SAIL,0.195,Vector3(0,0.514*s,0.143*s))
		for i in 4:
			_box((0.718+0.147*i)*s,1.543,2.951-0.241*i,0.193,0.212,0.179,FROST,0.076)
		_joint(720)
		_box(1.271*s,1.681,2.972,0.861,0.216,0.422,GOLD,0.081,Vector3(0,0.751*s,0.126*s))
		_box(1.561*s,1.736,2.509,0.386,0.238,0.873,GILT,0.076,Vector3(0,0.289*s,0.148*s))
		var brow := Vector3(0,0.563*s,0.279*s)
		_box(s*1.107,2.141,3.114,1.182,0.606,0.456,BLACK,0.129,brow)
		_box(s*1.136,2.404,3.179,1.209,0.154,0.394,MARINE,0.077,brow)
		var ridge := Vector3(s*1.136,2.413,3.179)
		for i in 3:
			tile(ridge+Basis.from_euler(brow)*Vector3(s*(0.132*i-0.181),0.023,0.214),
				Vector3(0.089,0.112,0.064),GILT,brow)
		_joint(720,2.349)
		_box(s*1.205,2.112,3.328,0.939,0.267,0.158,WAX,0.064,brow)
		_joint(720,3.611)
		_box(s*1.247,2.139,3.408,0.667,0.092,0.066,IVORY,0.026,brow)
		_joint(720)
		# White saddle, curved around the side so it reads at the play angle.
		_box(s*1.734,2.542,1.96,0.352,0.713,1.119,SAIL,0.159,Vector3(-0.313,0.214*s,0.172*s))
		_box(s*1.566,2.862,2.043,0.538,0.583,0.971,SNOW,0.238,Vector3(-0.409,0.125*s,0.419*s))
		_box(s*1.929,2.389,1.356,0.162,0.219,0.692,FROST,0.078,Vector3(0.632,0,0))
		_box(s*1.78,1.732,0.243,0.351,0.813,1.853,MARINE,0.124,Vector3(-0.176,0,0))
		_box(s*1.864,2.276,0.031,0.181,0.953,0.333,TARNISH,0.061)
		for i in 3:
			wheel(Vector3(1.921*s,2.456,0.509-i*0.556),0.104,0.149,BEAK,SIDE,6)
		_buoy(s)
		_anchor_arm(s)
	_whale_tail()
	_lamp_tower()
	for i in 7:
		_crown_ray(i)

func _buoy(s: int) -> void:
	var j := 722 if s>0 else 723
	_joint(j)
	var p := Vector3(s*2.574,2.551,-0.476)
	wheel(p-Vector3.RIGHT*s*0.542,0.467,0.861,MARINE,SIDE)
	wheel(p-Vector3.RIGHT*s*0.352,0.523,0.138,BEAK,SIDE)
	wheel(p,0.609,0.638,PAVILION,TOP)
	wheel(p,0.573,0.814,RAIL_RED,TOP)
	wheel(p,0.451,1.03,WAX,TOP)
	wheel(p,0.254,1.156,BRASS,TOP)
	_hoop(p,0.617,0.101,GOLD,Basis.from_euler(TOP),12)
	_hoop(p,0.596,0.071,BEAK,Basis.IDENTITY,12)
	_joint(j,0.887)
	wheel(p+Vector3.BACK*0.207,0.431,0.863,WAX)
	_joint(j,1.976)
	wheel(p+Vector3.BACK*0.654,0.231,0.062,EMBER)

func _whale_tail() -> void:
	_joint(724)
	_box(0,2.13,-2.009,2.797,1.827,1.341,MARINE,0.661)
	_box(0,2.093,-2.561,2.291,1.538,1.467,ABYSS,0.579)
	_box(0,1.527,-2.264,1.924,0.624,1.674,SAIL,0.226)
	_joint(725)
	_box(0,2.21,-3.12,1.672,1.032,1.357,MARINE,0.359,Vector3(0.195,0,0))
	_box(0,2.353,-3.726,0.984,0.897,1.041,ABYSS,0.328,Vector3(0.301,0,0))
	for s in [-1,1]:
		_joint(726 if s>0 else 727)
		var a := Basis.from_euler(Vector3(0.234,0.66*s,0.25*s))
		var p := Vector3(s*0.947,2.782,-4.536)
		block(p,Vector3(2.469,0.451,1.184),BEAK,0.16,a.get_euler())
		block(p+a.y*0.1,Vector3(2.362,0.439,1.072),ABYSS,0.171,a.get_euler())
		block(p+a.y*0.264,Vector3(1.772,0.173,0.693),MARINE,0.054,a.get_euler())
		block(p+a.y*0.361+a.x*0.466*s,Vector3(0.697,0.089,0.484),SAIL,0.081,a.get_euler())
		var tip: Vector3 = p+a.x*1.095*s-a.z*0.154
		block(tip,Vector3(0.626,0.387,0.937),GOLD,0.173,a.get_euler())
		block(tip+a.y*0.114,Vector3(0.614,0.356,0.901),SAIL,0.17,a.get_euler())
		block(p+a.y*0.341-a.z*0.274,Vector3(1.473,0.08,0.149),BOREAL,0.034,a.get_euler())
	for i in 2:
		_joint(728+i,0.316)
		_ice_crystal(Vector3(0,3.082-0.244*i,-1.392-i),Basis(Vector3.RIGHT,-0.56),0.636-i*0.132,2.326-0.763*i)

func _anchor_arm(s: int) -> void:
	var j := 730 if s>0 else 736
	# Flipper plates roll backwards when the anchor is lowered.
	_joint(j)
	var shoulder := Vector3(s*1.764,1.857,1.066)
	wheel(shoulder,0.506,0.684,GOLD,SIDE)
	wheel(shoulder+Vector3(s*0.371,0,0),0.381,0.123,MARINE,SIDE)
	var a := Basis.from_euler(Vector3(0.137,-0.491*s,-0.512*s))
	var blade := Vector3(s*2.653,1.361,1.591)
	block(blade,Vector3(2.152,0.568,1.276),TARNISH,0.241,a.get_euler())
	block(blade+a.y*0.031,Vector3(2.183,0.532,1.306),GILT,0.192,a.get_euler())
	block(blade+a.y*0.119,Vector3(2.125,0.487,1.219),ABYSS,0.223,a.get_euler())
	block(blade+a.y*0.302+a.x*0.946*s,Vector3(0.652,0.279,1.157),SAIL,0.109,a.get_euler())
	block(blade+a.y*0.389+a.x*0.953*s,Vector3(0.597,0.143,1.176),BRASS,0.054,a.get_euler())
	_joint(j+1)
	var start := Vector3(s*1.694,2.259,0.629)
	var wrist := Vector3(s*3.039,2.193,1.071)
	var end := Vector3(s*3.992,1.654,1.936)
	_bar(start,wrist,0.383,MARINE)
	_bar(start+Vector3.UP*0.114,wrist+Vector3.UP*0.114,0.252,SAIL)
	wheel(wrist,0.344,0.525,BRASS)
	wheel(wrist+Vector3.BACK*0.254,0.193,0.166,TIPS)
	_joint(j+2)
	_bar(wrist,end,0.279,BOREAL)
	_bar(wrist+Vector3.UP*0.134,end+Vector3.UP*0.134,0.183,ICE)
	_joint(j+3)
	wheel(end,0.284,0.472,GOLD)
	_bar(end,end-Vector3.UP*1.07,0.137,BEAK)
	_bar(end-Vector3(0.441,0.274,0),end+Vector3(0.441,-0.274,0),0.146,BRASS)
	_joint(j+3,0.371)
	for dir in [-1,1]:
		var tip := end+Vector3(0.642*dir,-0.781,0)
		_bar(end-Vector3.UP*1.07,tip,0.241,ICE)
		_ice_crystal(tip,Basis(Vector3.BACK,dir*0.132),0.174,0.393)
	for i in 7:
		_joint((760 if s>0 else 767)+i)
		var q := float(i)/6
		var p := start.lerp(end,q)-Vector3.UP*(0.434*sin(q*PI))
		_hoop(p,0.191,0.076,BRASS if i%2 else GILT,Basis.IDENTITY,6)

func _lamp_tower() -> void:
	_joint(744)
	var p := Vector3(0,3.334,-0.146)
	wheel(p,1.154,0.213,COPPER,TOP,12)
	wheel(p+Vector3.UP*0.113,1.198,0.119,GILT,TOP,12)
	for i in 5:
		wheel(p+Vector3.UP*(0.237+i*0.288),0.727-i*0.051,0.312,
			SAIL if i%2==0 else WAX,TOP,10)
	for i in 10:
		var side := Basis(Vector3.UP,i*TAU/10.0)
		block(p+side.z*1.014+Vector3.UP*0.32,Vector3(0.099,0.357,0.089),BRASS,0.021,side.get_euler())
	_hoop(p+Vector3.UP*0.497,1.011,0.047,BEAK,Basis.from_euler(TOP),10)
	wheel(p+Vector3.UP*1.576,0.813,0.136,BRASS,TOP,10)
	wheel(p+Vector3.UP*1.672,0.827,0.073,GILT,TOP,10)
	_joint(745)
	for i in 8:
		var side := Basis(Vector3.UP,i*TAU/8.0)
		block(p+side.z*0.562+Vector3.UP*1.969,
			Vector3(0.09,0.591,0.079),COPPER,0.02,side.get_euler())
	wheel(p+Vector3.UP*2.214,0.751,0.171,RAIL_RED,TOP,10)
	wheel(p+Vector3.UP*2.312,0.587,0.082,GOLD,TOP,10)
	wheel(p+Vector3.UP*2.406,0.391,0.117,BRASS,TOP,10)
	_joint(745,2.216)
	wheel(p+Vector3.UP*1.949,0.506,0.473,LIGHT,TOP,12)
	_joint(745,1.453)
	wheel(p+Vector3(0,1.96,0.556),0.183,0.206,WAX)
	for s in [-1,1]:
		_joint(746 if s>0 else 747)
		_bar(p+Vector3.UP*1.192,p+Vector3(s*1.476,1.192,0),0.079,GOLD)
		_box(1.141*s,4.063,-0.152,0.529,0.923,0.107,RAIL_RED)
		_box(1.141*s,3.627,-0.152,0.527,0.098,0.132,GILT)
		var at := Vector3(s*1.141,4.113,-0.078)
		for i in 3:
			block(at,Vector3(0.061,0.406,0.048),TIPS,0.01,Vector3(0,0,i*PI/3.0))

func _crown_ray(index: int) -> void:
	var angle := PI*(index-3)/7.0
	var axis := Basis.from_euler(Vector3(-0.394,0,-angle))
	var center := Vector3(0,2.937,-1.336)
	var p := center+axis.y*1.7464
	_joint(750+index)
	_bar(center+axis.y*0.4264,p,0.1376,BEAK)
	wheel(p,0.1792,0.2048,BRASS)
	# The crystal grows out of a flared brass calyx.
	for s in [-1,1]:
		var leaf := axis*Basis(Vector3.BACK,-s*0.457)
		tile(p+axis*Vector3(s*0.14,0.124,0.077),Vector3(0.123,0.488,0.116),BEAK,leaf.get_euler())
	_stud(p+Vector3.BACK*0.133,0.104,0.082,DEEP,Vector3.ZERO,6)
	_joint(750+index,0.344)
	_ice_crystal(p,axis,0.2944,1.2792)


# The cuffs, flags, ear tips and coat tails are independent rigid parts.
func _stationmaster() -> void:
	_joint(780)
	_box(0,1.561,0,1.947,1.85,1.551,OVERCOAT,0.334)
	_box(0,2.029,0,2.346,0.66,1.479,WOOL,0.261)
	_box(0,1.147,0,2.23,0.368,1.621,TARNISH,0.095)
	_box(0,1.136,0,2.274,0.273,1.669,BRASS,0.079)
	wheel(Vector3(0,1.154,0.879),0.3,0.163,GOLD)
	wheel(Vector3(0,1.154,0.958),0.215,0.073,COAL)
	_inlay(Vector3(0,1.154,1.006),Basis.IDENTITY,1.22,BEAK)
	_box(0,2.331,0,2.123,0.453,1.326,FURNACE,0.109)
	_joint(781)
	_box(0,2.208,0.857,0.459,0.238,0.19,KING,0.091)
	_leaf(Vector3(0,1.816,0.907),Basis(Vector3.RIGHT,-0.237),0.586,0.817,0.103,ENAMEL)
	_leaf(Vector3(0,1.82,0.975),Basis(Vector3.RIGHT,-0.237),0.377,0.669,0.071,KING)
	_inlay(Vector3(0,1.793,1.034),Basis.IDENTITY,0.659,TIPS)
	for s in [-1,1]:
		_joint(782 if s>0 else 783)
		_box(s*0.808,0.606,-0.061,0.867,1.005,1.096,BLACK,0.179)
		_box(s*0.816,0.249,0.201,0.936,0.364,1.549,INK_BLUE,0.095)
		_box(s*0.816,0.119,0.199,0.991,0.236,1.596,BRASS,0.075)
		_box(s*0.816,0.203,0.205,0.993,0.083,1.603,GOLD,0.046)
		for i in 3:
			_box(s*(0.551+i*0.26),0.341,0.923,0.245,0.26+0.052*int(i==1),0.322,SNOW,0.063)
		_coat(s)
		_sleeve(s)
		_platform_door(s)
	_lapine()
	_dial()

func _coat(s: int) -> void:
	_joint(784 if s>0 else 785)
	var axis := Basis.from_euler(Vector3(-0.091,0.302*s,s*0.216))
	var p := Vector3(s*1.038,1.422,0.472)
	block(p,Vector3(0.968,1.816,1.124),OVERCOAT,0.106,axis.get_euler())
	block(p+axis.z*0.47,Vector3(0.992,1.838,0.256),RAIL_RED,0.129,axis.get_euler())
	block(p+axis.z*0.55+axis.y*0.217,Vector3(0.848,1.315,0.146),PAVILION,0.076,axis.get_euler())
	block(p+axis.z*0.452-axis.y*0.857,Vector3(1.054,0.147,0.418),BEAK,0.047,axis.get_euler())
	block(p-axis.x*0.451*s+axis.z*0.615,Vector3(0.069,1.643,0.084),GILT,0.032,axis.get_euler())
	for i in 3:
		wheel(p+axis.z*0.661-axis.x*s*0.254+axis.y*(0.364-i*0.317),0.082,0.067,GOLD,axis.get_euler())
	var hook := p+axis.z*0.634-axis.y*0.584
	for i in 3:
		wheel(hook+axis.x*(i-1)*0.177,0.179 if i==1 else 0.104,0.073,GILT,axis.get_euler())
	wheel(hook+axis.z*0.043,0.099,0.051,RAIL_RED,axis.get_euler())
	_joint(786 if s>0 else 787)
	var train := Basis.from_euler(Vector3(0.373,-s*0.651,s*0.258))
	var tail := Vector3(1.214*s,1.419,-0.676)
	block(tail,Vector3(1.223,1.955,0.222),PAVILION,0.151,train.get_euler())
	block(tail-train.z*0.086,Vector3(1.157,1.891,0.159),RAIL_RED,0.105,train.get_euler())
	block(tail-train.y*0.843,Vector3(1.238,0.142,0.379),GOLD,0.048,train.get_euler())
	_inlay(tail-train.z*0.191,train*Basis(Vector3.UP,PI),2.445,PAVILION)

func _sleeve(s: int) -> void:
	var j := 790 if s>0 else 796
	_joint(j)
	var shoulder := Vector3(s*1.144,2.089,0.236)
	var elbow := Vector3(s*2.197,1.852,0.469)
	var hand := Vector3(s*2.466,1.944,1.513)
	_bar(shoulder,elbow,0.873,OVERCOAT)
	wheel(shoulder,0.676,0.51,WOOL,SIDE)
	wheel(shoulder+Vector3.UP*0.449,0.611,0.176,BRASS,TOP)
	wheel(shoulder+Vector3.UP*0.543,0.567,0.094,GILT,TOP)
	for i in 6:
		var at := shoulder+Vector3(s*0.511*sin(i*0.529),0.288,0.531*cos(i*0.529))
		wheel(at,0.069,0.385,BEAK if i%2 else GOLD,TOP,6)
	for i in 9:
		var t := float(i)/8
		var at := shoulder.lerp(elbow,t)+Vector3(-0.273*s,-0.536*sin(PI*t),0.524)
		wheel(at,0.081,0.103,GILT)
	_joint(j+1)
	wheel(elbow,0.462,0.711,OVERCOAT,SIDE)
	var frame := Basis.from_euler(Vector3(-0.082,0.252*s,0))
	var center := elbow.lerp(hand,0.469)
	wheel(center,0.499,0.863,OVERCOAT,frame.get_euler(),10)
	wheel(center+frame.z*0.172,0.513,0.388,RAIL_RED,frame.get_euler(),10)
	wheel(center+frame.z*0.372,0.536,0.169,BEAK,frame.get_euler(),10)
	wheel(center+frame.z*0.453,0.542,0.058,GILT,frame.get_euler(),10)
	_joint(j+2)
	block(hand,Vector3(0.705,0.727,0.643),SAIL,0.196)
	for i in 3:
		block(hand+Vector3(-0.061*s,0.219-i*0.206,0.269),Vector3(0.601,0.201,0.267),SNOW,0.061)
	block(hand+Vector3(-0.281*s,0.178,0.043),Vector3(0.283,0.437,0.382),SNOW,0.09,Vector3(0,0,0.734*s))
	_joint(j+3)
	block(hand+Vector3(s*0.019,0.127,0.37),Vector3(0.742,0.211,0.182),SNOW,0.081)
	_joint(j+4)
	var tip := hand+Vector3.UP*1.56
	wheel(hand+Vector3.UP*0.452,0.104,2.063,COAL,TOP)
	for y in [-0.589,0.542,0.819]:
		wheel(hand+Vector3.UP*y,0.159,0.168,GOLD,TOP)
	var flag := KING if s>0 else WAX
	wheel(tip,0.718,0.294,TARNISH,Vector3.ZERO,12)
	wheel(tip,0.682,0.367,GILT,Vector3.ZERO,12)
	wheel(tip,0.571,0.422,ENAMEL if s>0 else PAVILION,Vector3.ZERO,12)
	_joint(j+4,1.287)
	wheel(tip,0.498,0.448,flag,Vector3.ZERO,12)
	_joint(j+4,1.914)
	if s>0:
		for k in [-1,1]:
			block(tip+Vector3(0.036,0.103*k,0.238),Vector3(0.369,0.12,0.057),TIPS,0.037,Vector3(0,0,-0.697*k))
	else:
		block(tip+Vector3.BACK*0.238,Vector3(0.579,0.147,0.057),TIPS,0.037)
	_joint(j+5)
	_bar(hand-Vector3.UP*0.74,hand+Vector3.UP*1.361,0.131,BLACK)
	for i in 5:
		wheel(hand+Vector3.UP*(i*0.32-0.692),0.098,0.18,BRASS,TOP)
	wheel(hand+Vector3.UP*1.179,0.211,0.157,GOLD)
	_leaf(tip,Basis.IDENTITY,0.625,1.22,0.163,GILT)
	_joint(j+5,1.417)
	_leaf(tip+Vector3.BACK*0.096,Basis.IDENTITY,0.394,0.78,0.133,WAX)

func _lapine() -> void:
	_joint(802)
	_box(0,2.996,0.172,2.326,1.452,1.803,SAIL,0.481)
	_box(0,3.01,0.68,2.384,1.277,1.066,SNOW,0.415)
	_box(0,2.729,1.147,1.784,0.473,0.521,SNOW,0.186)
	_box(0,2.836,1.417,0.245,0.123,0.097,PAVILION,0.047)
	_box(0,2.743,1.417,0.038,0.139,0.042,INK_BLUE,0.013)
	for s in [-1,1]:
		_joint(802)
		_bar(Vector3(0,2.693,1.434),Vector3(s*0.179,2.624,1.437),0.036,BLACK)
		_box(s*1.069,2.764,0.593,0.677,0.619,1.131,SNOW,0.23,Vector3(0,0.314*s,0))
		var angle := Vector3(0,0.191*s,0.286*s)
		_box(0.582*s,3.127,1.255,0.744,0.478,0.157,COAL,0.151,angle)
		_box(0.598*s,3.327,1.296,0.889,0.158,0.234,BLACK,0.064,angle)
		_joint(802,1.788)
		_box(0.595*s,3.103,1.349,0.474,0.246,0.119,RED,0.087,angle)
		_joint(802,2.461)
		_box(0.564*s,3.089,1.414,0.112,0.158,0.087,BEAK,0.047)
		_joint(802)
		# Lacquered cheek swirls.
		var cheek := Vector3(1.147*s,2.756,1.124)
		var tilt := Vector3(0,0.718*s,0)
		wheel(cheek,0.131,0.163,RAIL_RED,tilt,8)
		wheel(cheek+Vector3(s*0.047,0.019,0.081),0.064,0.081,SNOW,tilt,8)
		_strut(Vector3(s*0.143,2.866,1.35),Vector3(s*0.422,2.829,1.306),0.047,GOLD)
		_box(1.21*s,2.666,1.171,0.45,0.067,0.064,WAX,0.024,tilt)
		_joint(803 if s>0 else 804)
		var axis := Basis.from_euler(Vector3(-0.108,s*0.236,-0.317*s))
		var p := Vector3(0.96*s,4.786,-0.104)
		block(p,Vector3(0.733,2.26,0.513),SAIL,0.322,axis.get_euler())
		block(p+axis.z*0.059,Vector3(0.689,2.221,0.487),SNOW,0.298,axis.get_euler())
		block(p+axis.z*0.306,Vector3(0.399,1.941,0.084),RAIL_RED,0.156,axis.get_euler())
		for i in 3:
			block(p+axis.y*(i*0.602-0.62)+axis.z*0.353,Vector3(0.669,0.21,0.073),
				TIPS,0.054,(axis*Basis(Vector3.BACK,0.706)).get_euler())
	# Peaked cap and wings on its badge.
	_joint(805)
	wheel(Vector3(0,3.624,0.214),1.258,0.311,PAVILION,TOP,14)
	wheel(Vector3(0,3.701,0.214),1.271,0.248,RAIL_RED,TOP,14)
	wheel(Vector3(0,3.907,0.214),1.377,0.366,OVERCOAT,TOP,14)
	wheel(Vector3(0,4.087,0.214),1.455,0.184,WOOL,TOP,14)
	wheel(Vector3(0,4.179,0.214),1.37,0.051,OVERCOAT,TOP,14)
	_box(0,3.614,1.338,2.271,0.138,0.918,BLACK,0.062,Vector3(0.184,0,0))
	_box(0,3.553,1.653,2.134,0.06,0.356,GOLD,0.024,Vector3(0.184,0,0))
	for s in [-1,1]:
		_box(s*1.021,3.535,1.118,0.312,0.166,0.938,INK,0.061,Vector3(0.181,-0.308*s,0))
		wheel(Vector3(1.202*s,3.62,0.521),0.164,0.251,GOLD,SIDE)
		for i in 3:
			_box((0.444-i*0.069)*s,4.019-i*0.123,1.579,0.624-i*0.071,0.112,0.129,
				GILT if i==0 else BEAK,0.044,Vector3(0,s*0.112,s*0.134))
	wheel(Vector3(0,3.898,1.636),0.339,0.16,GOLD)
	wheel(Vector3(0,3.898,1.725),0.223,0.121,TARNISH)
	_inlay(Vector3(0,3.898,1.784),Basis.IDENTITY,1.442,WAX)

func _platform_door(s: int) -> void:
	var j := 806 if s>0 else 808
	var p := Vector3(3.467*s,1.193,-0.958)
	_joint(j)
	block(p,Vector3(2.017,2.211,1.482),COAL,0.317)
	block(p+Vector3.BACK*0.33,Vector3(1.892,2.254,0.736),FURNACE,0.31)
	block(p+Vector3.BACK*0.672,Vector3(1.759,2.083,0.254),GOLD,0.234)
	block(p+Vector3.BACK*0.751,Vector3(1.586,1.874,0.235),OVERCOAT,0.158)
	block(p+Vector3.BACK*0.863,Vector3(1.351,1.604,0.121),BLACK,0.126)
	block(p+Vector3.UP*1.183,Vector3(2.256,0.271,1.832),TARNISH,0.125)
	block(p+Vector3.UP*1.276,Vector3(2.109,0.202,1.508),RAIL_RED,0.091)
	for i in [-1,1]:
		_joint(j,1.181)
		block(p+Vector3(0,i*0.853,0.91),Vector3(1.445,0.081,0.115),EMBER,0.018)
		block(p+Vector3(i*0.693,0,0.91),Vector3(0.081,1.72,0.115),WAX,0.018)
		_joint(j+1)
		for k in 4:
			block(p+Vector3(i*0.306,0.536-k*0.343,0.907),Vector3(0.607,0.336,0.11),
				WOOL if k%2 else OVERCOAT,0.065)
		_joint(j+1,0.851)
		block(p+Vector3(i*0.247,0.202,0.966),Vector3(0.358,0.109,0.051),BEAK,0.029)

func _dial() -> void:
	# Clock face and pendants. The face clears the hat before expanding.
	var dial := Vector3(0,2.694,-1.407)
	_joint(810)
	wheel(dial,2.678,0.508,COAL,Vector3.ZERO,24)
	wheel(dial,2.573,0.623,BRASS,Vector3.ZERO,24)
	wheel(dial,2.443,0.71,OVERCOAT,Vector3.ZERO,24)
	_hoop(dial+Vector3.BACK*0.345,2.411,0.106,GILT,Basis.IDENTITY,24)
	for i in 60:
		if i%5==0: continue
		var arm := Basis(Vector3.BACK,i*TAU/60.0)
		tile(dial+arm.y*2.224+Vector3.BACK*0.365,Vector3(0.054,0.176,0.057),IVORY,arm.get_euler())
	collar(dial+Vector3.BACK*0.363,1.619,1.559,0.059,BRASS,Vector3.ZERO,24)
	for i in 12:
		var frame := Basis(Vector3.BACK,i*TAU/12.0)
		var major := i%3==0
		_joint(810)
		var p := dial+frame.y*2.593+Vector3.BACK*0.151
		block(p,Vector3(0.496,0.311,0.556),BRASS,0.074,frame.get_euler())
		if major:
			block(p+frame.y*0.095,Vector3(0.671,0.411,0.631),GOLD,0.079,frame.get_euler())
			_joint(810,1.06)
			block(p+frame.y*0.088+Vector3.BACK*0.344,Vector3(0.407,0.269,0.171),
				WAX if i==0 else LIGHT,0.073,frame.get_euler())
		_joint(810,0.45)
		var at := dial+frame.y*2.006+Vector3.BACK*0.402
		if major:
			for u in [-1,1]:
				block(at+frame.x*u*0.093,Vector3(0.104,0.517,0.086),BEAK,0.016,frame.get_euler())
		else:
			block(at,Vector3(0.121,0.394,0.086),GILT,0.021,frame.get_euler())
	for s in [-1,1]:
		_joint(813 if s>0 else 814)
		for i in 3:
			var at := dial+Vector3(s*(2.979-i*0.196),0.334-i*0.422,0)
			var frame := Basis(Vector3.BACK,s*0.433)
			block(at,Vector3(1.611-i*0.123,0.406,0.374),TARNISH,0.169,frame.get_euler())
			block(at+Vector3.BACK*0.064,Vector3(1.599-i*0.123,0.335,0.397),BEAK,0.146,frame.get_euler())
		var lamp := dial+Vector3(s*3.017,-1.319,0)
		_joint(815 if s>0 else 816)
		_bar(lamp,lamp+Vector3.UP*1.721,0.077,GOLD)
		wheel(lamp,0.298,0.715,BRASS,TOP)
		_joint(815 if s>0 else 816,1.886)
		wheel(lamp,0.313,0.487,BEAK,TOP)
	for i in 2:
		_joint(811+i,0.484)
		var pin := dial+Vector3.BACK*(0.481+i*0.135)
		var h := 1.524 if i==0 else 2.211
		_bar(pin-Vector3.UP*0.41,pin+Vector3.UP*(h-0.26),0.158-0.058*i,BEAK if i==0 else WAX)
		_leaf(pin+Vector3.UP*(h-0.257),Basis.IDENTITY,0.421-i*0.084,0.787,0.113,GILT if i==0 else WAX)
		wheel(pin,0.296-i*0.107,0.174,BRASS if i==0 else LIGHT)
