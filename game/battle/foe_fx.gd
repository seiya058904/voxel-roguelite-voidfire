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
const K := preload("species.gd").Id
const LACQUER := Color(0.71,0.031,0.027,0.06)
const PORCELAIN := Color(0.91,0.76,0.57,0.05)
const BRONZE := Color(0.66,0.251,0.018,0.14)
const VERDIGRIS := Color(0.017,0.34,0.325,0.057)

# The spray owns capacity, pooling, lifetime and randomness. Re-form only
# newly emitted pieces so a crowded pool cannot recolour another impact.
static func fracture(f,kind: int,at: Vector3,kick: Vector3,paint: Color,elite: bool) -> void:
	var first: int = f.particles.size()
	f._spray(at,kick+Vector3.UP*0.85,38 if elite else 7,paint,true)
	if first>=f.particles.size(): return
	var line := kick.slide(Vector3.UP).normalized()
	if line.is_zero_approx(): line = Vector3.FORWARD
	var side := Vector3.UP.cross(line)
	var radius := 1.63 if elite else 1.0
	for i in mini(f.particles.size()-first,4):
		var p = f.particles[first+i]
		var s := 1.0 if i%2==0 else -1.0
		var pair := i<2
		var drift: Vector3 = p.v*0.21+kick*0.62
		match kind:
			K.MOUSE:
				# The key ejects high, two ear plates split along the hit.
				p.size = Vector3(0.163,0.081,0.212) if pair else Vector3(0.078,0.277,0.086)
				p.clr = paint if pair else BRONZE
				p.v = drift+side*s*(2.91 if pair else 0.73)+Vector3.UP*(2.34 if pair else 5.94)
			K.BUN:
				p.size = Vector3(0.34,0.113,0.241) if pair else Vector3(0.147,0.219,0.149)
				p.clr = PORCELAIN if pair else LACQUER
				p.v = drift+side*s*(1.84 if pair else 2.89)+Vector3.UP*(5.66 if pair else 1.49)
			K.SAUCER,K.TOP,K.SANDS,K.ORRERY:
				p.size = Vector3(0.321,0.076,0.184)*radius
				p.clr = paint if pair else BRONZE
				p.v = drift+(side if pair else line)*s*4.12+Vector3.UP*1.15
				p.rotation = s*PI*0.5 if pair else 0.0
			K.HARE,K.FERRET,K.COURIER:
				p.size = Vector3(0.112,0.393,0.099) if pair else Vector3(0.183,0.15,0.229)
				p.clr = PORCELAIN if pair else BRONZE
				p.v = drift+side*s*1.56+line*(2.03 if pair else -2.52)+Vector3.UP*(5.2 if pair else 2.7)
			K.LANTERN,K.KILN,K.MOTH,K.JELLY,K.BARGE:
				p.size = Vector3(0.108,0.348,0.119)*radius
				p.clr = paint if pair else LACQUER
				p.v = drift+(side if pair else line)*s*2.23+Vector3.UP*(5.83 if pair else 4.27)
				p.gravity = 12.7
			K.FISH,K.SPARROW,K.RAY,K.SQUID,K.CRANE,K.CROW,K.PEACOCK:
				p.size = Vector3(0.377,0.074,0.171)*radius
				p.clr = LACQUER if kind==K.FISH else paint
				p.v = drift+side*s*(4.21 if pair else 2.07)+line*(1.01 if pair else -2.14)+Vector3.UP*2.76
			K.PARASOL,K.FROG,K.WEAVER,K.MASK:
				p.size = Vector3(0.306,0.061,0.30)*radius if pair else Vector3(0.083,0.421,0.081)*radius
				p.clr = paint if pair else BRONZE
				p.v = drift+side*s*(2.21 if pair else 1.53)+Vector3.UP*(4.79 if pair else 2.14)
				p.gravity = 10.9 if pair else 22.1
			K.CENSER,K.SCARAB,K.APE,K.WALRUS,K.BULL,K.FOUNDRY,K.ORCA:
				p.size = Vector3(0.325,0.148,0.263)*radius
				p.clr = VERDIGRIS if kind==K.CENSER and pair else (paint if pair else BRONZE)
				p.v = drift*0.8+side*s*1.51+line*(1.75 if pair else -1.63)+Vector3.UP*(4.68 if pair else 0.58)
				p.gravity = 29.7
			K.CRAB,K.MANTIS,K.SKATER,K.STAG,K.HOUND:
				p.size = Vector3(0.182,0.184,0.371)*radius if pair else Vector3(0.193,0.133,0.147)*radius
				p.clr = LACQUER if kind==K.CRAB else paint
				p.v = drift+side*s*(3.85 if pair else 2.2)+Vector3.UP*(3.62 if pair else 0.67)
				p.gravity = 24.0
			K.RATTLE,K.BELL,K.STAMP,K.ENGINE,K.CONDUCTOR:
				p.size = Vector3(0.198,0.231,0.192)*radius if pair else Vector3(0.238,0.10,0.298)*radius
				p.clr = LACQUER if pair else PORCELAIN
				p.v = drift+side*s*(3.21 if pair else 1.22)+Vector3.UP*(4.7 if pair else 2.18)
			_:
				p.size = Vector3(0.218,0.135,0.226)*radius
				p.v = drift+(side if pair else line)*s*2.56+Vector3.UP*2.89
		# Opposing plates peel away from the strike. Heavy castings tumble
		# less than fabric or porcelain and lose spin on the first bounce.
		p.axis = ((line if pair else side)+Vector3.UP*(0.23+0.11*i)).normalized()
		p.spin = s*(11.3 if pair else 14.1)*sqrt(19.0/p.gravity)/radius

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
