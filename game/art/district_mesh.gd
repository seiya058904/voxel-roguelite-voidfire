extends "foe_mesh.gd"
## Red eye slits against a dark visor remain visible above the arena floor.
## Numbered groups 200–299 share a single surface with independent rigid hinges.
const K := preload("res://battle/district.gd").Kind
const SHELL := Color("e92127")
const TARNISH := Color("904221")
const GILT := Color("ffcc54")
const BLOOD := Color("8f152d")
const BLACKBERRY := Color("200e36")
const CARMINE := Color("ff4631")
const LIME := Color("b4df4b")
const REED := Color("47894b")
const LEAF := Color("276547")
const SEA := Color("4ecab6")

func build(kind: int) -> ArrayMesh:
	if kind<K.TOP: return super.build(kind)
	match kind:
		K.TOP: _top()
		K.SPARROW: _sparrow()
		K.SKEWER: _skewer()
		K.ROLL: _wheel_fruit()
		K.SCARAB: _scarab()
		K.APE: _ape()
		K.KILN: _snail()
		K.FROG: _toad()
		K.MANTIS: _mantis()
		K.MOTH: _moth()
	surface.index()
	return surface.commit()

func _visor(j: int,y: float,z: float,w: float,trim: Color,depth := 0.09) -> void:
	_joint(j)
	_box(0,y,z,w,w*0.46,depth,BLACKBERRY,w*0.08)
	# Distinct lacquer masks sit behind the same lit red eyes. A heavier
	# double brow signals an elite even when the health bar is off-screen.
	var glass := MULBERRY_INK
	var cheek := GILDING
	if j>=240 and j<270:
		glass = Color("642016",0.36)
		cheek = BURNISHED
	elif j>=270 and j<300:
		glass = CLOISONNE
		cheek = Color("84bf56",0.36)
	elif j>=300 and j<340:
		glass = Color("113872",0.36)
		cheek = MOONSTONE
	elif j>=340 and j<370:
		glass = Color("133244",0.36)
	elif j>=370 and j<400:
		cheek = Color("dba7ff",0.36)
	for s in [-1,1]:
		var lean := Vector3(0,0,s*0.37)
		var rim := z+depth*0.5
		tile(Vector3(s*w*0.221,y,rim),Vector3(0.374*w,0.236*w,0.026),glass,lean)
		tile(Vector3(s*w*0.373,y-0.137*w,rim),Vector3(0.204*w,0.062*w,0.046),cheek,lean)
		if j>=400:
			tile(Vector3(s*w*0.308,y+w*0.234,rim+0.014),Vector3(w*0.504,w*0.145,0.064),GILDING,lean)
			tile(Vector3(s*w*0.471,y-0.068*w,rim),Vector3(0.086*w,0.257*w,0.071),trim,lean)
		_joint(j,2.5)
		_box(s*w*0.218,y,rim+0.009,w*0.185,w*0.151,0.044,HOT,0.013,lean)
		_joint(j)
		tile(Vector3(s*w*0.193,y+0.007*w,rim+0.034),Vector3(0.063*w,0.076*w,0.018),MOONSTONE,lean)
		_box(s*w*0.235,y+w*0.173,rim+0.014,w*0.47,w*0.109,0.087,trim,0.009,lean)

