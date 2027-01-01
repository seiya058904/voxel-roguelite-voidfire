extends RefCounted
## The shrines share the arena's limited instance batches. Attack silhouettes
## always use the exact world-space paths committed by the battle.
const K := preload("species.gd").Id
const Court := preload("warden_fx.gd")
const COURT := preload("regents.gd").COURT
const Eclipse := preload("eclipse_fx.gd")
const Signals := preload("signal_fx.gd")
static var LIFE: Dictionary = {
	"kindle":0.942,"shatterbell":0.986,"arise":0.956,"blossomfall":0.991,
	"tongs":0.479,"sluice":0.684,"coals":0.302,"carillon":0.742,
	"lilies":0.661,"waterdrop":0.392,"plumes":0.344,"scatterseed":0.381,"rosette":0.717
}.merged(Signals.LIFE).merged(Eclipse.LIFE)
const ROSE := Color(1.0,0.067,0.253,0.684)
const CELADON := Color(0.039,0.853,0.593,0.483)
const BERRIES := Color(0.374,0.014,0.135,0.212)
const CINDER := Color(0.118,0.044,0.08,0.069)
const GILT := Color(1.0,0.489,0.038,0.718)
const LILY := Color(1.0,0.683,0.797,0.611)

static func emit(f,key: String,a: Vector3,b: Vector3,power: float) -> void:
	if Eclipse.LIFE.has(key):
		Eclipse.emit(f,key,a,b,power)
		return
	if Signals.LIFE.has(key):
		Signals.emit(f,key,a,b,power)
		return
	f._pulse(key,a,b,LIFE[key],power)
	match key:
		"kindle","arise","shatterbell","blossomfall":
			var hot := key in ["kindle","shatterbell"]
			var c: Color = GILT if hot else CELADON
			var finish := key in ["shatterbell","blossomfall"]
			f._spray(a,Vector3.UP*(4.5 if finish else 2.413),18,c)
			f._sparks(a+Vector3.UP,Vector3.UP*0.812,33,9.462,c)
			f._illuminate(a+Vector3.UP*1.357,c,6.381,7.832)
			f.shake = maxf(f.shake,0.174 if hot else 0.108)
		"tongs":
			f._illuminate(a+Vector3.UP*0.836,f.FLAME,3.847,4.721)
			f._sparks(a,Vector3.UP*0.633,21,9.651,GILT)
			f._spray(a,Vector3.UP*3.118,12,CINDER,true)
			f.shake = maxf(f.shake,0.149)
		"carillon":
			f._illuminate(a+Vector3.UP*1.67,GILT,6.098,6.532)
			f.shake = maxf(f.shake,0.096)
		"sluice":
			f._illuminate(a.lerp(b,0.523)+Vector3.UP*0.629,f.FLAME,4.138,6.792)
			f._sparks(a+Vector3.UP*1.337,a.direction_to(b)*3.416,16,7.043,f.FLAME)
		"coals","plumes","scatterseed":
			var color: Color = GILT if key=="coals" else ROSE
			f._illuminate(a+Vector3.UP,color,2.73,4.697)
			f._sparks(a,a.direction_to(b),13,6.73,color)
		"waterdrop","lilies","rosette":
			f._sparks(b if key=="rosette" else a,Vector3.UP*1.483,8,4.396,ROSE)
			f._illuminate((b if key=="rosette" else a)+Vector3.UP*0.866,ROSE,2.346,3.4)

static func _flower(f,p: Vector3,k: float,angle: float,open: float) -> void:
	for i in 6:
		var v := Basis(Vector3.UP,angle+i*PI/3.0)
		var tilt := v*Basis(Vector3.RIGHT,-1.343+open*1.054)
		var point := p+tilt.z*0.283*k
		f._cube(point,Vector3(0.199,0.122,0.536)*k,ROSE,tilt)
		f._cube(point+tilt.z*0.204*k,Vector3(0.129,0.118,0.273)*k,LILY,tilt)
	f._cube(p+Vector3.UP*0.139*k,Vector3.ONE*0.298*k,GILT,Basis(Vector3.UP,angle))

static func _petal(f,p: Vector3,angle: float,k: float,fold: float) -> void:
	var v := Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,fold)
	f._cube(p,Vector3(0.183,0.104,0.523)*k,ROSE,v)
	f._cube(p+v.z*0.226*k,Vector3(0.127,0.103,0.212)*k,LILY,v)
	f._cube(p+v.y*0.071*k,Vector3(0.054,0.038,0.406)*k,GILT,v)

static func _heading(from: Vector3,to: Vector3) -> Basis:
	var d := (to-from).slide(Vector3.UP)
	return Basis(Vector3.UP,atan2(d.x,d.z))

