extends RefCounted
## Miniatures from the orbital bazaar. All poses face +Z. The glow and body
## share a common pivot and are framed directly from their mesh in the icon studio.
const K := preload("kit.gd")
const Chip := preload("res://battle/upgrades.gd").Id
const GOLD := Color("ffbd36")
const LIGHT := Color("ffe285")
const BRASS := Color("ac4c0d")
const BERRY := Color("f52136")
const WINE := Color("8c0925")
const IRON := Color("2b354f")
const STEEL := Color("617089")
const JADE := Color("23c686")
const MOSS := Color("126258")
const BLUE := Color("1d65cb")
const PLUM := Color("8323bc")
const WHITE := K.WHITE
const DARK := K.INK
const UP := Vector3(-PI/2,0,0)
const SIDE := Vector3(0,PI/2,0)
const Z := Vector3.BACK
var b: K
var glow := K.new()

func make(parent: Node3D,kind: int,body: K) -> void:
	b = body
	_sculpt(kind)
	# Keep a coloured albedo under a neutral edge light so multiple enamel
	# colours can share the same emissive draw call.
	var light := K.enamel.duplicate() as StandardMaterial3D
	light.emission_enabled = true
	light.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	light.emission = Color.WHITE
	light.emission_energy_multiplier = 1.45
	var face := glow.finish(parent,"Cloisonne",Vector3.ZERO,light)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _sculpt(kind: int) -> void:
	match kind:
		Chip.TOKEN: _token()
		Chip.ABACUS: _abacus()
		Chip.GOURD: _gourd()
		Chip.PARASOL: _umbrella()
		Chip.LION: _mask()
		Chip.HEART: _care()
		Chip.SKATES: _boot()
		Chip.TRIPOD: _tripod()
		Chip.SWALLOW: _kite()
		Chip.QUIVER: _quiver()
		Chip.DIE: _dice()
		Chip.DRUM: _drum()
		Chip.SPYGLASS: _scope()
		Chip.SICKLE: _crescent()
		Chip.THREAD: _thread()
		Chip.DRILL: _drill()
		Chip.FESTIVAL: _lamp()
		Chip.PENDULUM: _pendulum()

func block(at: Vector3,w: float,h: float,d: float,c: Color,roll := 0.0,cut := 0.035) -> void:
	b.block(at,Vector3(w,h,d),c,cut,Vector3(0,0,roll))

func bar(a: Vector3,to: Vector3,width: float,c: Color,depth := 0.0) -> void:
	var delta := to-a
	if is_zero_approx(delta.length_squared()):
		return
	var axis := Quaternion(Vector3.RIGHT,delta.normalized()).get_euler()
	b.block(a.lerp(to,0.5),Vector3(delta.length()+width*0.28,width,depth if depth>0 else width),c,width*0.21,axis)

func bead(at: Vector3,r: float,d: float,c: Color) -> void:
	b.wheel(at,r,d,c,UP,10)

func ring(at: Vector3,r: float,w: float,c: Color,n := 10,depth := 0.0) -> void:
	for i in n:
		var a := i*TAU/n
		block(at+Vector3(cos(a),sin(a),0)*r,2*(r+w*0.5)*tan(PI/n),w,depth if depth>0 else w,c,a+PI/2,0.009)

func tassel(at: Vector3,s := 1.0) -> void:
	block(at+Vector3.DOWN*0.075*s,0.05*s,0.16*s,0.048*s,WINE)
	bead(at+Vector3.DOWN*0.144*s,0.096*s,0.08*s,GOLD)
	for j in [-1,0,1]:
		block(at+Vector3(j*0.058,-0.31,0)*s,0.084*s,0.29*s,0.094*s,BERRY if j!=0 else WINE,0.211*j)
		glow.block(at+Vector3(j*0.062,-0.429,0.046)*s,Vector3(0.04,0.037,0.031)*s,K.ORANGE,0.008)

