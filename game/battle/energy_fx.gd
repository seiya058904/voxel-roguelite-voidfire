extends RefCounted
const Elements := preload("elements.gd")
const Gun := Elements.Gun
const SCARLET := Color(1.0,0.125,0.012,0.73)
const GOLD := Color(1.0,0.531,0.057,0.76)
const LEAF := Color(0.23,1,0.026,0.53)
const PEARL := Color(0.163,0.971,1.0,0.59)
const LILAC := Color(0.462,0.071,1.0,0.68)
const ROSE := Color(1.0,0.073,0.61,0.83)
const WHITE := Color(0.87,0.94,1.0,0.71)
const SPECTRUM := [ROSE,PEARL,GOLD]
const TONE := {"dragon":SCARLET, "prism":ROSE, "thunder":LILAC, "spire":PEARL,
	"gong":GOLD, "dew":LEAF, "solar":GOLD, "aegis":PEARL}
const LIFE := {"dragon":0.381,"coal":0.139,"steam":0.324,"prism":0.206,"spectrum":0.234,
	"thunder":0.162,"polarize":0.0,"bolt":0.279,"spire":0.204,"icepeak":0.378,
	"gong":0.271,"resound":0.27,"dew":0.233,"bubble":0.24,"sprout":0.21,
	"solar":0.291,"sunset":0.288,"aegis":0.234,"parry":0.273}

static func emit(f,key: String,a: Vector3,b: Vector3,power: float,rank: int) -> void:
	var life: float = LIFE[key]
	f._pulse(key,a,b,life if life>0.0 else power,power,rank)
	if TONE.has(key):
		var c: Color = TONE[key]
		f._illuminate(a,c,2.33,3.2)
		f._sparks(a,a.direction_to(b)*0.82,6,6.2,c)
	match key:
		"steam":
			f._spray(a,Vector3.UP*1.42,7,Color(0.84,0.947,1.0,0.121),true)
			f._sparks(a,Vector3.UP*0.73,9,5.91,WHITE)
		"parry":
			f._illuminate(a,PEARL,4.3,3.38)
			f._sparks(a,a.direction_to(b),13,6.48,GOLD)
		"bolt":
			f._illuminate(a+Vector3.UP*1.94,LILAC,4.8,4.27)
			f._sparks(a,Vector3.UP*1.2,12,6.73,LILAC)
			if not a.is_equal_approx(b):
				f._illuminate(b+Vector3.UP*1.91,LILAC,3.65,4.0)
				f._sparks(b,Vector3.UP*1.2,8,6.73,LILAC)
			f.shake = maxf(f.shake,0.064)
		"icepeak":
			f._sparks(a.lerp(b,0.5),Vector3.UP*1.17,3,4.3,PEARL)
		"sunset":
			f._illuminate(a+Vector3.UP*0.65,SCARLET,3.56,3.26)
			f._sparks(a,Vector3.UP*0.58,13,7.13,GOLD)