func _top() -> void:
	_joint(200)
	wheel(Vector3(0,0.151,0),0.087,0.307,GILT,TOP)
	wheel(Vector3(0,0.338,0),0.323,0.134,TARNISH,TOP)
	_box(0,0.703,0,0.618,0.464,0.564,LACQUER,0.078)
	_box(0,0.971,0,0.498,0.11,0.46,SHELL)
	_visor(200,0.781,0.279,0.639,IVORY)
	for s in [-1,1]:
		_box(s*0.166,0.935,0.297,0.076,0.249,0.073,BLOOD,0.011,Vector3(0,0,-s*0.52))
		_box(s*0.322,0.795,-0.02,0.067,0.139,0.244,GILT)
	_joint(201)
	wheel(Vector3(0,0.432,0),0.49,0.147,BLOOD,TOP,12)
	wheel(Vector3(0,0.515,0),0.622,0.103,GILT,TOP,12)
	wheel(Vector3(0,0.578,0),0.546,0.108,SHELL,TOP,12)
	for i in 6:
		var a := i*TAU/6
		_box(sin(a)*0.475,0.633,cos(a)*0.475,0.183,0.022,0.077,GILT,0.003,Vector3(0,a+0.37,0))
	for s in [-1,1]:
		_joint(201)
		_box(s*0.565,0.617,0,0.443,0.103,0.134,TARNISH)
		_box(s*0.767,0.601,0,0.315,0.148,0.339,SHELL,0.066,Vector3(0,-s*0.457,s*0.327))
		_joint(201,0.37)
		_box(s*0.853,0.563,0,0.209,0.078,0.427,GILT,0.023,Vector3(0,-s*0.457,s*0.327))
	_joint(202)
	_box(0,1.083,0,0.1,0.189,0.11,GILT)
	_box(0,1.193,0,0.48,0.103,0.116,BRASS)
	collar(Vector3(0,0.337,0),0.353,0.283,0.067,GILDING,TOP)
	for s in [-1,1]:
		_box(s*0.233,1.193,0,0.071,0.141,0.143,GILT)

func _sparrow() -> void:
	_joint(210)
	_box(0,1.05,-0.01,0.594,0.491,0.66,TARNISH,0.132)
	_box(0,1.017,0.196,0.538,0.471,0.453,IVORY,0.103)
	_box(0,1.267,0.193,0.624,0.432,0.471,GILT,0.062)
	_box(0,1.493,0.196,0.553,0.094,0.427,IVORY)
	_box(0,1.558,0.108,0.102,0.135,0.421,SHELL,0.017,Vector3(-0.52,0,0))
	_visor(210,1.256,0.411,0.577,SHELL)
	for i in 3:
		tile(Vector3((i-1)*0.116,1.545,0.257),Vector3(0.069,0.164,0.047),BURNISHED,TOP)
	for s in [-1,1]:
		_box(s*0.086,0.962,0.432,0.186,0.036,0.035,GOLD,0.007,Vector3(0,0,s*0.377))
		_box(s*0.159,1.014,0.431,0.044,0.081,0.041,BRASS,0.006)
		_box(s*0.142,1.051,0.433,0.076,0.035,0.038,GOLD,0.004)
	_box(0,1.125,0.54,0.15,0.127,0.19,APRICOT)
	for s in [-1,1]:
		_joint(210)
		_box(s*0.126,0.791,0.068,0.119,0.129,0.241,GOLD,0.015)
		_box(s*0.139,1.224,-0.509,0.224,0.123,0.494,IVORY,0.015,Vector3(0.37,-s*0.396,0))
		_box(s*0.196,1.317,-0.689,0.203,0.089,0.101,TARNISH,0.012,Vector3(0.37,-s*0.396,0))
		_joint(213 if s>0 else 214)
		_box(s*0.302,1.085,0.041,0.102,0.069,0.099,TARNISH,0.009)
		_box(s*0.302,1.086,0.091,0.102,0.027,0.015,GILT,0.005)
		var j := 211 if s==1 else 212
		_joint(j)
		wheel(Vector3(s*0.334,1.086,0.04),0.134,0.293,BRASS)
		wheel(Vector3(s*0.334,1.086,0.203),0.076,0.093,GILT)
		for i in 3:
			var angle := Vector3(0,0,s*(0.13-0.43*i))
			_box(s*(0.712-0.099*i),1.117-0.11*i,-0.034*i,0.649-i*0.087,0.142,0.333,IVORY if i!=1 else BONE,0.024,angle)
		_box(s*0.943,1.23,0,0.296,0.081,0.305,GILT)
		_joint(j,0.47)
		_box(s*0.943,1.384,0,0.233,0.266,0.246,SHELL,0.064)
		_joint(j,1.55)
		_box(s*0.902,1.438,0.117,0.053,0.061,0.03,IVORY,0.012)

