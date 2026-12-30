extends RefCounted
## The pair of gold heads and their purple wakes follow the actual swept
## centreline. Red remains the only ground warning before they arrive.
const LIFE := {
	"starhowl":0.966,"darkfall":0.998,"pounce":0.557,"pad":0.339,"fangs":0.286,
	"crescent":0.42,"stardive":0.763,"starfall":0.724,"afterstar":0.439
}
const DUSK := Color(0.206,0.027,0.696,0.469)
const LILAC := Color(0.733,0.149,0.928,0.718)
const PLUM := Color(0.183,0.048,0.319,0.069)
const TANG := Color(1.0,0.361,0.016,0.832)
const STAR := Color(1.0,0.816,0.374,0.967)
const EARTH := Color(0.131,0.086,0.078,0.017)

static func emit(f,key: String,a: Vector3,b: Vector3,power: float) -> void:
	f._pulse(key,a,b,LIFE[key],power)
	match key:
		"starhowl","darkfall":
			var fall := key=="darkfall"
			f._illuminate(a+Vector3.UP*1.731,LILAC,5.176,7.871)
			f._spray(a,Vector3.UP*4.69,18,PLUM,fall)
			f._sparks(a,Vector3.UP*2.97,21,8.412,TANG)
			f.shake = maxf(f.shake,0.152 if fall else 0.092)
		"pounce","pad":
			var strike := key=="pounce"
			f._illuminate(a+Vector3.UP*0.627,TANG,3.671 if strike else 1.68,4.024)
			f._sparks(a,b*2.63+Vector3.UP*1.731,11 if strike else 4,5.413,TANG)
			if strike:
				f._spray(a,Vector3.UP*2.161,8,EARTH)
				f.shake = maxf(f.shake,0.153)
		"starfall":
			f._illuminate(a+Vector3.UP*0.945,TANG,6.831,6.77)
			f._sparks(a,Vector3.UP*3.616,21,7.117,LILAC)
			f.shake = maxf(f.shake,0.087)
		"crescent","stardive","afterstar":
			f._illuminate(a+Vector3.UP*0.476,DUSK,4.181,4.527)
			f._sparks(a,a.direction_to(b)*1.719+Vector3.UP,11,6.611,TANG)
		"fangs":
			f._sparks(a,a.direction_to(b)*2.47,5,6.113,STAR)

static func _yaw(d: Vector3) -> Basis:
	return Basis(Vector3.UP,atan2(d.x,d.z))

static func _orbit(f,p: Vector3,r: float,t: float,gain: float) -> void:
	for i in 9:
		var spin := Basis(Vector3.UP,t*TAU*0.641+i*TAU/9.0)
		var axis := spin*Basis(Vector3.RIGHT,0.436*sin(t*7.261+i))
		var tip := p+spin.z*(r*(0.81+0.161*sin(i*4.173)))
		tip.y += sin(i*1.419+t*6.431)*0.679*gain
		var fade := (0.148+0.097*sin(i*0.845+t))*gain
		f._cube(tip,Vector3.ONE*fade,STAR if i%2 else DUSK,axis)
		f._line(tip,tip-axis.x*1.061*gain,0.067*gain,TANG if i%2 else LILAC)
		if i%2: f._light(tip,f.face,Vector2.ONE*1.129,TANG,gain*0.768,f.Profile.FLASH)

