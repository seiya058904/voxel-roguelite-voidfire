extends RefCounted
## Deployables are drawn into the same solid / light buffers as the muzzle flashes.
## Source is one live Order per entity. No independent timers or spawned nodes.
const Devices := preload("devices.gd")
const Gun := Devices.Gun
const MINT := Color(0.037,1,0.67,0.47)
const GOLD := Color(1,0.536,0.051,0.68)
const CREAM := Color(1,0.852,0.381,0.69)
const IVORY := Color(0.981,0.979,0.86,0.39)
const CORAL := Color(1,0.066,0.015,0.57)
const RED := Color(0.72,0.023,0.012,0.12)
const NIGHT := Color(0.019,0.037,0.091,0.0)
const LAGOON := Color(0.007,0.462,0.312,0.08)
const BRASS := Color(0.963,0.43,0.031,0.14)
const TILES := Color(0.037,0.161,0.819,0.067)
const BLUE := Color(0.062,0.513,1.0,0.54)
const ULTRA := Color(0.133,0.039,1.0,0.51)
const LIME := Color(0.482,1,0.028,0.55)
const SILK := Color(1,0.039,0.501,0.58)
const TINT := {"kite":CORAL,"fort":GOLD,"mine":GOLD,"gate":BLUE,"clock":MINT,
	"dawn":CORAL,"lamp":LIME,"loom":SILK}
const LIFE := {"kite":0.146,"dive":0.204,"fort":0.195,"sentry":0.132,"mine":0.204,"cash":0.319,
	"gate":0.186,"transit":0.309,"clock":0.171,"rewind":0.27,"dawn":0.143,"sunmark":0.16,
	"lamp":0.204,"lantern":0.244,"loom":0.27,"pluck":0.284}

static func emit(f,key: String,a: Vector3,b: Vector3,power: float,rank: int) -> void:
	f._pulse(key,a,b,LIFE[key],power,rank)
	if TINT.has(key):
		var c: Color = TINT[key]
		f._sparks(a,a.direction_to(b)+Vector3.UP*0.16,7,5.6,c)
		f._illuminate(a,c,2.65,2.7)
	match key:
		"dive":
			f._sparks(a,b,5,6.3,CORAL if power>0 else MINT)
		"sentry":
			f._illuminate(a,GOLD,3.0,2.24)
			f._sparks(a,b.direction_to(a),4,3.98,GOLD)
		"cash":
			f._sparks(a,Vector3.UP,8,6.42,GOLD)
		"transit":
			f._sparks(a,a.direction_to(b),5,6.22,BLUE)
		"rewind":
			f._sparks(a,Vector3.UP,9,5.36,MINT)
			f._illuminate(a,MINT,2.2,2.5)
		"sunmark":
			f._sparks(a,Vector3.UP*1.33,5,4.632,CORAL)
		"pluck":
			f._illuminate(a,SILK,2.74,3.5)
			f._sparks(a,Vector3.UP,11,7.4,SILK)

