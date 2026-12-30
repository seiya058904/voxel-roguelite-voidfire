extends RefCounted
## Shared solids for all shells in flight. Face colours carry heat in alpha
## just like the other opaque VFX. The longitudinal axis of the rocket is +Z.
const K := preload("kit.gd")
const SEAL := Color(0.736,0.014,0.019,0.259)
const VARNISH := Color(0.491,0.016,0.008,0.051)
const HOT := Color(1.0,0.542,0.089,0.728)
const GILT := Color(0.992,0.416,0.03,0.326)
const SOOT := Color(0.104,0.035,0.065,0.094)

static func _cone(kit: K, start: float, end: float, r0: float, r1: float, c: Color) -> void:
	for i in 8:
		var a := (i+0.5)*TAU/8
		var b := (i+1.5)*TAU/8
		var u := Vector3(cos(a),sin(a),0)
		var v := Vector3(cos(b),sin(b),0)
		var color := c
		if i%2: color = Color(c.r*0.88,c.g*0.76,c.b*0.68,c.a)
		kit.surface.set_color(color)
		var p := Vector3.BACK*start
		var q := Vector3.BACK*end
		kit._tri(p+u*r0,p+v*r0,q+u*r1)
		if r1>0: kit._tri(q+u*r1,p+v*r0,q+v*r1)

static func missile() -> ArrayMesh:
	var k := K.new()
	_cone(k,-0.231,-0.146,0.116,0.151,VARNISH)
	_cone(k,-0.146,0.145,0.151,0.151,SEAL)
	_cone(k,0.145,0.221,0.153,0.132,GILT)
	_cone(k,0.221,0.339,0.132,0.068,HOT)
	_cone(k,0.339,0.422,0.068,0.0,GILT)
	k.wheel(Vector3.BACK*0.144,0.157,0.018,HOT)
	k.wheel(Vector3.FORWARD*0.165,0.151,0.031,GILT)
	k.wheel(Vector3.FORWARD*0.249,0.128,0.061,SOOT)
	k.wheel(Vector3.FORWARD*0.285,0.117,0.041,HOT)
	for i in 4:
		var rot := Basis(Vector3.BACK,PI*0.5*i)
		var pitch := rot*Basis(Vector3.RIGHT,-PI/2)
		k.profile(Vector3.ZERO,PackedVector2Array([Vector2(0.095,0.061),Vector2(0.149,0.093),
				Vector2(0.221,0.269),Vector2(0.221,0.322),Vector2(0.096,0.251)]),
				0.058,SEAL,pitch.get_euler(),0.005)
		k.block(rot*Vector3(0.21,0,-0.282),Vector3(0.044,0.075,0.068),GILT,0.008,rot.get_euler())
		k.block(rot*Vector3(0.144,0,0.031),Vector3(0.014,0.062,0.061),GILT,0.004,
				(rot*Basis(Vector3.RIGHT,PI*0.25)).get_euler())
	k.surface.index()
	return k.surface.commit()

static func slag() -> ArrayMesh:
	var k := K.new()
	k.block(Vector3.ZERO,Vector3.ONE*0.439,HOT,0.129,Vector3.ZERO,0.072)
	# Eight patches of solid crust with an incandescent vein between each.
	for i in 8:
		var corner := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
		var c := Color(0.914,0.103,0.009,0.423) if i%3 else Color(0.487,0.034,0.008,0.113)
		var s := 0.186+0.018*sin(i*6.73)
		k.block(corner*0.118,Vector3.ONE*s,c,0.049,corner*0.093,0.049)
	for i in 4:
		var axis := Basis(Vector3(0.7071068,0.7071068,0.0),PI/2*i+0.331)
		k.block(axis.z*0.21,Vector3(0.171,0.092,0.076),GILT if i%2 else HOT,0.028,axis.get_euler())
	k.surface.index()
	return k.surface.commit()

# Common cutting profile on the carriage and the spinning round. A single
# mesh carries a full disc, keeping the rim contiguous at glancing angles.
static func tooth(k: K, angle: float, tint: Color) -> void:
	var turn := (Basis(Vector3.UP,-angle)*Basis(Vector3.RIGHT,-PI/2)).get_euler()
	k.profile(Vector3.ZERO,PackedVector2Array([Vector2(0.336,-0.12),Vector2(0.467,-0.095),
		Vector2(0.523,-0.022),Vector2(0.558,0.12),Vector2(0.41,0.067),Vector2(0.36,0.022)]),
		0.122,tint,turn,0.009)

static func saw() -> ArrayMesh:
	var k := K.new()
	var top := Vector3(-PI/2,0,0)
	var rim := Color(0.158,0.967,0.102,0.4)
	var jade := Color(0.018,0.478,0.387,0.26)
	var silver := Color(1,0.886,0.641,0.512)
	k.wheel(Vector3.ZERO,0.442,0.129,rim,top,12)
	k.wheel(Vector3.UP*0.071,0.365,0.09,SOOT,top,12)
	k.wheel(Vector3.UP*0.119,0.235,0.074,GILT,top)
	k.wheel(Vector3.UP*0.155,0.145,0.064,jade,top)
	k.wheel(Vector3.UP*0.182,0.087,0.056,rim,top)
	for i in 8:
		var a := i*TAU/8
		tooth(k,a,silver)
		var at := Vector3(cos(a),0,sin(a))*0.302
		k.wheel(at+Vector3.UP*0.119,0.039,0.028,rim,top)
	k.surface.index()
	return k.surface.commit()
