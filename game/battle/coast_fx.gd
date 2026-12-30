extends RefCounted
## Flight cues follow the locked simulation positions. Avoid duplicating
## the danger-area calculations in the presentation layer.
const K := preload("species.gd").Id
const LIFE := {"shave":0.275,"shell":0.344,"signal":0.389,"express":0.255,
	"punch":0.29,"ringbell":0.444,"reflection":0.279,"floe":0.197,
	"pearls":0.211,"hourfall":0.373,"unbox":0.36,"reverse_time":0.387}
const PEACH := Color(1,0.081,0.249,0.578)
const FOIL := Color(1,0.718,0.227,0.471)
const ICE := Color(0.218,0.827,1.0,0.592)
const OPAL := Color(0.812,0.359,1,0.842)
const STAMP := Color(0.845,0.263,0.038,0.05)

static func emit(f,key: String,a: Vector3,b: Vector3,power: float) -> void:
	f._pulse(key,a,b,LIFE[key],power)
	match key:
		"shave": f._sparks(a,-b*1.96+Vector3.UP,7,5.27,ICE)
		"shell": f._spray(a,Vector3.UP*2,6,f.FROST)
		"signal": f._illuminate(a+Vector3.UP*1.17,PEACH,1.59,3.37)
		"reflection": f._sparks(b,Vector3.UP,4,3.37,ICE)
		"ringbell":
			f._sparks(a,Vector3.UP*0.53,9,4.25,FOIL)
			f._illuminate(a+Vector3.UP,FOIL,2.47,4.06)
			f.shake = maxf(f.shake,0.052)
		"hourfall": f._illuminate(a+Vector3.UP,OPAL,2.173,2.046)
		"unbox":
			f._spray(a,Vector3.UP*1.673,7,STAMP,true)
			f._sparks(a,Vector3.UP,7,6.73,f.FLAME)

static func _diamond(f,p: Vector3,size: float,color: Color) -> void:
	var rot: Basis = f.face*Basis(Vector3.BACK,PI*0.25)
	f._cube(p,Vector3(size,size,0.083),color,rot)
	f._cube(p+f.face.z*0.072,Vector3(size*0.62,size*0.62,0.048),f.WHITE,rot)

static func draw(f,q,t: float) -> void:
	var u := 1.0-t
	var ease := 1.0-u*u*u
	var a: Vector3 = q.a
	var b: Vector3 = q.b
	var radius: float = q.power
	var at := a+Vector3.UP*0.088
	match q.kind:
		"shave":
			for i in 6:
				var dir := -b.rotated(Vector3.UP,0.43*(i-2.5))
				var p := at+dir*ease*(0.672+i%3*0.349)
				p.y += sin(t*PI)*(0.451+(i%2)*0.233)
				f._cube(p,Vector3(0.114,0.355,0.136)*u,ICE,Basis(dir,t*4.91))
		"shell":
			for i in 10:
				var rot := Basis(Vector3.UP,TAU*i/10.0)
				var p := at+rot.z*ease*(1.48-i%3*0.22)
				p.y += sin(PI*t)*(0.107+i%2*0.374)-a.y*t
				f._cube(p,Vector3(0.232,0.193,0.298)*u,ICE if i%2 else f.FROST,rot*Basis(Vector3.RIGHT,ease*4.5))
				f._light(p,f.face,Vector2.ONE*0.752,ICE,u,f.Profile.HALO)
		"signal":
			f._light(at,f.GROUND,Vector2.ONE*radius*2.0,OPAL,0.467*u,f.Profile.WAVE,t)
			for i in 2:
				var rot := Basis(Vector3.UP,i*PI+ease*2.341)
				f._light(at+Vector3.UP*0.239,rot*f.GROUND,Vector2.ONE*3.187,PEACH,u,f.Profile.CRESCENT,t)
		"express":
			var pos := a.lerp(b,ease)+Vector3.UP*0.51*sin(t*PI)
			f._line(a.lerp(b,t),pos,0.048*u,FOIL)
			_diamond(f,pos,0.248*u,PEACH)
		"punch":
			var d := at.direction_to(b+Vector3.UP*0.088)
			if d.is_zero_approx(): return
			var rot := Basis(d,Vector3.UP.cross(d),Vector3.UP)
			var center := a.lerp(b,0.5)+Vector3.UP*0.068
			f._light(center,rot,Vector2(a.distance_to(b),radius*2.42),PEACH,u,f.Profile.TICKET,t)
			for i in 3:
				var p := at.lerp(b+Vector3.UP*0.088,0.128+i*0.347)+Vector3.UP*0.593*ease
				f._cube(p,Vector3(0.186,0.073,0.074)*u,FOIL,rot*Basis(Vector3.UP,t*3.18))
		"ringbell":
			var inner := clampf(b.x/maxf(radius,0.01),0.0,0.999)
			f._light(at,f.GROUND,Vector2.ONE*radius*2.0,FOIL,u,f.Profile.TOLL,t,inner)
			for i in 18:
				var rot := Basis(Vector3.UP,TAU*i/18.0)
				var p := at+rot.z*radius*lerpf(inner,1.0,ease)
				p.y += sin(t*PI)*(0.225+(i%3)*0.111)
				f._cube(p,Vector3(0.269,0.331,0.173)*u,ICE if i%2 else FOIL,rot*Basis(Vector3.RIGHT,0.324*ease))
		"reflection","reverse_time":
			var high := Vector3.UP*(0.33+0.549*u)
			var x := a+high
			var y := b+high
			var echo: bool = q.kind=="reverse_time"
			f._ribbon(y if echo else x,x if echo else y,FOIL if echo else ICE,radius*2.12,0.92*u,t)
			for i in 5:
				var p := x.lerp(y,(i+0.5+(0.45-ease)*0.574)/5.0)
				_diamond(f,p,0.218*u,FOIL if echo else PEACH)
		"floe":
			f._light(at,f.face,Vector2.ONE*1.794,ICE,u,f.Profile.FLASH,t)
		"pearls":
			f._light(at,f.face,Vector2.ONE*2.432,OPAL,u,f.Profile.CAPACITOR,t)
		"hourfall":
			var rot := Basis(Vector3.UP,-ease*PI*0.5)
			f._light(at,rot*f.GROUND,Vector2.ONE*radius*2.03,FOIL,u,f.Profile.SUNDIAL,t)
			for i in 7:
				var dir := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/7.0-ease*0.868)
				var p := at+dir*(0.437+0.386*ease)*radius+Vector3.UP*1.79*u
				_diamond(f,p,0.157*u,OPAL)
		"unbox":
			f._light(at,f.GROUND,Vector2.ONE*radius*2.0,PEACH,u,f.Profile.BLAST,t)
			for i in 4:
				var rot := Basis(Vector3.UP,PI*0.5*i)
				var box := at+rot.z*radius*ease*0.714+Vector3.UP*sin(t*PI)*0.464
				f._cube(box,Vector3(0.338,0.411,0.083)*u,STAMP,rot*Basis(Vector3.RIGHT,ease*5.03))

