extends "charms.gd"
## Workshop attachments. The central detail must stay visible at 40-pixel HUD size.
const ICE := Color("8eeaff")
const SILK := Color("ff3ca3")
const MINT := Color("94ffbf")

func _sculpt(kind: int) -> void:
	match kind:
		Chip.SPLIT: _split()
		Chip.REVERSE: _compass()
		Chip.FAN: _fan()
		Chip.DUET: _swords()
		Chip.MIRROR: _mirror()
		Chip.CAPACITOR: _transformer()
		Chip.COALS: _firepit()
		Chip.WASP: _wasp()
		Chip.SNOW: _flake()
		Chip.NEWT: _newt()
		Chip.SPROUT: _sprout()
		Chip.TURBINE: _pump()
		Chip.ECLIPSE: _eclipse()
		Chip.QUIET: _shield()
		Chip.CRANE: _crane()
		Chip.KEEP: _keep()
		Chip.NEEDLE: _needle()
		Chip.COOLANT: _coolant()

func _split() -> void:
	block(Vector3.DOWN*0.446,1.433,0.404,0.623,WINE,0,0.078)
	block(Vector3.DOWN*0.448,1.472,0.191,0.676,GOLD)
	for s in [-1,0,1]:
		var at := Vector3(s*0.403,0.051-absf(s)*0.09,0)
		bead(at,0.179,0.694,GOLD)
		bead(at+Vector3.UP*0.323,0.159,0.068,BRASS)
		bead(at+Vector3.UP*0.46,0.123,0.219,K.ORANGE)
		bead(at+Vector3.UP*0.613,0.078,0.103,LIGHT)
		bead(at+Vector3.DOWN*0.235,0.205,0.182,BERRY)
		block(at+Vector3(0,-0.505,0.314),0.298,0.222,0.073,IRON)
		glow.wheel(at+Vector3(0,-0.505,0.369),0.074,0.056,MINT)
	for s in [-1,1]:
		block(Vector3(0.714*s,-0.234,0),0.162,0.517,0.42,BERRY,-s*0.347)

func _compass() -> void:
	b.wheel(Vector3.ZERO,0.674,0.324,BRASS,Vector3.ZERO,12)
	b.wheel(Z*0.143,0.601,0.154,WINE,Vector3.ZERO,12)
	b.wheel(Z*0.214,0.52,0.09,DARK,Vector3.ZERO,12)
	ring(Z*0.209,0.618,0.074,GOLD,12)
	for i in 16:
		var a := TAU*i/16
		var n := Vector3(cos(a),sin(a),0)
		if i%4==0:
			block(n*0.678,0.181,0.199,0.434,GOLD,a)
			block(n*0.67+Z*0.215,0.098,0.114,0.041,JADE,a)
		else:
			block(n*0.448+Z*0.263,0.095,0.036,0.042,LIGHT,a)
	block(Z*0.296,1.39,0.123,0.064,GOLD)
	for i in 2:
		var tip := PackedVector2Array([Vector2(0.464,-0.247),Vector2(0.992,0),Vector2(0.464,0.247)])
		b.profile(Z*0.331,tip,0.168,JADE if i==0 else BERRY,Vector3(0,0,i*PI))
		var s := 1 if i==0 else -1
		glow.block(Vector3(s*0.655,0,0.413),Vector3(0.246,0.033,0.032),MINT if i==0 else K.ORANGE)
	b.wheel(Z*0.371,0.199,0.204,LIGHT)
	glow.wheel(Z*0.487,0.121,0.05,JADE)

func _fan() -> void:
	var root := Vector3.DOWN*0.351
	for i in 11:
		var a := 0.313+i*0.229
		var x := Vector2.from_angle(a)
		var n := Vector2.from_angle(a+0.229)
		var panel := PackedVector2Array([x*0.528,x*1.096,n*1.096,n*0.528])
		b.profile(root,panel,0.083,WHITE if i%2 else Color("fcd495"))
		var d := Vector3(x.x,x.y,0)
		bar(root-Z*0.011,root+d*0.623,0.063,WINE)
		bar(root+d*0.551+Z*0.046,root+d*1.074+Z*0.046,0.031,GOLD)
		block(root+d*1.083,0.092,0.084,0.122,LIGHT,a)
		if i%2==1:
			var mid := d.rotated(Z,0.11)
			block(root+mid*0.801+Z*0.048,0.148,0.131,0.049,BLUE,a+0.884)
			glow.wheel(root+mid*0.801+Z*0.083,0.041,0.032,ICE)
	var end := Vector3(cos(2.832),sin(2.832),0)
	bar(root,root+end*1.088,0.067,BERRY)
	b.wheel(root,0.177,0.166,GOLD)
	b.wheel(root+Z*0.08,0.108,0.127,BERRY)
	tassel(root+Vector3.DOWN*0.128,0.69)

