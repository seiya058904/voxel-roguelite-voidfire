extends RefCounted
## Brass workshop effects. Pooled traces are cosmetic. A tag and a winch are
## drawn at their current simulation point, including during a hit stop.
const Build := preload("build.gd")
const Gun := Build.Gun
const MECHANISMS := preload("kinetics.gd")
const SAFFRON := Color(1,0.52,0.043,0.81)
const SILK := Color(1,0.026,0.086,0.69)
const JADE := Color(0.048,1.0,0.38,0.59)
const AQUA := Color(0.026,0.89,1.0,0.73)
const TIDE := Color(0.032,0.33,1.0,0.87)
const NICKEL := Color(0.59,0.795,0.89,0.17)
const RUST := Color(0.89,0.28,0.038,0.09)
const TONE := {
	"twin": SAFFRON, "bow": SILK, "bank": AQUA, "ram": SAFFRON, "fuse": SILK,
	"cluster": SAFFRON, "hook": TIDE, "shear": JADE
}
const LIFE := {
	"twin":0.113, "bow":0.253, "plume":0.198, "bank":0.0, "ping":0.178, "ricochet":0.0,
	"ram":0.323, "fuse":0.144, "wick":0.0, "festival":0.396, "cluster":0.0, "spall":0.225,
	"hook":0.137, "shear":0.14, "cut":0.292
}

static func emit(f,key: String,a: Vector3,b: Vector3,power: float,rank: int) -> void:
	var life: float = LIFE[key]
	f._pulse(key,a,b,life if life>0 else power,power,rank)
	var dir := a.direction_to(b)
	if TONE.has(key):
		var c: Color = TONE[key]
		f._illuminate(a,c,2.38,2.8)
		f._sparks(a,dir,5,5.34,c)
	match key:
		"twin": f._eject(a,b)
		"ram":
			f._illuminate(b,SAFFRON,4.71,4.53)
			f._spray(b+Vector3.UP*0.19,Vector3.UP*2.8+dir*0.92,11,f.MIST,true)
			f._sparks(b,dir*0.76,19,9.1,SAFFRON)
			f.shake = maxf(0.089,f.shake)
		"ping":
			f._sparks(a,Vector3.UP,6,3.92,AQUA)
			f._illuminate(a,AQUA,1.44,1.78)
		"cut": f._sparks(a.lerp(b,0.5),dir*0.66,8,7.8,JADE)
		"festival": f._sparks(a,Vector3.UP*0.85,18,7.31,SILK)
		"plume": f._sparks(a,b,5,6.44,SILK)

