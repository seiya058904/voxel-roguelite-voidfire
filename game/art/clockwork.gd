extends RefCounted
## Receiver mechanisms for the six original ornate weapons. The spar is
## authored from its hinge outward. Each name is resolved once on assembly.
const K := preload("kit.gd")
const Gun := preload("res://battle/build.gd").Gun
const TOP := Vector3(-PI/2,0,0)
const SIDE := Vector3(0,PI/2,0)
const INK := Color("25182e")
const SLATE := Color("564658")
const AMBER := Color("ffc232")
const BRONZE := Color("b8500c")
const GILT := Color("ffe79a")
const SCARLET := Color("dc091f")
const CRIMSON := Color("891027")
const JADE := Color("05ca98")
const TEAL := Color("006973")
const SKY := Color("43d1ff")
const INDIGO := Color("243a98")
const MAGENTA := Color("f9127f")
const BLOSSOM := Color("ff86ac")
const MAUVE := Color("942fd8")
const IRIS := Color("4e1b94")
const SPRING := Color("b7ff37")
const NAMES := {
	Gun.FAN:["Eye0","Eye1","Eye2","Eye3","Eye4"],
	Gun.LASER:["Iris/Cup0","Iris/Cup1","Iris/Cup2","Iris/Cup3"],
	Gun.ARC:["Mallet0","Mallet1","Bridge"],
	Gun.GRAVITY:["Equator","Epicycle"],
	Gun.MORTAR:["Needles","Valves","Poppet"],
	Gun.BLADE:["Jaw0","Jaw1","Rack"]
}

static func fit(out: Array[Node3D], rig: Node3D, kind: int) -> void:
	if NAMES.has(kind):
		for path: String in NAMES[kind]: out.append(rig.get_node(NodePath(path)))

static func build(f: K, rig: Node3D, kind: int) -> void:
	match kind:
		Gun.FAN: _quills(f,rig)
		Gun.LASER: _china(f,rig)
		Gun.ARC: _chime(f,rig)
		Gun.GRAVITY: _astrolabe(f,rig)
		Gun.MORTAR: _boiler(f,rig)
		Gun.BLADE: _guides(f,rig)

static func _leaf(f: K, at: Vector3, w: float, h: float, thick: float, paint: Color, turn := Vector3.ZERO) -> void:
	f.profile(at,PackedVector2Array([Vector2(0,0),Vector2(w*0.72,h*0.243),Vector2(w,h*0.538),
		Vector2(w*0.77,h*0.777),Vector2(0,h),Vector2(-w*0.77,h*0.777),
		Vector2(-w,h*0.538),Vector2(-w*0.72,h*0.243)]),thick,paint,turn,0.005)

static func _quills(f: K, rig: Node3D) -> void:
	var hinge := Vector3(0,0.246,-0.158)
	f.wheel(hinge,0.065,0.29,BRONZE,SIDE)
	# A flat gold rim around dark peacock markings. Paint both faces since
	# the camera can see the reverse during a quick turn.
	for j in 5:
		var plume := K.new()
		var d := j-2
		var h := 0.449-0.018*absf(d)
		plume.block(Vector3(0,0.186,0),Vector3(0.043,0.37,0.056),BRONZE,0.012)
		plume.block(Vector3(0,0.184,0),Vector3(0.023,0.348,0.062),GILT,0.008)
		_leaf(plume,Vector3.UP*0.168,0.108,h,0.063,AMBER)
		_leaf(plume,Vector3.UP*0.205,0.086,h-0.078,0.077,TEAL)
		_leaf(plume,Vector3.UP*0.263,0.068,h-0.183,0.086,JADE)
		_leaf(plume,Vector3.UP*0.292,0.047,h-0.274,0.096,GILT)
		plume.wheel(Vector3.UP*(0.322+0.234*(h-0.218)),0.041,0.106,INDIGO)
		plume.wheel(Vector3(-0.008,0.354+0.122*(h-0.23),0),0.021,0.112,SKY)
		plume.finish(rig,"Eye%d"%j,hinge+Vector3(d*0.044,0,0.022*absf(d)))
	for s: int in [-1,1]:
		f.wheel(Vector3(s*0.317,0,-0.656),0.086,0.053,AMBER,SIDE)
		f.wheel(Vector3(s*0.336,0,-0.656),0.052,0.038,CRIMSON,SIDE)
		f.wheel(Vector3(s*0.351,0,-0.656),0.021,0.029,GILT,SIDE)

