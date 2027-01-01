extends "smith.gd"
## Flight decks, ceramics, a silk knot, a pendulum and an orbital array.
## +Z is the muzzle direction. Servo and Return are separate rigid assemblies.
const HEIGHT := [0.08,0.32,0.22,0.15,0.347,0.308,0.18,0.182]
const BACK := [-0.48,-0.433,-0.399,-0.544,-0.441,-0.495,-0.498,-0.376]
const SEAL := Color("162454")
const CORAL := Color("fc3437")
const TORCH := Color("ffd75b")
const SNOW := Color("f7f8ef")
const CLOUD := Color("bacded")
const PINE := Color("017869")
const SEA := Color("13babc")
const NOVA := Color("406cfa")
const ORCHID := Color("884dda")
const MAGENTA := Color("f7329b")
const PLUM := Color("42146a")
const LEAF := Color("a1de45")
const BRONZE := Color("8c4516")

static func model(f: K,rig: Node3D,kind: int) -> void:
	var a := K.new()
	var b := K.new()
	var led := K.new()
	match kind:
		Gun.KITE: _kite(f,a,b,led)
		Gun.FORT: _fort(f,a,b,led)
		Gun.MINE: _mine(f,a,b,led)
		Gun.GATE: _gate(f,a,b,led)
		Gun.CLOCK: _clock(f,a,b,led)
		Gun.DAWN: _dawn(f,a,b,led)
		Gun.LAMP: _lamp(f,a,b,led)
		Gun.LOOM: _loom(f,a,b,led)
	if kind in [Gun.GATE,Gun.CLOCK]:
		var material := ShaderMaterial.new()
		material.shader = preload("hourglass.gdshader")
		material.set_shader_parameter("gate",kind==Gun.GATE)
		var lens := K.new()
		if kind==Gun.GATE:
			lens.wheel(Vector3(0,0.186,-0.086),0.329,0.06,NOVA,Vector3.ZERO,14)
		else:
			for j: int in [-1,1]:
				for k in 9:
					var p := Vector3.UP*(0.019+k*0.031)*j
					lens.wheel(p,0.051+0.023*k,0.036,ORCHID,TOP,14)
		lens.finish(rig,"Glass",Vector3.ZERO,material)
	a.finish(rig,"Servo")
	b.finish(rig,"Return")
	glow(led,rig,Build.TONES[kind] if kind!=Gun.KITE else MINT)

static func _kite(f: K,left: K,right: K,led: K) -> void:
	f.block(Vector3(0,-0.209,-0.121),Vector3(0.735,0.19,1.282),RED,0.061)
	f.block(Vector3(0,-0.104,-0.121),Vector3(0.69,0.085,1.249),IRON,0.029)
	for s: int in [-1,1]:
		f.block(Vector3(s*0.327,-0.064,-0.126),Vector3(0.068,0.106,1.235),GOLD,0.016)
		for j in 3:
			f.tile(Vector3(s*0.367,-0.192,0.291-0.17*j),Vector3(0.106,0.101,0.024),
				Color(MINT,0.42) if j==0 else CREAM,Vector3(0,s*PI/2,0.227*s))
		for i in 6:
			f.block(Vector3(s*0.244,-0.049,-0.661+i*0.19),Vector3(0.048,0.022,0.106),CREAM,0.009)
		led.block(Vector3(s*0.29,-0.19,0.512),Vector3(0.106,0.093,0.054),SNOW,0.012)
	f.wheel(Vector3(0,0,-0.097),0.136,0.246,BRASS,TOP)
	f.block(Vector3(0,0.113,0.173),Vector3(0.328,0.241,0.97),SNOW,0.103)
	f.block(Vector3(0,0.208,0.112),Vector3(0.364,0.195,0.98),RED,0.093)
	f.block(Vector3(0,0.28,0.033),Vector3(0.274,0.127,0.917),HOT,0.054)
	f.block(Vector3(0,0.145,0.532),Vector3(0.303,0.138,0.277),INK,0.057)
	tip(f,Vector3(0,0.123,0.649),0.127,0.257,0.097,GOLD)
	for s: int in [-1,1]:
		led.block(Vector3(s*0.138,0.16,0.571),Vector3(0.058,0.067,0.127),MINT,0.012,Vector3(-0.211,0,0))
		var wing := left if s<0 else right
		var root := Vector3(s*0.095,0.197,0.365)
		var outer := Vector3(s*0.914,0.313,-0.519)
		band(wing,root,outer,0.167,0.109,CORAL)
		band(wing,root+Vector3(0,0.021,0.062),outer+Vector3(0,0.024,0.056),0.052,0.055,GOLD)
		for j in 5:
			var p := root.lerp(outer,0.15+j*0.151)
			var q := p+Vector3(-0.029*s,0.001,-0.629+j*0.086)
			band(wing,p,q,0.141,0.096,PINE if j%2 else SEA)
			band(wing,q,q+Vector3(0,0,-0.088),0.143,0.107,HOT)
			if j in [1,2,3]:
				wing.block(p+Vector3(0,0.052,-0.184),Vector3(0.101,0.029,0.098),CREAM,0.014,Vector3(0,0.785,0))
		band(wing,Vector3(0,0.213,-0.17),Vector3(s*0.272,0.357,-0.813),0.129,0.089,HOT)
		band(wing,Vector3(s*0.211,0.351,-0.68),Vector3(s*0.327,0.421,-0.976),0.079,0.086,CREAM)