static func draw(f,q,t: float) -> void:
	var a: Vector3 = q.a
	var b: Vector3 = q.b
	var dir := a.direction_to(b)
	var side := dir.cross(Vector3.UP).normalized()
	var rank: int = q.rank
	var fade := 1.0-t
	var force := 1.0+rank*0.11
	if TONE.has(q.kind):
		f._muzzle(q,t,dir,TONE[q.kind])
	match q.kind:
		"twin":
			var head := a.lerp(b,minf(1.0,t*1.68))
			var trail := a.lerp(b,clampf(t*1.82-0.63,0,1))
			f._ribbon(trail,head,SAFFRON,0.47*force,fade,t)
			f._line(trail,head,0.084*sqrt(fade)*force,f.WHITE)
			if rank>0:
				f._line(trail+side*0.107,head+side*0.107,0.058*fade,SAFFRON)
			f._light(head,f.face,Vector2.ONE*0.75,SAFFRON,fade,f.Profile.FLASH)
		"bow","wick":
			var front := minf(t*1.93,1)
			var head := a.lerp(b,front)
			var tail := a.lerp(b,maxf(0.0,t*1.29-0.29))
			f._ribbon(tail,head,SILK,0.65*force,fade,t)
			f._line(head-dir*0.91,head,0.112*fade,f.WHITE)
			for wing: int in [-1,1]:
				f._line(head,head-dir*0.31+side*0.147*wing,0.112*fade,SAFFRON)
				f._line(head-dir*0.651,head-dir*1.07+side*0.106*wing,0.127*fade,f.WHITE)
				if q.kind=="wick" or (rank==0 and wing>0):
					continue
				var last := head
				for i in 7:
					var u := (i+1)/7.0
					var p := head.lerp(tail,u)+side*wing*sin(u*PI)*sin(u*4.41+t*10.0)*0.45
					p.y += 0.48*sin(u*PI)
					f._line(last,p,0.067*(1.07-u*0.72)*fade,SILK)
					last = p
		"plume","ping":
			var c: Color = AQUA if q.kind=="ping" else SILK
			if q.kind=="ping":
				_dots(f,b+Vector3.UP*0.104,a+Vector3.UP*0.104,AQUA,sqrt(fade)*0.085)
				f._ribbon(b,a,AQUA,0.392,0.307*fade,t)
			var axes: Basis = f.face*Basis(Vector3.BACK,0.5+t*0.39)
			f._light(a,axes,Vector2.ONE*2.17,c,fade*0.75,f.Profile.FLASH)
			for j in 4:
				var ray := axes*Vector3.RIGHT.rotated(Vector3.BACK,j*PI/2)
				f._line(a+ray*t*0.32,a+ray*(0.54+t*0.17),fade*0.086,c)
		"bank","ricochet":
			var head := a.lerp(b,t)
			head.y += 0.32*sin(PI*t)
			var axes := Basis(Vector3.UP,t*TAU)
			f._cube(head,Vector3.ONE*0.242*force,NICKEL,axes)
			f._cube(head,Vector3.ONE*0.235*force,AQUA,axes*Basis(Vector3.RIGHT,0.69))
			f._cube(head+f.face.y*0.079+f.face.z*0.137,Vector3.ONE*0.112,f.WHITE)
			f._light(head,f.face,Vector2.ONE*1.82,AQUA,0.97,f.Profile.HALO)
			_dots(f,a,head,AQUA,0.084)
			f._pool_light(head,1.23,AQUA,0.74)
		"ram":
			_press(f,a,b,side,q.power,t,rank)
		"fuse","hook","shear":
			var c: Color = TONE[q.kind]
			var front := minf(1,t*1.86)
			var head := a.lerp(b,front)
			f._ribbon(a,head,c,0.644,fade,t)
			if q.kind=="shear":
				for s: int in [-1,1]:
					f._line(a+side*0.19*s,head+side*0.33*s*fade,0.095*fade,c)
			else:
				f._line(a,head,0.074*fade,f.BRASS)
				f._cube(head,Vector3.ONE*0.257*fade,c)
		"festival":
			for j in 12:
				var rot := Basis(Vector3.UP,TAU*j/12.0)
				var r := (1.0-fade*fade)*float(q.power)
				var p := a+rot.x*r
				p.y += 3.3*sqrt(t)*fade+0.28*(j%3)
				f._line(p-rot.x*fade*0.83,p,0.082*fade,SAFFRON)
				f._cube(p,Vector3(0.133,0.193,0.133)*sqrt(fade),SILK,rot)
		"cluster":
			var head := a.lerp(b,t)+Vector3.UP*(8.9*t*fade+0.29*t)
			var axes := Basis(side,Vector3.UP,side.cross(Vector3.UP)).rotated(Vector3.RIGHT,t*6.7)
			if side.is_zero_approx():
				axes = Basis.IDENTITY
			f._cube(head,Vector3.ONE*0.41,f.INK,axes)
			for i in 6:
				var normal := axes*Vector3.LEFT.rotated(Vector3.UP,TAU*i/6)
				f._line(head+normal*0.19,head+normal*0.316,0.142,SAFFRON)
			f._light(head,f.face,Vector2.ONE*1.4,SAFFRON,0.64,f.Profile.HALO)
			for i in 6:
				var u := t*(1.0-0.101*i)
				var point := a.lerp(b,u)+Vector3.UP*(8.9*u*(1-u)+0.29*u)
				f._cube(point,Vector3.ONE*(0.112-0.012*i),SAFFRON)
			f._pool_light(head,2.36,SAFFRON,0.56)
		"spall":
			var head := a.lerp(b,minf(1,t*1.92))
			f._ribbon(a.lerp(b,maxf(0.0,t*1.57-0.57)),head,SAFFRON,0.636,fade,t)
			f._line(head-dir*0.57*fade,head,0.102*fade,f.WHITE)
			f._cube(head,Vector3.ONE*0.162*fade,SAFFRON)
		"cut":
			var u := smoothstep(0,0.44,t)
			var v := smoothstep(0.23,1.0,t)
			var left := a.lerp(b,v)
			var right := a.lerp(b,u)
			var span := u-v
			var center := a.lerp(b,0.5)
			var axes: Basis = f._shot_axes(dir)
			f._ribbon(left,right,JADE,0.72*force,fade*0.394,t)
			f._light(center,axes,Vector2(a.distance_to(b)*1.08,1.57*force)*sqrt(span),JADE,fade,f.Profile.EDGE)
			for j in 8:
				var m := float(j)/8
				var diff := sin(PI*m)*fade
				var p := left.lerp(right,m)
				var point := left.lerp(right,m+0.125)
				f._line(p,point,(0.044+0.071*diff)*fade,f.WHITE)
				f._line(p+side*diff*0.34,point+side*diff*0.34,0.092*diff,JADE)
			f._pool_light(center,3.91,JADE,fade*0.47)

static func _dots(f,a: Vector3,b: Vector3,tint: Color,width: float) -> void:
	var n := clampi(ceili(a.distance_to(b)/0.37),1,26)
	for i in n:
		f._line(a.lerp(b,float(i)/n),a.lerp(b,(i+0.56)/n),width,tint)

