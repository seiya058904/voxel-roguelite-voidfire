extends "smith.gd"
## Brass workshop. Distinct actions, opposing linkages and second-stage tooling.
const AMBER := Color("ffac16")
const LIME := Color("87cf1f")
const TEAL := Color("077b89")
const HEIGHT := [0.37,0.26,0.34,0.305,0.356,0.328,0.273,0.21]
const BACK := [-0.39,-0.41,-0.53,-0.44,-0.47,-0.48,-0.46,-0.51]

static func model(f: K,rig: Node3D,kind: int) -> void:
	var action := K.new()
	var other := K.new()
	var led := K.new()
	match kind:
		Gun.TWIN: _twin(f,action,other,led)
		Gun.BOW: _bow(f,action,other,led)
		Gun.BANK: _bank(f,other,led)
		Gun.RAM: _ram(f,action,other,led)
		Gun.FUSE: _fuse(f,action,other,led)
		Gun.CLUSTER: _cluster(f,action,other,led)
		Gun.HOOK: _hook(f,action,other,led)
		Gun.SHEAR: _shear(f,action,other,led)
	if kind==Gun.BANK:
		var moving := MeshInstance3D.new()
		moving.name = "Servo"
		rig.add_child(moving)
		var glass := ShaderMaterial.new()
		glass.shader = preload("star_marble.gdshader")
		var marble := SphereMesh.new()
		marble.radius = 0.28
		marble.height = 0.56
		marble.radial_segments = 16
		marble.rings = 9
		moving.mesh = marble
		moving.material_override = glass
	else:
		action.finish(rig,"Servo")
	other.finish(rig,"Return")
	glow(led,rig,Build.TONES[kind])

static func _twin(f: K,left: K,right: K,led: K) -> void:
	casing(f,RED,0.367,0.262,-0.422,0.593)
	f.block(Vector3(0,0,-0.131),Vector3(0.783,0.446,0.476),IRON,0.09)
	for s: int in [-1,1]:
		var x := 0.194*s
		var b := left if s<0 else right
		f.block(Vector3(x,0.083,-0.213),Vector3(0.343,0.495,0.642),AMBER,0.063,Vector3.ZERO,0.022)
		f.block(Vector3(x,0.345,-0.21),Vector3(0.125,0.088,0.433),INK,0.014)
		led.block(Vector3(x,0.387,-0.19),Vector3(0.058,0.025,0.337),GOLD,0.009)
		for j in 3:
			f.block(Vector3(0.365*s,0.156,-0.22+0.097*j),Vector3(0.027,0.171,0.048),INK,0.009,Vector3(0.24,0,0))
		b.wheel(Vector3(x,0,0.237),0.107,0.578,BRASS)
		b.wheel(Vector3(x,0,0.287),0.131,0.092,GOLD)
		b.wheel(Vector3(x,0,0.557),0.184,0.463,IRON)
		b.collar(Vector3(x,0,0.362),0.195,0.157,0.061,BRASS)
		b.collar(Vector3(x,0,0.735),0.191,0.167,0.044,AMBER)
		for j in 2:
			for i in 8:
				var rot := Vector3(0,0,i*PI*0.25)
				b.block(Vector3(x,0,0.507+j*0.15)+Basis.from_euler(rot).y*0.168,
					Vector3(0.068,0.017,0.09),INK,0.004,rot)
		socket(b,Vector3(x,0,0.862),0.183,GOLD)
		var prev := Vector3(s*0.329,0,0.161)
		for j in 7:
			var theta := PI*float(j)/6.0
			var p := Vector3(s*(0.37+sin(theta)*0.10),-0.132-0.258*sin(theta),-0.11+0.275*cos(theta))
			band(f,prev,p,0.071,0.062,IRON)
			prev = p
			f.wheel(p,0.061,0.119,GOLD,SIDE,6)
			f.wheel(p+Vector3.RIGHT*s*0.069,0.044,0.033,BRASS,SIDE,6)