func _token() -> void:
	# A genuine square through-hole bounded by four bevelled quadrants.
	var at := Vector3.UP*0.09
	for i in 4:
		var angle := i*PI/2
		var shape := PackedVector2Array([Vector2(0.205,-0.205),Vector2(0.466,-0.466),Vector2(0.619,-0.313),
			Vector2(0.619,0.313),Vector2(0.466,0.466),Vector2(0.205,0.205)])
		b.profile(at,shape,0.236,GOLD,Vector3(0,0,angle),0.024)
		for s in [-1,1]:
			var dir := Vector3(cos(angle),sin(angle),0)
			block(at+dir*0.232+Z*(s*0.119),0.52,0.079,0.064,LIGHT,angle+PI/2)
			b.wheel(at+dir*0.414+Z*(s*0.116),0.073,0.058,BRASS)
			glow.wheel(at+dir*0.414+Z*(s*0.149),0.043,0.027,LIGHT)
	ring(at,0.615,0.055,LIGHT,8,0.29)
	ring(at+Vector3(0,0.771,0),0.146,0.066,BERRY)
	for s in [-1,1]:
		ring(at+Vector3(s*0.123,0.605,0.171),0.094,0.053,BERRY,6)
		tassel(at+Vector3(s*0.165,-0.6,0),0.94)
	block(at+Vector3(0,0.617,0.188),0.173,0.173,0.134,WINE,PI/4)

func _abacus() -> void:
	for s in [-1,1]:
		block(Vector3(0,0.601*s,0),1.61,0.181,0.29,MOSS)
		block(Vector3(0,0.601*s,0.12),1.61,0.116,0.078,JADE)
		block(Vector3(0.765*s,0,0),0.174,1.334,0.296,JADE)
		for t in [-1,1]:
			var edge := Vector3(0.738*s,0.569*t,0)
			block(edge,0.257,0.247,0.339,GOLD,0,0.055)
			b.wheel(edge+Z*0.176,0.048,0.052,BRASS)
	block(Vector3(0,0.171,0),1.43,0.086,0.24,MOSS)
	for i in 5:
		var x := (i-2)*0.265
		bead(Vector3(x,0,0),0.037,1.21,LIGHT)
		for j in 4:
			var y: float = (0.405 if i%2==0 else 0.317) if j==3 else -0.433+j*0.174+0.097*int(j>=i%3)
			bead(Vector3(x,y,0),0.124,0.093,GOLD)
			bead(Vector3(x,y-0.052,0),0.103,0.035,BRASS)
			glow.wheel(Vector3(x,y+0.05,0),0.096,0.027,LIGHT,UP)

func _gourd() -> void:
	for row in [[-0.615,0.35,0.119,GOLD],[-0.526,0.467,0.127,WINE],[-0.304,0.581,0.364,BERRY],
		[-0.026,0.516,0.195,BERRY],[0.086,0.382,0.118,GOLD],[0.262,0.391,0.246,BERRY],
		[0.449,0.318,0.137,BERRY],[0.539,0.175,0.116,GOLD],[0.662,0.207,0.142,BRASS],[0.725,0.19,0.067,LIGHT]]:
		bead(Vector3.UP*row[0],row[1],row[2],row[3])
	for s in [-1,1]:
		var side := Vector3(s*0.389,0,0.32)
		block(side+Vector3.DOWN*0.29,0.091,0.427,0.11,GOLD)
		bar(side+Vector3.DOWN*0.076,side+Vector3(-s*0.167,0.059,-0.063),0.091,GOLD)
		b.wheel(side+Vector3(0,-0.24,0.069),0.03,0.038,LIGHT)
	for j in 2:
		var rot := Vector3(0,0,j*PI/2)
		b.block(Vector3(0,-0.258,0.541),Vector3(0.523,0.209,0.075),GOLD,0.026,rot)
		glow.block(Vector3(0,-0.258,0.586),Vector3(0.455,0.143,0.051),Color("b6ffb5"),0.024,rot)
	b.profile(Vector3(0.468,0.495,0.014),PackedVector2Array([Vector2(-0.232,0.132),Vector2(-0.104,-0.057),
		Vector2(0.273,-0.156),Vector2(0.134,0.087),Vector2(-0.027,0.146)]),0.073,JADE)
	bar(Vector3(0.436,0.511,0.06),Vector3(0.503,0.578,0.064),0.026,MOSS)
	bar(Vector3(0.181,0.637,0.07),Vector3(0.684,0.39,0.079),0.043,MOSS)

