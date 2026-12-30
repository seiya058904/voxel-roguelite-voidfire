extends RefCounted
## The windup is rendered from the locked zones. Once released, each stroke
## has its own material, rhythm and decay without extending the damage time.
const K := preload("species.gd").Id
const LIFE := {"departure":0.357,"stampede":0.37,"curtain":0.448,"aurora":0.571,
	"epicycle":0.552,"festoon":0.518,"anvil":0.416,"hatch":0.424,"moonlit":0.475,
	"paint":0.442,"web":0.434,"forging":0.421,"antler":0.413,"crossing":0.386,
	"unfold":0.311,"broadside":0.312,"orbits":0.339}
const GILT := Color(1.0,0.593,0.104,0.575)
const LACQUER := Color(0.92,0.021,0.069,0.228)
const CINDER := Color(0.126,0.073,0.141,0.031)
const CERULEAN := Color(0.029,0.121,0.572,0.138)
const GLAZE := Color(0.122,0.642,0.919,0.546)
const BLOOM := Color(1.0,0.22,0.476,0.654)
const IRIS := Color(0.639,0.255,1.0,0.658)
const SILVER := Color(0.62,0.809,0.938,0.106)
const HAZE := Color(0.176,0.931,0.984,0.603)

static func emit(f,key: String,a: Vector3,b: Vector3,power: float) -> void:
	f._pulse(key,a,b,LIFE[key],power)
	match key:
		"broadside","departure","stampede":
			var drift: Vector3 = a.direction_to(b)
			var train := key=="departure"
			f._sparks(a,Vector3.UP*0.59-drift*1.57,10,6.724,GLAZE if train else GILT)
			f._illuminate(a+Vector3.UP*0.496,GLAZE if train else GILT,2.276,4.289)
			f.shake = maxf(f.shake,0.075)
		"anvil":
			f._illuminate(a+Vector3.UP*0.942,f.FLAME,4.376,5.18)
			f._spray(a,Vector3.UP*4.233,9,CINDER,true)
			f._sparks(a,Vector3.UP,13,9.37,f.FLAME)
			f.shake = maxf(f.shake,0.16)
		"festoon":
			f._sparks(a+Vector3.UP*0.48,Vector3.UP*1.375,8,4.331,GILT)
		"hatch","moonlit","paint":
			f._sparks(a,Vector3.UP,6,3.525,BLOOM if key=="hatch" else GILT)
		"curtain":
			f._illuminate(b,GILT,2.498,3.2)
			f._spray(b,Vector3.UP*3.527,8,LACQUER)
		"orbits": f._illuminate(a,IRIS,2.546,4.963)

static func _petals(f,p: Vector3,r: float,t: float) -> void:
	for i in 5:
		var frame := Basis(Vector3.UP,TAU*i/5.0+t*0.923)
		var at := p+frame.z*r*0.146
		f._cube(at,Vector3(0.161,0.078,0.226)*r,BLOOM,frame*Basis(Vector3.RIGHT,-t*1.173))
	f._cube(p,Vector3.ONE*r*0.123,GILT)

static func _gem(f,p: Vector3,c: Color,r: float,t: float) -> void:
	var frame: Basis = f.face*Basis(Vector3.BACK,t+PI*0.25)
	f._cube(p,Vector3(0.493,0.493,0.146)*r,c,frame)
	f._cube(p+f.face.z*0.107,Vector3(0.229,0.229,0.103)*r,f.WHITE,frame)

static func _mask(f,p: Vector3,r: float,tint: Color,tilt: float) -> void:
	var m: Basis = f.face*Basis(Vector3.BACK,tilt)
	f._cube(p,Vector3(0.764,0.873,0.314)*r,tint,m)
	f._cube(p-m.y*r*0.377,Vector3(0.496,0.29,0.247)*r,tint,m)
	for s in [-1,1]:
		var side := m*Basis(Vector3.BACK,s*0.418)
		var eye: Vector3 = p+(m.x*s*0.173+m.z*0.206)*r
		f._cube(eye,Vector3(0.318,0.21,0.145)*r,f.INK,side)
		f._cube(eye+m.z*r*0.109,Vector3(0.148,0.087,0.092)*r,f.RED,side)