static func _bow(f: K,string: K,bolt: K,led: K) -> void:
	casing(f,HOT,0.216,0.194,-0.412,0.65)
	f.block(Vector3(0,0,0.18),Vector3(0.246,0.231,0.967),IRON,0.043)
	f.block(Vector3(0,-0.014,0.541),Vector3(0.528,0.23,0.209),HOT,0.05)
	f.block(Vector3(0,0.246,-0.454),Vector3(0.22,0.179,0.228),IRON,0.022)
	f.block(Vector3(0,0.342,-0.45),Vector3(0.196,0.151,0.236),RED,0.037)
	led.block(Vector3(0,0.343,-0.33),Vector3(0.136,0.081,0.038),K.CYAN,0.016)
	for s: int in [-1,1]:
		f.block(Vector3(s*0.11,0.085,0.175),Vector3(0.062,0.126,0.918),HOT,0.017)
		var last := Vector3(s*0.16,0.043,0.552)
		for i in 4:
			var a := 0.116+i*0.367
			var to := last+Vector3(s*cos(a)*0.236,0,-sin(a)*0.236)
			band(f,last,to,0.122,0.164,GOLD if i%3==0 else BRASS)
			band(f,last+Vector3.UP*0.084,to+Vector3.UP*0.084,0.064,0.021,CREAM)
			last = to
		f.wheel(last,0.099,0.244,IRON,TOP)
		f.wheel(last+Vector3.UP*0.126,0.068,0.061,GOLD,TOP)
		f.tile(last+Vector3.UP*0.159,Vector3(0.097,0.023,0.016),IRON,Vector3(-PI/2,s*0.617,0))
		for j in 3:
			f.tile(Vector3(s*0.109,0.151,0.246-j*0.138),Vector3(0.061,0.084,0.043),
				BRASS,Vector3(-PI/2,s*0.31,0))
		# The front eyelets share z with the drawstring pivot.
		band(string,Vector3(last.x,0.164,0),Vector3(0,0.236,-0.305),0.022,0.023,CREAM)
		for i in 2:
			band(bolt,Vector3(0,0.199,0.169-i*0.123),Vector3(0.09*s,0.26,0.059-i*0.123),0.048,0.109,K.WHITE)
	bolt.wheel(Vector3(0,0.185,0.424),0.042,0.988,CREAM)
	tip(bolt,Vector3(0,0.189,0.858),0.138,0.292,0.089,GOLD)
	tip(bolt,Vector3(0,0.237,0.907),0.063,0.201,0.019,K.WHITE)

static func _bank(f: K,gate: K,led: K) -> void:
	casing(f,TEAL,0.292,0.273,-0.396,0.673)
	f.wheel(Vector3(0,0.037,-0.18),0.357,0.329,TEAL)
	f.wheel(Vector3(0,0.037,-0.122),0.366,0.092,CREAM)
	star(f,Vector3(0,0.213,0.002),0.128)
	for s: int in [-1,1]:
		var center := Vector3(s*0.308,-0.066,0.306)
		f.block(center,Vector3(0.153,0.247,0.965),TEAL,0.041)
		f.block(center+Vector3(0,0.131,0.046),Vector3(0.167,0.073,0.787),GOLD,0.025)
		f.block(center+Vector3(0,0.0,0.465),Vector3(0.177,0.312,0.132),BRASS,0.037)
		f.block(center+Vector3(0,0.068,0.483),Vector3(0.185,0.129,0.142),GOLD,0.021)
		for j in 3:
			f.tile(center+Vector3(0,0.176,0.132+j*0.107),Vector3(0.119,0.076,0.028),
				Color(K.CYAN,0.42) if j==2 else TEAL,Vector3(-PI/2,s*0.192,0))
		band(gate,Vector3(0.25*s,0.235,-0.21),Vector3(0.309*s,0.083,0.287),0.092,0.091,CREAM)
		for i in 3:
			led.block(center+Vector3(s*0.079,0.012,-0.235+0.095*i),Vector3(0.024,0.118,0.048),K.CYAN,0.011)
	led.wheel(Vector3(0,-0.195,0.481),0.197,0.077,MINT,TOP)

