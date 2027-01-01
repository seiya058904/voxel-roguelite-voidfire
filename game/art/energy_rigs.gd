extends "smith.gd"
## A second tier of hand-built mechanisms, with nested halos and moving glass.
const HEIGHT := [0.381,0.343,0.348,0.36,0.32,0.446,0.334,0.256]
const BACK := [-0.486,-0.36,-0.465,-0.38,-0.57,-0.519,-0.43,-0.52]
const PEONY := Color("ff75bd")
const NIGHT := Color("24225e")
const LAPIS := Color("2560ce")
const VIOLET := Color("7046d5")
const FROST := Color("6be0ff")
const CYAN := Color("04a7b6")
const FEATHER := Color("e6faff")
const LEAF := Color("8fc633")

static func model(f: K,rig: Node3D,kind: int) -> void:
	var a := K.new()
	var b := K.new()
	var led := K.new()
	match kind:
		Gun.DRAGON: _dragon(f,a,b,led)
		Gun.PRISM: _prism(f,a,b,led)
		Gun.THUNDER: _thunder(f,a,b,led)
		Gun.SPIRE: _spire(f,a,b,led)
		Gun.GONG: _gong(f,a,b,led)
		Gun.DEW: _dew(f,b,led)
		Gun.SOLAR: _solar(f,a,b,led)
		Gun.AEGIS: _aegis(f,a,b,led)
	if kind==Gun.PRISM or kind==Gun.DEW:
		var lens := ShaderMaterial.new()
		lens.shader = preload("energy_core.gdshader")
		if kind==Gun.DEW:
			lens.set_shader_parameter("flask",true)
			var tank := MeshInstance3D.new()
			tank.name = "Servo"
			tank.material_override = lens
			var globe := SphereMesh.new()
			globe.radius = 0.407
			globe.height = 0.766
			globe.radial_segments = 16
			globe.rings = 10
			tank.mesh = globe
			rig.add_child(tank)
		else:
			a.finish(rig,"Servo",Vector3.ZERO,lens)
	else:
		a.finish(rig,"Servo")
	b.finish(rig,"Return")
	glow(led,rig,Build.TONES[kind] if kind!=Gun.DRAGON else Color("ff940a"))

