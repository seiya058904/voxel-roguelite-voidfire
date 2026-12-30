extends RefCounted
## Two kinds of procession. The posted warning uses the same rail (including
## its trailing end) as the three carriages and the moving collision capsule.
const K := preload("species.gd").Id
const LIFE := {
	"foghorn":0.957,"glacierfall":0.989,"stationbell":0.934,"lastcall":0.992,
	"packice":0.651,"anchors":0.489,"snowflake":0.751,"harpoons":0.372,
	"platform":0.419,"departures":0.424,"terminal":0.386,"whistle":0.364,
	"strikehour":0.461,"barrier":0.354
}
const ICE := Color(0.042,0.411,0.976,0.481)
const GLEAM := Color(0.263,0.953,1.0,0.516)
const VEIL := Color(0.193,0.469,0.654,0.029)
const IRON := Color(0.087,0.065,0.143,0.034)
const LEMON := Color(0.99,0.467,0.052,0.44)
const BRAKE := Color(0.996,0.019,0.044,0.712)
const BRASS := Color(0.958,0.39,0.028,0.094)
const SIGNAL := Color(0.037,0.919,0.691,0.619)
const STRAW := Color(1.0,0.813,0.369,0.774)

static func emit(f,key: String,a: Vector3,b: Vector3,power: float) -> void:
	f._pulse(key,a,b,LIFE[key],power)
	match key:
		"foghorn","glacierfall","stationbell","lastcall":
			var cold := key in ["foghorn","glacierfall"]
			var finish := key in ["glacierfall","lastcall"]
			var tint := ICE if cold else LEMON
			f._illuminate(a+Vector3.UP*1.615,tint,6.31,8.78)
			f._sparks(a+Vector3.UP,Vector3.UP*3.417,26,8.091,GLEAM if cold else STRAW)
			f._spray(a,Vector3.UP*4.71,13,VEIL if cold else IRON,finish)
			f.shake = maxf(f.shake,0.164 if finish else 0.108)
		"packice","platform":
			var cold := key=="packice"
			var tint := GLEAM if cold else LEMON
			f._illuminate(a+Vector3.UP*0.474,tint,2.62,3.82)
			f._spray(a,Vector3.UP*2.46,7,VEIL if cold else IRON)
			f.shake = maxf(f.shake,0.039)
		"anchors","strikehour","barrier":
			var swing := key=="anchors"
			var tint := ICE if swing else LEMON
			f._illuminate(a.lerp(b,0.47)+Vector3.UP*0.621,tint,3.13,5.48)
			f._sparks(b,Vector3.UP*1.957-a.direction_to(b),9,4.129,GLEAM if swing else STRAW)
			f.shake = maxf(f.shake,0.091 if swing else 0.063)
		"departures","terminal":
			f._illuminate(a+Vector3.UP*0.6,LEMON,4.37,6.64)
			f._sparks(a+Vector3.UP*0.348,a.direction_to(b)*4.159,17,7.673,STRAW)
		"harpoons","whistle":
			f._sparks(a,a.direction_to(b),9,6.69,ICE if key=="harpoons" else LEMON)

static func _heading(a: Vector3,b: Vector3) -> Basis:
	var dir := b-a
	return Basis(Vector3.UP,atan2(dir.x,dir.z))

static func _berg(f,p: Vector3,r: float,v: Basis) -> void:
	if r<0.034: return
	var frame := v*Basis(Vector3.BACK,PI*0.25)
	var axis := frame*Basis(Vector3.UP,PI*0.25)
	var middle := p+v.y*0.718*r
	f._cube(middle,Vector3(0.793,0.793,0.572)*r,ICE,frame)
	f._cube(middle+v.y*0.194*r,Vector3(0.511,0.667,0.529)*r,GLEAM,axis)
	f._cube(middle+v.y*0.352*r+v.z*0.184*r,Vector3(0.583,0.071,0.092)*r,GLEAM,frame)
	f._cube(p+v.y*0.367*r,Vector3(0.417,0.81,0.374)*r,VEIL,v)