func _sweet(j: int,y: float,pupil: int,large := false) -> void:
	var w := 0.649 if large else 0.551
	var h := 0.548 if large else 0.373
	var depth := w*0.87
	var tilt := [-0.524,0.0,0.484][pupil] as float
	_joint(j)
	_box(0,y,0,w,h,depth,BLOOD,0.113)
	_box(0,y+h*0.362,0,w*0.87,h*0.288,depth*0.91,SHELL,0.041)
	_box(0,y-h*0.38,0,w*0.856,h*0.254,depth*0.917,Color("da3211"),0.043)
	for s in [-1,1]:
		_joint(j)
		for i in 2:
			var p := Vector3(s*(0.133+i*0.104)*w,y+h*(0.27-i*0.129),-depth*0.49)
			tile(p,Vector3(0.05,0.063,0.049),MOONSTONE,Vector3(0,PI,s*0.61))
		tile(Vector3(s*w*0.194,y+0.036,depth*0.5),Vector3(0.174,0.117,0.023),WINE,
			Vector3(0,0,s*tilt))
		_joint(j,0.25)
		_box(s*w*0.463,y-0.043,0,0.058,0.089,w*0.63,TARNISH,0.012)
		_joint(j,2.12)
		_box(s*w*0.194,y+0.036,depth*0.50,0.132,0.061,0.041,CARMINE,0.015,Vector3(0,0,s*tilt))
		if pupil!=1:
			_box(s*w*0.145,y-0.049,depth*0.50,0.061,0.065,0.039,HOT,0.011)
	_joint(j,0.53)
	_box(-w*0.268,y+h*0.352,depth*0.481,0.103,0.045,0.029,IVORY,0.005)
	_box(-w*0.37,y+h*0.20,depth*0.49,0.032,0.037,0.033,BONE,0.004)
	if pupil==1 or large:
		_box(0,y-0.114,depth*0.501,0.112,0.053,0.03,HOT,0.005)

func _skewer() -> void:
	_joint(220)
	_box(0,0.974,0,0.069,1.554,0.062,GILT,0.012)
	for i in 3:
		_sweet(221+i,0.459+i*0.441,i)
	for s in [-1,1]:
		_joint(224 if s==1 else 225)
		_box(s*0.139,0.189,0,0.071,0.267,0.076,BRASS,0.021,Vector3(0,0,s*0.34))
		_box(s*0.168,0.104,0.047,0.171,0.139,0.216,LACQUER)
		_box(s*0.168,0.043,0.056,0.185,0.057,0.25,SUN,0.012)

func _wheel_fruit() -> void:
	_sweet(230,0.356,2,true)
	_joint(231)
	_box(0,0.659,0,0.069,0.146,0.073,TARNISH)
	_box(0.124,0.76,0,0.277,0.118,0.134,REED,0.045,Vector3(0,0,0.34))
	_box(0.141,0.796,0.041,0.198,0.036,0.087,LIME,0.009,Vector3(0,0,0.35))
	for s in [-1,1]:
		_joint(232)
		wheel(Vector3(s*0.353,0.218,0),0.213,0.109,APRICOT,SIDE)
		wheel(Vector3(s*0.411,0.218,0),0.093,0.053,TARNISH,SIDE)
		_box(s*0.443,0.314,0.042,0.037,0.183,0.08,GILT,0.012,Vector3(0.485,0,0))