static func _eaves(f: K,y: float,span: float) -> void:
	var base := Vector3(0,y,-0.043)
	for i in 3:
		var size := span*(1.0-i*0.158)
		f.block(base+Vector3.UP*i*0.059,Vector3(size,0.082,size),PINE if i%2==0 else JADE,0.035)
	for i in 4:
		var axis := Basis(Vector3.UP,PI*0.5*i)
		var edge := base+axis.z*(span*0.47)
		band(f,edge-axis.x*(span*0.45),edge+axis.x*(span*0.45),0.048,0.056,GOLD)
		var corner := edge+axis.x*(span*0.438)
		band(f,corner,corner+(axis.z+axis.x)*0.026+Vector3.UP*0.106,0.066,0.063,GOLD)
		for j in range(-2,3):
			var p := edge+axis.x*(span*0.151*j)+Vector3.UP*0.033
			band(f,p,p.lerp(base,0.35)+Vector3.UP*0.156,0.059,0.032,SEA if j%2 else JADE)

static func _fort(f: K,barrel: K,spire: K,led: K) -> void:
	f.block(Vector3(0,0.04,-0.034),Vector3(0.689,0.589,0.711),RED,0.062)
	f.block(Vector3(0,-0.211,-0.034),Vector3(0.799,0.109,0.794),BRASS,0.041)
	for j in 3:
		var out := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/3+PI*0.5)
		var shoe := out*0.654-Vector3.UP*0.409
		band(f,out*0.303-Vector3.UP*0.152,shoe,0.141,0.146,INK)
		f.wheel(shoe,0.121,0.136,GOLD,TOP,6)
		f.collar(shoe+Vector3.UP*0.062,0.123,0.086,0.044,RED,TOP,6)
		f.wheel(shoe-Vector3.UP*0.067,0.084,0.068,RED,TOP,6)
	_eaves(f,0.177,0.978)
	f.block(Vector3(0,0.39,-0.043),Vector3(0.584,0.241,0.589),RED,0.039)
	for j in 4:
		var axis := Basis(Vector3.UP,PI*0.5*j)
		var front := axis.z*0.296+Vector3(0,0.411,-0.043)
		for k: int in [-1,0,1]:
			var at := front+axis.x*0.113*k
			led.block(at,Vector3(0.089,0.126,0.032),TORCH,0.011,axis.get_euler())
		var panel := axis.z*0.348+Vector3(0,0,-0.034)
		if j!=0:
			f.block(panel,Vector3(0.293,0.298,0.026),BRONZE,0.013,axis.get_euler())
			for jx in range(-1,2):
				led.block(panel+axis.x*0.078*jx+axis.z*0.022,Vector3(0.053,0.142,0.039),TORCH,0.009,axis.get_euler())
		for side: int in [-1,1]:
			f.block(panel+axis.x*side*0.293,Vector3(0.063,0.359,0.069),HOT,0.015)
		var p := Vector3(0,0,-0.043)+(axis.x+axis.z)*0.436
		f.wheel(p+Vector3.UP*0.039,0.072,0.163,HOT,TOP,8)
		f.wheel(p-Vector3.UP*0.041,0.044,0.067,GOLD,TOP,8)
	_eaves(f,0.509,0.838)
	spire.wheel(Vector3(0,0.704,-0.032),0.113,0.108,BRASS,TOP)
	ring(spire,Vector3(0,0.79,-0.034),0.128,0.033,0.052,GOLD)
	spire.wheel(Vector3(0,0.798,-0.034),0.059,0.063,TORCH,Vector3.ZERO,4)
	for s: int in [-1,1]:
		var p := Vector3(s*0.147,-0.038,0.531)
		barrel.wheel(p,0.091,0.596,IRON)
		barrel.wheel(p+Vector3.BACK*0.132,0.11,0.08,GOLD)
		socket(barrel,p+Vector3.BACK*0.276,0.1,INK)