static func _gong(f,a: Vector3,b: Vector3,outer: float,t: float) -> void:
	var inner := b.y
	if inner>=outer: return
	var mid := (inner+outer)*0.5
	var face := _heading(Vector3.ZERO,b)
	var gap := minf(2.376,(outer+inner)*0.313)
	var pulse := 1.0-t
	f._light(a+Vector3.UP*0.076,face*f.GROUND,Vector2.ONE*outer*2.0,GILT,
		1.37*pulse,f.Profile.GONG,gap/outer,inner/outer)
	# A wall of bronze chimes lands on each arc. Stop before the round caps.
	var start := asin(gap/mid)
	var span := PI-2.0*start
	for half in 2:
		for i in 16:
			var angle := half*PI+start+span*(i+0.5)/16.0
			var tilt := face*Basis(Vector3.UP,angle)
			var rise := (0.412+0.582*sin(PI*t))*(0.467+0.533*absf(cos(angle*6.0-8.61*t)))*pulse
			var at := a+tilt.z*mid
			f._cube(at+Vector3.UP*(0.124+rise*0.5),Vector3(0.103*pulse,rise,0.092*pulse),GILT,tilt)
			if i%2==0:
				Court._gem(f,at+Vector3.UP*(0.263+rise),GILT,0.516*pulse,angle+t)

static func _rosette(f,a: Vector3,b: Vector3,sag: float,t: float) -> void:
	var radius := 0.334
	var width := 2.0*(radius+sag)
	var length := a.distance_to(b)
	var face := _heading(a,b)
	var center := a.lerp(b,0.5)
	var u := 1.0-t
	f._light(center+Vector3.UP*0.079,face*f.GROUND,Vector2(width,length+radius*2),ROSE,
		1.539*u,f.Profile.PETAL,length/width,2*radius/width)
	if length<2*sag: return
	var half := 0.5*length
	var arm := (half*half-sag*sag)/(2*sag)
	var angle := atan2(half,arm)
	# An actual circular path for each ribbon of falling petals.
	for i in 8:
		var q := (i+0.291+0.709*t)*0.125
		var phi := lerpf(-angle,angle,q)
		var y := (sag+arm)*sin(phi)
		var x := (sag+arm)*cos(phi)-arm
		var s := signf(0.5-i%2)
		var at := center+face.z*y+face.x*(x*s)+Vector3.UP*(0.135+sin(t*PI)*(0.71+0.581*cos(i)))
		_petal(f,at,phi*2.471+t*5.53,u*1.193,t*3.16+phi)
	_flower(f,b+Vector3.UP*0.161,1.139*sqrt(u),t*0.683,smoothstep(0.0,0.611,t))

static func _intro(f,p: Vector3,t: float,forge: bool,exit: bool,tier: float) -> void:
	var u := 1.0-t
	var wave := 1.0-u*u*u
	var r := 0.622+wave*((7.9 if exit else 4.92)+minf(2,tier)*0.317)
	var base := Vector3(p.x,0.116,p.z)
	if forge:
		f._light(base,f.GROUND,Vector2.ONE*r*2.0,GILT,1.297*u,f.Profile.FORGE,t)
		for i in 12:
			var axis := Basis(Vector3.UP,TAU*i/12.0+wave*1.379)
			var at := base+axis.z*r*0.847
			var h := (1.188+0.585*(i%2))*sin(PI*t)
			f._cube(at+Vector3.UP*h*0.5,Vector3(0.437*u,h,0.126),CINDER,axis)
			f._cube(at+Vector3.UP*h,Vector3(0.464*u,0.147,0.137),GILT,axis)
			f._cube(at+Vector3.UP*h*0.513+axis.z*0.076,Vector3(0.148*u,h,0.064),f.FLAME,axis)
	else:
		f._light(base,f.GROUND,Vector2.ONE*r*2.0,CELADON,1.108*u,f.Profile.TOLL,t,0.814)
		for i in 21:
			var axis := Basis(Vector3.UP,TAU*i/21.0+1.77*wave)
			var h := sin(PI*t)*(1.56+0.92*sin(i*1.67+t))
			var at := base+axis.z*r*(0.638+0.108*(i%4))+Vector3.UP*h
			_petal(f,at,TAU*i/21.0+wave*3.16,1.841*sqrt(u),t*5.74)
			if i%3==0: _flower(f,base+axis.z*r,1.366*sqrt(u),wave,t)
	if exit:
		f._light(p,f.face,Vector2.ONE*9.374,ROSE if not forge else GILT,1.273*u,f.Profile.FLASH)