static func _dragon(f: K,jaw: K,whisker: K,led: K) -> void:
	casing(f,NAVY,0.277,0.278,-0.426,0.681)
	for j in 3:
		f.wheel(Vector3(0,0,-0.286-j*0.164),0.329,0.083,BRASS if j==1 else GOLD)
	# Lower jaw pivots through the two cheek bearings.
	f.block(Vector3(0,0.081,0.133),Vector3(0.653,0.493,0.733),RED,0.116)
	f.block(Vector3(0,0.209,0.136),Vector3(0.578,0.351,0.605),HOT,0.109)
	f.block(Vector3(0,0.121,0.593),Vector3(0.551,0.234,0.496),HOT,0.063)
	f.block(Vector3(0,0.069,0.753),Vector3(0.621,0.118,0.224),GOLD,0.036)
	f.block(Vector3(0,0.228,0.726),Vector3(0.463,0.192,0.244),RED,0.064)
	f.wheel(Vector3(0,-0.038,0.338),0.214,0.169,INK)
	led.wheel(Vector3(0,-0.052,0.421),0.132,0.063,K.ORANGE)
	for j in 4:
		f.block(Vector3(0,0.356+0.017*j,-0.131+j*0.143),Vector3(0.182,0.093,0.148),RED if j%2 else GOLD,0.029,Vector3(-0.35,0,0))
	jaw.block(Vector3(0,-0.099,0.424),Vector3(0.514,0.143,0.776),RED,0.042)
	jaw.block(Vector3(0,-0.026,0.479),Vector3(0.533,0.069,0.699),GOLD,0.028)
	jaw.block(Vector3(0,0.008,0.418),Vector3(0.382,0.052,0.686),HOT,0.026)
	for s: int in [-1,1]:
		var ear := Vector3(0.241*s,0.32,0.004)
		var horn := ear+Vector3(s*0.082,0.293,-0.236)
		band(f,ear,horn,0.124,0.125,CREAM)
		band(f,horn,horn+Vector3(0.027*s,0.145,-0.285),0.083,0.088,FEATHER)
		band(f,horn+Vector3(0,-0.073,0.062),horn+Vector3(0.039*s,0.165,0.095),0.076,0.079,FEATHER)
		hub(f,Vector3(0.321*s,-0.039,0.013),s,0.123)
		var eye := Vector3(s*0.275,0.239,0.379)
		f.wheel(eye,0.12,0.101,INK,SIDE)
		f.wheel(eye+Vector3.RIGHT*s*0.049,0.119,0.047,INK,SIDE)
		f.wheel(eye+Vector3.RIGHT*s*0.065,0.084,0.053,MINT,SIDE)
		for i in 3:
			var scale_at := Vector3(s*0.334,0.118+0.036*i,0.178-i*0.098)
			f.block(scale_at,Vector3(0.064,0.138,0.11),HOT,0.017,Vector3(-0.412,0,0))
			f.block(scale_at+Vector3(0.026*s,0.051,0.015),Vector3(0.049,0.045,0.087),BRASS,0.012,Vector3(-0.412,0,0))
		f.wheel(eye+Vector3.RIGHT*s*0.091,0.047,0.023,FEATHER,SIDE)
		band(f,eye+Vector3(s*0.029,0.074,-0.218),eye+Vector3(s*0.057,0.131,-0.043),0.132,0.103,GOLD)
		band(f,eye+Vector3(0.053*s,0.131,-0.043),eye+Vector3(0.044*s,0.033,0.137),0.11,0.089,GOLD)
		f.block(Vector3(0.139*s,0.298,0.741),Vector3(0.084,0.081,0.109),INK,0.026)
		f.tile(Vector3(0.139*s,0.339,0.741),Vector3(0.046,0.069,0.023),
			Color(K.ORANGE,0.42),Vector3(-PI/2,s*0.247,0))
		f.collar(ear,0.107,0.063,0.104,BRASS,Vector3(-0.86,0,-s*0.174))
		for i in 3:
			f.block(Vector3(s*0.221,0.014,0.797-i*0.128),Vector3(0.069,0.193-i*0.023,0.071),CREAM,0.028,Vector3(-0.18,0,s*0.146))
			jaw.block(Vector3(s*0.226,0.061,0.743-i*0.123),Vector3(0.067,0.139-i*0.017,0.067),K.WHITE,0.022)
		var last := Vector3(s*0.271,0.064,0.746)
		for j in 6:
			var to := Vector3(s*(0.356+j*0.066),0.073+sin(j*1.29)*0.119,0.734-0.058*j)
			band(whisker,last,to,0.037,0.041,GOLD)
			last = to
		whisker.wheel(last,0.043,0.063,CREAM)

static func _prism(f: K,glass: K,frame: K,led: K) -> void:
	casing(f,FEATHER,0.233,0.24,-0.359,0.683)
	f.wheel(Vector3(0,0,-0.154),0.299,0.347,NIGHT,Vector3.ZERO,6)
	for i in 3:
		var arm := Vector3.UP.rotated(Vector3.BACK,i*TAU/3)
		var other := Vector3.UP.rotated(Vector3.BACK,(i+1)*TAU/3)
		var end := arm*0.598+Vector3.BACK*0.253
		var start := other*0.598+Vector3.BACK*0.253
		frame.collar(end+Vector3.BACK*0.052,0.106,0.066,0.069,BRASS,Vector3.ZERO,6)
		frame.wheel(end+Vector3.BACK*0.074,0.062,0.042,VIOLET,Vector3.ZERO,6)
		for j: float in [0.0,0.332]:
			var shift := Vector3.FORWARD*j
			band(frame,start+shift,end+shift,0.124,0.115,GOLD if j==0 else NIGHT)
			band(frame,start+shift+Vector3.BACK*0.061,end+shift+Vector3.BACK*0.061,0.047,0.047,CREAM)
		band(frame,end-Vector3.BACK*0.296,end,0.174,0.174,PEONY)
		band(f,arm*0.142+Vector3.FORWARD*0.286,arm*0.521+Vector3.FORWARD*0.106,0.128,0.144,FEATHER)
		frame.wheel(end,0.132,0.264,BRASS)
		frame.wheel(end+Vector3.BACK*0.097,0.113,0.151,NIGHT)
		led.wheel(end+Vector3.BACK*0.172,0.081,0.063,PEONY)
	# Six bright faces share three apex vertices. Colour follows the view.
	var front := Vector3.BACK*0.532
	var rear := Vector3.FORWARD*0.107
	for i in 3:
		var a := Vector3.UP.rotated(Vector3.BACK,i*TAU/3)*0.491+Vector3.BACK*0.215
		var b := a.rotated(Vector3.BACK,TAU/3)
		glass.surface.set_color(K.WHITE)
		glass._tri(front,a,b)
		glass._tri(rear,b,a)