static func _china(f: K, rig: Node3D) -> void:
	# Royal-blue fruiting twigs on the ivory barrel. Each is inlaid
	# on one flat of the octagonal receiver.
	for i in [0,1,3,4,5,7]:
		var rot := Basis(Vector3.BACK,TAU*i/8.0)
		var root := Vector3(0.307,0,-0.478)
		for j in 3:
			var k := j-1
			var p := root+Vector3(0,0.027*k,0.078*k)
			f.block(rot*p,Vector3(0.012,0.017,0.095),INDIGO,0.005,
				(rot*Basis(Vector3.RIGHT,-0.364+0.087*k)).get_euler())
			var side := -1 if j%2 else 1
			_leaf(f,rot*(p+Vector3.RIGHT*0.003),0.024,0.084,0.012,INDIGO,
				(rot*Basis(Vector3.RIGHT,(PI if side<0 else 0.0)+side*0.535)*Basis(Vector3.UP,PI/2)).get_euler())
	var hub := rig.get_node("Iris") as Node3D
	for i in 4:
		var tile := K.new()
		# The radial pistons are inside the stationary ring at rest.
		tile.block(Vector3(-0.135,0,-0.033),Vector3(0.277,0.088,0.102),SLATE,0.021)
		tile.block(Vector3(-0.119,0,0.022),Vector3(0.182,0.051,0.039),BLOSSOM,0.011)
		var rim := PackedVector2Array([Vector2(-0.136,-0.083),Vector2(-0.062,-0.144),
			Vector2(0.116,-0.156),Vector2(0.214,-0.046),Vector2(0.214,0.046),
			Vector2(0.116,0.156),Vector2(-0.062,0.144),Vector2(-0.136,0.083)])
		tile.profile(Vector3.ZERO,rim,0.076,AMBER,-SIDE,0.012)
		for j in rim.size(): rim[j] *= 0.929
		tile.profile(Vector3.RIGHT*0.047,rim,0.052,K.WHITE,-SIDE,0.009)
		var p := Vector3(0.074,0,0.047)
		for j in 5:
			var a := TAU*j/5
			var ray := Vector3(0,cos(a),sin(a))
			tile.wheel(p+ray*0.051,0.043,0.015,MAGENTA,SIDE,6)
			tile.wheel(p+ray*0.043+Vector3.RIGHT*0.007,0.031,0.016,BLOSSOM,SIDE,6)
		tile.wheel(p+Vector3.RIGHT*0.013,0.031,0.014,BRONZE,SIDE)
		tile.wheel(p+Vector3.RIGHT*0.02,0.019,0.015,GILT,SIDE)
		for side in [-1,1]:
			var angle := -0.796 if side>0 else -PI+0.796
			var turn := Basis(Vector3.RIGHT,angle)*Basis(Vector3.UP,PI/2)
			_leaf(tile,p+Vector3(0.001,0.041*side,-0.061),0.022,0.061,0.012,INDIGO,turn.get_euler())
		tile.finish(hub,"Cup%d"%i)

const STRIKE := Vector3(0,0.329,-0.217)
const ORIGIN := Vector3(0,0,0.354)
const METER := Vector3(0,0,-0.366)