func _scarab() -> void:
	_joint(240)
	_box(0,0.491,-0.041,1.13,0.479,1.279,GUN,0.151)
	_box(0,0.625,-0.079,0.975,0.442,1.226,WINE,0.12)
	_visor(240,0.472,0.637,0.814,SHELL,0.148)
	_box(0,0.61,0.816,0.18,0.483,0.153,BRASS,0.019,Vector3(-0.546,0,0))
	_box(0,0.941,0.802,0.128,0.464,0.128,GILT,0.025,Vector3(-0.369,0,0))
	tile(Vector3(0,0.934,0.863),Vector3(0.079,0.316,0.063),VERMILION,Vector3(-0.369,0,0))
	for s in [-1,1]:
		var wing := 243 if s==1 else 244
		_joint(wing)
		var angle := Vector3(0,0,-s*0.594)
		_box(s*0.349,0.787,-0.076,0.74,0.344,1.184,LACQUER,0.089,angle)
		_box(s*0.362,0.786,-0.11,0.816,0.206,1.317,TARNISH,0.046,angle)
		_box(s*0.368,0.798,0.452,0.749,0.274,0.189,SHELL,0.046,angle)
		# Place the enamel key pattern in the moving shell's frame.
		var plate := Vector3(s*0.349,0.787,-0.076)
		var axis := Basis.from_euler(angle)
		for line in [[-0.217,0.0,0.05,1.069],[0.032,0.334,0.484,0.056],[0.242,0.177,0.052,0.349],
				[0.12,0.031,0.272,0.061],[0.015,0.108,0.05,0.211],[0.065,0.179,0.151,0.069]]:
			var p := plate+axis*Vector3(s*line[0],0.178,line[1])
			block(p,Vector3(line[2],0.023,line[3]),GILT,0.006,angle,0.004)
		wheel(plate+axis*Vector3(s*0.081,0.184,-0.258),0.091,0.042,SUN,Vector3(-PI*0.5,0,angle.z))
		_box(s*0.123,1.071,0.522,0.085,0.142,0.142,GOLD,0.022,angle)
		for i in 3:
			var j := 241 if (s==1)==(i%2==0) else 242
			_joint(j)
			var z := 0.44-i*0.47
			var joint := Vector3(0,0,s*0.36)
			_box(s*0.608,0.356,z,0.349,0.164,0.193,TARNISH)
			wheel(Vector3(s*0.712,0.368,z),0.113,0.147,GOLD,SIDE)
			_box(s*0.763,0.228,z,0.126,0.302,0.166,GUN,0.033,joint)
			_box(s*0.777,0.214,z,0.176,0.153,0.223,SHELL,0.036,joint)
			_box(s*0.821,0.086,z,0.108,0.139,0.128,GILT,0.021,joint)

func _ape() -> void:
	_joint(250)
	_box(0,0.748,-0.056,0.931,0.865,0.766,GUN,0.162)
	_box(0,0.532,0.331,0.53,0.22,0.121,BLACK,0.055)
	_box(0,1.106,0.244,0.784,0.687,0.658,IRON,0.137)
	for i in range(-2,3):
		tile(Vector3(0.103*i,1.551,-0.337),Vector3(0.063,0.419,0.079),GUN,TOP)
	_visor(250,1.138,0.579,0.652,SHELL)
	_box(0,0.933,0.65,0.529,0.303,0.231,RIM,0.069)
	_box(0,0.91,0.74,0.446,0.131,0.104,BLACK)
	_box(0,1.06,0.74,0.246,0.087,0.113,STEEL)
	_joint(250,1.32)
	_box(0,1.287,-0.339,0.483,0.353,0.354,EMBER,0.06)
	_box(0,1.495,-0.337,0.826,0.127,0.48,APRICOT)
	for i in 3: _box((i-1)*0.119,0.532,0.391,0.062,0.124,0.033,EMBER)
	for s in [-1,1]:
		_joint(250)
		_box(0.094*s,1.063,0.804,0.043,0.049,0.035,BLACK,0.006)
		_box(s*0.178,0.951,0.795,0.054,0.093,0.045,IVORY,0.006)
		_box(s*0.55,1.194,-0.337,0.228,0.693,0.251,BLACK)
		_joint(250,1.37)
		_box(s*0.55,1.436,-0.336,0.247,0.223,0.259,EMBER)
		_joint(250)
		_box(s*0.55,1.563,-0.337,0.311,0.124,0.314,STEEL)
		_joint(251 if s==1 else 252)
		_box(s*0.349,0.322,-0.167,0.329,0.531,0.423,IRON,0.061)
		_box(s*0.382,0.121,-0.05,0.396,0.226,0.581,GUN,0.046)
		for i in 3:
			_box(s*0.384+(i-1)*0.11,0.072,0.212,0.094,0.117,0.175,RIM)
		_joint(253 if s==1 else 254)
		_box(0.648*s,1.008,0.019,0.51,0.474,0.641,STEEL,0.108,Vector3(0,0,s*0.51))
		wheel(Vector3(s*0.692,0.961,0.395),0.142,0.181,BRASS)
		_box(0.81*s,0.68,0.199,0.273,0.538,0.344,IRON)
		_box(0.891*s,0.476,0.382,0.479,0.513,0.57,TARNISH,0.085)
		_box(0.891*s,0.563,0.388,0.551,0.133,0.641,GILT)
		for i in 3:
			_box(0.898*s+(i-1)*0.142,0.317,0.623,0.132,0.343,0.294,BRASS,0.023)