static func draw(f,q,t: float) -> void:
	var a: Vector3 = q.a
	var b: Vector3 = q.b
	var u := 1.0-t
	var size := 1.0+0.126*int(q.rank)
	var dir := a.direction_to(b)
	var side := dir.cross(Vector3.UP).normalized()
	if TONE.has(q.kind):
		f._muzzle(q,t,dir,TONE[q.kind])
	match q.kind:
		"dragon": _breath(f,a,b,side,q.power,t)
		"coal":
			var pos := a+Vector3.UP*(0.33+t*0.54)
			f._cube(pos,Vector3(0.1,0.198,0.11)*u,GOLD)
			f._light(pos,f.face,Vector2.ONE*1.148,SCARLET,u*0.64,f.Profile.HALO)
		"steam":
			var base := a.slide(Vector3.UP)+Vector3.UP*0.056
			f._light(base,f.GROUND,Vector2.ONE*float(q.power)*2.1,PEARL,u,f.Profile.BLAST,t)
			for j in 5:
				var drift := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5+t*0.76)
				var cloud := a+drift*(0.18+t*0.85)+Vector3.UP*t*(1.32+0.25*sin(j*3.7))
				var tint := PEARL.lerp(WHITE,smoothstep(0.04,0.64,t))
				f._light(cloud,f.face,Vector2.ONE*(1.34+t*0.93),tint,0.346*u,f.Profile.HALO)
				if j%2==0:
					var roll: Basis = f.face*Basis(Vector3.BACK,(j-2)*t*0.74)
					var width := 0.47+t*0.86
					f.brush.stamp(f.Mark.SLIP,cloud,roll,width,width*1.42,tint,u*0.81,t,j*0.37)
				var fleck := cloud+drift*0.39*t+Vector3.UP*(0.65*t-1.33*t*t)
				f._cube(fleck,Vector3(0.054,0.227,0.054)*u,PEARL,Basis(drift,j+4.7*t))
		"prism":
			f._ribbon(a,b,WHITE,0.98*size,u*0.78,t)
			var verts := PackedVector3Array()
			for j in 3:
				verts.append(b+f.face*Vector3.UP.rotated(Vector3.BACK,j*TAU/3+t)*0.69*size)
			for j in 3:
				f._line(verts[j],verts[(j+1)%3],0.082*u,SPECTRUM[j])
				f._line(b,verts[j],0.043*u,WHITE)
			f._light(b,f.face,Vector2.ONE*2.39,ROSE,0.51*u,f.Profile.FLASH)
		"spectrum","sprout","aegis":
			var c: Color = SPECTRUM[int(q.power)] if q.kind=="spectrum" else (LEAF if q.kind=="sprout" else PEARL)
			var head := a.lerp(b,minf(1.0,t*4.65))
			f._line(a,head,0.083*size*sqrt(u),c)
			f._ribbon(a,head,c,0.784,u*0.57,t)
			f._light(head,f.face,Vector2.ONE*1.67,c,u*0.77,f.Profile.FLASH)
		"thunder","polarize":
			f._ribbon(a,b,LILAC,0.52,u*0.351,t)
			var n := clampi(ceili(a.distance_to(b)*1.4),3,20)
			for j in n:
				var v := (j+0.5)/n
				var pos := a.lerp(b,v)+side*(0.194*sin(t*8.5+j*3.77))
				f._cube(pos,Vector3.ONE*0.115*u,LILAC,Basis(Vector3.UP,t+v))
		"bolt":
			_lightning(f,a,t,size)
			if not a.is_equal_approx(b):
				_lightning(f,b,t,size*0.91)
				var h := Vector3.UP*0.27
				f._ribbon(a+h,b+h,LILAC,1.14*float(q.power),u*0.69,t)
				# A broken centre conductor flashes between the two pillars.
				# The outer rails below still mark the complete width.
				var start := a+h
				var pulse := floorf(t*4.61)
				for j in range(1,8):
					var bend := sin(j*4.86+pulse*1.54)*sin(j*PI/7.0)
					var point: Vector3 = a.lerp(b,j/7.0)+h+side*bend*q.power*0.49
					f._line(start,point,0.081*u,WHITE if j%2 else LILAC)
					start = point
				for s: int in [-1,1]:
					var v := h+side*float(q.power)*s
					f._line(a+v,b+v,0.058*u,LILAC)
		"spire","solar","dew":
			var c: Color = TONE[q.kind]
			var head := a.lerp(b,minf(1.0,t*1.58))
			if q.kind=="dew": head.y += 1.87*sin(PI*minf(t*1.58,1.0))
			f._ribbon(a,head,c,0.746*size,u*0.473,t)
			f._light(head,f.face,Vector2.ONE*1.73,c,u*0.63,f.Profile.HALO)
		"icepeak":
			var m := a.lerp(b,0.5)+Vector3.UP*0.061
			var n := 5 if q.power>2.0 else 2
			var amount := smoothstep(0,0.21,t)*smoothstep(0,0.53,u)
			for j in n:
				var p: Vector3 = m+side*((j/float(n-1)-0.5)*q.power*1.33)
				var tip := p+(Vector3.UP*(1.28+0.548*sin(j*4.42+a.z))+dir*0.61)*amount
				var length := p.distance_to(tip)
				f._light(p.lerp(tip,0.52),f._shot_axes(tip-p),Vector2(length*1.3,0.49*amount),PEARL,0.423*amount,f.Profile.CRYSTAL)
				f._line(p,tip,0.065*amount,WHITE)
				f._line(p+side*0.115*amount,tip,0.049*amount,PEARL)
			f._pool_light(m,float(q.power)*3.03,PEARL,0.315*amount)
		"gong","resound":
			var wave := b if q.kind=="gong" else a
			f._light(wave,f.face,Vector2.ONE*(1.52+t*0.99),GOLD,0.66*u,f.Profile.HALO)
			f._ring(wave+Vector3.UP*t,0.39+0.87*t,GOLD,0.084*u,14)
		"bubble":
			for j in 7:
				var rot := Basis(Vector3.UP,j*2.398+0.127*t)
				var p: Vector3 = a+rot.x*q.power*(0.28+0.573*sin(j*3.69))+Vector3.UP*(0.19+t*0.61)
				f._cube(p,Vector3.ONE*(0.083+0.118*sin(t*PI)),LEAF if j%3 else LILAC,rot)
				f._light(p,f.face,Vector2.ONE*0.996,LEAF,u*0.57,f.Profile.HALO)
		"sunset":
			var span := float(q.power) if q.rank==2 else 1.67
			f._light(a+Vector3.UP*0.45,f.face,Vector2.ONE*(1.88+t*2.19),GOLD,u,f.Profile.FLASH)
			f._light(a+Vector3.UP*0.08,f.GROUND,Vector2.ONE*span*2.03,SCARLET,u,f.Profile.BLAST,t)
			if q.rank==2:
				for i in 8:
					var at := a+Vector3.RIGHT.rotated(Vector3.UP,i*PI*0.25+0.58*t)*span*(1.0-u*u)
					f._light(at+Vector3.UP*0.23,f.face,Vector2(0.97,1.37),GOLD,u,f.Profile.SUN,t)
		"parry":
			f._light(a,f.face,Vector2(3.06,2.84),PEARL,u*0.941,f.Profile.SHIELD,t)
			f._light(a,f.face,Vector2.ONE*2.86,GOLD,u*0.851,f.Profile.FLASH)
			f._ribbon(a,b,WHITE,0.791,u,t)
			f._line(a.lerp(b,t),b,0.084*u,PEARL)