static func _mine(f: K,bomb: K,cord: K,led: K) -> void:
	for s: int in [-1,1]:
		f.block(Vector3(0.327*s,-0.247,0),Vector3(0.181,0.292,1.041),BRONZE,0.059)
		for i in 3:
			var p := Vector3(s*0.437,-0.249,0.313*(i-1))
			f.wheel(p,0.158,0.126,INK,SIDE)
			f.wheel(p+Vector3(s*0.063,0,0),0.091,0.058,GOLD,SIDE,6)
			f.tile(p+Vector3(s*0.098,0,0),Vector3(0.097,0.039,0.018),INK,Vector3(0,s*PI/2,0.61*s))
		for i in 8:
			f.block(Vector3(s*0.344,-0.104,-0.439+0.123*i),Vector3(0.221,0.123,0.097),K.ORANGE,0.017)
	f.wheel(Vector3(0,0.02,0),0.516,0.36,HOT,TOP,10)
	f.wheel(Vector3(0,0.184,0),0.453,0.141,RED,TOP,10)
	f.wheel(Vector3(0,-0.156,0),0.421,0.134,RED,TOP,10)
	socket(f,Vector3(0,0.026,0.527),0.174,GOLD)
	led.wheel(Vector3(0,0.026,0.582),0.073,0.025,TORCH,Vector3.ZERO,4)
	ring(f,Vector3(0,0.207,0),0.431,0.064,0.084,GOLD,TOP)
	for i in 10:
		var v := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/10)
		band(f,v*0.341+Vector3.UP*0.241,v*0.418+Vector3.UP*(0.317+0.04*(i%2)),0.247,0.108,RED if i%2 else CORAL)
		var sp := Vector3.UP*0.498+v*0.27
		band(bomb,sp,sp+v*0.103,0.085,0.083,BRASS)
		band(bomb,sp+v*0.071,sp+v*0.145,0.062,0.062,GOLD)
	gem(bomb,Vector3.UP*0.463,0.291,INK,TOP)
	bomb.wheel(Vector3.UP*0.746,0.08,0.089,GOLD,TOP)
	for s in [-1,1]:
		ring(cord,Vector3(s*0.097,0.243,0.491),0.081,0.033,0.041,GOLD,Vector3(0,s*0.395,0),7)
		band(cord,Vector3(0,0.223,0.51),Vector3(0.208*s,0.092,0.524),0.044,0.041,CREAM)
	cord.wheel(Vector3(0,0.233,0.519),0.076,0.077,JADE)