static func draw(f,q,t: float) -> void:
	var a: Vector3 = q.a
	var b: Vector3 = q.b
	var u := 1.0-t
	var d := a.direction_to(b)
	if TINT.has(q.kind):
		var c: Color = TINT[q.kind]
		f._muzzle(q,t,d,c)
		var span: float = 1.43+0.121*q.rank
		f._light(a,f._shot_axes(d),Vector2(span,span)*u,c,0.638*u,f.Profile.HALO)
		if q.kind in ["gate","clock","loom","dawn"]:
			f._ribbon(a,b,c,0.483,0.587*u,t)
		return
	match q.kind:
		"dive":
			var tint := CORAL if q.power>0.0 else MINT
			f._light(a,f.face,Vector2.ONE*(1.83+t),tint,u,f.Profile.FLASH)
			for s: int in [-1,1]:
				f._line(a,a+b*1.08*t+f.face.x*s*0.681*t,0.11*u,tint)
		"sentry","lantern":
			var c := GOLD if q.kind=="sentry" else LIME
			var head := a.lerp(b,minf(1.0,t*2.24))
			f._light(a,f.face,Vector2.ONE*1.181,c,u*0.86,f.Profile.FLASH)
			f._line(a.lerp(head,t),head,0.054*sqrt(u),CREAM)
			_thread(f,a,b,c,0.429,0.83*u,t)
			if q.kind=="lantern":
				f._light(b,f.face,Vector2.ONE*1.589,c,0.71*u,f.Profile.HALO)
		"cash":
			for j in 6:
				var axis := Basis(Vector3.UP,j*TAU/6+0.425*t)
				var p: Vector3 = a+axis.x*float(q.power)*(0.21+0.62*t)+Vector3.UP*(1.44*sin(t*PI))
				f._cube(p,Vector3(0.241,0.233,0.049)*sqrt(u),GOLD,axis*Basis(Vector3.RIGHT,t*7.9+j))
		"transit":
			var p := a.lerp(b,1.0-u*u)
			f._ribbon(a,p,BLUE,0.847,u*0.76,t)
			for j in 3:
				var at := p-d*j*0.311
				f._light(at,f._shot_axes(d),Vector2(0.84,0.532)*sqrt(u),IVORY,u*0.448,f.Profile.CRYSTAL)
		"rewind":
			var p := a.lerp(b,t)
			f._ribbon(p,b,MINT,1.16,u*0.72,t)
			f._light(p+Vector3.UP*0.44,f.face,Vector2.ONE*(1.18+1.31*t),GOLD,0.78*u,f.Profile.FLASH)
			for i in 8:
				var axis := Basis(Vector3.UP,i*PI*0.25+t*0.83)
				var v := p+axis.x*(0.217+1.13*u)
				f._cube(v,Vector3(0.142,0.141,0.071)*u,CREAM,axis)
		"sunmark":
			f._light(a,f.face,Vector2(1.51,2.32),CORAL,u*0.598,f.Profile.FLASH)
			f._pool_light(a,2.98,GOLD,0.59*u)
		"pluck":
			f._light(a,f.face,Vector2.ONE*(2.05+1.32*t),SILK,0.79*u,f.Profile.FLASH)
			for j in 3:
				var v := b.rotated(Vector3.UP,j*TAU/3.0+t*0.39)
				f._line(a+v*(0.48*t),a+v*(1.13+t),0.095*u,SILK)

static func _thread(f,a: Vector3,b: Vector3,c: Color,width: float,alpha: float,t: float) -> void:
	var length := a.distance_to(b)
	if length<0.002: return
	var dir := a.direction_to(b)
	var side := dir.cross(f.face.z).normalized()
	if side.is_zero_approx(): side = f.face.x
	f._light(a.lerp(b,0.5),Basis(dir,side,dir.cross(side)),Vector2(length,width),c,alpha,f.Profile.SILK,t)

static func held(f,devices: Devices) -> void:
	for o in devices.active:
		if o.age<0.0: continue
		var t := clampf(o.age/o.life,0.0,1.0)
		match o.gun.kind:
			Gun.KITE: _bird(f,o)
			Gun.FORT: _fort(f,o)
			Gun.MINE: _mine(f,o,t)
			Gun.GATE: _gate(f,o,t)
			Gun.CLOCK: _clock(f,o,t)
			Gun.DAWN: _dawn(f,o,t)
			Gun.LAMP: _lamp(f,o,t)
			Gun.LOOM: _web(f,o,t)

static func _bird(f,o: Devices.Order) -> void:
	var n := o.age/(o.life-0.106)
	var scale := (1.0-smoothstep(1.0,1.32,n))*0.86
	if scale<=0: return
	var p := o.pos
	var c := CORAL if o.side>0 else MINT
	var mat := RED if o.side>0 else LAGOON
	var heading := o.heading
	var up := Vector3.UP if absf(heading.y)<0.987 else Vector3.RIGHT
	var rot := Basis.looking_at(heading,up,true)*Basis(Vector3.BACK,o.side*0.46*sin(n*PI))
	var z := rot.z*scale
	var x := rot.x*scale
	f._cube(p,Vector3(0.19,0.131,0.842)*scale,mat,rot)
	f._line(p+z*0.321,p+z*0.574,0.122*scale,CREAM)
	for s in [-1,1]:
		var tip: Vector3 = p+x*0.614*s-z*0.224
		f._line(p+z*0.28,tip,0.143*scale,c)
		f._line(p-z*0.264,p+x*0.181*s-z*0.584,0.064*scale,IVORY)
		f._line(p+x*0.034*s-z*0.051,tip,0.101*scale,mat)
	var prev := p
	for j in 8:
		var step := maxf(0.0,n-(j+1)*0.076)
		var at := o.glide(minf(step,1))
		var w := 1.0-j/8.0
		if j>0 or n<=1.0:
			f._line(prev,at,0.068*w*scale,c)
			_thread(f,prev+rot.x*0.137*scale,at+rot.x*0.137*scale,c,0.231,0.567*w,n)
			f._ribbon(prev,at,c,0.613*scale,0.751*w,n)
		prev = at
		if step<=0: break
	f._pool_light(p,1.57,c,0.47*scale)