static func _thunder(f: K,needle: K,contacts: K,led: K) -> void:
	casing(f,NIGHT,0.296,0.313,-0.373,0.693)
	f.wheel(Vector3(0,0,0.089),0.283,0.378,LAPIS)
	f.wheel(Vector3(0,0,0.272),0.238,0.098,GOLD)
	f.wheel(Vector3(0,0,0.328),0.199,0.101,NIGHT)
	led.wheel(Vector3(0,0,0.384),0.174,0.046,VIOLET)
	needle.wheel(Vector3(0,0,0.47),0.123,0.233,IRON)
	needle.wheel(Vector3(0,0,0.641),0.073,0.271,GOLD)
	needle.wheel(Vector3(0,0,0.581),0.104,0.059,GOLD)
	for i in 3:
		needle.collar(Vector3(0,0,0.423+i*0.047),0.136,0.115,0.031,VIOLET)
	tip(needle,Vector3(0,0,0.744),0.083,0.352,0.074,CREAM)
	for s: int in [-1,1]:
		for i in 3:
			var center := Vector3(0.336*s,(i-1)*0.265,-0.321)
			f.wheel(center,0.115,0.524,INK)
			for j in 5:
				f.wheel(center+Vector3.BACK*(j-2)*0.068,0.128,0.057,Color("eb531f"))
			f.wheel(center+Vector3.BACK*0.232,0.113,0.103,LAPIS)
			led.wheel(center+Vector3.BACK*0.292,0.059,0.047,FROST)
			var fork := center+Vector3(s*0.12,0.111,0)
			band(contacts,fork-Vector3.BACK*0.215,fork+Vector3.BACK*0.231,0.081,0.092,GOLD)
			band(contacts,fork+Vector3.BACK*0.207,fork+Vector3(-s*0.109,0,0.385),0.067,0.083,CREAM)
			tip(contacts,fork+Vector3(-s*0.109,0,0.36),0.063,0.189,0.082,GOLD)