static func draw(f,q,t: float) -> void:
	if Eclipse.LIFE.has(q.kind):
		Eclipse.draw(f,q,t)
		return
	if Signals.LIFE.has(q.kind):
		Signals.draw(f,q,t)
		return
	var u := 1.0-t
	var a: Vector3 = q.a
	var b: Vector3 = q.b
	var r: float = q.power
	var base := a+Vector3.UP*0.09
	match q.kind:
		"kindle","shatterbell","arise","blossomfall":
			_intro(f,a,t,q.kind in ["kindle","shatterbell"],q.kind in ["shatterbell","blossomfall"],r)
		"tongs":
			f._light(base,f.GROUND,Vector2.ONE*2.0*r,GILT,u*1.526,f.Profile.FORGE,t)
			for i in 12:
				var axis := Basis(Vector3.UP,TAU*i/12.0)
				var k := (0.838+0.449*cos(i*7.39))*sin(t*PI)*0.782
				var p := base+axis.z*r*(0.3+0.592*(1.0-u*u))+Vector3.UP*k
				f._cube(p,Vector3(0.273,0.212,0.312)*u,CINDER,axis*Basis(Vector3.RIGHT,t*4.721))
				f._cube(p+Vector3.UP*0.144*u,Vector3(0.261,0.082,0.264)*u,GILT,axis)
		"sluice":
			var axis := _heading(a,b)
			var length := a.distance_to(b)
			f._light(base.lerp(b+Vector3.UP*0.09,0.5),axis*f.GROUND,Vector2(r*2.0,length+2.0*r),
				GILT,1.179*u,f.Profile.SLUICE,t,length/(2.0*r))
			for i in 11:
				var p := base.lerp(b,(i+0.768*t)/11.0)
				var pos := p+axis.x*r*0.797*signf(0.5-i%2)+Vector3.UP*(0.154+absf(sin(12.1*t+i*8.38))*u)
				f._cube(pos,Vector3(0.142,0.171,0.484)*u,GILT if i%2 else f.FLAME,axis*Basis(Vector3.RIGHT,-0.495+0.718*t))
		"carillon": _gong(f,a,b,r,t)
		"rosette": _rosette(f,a,b,r,t)
		"lilies":
			f._light(base,f.GROUND,Vector2.ONE*r*2.0,ROSE,u*1.397,f.Profile.TOLL,t,b.x/r)
			for i in 14:
				var axis := Basis(Vector3.UP,TAU*i/14.0+t*0.736)
				var p := base+axis.z*lerpf(b.x,r,0.12+0.728*(1.0-u*u))+Vector3.UP*0.496*sin(PI*t)
				_petal(f,p,i+t*3.564,u*1.17,1.78*t)
		"waterdrop":
			_flower(f,base,1.819*sqrt(u),t*0.817,t)
			f._light(base,f.GROUND,Vector2.ONE*r*2.0,ROSE,u*1.314,f.Profile.BLAST,t)
		"coals","plumes","scatterseed":
			var hot: bool = q.kind=="coals"
			var axis := _heading(a,b)
			for s in [-1,1]:
				var at: Vector3 = a+axis.x*float(s)*(3.314 if hot else 1.644)+Vector3.UP*0.911
				f._light(at,f.face,Vector2.ONE*(1.913+t),GILT if hot else CELADON,0.947*u,f.Profile.FLASH)
				if not hot: _flower(f,at,0.992*u,t,t)

# The shield is closed only while the damage cap is zero. Its two plates
# peel apart as soon as the next (still resistant) phase takes damage.
static func ward(f,center: Vector3,t: float) -> void:
	var face: Basis = f.face
	var scale := 1.0-smoothstep(0.18,0.96,t)
	if scale<0.01: return
	var origin := center+face.z*4.67-face.y*0.74
	# Keep the pilot and every hostile dart in front of this badge.
	if (origin-f.hero-Vector3.UP*0.79).slide(face.z).length_squared()<2.25: return
	var open := 1.0-pow(1.0-t,3)
	var gleam := GILT.lerp(f.WHITE,0.3+0.17*sin(f.clock*6.4))
	for sign_x: float in [-1.0,1.0]:
		var axes := face*Basis(Vector3.BACK,-sign_x*0.87*open)
		var side := axes.x*sign_x*scale
		var up := axes.y*scale
		var pos := origin+face.x*sign_x*1.25*open+face.y*(0.43*open-0.96*t*t)
		f._cube(pos+side*0.232+up*0.105,Vector3(0.464,0.57,0.103)*scale,f.INK,axes)
		f._cube(pos+side*0.158-up*0.259,Vector3(0.316,0.169,0.102)*scale,f.INK,axes)
		f._cube(pos+side*0.077-up*0.397,Vector3(0.154,0.118,0.101)*scale,f.INK,axes)
		var lip := pos+axes.z*0.094*scale
		var corner := lip+side*0.474
		f._line(lip+up*0.472,corner+up*0.346,0.091*scale,gleam)
		f._line(corner+up*0.376,corner-up*0.181,0.086*scale,f.BRASS)
		f._line(corner-up*0.141,lip-up*0.527,0.096*scale,GILT)
		f._line(lip+side*0.232+up*0.091,lip-up*0.136,0.107*scale,gleam)

