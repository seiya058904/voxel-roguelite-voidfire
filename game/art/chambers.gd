extends RefCounted
## Local +Z runs down the bore. Pins are fixed in the receiver, so the lids,
## fins and individual petals move as rigid parts instead of stretching.
const K := preload("kit.gd")
const Clockwork := preload("clockwork.gd")
const Gun := preload("res://battle/build.gd").Gun
const DARK := Color("211e35")
const STEEL := Color("514766")
const HONEY := Color("ffc33f")
const BRASS := Color("bf5411")
const BERRY := Color("bf142e")
const VERMILION := Color("ff3328")
const FIR := Color("00684d")
const JADE := Color("02ffaf")
const ICE := Color("4deeff")
const BLUE := Color("133892")
const SIDE := Vector3(0,PI/2,0)
const TOP := Vector3(-PI/2,0,0)
const SPINDLE := Vector3(-0.37,-0.008,-0.317)
const BLADE := Vector3(0,-0.087,-0.364)
const LID := Vector3(0,0.433,-0.428)
var pieces: Array[Node3D] = []

static func build(frame: K, rig: Node3D, kind: int) -> void:
	match kind:
		Gun.WHEEL: _feed(frame,rig)
		Gun.RAIL: _rudders(frame,rig)
		Gun.ROCKET: _release(frame,rig)
		Gun.FROST: _lotus(frame,rig)
		_: Clockwork.build(frame,rig,kind)

static func _feed(f: K, rig: Node3D) -> void:
	var belt := K.new()
	for side in [-1,1]:
		var port := SPINDLE+Vector3(0,0,side*0.248)
		f.block(port,Vector3(0.123,0.194,0.168),DARK,0.022)
		f.block(port+Vector3.LEFT*0.035,Vector3(0.112,0.143,0.143),BRASS,0.016)
		f.wheel(port+Vector3.LEFT*0.116,0.088,0.084,HONEY,SIDE,8)
		f.wheel(port+Vector3.LEFT*0.165,0.046,0.031,DARK,SIDE,6)
	# A bent feed of brass cartridges with dark links and silver primers.
	for j in 11:
		var a := PI*(j+0.5)/11.0
		var p := Vector3(-0.103-0.103*sin(a),-0.422*sin(a),0.243*cos(a))
		var rot := Vector3(atan2(sin(a)*0.243,0.422*cos(a)),0,0)
		var l := (0.422*absf(cos(a))+0.243*absf(sin(a)))*0.273
		belt.block(p,Vector3(0.158,l,0.073),DARK,0.009,rot)
		belt.wheel(p,0.049,0.171,HONEY if j%3 else BRASS,SIDE)
		belt.wheel(p+Vector3.LEFT*0.074,0.053,0.036,BRASS,SIDE)
		belt.wheel(p+Vector3.LEFT*0.093,0.034,0.021,HONEY,SIDE)
		belt.wheel(p+Vector3.LEFT*0.105,0.017,0.012,STEEL,SIDE)
	belt.finish(rig,"Magazine",SPINDLE)
	var latch := K.new()
	var hinge := Vector3(0.187,0.338,-0.461)
	f.wheel(hinge,0.094,0.152,DARK,SIDE)
	for side in [-1,1]:
		f.wheel(hinge+Vector3.RIGHT*side*0.093,0.052,0.043,HONEY,SIDE)
	latch.block(Vector3(0,0.094,0),Vector3(0.058,0.222,0.052),HONEY,0.012)
	latch.block(Vector3(0,0.203,0),Vector3(0.087,0.123,0.088),VERMILION,0.017)
	latch.block(Vector3(0,0.253,0),Vector3(0.088,0.035,0.093),BERRY,0.014)
	latch.finish(rig,"Governor",hinge)
	for i in 3:
		f.block(Vector3(0.248,0.286,-0.068-i*0.092),Vector3(0.099,0.064,0.042),DARK,0.007)
		f.block(Vector3(0.247,0.322,-0.061-i*0.092),Vector3(0.088,0.033,0.029),BRASS,0.006)