static func _clock(f,p: Vector3,r: float,face: Basis,t: float,gain: float) -> void:
	f._light(p,face*f.GROUND,Vector2.ONE*2.0*r,LEMON,gain,f.Profile.TIMECARD,t)
	for i in 12:
		var axis := face*Basis(Vector3.UP,PI*i/6.0)
		var at := p+axis.z*r*0.867
		var length := 0.093 if i%3 else 0.151
		f._cube(at,Vector3(r*0.020,0.068,r*length)*gain,LEMON,axis)
		if i%3==0: f._cube(at+Vector3.UP*0.066,Vector3(r*0.039,0.079,r*0.038)*gain,STRAW,axis)

static func _arrival(f,p: Vector3,t: float,cold: bool,finish: bool) -> void:
	var u := 1.0-t
	var roll := 1.0-u*u*u
	var size := roll*(8.541 if finish else 5.957)+0.457
	var base := Vector3(p.x,0.126,p.z)
	if cold:
		f._light(base,f.GROUND,Vector2.ONE*size*2.0,GLEAM,1.26*u,f.Profile.FLOE,t)
		for i in 18:
			var axis := Basis(Vector3.UP,TAU*i/18.0)
			var pos := base+axis.z*size*(0.877+0.112*cos(i*2.15))
			var h := sin(PI*t)*(1.079+0.613*sin(i*4.17))
			if i%3:
				var spin := axis*Basis(Vector3.RIGHT,0.21+0.613*roll)
				_berg(f,pos,h,spin)
			else:
				f._light(pos+Vector3.UP*h,f.face,Vector2.ONE*h*1.88,ICE,u,f.Profile.CRYSTAL,t)
	else:
		var spin := roll*1.513
		_clock(f,base,size,Basis(Vector3.UP,spin),t,1.134*u)
		for i in 12:
			var axis := Basis(Vector3.UP,spin+TAU*i/12.0)
			var h := sin(PI*t)*(1.579+0.613*sin(i*5.17))
			var pos := base+axis.z*size*0.884+Vector3.UP*h
			f._cube(pos,Vector3(0.206,0.481,0.217)*u,LEMON,axis)
			f._cube(pos+Vector3.UP*0.261*u,Vector3(0.267,0.118,0.259)*u,BRAKE,axis)
			f._line(pos,pos-Vector3.UP*h,0.021*u,STRAW)
	if finish:
		f._light(p+Vector3.UP*1.816,f.face,Vector2.ONE*10.83,ICE if cold else LEMON,1.26*u,f.Profile.FLASH)