func _snail() -> void:
	_joint(260)
	_box(0,0.179,-0.078,0.791,0.282,1.504,TARNISH,0.104)
	_box(0,0.269,0.413,0.65,0.332,0.468,BRASS,0.06)
	for i in 5:
		_joint(264+i%2)
		_box(0,0.091,0.528-i*0.306,0.811,0.145,0.337,APRICOT if i%2 else BRASS,0.027)
	_joint(261)
	_box(0,0.553,0.51,0.646,0.625,0.487,BRASS,0.116)
	_visor(261,0.603,0.719,0.64,APRICOT)
	_box(0,0.398,0.774,0.445,0.119,0.169,WINE)
	for i in [-1,1]:
		tile(Vector3(i*0.089,0.864,0.56),Vector3(0.073,0.237,0.051),WINE,TOP)
	_joint(261,1.37)
	_box(0,0.403,0.851,0.319,0.064,0.064,EMBER)
	for s in [-1,1]:
		_joint(261,1.69)
		_box(s*0.192,0.947,0.532,0.089,0.348,0.114,EMBER,0.009,Vector3(0.213,0,-s*0.28))
		_joint(261)
		_box(s*0.241,1.13,0.561,0.137,0.143,0.143,GILT)
	_joint(262)
	_box(0,0.738,-0.229,0.912,0.934,0.927,GUN,0.159)
	_box(0,0.813,-0.211,0.851,0.951,0.773,IRON,0.132)
	_box(0,1.273,-0.194,0.569,0.112,0.483,TARNISH)
	for s in [-1,1]:
		wheel(Vector3(s*0.459,0.727,-0.22),0.462,0.093,BLACK,SIDE)
		wheel(Vector3(s*0.51,0.727,-0.22),0.414,0.072,TARNISH,SIDE)
		wheel(Vector3(s*0.544,0.727,-0.22),0.331,0.072,WINE,SIDE)
		_joint(262,1.61)
		for i in 12:
			var a := TAU*i/8
			var r := 0.334-i*0.0227
			_box(s*0.59,0.73+cos(a)*r,-0.22+sin(a)*r,0.062,0.085,0.85*r+0.042,EMBER if i<6 else GOLD,0.01,Vector3(a-0.089,0,0))
		_joint(262)
	_joint(263,1.87)
	_box(0,1.37,-0.193,0.341,0.208,0.331,EMBER)
	_joint(263)
	_box(0,1.519,-0.193,0.47,0.11,0.426,GUN)