func _swords() -> void:
	for s in [-1,1]:
		var a: float = s*0.818
		var blade := PackedVector2Array([Vector2(-0.114,-0.205),Vector2(0.114,-0.205),Vector2(0.114,0.652),
			Vector2(0,0.93),Vector2(-0.114,0.652)])
		var n := Vector3.UP.rotated(Z,a)
		var at := Z*0.099*float(s)
		b.profile(at,blade,0.137,JADE,Vector3(0,0,a),0.019)
		glow.block(at+Z*0.071+n*0.26,Vector3(0.027,0.847,0.026),MINT,0.011,Vector3(0,0,a))
		block(at-n*0.275,0.548,0.142,0.219,BLUE,a)
		block(at-n*0.553,0.136,0.487,0.145,WINE,a)
		for i in 3:
			block(at-n*(0.383+0.151*i),0.185,0.063,0.17,BERRY,a)
		block(at-n*0.842,0.185,0.147,0.184,GOLD,a)
		b.wheel(at-n*0.275+Z*0.109,0.077,0.049,GOLD)

func _mirror() -> void:
	var p := Vector3.UP*0.193
	block(Vector3.DOWN*0.51,0.202,0.612,0.202,BERRY)
	block(Vector3.DOWN*0.75,0.284,0.151,0.273,GOLD)
	b.wheel(p,0.586,0.205,GOLD,Vector3.ZERO,12)
	b.wheel(p+Z*0.103,0.519,0.098,PLUM,Vector3.ZERO,12)
	b.wheel(p+Z*0.151,0.449,0.053,Color("a564ff"),Vector3.ZERO,12)
	for i in 4:
		var a := i*PI/2
		var at := p+Vector3(cos(a),sin(a),0)*0.558
		block(at,0.205,0.205,0.28,LIGHT,PI/4)
		b.wheel(at+Z*0.133,0.073,0.075,BERRY)
	for s in [-1,1]:
		ring(p+Vector3(0.61*s,0,0),0.132,0.066,BRASS,8,0.134)
		block(p+Vector3(0.696*s,-0.163,0),0.126,0.129,0.159,GOLD,PI/4)
	for i in 2:
		glow.block(p+Vector3(-0.18+i*0.113,0.137,0.183),Vector3(0.043+0.054*i,0.62+0.116*i,0.026),
			Color("d8aaff"),0.009,Vector3(0,0,-PI/4))

func _transformer() -> void:
	block(Vector3.DOWN*0.55,1.492,0.177,0.581,WINE)
	b.wheel(Vector3.DOWN*0.118,0.328,1.078,IRON,SIDE)
	for i in 7:
		var p := Vector3((i-3)*0.124,-0.118,0)
		b.wheel(p,0.362,0.084,BLUE,SIDE)
		glow.wheel(p,0.369,0.021,K.CYAN,SIDE)
	for s in [-1,1]:
		block(Vector3(0.577*s,-0.132,0),0.249,0.918,0.536,BERRY)
		block(Vector3(0.577*s,-0.124,0.268),0.236,0.325,0.1,IRON)
		glow.block(Vector3(0.577*s,-0.124,0.318),Vector3(0.087,0.221,0.047),MINT)
		for j in [-1,1]:
			block(Vector3(0.577*s,-0.132+j*0.374,0),0.33,0.119,0.592,GOLD)
		bead(Vector3(0.577*s,0.389,0),0.125,0.233,BRASS)
		glow.wheel(Vector3(0.577*s,0.548,0),0.081,0.171,ICE,UP)
	var last := Vector3(-0.577,0.592,0)
	for i in 6:
		var next := Vector3(-0.577+0.1923*(i+1),0.593+0.096*sin(i*4.781),0)
		bar(last,next,0.039,ICE)
		last = next