static func _spire(f: K,spikes: K,shards: K,led: K) -> void:
	casing(f,NIGHT,0.327,0.336,-0.418,0.647)
	f.wheel(Vector3(0,0,-0.147),0.475,0.686,NAVY,Vector3.ZERO,6)
	for j in 3:
		f.wheel(Vector3(0,0,0.151-j*0.267),0.489,0.116,FEATHER if j==0 else LAPIS,Vector3.ZERO,6)
	f.wheel(Vector3(0,0,0.182),0.394,0.089,NIGHT,Vector3.ZERO,6)
	for s: int in [-1,1]:
		var pin := Vector3(0.418*s,0,-0.211)
		f.wheel(pin,0.274,0.126,K.PEARL,SIDE,6)
		f.wheel(pin+Vector3.RIGHT*s*0.069,0.242,0.063,LAPIS,SIDE,6)
		f.collar(pin+Vector3.RIGHT*s*0.108,0.236,0.212,0.045,FROST,SIDE,6)
		for j in 6:
			var dir := Vector3.UP.rotated(Vector3.RIGHT,j*TAU/6)
			var root := pin+Vector3.RIGHT*s*0.114
			band(f,root,root+dir*0.202,0.032,0.039,K.WHITE)
			for d: int in [-1,1]:
				band(led,root+dir*0.094,root+dir.rotated(Vector3.RIGHT,0.319*d)*0.153,0.019,0.029,FROST)
	for i in 3:
		var arm := Vector3.UP.rotated(Vector3.BACK,i*TAU/3)
		var point := arm*0.179+Vector3.BACK*0.235
		f.wheel(point,0.172,0.111,LAPIS,Vector3.ZERO,6)
		led.wheel(point+Vector3.BACK*0.057,0.139,0.057,K.CYAN,Vector3.ZERO,6)
		spikes.wheel(point+Vector3.BACK*0.207,0.136,0.302,FROST,Vector3.ZERO,6)
		spikes.wheel(point+Vector3.BACK*0.291,0.147,0.058,FEATHER,Vector3.ZERO,6)
		var apex := point+Vector3.BACK*(0.891 if i==0 else 0.794)+arm*0.124
		for j in 6:
			var start := point+Vector3.BACK*0.349
			var u := start+Vector3.UP.rotated(Vector3.BACK,j*TAU/6)*0.127
			var v := start+Vector3.UP.rotated(Vector3.BACK,(j+1)*TAU/6)*0.127
			spikes.surface.set_color([FROST,K.WHITE,LAPIS,FROST,FEATHER,CYAN][j])
			spikes._tri(apex,u,v)
	for i in 8:
		var rot := Vector3(0.45,0.0,i*PI*0.25)
		var p := Vector3.UP.rotated(Vector3.BACK,i*PI*0.25)*0.558
		shards.block(p,Vector3(0.077,0.091,0.171),FEATHER if i%2 else FROST,0.032,rot)

static func _gong(f: K,bell: K,strikers: K,led: K) -> void:
	casing(f,NIGHT,0.234,0.273,-0.49,0.551)
	f.wheel(Vector3(0,0,-0.278),0.313,0.388,BRASS)
	for j in 6:
		var radius := 0.282+0.012*j+0.0093*j*j
		var at := Vector3(0,0,-0.138+0.166*j)
		ring(bell,at,radius,0.091,0.215,BRASS if j!=2 else CYAN,Vector3.ZERO,12)
		if j!=3:
			ring(bell,at+Vector3.BACK*0.054,radius,0.12,0.047,GOLD,Vector3.ZERO,12)
		if j in [1,3,5]:
			ring(led,at+Vector3.BACK*0.094,radius-0.051,0.027,0.041,GOLD,Vector3.ZERO,12)
	for j in 12:
		var rot := Basis(Vector3.BACK,TAU*j/12)
		var dir := rot.y
		if j%2==0:
			bell.tile(dir*0.574+Vector3.BACK*0.796,Vector3(0.127,0.074,0.042),CYAN,rot.get_euler())
		bell.block(dir*0.378+Vector3.BACK*0.204,Vector3(0.067,0.064,0.082),GOLD,0.016,rot.get_euler())
		bell.block(dir*0.508+Vector3.BACK*0.529,Vector3(0.127,0.055,0.053),GOLD,0.014,rot.get_euler())
	bell.wheel(Vector3(0,0,-0.033),0.279,0.103,IRON)
	bell.wheel(Vector3(0,0,0.174),0.063,0.416,BRASS)
	gem(bell,Vector3(0,0,0.394),0.114,GOLD)
	for s: int in [-1,1]:
		var pivot := Vector3(0.298*s,s*0.097,-0.456)
		f.wheel(pivot,0.127,0.114,GOLD,SIDE)
		var hammer := Vector3(0.543*s,s*0.242,0.307)
		band(strikers,pivot,hammer,0.064,0.069,HOT)
		gem(strikers,hammer,0.144,CREAM)
		strikers.wheel(hammer,0.154,0.044,GOLD)