func _umbrella() -> void:
	var peak := Vector3.UP*0.586
	for i in 12:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)
		var n := Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/12)
		var rim := d*0.862+Vector3.UP*0.152
		var end := n*0.862+Vector3.UP*0.152
		var shoulder := peak+d*0.456-Vector3.UP*0.143
		var edge := peak+n*0.456-Vector3.UP*0.143
		b.surface.set_color(BERRY if i%2 else WHITE)
		b._tri(peak,shoulder,edge)
		b._tri(shoulder,rim,end)
		b._tri(shoulder,end,edge)
		b.surface.set_color(WINE if i%2 else LIGHT)
		b._tri(peak,edge,shoulder)
		b._tri(shoulder,end,rim)
		b._tri(shoulder,edge,end)
		bar(peak,shoulder,0.035,GOLD)
		bar(shoulder,rim,0.037,GOLD)
		bar(rim,end,0.044,WINE)
		bead(rim,0.049,0.076,LIGHT)
		if i%2==0:
			bar(Vector3.UP*0.051,shoulder,0.032,BRASS)
	bead(Vector3.UP*0.044,0.068,1.194,GOLD)
	bead(Vector3.UP*0.637,0.114,0.107,BERRY)
	glow.wheel(Vector3.UP*0.057,0.145,0.137,K.CYAN,UP)
	for i in 6:
		var at := Vector3(0.13,-0.517,0)
		var a := PI+PI*i/6
		bar(at+Vector3(cos(a),sin(a),0)*0.13,at+Vector3(cos(a+PI/6),sin(a+PI/6),0)*0.13,0.107,JADE)
	block(Vector3(0.259,-0.466,0),0.119,0.153,0.122,JADE)

func _mask() -> void:
	block(Vector3.ZERO,1.366,1.031,0.708,BLUE,0,0.218)
	block(Vector3(0,-0.416,0.279),0.773,0.391,0.477,WHITE,0,0.12)
	block(Vector3(0,-0.349,0.493),0.627,0.248,0.109,WINE,0,0.069)
	block(Vector3(0,-0.093,0.557),0.316,0.157,0.231,BERRY,0,0.066)
	for s in [-1,1]:
		var eye := Vector3(0.322*s,0.093,0.354)
		b.wheel(eye,0.277,0.176,DARK)
		b.wheel(eye+Z*0.063,0.206,0.182,MOSS)
		glow.wheel(eye+Z*0.153,0.123,0.081,K.CYAN)
		b.wheel(eye+Vector3(-0.039,0.041,0.207),0.048,0.03,WHITE)
		block(Vector3(0.191*s,-0.309,0.541),0.089,0.134,0.083,LIGHT)
		bar(Vector3(0.05*s,-0.157,0.523),Vector3(0.423*s,-0.263,0.52),0.153,WHITE)
		bar(Vector3(0.423*s,-0.263,0.52),Vector3(0.557*s,-0.137,0.46),0.152,WHITE)
		bar(Vector3(0.115*s,0.218,0.509),Vector3(0.402*s,0.433,0.47),0.154,WHITE)
		ring(Vector3(0.475*s,0.284,0.467),0.109,0.106,WHITE,7)
		b.wheel(Vector3(0.588*s,0.447,-0.116),0.224,0.223,LIGHT)
		b.wheel(Vector3(0.588*s,0.447,0.011),0.154,0.151,WHITE)
		b.wheel(Vector3(0.661*s,-0.113,0.234),0.149,0.177,BERRY)
	b.wheel(Vector3(0,0.449,0.412),0.207,0.144,GOLD)
	glow.wheel(Vector3(0,0.449,0.501),0.136,0.095,K.CYAN)
	bead(Vector3.UP*0.588,0.157,0.189,BERRY)