static func _chime(f: K, rig: Node3D) -> void:
	# Two sprung contacts rock apart above the drum. The tiny permanent
	# arc follows the separation, never hanging behind the caps.
	var spark := K.new()
	for s: int in [-1,1]:
		var pivot := STRIKE+Vector3.RIGHT*0.109*s
		f.wheel(pivot,0.091,0.162,BRONZE)
		f.wheel(pivot+Vector3.BACK*0.076,0.063,0.048,AMBER)
		var stick := K.new()
		stick.block(Vector3(0,0.114,0),Vector3(0.086,0.227,0.084),INK,0.016)
		stick.block(Vector3(0,0.114,0.043),Vector3(0.039,0.161,0.024),MAUVE,0.007)
		stick.wheel(Vector3.UP*0.198,0.081,0.046,IRIS,TOP)
		stick.wheel(Vector3.UP*0.239,0.093,0.071,AMBER,TOP)
		stick.wheel(Vector3.UP*0.276,0.076,0.037,K.WHITE,TOP)
		stick.wheel(Vector3.UP*0.293,0.039,0.023,BLOSSOM,TOP,6)
		stick.finish(rig,"Mallet%d"%int(s>0),pivot)
		var badge := Vector3(0.417*s,0,-0.224)
		for i in 8:
			var a := (i+0.5)*PI/4
			f.wheel(badge+Vector3(0,0.276*cos(a),0.276*sin(a)),0.019,0.033,AMBER,SIDE)
		var p := Vector3(0.175*s,0.255,0.074)
		f.block(p,Vector3(0.207,0.065,0.102),IRIS,0.018)
		f.wheel(p+Vector3.UP*0.045,0.059,0.167,AMBER,TOP)
		f.wheel(p+Vector3.UP*0.128,0.037,0.034,K.WHITE,TOP)
	for j in 4:
		var slope := 0.473 if j%2 else -0.473
		spark.block(Vector3((j-1.5)*0.079,0,0),Vector3(0.098,0.021,0.022),K.WHITE,0.006,Vector3(0,0,slope))
	spark.finish(rig,"Bridge",STRIKE,K.led(Color("f6baff"),2.14))

static func _ring(f: K, radius: float, thickness: float, depth: float, paint: Color, segments: int) -> void:
	for i in segments:
		var a := Vector2.from_angle(TAU*i/segments)
		var b := Vector2.from_angle(TAU*(i+1)/segments)
		f.profile(Vector3.ZERO,PackedVector2Array([a*(radius-thickness),a*radius,b*radius,
			b*(radius-thickness)]),depth,paint,Vector3.ZERO,0.003)

static func _astrolabe(f: K, rig: Node3D) -> void:
	var equator := K.new()
	_ring(equator,0.619,0.036,0.077,AMBER,20)
	var lunar := K.new()
	_ring(lunar,0.268,0.021,0.036,MAUVE,16)
	for i in 10:
		var a := i*TAU/10
		var d := Vector3(cos(a),sin(a),0)
		var r := Vector3(0,0,a)
		if i%2:
			equator.block(d*0.62,Vector3(0.021,0.057,0.034),GILT,0.006,r)
			continue
		equator.block(d*0.601,Vector3(0.088,0.112,0.112),BRONZE,0.019,r)
		equator.block(d*0.608,Vector3(0.067,0.079,0.139),AMBER,0.019,r)
		equator.wheel(d*0.608,0.036,0.159,IRIS)
	for i in range(-1,2):
		var loc := Vector3(cos(i*0.371),sin(i*0.371),0)*0.268
		var h := 0.079 if i==0 else 0.048
		lunar.block(loc,Vector3(h*0.57,h*2,0.042),GILT,0.019)
		lunar.block(loc,Vector3(h*2,h*0.57,0.048),AMBER,0.019)
		lunar.wheel(loc,h*0.64,0.058,K.WHITE,Vector3(0,0,PI/4),4)
	# A pearl and golden crescent at opposite longitudes.
	var moon := Vector3.LEFT*0.242
	for i in 7:
		var a := PI*(i-3)/6.7
		var dp := Vector3(-cos(a),sin(a),0)
		var w := 0.043-0.009*absf(i-3)
		lunar.block(moon+dp*0.084,Vector3(w,0.054,0.057),AMBER,0.009,Vector3(0,0,-a))
	lunar.wheel(Vector3.UP*0.257,0.061,0.073,K.WHITE)
	lunar.wheel(Vector3.UP*0.257,0.042,0.11,K.PEARL)
	equator.finish(rig,"Equator",ORIGIN)
	lunar.finish(rig,"Epicycle",ORIGIN)
	for s in [-1,1]:
		f.block(Vector3(0,0.109*s,-0.141),Vector3(0.262,0.128,0.163),BRONZE,0.027)
		f.wheel(Vector3(0,0.109*s,-0.126),0.061,0.316,AMBER,SIDE)