static func _rudders(f: K, rig: Node3D) -> void:
	for j in 2:
		var wing := K.new()
		for side: int in [-1,1]:
			var x := side*0.397
			var at := Vector3(x,0,0)
			if j==0:
				f.wheel(at+BLADE,0.164,0.181,FIR,SIDE)
				f.wheel(at+BLADE+Vector3.RIGHT*side*0.098,0.137,0.058,HONEY,SIDE)
				f.wheel(at+BLADE+Vector3.RIGHT*side*0.129,0.105,0.032,DARK,SIDE,6)
				f.wheel(at+BLADE+Vector3.RIGHT*side*0.151,0.076,0.022,JADE,SIDE,6)
				f.block(Vector3(0.199*side,0.248,-0.367),Vector3(0.127,0.123,0.353),FIR,0.023)
				for k in 3:
					f.block(Vector3(0.209*side,0.306,-0.246-0.087*k),Vector3(0.097,0.038,0.04),HONEY,0.009)
			wing.profile(at,PackedVector2Array([Vector2(-0.027,-0.056),Vector2(0.497,-0.091),
				Vector2(0.651,0.068),Vector2(0.157,0.134),Vector2(-0.011,0.089)]),0.096,FIR,SIDE,0.007)
			wing.profile(at+Vector3.RIGHT*side*0.052,PackedVector2Array([
				Vector2(0.047,-0.043),Vector2(0.498,-0.067),Vector2(0.628,0.065),Vector2(0.146,0.112)]),
				0.037,HONEY,SIDE,0.006)
			wing.profile(at+Vector3.RIGHT*side*0.074,PackedVector2Array([
				Vector2(0.116,-0.019),Vector2(0.469,-0.039),Vector2(0.562,0.044),Vector2(0.174,0.084)]),
				0.018,K.WHITE,SIDE,0.004)
			wing.block(at+Vector3(0.088*side,0.016,-0.286),Vector3(0.019,0.044,0.137),FIR,0.008,
				Vector3(-0.113,0,0),0.003)
		wing.finish(rig,"Fin%d"%j,BLADE)

static func _release(f: K, rig: Node3D) -> void:
	for i in 2:
		var x := (2*i-1)*0.172
		var vent := Vector3(x,0.447,-0.285)
		f.wheel(vent,0.117,0.075,DARK,TOP)
		f.wheel(vent+Vector3.UP*0.032,0.093,0.031,HONEY,TOP)
		f.wheel(vent+Vector3.UP*0.052,0.071,0.016,DARK,TOP)
		for k in 3:
			f.block(vent+Vector3(0,0.063,(k-1)*0.034),Vector3(0.117,0.014,0.013),BRASS,0.003)
		f.wheel(LID+Vector3.RIGHT*x,0.075,0.32,BRASS,SIDE)
		var shutter := K.new()
		shutter.block(Vector3(0,0.045,0.058),Vector3(0.128,0.145,0.059),DARK,0.012)
		shutter.block(Vector3(0,0.107,0.193),Vector3(0.278,0.062,0.356),BERRY,0.021)
		shutter.block(Vector3(0,0.126,0.323),Vector3(0.271,0.062,0.056),HONEY,0.015)
		shutter.block(Vector3(0,0.147,0.156),Vector3(0.207,0.042,0.191),VERMILION,0.011)
		shutter.block(Vector3(0,0.166,0.156),Vector3(0.102,0.026,0.102),HONEY,0.012,Vector3(0,PI/4,0))
		shutter.block(Vector3(0,0.064,0.209),Vector3(0.193,0.03,0.168),DARK,0.012)
		shutter.finish(rig,"Vent%d"%i,LID+Vector3.RIGHT*x)
		for j in 4:
			f.block(Vector3((2*i-1)*0.356,0.193,-0.432-j*0.043),Vector3(0.059,0.231,0.022),BRASS,0.006)