func _care() -> void:
	var peak := Z*0.244
	var points := [Vector3(0,-0.402,0),Vector3(0.39,0.004,0),Vector3(0.378,0.233,0),
		Vector3(0.218,0.36,0),Vector3(0,0.237,0),Vector3(-0.218,0.36,0),Vector3(-0.378,0.233,0),Vector3(-0.39,0.004,0)]
	for i in points.size():
		glow.surface.set_color([Color("159e78"),JADE,Color("9dffd3"),Color("37f6b1")][i%4])
		glow._tri(peak,points[i-1],points[i])
		b.surface.set_color(JADE)
		b._tri(-peak,points[i],points[i-1])
	for s in [-1,1]:
		for t in [-1,1]:
			var elbow := Vector3(0.594*s,0.306*t,0)
			var tip := Vector3(0.315*s,0.513*t,0)
			bar(Vector3(s*0.717,0,0),elbow,0.181,STEEL,0.241)
			bar(elbow,tip,0.152,WHITE,0.233)
			b.wheel(elbow,0.125,0.281,GOLD)
			b.wheel(elbow+Z*0.151,0.062,0.041,BRASS)
			block(tip,0.177,0.143,0.243,GOLD,0.393*s*t)
		block(Vector3(0.695*s,0,0),0.24,0.289,0.336,WHITE)
		b.wheel(Vector3(0.695*s,0,0.173),0.077,0.042,GOLD)

func _boot() -> void:
	block(Vector3(-0.049,-0.135,0),1.243,0.436,0.667,BERRY,0,0.143)
	block(Vector3(0.204,0.226,0),0.668,0.861,0.681,BERRY,0,0.135)
	block(Vector3(0.204,0.643,0),0.709,0.126,0.691,WINE)
	block(Vector3(-0.055,-0.33,0),1.352,0.143,0.72,WHITE)
	block(Vector3(-0.016,-0.491,0),1.005,0.184,0.39,BRASS)
	for i in 2:
		block(Vector3(-0.074,0.155+i*0.237,0),0.314,0.108,0.724,WHITE,0.084)
		block(Vector3(0.054,0.156+i*0.237,0),0.118,0.123,0.762,GOLD)
	for s in [-1,1]:
		var at := Vector3(s*0.383-0.047,-0.552,0)
		b.wheel(at,0.26,0.566,DARK)
		for t in [-1,1]:
			var p: Vector3 = at+Z*0.293*t
			b.wheel(p,0.212,0.087,BLUE)
			b.wheel(p+Z*0.043*t,0.158,0.073,STEEL)
			glow.wheel(p+Z*0.085*t,0.108,0.054,K.CYAN)
		var wing := Vector3(0.291,0.067,0.375*s)
		for j in 3:
			bar(wing,wing+Vector3(0.421+j*0.086,0.045+j*0.247,0),0.172,[BRASS,GOLD,LIGHT][j],0.132)
		b.wheel(wing,0.158,0.195,GOLD)
		b.wheel(wing+Z*0.107*s,0.091,0.047,BRASS)

func _tripod() -> void:
	bead(Vector3.DOWN*0.118,0.192,0.393,IRON)
	bead(Vector3.DOWN*0.096,0.245,0.105,GOLD)
	for i in 3:
		var tip := Vector3(0,-0.765,-0.612).rotated(Vector3.UP,TAU*i/3)
		var leg := Vector3.DOWN*0.153
		bar(leg,tip,0.138,STEEL)
		bar(leg.lerp(tip,0.396),leg.lerp(tip,0.817),0.174,WHITE)
		block(tip,0.224,0.119,0.203,GOLD)
	block(Vector3(0,0.324,0),0.831,0.678,0.663,BLUE,0,0.108)
	block(Vector3(0,0.324,0.232),0.855,0.735,0.292,GOLD,0,0.104)
	block(Vector3(0,0.324,0.369),0.699,0.597,0.115,DARK,0,0.083)
	for i in 4:
		var d := Vector3.RIGHT.rotated(Z,i*PI/2)
		var center := Vector3(0,0.322,0.428)
		glow.block(center+d*0.179,Vector3(0.132,0.037,0.048),K.CYAN,0.012,Vector3(0,0,i*PI/2))
		b.wheel(center+Vector3(0.347*signf(d.x+d.y),0.282*signf(d.y-d.x),-0.033),0.031,0.044,BRASS)
	glow.wheel(Vector3(0,0.322,0.433),0.084,0.04,K.CYAN)
	b.wheel(Vector3(0.462,0.286,0),0.163,0.164,GOLD,SIDE)
	bead(Vector3(0.531,0.468,0),0.059,0.37,BRASS)
	glow.wheel(Vector3(0.531,0.702,0),0.078,0.161,JADE,UP)

