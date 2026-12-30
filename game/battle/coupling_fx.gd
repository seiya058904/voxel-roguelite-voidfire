extends RefCounted
## Links use thin secondary paths. White-hot cores are reserved for the initiating gun.
const Chip := preload("upgrades.gd").Id
const LIFE := {"split":0.167,"reverse":0.216,"deflect":0.165,"duet":0.243,"reflect":0.145,
	"discharge":0.163,"cinder":0.22,"wasp":0.175,"snowfall":0.265,"seedfire":0.252,
	"seed":0.191,"intake":0.247,"eclipse":0.29,"feather":0.238,"bastion":0.291,"thread":0.178,"chill":0.22}
const BLUE := Color(0.03,0.524,1,0.55)
const ICE := Color(0.286,0.804,1,0.52)
const ALMOND := Color(1,0.786,0.462,0.52)
const TANGERINE := Color(1,0.216,0.016,0.56)
const ROSE := Color(1,0.047,0.393,0.51)
const MAUVE := Color(0.661,0.221,1,0.58)
const MINT := Color(0.04,0.835,0.524,0.47)
const LIME := Color(0.631,1,0.082,0.37)
const COLORS := {"split":ALMOND,"reverse":MINT,"deflect":ICE,"duet":MINT,"reflect":MAUVE,
	"discharge":BLUE,"cinder":TANGERINE,"wasp":ALMOND,"snowfall":ICE,"seedfire":TANGERINE,
	"seed":LIME,"intake":MAUVE,"eclipse":ALMOND,"feather":MINT,"bastion":TANGERINE,"thread":ROSE,"chill":ICE}

static func emit(f,key: String,a: Vector3,b: Vector3,power: float) -> void:
	f._pulse(key,a,b,LIFE[key],power)
	match key:
		"deflect","discharge": f._sparks(b,Vector3.UP,6,4.7,COLORS[key])
		"eclipse","bastion","seedfire":
			f._sparks(a,Vector3.UP,7,5.7,COLORS[key])
			f._illuminate(a+Vector3.UP*0.38,COLORS[key],1.83,2.47)

static func _strand(f,a: Vector3,b: Vector3,t: float,c: Color,width: float,gain: float) -> void:
	var d := a.direction_to(b)
	var side: Vector3 = f.face.z.cross(d).normalized()
	if side.is_zero_approx(): return
	f._light(a.lerp(b,0.5),Basis(d,side,d.cross(side)),Vector2(a.distance_to(b),width),c,gain,f.Profile.STITCH,t)

static func draw(f,q,t: float) -> void:
	var a: Vector3 = q.a
	var b: Vector3 = q.b
	var u := 1-t
	var c: Color = COLORS[q.kind]
	var ease := 1-u*u
	match q.kind:
		"split","reverse","reflect","discharge","chill":
			f._ribbon(a,b,c,0.264,u*0.69,t)
			var p := a.lerp(b,minf(1.0,t*2.7))
			if q.kind=="discharge":
				var bolt := a.lerp(b,0.41)+Vector3(0.261,0,0.088)
				f._line(a,bolt,u*0.071,c)
				f._line(bolt,b,u*0.063,ICE)
			else:
				f._line(a.lerp(b,t*t),p,0.068*u,c)
			f._light(p,f.face,Vector2.ONE*0.938,c,u,f.Profile.FLASH,t)
		"thread","intake":
			_strand(f,a,b,t,c,1.078,u)
			if q.kind=="intake":
				f._cube(a.lerp(b,t),Vector3.ONE*(0.178-0.08*t),MINT,Basis(Vector3.UP,t*7))
		"feather","wasp","seed":
			var d := a.direction_to(b)
			if d.is_zero_approx(): return
			var pos := a.lerp(b,ease)+Vector3.UP*(0.347*sin(PI*t))
			var rot := Basis(Quaternion(Vector3.BACK,d))
			f._cube(pos,Vector3(0.098,0.117,0.521)*u,c,rot)
			for s in [-1,1]:
				f._line(pos,pos+(rot.x*s*0.173-rot.z*0.13)*u,0.065*u,ALMOND)
			f._ribbon(a.lerp(b,t*t),pos,c,0.193,u*0.74,t)
		"duet":
			for i in 2:
				var r: Basis = f.face*Basis(Vector3.BACK,(-1.0 if i else 1.0)*(0.78+0.426*t))
				f._light(a,r,Vector2(2.491,1.444),c,u,f.Profile.CRESCENT,t)
		"deflect":
			var rot := Basis(Vector3.UP,t*0.71)
			for i in 4:
				var d := rot.z.rotated(Vector3.UP,i*PI/2.0)
				f._line(b+d*0.227*ease,b+d*0.737*ease,0.057*u,c)
			f._light(b,f.face,Vector2.ONE*(1.347*ease),c,u,f.Profile.SHIELD,t)
		"cinder","seedfire","snowfall","eclipse":
			a.y = 0.083
			f._light(a,f.GROUND,Vector2.ONE*q.power*2.0,c,0.781*u,f.Profile.WAVE,t)
			if q.kind=="eclipse":
				f._ribbon(a,a+Vector3.UP*9.33,ALMOND,0.343+0.814*u,0.868*u,t)
			var count := 6 if q.kind=="snowfall" else 8
			for i in count:
				var frame := Basis(Vector3.UP,i*TAU/count+0.277*t)
				var at: Vector3 = a+frame.z*q.power*ease*0.776
				at.y += 0.243*sin(t*PI)
				f._cube(at,Vector3(0.117,0.246,0.296)*u,c,frame)
		"bastion":
			for i in 4:
				var d := Vector3.RIGHT.rotated(Vector3.UP,i*PI/2)
				var start := a+Vector3.UP*0.471
				var head: Vector3 = start+d*q.power*clampf(t*3.4,0,1)
				f._line(start+d*q.power*t*t,head,0.081*u,ALMOND)
				f._ribbon(start,head,c,0.384,0.612*u,t)
				f._light(head,f.face,Vector2.ONE*0.81,c,u,f.Profile.FLASH,t)