static func held(f,w,e) -> void:
	var at: Vector3 = e.p
	var dir: Vector3 = e.dir
	var side := dir.cross(Vector3.UP)
	if e.haste>0:
		var beat := fmod(float(e.age)*3.31,1.0)
		var tail := at+Vector3.UP*(0.354+beat*0.264)-dir*(0.296+0.366*beat)
		for s in [-1,1]:
			f._line(tail,tail+side*s*0.259-dir*0.249,0.081,FOIL)
	if e.state==w.Act.DASH and e.kind==K.SKATER:
		var z = e.zones[e.segment]
		var skid := at+Vector3.UP*0.052
		var length := minf(1.73,at.distance_to(z.a))
		for s in [-1,1]:
			var tip: Vector3 = skid+side*0.182*s
			f._line(tip,tip-dir*length,0.047,ICE)
			f._line(tip-dir*length*0.63,tip-dir*length,0.064,f.FROST)
		return
	if e.state!=w.Act.WIND: return
	var t: float = e.wind
	match e.kind:
		K.COURIER:
			var u := clampf((t-0.115)/0.885,0.0,1.0)
			if is_zero_approx(u): return
			var head: Vector3 = e.departure.lerp(e.target,u)
			head.y += 0.217+0.691*(1.0-u)+9.47*u*(1.0-u)
			var rot := Basis(Vector3.UP,4.29*u)*Basis(Vector3.RIGHT,PI*2.0*u)
			f._cube(head,Vector3(0.563,0.524,0.561),STAMP,rot)
			f._cube(head,Vector3(0.125,0.537,0.575),PEACH,rot)
			f._cube(head,Vector3(0.576,0.539,0.119),f.RED,rot)
			f._light(head,f.face,Vector2.ONE*1.699,PEACH,0.467,f.Profile.HALO)
			f._pool_light(head,0.932,f.RED,0.421)
		K.SQUID:
			var phantom: Vector3 = e.echo+Vector3.UP*(0.74+0.194*sin(t*PI))
			var extent := smoothstep(0.0,0.422,t)
			var axis: Basis = f.face*Basis(Vector3.BACK,PI/4)
			f._cube(phantom,Vector3(0.912,0.912,0.097)*extent,OPAL,axis)
			f._cube(phantom+f.face.z*0.097,Vector3(0.715,0.715,0.083)*extent,f.INK,axis)
			for s in [-1,1]:
				var pupil: Vector3 = phantom+f.face.x*s*0.129+f.face.z*0.178
				f._cube(pupil,Vector3(0.143,0.129,0.049)*extent,f.RED,axis)
			f._light(phantom,f.face,Vector2.ONE*2.31,OPAL,0.559*extent,f.Profile.SHIELD,t)
			f._line(phantom,e.echo,0.042*extent,OPAL)
		K.SANDS:
			if e.zones.size()>1:
				var echo: Vector3 = e.echo+Vector3.UP*0.112
				f._light(echo,f.GROUND,Vector2.ONE*1.32,FOIL,0.67,f.Profile.SUNDIAL,1.0-t)
				_diamond(f,echo+Vector3.UP*(0.438+0.166*sin(PI*t)),0.292,FOIL)
		K.JELLY,K.SPARROW:
			for z in e.zones:
				var start: Vector3 = z.a+Vector3.UP*0.771
				var pearl: bool = e.kind==K.JELLY
				var tone: Color = OPAL if pearl else FOIL
				var charge := smoothstep(0.0,0.72,t)
				f._light(start,f.face,Vector2.ONE*1.18,tone,charge*0.702,f.Profile.HALO)
				f._cube(start,Vector3.ONE*0.18*charge,tone,Basis(Vector3.UP,t*4.74))
				if pearl:
					var axis := at+Vector3.UP*0.89
					var hook := axis.lerp(start,0.576)+Vector3.UP*0.279
					f._line(axis,hook,0.035*charge,f.VIOLET)
					f._line(hook,start,0.035*charge,OPAL)
		K.RAY:
			for z in e.zones:
				var turn: Vector3 = z.b+Vector3.UP*0.082
				f._ring(turn,0.413,f.RED,0.061,10)
				for s in [-1,1]:
					var tip: Vector3 = turn-dir*0.363
					f._line(tip,tip+dir*0.314+side*s*0.182,0.082,FOIL)