func _kite() -> void:
	block(Vector3(0,0.193,0),0.502,0.717,0.166,MOSS,0,0.163)
	block(Vector3(0,0.311,0),0.147,0.898,0.143,LIGHT)
	for s in [-1,1]:
		var shoulder := Vector3(s*0.141,0.513,0)
		var tip := Vector3(s*0.882,0.375,0)
		var base := Vector3(s*0.552,-0.044,0)
		var inner := Vector3(s*0.101,0.004,0)
		b.surface.set_color(JADE)
		b._tri(shoulder,tip,base)
		b._tri(shoulder,base,tip)
		b.surface.set_color(Color("8edf69"))
		b._tri(shoulder,base,inner)
		b._tri(shoulder,inner,base)
		bar(shoulder,tip,0.067,GOLD)
		bar(tip,base,0.076,K.ORANGE)
		bar(base,inner,0.064,GOLD)
		bar(shoulder,base,0.034,WHITE)
		bar(Vector3.ZERO,Vector3(0.268*s,-0.259,0),0.115,JADE)
		var trail := Vector3(s*0.072,-0.123,0)
		for i in 7:
			var to := Vector3((0.108+0.027*i)*s+0.147*sin(i*0.822),-0.186-0.108*i,0.084*sin(i*0.732))
			bar(trail,to,0.084,BERRY if s<0 else GOLD,0.043)
			trail = to
	b.wheel(Vector3(0,0.249,0.116),0.247,0.201,GOLD)
	b.wheel(Vector3(0,0.249,0.187),0.19,0.166,DARK)
	glow.wheel(Vector3(0,0.249,0.26),0.113,0.128,K.CYAN)

func flower(p: Vector3) -> void:
	for i in 5:
		var a := TAU*i/5+PI/2
		var v := Vector3(cos(a),sin(a),0)
		b.wheel(p+v*0.113,0.093,0.052,GOLD)
		b.wheel(p+v*0.113+Z*0.027,0.067,0.038,BERRY)
	glow.wheel(p+Z*0.033,0.059,0.06,LIGHT)

func _quiver() -> void:
	block(Vector3(0,-0.172,0),0.79,1.008,0.522,BERRY,0,0.078)
	for s in [-1,1]:
		block(Vector3(0,-0.172+s*0.446,0),0.854,0.124,0.581,GOLD)
		block(Vector3(0.361*s,-0.172,0),0.086,0.815,0.568,WINE)
	flower(Vector3(0,-0.127,0.27))
	tassel(Vector3(0.473,0.157,0.067))
	for s in [-1,0,1]:
		var tail := Vector3(s*0.205,0.298,0)
		var tip := Vector3(s*0.337,0.833-absf(s)*0.16,0)
		bar(tail,tip,0.081,BLUE)
		block(tip,0.161,0.161,0.172,BLUE,PI/4-s*0.27)
		for t in [-1,1]:
			for i in 3:
				var at := tail.lerp(tip,0.346+0.128*i)
				bar(at,at+Vector3(t*0.095,0.096,0),0.067,WHITE)
		block(tail.lerp(tip,0.357),0.133,0.083,0.164,GOLD,-0.247*s)

func _dice() -> void:
	block(Vector3.ZERO,1.174,1.174,1.167,PLUM,0,0.152)
	for s in [-1,1]:
		for t in [-1,1]:
			for r in [-1,1]:
				var p := Vector3(s,t,r)*0.47
				block(p,0.278,0.254,0.278,K.PEARL,0,0.065)
				block(p+Vector3(s*0.116,-t*0.193,0),0.054,0.222,0.164,STEEL)
			glow.wheel(Vector3(0.225*s,0.225*t,0.601),0.119,0.055,LIGHT)
			b.wheel(Vector3(0.59*s,0.25*t,0.25*t),0.116,0.073,GOLD,SIDE)
			b.wheel(Vector3(0.216*t,0.592*s,-0.216*t),0.113,0.059,LIGHT,UP)
		bead(Vector3.UP*0.599*s,0.113,0.057,GOLD)
		for i in 3:
			b.wheel(Vector3(0.223*s,(i-1)*0.267,-0.594),0.102,0.044,GOLD)