func _firepit() -> void:
	block(Vector3.DOWN*0.232,1.223,0.618,0.769,WINE,0,0.138)
	block(Vector3.DOWN*0.169,1.348,0.449,0.843,BERRY,0,0.089)
	block(Vector3.UP*0.087,1.418,0.101,0.87,GOLD)
	block(Vector3.DOWN*0.498,1.192,0.074,0.751,GOLD)
	for s in [-1,1]:
		ring(Vector3(s*0.677,-0.132,0.269),0.138,0.073,GOLD,8,0.096)
		for t in [-1,1]:
			block(Vector3(0.407*s,-0.585,0.249*t),0.184,0.221,0.175,BRASS,-0.165*s)
		bar(Vector3(s*0.421,-0.263,0.421),Vector3(0,-0.186,0.421),0.066,LIGHT)
	for i in 9:
		var p := Vector3(0.367*((i%3)-1),0.189+0.056*cos(6.86*i),0.253*(i/3-1))
		block(p,0.29,0.25,0.263,DARK,0.433*sin(i))
		var height := 0.32+0.105*(1+cos(i*1.337))
		glow.block(p+Vector3(0.061,0.147,-0.041),Vector3(0.143,height,0.153),K.ORANGE,0.025,Vector3(0,0,0.384*sin(i*1.54)))
		glow.block(p+Vector3(0.13,0.091,0.014),Vector3(0.088,height*0.71,0.117),LIGHT)

func _wasp() -> void:
	block(Vector3(0,0.052,-0.051),0.579,0.547,0.861,GOLD,0,0.108)
	b.wheel(Vector3(0,0,0.391),0.332,0.328,IRON)
	b.wheel(Vector3(0,0,0.548),0.303,0.142,GOLD)
	b.wheel(Vector3(0,0,0.604),0.244,0.146,MOSS)
	glow.wheel(Vector3(0,0,0.675),0.154,0.06,JADE)
	glow.wheel(Vector3(0,0,0.707),0.051,0.03,MINT)
	for i in 5:
		var p := Vector3(0,-0.12-i*0.048,-0.429-0.109*i)
		b.wheel(p,0.312-i*0.049,0.199,GOLD if i%2==0 else IRON,Vector3(-0.286,0,0))
	for s in [-1,1]:
		for i in 2:
			var tip := Vector3((0.73-0.138*i)*s,0.62-i*0.182,-0.139-i*0.397)
			var start := Vector3(s*0.182,0.215,-0.056-i*0.186)
			bar(start,tip,0.217,MINT,0.106)
			bar(start,tip,0.057,WHITE,0.124)
			var knee := Vector3(s*0.389,-0.311,0.171-i*0.293)
			bar(Vector3(0,-0.078,0),knee,0.096,DARK)
			bar(knee,knee+Vector3(-s*0.046,-0.189,0.043),0.062,GOLD)
		var p := Vector3(s*0.19,0.486,0.646)
		bar(Vector3(s*0.104,0.233,0.42),p,0.051,DARK)
		bead(p,0.061,0.097,LIGHT)

func _flake() -> void:
	for i in 6:
		var a := TAU*i/6+PI/2
		var n := Vector3(cos(a),sin(a),0)
		bar(Vector3.ZERO,n*0.83,0.112,WHITE,0.182)
		for s in [-1,1]:
			bar(n*0.377,n*0.602+n.cross(Z)*s*0.137,0.083,WHITE,0.134)
		block(n*0.804,0.164,0.162,0.191,GOLD,a+PI/4)
		glow.block(n*0.804+Z*0.092,Vector3(0.108,0.107,0.047),BLUE,0.023,Vector3(0,0,a+PI/4))
		block(n.rotated(Z,PI/6)*0.329-Z*0.052,0.395,0.18,0.153,ICE,a+PI/6)
	b.wheel(Vector3.ZERO,0.304,0.321,BLUE,Vector3.ZERO,6)
	b.wheel(Z*0.127,0.228,0.188,WHITE,Vector3.ZERO,6)
	for i in 6:
		var a := i*PI/3
		glow.surface.set_color(ICE if i%2 else K.CYAN)
		glow._tri(Vector3(0.19*cos(a),0.19*sin(a),0.229),Vector3(0.19*cos(a+PI/3),0.19*sin(a+PI/3),0.229),Z*0.406)