static func _boiler(f: K, rig: Node3D) -> void:
	var gauge := K.new()
	var vent := K.new()
	for s: int in [-1,1]:
		var center := Vector3.RIGHT*0.559*s
		# Dial and moving pointer share a centre line, mirrored on the far face.
		for j in range(-5,6):
			var a := j*0.391
			var d := Vector3(0,cos(a),sin(a))
			var long := j%2==0
			f.block(METER+center+d*0.106,Vector3(0.016,0.034 if long else 0.019,0.014),
				SCARLET if j>=4 else INK,0.003,Vector3(a,0,0))
		var axis := center+Vector3.RIGHT*0.012*s
		gauge.block(axis+Vector3.UP*0.036,Vector3(0.018,0.151,0.022),SCARLET,0.008)
		gauge.wheel(axis,0.028,0.027,BRONZE,SIDE)
		gauge.wheel(axis,0.015,0.04,INK,SIDE)
		var chimney := Vector3(s*0.366,0.515,-0.366)
		for j in 8:
			var a := j*PI/4
			var d := Vector3(sin(a),0,cos(a))
			vent.block(chimney+d*0.119,Vector3(0.041,0.201,0.038),
				BRONZE,0.007,Vector3(0,a,0))
		vent.wheel(chimney+Vector3.UP*0.078,0.164,0.044,AMBER,TOP)
		vent.wheel(chimney+Vector3.UP*0.102,0.137,0.033,INK,TOP)
		vent.wheel(chimney+Vector3.UP*0.122,0.078,0.025,K.ORANGE,TOP)
		var at := Vector3(0.349*s,-0.179,0.103)
		f.wheel(at,0.042,0.435,SLATE)
		for i in 3:
			f.wheel(at+Vector3.BACK*(i-1)*0.148,0.077,0.063,AMBER)
			f.wheel(at+Vector3.BACK*((i-1)*0.148-0.026),0.061,0.042,BRONZE)
	var pin := Vector3(0,0.417,-0.556)
	f.wheel(pin,0.119,0.073,SLATE,TOP)
	f.wheel(pin+Vector3.UP*0.042,0.087,0.055,AMBER,TOP)
	var cap := K.new()
	cap.block(Vector3(0,0.015,0),Vector3(0.083,0.304,0.079),INK,0.009)
	for i in 4:
		cap.wheel(Vector3.UP*(0.018+i*0.038),0.065,0.023,SCARLET,Vector3(-1.37,0,0))
	cap.wheel(Vector3.UP*0.152,0.103,0.067,AMBER,TOP)
	cap.wheel(Vector3.UP*0.193,0.071,0.041,BRONZE,TOP)
	cap.finish(rig,"Poppet",pin)
	gauge.finish(rig,"Needles",METER)
	vent.finish(rig,"Valves")