func _drum() -> void:
	bead(Vector3.ZERO,0.644,0.551,BERRY)
	for s in [-1,1]:
		bead(Vector3.UP*0.323*s,0.601,0.148,BERRY)
		bead(Vector3.UP*0.418*s,0.608,0.08,GOLD)
		bead(Vector3.UP*0.471*s,0.546,0.064,WHITE)
		ring(Vector3(0.669*s,0.021,0),0.125,0.069,GOLD,7)
		var p := Vector3(s*0.217,0.593,0.358)
		bar(p,Vector3(s*0.28,0.543,-0.427),0.092,GOLD)
		b.wheel(p,0.112,0.171,BERRY)
	for i in 12:
		var d := Vector3.BACK.rotated(Vector3.UP,i*TAU/12)
		b.wheel(d*0.563+Vector3.UP*0.337,0.038,0.089,GOLD,Vector3(0,i*TAU/12,0))
	flower(Z*0.616)

func _scope() -> void:
	for layer in [[0.733,0.372,0.121,GOLD],[0.555,0.352,0.238,BLUE],[0.37,0.342,0.096,GOLD],
		[0.084,0.287,0.537,BLUE],[-0.168,0.318,0.098,GOLD],[-0.37,0.224,0.362,BLUE],
		[-0.529,0.242,0.095,LIGHT],[-0.677,0.185,0.228,BLUE],[-0.805,0.218,0.095,GOLD]]:
		b.wheel(Z*layer[0],layer[1],layer[2],layer[3],Vector3.ZERO,10)
	b.wheel(Z*0.789,0.291,0.075,DARK)
	b.wheel(Z*0.831,0.251,0.069,BLUE)
	glow.wheel(Z*0.868,0.171,0.042,Color("1bafff"))
	glow.wheel(Vector3(-0.093,0.097,0.896),0.076,0.034,K.CYAN)
	ring(Vector3(-0.023,-0.331,-0.164),0.098,0.056,GOLD,8)
	tassel(Vector3(-0.024,-0.386,-0.166),0.825)

func _crescent() -> void:
	var p := Vector3(0.134,-0.083,0)
	var center := Vector2(-0.181,0.109)
	for i in 11:
		var a := -0.53+i*0.29
		var r := 0.618-i*0.012
		var w := 0.297-i*0.025
		var pts := PackedVector2Array([center+Vector2.from_angle(a)*(r-w),center+Vector2.from_angle(a)*r,
			center+Vector2.from_angle(a+0.29)*(r-0.012),center+Vector2.from_angle(a+0.29)*(r-w+0.013)])
		b.profile(Vector3.ZERO,pts,0.16,JADE,Vector3.ZERO,0.005)
		var edge := PackedVector2Array([pts[1].lerp(pts[0],0.132),pts[1],pts[2],pts[2].lerp(pts[3],0.132)])
		glow.profile(Vector3.ZERO,edge,0.169,Color("8effc9"),Vector3.ZERO,0.002)
		if i in [2,3,4]:
			b.wheel(Vector3(pts[0].lerp(pts[1],0.37).x,pts[0].lerp(pts[1],0.37).y,0.081),0.035,0.034,GOLD)
	var base := Vector3(-0.523,-0.773,0)
	bar(base,p,0.169,BRASS)
	for t in [0.032,0.305,0.539,0.824,1.0]:
		var at := base.lerp(p,t)
		block(at,0.258,0.096,0.223,GOLD,-0.74)
	tassel(p+Vector3(0.074,0.043,0.011),0.944)

func _thread() -> void:
	var pink := Color("ff399c")
	for s in [-1,1]:
		var core := Vector3(s*0.56,0.155*s,0)
		bead(core,0.218,0.671,PLUM)
		for i in 8:
			bead(core+Vector3.UP*(i-3.5)*0.077,0.241,0.068,pink)
		for j in [-1,1]:
			bead(core+Vector3.UP*0.348*j,0.301,0.107,GOLD)
			bead(core+Vector3.UP*0.394*j,0.212,0.051,IRON)
			bead(core+Vector3.UP*0.406*j,0.092,0.053,LIGHT)
	var prev := Vector3(0,0,0.372)
	for i in range(1,33):
		var t := TAU*i/32
		var at := Vector3(sin(t)*0.669,sin(t*2)*0.271,0.332+0.058*cos(t))
		bar(prev,at,0.067,pink)
		prev = at
	glow.wheel(Vector3(0,0,0.421),0.091,0.059,Color("ff79b2"))