func _toad() -> void:
	_joint(270)
	_box(0,0.503,-0.088,0.948,0.746,0.984,LEAF,0.23)
	_box(0,0.818,0.138,0.838,0.442,0.739,MINT,0.131)
	_visor(270,0.852,0.487,0.768,GILT)
	_joint(271,0.23)
	_box(0,0.422,0.437,0.812,0.513,0.611,Color("aaef9e"),0.155)
	_box(0,0.442,0.73,0.286,0.193,0.04,SEA,0.062)
	for s in [-1,1]:
		_joint(272 if s==1 else 273)
		_box(s*0.493,0.347,-0.246,0.358,0.484,0.581,PATINA,0.116)
		wheel(Vector3(s*0.685,0.351,-0.248),0.139,0.104,BRASS,SIDE)
		_stud(Vector3(s*0.744,0.351,-0.248),0.102,0.056,CLOISONNE,Vector3(0,s*PI/2,0),6)
		tile(Vector3(s*0.773,0.351,-0.248),Vector3(0.146,0.05,0.037),GILDING,Vector3(0,s*PI/2,0.535))
		_box(s*0.488,0.249,0.244,0.209,0.342,0.346,MINT,0.057)
		_box(s*0.517,0.097,0.336,0.279,0.148,0.452,LEAF)
		for d in [-1,1]:
			_box(s*0.521+d*0.073,0.071,0.569,0.1,0.106,0.11,GILT,0.016)
		_joint(270)
		wheel(Vector3(s*0.438,0.82,0.181),0.169,0.121,TARNISH,SIDE)
		wheel(Vector3(s*0.511,0.82,0.181),0.084,0.058,GILT,SIDE)
	_joint(270)
	_box(0.511,1.111,0.166,0.096,0.443,0.093,BRASS,0.011,Vector3(0,0,-0.74))
	_box(0.687,1.27,0.166,0.187,0.064,0.068,GOLD,0.009)
	_joint(274)
	_box(0.774,1.225,0.164,0.05,0.181,0.057,TARNISH,0.01)
	wheel(Vector3(0.774,1.074,0.164),0.104,0.187,GOLD,TOP)
	wheel(Vector3(0.774,1.0,0.164),0.143,0.086,GILT,TOP)
	_box(0.774,0.898,0.164,0.064,0.132,0.066,BRASS)
	_joint(270)
	wheel(Vector3(0,1.054,0.031),0.415,0.104,REED,TOP)
	_joint(270,1.35)
	wheel(Vector3(0,1.211,0.031),0.178,0.318,APRICOT,TOP)
	for i in 8:
		var a := TAU*i/8.0
		var h := 1.208+0.045*(i%2)
		_joint(275,0.34)
		_box(sin(a)*0.241,h,0.031+cos(a)*0.241,0.174,0.342,0.166,PINK if i%2 else LILAC,0.081,Vector3(0.341,a,0))
		_box(sin(a)*0.296,h+0.125,0.031+cos(a)*0.296,0.109,0.119,0.089,Color("ffd2bd"),0.052,Vector3(0.351,a,0))

func _mantis() -> void:
	_joint(280)
	_box(0,0.537,-0.226,0.294,0.238,0.977,LEAF,0.078,Vector3(0.18,0,0))
	for i in 3:
		_box(0,0.689+0.182*i,0.086+0.044*i,0.201,0.217,0.183,REED,0.023,Vector3(0.191,0,0))
		_box(0,0.774+0.182*i,0.11+0.044*i,0.219,0.051,0.214,GILT,0.018)
	_joint(281)
	_box(0,1.328,0.236,0.583,0.394,0.447,LEAF,0.122)
	_box(0,1.504,0.179,0.472,0.119,0.397,LIME,0.034)
	_visor(281,1.33,0.439,0.567,SHELL)
	_strut(Vector3(0.0,1.571,0.354),Vector3(0,1.571,0.044),0.079,CLOISONNE)
	for s in [-1,1]:
		_joint(281)
		_box(0.161*s,1.697,0.181,0.049,0.369,0.059,REED,0.014,Vector3(-0.236,0,-0.348*s))
		_box(0.257*s,1.852,0.158,0.153,0.061,0.086,GILT,0.013,Vector3(0,0,-s*0.235))
		for i in 2:
			_joint(282 if (s==1)==(i==0) else 283)
			var z := 0.192-i*0.641
			var tilt := Vector3(0,0,-0.291*s)
			_box(0.285*s,0.469,z,0.424,0.113,0.129,LEAF,0.016,tilt)
			wheel(Vector3(0.467*s,0.526,z),0.079,0.138,GILT)
			_box(0.562*s,0.297,z,0.087,0.531,0.095,REED,0.017,Vector3(0,0,0.392*s))
			_box(s*0.656,0.076,z,0.109,0.116,0.146,TARNISH,0.017)
		var j := 284 if s==1 else 285
		_joint(j)
		_box(s*0.337,0.94,0.142,0.531,0.122,0.119,LEAF)
		_box(s*0.621,1.061,0.193,0.137,0.426,0.175,REED,0.016,Vector3(0.23,0,-s*0.511))
		wheel(Vector3(s*0.717,1.248,0.255),0.127,0.26,GOLD)
		for i in 3:
			var x := [0.794,0.889,0.883][i] as float
			var curve := [0.481,0.133,-0.239][i] as float
			_box(s*x,1.111-i*0.209,0.337,0.193-0.049*i,0.278,0.124,IVORY,0.019,Vector3(0,0,s*curve))
			_joint(j,0.64)
			_box(s*(x-0.081+0.02*i),1.105-i*0.209,0.362,0.038,0.261,0.121,LIME,0.008,Vector3(0,0,s*curve))
			_joint(j)