static func _gate(f: K,left: K,right: K,led: K) -> void:
	var tile := Vector3(0,-0.261,0.017)
	f.block(tile,Vector3(1.346,0.137,0.781),SEAL,0.046)
	for j in 3:
		for k in 5:
			f.block(tile+Vector3((k-2)*0.24,0.091,(j-1)*0.248),Vector3(0.231,0.072,0.236),CLOUD if (j+k)%2 else SNOW,0.012)
	for s: int in [-1,1]:
		var side := left if s<0 else right
		var foot := Vector3(s*0.529,-0.136,-0.139)
		side.block(foot,Vector3(0.224,0.159,0.23),INK,0.016)
		side.block(foot+Vector3.UP*0.377,Vector3(0.168,0.678,0.179),SNOW,0.012)
		for y in [0.084,0.589]:
			side.block(foot+Vector3.UP*y,Vector3(0.208,0.076,0.215),BRASS,0.012)
		side.block(foot+Vector3.UP*0.418,Vector3(0.201,0.219,0.211),NAVY,0.029)
		side.wheel(foot+Vector3(0,0.418,0.121),0.089,0.034,GOLD,Vector3.ZERO,4)
		side.tile(foot+Vector3(0,0.418,0.143),Vector3(0.066,0.066,0.027),HOT,Vector3(0,0,PI/4))
		var eave := foot+Vector3(-s*0.224,0.723,0)
		side.block(eave,Vector3(0.827,0.117,0.211),HOT,0.014,Vector3(0,0,-s*0.106))
		side.block(eave+Vector3.UP*0.061,Vector3(0.901,0.102,0.261),SEAL,0.026,Vector3(0,0,-s*0.106))
		side.block(foot+Vector3(s*0.143,0.77,0),Vector3(0.172,0.144,0.299),NAVY,0.034)
		var lantern := foot+Vector3(s*0.176,0.457,0)
		side.block(lantern,Vector3(0.124,0.186,0.132),TORCH,0.022)
		side.tile(lantern+Vector3.BACK*0.069,Vector3(0.079,0.13,0.022),CREAM)
		side.tile(lantern+Vector3.DOWN*0.167,Vector3(0.057,0.116,0.047),HOT)
		side.wheel(lantern+Vector3.UP*0.121,0.064,0.118,BRASS,TOP)
		side.wheel(lantern-Vector3.UP*0.112,0.066,0.045,GOLD,TOP)
		var pier := tile+Vector3(s*0.538,0.149,0.296)
		f.block(pier,Vector3(0.138,0.251,0.137),SNOW,0.014)
		f.block(pier+Vector3.UP*0.141,Vector3(0.156,0.07,0.165),GOLD,0.018)
	ring(f,Vector3(0,0.186,-0.136),0.343,0.065,0.132,SEAL,Vector3.ZERO,14)
	ring(led,Vector3(0,0.186,-0.036),0.31,0.021,0.043,SEA,Vector3.ZERO,12)
	led.wheel(Vector3(0,0.186,-0.048),0.044,0.049,NOVA)

static func _clock(f: K,gear: K,hand: K,led: K) -> void:
	for s: int in [-1,1]:
		var rim := Vector3(s*0.429,0,0)
		ring(f,rim,0.441,0.111,0.131,PINE,SIDE,16)
		ring(f,rim+Vector3.RIGHT*0.072*s,0.438,0.048,0.041,GOLD,SIDE,16)
		gear.wheel(rim,0.336,0.162,NAVY,SIDE,12)
		ring(gear,rim+Vector3.RIGHT*0.083*s,0.277,0.047,0.066,BRASS,SIDE,12)
		gear.wheel(rim+Vector3.RIGHT*0.121*s,0.091,0.056,GOLD,SIDE)
		gear.collar(rim+Vector3.RIGHT*0.11*s,0.173,0.123,0.047,PINE,SIDE,12)
		for i in 12:
			var rot := Basis(Vector3.RIGHT,i*TAU/12)
			gear.block(rim+rot.y*0.513,Vector3(0.198,0.108,0.112),GOLD,0.017,rot.get_euler())
			gear.block(rim+rot.y*0.236+Vector3.RIGHT*s*0.107,Vector3(0.037,0.082,0.038),CREAM,0.008,rot.get_euler())
		band(hand,rim+Vector3.RIGHT*0.158*s,rim+Vector3.RIGHT*0.158*s+Vector3.UP*0.24,0.047,0.047,CORAL)
		hand.wheel(rim+Vector3.RIGHT*0.189*s,0.057,0.036,SNOW,SIDE)
		var p := Vector3.UP*0.346*s
		f.wheel(p,0.308,0.078,GOLD,TOP,12)
		ring(f,Vector3.UP*0.258*s,0.257,0.025,0.034,ORCHID,TOP,12)
		led.wheel(Vector3.UP*0.353*s,0.125,0.044,SNOW,TOP,10)
	led.wheel(Vector3.ZERO,0.028,0.413,SNOW,TOP)
	band(f,Vector3(-0.492,0.371,-0.232),Vector3(0.492,0.371,-0.232),0.071,0.077,GOLD)
	band(f,Vector3(-0.481,-0.371,-0.219),Vector3(0.481,-0.371,-0.219),0.127,0.095,PINE)