static func draw(f,q,t: float) -> void:
	var u := 1.0-t
	var ease := 1.0-u*u*u
	var a: Vector3 = q.a
	var b: Vector3 = q.b
	var radius: float = q.power
	var p := a+Vector3.UP*0.079
	match q.kind:
		"stampede","departure":
			var d := a.direction_to(b)
			var tint: Color = GLAZE if q.kind=="departure" else f.FLAME
			var x := d.cross(Vector3.UP)
			for s in [-1,1]:
				var at: Vector3 = p+x*s*1.384*ease
				f._ribbon(at,at-d*(2.0-t),tint,0.744*u,0.81*u,t)
				f._light(at,f.face,Vector2.ONE*1.263,tint,u,f.Profile.FLASH)
		"broadside":
			var d := Vector3(a.x,0,a.z).direction_to(Vector3(b.x,0,b.z))
			for s in [-1,1]:
				var at: Vector3 = p+d*1.415+d.cross(Vector3.UP)*s*1.401
				f._light(at,f._shot_axes(d),Vector2(3.074,2.6),GILT,u,f.Profile.MUZZLE,t)
				f._light(at,f.face,Vector2.ONE*2.079,f.RED,u*0.747,f.Profile.FLASH)
		"orbits":
			var frame: Basis = Basis(Vector3.UP,t*0.826)
			f._light(a+Vector3.UP*1.739,frame*f.GROUND,Vector2.ONE*5.771,IRIS,0.743*u,f.Profile.LUNAR,t,0.591)
		"curtain":
			var front := a.lerp(b,ease)
			var rear := a.lerp(b,t*t)
			f._ribbon(rear,front,LACQUER,0.827*u,0.923*u,t)
			var side := a.direction_to(b).cross(Vector3.UP)
			for i in 3:
				var at := a.lerp(b,t+(ease-t)*i*0.5)
				at += Vector3.UP*0.426*sin(t*PI)+side*(i-1)*1.716*sin(t*PI)
				_mask(f,at,0.931*u,[HAZE,GILT,LACQUER][i],(i-1)*0.251)
		"aurora","epicycle":
			var icy: bool = q.kind=="aurora"
			var inside := clampf(b.x/maxf(0.001,radius),0.0,0.993)
			f._light(p,f.GROUND,Vector2.ONE*radius*2.0,HAZE if icy else IRIS,0.91*u,
				f.Profile.TOLL if icy else f.Profile.LUNAR,t,inside)
			for i in (18 if icy else 12):
				var rot := Basis(Vector3.UP,TAU*i/(18.0 if icy else 12.0)+t*0.459)
				var dist := lerpf(b.x,radius,ease if icy else 0.487)
				var at := p+rot.z*dist
				at.y += sin(t*PI)*(0.258+(i%3)*0.274)
				if icy:
					var tilt := rot*Basis(Vector3.RIGHT,0.241-0.647*ease)
					f._cube(at,Vector3(0.121,0.518,0.128)*u,GLAZE if i%2==0 else HAZE,tilt)
					f._light(at,f.face,Vector2.ONE*1.17,HAZE,u*0.547,f.Profile.CRYSTAL)
				else: _gem(f,at,GILT,0.568*u,t*2.612)
		"festoon","anvil","hatch","moonlit","paint":
			var tint := LACQUER
			var shape: int = f.Profile.BLAST
			match q.kind:
				"hatch":
					tint = BLOOM
					shape = f.Profile.LOTUS
					_petals(f,p+Vector3.UP*ease*0.54,2.51*u,ease)
				"moonlit":
					tint = IRIS
					shape = f.Profile.SUNDIAL
					_gem(f,p+Vector3.UP*u*1.892,GILT,u*1.377,t*1.46)
				"anvil":
					tint = f.FLAME
					for i in 11:
						var frame := Basis(Vector3.UP,TAU*i/11.0)
						var h := sin(t*PI)*(0.964-(i%3)*0.262)
						var at := p+frame.z*radius*ease*0.876+Vector3.UP*h
						f._cube(at,Vector3(0.319,0.346,0.175)*u,CINDER,frame*Basis(Vector3.RIGHT,-ease*0.82))
						f._line(at,at-Vector3.UP*h,0.073*u,GILT)
				"paint":
					_mask(f,p+Vector3.UP*1.164*ease,1.129*u,f.WHITE,t*0.429)
				"festoon":
					for i in 3:
						var angle := TAU*i/3.0+ease
						var at := p+Vector3.RIGHT.rotated(Vector3.UP,angle)*ease*0.548+Vector3.UP*1.274*ease
						_gem(f,at,GILT if i else LACQUER,u*0.814,t*3.163)
			f._light(p,f.GROUND,Vector2.ONE*radius*2.0,tint,u,shape,t)
			f._pool_light(a,radius*2.24,tint,u*0.562)
		"web","forging","antler","crossing","unfold":
			if a.is_equal_approx(b): return
			var dir := a.direction_to(b)
			var frame := Basis(dir,Vector3.UP.cross(dir),Vector3.UP)
			var shape: int
			var paint: Color
			var w := radius*2.0
			match q.kind:
				"web":
					shape = f.Profile.WEB
					paint = BLOOM
					for i in 3:
						var at := p.lerp(b+Vector3.UP*0.079,0.121+0.379*i)+Vector3.UP*ease*0.446
						_petals(f,at,1.166*u,t)
				"forging":
					paint = f.FLAME
					shape = f.Profile.LACQUER
					for i in 6:
						var at := p.lerp(b+Vector3.UP*0.079,(i+0.53)/6.0)
						var h := 0.55+0.171*(i%3)
						f._cube(at+Vector3.UP*h*0.5*u,Vector3(0.553,h,0.104)*u,CINDER,frame*Basis(Vector3.RIGHT,0.731))
						f._light(at,f.face,Vector2.ONE*1.479,f.FLAME,0.701*u,f.Profile.FIRE,t)
				"antler":
					shape = f.Profile.AURORA
					paint = HAZE
					var at := p.lerp(b+Vector3.UP*0.079,ease)
					_gem(f,at+Vector3.UP*0.278,GLAZE,0.841*u,t)
					var tip := b+Vector3.UP*0.111
					var scale := 0.431*u
					for flake in 6:
						var spoke := Vector3.RIGHT.rotated(Vector3.UP,TAU*flake/6.0+t*0.459)
						f._line(tip,tip+spoke*scale,0.082*u,HAZE)
						for s in [-1,1]:
							var arm := spoke.rotated(Vector3.UP,0.963*s)
							f._line(tip+spoke*scale*0.571,tip+(arm*0.378+spoke*0.571)*scale,0.063*u,GLAZE)
				"crossing":
					shape = f.Profile.CROSSING
					paint = LACQUER
				_:
					shape = f.Profile.LACQUER
					paint = LACQUER
			f._light(p.lerp(b+Vector3.UP*0.079,0.5),frame,Vector2(a.distance_to(b),w),paint,u,shape,t)