func _moth() -> void:
	_joint(290)
	for i in 3:
		_box(0,0.747+i*0.134,i*0.081,0.264+i*0.072,0.167,0.373,BERRY if i%2 else PLUM,0.048)
	_box(0,1.139,0.215,0.543,0.42,0.449,BLACKBERRY,0.075)
	_box(0,1.008,0.191,0.633,0.118,0.579,Color("e7c1ed"),0.042)
	_visor(290,1.204,0.407,0.451,WINE)
	_joint(291,0.97)
	wheel(Vector3(0,1.369,0.133),0.498,0.104,APRICOT,TOP,10)
	_joint(291)
	wheel(Vector3(0,1.435,0.133),0.591,0.112,BERRY,TOP,10)
	wheel(Vector3(0,1.529,0.133),0.492,0.126,PINK,TOP,10)
	wheel(Vector3(0,1.628,0.133),0.328,0.108,Color("e62c91"),TOP)
	for i in 5:
		var a := TAU*i/5.0
		_box(sin(a)*0.376,1.589,0.133+cos(a)*0.376,0.085,0.036,0.091,IVORY,0.012,Vector3(0,a,0))
		tile(Vector3(sin(a)*0.18,1.691,0.133+cos(a)*0.18),Vector3(0.091,0.174,0.037),
			MOONSTONE,Vector3(-PI/2,a+0.443,0))
	for s in [-1,1]:
		_joint(291)
		_box(s*0.19,1.779,0.103,0.069,0.29,0.053,SUN,0.013,Vector3(-0.26,0,-s*0.68))
		_box(s*0.299,1.881,0.086,0.151,0.093,0.127,GILT)
		_joint(290)
		_box(s*0.17,0.721,0.149,0.116,0.28,0.084,GUN,0.024,Vector3(-0.41,0,s*0.29))
		for i in 2:
			var j := (292 if s==1 else 293)+i*2
			_joint(j)
			var center := Vector3(s*(0.698-i*0.137),1.099-i*0.195,-0.126-i*0.089)
			var scale := 1.0-i*0.33
			var angle := Vector3(0,-s*0.235,s*(0.32-i*0.846))
			block(center,Vector3(1.05,0.459,0.129)*scale,PATINA,0.177,angle)
			_joint(j,0.269)
			block(center+Vector3.BACK*0.043,Vector3(0.889,0.318,0.109)*scale,SEA,0.126,angle)
			_joint(j,1.02)
			var lines := Basis.from_euler(angle)
			for k in 3:
				var offset := lines*Vector3((k-1)*0.088*s,(k%2)*0.076,0.109)*scale
				block(center+offset,Vector3(0.087,0.092,0.057)*scale,Color("adfbe9"),0.007,angle)
		_joint(290)
		wheel(Vector3(s*0.278,1.097,0.152),0.092,0.104,GOLD)