static func mark(f,e,now: float) -> void:
	if e.hp<=0: return
	var above: Vector3 = e.center()+f.face.y*(e.radius+0.24)+f.face.z*e.radius
	if e.conduct_until>now:
		var p: Vector3 = above-f.face.x*0.17
		var size := 0.114*smoothstep(0.0,0.26,e.conduct_until-now)
		var tilt: Basis = f.face*Basis(Vector3.BACK,-0.62)
		f._cube(p,Vector3(size,size*2.42,size),ICE,tilt)
		f._light(p,f.face,Vector2.ONE*0.895,BLUE,0.63*size/0.114,f.Profile.HALO)
	if e.blade_until>now:
		var p: Vector3 = above+f.face.x*0.17
		var size := 0.082*smoothstep(0.0,0.26,e.blade_until-now)
		var tilt: Basis = f.face*Basis(Vector3.BACK,0.81)
		f._cube(p,Vector3(size,size*4.13,size),MINT,tilt)
		f._light(p,tilt,Vector2(0.831,0.47),MINT,size*5.9,f.Profile.CRESCENT,0.45)

static func held(f,w) -> void:
	for bond in w.arsenal.links.ties:
		if bond.victim.hp<=0 or bond.other.hp<=0: continue
		_strand(f,bond.victim.center(),bond.other.center(),bond.age,ROSE,0.81,0.41)
	for c in w.arsenal.links.active:
		var t: float = clampf(c.age/c.life,0,1)
		match c.id:
			Chip.COALS:
				var at: Vector3 = c.at+Vector3.UP*0.046
				f._light(at,f.GROUND,Vector2.ONE*c.radius*2.33,TANGERINE,0.677*(1-0.45*t),f.Profile.ASH,t)
			Chip.NEWT:
				var p: Vector3 = c.victim.center()+f.face.x*0.251+f.face.z*0.31
				f._cube(p,Vector3(0.144,0.212,0.126),TANGERINE,Basis(Vector3.BACK,0.78))
				f._light(p,f.face,Vector2.ONE*(0.797+0.427*t),TANGERINE,0.77,f.Profile.HALO)
			Chip.ECLIPSE:
				f._light(c.at+Vector3.UP*0.067,f.GROUND,Vector2.ONE*c.radius*2.217,ALMOND,0.98,f.Profile.SUNDIAL,t)
			Chip.CRANE:
				var at: Vector3 = c.path()
				var d: Vector3 = c.start.direction_to(c.at)
				var lateral := Vector3.UP.cross(d).normalized()
				var angle := sin(t*13)*0.241
				f._line(at-d*0.183,at+d*0.288,0.119,ALMOND)
				for s in [-1,1]:
					var tip: Vector3 = at+lateral*0.45*s+Vector3.UP*angle
					f._line(at,tip,0.111,ALMOND)
					f._line(tip,tip-d*0.132,0.087,MINT)
				f._ribbon(at-d*0.891,at,MINT,0.378,0.481,t)