static func star(f: K,p: Vector3,r: float) -> void:
	f.wheel(p,r*0.52,0.036,GOLD)
	for i in 5:
		var pose := Basis(Vector3.BACK,i*TAU/5.0)
		f.profile(p,PackedVector2Array([Vector2(-r*0.34,0),Vector2(r*0.34,0),Vector2(0,r)]),
			0.039,GOLD,pose.get_euler(),0.005)

static func _ram(f: K,head: K,piston: K,led: K) -> void:
	casing(f,K.ORANGE,0.317,0.31,-0.421,0.681)
	f.wheel(Vector3(0,0,-0.065),0.312,0.211,INK)
	f.wheel(Vector3(0,0,0.035),0.266,0.098,K.STEEL)
	piston.wheel(Vector3(0,0,0.196),0.198,0.676,IRON)
	for i in 3:
		piston.wheel(Vector3(0,0,0.22+0.13*i),0.211,0.085,GOLD if i!=1 else BRASS)
	head.wheel(Vector3(0,0,0.527),0.15,0.607,CREAM)
	head.block(Vector3(0,0,0.704),Vector3(0.899,0.763,0.259),IRON,0.052,Vector3.ZERO,0.024)
	head.block(Vector3(0,0,0.816),Vector3(0.847,0.729,0.059),K.STEEL,0.042)
	# Recessed strike face with a pair of opposed chevrons.
	head.tile(Vector3(0,0,0.852),Vector3(0.646,0.342,0.023),INK)
	for s: int in [-1,1]:
		for edge in [-1,1]:
			head.tile(Vector3(0.183*s,0.061*edge,0.868),Vector3(0.084,0.178,0.024),
				AMBER,Vector3(0,0,0.627*s*edge))
		f.block(Vector3(0.275*s,-0.038,0.147),Vector3(0.084,0.192,0.512),BRASS,0.024)
		head.block(Vector3(0.277*s,-0.038,0.453),Vector3(0.071,0.117,0.547),GOLD,0.022)
		led.block(Vector3(0.322*s,0.105,-0.3),Vector3(0.027,0.067,0.308),K.ORANGE,0.01)
		for j in 7:
			var c := INK if j%2 else AMBER
			head.block(Vector3((j-3)*0.119,s*0.261,0.858),Vector3(0.119,0.141,0.04),c,0.007)
			head.block(Vector3((j-3)*0.119,s*0.383,0.711),Vector3(0.119,0.033,0.164),c,0.006)

static func _fuse(f: K,pack: K,wick: K,led: K) -> void:
	casing(f,HOT,0.366,0.337,-0.319,0.734)
	f.block(Vector3(0,0,-0.022),Vector3(0.762,0.705,0.133),CREAM,0.113)
	f.wheel(Vector3(0,0,0.081),0.362,0.146,RED)
	f.wheel(Vector3(0,0.352,-0.296),0.126,0.119,BRASS,TOP)
	band(wick,Vector3.ZERO,Vector3(0.026,0.145,-0.026),0.041,0.043,GOLD)
	band(wick,Vector3(0.026,0.145,-0.026),Vector3(0.053,0.196,0.059),0.042,0.04,CREAM)
	led.wheel(Vector3(0.053,0.196,0.059),0.048,0.09,K.WHITE)
	for s: int in [-1,1]:
		var at := Vector3(s*0.367,0.02,-0.313)
		f.wheel(at,0.254,0.083,CREAM,SIDE)
		f.wheel(at+Vector3.RIGHT*s*0.045,0.192,0.071,RED,SIDE)
		for i in 4:
			var pos := at+Vector3.RIGHT*s*0.094+Vector3.UP.rotated(Vector3.RIGHT,i*PI/2.0)*0.069
			f.wheel(pos,0.069,0.052,GOLD,SIDE,6)
	for i in 5:
		var offset := Vector3.UP.rotated(Vector3.BACK,i*TAU/5)*0.211
		pack.wheel(offset+Vector3.BACK*0.392,0.126,0.672,HOT)
		pack.wheel(offset+Vector3.BACK*0.292,0.13,0.053,GOLD)
		pack.wheel(offset+Vector3.BACK*0.583,0.133,0.044,RED)
		pack.tile(offset*1.593+Vector3.BACK*0.442,Vector3(0.084,0.027,0.207),CREAM,
			Vector3(0,0,i*TAU/5))
		socket(pack,offset+Vector3.BACK*0.781,0.131,GOLD)
	ring(pack,Vector3.BACK*0.393,0.328,0.041,0.062,CREAM)
	pack.wheel(Vector3.BACK*0.302,0.092,0.83,BRASS)