static func _breath(f,a: Vector3,b: Vector3,side: Vector3,radius: float,t: float) -> void:
	var fade := 1.0-smoothstep(0.29,1.0,t)
	var v := 1.0-pow(1.0-minf(1.0,t*2.98),2)
	var end := a.lerp(b,v)
	var advance := a.direction_to(b)
	if side.is_zero_approx(): return
	var basis := Basis(advance,side,advance.cross(side))
	var pos := a.lerp(end,0.5)
	f._light(pos,basis,Vector2(a.distance_to(end),radius*v*2.28),SCARLET,fade,f.Profile.FIRE,t)
	f._pool_light(pos,radius*1.76,SCARLET,fade*0.52)
	# Counter-rotating tongues separate above the fan, with their roots
	# attached to the outflow. The last carbons lift and cool in place.
	for j in range(-2,3):
		var lane := j*0.394+0.075*sin(j*2.39+t*9.4)
		var root := a.lerp(end,0.21+0.027*j)+side*radius*lane*v*0.21
		var crown := end+side*radius*lane*v+Vector3.UP*(0.544+0.314*sin(j*4.29+t*12.0))*v
		var length := 0.73+0.247*cos(j*1.83+t*7.32)
		f.brush.stroke(f.Mark.METEOR,root,root.lerp(crown,length),
			(0.393+0.117*radius)*v,GOLD,0.728*fade,t,j*0.25)
	for i in 22:
		var u := fposmod(i*0.371+t*1.72,1)
		var k := sin(u*11.6+t*7.8+i*2.718)
		var at := a.lerp(end,u)+side*k*radius*u*0.94+Vector3.UP*u*(0.694+0.638*sin(i*5.37+t*8.1))
		var color := SCARLET if i%3 else GOLD
		var spark := (0.091+0.11*sin(u*PI))*fade*(0.71+absf(k)*0.36)
		f._cube(at,Vector3(1.62,0.68,0.682)*spark,color,basis*Basis(Vector3.BACK,k*0.7))
		if i%4==0:
			f._light(at,f.face,Vector2.ONE*1.375,color,0.86*fade,f.Profile.HALO)