static func _guides(f: K, rig: Node3D) -> void:
	var pusher := K.new()
	for s: int in [-1,1]:
		var anchor := Vector3(0.349*s,-0.081,-0.113)
		f.wheel(anchor,0.09,0.207,SLATE,SIDE)
		f.wheel(anchor+Vector3.RIGHT*0.099*s,0.067,0.064,AMBER,SIDE)
		var jaw := K.new()
		for j in 6:
			var a := 0.391*j-0.863
			var at := Vector3(s*(cos(a)*0.571-0.349),0.086,0.429+sin(a)*0.571)
			var rot := Vector3(0,-s*a,0)
			jaw.block(at,Vector3(0.091,0.093,0.232),SLATE if j==0 else TEAL,0.017,rot)
			jaw.block(at+Vector3.UP*0.052,Vector3(0.073,0.041,0.231),AMBER if j in [0,5] else SPRING,0.013,rot)
			if j==0 or j==5:
				jaw.wheel(at+Vector3.UP*0.074,0.036,0.025,K.WHITE,TOP)
		var base := Vector3(0.042*s,0.036,0.043)
		jaw.block(base,Vector3(0.119,0.139,0.216),SLATE,0.03,Vector3(0,0.641*s,0))
		jaw.wheel(base+Vector3.UP*0.072,0.057,0.051,K.WHITE,TOP)
		jaw.finish(rig,"Jaw%d"%int(s>0),anchor)
		pusher.block(Vector3(0.264*s,-0.013,0.389),Vector3(0.13,0.067,0.603),K.PEARL,0.012)
		pusher.block(Vector3(0.264*s,0.012,0.389),Vector3(0.099,0.034,0.585),INK,0.009)
		for j in 3:
			for i in [-1,1]:
				pusher.block(Vector3(0.264*s+0.018*i,0.034,0.242+0.114*j),Vector3(0.053,0.018,0.029),
					SPRING,0.006,Vector3(0,0.648*i,0))
	pusher.wheel(Vector3(0,-0.021,0.266),0.217,0.079,TEAL,TOP)
	pusher.wheel(Vector3(0,0.014,0.266),0.162,0.036,AMBER,TOP)
	pusher.wheel(Vector3(0,0.034,0.266),0.107,0.022,SPRING,TOP)
	pusher.finish(rig,"Rack")

static func animate(p: Array[Node3D], kind: int, time: float, hit: float, fill: float, rank: int) -> void:
	match kind:
		Gun.FAN:
			for i in 5:
				var k := i-2
				var f := smoothstep(0.13*absf(k),0.923,fill)
				var open := 0.368+0.102*f+hit*0.208+0.023*rank
				var lean := -0.569+0.178*f-0.37*hit+0.052*sin(time*4.29+i)
				p[i].basis = Basis(Vector3.RIGHT,lean)*Basis(Vector3.BACK,-k*open)
		Gun.LASER:
			for i in 4:
				var yaw := Basis(Vector3.BACK,i*PI*0.5)
				var gap := clampf(fill*0.323+hit*0.963,0.0,1.1)
				p[i].position = yaw*Vector3(0.349+0.191*gap,0,0.612+0.072*gap)
				p[i].basis = yaw*Basis(Vector3.UP,0.351*gap-0.048)
		Gun.ARC:
			var angle := 0.313+0.056*sin(time*4.3)-0.241*fill+hit*0.657
			p[0].rotation.z = angle
			p[1].rotation.z = -angle
			p[2].position = STRIKE+Vector3.UP*0.239*cos(angle)
			p[2].scale.x = (0.109+0.239*sin(angle))/0.161
			p[2].scale.y = 0.72+0.366*fill+0.211*sin(time*53.713)+hit*0.603
		Gun.GRAVITY:
			var unfold := 1.0+0.049*fill+0.102*hit
			p[0].basis = (Basis(Vector3.BACK,-time*1.57-0.691*hit)
				*Basis(Vector3.RIGHT,-0.919+0.405*hit)*Basis(Vector3.BACK,1.3*time)).scaled(Vector3.ONE*unfold)
			p[1].basis = Basis(Vector3.BACK,time*(1.307+0.23*rank))*Basis(Vector3.RIGHT,0.71*sin(time*1.217))
			p[1].rotate_object_local(Vector3.UP,0.47*hit+0.15*fill)
		Gun.MORTAR:
			p[0].rotation.x = -1.187+fill*2.24+hit*2.591+0.087*sin(time*29.87)
			p[1].position.y = -0.043+0.021*fill+0.103*hit
			p[2].position.y = 0.378+0.057*fill+0.099*hit+0.018*sin(time*18.177)
		Gun.BLADE:
			for j in 2:
				var s := -1 if j==0 else 1
				p[j].rotation.y = s*(0.092+0.139*fill+0.454*hit)
				p[j].rotation.x = 0.201*hit
			p[2].position.z = 0.03*fill+0.169*hit