func _newt() -> void:
	var egg := Vector3(0.062,-0.113,0)
	for layer in [[-0.413,0.294,0.137],[-0.242,0.436,0.214],[-0.046,0.471,0.223],[0.128,0.392,0.174],[0.256,0.248,0.145]]:
		bead(egg+Vector3.UP*layer[0],layer[1],layer[2],BERRY)
	for i in 5:
		glow.block(egg+Vector3((i-2)*0.132,-0.171+0.062*cos(i*2.2),0.444-0.019*(i-2)*(i-2)),
			Vector3(0.184,0.04,0.056),K.ORANGE,0.013,Vector3(0,0,0.391*sin(i*2.9)))
	var prev := Vector3(0.157,0.489,0.214)
	for i in 14:
		var n := i*0.332+PI/2
		var at := Vector3(0.65*cos(n),0.612*sin(n)-0.065,0.253)
		bar(prev,at,0.345-i*0.021,GOLD if i in [4,9] else K.ORANGE,0.327-0.014*i)
		prev = at
	var head := Vector3(0.218,0.499,0.285)
	block(head,0.662,0.382,0.477,K.ORANGE,-0.254,0.111)
	block(head+Vector3(0.091,-0.139,0),0.496,0.181,0.492,LIGHT,-0.254,0.057)
	b.wheel(head+Z*0.243,0.146,0.114,GOLD)
	b.wheel(head+Z*0.293,0.101,0.069,DARK)
	glow.wheel(head+Z*0.335+Vector3(0.025,0.039,0),0.034,0.021,WHITE)
	for s in [-1,1]:
		var p := Vector3(-0.529,0.041+s*0.237,0.311)
		bar(p,p+Vector3(0.26,-0.156,0.177),0.13,K.ORANGE)
		block(p+Vector3(0.256,-0.174,0.174),0.184,0.113,0.134,GOLD,-0.66)

func _sprout() -> void:
	block(Vector3.DOWN*0.221,0.979,0.846,0.731,BLUE,0,0.196)
	block(Vector3.DOWN*0.211,0.846,0.691,0.789,MOSS,0,0.144)
	for s in [-1,1]:
		block(Vector3(0.478*s,-0.245,0),0.142,0.262,0.681,GOLD)
		var from := Vector3(0,0.573,0)
		b.profile(Vector3(s*0.282,0.691,0),PackedVector2Array([Vector2(-0.34,-0.013),Vector2(-0.094,-0.134),
			Vector2(0.164,-0.106),Vector2(0.364,0.067),Vector2(0.137,0.143),Vector2(-0.057,0.115)]),
			0.098,Color("8ada23"),Vector3(0,0,0.45*s))
		bar(from+Z*0.062,from+Vector3(s*0.512,0.207,0.062),0.043,MINT)
		glow.block(Vector3(s*0.094,-0.333,0.408),Vector3(0.049,0.331,0.042),MINT,0.011,Vector3(0,0,s*0.677))
	bead(Vector3.UP*0.199,0.274,0.196,GOLD)
	bead(Vector3.UP*0.323,0.211,0.14,BLUE)
	bead(Vector3.UP*0.397,0.273,0.096,ICE)
	bead(Vector3.UP*0.503,0.045,0.186,JADE)
	glow.block(Vector3(0,-0.091,0.413),Vector3(0.053,0.316,0.073),MINT)
	for i in 5:
		glow.wheel(Vector3(0.293*sin(i*3.072+1.33),-0.455+i*0.123,0.404),0.041-i*0.003,0.031,ICE)
	tassel(Vector3(0.363,0.164,0.43),0.77)

func _pump() -> void:
	b.wheel(Vector3.ZERO,0.611,0.857,WINE,Vector3.ZERO,12)
	b.wheel(Z*0.421,0.571,0.133,DARK,Vector3.ZERO,12)
	ring(Z*0.489,0.564,0.074,GOLD,12,0.081)
	for i in 8:
		var a := i*TAU/8
		var n := Vector3(cos(a),sin(a),0)
		var at := Z*0.508+n*0.059
		var edge := Z*0.506+n.rotated(Z,0.39)*0.496
		bar(at,edge,0.125,PLUM,0.053)
		glow.block(at.lerp(edge,0.56)+Z*0.047,Vector3(0.418,0.038,0.033),SILK,0.014,Vector3(0,0,a+0.478))
		block(Z*0.321+n*0.613,0.089,0.172,0.316,GOLD,a)
	glow.wheel(Z*0.557,0.091,0.057,SILK)
	for s in [-1,1]:
		block(Vector3(0.377*s,-0.556,0),0.179,0.284,0.772,GOLD,0.381*s)
	bead(Vector3.UP*0.621,0.144,0.291,PLUM)
	bead(Vector3.UP*0.678,0.162,0.09,GOLD)
	block(Vector3(0.185,0.808,0),0.596,0.191,0.253,WINE)
	b.wheel(Vector3(0.453,0.808,0),0.161,0.133,GOLD,SIDE)