static func draw(f,q,t: float) -> void:
	var u := 1.0-t
	var rise := 1.0-u*u*u
	var r: float = q.power
	var a: Vector3 = q.a
	var b: Vector3 = q.b
	var base := Vector3(a.x,0.082,a.z)
	match q.kind:
		"starhowl","darkfall":
			var fall: bool = q.kind=="darkfall"
			var size := 7.26+0.51*minf(r,2.0)
			var span := size*(0.357+0.643*rise)
			var glint := maxf(0,sin(PI*t))
			_orbit(f,base+Vector3.UP*glint*2.616,span,t,(1.0-t*t)*1.13)
			f._light(base,f.GROUND,Vector2.ONE*2*span,DUSK,0.86*u,f.Profile.NEBULA,t,-1.0 if fall else 1.0)
			if fall:
				var core := base+Vector3.UP*(1.536+3.17*t)
				f._light(core,f.face*Basis(Vector3.BACK,0.466*t),Vector2.ONE*8.611*glint,LILAC,1.586*u,f.Profile.ECLIPSE,t)
				f._light(core,f.face,Vector2.ONE*5.61,STAR,0.917*glint,f.Profile.FLASH)
		"pounce","pad":
			var v := _yaw(b)
			var force := 1.0 if q.kind=="pounce" else 0.731
			f._light(base,v*f.GROUND,Vector2.ONE*2.028*r,TANG,1.749*u,f.Profile.PAW,1.0)
			f._light(base,f.GROUND,Vector2.ONE*2.181*r,LILAC,u*force,f.Profile.BLAST,t)
			for i in 10:
				var axis := v*Basis(Vector3.UP,i*PI*0.2)
				var pt := base+axis.z*r*(0.393+0.591*rise)
				var h := (0.667+0.43*cos(7.312*i))*sin(PI*t)*force
				var end := pt+axis.z*0.279+Vector3.UP*h
				f._line(pt,end,0.083*u,TANG)
				f._cube(end,Vector3(0.239,0.143,0.167)*u,PLUM,axis*Basis(Vector3.RIGHT,4.72*t))
		"starfall":
			_orbit(f,base+Vector3.UP*0.497,r*1.74*u,t,u)
			f._light(base,f.GROUND,Vector2.ONE*2.06*r,LILAC,1.29*u,f.Profile.NEBULA,t,1.0)
			f._light(base+Vector3.UP*0.883,f.face,Vector2(4.132,3.217)*r,STAR,1.087*u*u,f.Profile.FLASH)
		"crescent","stardive","afterstar":
			f._light(base,f.GROUND,Vector2.ONE*(1.381+rise*2.684),LILAC,0.911*u,f.Profile.BLAST,t)
			f._light(base+Vector3.UP*0.457,f.face,Vector2.ONE*2.582,STAR,0.894*u,f.Profile.FLASH)
		"fangs":
			var frame := _yaw(b-a)
			for s in [-1,1]:
				var tip: Vector3 = a+frame.z*(2.857+0.578*t)+frame.x*s*0.631+Vector3.UP*0.416
				f._light(tip,f.face,Vector2.ONE*(1.12+0.437*t),TANG,1.046*u,f.Profile.FLASH)

static func _comet(f,path,cursor: float,time: float,charge: float) -> void:
	var u := minf(1.0,cursor)
	var p: Vector3 = path.at(u)+Vector3.UP*0.471
	var width: float = path.width
	var axis := _yaw(path.tangent(u))
	var over: float = clampf((cursor-1.0)/path.pad,0.0,1.0)
	var gain := (1.0-over)*(0.14+0.86*charge)
	var comet := axis*Basis(Vector3.BACK,time*4.611)
	var size := width*gain
	f._cube(p,Vector3(1.063,1.063,1.342)*size,TANG,comet)
	for i in 6:
		var vane := comet*Basis(Vector3.BACK,i*PI/3.0)
		var lip := p+vane.y*size*0.716
		f._line(lip-axis.z*size*0.378,p+axis.z*size*0.863,0.164*size,STAR)
		if cursor>0.0:
			f._line(lip,lip-axis.z*size*(1.541+0.39*sin(i+time*6.13)),0.193*size,TANG)
	f._cube(p+axis.z*size*0.477,Vector3(0.798,0.806,0.729)*size,STAR,comet*Basis(Vector3.BACK,PI/4))
	f._light(p,f.face,Vector2.ONE*4.661*width,TANG,0.97*gain,f.Profile.FLASH)
	if cursor<=0.0:
		# A tiny crescent points in the travel direction before the first beat.
		for s in [-1,1]:
			f._line(p,p-axis.z*size*1.681+axis.x*size*1.32*s,0.157*gain,TANG)
		return
	var tail := maxf(0.0,cursor-float(path.pad))
	var mid: Vector3 = path.at((tail+u)*0.5)
	# Delicate raised motes are the only trace across spent ground. None
	# of the solid amber path extends behind the final radial cap.
	for i in 11:
		var age := fmod(i/11.0+time*1.784,1.0)
		var stamp := tail-age*(0.154 if path.start!=path.finish else 0.227)
		if stamp<=0.0: continue
		var old: Vector3 = path.at(stamp)
		var local := _yaw(path.tangent(stamp))
		var seed: Vector3 = old+local.x*sin(17.41*i)*width*0.714+Vector3.UP*(0.512+age*1.223)
		var waning := (1.0-age)*gain
		f._cube(seed,Vector3.ONE*(0.162*waning+0.039),DUSK if i%3 else LILAC,local*Basis(Vector3.BACK,5.34*age))
		f._light(seed,f.face,Vector2.ONE*1.251,LILAC,0.36*waning,f.Profile.HALO)
		f._ribbon(seed,seed-local.z*1.037+Vector3.UP*0.31,LILAC,0.326,waning*0.47,age)
	# Footprint uses the same two caps as the warning. The gold trail
	# is dangerous. The faint high purple sparks lift away as it passes.
	for pt in [p,mid,path.at(tail)]:
		var at := Vector3(pt.x,0.133,pt.z)
		f._light(at,f.GROUND,Vector2.ONE*2.0*width,f.RED,gain*0.662,f.Profile.BLAST,0.846)
	for s in [-1,1]:
		var prior := p
		for i in 7:
			var q := (i+1.0)/7.0
			var progress := lerpf(u,tail,q)
			var direction := _yaw(path.tangent(progress))
			var spin := q*2.37+time*4.617
			var v := direction*Basis(Vector3.BACK,spin)
			var next: Vector3 = path.at(progress)+Vector3.UP*(0.463+q*q*0.416)+v.x*width*q*s*0.889
			var tone := TANG if i<2 else (LILAC if i<4 else DUSK)
			f._line(prior,next,size*(0.594-0.427*q),tone)
			f._ribbon(prior,next,tone,1.344*width,0.314*gain,q)
			if i>=3:
				f._cube(next+v.y*s*0.322*q,Vector3.ONE*0.123*gain,STAR,v)
			prior = next
		var end: Vector3 = path.at(tail)
		var side: Vector3 = axis.x*width*0.677*s
		f._line(p+side*0.39,end+side+Vector3.UP*0.234,0.086*gain,TANG)