static func _lightning(f,p: Vector3,t: float,size: float) -> void:
	var fade := 1.0-smoothstep(0.11,0.74,t)
	var start := p
	var emit := floorf(t*4.61)
	for i in 8:
		var x := 0.37*sin(193.1*i+p.x+emit*13.9)
		var z := 0.31*sin(3.3*i+p.z+emit*5.19)
		var to := p+Vector3(x,(i+1)*0.787,z)
		f._line(start,to,0.103*size*fade,WHITE)
		f._ribbon(start,to,LILAC,1.71*size,fade,t)
		if i in [2,5]:
			f._line(start,start+Vector3(x*2.81,-0.928,-z*3.1),0.071*fade,LILAC)
		start = to
	f._light(p+Vector3.UP*0.166,f.face,Vector2.ONE*3.41,LILAC,0.913*fade,f.Profile.FLASH)
	f._light(p+Vector3.UP*0.061,f.GROUND,Vector2.ONE*3.66,LILAC,0.833*(1.0-t),f.Profile.BLAST,t)

static func held(f,system: Elements) -> void:
	for field in system.active:
		var t := clampf(field.age/field.life,0.0,1.0)
		match field.gun.kind:
			Gun.GONG:
				var back := field.age>0.424
				var phase := field.age/0.424 if not back else (field.life-field.age)/0.394
				var p := field.center+Vector3.UP*0.173
				var radius := 2.131*field.radius*phase
				f._light(p,f.GROUND,Vector2.ONE*radius,GOLD if not back else WHITE,
					(0.73 if not back else 0.526)*smoothstep(0.0,0.14,phase),f.Profile.WAVE,t)
			Gun.DEW:
				var p := field.center+Vector3.UP*0.044
				var scale := 2.15*field.radius*(0.877+0.13*smoothstep(0,0.18,t))
				f._light(p,f.GROUND,Vector2.ONE*scale,LEAF,0.877*smoothstep(0.0,0.29,1-t),f.Profile.LOTUS,t)
			Gun.THUNDER:
				_pole(f,field.target.p,t)
				if field.other:
					_pole(f,field.other.p,t)
					var h := Vector3.UP*0.086
					f._ribbon(field.target.p+h,field.other.p+h,LILAC,0.599,0.334,t)
			Gun.SOLAR:
				for j in 2:
					var at := field.orbital(field.age,j==1)+Vector3.UP*0.814
					f._light(at,f.face,Vector2.ONE*1.97,GOLD,1.0,f.Profile.SUN,t)
					f._pool_light(at,2.76,SCARLET,0.734)
					for i in 7:
						var u := maxf(0,field.age-(i+1)*0.027)
						var p := field.orbital(u,j==1)+Vector3.UP*0.814
						f._line(at,p,0.129*(1.0-i/7.36),GOLD if i<4 else SCARLET)
						f._ribbon(at,p,SCARLET,0.67,0.636*(1.0-i/7.0),t)
						at = p
						if u<=0: break
	if system.shields.is_empty(): return
	# A single common rim renders remaining charges from all shield mounts.
	var capacity := 0
	for shield in system.shields:
		capacity += shield.tick
	var barrier := system.shields[0]
	var phase := barrier.age/barrier.life
	var radius := Elements.INTERCEPT
	var foot := barrier.center+Vector3.UP*0.061
	f._ring(foot,radius,Color(0.024,0.634,0.797,0.198),0.048,40)
	var aim := barrier.dir
	var p := foot+aim*radius+Vector3.UP*0.916
	var axes := Basis.looking_at(aim,Vector3.UP,true)
	f._light(p,axes,Vector2(3.75,2.372),PEARL,0.627,f.Profile.SHIELD,phase)
	for i in capacity:
		var offset := (float(i)-0.5*(capacity-1))*0.113
		var dir := aim.rotated(Vector3.UP,offset)
		f._cube(foot+dir*radius,Vector3(0.174,0.111,0.174),PEARL,Basis(Vector3.UP,0.79))

static func _pole(f,p: Vector3,t: float) -> void:
	var center := p+Vector3.UP*0.066
	f._ring(center,1.17-0.339*t,LILAC,0.063,17)
	for i in 4:
		var rot := Basis(Vector3.UP,t*0.62+PI*0.5*i)
		f._cube(center+rot.x*(1.49-0.38*t),Vector3(0.259,0.077,0.131),LILAC,rot)
	f._line(center+Vector3.UP*2.37,center+Vector3.UP*(2.57+2.64*t),0.029+0.048*t,LILAC)