static func _slash(f,a: Vector3,b: Vector3,r: float,kind: String,t: float) -> void:
	var u := 1.0-t
	var mid := a.lerp(b,0.5)
	var length := a.distance_to(b)
	var v := _heading(a,b)
	var chain := kind=="anchors"
	var freeze := chain or kind=="snowflake"
	var hand := kind=="strikehour"
	var tint := ICE if freeze else BRAKE
	f._light(mid+Vector3.UP*0.072,v*f.GROUND,Vector2(2*r,length+2*r),
		tint,1.39*u,f.Profile.FROZEN if freeze else f.Profile.SHUTTER,t,length/(2.0*r))
	if chain:
		var count := maxi(1,ceili(length/0.685))
		var anchor := b+Vector3.UP*0.142
		var hook := anchor-v.z*0.871
		f._line(anchor,hook,0.196*u,GLEAM)
		for side in [-1,1]:
			var fluke: Vector3 = anchor+v.x*0.681*side-v.z*0.481
			f._line(anchor,fluke,0.132*u,GLEAM)
			_berg(f,fluke,0.648*u,v*Basis(Vector3.RIGHT,-0.978))
		for i in count:
			var q := (i+0.5)/count
			var h := 0.061+0.309*absf(sin(7.57*t+q*3.612))*sin(PI*t)
			var at := a.lerp(b,q)+Vector3.UP*h
			var link := v*Basis(Vector3.BACK,i*PI*0.5+1.63*t)
			f._cube(at,Vector3(0.482,0.113,0.921)*u,BRASS,link)
			f._cube(at,Vector3(0.263,0.167,0.602)*u,GLEAM,link)
	elif freeze:
		var count := 4 if length>7.0 else 2
		for i in count:
			var q := (i+0.461+0.374*t)/count
			var p := a.lerp(b,q)
			var spin := v*Basis(Vector3.RIGHT,0.765+t)
			_berg(f,p,(0.659+0.273*sin(i*2.567))*u,spin)
	elif hand:
		var h := Vector3.UP*(0.104+0.373*u)
		f._line(a+h,b+h,r*u*0.517,LEMON)
		for side in [-1,1]:
			f._line(b+h,b+h-v.z*0.872+v.x*(side*r*0.719),0.146*u,STRAW)
	else:
		# Swing up the striped arm when the lane is struck.
		var base := a+Vector3.UP*0.159
		var span := (v.z*length)*u
		var arm := v*Basis(Vector3.RIGHT,-0.243*sin(PI*t))
		var h := Vector3.UP*0.322*u
		f._cube(base+h,Vector3(0.531,0.946,0.461)*u,IRON,v)
		f._cube(base+2*h,Vector3(0.57,0.172,0.481)*u,STRAW,v)
		for i in 9:
			var tip := base+h+arm.z*span.length()*(i+0.5)/9.0
			f._cube(tip,Vector3(0.219,0.33,length/8.57)*u,STRAW if i%2 else BRAKE,arm)

static func draw(f,q,t: float) -> void:
	var a: Vector3 = q.a
	var b: Vector3 = q.b
	var r: float = q.power
	var u := 1.0-t
	var base := a+Vector3.UP*0.096
	match q.kind:
		"foghorn","glacierfall","stationbell","lastcall":
			_arrival(f,a,t,q.kind in ["foghorn","glacierfall"],q.kind in ["glacierfall","lastcall"])
		"packice":
			f._light(base,f.GROUND,Vector2.ONE*2.0*r,ICE,u*1.489,f.Profile.FLOE,t)
			for i in 6:
				var side := Basis(Vector3.UP,i*PI/3.0)
				var step := (1.0-u*u)*0.468
				var pos := base+side.z*r*step
				_berg(f,pos,1.514*sqrt(u)*(1.0+0.267*cos(i*5.381)),side*Basis(Vector3.RIGHT,0.461+t))
			f._light(base+Vector3.UP*1.166*u,f.face,Vector2.ONE*r*1.236,GLEAM,u,f.Profile.CRYSTAL,t)
		"anchors","snowflake","barrier","strikehour":
			_slash(f,a,b,r,q.kind,t)
		"platform":
			f._light(base,f.GROUND,Vector2.ONE*r*2.0,LEMON,1.16*u,f.Profile.TICKET,t)
			f._ring(base,r*sqrt(u),LEMON,u*0.146,12)
		"departures","terminal":
			var v := _heading(a,b)
			var entry: bool = q.kind=="departures"
			for s in [-1,1]:
				var post: Vector3 = base+v.x*s*0.811
				f._cube(post+Vector3.UP*0.736*u,Vector3(0.116,1.47,0.116)*u,BRASS,v)
				f._cube(post+Vector3.UP*1.414*u,Vector3.ONE*0.311*u,STRAW,v)
			f._light(base+Vector3.UP*0.965,f.face,Vector2.ONE*(3.161+t),
				SIGNAL if entry else LEMON,u*1.241,f.Profile.FLASH)
		"harpoons","whistle":
			var v := _heading(a,b)
			var ice: bool = q.kind=="harpoons"
			for s in [-1,1]:
				var muzzle: Vector3 = a+v.x*(1.917 if ice else 2.224)*s+v.z*1.571
				f._light(muzzle,f.face,Vector2.ONE*(1.62+t),GLEAM if ice else STRAW,u,f.Profile.FLASH)
				f._ribbon(muzzle,muzzle+v.z*(0.74+t*2),ICE if ice else LEMON,0.517*u,u,t)