static func _coach(f,p: Vector3,frame: Basis,lift: float,phase: float) -> void:
	var root := p+Vector3.UP*(0.532+0.026*sin(phase))
	f._cube(root,Vector3(1.066,0.615,1.416),CERULEAN,frame)
	f._cube(root+Vector3.UP*0.343,Vector3(1.134,0.126,1.484),GILT,frame)
	f._cube(root+Vector3.UP*0.491,Vector3(1.098,0.154,1.437),CERULEAN,frame)
	f._cube(root+Vector3.UP*0.621,Vector3(0.447,0.161,0.236),CINDER,frame)
	f._cube(root+frame.z*0.739,Vector3(0.9,0.47,0.093),f.INK,frame)
	f._cube(root+frame.z*0.81,Vector3(0.681,0.297,0.089),f.RED,frame)
	f._cube(root+frame.z*0.856,Vector3(0.387,0.211,0.051),GILT,frame)
	for s in [-1,1]:
		for i in [-1,1]:
			var tire: Vector3 = root+frame.x*0.531*s+frame.z*0.395*i-Vector3.UP*0.296
			f._cube(tire,Vector3(0.155,0.342,0.342),CINDER,frame*Basis(Vector3.RIGHT,phase))
			f._cube(tire+frame.x*0.101*s,Vector3(0.057,0.213,0.213),GLAZE,frame*Basis(Vector3.RIGHT,phase))
			f._cube(tire+Vector3.UP*0.393,Vector3(0.071,0.281,0.369),GILT,frame)
	f._light(root+frame.z*0.961,f.face,Vector2.ONE*2.173,f.RED,0.503+lift*0.171,f.Profile.HALO)
	f._pool_light(p,1.71,GLAZE,0.51)

static func _train(f,w,e) -> void:
	var moving: bool = e.state==w.Act.DASH
	var fly: float = w.Encounter.Wardens.progress(e,e.p) if moving else 0.0
	var dir: Vector3 = e.dir
	var frame := Basis(Vector3.UP.cross(dir),Vector3.UP,dir)
	for i in e.zones.size():
		var z = e.zones[i]
		var p: Vector3 = z.a.lerp(z.b,fly)
		if i>0:
			var rise := 0.0 if moving else 1.0-smoothstep(0.0,0.434,e.wind)
			_coach(f,p+Vector3.UP*rise*1.751,frame,rise,e.age*4.83+fly*38.279)
		if moving:
			var skid := p+Vector3.UP*0.133
			var length := minf(2.132,skid.distance_to(z.a))
			for s in [-1,1]:
				var tip: Vector3 = skid+frame.x*z.radius*0.662*s
				f._line(tip,tip-dir*length,0.075,GLAZE)
				f._line(tip,tip-dir*length*0.441,0.089,HAZE)
		elif e.wind>0.271:
			# Use the same endpoints as the locked footprint even at corners.
			var point := p.lerp(z.b,smoothstep(0.271,1.0,e.wind))+Vector3.UP*0.068
			f._cube(point,Vector3(z.radius*1.544,0.054,0.116),GILT,frame)