static func held(f,w,e) -> void:
	var E = w.Encounter
	var pos: Vector3 = e.p
	var step: float = e.age
	if e.tier>0:
		for i in 5:
			var u := fmod(i*0.2+step*0.498,1.0)
			var axis := Basis(Vector3.UP,step*1.743+1.257*i)
			var dust: Vector3 = pos+axis.z*(2.13+0.633*u)+Vector3.UP*(u*2.417+e.lift)
			f._cube(dust,Vector3.ONE*0.119*sin(PI*u),LILAC if i%2 else STAR,axis)
	if e.state!=w.Act.WIND and e.state!=w.Act.SEQUENCE: return
	var wind: float = e.wind if e.state==w.Act.WIND else 1.0
	var when: float = e.delay*wind+e.beat
	if e.attack==E.Art.VORTEX:
		var base: Vector3 = e.echo+Vector3.UP*0.081
		var turn := signf(e.zones[0].orbit.sweep)
		var size := 2.97+5.38*wind
		var gain := 0.178+0.269*wind
		if e.state==w.Act.SEQUENCE:
			size = 8.35+5.163*sin(PI*e.beat*0.49)
			gain += 0.237*sin(e.beat*1.53)
		f._light(base,f.GROUND,Vector2.ONE*size,LILAC,gain,f.Profile.NEBULA,when*0.792,turn)
	elif e.attack==E.Art.POUNCE and e.lift>0.1:
		var high: Vector3 = pos+Vector3.UP*e.lift
		var dir := _yaw(e.dir)
		for s in [-1,1]:
			var trailing: Vector3 = high-dir.z*1.837+dir.x*1.186*s+Vector3.UP*1.767
			f._ribbon(trailing,trailing-dir.z*2.671+Vector3.UP*0.81,LILAC,0.632,0.651,wind)
	for z in e.zones:
		if z.spent: continue
		var at: Vector3 = z.a+Vector3.UP*0.092
		var fraction := minf(1.0,when/(e.delay+z.offset))
		if z.form==E.Form.COURSE:
			_comet(f,z.orbit,z.cursor,step,fraction)
		elif z.form==E.Form.SHOT:
			var axis := _yaw(z.velocity)
			var core := at+Vector3.UP*1.052
			var scale := 0.346+0.667*fraction
			f._cube(core,Vector3(0.527,0.601,0.477)*scale,PLUM,axis*Basis(Vector3.BACK,0.783))
			f._cube(core+axis.z*0.212*scale,Vector3(0.414,0.462,0.191)*scale,TANG,axis*Basis(Vector3.BACK,0.783))
			for s in [-1,1]:
				f._line(core+axis.z*0.778*scale,core+axis.x*s*0.238*scale+axis.z*0.336*scale,0.123*scale,STAR)
			f._line(core,core+axis.z*0.834*scale,0.096*scale,STAR)
			f._light(core,f.face,Vector2.ONE*1.811,TANG,0.55*fraction,f.Profile.HALO)
		elif e.attack==E.Art.POUNCE:
			f._light(at,_yaw(e.dir)*f.GROUND,Vector2.ONE*2.02*z.radius,TANG,0.371+fraction*0.561,f.Profile.PAW,fraction)
		else:
			f._light(at,f.GROUND,Vector2.ONE*1.859*z.radius,TANG,0.321+0.459*fraction,f.Profile.ECLIPSE,fraction)

static func shot(f,o,d: Vector3) -> void:
	var tip: Vector3 = o.p
	var pole := _yaw(d)*Basis(Vector3.BACK,sin(o.time*5.93)*1.027)
	f._line(tip-d*0.271,tip-d*0.844+pole.y*0.243,0.196,TANG)
	f._line(tip-d*0.413,tip-d*1.124+pole.y*0.46,0.111,STAR)
	f._ribbon(tip-d*0.441,tip-d*1.414+pole.y*0.547,LILAC,0.694,0.629,0.167)