func _eclipse() -> void:
	var center := Vector3.UP*0.07
	b.wheel(center,0.592,0.25,BLUE,Vector3.ZERO,12)
	ring(center+Z*0.107,0.518,0.053,GOLD,12)
	for i in 9:
		var a := i*TAU/9-PI/2
		b.profile(center,PackedVector2Array([Vector2(0.546,-0.118),Vector2(0.777,0),Vector2(0.546,0.118)]),
			0.178,GOLD,Vector3(0,0,a))
	glow.wheel(center+Z*0.151,0.371,0.111,LIGHT,Vector3.ZERO,12)
	b.wheel(center+Vector3(-0.104,0.036,0.219),0.337,0.057,DARK,Vector3.ZERO,12)
	ring(center+Vector3.UP*0.681,0.146,0.056,GOLD)
	tassel(center+Vector3.DOWN*0.631,0.862)

func _shield() -> void:
	var form := PackedVector2Array([Vector2(0,-0.726),Vector2(0.496,-0.246),Vector2(0.586,0.462),
		Vector2(0.136,0.672),Vector2(-0.332,0.537),Vector2(-0.603,0.224),Vector2(-0.432,-0.336)])
	b.profile(Vector3(-0.114,0,0),form,0.406,BRASS,Vector3.ZERO,0.049)
	for i in form.size(): form[i] *= 0.88
	b.profile(Vector3(-0.114,0,0.207),form,0.098,GOLD)
	for i in form.size(): form[i] *= 0.81
	b.profile(Vector3(-0.114,0,0.265),form,0.065,WINE)
	b.wheel(Vector3(-0.134,0.01,0.283),0.173,0.133,LIGHT)
	glow.wheel(Vector3(-0.134,0.01,0.351),0.109,0.091,K.ORANGE)
	for i in 3:
		var tail := Vector3(0.825,0.632-i*0.379,-0.093)
		bar(Vector3(0.191,0.299-i*0.224,-0.111),tail,0.063,GOLD)
		for j in [-1,1]:
			block(tail+Vector3(-0.052,0.044*j,0),0.255,0.102,0.104,SILK,0.37+0.51*j)

func _crane() -> void:
	var chest := Vector3(-0.283,-0.176,0)
	var neck := Vector3(-0.442,0.561,0)
	var tip := Vector3(-0.851,0.395,0)
	var tail := Vector3(0.595,0.67,0)
	var mid := Vector3(0.125,0.173,0)
	b.profile(Vector3.ZERO,PackedVector2Array([Vector2(-0.368,-0.243),Vector2(-0.171,-0.091),
		Vector2(-0.382,0.584),Vector2(-0.522,0.558)]),0.137,WHITE)
	bar(neck,tip,0.081,GOLD)
	block(neck,0.243,0.189,0.226,WHITE,0.27,0.045)
	block(neck+Vector3(-0.028,0.085,0),0.159,0.097,0.179,BERRY,0.27)
	block(chest+Vector3(0.218,0.075,0),0.563,0.179,0.311,K.PEARL,0.28)
	bar(chest+Vector3(0.056,-0.03,-0.331),chest+Vector3(0.056,-0.03,0.331),0.106,GOLD)
	b.profile(Vector3.ZERO,PackedVector2Array([Vector2(-0.283,-0.214),Vector2(0.168,0.042),
		Vector2(tail.x,tail.y),Vector2(-0.153,0.048)]),0.108,WHITE,Vector3.ZERO,0.007)
	bar(tail,Vector3(0.149,0.048,0),0.036,GOLD,0.122)
	for s in [-1,1]:
		b.wheel(neck+Vector3(-0.052,-0.006,s*0.107),0.042,0.027,DARK)
		var wing := Vector3(0.481,0.411,s*0.893)
		var edge := Vector3(0.494,-0.073,s*0.453)
		b.surface.set_color(K.PEARL)
		b._tri(chest,wing,edge)
		b._tri(chest,edge,wing)
		b.surface.set_color(WHITE)
		b._tri(chest,mid,wing)
		b._tri(chest,wing,mid)
		bar(chest,wing,0.038,GOLD)
		bar(chest.lerp(wing,0.694),mid.lerp(wing,0.701),0.047,BERRY)
		bar(chest.lerp(wing,0.694),edge.lerp(wing,0.535),0.044,BERRY)
		bar(chest.lerp(wing,0.832),mid.lerp(wing,0.849),0.034,MINT)
		var jet := Vector3(0.041,-0.228,s*0.28)
		bead(jet,0.148,0.243,MOSS)
		bead(jet+Vector3.DOWN*0.078,0.171,0.094,GOLD)
		glow.wheel(jet+Vector3.DOWN*0.174,0.118,0.125,JADE,UP)
		glow.wheel(jet+Vector3.DOWN*0.288,0.056,0.144,K.CYAN,UP)