func _drill() -> void:
	b.wheel(Vector3(0,0,-0.556),0.514,0.382,IRON)
	for i in 6:
		var a := TAU*i/6
		block(Vector3(cos(a)*0.466,sin(a)*0.466,-0.549),0.165,0.208,0.445,GOLD,a)
		b.wheel(Vector3(cos(a)*0.457,sin(a)*0.457,-0.318),0.051,0.085,BRASS)
	b.wheel(Vector3(0,0,-0.314),0.428,0.221,STEEL)
	for i in 12:
		b.wheel(Vector3(0,0,-0.162+0.085*i),0.416-i*0.033,0.101,GOLD if i%3==0 else DARK,Vector3.ZERO,8)
	for j in 2:
		var last := Vector3(0.418,0,-0.222).rotated(Z,j*PI)
		for i in 22:
			var a := i*0.493+j*PI
			var p := Vector3(cos(a),sin(a),0)*(0.416-0.0183*i)+Z*(i*0.046-0.178)
			bar(last,p,0.092 if i<15 else 0.064,GOLD)
			last = p
	glow.wheel(Z*0.817,0.058,0.117,LIGHT)

func _lamp() -> void:
	ring(Vector3(0,0.647,0),0.157,0.061,GOLD,8)
	for layer in [[0.0,0.637,0.539,BERRY],[0.326,0.534,0.181,K.ORANGE],[-0.326,0.534,0.181,K.ORANGE]]:
		bead(Vector3.UP*layer[0],layer[1],layer[2],layer[3])
	for j in [-1,1]:
		bead(Vector3.UP*0.427*j,0.398,0.103,WINE)
		bead(Vector3.UP*0.501*j,0.304,0.11,GOLD)
		bead(Vector3.UP*0.559*j,0.207,0.067,DARK)
	for i in 8:
		var a := TAU*(i+0.5)/8
		var n := Vector3(cos(a),0,sin(a))
		bar(n*0.617+Vector3.DOWN*0.268,n*0.617+Vector3.UP*0.268,0.057,BRASS)
		for j in [-1,1]:
			bar(n*0.617+Vector3.UP*0.268*j,n*0.375+Vector3.UP*0.474*j,0.056,BRASS)
		glow.block(Z*0.609+Vector3(cos(a),sin(a),0)*0.153,Vector3(0.159,0.034,0.041),LIGHT,0.014,Vector3(0,0,a))
	glow.wheel(Z*0.623,0.051,0.053,WHITE)
	tassel(Vector3.DOWN*0.547,0.78)

func _pendulum() -> void:
	var form := PackedVector2Array([Vector2(-0.598,-0.609),Vector2(0.598,-0.609),Vector2(0.208,0.643),Vector2(-0.208,0.643)])
	b.profile(Vector3.ZERO,form,0.562,MOSS,Vector3.ZERO,0.041)
	for i in 7:
		block(Vector3(0,-0.34+0.128*i,0.292),0.86-i*0.086,0.058,0.04,IRON)
	for s in [-1,1]:
		block(Vector3(s*0.411,-0.669,0),0.205,0.232,0.532,BRASS)
		bar(Vector3(s*0.566,-0.574,0.281),Vector3(s*0.208,0.615,0.281),0.098,GOLD)
	block(Vector3.DOWN*0.579,1.253,0.126,0.639,GOLD)
	block(Vector3.UP*0.626,0.524,0.095,0.602,GOLD)
	bead(Vector3.UP*0.723,0.166,0.142,BRASS)
	var anchor := Vector3(0,-0.312,0.38)
	var arm := Vector3(0.339,0.371,0.38)
	bar(anchor,arm,0.087,LIGHT)
	b.wheel(anchor,0.151,0.154,GOLD)
	glow.wheel(anchor+Z*0.079,0.077,0.053,K.CYAN)
	block(arm,0.219,0.161,0.124,LIGHT,-0.489)