static func _fort(f,o: Devices.Order) -> void:
	var p := o.pos
	var size := 0.407+0.593*smoothstep(0.062,0.241,o.age)
	size *= 1.0-0.91*smoothstep(1.26,1.433,o.age)
	var aim := o.heading if not o.heading.is_zero_approx() else o.dir
	var rot := Basis.looking_at(aim,Vector3.UP,true)
	var up := Vector3.UP*size
	var body := p+up*0.722
	var roof := p+up*1.03
	var kick := smoothstep(0.213,0.313,o.timer-o.age) if o.count>0 else 0.0
	f._pool_light(p,2.61,GOLD,0.36*size)
	for i in 3:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3.0)
		f._line(p+d*0.637*size+up*0.09,p+up*0.506+d*0.17*size,0.126*size,GOLD)
	f._cube(body,Vector3(0.735,0.58,0.688)*size,RED,rot)
	f._cube(body+up*0.084,Vector3(0.757,0.173,0.711)*size,CREAM,rot)
	f._cube(roof,Vector3(1.035,0.116,1.05)*size,LAGOON,rot)
	f._cube(roof+up*0.127,Vector3(0.664,0.147,0.708)*size,LAGOON,rot)
	f._cube(roof+up*0.256,Vector3(0.149,0.207,0.149)*size,BRASS,rot)
	for i in range(-2,3):
		var axis: Vector3 = rot.x*0.156*i*size
		f._line(roof+up*0.249+axis,roof+up*0.079+rot.z*0.46*size+axis,0.054*size,MINT)
		f._line(roof+up*0.249+axis,roof+up*0.079-rot.z*0.46*size+axis,0.054*size,MINT)
	for j: int in range(4):
		var facing := rot*Basis(Vector3.UP,PI*0.5*j)
		f._cube(roof+facing.z*0.507*size-up*0.069,Vector3(1.012,0.047,0.054)*size,BRASS,facing)
		f._cube(body+(facing.z+facing.x)*0.327*size,Vector3(0.109,0.489,0.116)*size,NIGHT,facing)
	for j in [-1,1]:
		var base: Vector3 = body+up*0.063+rot.x*size*0.126*j
		f._line(base,base+rot.z*(0.64-kick*0.126)*size,0.131*size,NIGHT)
		for side in [-1,1]:
			var offset: Vector3 = (rot.x*j+rot.z*side)*0.438*size
			f._cube(roof+offset+up*0.096,Vector3(0.127,0.219,0.132)*size,GOLD,rot)

static func _mine(f,o: Devices.Order,t: float) -> void:
	var p := o.pos
	var landed := o.age>=o.timer
	var rot := Basis(Vector3.UP,0.73)*Basis(Vector3.RIGHT,0.0 if landed else (o.age/o.timer)*TAU)
	var r := 0.275 if o.count>0 else 0.37
	f._cube(p,Vector3(r*1.33,0.104,r*1.33),RED,rot)
	for j in 8:
		var axis := rot*Basis(Vector3.UP,j*PI*0.25)
		f._cube(p+axis.x*r*0.79,Vector3(r*0.48,0.142,r*0.75),GOLD,axis)
	f._cube(p+Vector3.UP*0.062,Vector3(0.16,0.075,0.16),NIGHT,rot)
	f._line(p,p+rot.z*0.679,0.096,RED)
	f._light(p,f.face,Vector2.ONE*1.39,GOLD,0.452+0.189*sin(t*34),f.Profile.HALO)
	var at := o.end+Vector3.UP*0.093
	var span := (1.6+0.2*o.gun.rank)*2.44
	f._light(at,f.GROUND,Vector2.ONE*span,GOLD,0.523 if landed else 0.29,f.Profile.MINE,t)