static func _dawn(f: K,left: K,right: K,led: K) -> void:
	casing(f,SNOW,0.292,0.26,-0.159,0.916)
	f.wheel(Vector3(0,0.259,-0.209),0.246,0.081,BRASS,TOP,10)
	gem(f,Vector3(0,0.283,-0.209),0.219,NOVA,TOP)
	ring(f,Vector3(0,0.329,-0.212),0.197,0.028,0.034,GOLD,TOP,10)
	for s: int in [-1,1]:
		var wing := left if s<0 else right
		f.wheel(Vector3(0.411*s,0.035,-0.115),0.066,0.341,BRASS,SIDE)
		var p := Vector3(0.786*s,0.034,-0.135)
		wing.block(p,Vector3(0.548,0.071,0.856),GOLD,0.016)
		for i in 3:
			for j in 5:
				var at := p+Vector3((i-1)*0.166,0.039,(j-2)*0.159)
				wing.block(at,Vector3(0.154,0.033,0.149),NOVA if (i+j)%3 else NAVY,0.005)
				wing.block(at+Vector3.UP*0.018,Vector3(0.136,0.009,0.009),CLOUD,0.001)
		wing.block(p+Vector3.DOWN*0.039,Vector3(0.489,0.041,0.807),SEAL,0.021)
		for end in [-1,1]:
			wing.tile(p+Vector3(0.264*s,0.047,0.349*end),Vector3(0.074,0.128,0.061),GOLD,TOP)
	for i in 4:
		var at := Vector3.BACK*(0.34+i*0.067)
		var r := 0.193+0.071*i
		ring(f,at,r,0.092,0.092,GOLD if i==3 else CLOUD,Vector3.ZERO,12)
		ring(f,at+Vector3.BACK*0.039,r-0.013,0.078,0.066,SNOW,Vector3.ZERO,12)
	f.wheel(Vector3.BACK*0.57,0.057,0.585,SEAL)
	f.wheel(Vector3.BACK*0.844,0.081,0.083,BRASS)
	led.wheel(Vector3.BACK*0.89,0.064,0.034,CORAL)