static func _train(f,z) -> void:
	var length: float = z.rail_length()
	var width: float = z.radius*1.752
	var part: float = z.TRAIN_LENGTH/3.0
	for i in 3:
		# Clip the cab and coaches at each terminal instead of teleporting.
		var rear := clampf(z.cursor-(i+1)*part,0.0,length)
		var nose := clampf(z.cursor-i*part,0.0,length)
		if nose-rear<0.004: continue
		var front: Vector3 = z.rail_point(nose/length)
		var back: Vector3 = z.rail_point(rear/length)
		var v := _heading(back,front)
		var b := front.lerp(back,0.5)
		var ext := minf(1.0,(nose-rear)/0.39)
		var span := (nose-rear)*0.951
		var h := 1.126 if i==0 else 1.043
		var p := b+v.y*h*0.517*ext
		f._cube(p,Vector3(width,h*ext,span),BRASS,v)
		f._cube(p+v.y*h*0.242*ext,Vector3(width+0.067,h*ext*0.363,span*0.92),IRON,v)
		f._cube(p+v.y*h*0.498*ext,Vector3(width*0.921,0.203*ext,span),LEMON,v)
		f._cube(p+v.y*h*0.597*ext,Vector3(width*0.623,0.072*ext,span*0.922),BRASS if i!=1 else SIGNAL,v)
		for s in [-1,1]:
			var pane: Vector3 = p+v.x*width*0.528*s+v.y*h*0.23*ext
			f._cube(pane,Vector3(0.127,0.194*ext,span*0.743),GLEAM,v)
			f._cube(p+v.x*width*0.477*s-v.y*h*0.241*ext,Vector3(0.161,0.12*ext,span),BRAKE,v)
			var wheel: Vector3 = p+v.x*width*0.423*s-v.y*h*0.433*ext
			f._cube(wheel,Vector3(0.321,0.253*ext,span),IRON,v)
			f._line(wheel-v.z*0.261,wheel-v.z*0.776+v.x*s*0.088,0.057*ext,LEMON)
		if i==0:
			var cab := p+v.z*span*0.488
			f._cube(cab,Vector3(width*0.857,h*0.751*ext,span*0.613),LEMON,v)
			f._cube(cab+v.y*0.229*ext+v.z*0.206,Vector3(width*0.757,h*0.357*ext,0.24),IRON,v)
			f._cube(cab-v.y*0.187*ext+v.z*0.286,Vector3(width*0.727,0.132*ext,0.193),STRAW,v)
			f._light(cab+v.z*0.393,f.face,Vector2(2.846,1.843),STRAW,0.618*ext,f.Profile.FLASH)
		if i==2:
			f._cube(p-v.z*span*0.498,Vector3(width*0.86,0.166*ext,0.236),BRAKE,v)
			f._light(b+v.y*0.417,f.face,Vector2.ONE*1.387,BRAKE,0.531*ext,f.Profile.HALO)

static func _beacon(f,e) -> void:
	var t: float = e.age
	var wind: float = e.wind
	var stage := smoothstep(0.0,0.81,t)
	var hue := ICE if e.tier<2 else GLEAM
	var v := Basis(Vector3.UP,e.dir.x*0.61)
	var rise := 0.432+0.216*sin(2.719*t)
	var source: Vector3 = e.p+Vector3.UP*(5.244+rise)
	var dir := v*Basis(Vector3.UP,-2.427*t)
	f._light(source,f.face,Vector2.ONE*2.33,STRAW,0.67*stage,f.Profile.HALO)
	f._ribbon(source,source+dir.z*(3.26+wind*1.87),LEMON,0.494,0.476*stage,wind)
	var mouth: Vector3 = e.p+v.z*3.319+v.y*(1.119+rise)
	var power := (0.796*wind+(0.33 if e.tier>0 else 0.0))*stage
	if power<0.07: return
	for i in 6:
		var u := fmod(t*1.311+0.167*i,1.0)
		var p := mouth+v*Vector3(sin(11.31*u+i)*0.561*u,-0.72*u*u,1.763*u)*power
		var size := (1.13-u)*(0.221+0.373*u)*power
		f._cube(p,Vector3.ONE*size,VEIL,v*Basis(Vector3.BACK,4.71*u))
		f._light(p,f.face,Vector2.ONE*(size+1.23),hue,power*(1.0-u)*0.441,f.Profile.HALO)