static func _gate(f,o: Devices.Order,t: float) -> void:
	var w := smoothstep(0.0,0.25,t)*(1.0-smoothstep(0.68,1.0,t))
	var dir := o.dir
	if dir.is_zero_approx(): dir = Vector3.RIGHT
	var facing := Basis.looking_at(dir,Vector3.UP,true)
	for j in (1 if o.pos.is_equal_approx(o.end) else 2):
		var p := (o.pos if j==0 else o.end)+Vector3.UP*1.174
		var c := BLUE if j==0 else MINT
		var axes := Basis(Quaternion(facing).slerp(Quaternion(f.face if f.face.determinant()>0 else Basis.IDENTITY),0.373))
		f._light(p,axes,Vector2(2.371*w,2.873),c,0.829*w,f.Profile.GATE,1-t if j else t)
		f._pool_light(p,3.931,c,0.57*w)
		for i in 6:
			var axis := axes*Basis(Vector3.BACK,t*1.71+TAU/6.0*i)
			f._cube(p+axis.x*0.956*w,Vector3(0.107,0.18,0.098)*w,IVORY,axis)
	if t<0.248: return
	for j in 7:
		var u := fposmod(t*1.41+0.143*j,1.0)
		var v := o.pos.lerp(o.end,u)+Vector3.UP*(1.124+0.227*sin(13.46*u+j))
		f._light(v,f._shot_axes(dir),Vector2(0.631,0.39),BLUE,w*0.69,f.Profile.CRYSTAL)

static func _clock(f,o: Devices.Order,t: float) -> void:
	var p: Vector3 = o.target.center()
	var origin := o.end+Vector3.UP*0.073
	var scale := 0.71+0.34*smoothstep(0.0,0.19,t)
	var crown := p+Vector3.UP*1.503
	f._light(crown,f.face,Vector2.ONE*1.943*scale,MINT,0.83,f.Profile.DIAL,t)
	f._light(origin,f.GROUND,Vector2.ONE*2.17,MINT,0.636,f.Profile.MINE,t)
	var to := p.slide(Vector3.UP)
	for j in [-1,1]:
		var offset: Vector3 = f.face.x*j*0.63
		f._ribbon(crown+offset,to+offset,MINT,0.373,0.334,t)
	if to.distance_squared_to(o.end)>0.041:
		_thread(f,origin,to+Vector3.UP*0.076,BLUE,0.371,0.562,t)

static func _dawn(f,o: Devices.Order,t: float) -> void:
	var start := o.end-o.dir*Devices.SWEEP+Vector3.UP*0.075
	var end := o.end+o.dir*Devices.SWEEP+Vector3.UP*0.075
	var p := o.pos+Vector3.UP*0.074
	var width := 1.021+o.gun.rank*0.192
	var lens := p+Vector3.UP*5.74
	var w := smoothstep(0.0,0.183,t)
	var axis := Basis(Vector3.UP,t*0.69+0.123)
	f._cube(lens,Vector3(0.487,0.392,0.501)*w,IVORY,axis)
	f._cube(lens+Vector3.UP*0.19*w,Vector3(0.339,0.119,0.344)*w,NIGHT,axis)
	f._cube(lens+Vector3.UP*0.246*w,Vector3(0.162,0.125,0.171)*w,BRASS,axis)
	f._cube(lens-Vector3.UP*0.233*w,Vector3(0.39,0.108,0.369)*w,BRASS,axis)
	for s: int in [-1,1]:
		var solar := lens+axis.x*s*0.681*w
		f._cube(solar,Vector3(0.573,0.063,0.805)*w,BRASS,axis)
		f._line(lens,lens+axis.x*s*0.483*w,0.101*w,BRASS)
		for i in 6:
			var offset := axis.x*0.261*(i%2-0.5)+axis.z*0.249*(floorf(i/2.0)-1.0)
			f._cube(solar+(offset+Vector3.UP*0.041)*w,Vector3(0.232,0.048,0.218)*w,TILES,axis)
	f._light(p,f.GROUND,Vector2.ONE*2.46*width,GOLD,0.91*w,f.Profile.RETICLE,t)
	_thread(f,p,end,GOLD,0.359,0.46*w,t)
	if o.age<Devices.OPEN:
		f._ribbon(lens,p,CORAL,0.443,w*0.69,t)
		return
	var hot := smoothstep(0.18,0.338,t)
	# A solid vertical beam could bisect the panda. This radiant core
	# inherits the same screen-space cutout as the other high-energy rays.
	f._ribbon(p,lens,CREAM,0.611+0.252*hot,0.882,t)
	f._ribbon(p,lens,CORAL,1.021,0.83,t)
	f._light(p,f.face,Vector2.ONE*2.46,GOLD,0.92,f.Profile.FLASH,t)
	var tail := p.move_toward(start,5.4)
	_thread(f,tail,p,CORAL,1.044,0.836,t)
	for j in 6:
		var at := p.lerp(tail,(j+1)/7.0)
		var size := 0.41+0.201*sin(j*2.737+t*19.91)
		f._cube(at+Vector3.UP*size*0.51,Vector3(0.122,size,0.159),CORAL,Basis(Vector3.RIGHT,0.26))