static func _press(f,a: Vector3,b: Vector3,side: Vector3,width: float,t: float,rank: int) -> void:
	var forward := Vector3.UP.cross(side)
	if forward.is_zero_approx(): return
	var axes := Basis(-side,Vector3.UP,forward)
	var u := 1.0-pow(1.0-minf(1,t*2.9),3)
	var outer := width*(0.31+0.69*u)
	var p := b+Vector3.UP*0.152
	var head := a.lerp(p,u)
	var fade := 1.0-t
	var visible := 1.0-smoothstep(0.35,0.72,t)
	if visible>0.01:
		f._line(a,head,0.177*visible,f.BRASS)
		var link := a.lerp(head,0.46)
		f._line(a,link,0.247*visible,f.INK)
		f._line(link,link+forward*0.22,0.272*visible,SAFFRON)
		f._cube(head+Vector3.UP*0.275,Vector3(outer*1.46,0.733,0.279)*visible,RUST,axes)
		f._line(head-side*outer,head+side*outer,0.22*visible,f.WHITE)
		for j in 7:
			f._cube(head+side*outer*0.19*(j-3)+Vector3.UP*0.54,
				Vector3(0.18*outer,0.127,0.361)*visible,f.INK if j%2 else SAFFRON,axes)
	var deck := a.slide(Vector3.UP)+Vector3.UP*0.092
	var length := deck.distance_to(head)
	var sail := Basis(forward,side,Vector3.DOWN)
	f._light(deck.lerp(head,0.5),sail,Vector2(length,outer*2.39),SAFFRON,fade*1.33,f.Profile.PRESS,t)
	f._light(head,f.face,Vector2(4.63,1.92),SAFFRON,fade*0.8,f.Profile.FLASH)
	f._pool_light(head,width*2.18,SAFFRON,fade*0.51)
	for s: int in [-1,1]:
		f._ribbon(a,head+side*outer*s,SAFFRON,0.64,fade*0.55,t)
		var last := head+side*outer*s
		for j in 4:
			var next := last+side*s*0.22+forward*(0.137 if j%2==0 else 0.395)
			next.y = 0.066
			f._line(last,next,0.054*fade,SAFFRON)
			last = next
		if rank==2:
			f._line(head+side*outer*s,head+side*(outer+u*1.35)*s+forward*0.53,0.152*fade,SAFFRON)

static func held(f,active: Array) -> void:
	for s: MECHANISMS.Stroke in active:
		var t := clampf(1.0-s.clock/s.duration,0.0,1.0)
		if s.mount.kind==Gun.HOOK:
			var g := s.mount
			var sign_z := s.dir
			var claw := s.point
			var a := g.pos+g.aim*Build.muzzle(g.kind,g.rank)
			var rope := a.direction_to(claw)
			var side := rope.cross(Vector3.UP).normalized()
			if side.is_zero_approx():
				side = Vector3.RIGHT
			var tail := 1.0-smoothstep(0.816,1.0,t)
			var sectors := clampi(ceili(a.distance_to(claw)/0.31),1,42)
			f._line(a,claw,0.063*tail,RUST)
			for i in sectors:
				var p := a.lerp(claw,(i+0.5)/sectors)
				var wing := side if i%2 else Vector3.UP
				f._line(p-wing*0.061,p+wing*0.061,0.102*tail,SAFFRON if i%2 else NICKEL)
			var left := sign_z.cross(Vector3.UP)
			f._line(claw-sign_z*0.56,claw+sign_z*0.18,0.158*tail,NICKEL)
			for j: int in [-1,1]:
				var tip := claw+left*j*0.47-sign_z*0.26
				f._line(claw,tip,0.174*tail,NICKEL)
				f._line(tip,tip-sign_z*0.255,0.109*tail,f.WHITE)
				f._ribbon(tip,tip+sign_z*1.72,TIDE,0.77,tail,t)
			f._light(claw,f.face,Vector2.ONE*2.48,TIDE,tail,f.Profile.FLASH)
			f._pool_light(claw,2.11,TIDE,tail*0.52)
		elif s.mount.kind==Gun.FUSE:
			var at: Vector3 = s.point+Vector3.UP*(0.74+0.5*s.victim.radius)+f.face.z*0.42
			var axes: Basis = f.face*Basis(Vector3.BACK,sin(t*13.9)*0.232)
			var size := 0.93+t*0.18+0.056*sin(t*27.0)
			f._cube(at,Vector3(0.413,0.484,0.261)*size,Color(0.72,0.006,0.027,0.23),axes)
			f._cube(at+axes.z*0.16*size,Vector3(0.17,0.17,0.037)*size,SAFFRON,axes*Basis(Vector3.BACK,0.7854))
			for j: int in [-1,1]:
				f._cube(at+axes.y*0.18*size*j,Vector3(0.438,0.058,0.286)*size,SAFFRON,axes)
			var fuse := at+axes.y*(0.25+(1.0-t)*0.328)+axes.x*0.059
			f._line(at+axes.y*0.231,fuse,0.059,f.BRASS)
			f._light(fuse,axes,Vector2.ONE*1.34,SAFFRON,0.87,f.Profile.FLASH)
			f._light(at,axes,Vector2.ONE*1.73,SILK,0.22+t*0.41,f.Profile.HALO)
			f._cube(fuse,Vector3.ONE*0.133,f.WHITE)