static func _lamp(f: K,left: K,right: K,led: K) -> void:
	gem(f,Vector3(0,0.02,-0.254),0.298,INK)
	var glass := Vector3(0,0,0.139)
	f.wheel(glass,0.326,0.427,TORCH,TOP,10)
	for j in [-1,1]:
		f.wheel(glass+Vector3.UP*0.247*j,0.248,0.104,K.ORANGE,TOP,10)
		f.wheel(glass+Vector3.UP*0.314*j,0.192,0.081,BRONZE,TOP)
		ring(f,glass+Vector3.UP*0.199*j,0.309,0.042,0.045,GOLD,TOP)
	for j in 10:
		var axis := Basis(Vector3.UP,j*TAU/10.0)
		var at := glass+axis.x*0.312
		f.block(at,Vector3(0.028,0.428,0.044),BRONZE,0.006,axis.get_euler())
		led.block(glass+axis.x*0.319+axis.z*0.089,Vector3(0.027,0.18,0.061),SNOW,0.006,axis.get_euler())
	for s: int in [-1,1]:
		var wing := left if s<0 else right
		var root := Vector3(0.124*s,0.134,-0.156)
		for j in 2:
			var out := root+Vector3(s*(0.94-0.23*j),0.119-0.077*j,0.283-0.879*j)
			var mid := root.lerp(out,0.57)
			var tangent := root.direction_to(out).cross(Vector3.UP)
			band(wing,root,out,0.248,0.065,PINE if j else JADE)
			for u: int in [-1,1]:
				var p := mid+tangent*(0.181*u)
				band(wing,root,p,0.051,0.078,GOLD)
				band(wing,p,out,0.051,0.081,GOLD)
				for d in [0.26,0.58]:
					band(wing,root.lerp(out,d),p,0.021,0.076,MINT)
			wing.wheel(mid+Vector3.UP*0.048,0.082,0.048,CREAM,TOP,5)
			wing.wheel(mid+Vector3.UP*0.078,0.038,0.031,GOLD,TOP,5)
			wing.tile(out+Vector3.UP*0.033,Vector3(0.112,0.136,0.054),CREAM,Vector3(-PI/2,0.301*s,0))
		var eye := Vector3(0.133*s,0.354,0.204)
		f.wheel(eye,0.083,0.097,INK)
		led.wheel(eye+Vector3.BACK*0.048,0.052,0.029,SNOW)
		var antenna := Vector3(s*0.254,0.637,0.016)
		band(f,eye,antenna,0.032,0.034,BRASS)
		led.wheel(antenna,0.063,0.082,TORCH)
	f.wheel(Vector3(0,0.333,0.163),0.167,0.176,INK,TOP,8)

static func _loom(f: K,drum: K,shuttle: K,led: K) -> void:
	var point := Vector3(0,-0.086,0.76)
	var back := Vector3(0,0.008,-0.558)
	f.block(back,Vector3(1.183,0.227,0.257),PLUM,0.041)
	f.block(Vector3(0,-0.194,-0.068),Vector3(0.428,0.152,0.711),ORCHID,0.034)
	for s: int in [-1,1]:
		var vertex := back+Vector3(s*0.61,0,0)
		band(f,vertex,point,0.171,0.144,ORCHID)
		band(f,vertex+Vector3.UP*0.084,point+Vector3.UP*0.084,0.049,0.044,GOLD)
		hub(f,vertex,s,0.159)
		band(f,vertex,vertex+Vector3(s*0.073,0,-0.245),0.124,0.116,CREAM)
		tip(f,vertex+Vector3(s*0.073,0,-0.228),0.077,0.183,0.084,SNOW,Vector3(0,PI,0))
		band(f,vertex,vertex+Vector3.UP*0.322,0.121,0.089,BRASS)
		var jewel := vertex+Vector3.UP*0.333
		gem(f,jewel,0.103,MAGENTA)
		f.collar(jewel-Vector3.UP*0.052,0.116,0.077,0.063,GOLD,TOP)
	drum.wheel(Vector3.ZERO,0.123,1.261,GOLD,SIDE)
	for j in 7:
		var at := Vector3((j-3)*0.142,0,0)
		drum.wheel(at,0.136,0.121,MAGENTA if j%2==0 else PLUM,SIDE)
		for k: int in [-1,1]:
			drum.wheel(at+Vector3.RIGHT*0.044*k,0.144,0.019,CREAM,SIDE)
		band(led,at+Vector3(0,0.334,-0.442),point+Vector3(0,0.163,-0.094),0.018,0.023,MAGENTA)
	shuttle.block(Vector3.ZERO,Vector3(0.423,0.086,0.079),CREAM,0.024)
	shuttle.wheel(Vector3.UP*0.054,0.083,0.056,ORCHID,TOP,6)
	f.wheel(point+Vector3.FORWARD*0.027,0.121,0.274,GOLD,Vector3.ZERO,6)
	tip(f,point+Vector3.BACK*0.069,0.111,0.173,0.083,SNOW)