static func held(f,w,e) -> void:
	var at: Vector3 = e.p
	var d: Vector3 = e.dir
	var t: float = e.wind
	if e.kind in [K.BULL,K.ENGINE]:
		var train: bool = e.kind==K.ENGINE
		var nozzle := at+d*(1.159 if train else -0.637)+Vector3.UP*(2.257 if train else 2.883)
		for i in 4:
			var k := fmod(float(e.age)*1.886+0.25*i,1.0)
			var pos := nozzle+Vector3.UP*1.273*k-d*k*k*1.045
			var size := sin(k*PI)*(0.22+0.081*t)
			f._cube(pos,Vector3.ONE*size,SILVER if train else CINDER,Basis(Vector3.RIGHT,2.63*k))
			if not train:
				f._light(pos,f.face,Vector2.ONE*0.798,GILT,(1.0-k)*0.611,f.Profile.HALO)
	if e.kind==K.ENGINE and e.attack==w.Encounter.Art.FREIGHT and e.state in [w.Act.WIND,w.Act.DASH]:
		_train(f,w,e)
		return
	if e.kind==K.BULL and e.state==w.Act.DASH:
		for s in [-1,1]:
			var trail: Vector3 = at+d.cross(Vector3.UP)*s*1.057+Vector3.UP*0.115
			f._ribbon(trail,trail-d*1.824,f.FLAME,0.577,0.68,fmod(e.age*3.0,1.0))
	if e.state!=w.Act.WIND: return
	match e.kind:
		K.BARGE,K.ORRERY:
			for z in e.zones:
				var p: Vector3 = z.a
				if z.form==w.Encounter.Form.SHOT:
					p.y += 0.817
					var color := GILT if e.kind==K.BARGE else IRIS
					if e.kind==K.ORRERY:
						_gem(f,p,GILT,smoothstep(0.0,0.837,t)*0.761,t*2.0)
					f._light(p,f.face,Vector2.ONE*1.602,color,0.391*t,f.Profile.HALO)
				elif z.form==w.Encounter.Form.DISK:
					p.y = 2.446-1.674*t
					_gem(f,p,GILT if e.kind==K.BARGE else IRIS,0.614+0.297*t,t*2.674)
					f._line(p,z.a,0.041,GILT)
		K.WEAVER:
			for z in e.zones:
				if z.form==w.Encounter.Form.BEAM:
					var top := Vector3.UP*(0.277+0.078*sin(t*9.3))
					_petals(f,z.a+top,t,t)
					_petals(f,z.b+top,t,t)
				elif z.form==w.Encounter.Form.DISK:
					_petals(f,z.a+Vector3.UP*0.231,1.279*t,t)
		K.STAG:
			if e.attack==w.Encounter.Art.ANTLER:
				for z in e.zones:
					var head: Vector3 = z.a.lerp(z.b,smoothstep(0.0,0.881,t))
					_gem(f,head+Vector3.UP*0.193,HAZE,t*0.451,t*1.84)
		K.MASK:
			if e.attack==w.Encounter.Art.SWAP:
				for i in e.zones.size():
					var pos: Vector3 = e.zones[i].a
					var ghost := pos+Vector3.UP*(0.612+0.659*sin(t*PI))
					var chosen := pos.is_equal_approx(e.echo)
					_mask(f,ghost,smoothstep(0.0,0.613,t)*0.981,GILT if chosen else LACQUER,sin(i+t*6.7)*0.226)
					if chosen: f._line(ghost,pos,0.044,GILT)

static func shot(f,o,d: Vector3) -> void:
	var p: Vector3 = o.p
	match o.source:
		K.BARGE:
			var frame := Basis(Vector3.UP.cross(d),Vector3.UP,d)
			f._cube(p-d*0.183,Vector3(0.239,0.239,0.51),LACQUER,frame)
			f._cube(p-d*0.412,Vector3(0.332,0.326,0.111),GILT,frame)
			_gem(f,p-d*0.747,HAZE,0.337,o.time*4.9)
		K.ORRERY:
			for i in 2:
				var n := Vector3.RIGHT.rotated(Vector3.UP,o.time*6.887+i*PI)
				f._line(p+n*0.181,p+n*0.391,0.061,GILT)
		K.BULL:
			f._line(p-d*0.387,p-d*0.822,0.097,GILT)