static func _lotus(f: K, rig: Node3D) -> void:
	for i in 6:
		var a := TAU*(i+0.5)/6
		var v := Vector3(cos(a),sin(a),0)
		var joint := v*0.353+Vector3.BACK*0.041
		var tangent := (Basis(Vector3.BACK,a)*Basis(Vector3.RIGHT,-PI/2)).get_euler()
		f.wheel(joint,0.094,0.17,BRASS,tangent)
		f.wheel(joint+v*0.061,0.061,0.184,HONEY,tangent)
		var plate := K.new()
		var rot := Vector3(0,-PI/2,0)
		plate.profile(Vector3.ZERO,PackedVector2Array([Vector2(0,-0.052),
			Vector2(0.219,-0.164),Vector2(0.39,-0.116),Vector2(0.569,0),Vector2(0.39,0.116),
			Vector2(0.219,0.164),Vector2(0,0.052)]),0.098,BLUE,rot)
		plate.profile(Vector3.RIGHT*0.047,PackedVector2Array([Vector2(0.03,-0.028),
			Vector2(0.211,-0.128),Vector2(0.364,-0.098),Vector2(0.546,0),Vector2(0.364,0.098),
			Vector2(0.211,0.128),Vector2(0.03,0.028)]),0.044,K.WHITE,rot,0.009)
		plate.profile(Vector3.RIGHT*0.075,PackedVector2Array([Vector2(0.115,0),
			Vector2(0.248,-0.057),Vector2(0.462,0),Vector2(0.248,0.057)]),0.021,ICE,rot,0.005)
		plate.profile(Vector3.LEFT*0.051,PackedVector2Array([Vector2(0.087,0),
			Vector2(0.201,-0.126),Vector2(0.369,-0.074),Vector2(0.472,0),Vector2(0.369,0.074),
			Vector2(0.201,0.126)]),0.033,ICE,rot,0.007)
		plate.profile(Vector3.LEFT*0.068,PackedVector2Array([Vector2(0.217,0),
			Vector2(0.298,-0.047),Vector2(0.512,0),Vector2(0.298,0.047)]),0.023,K.WHITE,rot,0.004)
		plate.finish(rig,"Petal%d"%i,joint)

func connect_pins(rig: Node3D, kind: int) -> void:
	match kind:
		Gun.WHEEL:
			pieces.assign([rig.get_node("Magazine"),rig.get_node("Governor")])
		Gun.RAIL:
			for i in 2: pieces.append(rig.get_node("Fin%d"%i))
		Gun.ROCKET:
			for i in 2: pieces.append(rig.get_node("Vent%d"%i))
		Gun.FROST:
			for i in 6: pieces.append(rig.get_node("Petal%d"%i))
		_: Clockwork.fit(pieces,rig,kind)

func animate(kind: int, time: float, hit: float, charge: float, rank: int) -> void:
	match kind:
		Gun.WHEEL:
			pieces[0].rotation.z = -0.055-0.089*hit-0.032*sin(time*9.68)
			pieces[1].rotation.x = -0.616+0.691*hit+0.277*charge
		Gun.RAIL:
			var opening := 0.432+0.38*charge+0.447*hit
			pieces[0].rotation.x = opening+rank*0.056
			pieces[1].rotation.x = -opening*0.741
		Gun.ROCKET:
			for i in 2:
				pieces[i].rotation.x = -0.042-1.06*smoothstep(0.27+i*0.11,1.1,charge+hit*1.246)
		Gun.FROST:
			for i in 6:
				var a := TAU*(i+0.5)/6
				var load := smoothstep(0.27+0.06*(i%3),1.0,charge)
				var arc := 0.192+0.364*load+0.521*hit+0.041*sin(3.6*time+i*1.83)
				pieces[i].basis = Basis(Vector3.BACK,a)*Basis(Vector3.UP,arc)
		_: Clockwork.animate(pieces,kind,time,hit,charge,rank)