static func _dew(f: K,flower: K,led: K) -> void:
	f.block(Vector3(0,0,-0.562),Vector3(0.484,0.446,0.363),JADE,0.051)
	f.wheel(Vector3(0,0,-0.433),0.295,0.158,BRASS)
	for s: int in [-1,1]:
		var root := Vector3(s*0.123,0.306,-0.123)
		var bend := Vector3(s*0.451,0.241,-0.286)
		var end := Vector3(s*0.417,-0.179,-0.159)
		band(f,root,bend,0.078,0.083,VIOLET)
		band(f,bend,end,0.078,0.083,VIOLET)
		f.wheel(end,0.129,0.193,GOLD,TOP)
		f.wheel(end+Vector3.DOWN*0.067,0.146,0.135,JADE,TOP)
		band(f,end,Vector3(0,-0.273,-0.173),0.091,0.125,LEAF)
		f.wheel(Vector3(0,s*0.306,-0.129),0.278,0.094,GOLD,TOP,12)
	f.wheel(Vector3(0,0.381,-0.131),0.193,0.15,JADE,TOP,10)
	f.collar(Vector3(0,0.435,-0.131),0.204,0.134,0.047,GOLD,TOP,10)
	f.wheel(Vector3(0,0,0.301),0.185,0.164,JADE)
	f.wheel(Vector3(0,0,0.382),0.209,0.103,GOLD)
	f.wheel(Vector3(0,0,0.496),0.158,0.214,LEAF)
	f.wheel(Vector3(0,0,0.71),0.138,0.273,FEATHER)
	for j in 2:
		f.wheel(Vector3(0,0,0.677+j*0.164),0.147,0.047,LAPIS)
	socket(f,Vector3(0,0,0.921),0.125,GOLD)
	led.wheel(Vector3(0,0,0.974),0.075,0.032,LEAF)
	for i in 6:
		var a := i*TAU/6
		var dir := Vector3.RIGHT.rotated(Vector3.UP,a)
		flower.wheel(dir*0.232,0.233,0.062,LEAF,TOP)
		flower.wheel(dir*0.223+Vector3.UP*0.031,0.218,0.046,JADE,TOP)
		band(flower,Vector3.UP*0.041,dir*0.422+Vector3.UP*0.051,0.029,0.026,LEAF)
		var p := dir*0.115+Vector3.UP*0.151
		flower.block(p,Vector3(0.121,0.197,0.114),PEONY if i%2 else Color("f53986"),0.047,Vector3(0.72,PI*0.5+a,0))
	gem(flower,Vector3.UP*0.205,0.081,GOLD,TOP)
	for i in 5:
		var rot := Vector3(0.69,i*TAU/5.0,0)
		tip(flower,Vector3.UP*0.194+Vector3.BACK.rotated(Vector3.UP,rot.y)*0.077,0.058,0.224,0.071,Color("ffabba"),Vector3(-0.39,rot.y,0))

static func _solar(f: K,declination: K,planets: K,led: K) -> void:
	casing(f,NAVY,0.206,0.198,-0.433,0.416)
	gem(f,Vector3(0,0.048,0.041),0.319,NIGHT,TOP)
	for i in 3:
		ring(f,Vector3(0,0.048,0.041),0.327,0.029,0.032,GOLD,Vector3(0,i*PI/3,0),12)
	ring(f,Vector3(0,0.048,0.041),0.335,0.036,0.04,GOLD,TOP,12)
	ring(declination,Vector3.ZERO,0.554,0.059,0.074,GOLD,Vector3(0.39,0,0),16)
	ring(declination,Vector3.ZERO,0.473,0.058,0.068,BRASS,Vector3(-0.702,0.761,0.49),14)
	ring(planets,Vector3.ZERO,0.666,0.028,0.029,CREAM,TOP,20)
	for s: int in [-1,1]:
		declination.wheel(Vector3.RIGHT*0.541*s,0.097,0.164,BRASS,SIDE)
		declination.collar(Vector3.RIGHT*0.612*s,0.103,0.061,0.059,LAPIS,SIDE)
		var p := Vector3.RIGHT*0.659*s
		gem(planets,p,0.178,K.ORANGE,TOP)
		gem(led,p,0.164,GOLD,TOP)
		led.wheel(p,0.192,0.041,GOLD,TOP)
		for j in 6:
			var a := PI*j/3.0
			var dir := Vector3(cos(a),sin(a),0)
			planets.block(p+dir*0.177,Vector3(0.091,0.064,0.103),GOLD,0.017,Vector3(0,0,a))
			led.block(p+dir*0.191,Vector3(0.051,0.081,0.072),GOLD,0.012)

