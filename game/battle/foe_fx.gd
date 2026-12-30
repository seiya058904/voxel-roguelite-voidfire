extends RefCounted
## Ground effects start only on release. Thin trails and dust fade outward
## without leaving a second persistent danger footprint on the floor.
const LIFE := {"whorl":0.254,"paired":0.176,"sugar":0.291,"carapace":0.133,
	"hammerfall":0.392,"pour":0.46,"croak":0.436,"petals":0.381,"snip":0.221,"spores":0.54}
const SUGAR := Color(0.96,0.031,0.046,0.54)
const REED := Color(0.12,0.93,0.21,0.38)
const INK := Color(0.98,0.062,0.561,0.471)
const CHAR := Color(0.087,0.061,0.134,0.023)
const PEARL := Color(1.0,0.737,0.278,0.63)

static func emit(f,key: String,a: Vector3,b: Vector3,power: float) -> void:
	f._pulse(key,a,b,LIFE[key],power)
	match key:
		"hammerfall":
			f._spray(a,Vector3.UP*1.79,13,CHAR,true)
			f._sparks(a,Vector3.UP,12,9.37,PEARL)
			f._illuminate(a+Vector3.UP*0.53,f.FLAME,2.91,3.02)
			f.shake = maxf(f.shake,0.084)
		"carapace": f._sparks(a+b*0.66,b,4,5.03,PEARL)
		"pour": f._sparks(a,Vector3.UP,6,5.2,f.FLAME)
		"croak": f._illuminate(a+Vector3.UP*0.63,REED,2.65,3.87)
		"spores": f._spray(a,Vector3.UP*2.73,7,INK)
		"snip": f._sparks(b,Vector3.UP,5,5.56,SUGAR)

static func draw(f,q,t: float) -> void:
	var u := 1.0-t
	var ease := 1.0-u*u*u
	var a: Vector3 = q.a
	var b: Vector3 = q.b
	var radius: float = q.power
	var at := a+Vector3.UP*0.083
	match q.kind:
		"whorl":
			for i in 3:
				var rot: Basis = Basis(Vector3.UP,i*TAU/3.0+ease*5.14)*f.GROUND
				var pos: Vector3 = at+Vector3.UP*(i*0.116+0.091*u)
				f._light(pos,rot,Vector2.ONE*radius*2.15,SUGAR,0.83*u,f.Profile.CRESCENT,0.58*t)
				var edge: Vector3 = pos+rot.x*radius*0.87
				f._cube(edge,Vector3(0.13,0.37,0.145)*u,PEARL,rot)
		"paired":
			var side := a.direction_to(b).cross(Vector3.UP).normalized()
			for s in [-1,1]:
				var tip: Vector3 = a+side*(1.56*s)
				f._light(tip,f.face,Vector2.ONE*1.05,SUGAR,u,f.Profile.FLASH,t)
		"sugar":
			for s in [-1,1]:
				var head: Vector3 = a+b*s*ease+Vector3.UP*(sin(PI*t)*0.59-t*a.y)
				f._cube(head,Vector3.ONE*0.243*u,SUGAR,Basis(Vector3(0,0.6,0.8),t*4.92*s))
				f._light(head,f.face,Vector2.ONE*1.04,SUGAR,u,f.Profile.HALO)
		"carapace":
			var p := a+b*0.71
			f._light(p,f.face,Vector2.ONE*1.35,PEARL,u,f.Profile.SHIELD,t)
		"snip":
			var head := a.lerp(b,ease)
			f._line(a.lerp(b,t*t),head,0.126*u,PEARL)
			f._ribbon(a,head,SUGAR,radius*2.56,u,t)
			f._light(head,f.face,Vector2.ONE*0.729,SUGAR,u,f.Profile.FLASH,t)
		"hammerfall":
			f._light(at,f.GROUND,Vector2.ONE*radius*2.08,f.FLAME,u,f.Profile.BLAST,t)
			for i in 9:
				var frame := Basis(Vector3.UP,i*TAU/9.0)
				var pos := at+frame.z*ease*radius
				pos.y += sin(PI*t)*(0.193+i%3*0.148)
				f._cube(pos,Vector3(0.284,0.218,0.431)*u,CHAR,frame*Basis(Vector3.RIGHT,t*4.16))
		"pour":
			f._light(at,f.GROUND,Vector2.ONE*radius*2.3,f.FLAME,0.92*u,f.Profile.ASH,t)
			for i in 6:
				var frame := Basis(Vector3.UP,i*TAU/6.0+0.173)
				var p := at+frame.z*radius*ease*0.76
				p.y += sin(PI*t)*(0.378+i%3*0.117)
				f._cube(p,Vector3(0.238,0.365,0.195)*u,f.HONEY,frame)
		"croak":
			f._light(at,f.GROUND,Vector2.ONE*radius*2.0,REED,0.673*u,f.Profile.WAVE,t)
			for i in 6:
				var p := at+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/6.0)*radius*ease
				p.y += 0.786*t
				f._cube(p,Vector3(0.107,0.424,0.115)*u,REED,f.face)
				f._cube(p,Vector3(0.402,0.112,0.115)*u,REED,f.face)
		"petals":
			var p := a.lerp(b,ease)+Vector3.UP*0.73*sin(t*PI)
			f._cube(p,Vector3(0.133,0.243,0.118)*u,INK,Basis(Vector3.BACK,t*3.28))
			f._light(p,f.face,Vector2.ONE*0.88,REED,u,f.Profile.HALO)
		"spores":
			f._light(at,f.GROUND,Vector2.ONE*radius*2.21,INK,0.734*u,f.Profile.LOTUS,t)
			for i in 9:
				var arm := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/9.0+0.47*t)
				var p := at+arm*ease*(radius-0.109*(i%3))
				p.y += t*(2.298-0.471*(i%3))
				f._cube(p,Vector3.ONE*0.182*sqrt(u),INK,Basis(Vector3(0.8,0,0.6),t*5.3))
