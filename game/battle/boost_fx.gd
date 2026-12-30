extends RefCounted
## A single visible gesture per trigger. Time comes from the combat pulse pool.
const Chip := preload("upgrades.gd").Id
const LIFE := {"parasol":0.47,"mend":0.53,"lionfrost":0.372,"bore":0.136,"skate":0.28,
	"petal":0.265,"harvest":0.157,"tailshot":0.155,"beat":0.29}
const BLUE := Color(0.037,0.471,1,0.51)
const CREAM := Color(1,0.763,0.322,0.34)
const PINK := Color(1,0.078,0.123,0.57)
const JADE := Color(0.076,0.94,0.523,0.57)

static func emit(f,key: String,a: Vector3,b: Vector3,power: float) -> void:
	f._pulse(key,a,b,LIFE[key],power)
	match key:
		"parasol","beat": f._illuminate(a+Vector3.UP,CREAM,1.8,2.7)
		"lionfrost": f._sparks(a+Vector3.UP*0.4,Vector3.UP,17,9.4,BLUE)
		"petal": f._sparks(a,Vector3.UP,7,7.2,PINK)
		"bore": f._sparks(a,Vector3.ZERO,6,6.0,CREAM)
		"mend": f._illuminate(a+Vector3.UP,JADE,1.5,2.6)

static func draw(f,q,t: float) -> void:
	var u := 1-t
	var a: Vector3 = q.a
	var b: Vector3 = q.b
	var expand := 1.0-u*u*u
	match q.kind:
		"parasol":
			# Open along the ribs, then the outer tiles break away and turn.
			var apex: Vector3 = f.hero+Vector3.UP*(2.037+0.37*t)
			for i in 12:
				var frame := Basis(Vector3.UP,i*TAU/12+t*0.84)
				var at := apex+frame.z*(0.163+1.33*expand)-Vector3.UP*(1.06-0.543*expand)
				f._line(apex,at,0.052*u,CREAM)
				f._cube(at,Vector3(0.684,0.097,0.329)*u,CREAM if i%2 else PINK,frame*Basis(Vector3.RIGHT,t*1.75))
			f._light(apex-Vector3.UP*0.38,f.GROUND,Vector2.ONE*3.41*expand,PINK,0.49*u,f.Profile.LOTUS,t)
		"mend":
			for i in 3:
				var d := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3+t*1.56)
				var p: Vector3 = f.hero+d*(1.36-0.71*t)+Vector3.UP*(0.41+1.61*t)
				f._cube(p,Vector3(0.426,0.119,0.099)*u,JADE,f.face)
				f._cube(p,Vector3(0.119,0.426,0.099)*u,JADE,f.face)
				f._light(p,f.face,Vector2.ONE*1.47,JADE,u*0.68,f.Profile.HALO)
		"lionfrost":
			a.y = 0.138
			f._ring(a,expand*q.power,BLUE,0.144*u,32)
			for i in 18:
				var r := Basis(Vector3.UP,i*TAU/18)
				var at := a+r.z*(0.3+expand*4.58)
				f._cube(at,Vector3(0.205,0.286,0.832)*u,f.FROST,r*Basis(Vector3.RIGHT,-0.51))
				f._light(at,r*f.face,Vector2.ONE*1.1,BLUE,u*0.92,f.Profile.CRYSTAL,t)
		"beat","skate":
			var color := CREAM if q.kind=="beat" else BLUE
			for i in 6:
				var r := Basis(Vector3.UP,i*PI/3+t*0.47)
				var at: Vector3 = f.hero+r.z*(0.69+expand*0.891)+Vector3.UP*(0.117+0.54*t)
				f._cube(at,Vector3(0.44,0.353,0.045)*u,color,r*Basis(Vector3.BACK,PI/4))
			f._pool_light(f.hero,3.71,color,u*0.39)
		"tailshot":
			var head := a.lerp(b,clampf(t*2.7,0,1))
			var end := a.lerp(b,t*t)
			f._line(end,head,u*0.074,CREAM)
			f._ribbon(end,head,BLUE,0.283,u*0.7,t)
			f._light(head,f.face,Vector2.ONE*0.834,CREAM,u,f.Profile.FLASH,t)
		"petal":
			for i in 8:
				var r := Basis(Vector3.UP,i*PI/4-0.3*t)
				var p := a+r.z*(0.16+1.73*expand)+Vector3.UP*(0.782*sin(t*PI)-t)
				f._cube(p,Vector3(0.146,0.123,0.537)*u,CREAM if i%2 else PINK,r)
				f._light(p,f.face,Vector2.ONE*0.846,PINK,u*0.63,f.Profile.HALO)
			f._light(a,f.GROUND,Vector2.ONE*(4.38*expand),PINK,0.936*u,f.Profile.LOTUS,t)
		"harvest":
			var axis: Basis = f._shot_axes(b.direction_to(a))
			f._light(a,axis,Vector2(2.7,1.98),JADE,1.26*u,f.Profile.CRESCENT,t)
		"bore":
			f._light(a,f.face,Vector2.ONE*(1.67+t),CREAM,u,f.Profile.RETICLE,t)

static func held(f,w) -> void:
	var m: PackedInt32Array = w.gear.modules
	if m[Chip.TRIPOD] and w.boosts.idle>=0.5:
		for j in 3:
			var r := Basis(Vector3.UP,j*TAU/3)
			var base: Vector3 = w.player+Vector3.UP*0.046
			for s in [-1,1]:
				f._line(base+r.z*0.931,base+r.z*1.265+r.x*0.249*s,0.061,CREAM)
	if m[Chip.PENDULUM]:
		for orb in w.orbs:
			if orb.hostile and Vector3(orb.p.x,0,orb.p.z).distance_squared_to(w.player)<=16.0:
				for j in 2:
					var at: Vector3 = orb.p-orb.v.normalized()*(0.29+0.238*j)
					f._cube(at,Vector3.ONE*(0.123-0.044*j),BLUE)