func _keep() -> void:
	block(Vector3.DOWN*0.597,1.294,0.217,1.031,IRON)
	block(Vector3.DOWN*0.444,1.001,0.128,0.763,GOLD)
	block(Vector3.DOWN*0.066,0.902,0.738,0.651,WINE)
	block(Vector3.UP*0.416,0.602,0.338,0.487,BERRY)
	for i in 2:
		var p := Vector3.UP*(0.236+0.377*i)
		block(p,1.261-i*0.307,0.129,0.89-i*0.221,BERRY)
		block(p+Vector3.UP*0.079,0.895-i*0.224,0.118,0.675-i*0.16,BERRY)
		for s in [-1,1]:
			var x: float = (0.565-i*0.151)*s
			block(p+Vector3(x,0.058,0),0.152,0.136,0.892-i*0.208,GOLD,s*0.66)
			glow.block(p+Vector3(0.197*s,-0.133,0.342-i*0.101),Vector3(0.137,0.144,0.056),LIGHT)
	bead(Vector3.UP*0.777,0.117,0.169,GOLD)
	for s in [-1,1]:
		var tube := Vector3(s*0.21,-0.207,0.404)
		b.wheel(tube,0.162,0.612,IRON)
		b.wheel(tube+Z*0.268,0.175,0.138,STEEL)
		b.wheel(tube+Z*0.333,0.118,0.065,DARK)
		glow.wheel(tube+Z*0.357,0.061,0.034,K.ORANGE)
		tassel(Vector3(0.591*s,0.227,0.123),0.913)

func _needle() -> void:
	ring(Vector3(0,0.521,0),0.132,0.071,GOLD)
	b.profile(Vector3.ZERO,PackedVector2Array([Vector2(0,-0.841),Vector2(0.098,0.401),Vector2(-0.098,0.401)]),0.146,LIGHT)
	var prev := Vector3(0,0.521,0.093)
	for i in range(1,31):
		var t := TAU*i/30
		var p := Vector3(0.516*sin(1.322*t),0.527-i*0.034+0.203*sin(t*1.76),0.158*cos(t*2))
		bar(prev,p,0.043,SILK)
		prev = p
	bead(prev,0.082,0.119,GOLD)
	tassel(prev+Vector3.DOWN*0.071,0.812)

func _coolant() -> void:
	for s in [-1,1]:
		var p := Vector3(s*0.34,-0.119,0)
		bead(p,0.305,1.049,BLUE)
		bead(p,0.309,0.649,MOSS)
		for t in [-1,1]:
			bead(p+Vector3.UP*t*0.364,0.341,0.113,GOLD)
			bead(p+Vector3.UP*t*0.556,0.211,0.107,STEEL)
		bead(p+Vector3.UP*0.662,0.118,0.146,BRASS)
		for j in 3:
			glow.block(p+Z*0.309,Vector3(0.412,0.057,0.061),ICE,0.012,Vector3(0,0,j*PI/3))
		glow.block(p+Vector3(0.224*s,0,0.215),Vector3(0.068,0.568,0.079),K.CYAN)
	for i in 9:
		var a := PI*i/9
		var start := Vector3(0.341*cos(a),0.571+0.228*sin(a),0)
		var end := Vector3(0.341*cos(a+PI/9),0.571+0.228*sin(a+PI/9),0)
		bar(start,end,0.131,BLUE)