static func held(f,w,e) -> void:
	if e.kind==K.ORCA: _beacon(f,e)
	if e.state!=w.Act.WIND and e.state!=w.Act.SEQUENCE: return
	var wind: float = e.wind if e.state==w.Act.WIND else 1.0
	if e.attack==w.Encounter.Art.MINUTE:
		var point: Vector3 = e.echo
		var aim := _heading(point,e.target)
		_clock(f,point+Vector3.UP*0.072,10.767,aim,wind,0.44+0.461*wind)
		var h := Vector3.UP*0.523
		f._cube(point+h,Vector3(0.691,0.713,0.691),LEMON,Basis(Vector3.UP,wind*4.712))
	for z in e.zones:
		if z.spent: continue
		var p: Vector3 = z.a
		match z.form:
			w.Encounter.Form.TRACK:
				if z.cursor>0.0:
					_train(f,z)
				else:
					var axis := _heading(p,z.rail_point(0.1))
					for s in [-1,1]:
						var root: Vector3 = p+axis.x*1.163*s
						var at := root+Vector3.UP*1.92*wind
						f._line(root,at,0.108,IRON)
						f._cube(at,Vector3.ONE*0.441,BRASS,axis)
						f._light(at+axis.z*0.081,f.face,Vector2.ONE*1.567,BRAKE if wind<0.906 else SIGNAL,wind,f.Profile.HALO)
			w.Encounter.Form.SHOT:
				f._light(p+Vector3.UP*1.13,f.face,Vector2.ONE*1.54,
					GLEAM if e.kind==K.ORCA else STRAW,wind*0.33,f.Profile.HALO)
			w.Encounter.Form.DISK:
				if e.kind==K.ORCA:
					var step: float = wind/(1.0+z.offset*0.59)
					var at: Vector3 = p+Vector3.UP*(0.416+1.321*step)
					f._light(at,f.face,Vector2.ONE*1.298*step,ICE,0.716*step,f.Profile.CRYSTAL,step)
			w.Encounter.Form.BEAM:
				if e.attack==w.Encounter.Art.BARRIER:
					var axis := _heading(p,z.b)
					var high := Vector3.UP*0.707*wind
					f._cube(p+high*0.61,Vector3(0.36,0.87,0.36)*wind,IRON,axis)
					f._cube(p+high*1.2,Vector3(0.411,0.128,0.411)*wind,BRAKE,axis)
				elif e.attack==w.Encounter.Art.MINUTE:
					var tip: Vector3 = z.b+Vector3.UP*0.193
					var axis := _heading(p,tip)
					for s in [-1,1]:
						f._line(tip,tip-axis.z*0.931+axis.x*s*0.419,0.111*wind,STRAW)

static func shot(f,o,d: Vector3) -> void:
	var p: Vector3 = o.p
	var v := _heading(p,p+d)
	if o.source==K.ORCA:
		for s in [-1,1]:
			var feather: Vector3 = p-d*0.778+v.x*0.389*s
			f._line(p-d*0.136,feather,0.143,ICE)
			f._line(p-d*0.287,feather,0.065,GLEAM)
		f._ribbon(p-d*0.487,p-d*1.543,GLEAM,0.372,0.547,0.33)
	else:
		var roll := v*Basis(Vector3.BACK,o.time*5.127)
		f._cube(p-d*0.487,Vector3(0.458,0.191,0.259),BRASS,roll)
		f._cube(p-d*0.664,Vector3(0.271,0.167,0.183),STRAW,roll)