static func held(f,w,e) -> void:
	if e.kind==K.HOUND:
		Eclipse.held(f,w,e)
		return
	if e.kind in [K.ORCA,K.CONDUCTOR]:
		Signals.held(f,w,e)
		return
	var fire: bool = e.kind==K.FOUNDRY
	var p: Vector3 = e.p
	var t: float = e.wind
	var yaw: float = e.dir.x*0.61
	if fire:
		var maw := p+Basis(Vector3.UP,yaw).z*2.136+Vector3.UP*3.157
		var flare := t*0.736+0.096*sin(float(e.age)*5.639)+0.204
		f._light(maw,f.face,Vector2.ONE*(1.983+1.53*t),GILT,flare,f.Profile.HALO)
		for i in 5:
			var q := fmod(e.age*1.454+float(i)*0.2,1.0)
			var at := maw+Vector3(sin(7.1*q+i)*0.497*q,0.855*q*q,q*0.815)*flare
			f._cube(at,Vector3.ONE*(1.0-q)*0.132,GILT)
	else:
		for i in 4:
			var q := fmod(e.age*0.541+i*0.25,1.0)
			var spin := float(e.age)+TAU*q+i
			var pos := p+Vector3.BACK.rotated(Vector3.UP,spin)*2.138+Vector3.UP*(1.827-1.657*q)
			_petal(f,pos,spin,0.817*sin(q*PI),4.419*q)
	if e.state!=w.Act.WIND: return
	for z in e.zones:
		var a: Vector3 = z.a
		match z.form:
			w.Encounter.Form.DISK:
				if fire:
					var k := smoothstep(0.0,0.617,t)
					var tip := a+Vector3.UP*(0.22+3.86*(1.0-smoothstep(0.694,1.0,t)))
					f._line(tip,a,0.034,GILT)
					var frame := Basis(Vector3.UP,0.451+t*2.12)
					f._cube(tip,Vector3(0.743,0.864,0.743)*k,CINDER,frame)
					f._cube(tip-Vector3.UP*0.312*k,Vector3(0.861,0.159,0.861)*k,GILT,frame)
					f._cube(tip+Vector3.UP*0.481*k,Vector3(0.326,0.289,0.326)*k,GILT,frame)
				else: _flower(f,a+Vector3.UP*0.143,t*1.49,t,1.0-t)
			w.Encounter.Form.RING:
				var above := a+Vector3.UP*(0.139+0.116*sin(t*7.2))
				_flower(f,above,0.76+t*0.65,t,smoothstep(0.0,0.851,t))
			w.Encounter.Form.SHOT:
				if e.attack==w.Encounter.Art.SCATTERSEED:
					Court._gem(f,a+Vector3.UP*1.17,ROSE,0.19+0.512*t,t*1.776)
				else:
					f._light(a+Vector3.UP*1.17,f.face,Vector2.ONE*1.44,GILT if fire else ROSE,0.27*t,f.Profile.HALO)
			w.Encounter.Form.PETAL:
				var tip: Vector3 = z.b
				_flower(f,tip+Vector3.UP*0.114,t*0.967,t,1.0-t)

static func shot(f,o,d: Vector3) -> void:
	if o.source==K.HOUND:
		Eclipse.shot(f,o,d)
		return
	if o.source in [K.ORCA,K.CONDUCTOR]:
		Signals.shot(f,o,d)
		return
	var p: Vector3 = o.p
	var axis := _heading(p,p+d)
	if o.source==K.FOUNDRY:
		var spin := axis*Basis(Vector3.RIGHT,o.time*6.827)
		f._cube(p-d*0.317,Vector3(0.447,0.447,0.298),CINDER,spin)
		f._cube(p-d*0.304,Vector3(0.469,0.122,0.327),GILT,spin)
		f._ribbon(p-d*0.311,p-d*1.33,f.FLAME,0.696,0.716,0.1)
	elif o.source==K.PEACOCK:
		for s in [-1,1]:
			var tip: Vector3 = p-d*0.81+axis.x*0.257*s
			f._line(p-d*0.13,tip,0.143,ROSE)
			f._line(tip,p-d*1.042,0.082,CELADON)
		f._line(p-d*0.399,p-d*1.257,0.069,GILT)