static func _lamp(f,o: Devices.Order,t: float) -> void:
	var p := o.pos
	var h := o.heading.slide(Vector3.UP).normalized()
	if h.is_zero_approx(): h = o.dir
	var axis := Basis.looking_at(h,Vector3.UP,true)
	var bob := sin(t*31)*0.067
	p.y += bob
	var size := 0.431+0.57*smoothstep(0.0,0.16,t)
	f._cube(p,Vector3(0.33,0.38,0.34)*size,CREAM,axis)
	f._cube(p+Vector3.UP*0.216,Vector3(0.257,0.127,0.287)*size,NIGHT,axis)
	f._line(p,p-Vector3.UP*0.397,0.077,RED)
	f._light(p,f.face,Vector2.ONE*(1.471+bob),LIME,0.748,f.Profile.HALO)
	for s: int in [-1,1]:
		var rot := axis*Basis(Vector3.BACK,s*(0.291+0.448*sin(t*38.47)))
		for j in [-1,1]:
			var wing := rot*Basis(Vector3.UP,s*j*0.481)
			var pt := p+wing.x*0.434*s
			f._cube(pt,Vector3(0.448,0.052,0.164)*size,LAGOON,wing)
			f._light(pt,wing*Basis(Vector3.RIGHT,PI/2),Vector2(0.72,0.336),LIME,0.656,f.Profile.CRYSTAL)
	for j in range(1,o.count):
		var cell := p-h*(j*0.261+0.344)+Vector3.UP*0.177*sin(t*22.91+j)
		f._cube(cell,Vector3.ONE*0.147,GOLD,axis)
		f._light(cell,f.face,Vector2.ONE*0.89,CREAM,0.47,f.Profile.HALO)
	if o.count==0:
		var previous := p
		for i in 6:
			var k := maxf(0.0,o.age/o.timer-i*0.082)
			var at := o.glide(k)
			f._line(previous,at,0.054*(1.0-i/6.0),LIME)
			previous = at
			if k<=0: break

static func _web(f,o: Devices.Order,t: float) -> void:
	var center := o.center()+Vector3.UP*0.76
	var pull := smoothstep(0.51,1,t)
	var alpha := 0.843-0.39*pull
	var open := minf(1.0,t*3.4)
	for i in o.pins.size():
		var a: Vector3 = o.pins[i].center()+Vector3.UP*0.44
		var b: Vector3 = o.pins[(i+1)%o.pins.size()].center()+Vector3.UP*0.44
		var p := o.start.lerp(a,open)
		f._light(p,f.face,Vector2(0.246,0.811),IVORY,alpha*0.69,f.Profile.CRYSTAL,t)
		if i<1 or o.pins.size()>2:
			_thread(f,p,o.start.lerp(b,open),SILK,0.72,alpha,t)
		if t>0.32:
			_thread(f,p,center,SILK,0.461,0.436,t)
			var tug := p.lerp(center,pull)
			f._light(tug,f.face,Vector2.ONE*0.832,SILK,alpha*0.679,f.Profile.FLASH)
	if t>0.452: f._pool_light(center,3.36,SILK,alpha*0.587)