static func _cluster(f: K,rotor: K,vanes: K,led: K) -> void:
	casing(f,IRON,0.292,0.274,-0.465,0.538)
	f.wheel(Vector3(0,0,-0.237),0.413,0.241,BRASS,Vector3.ZERO,10)
	f.wheel(Vector3(0,0,0.03),0.426,0.453,INK,Vector3.ZERO,10)
	for i in 10:
		var pose := Basis(Vector3.BACK,i*TAU/10.0)
		var turn := pose.rotated(pose.x,-PI/2.0).get_euler()
		var c := pose.y*0.382
		f.wheel(c,0.148,0.151,IRON,turn,6)
		f.wheel(c+pose.y*0.073,0.091,0.041,BRASS,turn,6)
		led.wheel(c+pose.y*0.095,0.06,0.025,GOLD,turn,6)
		if i%2==0:
			vanes.block(pose.y*0.437+Vector3.BACK*0.277,Vector3(0.09,0.19,0.324),GOLD,0.027,turn)
			vanes.block(pose.y*0.486+Vector3.BACK*0.293,Vector3(0.103,0.161,0.278),IRON,0.019,turn)
			vanes.block(pose.y*0.514+Vector3.BACK*0.306,Vector3(0.116,0.042,0.202),AMBER,0.014,turn)
	for i in 4:
		var at := Vector3.UP.rotated(Vector3.BACK,i*PI/2.0)*0.189
		rotor.wheel(at+Vector3.BACK*0.461,0.151,0.562,IRON)
		rotor.collar(at+Vector3.BACK*0.571,0.164,0.139,0.067,BRASS,Vector3.ZERO,6)
		socket(rotor,at+Vector3.BACK*0.764,0.161,GOLD)
	for i in 3:
		var angle := (i-1)*0.628
		f.block(Vector3(sin(angle)*0.115,0.404+cos(angle)*0.146,-0.226),Vector3(0.116,0.267,0.163),Color("679c1e"),0.041,Vector3(-0.45,0,-angle))

static func _hook(f: K,anchor: K,reel: K,led: K) -> void:
	casing(f,NAVY,0.303,0.226,-0.414,0.674)
	f.block(Vector3(0,0,0.041),Vector3(0.512,0.457,0.734),NAVY,0.087)
	f.block(Vector3(0,0,0.129),Vector3(0.533,0.482,0.127),CREAM,0.095)
	f.wheel(Vector3(0,0,0.385),0.235,0.196,IRON)
	f.wheel(Vector3(0,0,0.491),0.174,0.091,BRASS)
	for s: int in [-1,1]:
		f.block(Vector3(s*0.287,0.22,-0.322),Vector3(0.075,0.399,0.151),BRASS,0.027)
		hub(f,Vector3(s*0.294,0.391,-0.311),s,0.117)
		reel.wheel(Vector3(s*0.22,0,0),0.227,0.089,IRON,SIDE)
		for j in 3:
			led.block(Vector3(s*0.304,0.042,-0.343+j*0.071),Vector3(0.024,0.105,0.039),K.CYAN,0.006)
		var elbow := Vector3(0.284*s,0,0.893)
		var point := Vector3(0.424*s,0,0.717)
		band(anchor,Vector3(0,0,0.942),elbow,0.091,0.118,K.PEARL)
		band(anchor,elbow,point,0.097,0.112,K.PEARL)
		anchor.collar(elbow,0.089,0.051,0.141,BRASS,TOP)
		anchor.wheel(elbow+Vector3.UP*0.068,0.036,0.038,NAVY,TOP,6)
		tip(anchor,point,0.111,0.191,0.115,K.WHITE,Vector3(0,s*2.931,0))
	anchor.wheel(Vector3(0,0,0.674),0.081,0.697,GOLD)
	anchor.wheel(Vector3(0,0,0.791),0.099,0.147,IRON)
	tip(anchor,Vector3(0,0,0.93),0.119,0.229,0.116,GOLD)
	for j in 6:
		reel.wheel(Vector3((j-2.5)*0.061,0,0),0.192,0.063,GOLD,Vector3(j*0.245,PI/2,0),10)
	band(reel,Vector3(-0.176,0,0.192),Vector3(0.175,-0.112,0.147),0.028,0.034,CREAM)