static func _aegis(f: K,iris: K,wings: K,led: K) -> void:
	casing(f,FEATHER,0.268,0.27,-0.44,0.582)
	f.wheel(Vector3(0,0,-0.105),0.367,0.388,NAVY,Vector3.ZERO,6)
	f.wheel(Vector3(0,0,0.162),0.244,0.399,BRASS,Vector3.ZERO,6)
	f.wheel(Vector3(0,0,0.337),0.178,0.156,INK,Vector3.ZERO,6)
	led.wheel(Vector3(0,0,0.417),0.138,0.075,MINT,Vector3.ZERO,6)
	for i in 6:
		var rot := Vector3(0.289,0,i*TAU/6)
		var dir := Vector3.UP.rotated(Vector3.BACK,i*TAU/6)
		var p := dir*0.436+Vector3.BACK*0.114
		iris.wheel(p,0.259,0.19,FEATHER,rot,6)
		iris.wheel(p+Vector3.BACK*0.075,0.233,0.148,GOLD,rot,6)
		iris.wheel(p+Vector3.BACK*0.149,0.189,0.073,CYAN,rot,6)
		iris.collar(p+Vector3.BACK*0.18,0.187,0.139,0.037,NAVY,rot,6)
		led.wheel(p+Vector3.BACK*0.189,0.114,0.031,FROST,rot,6)
		band(f,dir*0.173+Vector3.FORWARD*0.168,p,0.142,0.173,IRON)
	for s: int in [-1,1]:
		var head := Vector3(s*0.333,0.694,-0.022)
		var neck := Vector3(s*0.478,0.454,-0.111)
		band(wings,neck,head,0.103,0.104,FEATHER)
		wings.block(head,Vector3(0.155,0.189,0.212),FEATHER,0.054)
		wings.wheel(head+Vector3.UP*0.101,0.063,0.068,HOT,TOP)
		wings.wheel(head+Vector3.RIGHT*s*0.075,0.039,0.033,INK,SIDE)
		tip(wings,head+Vector3.BACK*0.091,0.064,0.189,0.063,GOLD)
		for i in 4:
			var tip_at := neck+Vector3(s*(0.33+i*0.031),0.178-i*0.151,-0.181)
			band(wings,neck-Vector3.UP*0.11*i,tip_at,0.152,0.106,FEATHER if i%2==0 else K.PEARL)