static func fins(f: K,light: K,kind: int,s: int,p: Vector3,edge: Vector3,tint: Color) -> void:
	var along := p+edge*0.241
	var outer := along+Vector3(0.108*s,0.039,-0.203)
	match kind:
		Gun.KITE:
			band(f,p,outer,0.108,0.139,RED)
			tip(light,outer,0.061,0.241,0.061,tint,Vector3(0,PI-s*0.466,0))
		Gun.FORT:
			var flag := Vector3(s*0.042,0.328,0)
			band(f,p,p+flag,0.056,0.049,HOT)
			f.block(p+flag,Vector3(0.111,0.091,0.196),PINE,0.024)
			light.wheel(p+flag+Vector3.UP*0.069,0.046,0.041,tint,TOP)
		Gun.MINE:
			ring(f,along,0.109,0.049,0.061,GOLD,Vector3(0,-0.393*s,0))
			light.wheel(along,0.049,0.049,tint,Vector3.ZERO,4)
		Gun.GATE:
			band(f,p,outer,0.077,0.062,SEAL)
			light.block(outer,Vector3(0.091,0.132,0.071),tint,0.016)
		Gun.CLOCK:
			ring(f,along,0.128,0.038,0.047,BRASS,Vector3(0,-0.624*s,0))
			light.block(along,Vector3(0.034,0.164,0.046),tint,0.007,Vector3(0,0,0.385*s))
		Gun.DAWN:
			f.wheel(outer,0.104,0.323,SNOW)
			light.wheel(outer+Vector3.BACK*0.167,0.063,0.023,tint)
		Gun.LAMP:
			band(f,p,along,0.073,0.081,PINE)
			gem(light,along,0.074,tint)
		Gun.LOOM:
			band(f,p,outer,0.076,0.093,PLUM)
			light.wheel(outer,0.083,0.176,tint,SIDE)

static func pose(kind: int,a: Node3D,b: Node3D,led: Node3D,t: float,hit: float,fill: float) -> void:
	match kind:
		Gun.KITE:
			var flap := sin(t*8.61)*0.116+0.167*fill-0.47*hit
			a.rotation.z = -flap
			b.rotation.z = flap
			a.rotation.x = 0.091*sin(t*8.61-1.23)+0.084*hit
			b.rotation.x = a.rotation.x
			a.position.z = -0.056*hit
			b.position.z = a.position.z
		Gun.FORT:
			a.position.z = 0.036*fill-0.246*hit
			b.rotation.y = t*1.86
			b.position.y = 0.037*fill-0.078*hit
		Gun.MINE:
			a.rotation.y = t*1.133
			a.position.y = 0.026*sin(t*6.0)+0.091*fill+0.258*hit
			a.scale = Vector3.ONE*(1.0-0.464*hit)
			b.rotation.z = sin(t*5.57)*0.08+0.259*hit
		Gun.GATE:
			a.position.x = -0.045*fill-0.146*hit
			b.position.x = -a.position.x
			led.position = Vector3.UP*0.186
			led.rotation.z = t*2.46+hit*0.61
			led.scale = Vector3.ONE*(0.88+0.13*fill+0.17*hit)
			led.position -= led.basis.y*0.186
		Gun.CLOCK:
			a.rotation.x = t*0.626+hit*0.66
			b.rotation.x = -t*3.7+5.21*hit
			led.position.y = sin(t*13.4)*0.057
		Gun.DAWN:
			var swivel := sin(t*3.4)*0.123+0.26*hit-0.109*fill
			a.rotation.z = -swivel
			b.rotation.z = swivel
			a.position.y = -sin(swivel)*0.52
			b.position.y = a.position.y
			led.position.z = hit*0.096
		Gun.LAMP:
			var beat := 0.385*cos(t*15.64)+0.172*fill-0.212*hit
			a.rotation.z = -beat
			b.rotation.z = beat
			a.rotation.y = 0.073*sin(t*15.64-0.417)+0.182*hit
			b.rotation.y = -a.rotation.y
			led.scale = Vector3.ONE*(1.0+0.021*fill+sin(t*6.31)*0.01)
		Gun.LOOM:
			a.position = Vector3(0,0.301,-0.543)
			a.rotation.x = -t*2.133-0.917*hit
			var slide := sin(t*5.7)*0.24-0.398*hit
			b.position = Vector3(0.086*cos(t*7.76),0.232-0.199*slide,0.051+slide)
			led.position.y = 0.019*hit