static func _shear(f: K,left: K,right: K,led: K) -> void:
	casing(f,JADE,0.255,0.213,-0.45,0.543)
	f.block(Vector3(0,0,-0.081),Vector3(0.617,0.332,0.516),IRON,0.118)
	f.wheel(Vector3(0,0,0.072),0.17,0.445,GOLD,TOP)
	f.wheel(Vector3(0,0.209,0.072),0.146,0.123,HOT,TOP)
	f.block(Vector3(0,0.271,0.072),Vector3(0.036,0.014,0.207),RED,0.007,Vector3(0,0.643,0))
	for s: int in [-1,1]:
		var blade := left if s<0 else right
		var h := s*0.048
		var arm := Vector3(s*0.294,h,0.207)
		var hinge := Vector3(s*0.387,h,0.42)
		band(blade,Vector3(0,h,0),arm,0.221,0.157,JADE)
		band(blade,arm,hinge,0.224,0.173,LIME)
		band(blade,arm+Vector3.UP*0.083,hinge+Vector3.UP*0.091,0.107,0.043,CREAM)
		blade.wheel(arm+Vector3.UP*0.09,0.075,0.083,GOLD,TOP)
		blade.tile(arm+Vector3.UP*0.137,Vector3(0.109,0.026,0.016),IRON,Vector3(-PI/2,-0.71*s,0))
		blade.tile(hinge+Vector3.UP*0.077,Vector3(0.096,0.124,0.021),GOLD,Vector3(-PI/2,s*0.41,0))
		band(blade,hinge,Vector3(s*0.333,h,0.678),0.178,0.146,K.PEARL)
		tip(blade,Vector3(s*0.344,h,0.631),0.107,0.405,0.135,K.WHITE,Vector3(0,-s*0.599,0))
		tip(blade,Vector3(s*0.306,h+0.071,0.634),0.055,0.311,0.025,CREAM,Vector3(0,-s*0.609,0))
		for j in 3:
			tip(blade,Vector3(s*(0.289-j*0.023),h,0.514+j*0.084),0.054,0.098,0.071,GOLD,Vector3(0,-s*2.04,0))
		band(f,Vector3(s*0.231,0.0,-0.224),Vector3(s*0.389,0.112,-0.754),0.121,0.157,LIME)
		led.block(Vector3(s*0.331,0.152,-0.557),Vector3(0.101,0.043,0.318),MINT,0.021,Vector3(0.19,-s*0.31,0))