static func fins(f: K,led: K,k: int,s: int,p: Vector3,edge: Vector3,c: Color) -> void:
	match k:
		Gun.DRAGON:
			for j in 3:
				var at := p+Vector3(0.072*s*j,0.051*j,-0.149*j)
				f.block(at,Vector3(0.129,0.289,0.184),HOT,0.051,Vector3(-0.72,s*0.31,-0.73*s))
				led.wheel(at+Vector3.UP*0.112,0.059,0.107,c)
		Gun.PRISM, Gun.SPIRE:
			var rot := Vector3(-0.43,0.348*s,0)
			tip(f,p-Vector3.BACK*0.18,0.153,0.651,0.169,FEATHER,rot)
			tip(led,p+Vector3.UP*0.063-Vector3.BACK*0.098,0.091,0.437,0.116,c,rot)
		Gun.THUNDER:
			for j in 4:
				var v := p+edge*(0.086*j)
				f.wheel(v,0.139,0.071,GOLD,TOP)
				led.wheel(v+edge*0.041,0.098,0.046,c,TOP)
		Gun.GONG:
			var at := p+Vector3(0.075*s,0.076,-0.125)
			f.wheel(at,0.117,0.352,GOLD,TOP)
			f.wheel(at+Vector3.DOWN*0.122,0.145,0.063,BRASS,TOP)
			led.wheel(at+Vector3.DOWN*0.182,0.074,0.104,c,TOP)
		Gun.DEW:
			var at := p+Vector3(0.15*s,-0.111,0)
			gem(f,at,0.184,JADE,TOP)
			led.wheel(at,0.191,0.087,c,TOP)
			f.wheel(at+Vector3.UP*0.138,0.11,0.177,BRASS,TOP)
		Gun.SOLAR:
			ring(f,p,0.211,0.054,0.087,GOLD)
			led.wheel(p,0.127,0.098,c)
		Gun.AEGIS:
			for j in 3:
				var at := p+Vector3(0.087*s*j,-0.096*j,-0.082*j)
				band(f,at,at+Vector3(0.158*s,0.223,-0.189),0.098,0.131,K.WHITE)
				led.wheel(at,0.054,0.145,c,SIDE)

static func pose(kind: int,a: Node3D,b: Node3D,light: Node3D,t: float,hit: float,fill: float) -> void:
	match kind:
		Gun.DRAGON:
			a.position = Vector3(0,-0.042,0.037)
			a.rotation.x = 0.222+0.048*sin(t*6.95)+0.236*fill+0.305*hit
			b.rotation.x = sin(t*4.1)*0.055+0.193*hit-0.109*fill
			b.rotation.z = sin(t*4.1-0.91)*0.074+0.093*hit
			b.scale.x = 1.0+0.114*hit
		Gun.PRISM:
			a.rotation.z = 0.327*sin(t*1.73)+hit*0.127
			a.scale = Vector3.ONE*(0.833+0.11*fill+hit*0.123)
			a.set_instance_shader_parameter("stir",t*3.7)
			b.rotation.z = a.rotation.z
			b.position.z = 0.082*fill-0.071*hit
			light.transform = b.transform
		Gun.THUNDER:
			a.position.z = 0.056*fill-0.121*hit
			b.scale.x = 1.0-0.092*fill+0.254*hit
			b.position.z = 0.072*fill
		Gun.SPIRE:
			a.rotation.z = 0.254*sin(t*3.2)+0.33*hit
			a.position.z = 0.042*fill-0.184*hit
			b.rotation.z = -1.873*t
			b.scale = Vector3.ONE*(0.984+0.084*fill+0.129*hit)
		Gun.GONG:
			a.scale.x = 1.0+sin(t*62.0)*0.063*hit
			a.scale.y = a.scale.x
			b.scale.x = 1.0+0.282*fill-0.224*hit
			b.rotation.z = 0.081*sin(t*4.78)+0.179*hit
			light.transform = a.transform
		Gun.DEW:
			a.position.z = -0.126
			a.set_instance_shader_parameter("stir",t*3.174+0.82*hit-0.174*fill)
			b.position = Vector3(0,0.417+0.024*fill+0.12*hit,-0.131)
			b.rotation.y = t*0.692
			b.rotation.z = 0.17*sin(t*3.21)+hit*0.124
		Gun.SOLAR:
			a.position = Vector3(0,0.048,0.041)
			a.rotation = Vector3(t*1.264,t*0.271,0.535)
			b.position = a.position
			b.basis = Basis(Vector3.BACK,0.42)*Basis(Vector3.UP,t*1.813+0.17*fill+0.213*hit)
			light.transform = b.transform
		Gun.AEGIS:
			a.rotation.z = t*0.321
			a.position.z = 0.162*hit
			a.scale = Vector3.ONE*(0.86+fill*0.096+0.185*hit)
			light.transform = a.transform
			b.rotation.x = sin(t*3.2)*0.128-0.173*hit
			b.scale.x = 0.893+fill*0.106+0.142*hit