static func fins(f: K,led: K,kind: int,s: int,pivot: Vector3,edge: Vector3,tint: Color) -> void:
	match kind:
		Gun.TWIN:
			f.wheel(pivot,0.124,0.472,IRON)
			f.wheel(pivot+Vector3.BACK*0.19,0.134,0.082,GOLD)
			led.wheel(pivot+Vector3.BACK*0.238,0.092,0.045,tint)
		Gun.BOW, Gun.SHEAR:
			var pose := Vector3(-0.41,s*0.314,0)
			band(f,pivot,pivot+Vector3(s*0.366,0.06,-0.17),0.151,0.172,RED if kind==Gun.BOW else JADE)
			tip(f,pivot+Vector3(s*0.285,0,-0.193),0.115,0.488,0.13,CREAM,pose)
			tip(led,pivot+Vector3(s*0.312,0.077,-0.167),0.069,0.403,0.038,tint,pose)
		Gun.BANK:
			ring(f,pivot,0.199,0.055,0.084,TEAL)
			gem(led,pivot,0.123,tint)
		Gun.RAM:
			for i in 3:
				var pad := pivot+Vector3(0,0.047*i,0.144-i*0.151)
				f.block(pad,Vector3(0.183,0.317,0.149),K.ORANGE,0.023)
				led.block(pad+Vector3.UP*0.164,Vector3(0.138,0.036,0.104),tint,0.009)
		Gun.FUSE, Gun.CLUSTER:
			for j in 2:
				var tip_at := pivot+edge*0.171*j
				f.wheel(tip_at,0.113,0.55,HOT if kind==Gun.FUSE else IRON)
				f.wheel(tip_at+Vector3.BACK*0.226,0.121,0.058,GOLD)
				led.wheel(tip_at+Vector3.BACK*0.287,0.084,0.038,tint)
		Gun.HOOK:
			ring(f,pivot+edge*0.116,0.165,0.051,0.124,GOLD,SIDE,8)
			led.wheel(pivot+edge*0.116,0.113,0.095,tint,SIDE)

static func pose(kind: int,a: Node3D,b: Node3D,light: Node3D,t: float,hit: float,fill: float,stroke: int) -> void:
	match kind:
		Gun.TWIN:
			var left := stroke%2==1 if stroke>0 else sin(t*7.61)>0
			a.position.z = -0.195*hit if left else -0.019*hit
			b.position.z = -0.019*hit if left else -0.195*hit
		Gun.BOW:
			var draw := clampf(0.59+0.38*fill-hit*0.57,0.065,1.0)
			a.position.z = 0.02
			a.scale.z = draw
			b.position.z = 0.082-0.305*draw
			b.scale.y = maxf(0.126,1.0-0.83*maxf(hit,0))
			b.visible = hit<0.35
		Gun.BANK:
			a.position = Vector3(0,0.069+sin(t*5.51)*0.027,0.476-0.103*fill+0.224*hit)
			a.rotation.y = t*2.41
			a.rotation.x = 0.669*hit-0.176*fill
			a.scale = Vector3.ONE*(0.79+0.2*fill-0.54*hit)
			b.scale.x = 1.0-0.17*fill+0.24*hit
		Gun.RAM:
			a.position.z = -0.063*fill+0.34*hit
			b.position.z = -0.03*fill+0.162*hit
		Gun.FUSE:
			a.rotation.z = 0.371*fill+0.615*hit
			a.position.z = -0.139*hit
			b.position = Vector3(0,0.395,-0.287)
			b.rotation.z = sin(t*8.6)*0.17+0.386*hit
			light.transform = b.transform
		Gun.CLUSTER:
			a.rotation.z = t*1.25-0.74*hit+0.17*fill
			a.position.z = -0.16*hit
			b.rotation.z = -t*0.546
			b.scale = Vector3.ONE*(0.91+0.13*fill+0.231*hit)
		Gun.HOOK:
			a.position.z = -0.084-0.052*fill+0.231*hit
			a.rotation.z = 0.081*sin(t*3.0)+0.247*hit
			b.position = Vector3(0,0.391,-0.311)
			b.rotation.x = t*0.691+fill*1.25-3.7*hit
		Gun.SHEAR:
			a.position.z = 0.072
			b.position.z = 0.072
			var angle := -0.082-0.212*fill+0.448*hit
			a.rotation.y = angle
			b.rotation.y = -angle
