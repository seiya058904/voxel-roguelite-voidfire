extends RefCounted
## Joinery shared by the new mount families. All dimensions are in rig space.
const K := preload("kit.gd")
const Build := preload("res://battle/build.gd")
const Gun := Build.Gun
const SIDE := Vector3(0, PI/2.0, 0)
const TOP := Vector3(PI/2.0, 0, 0)
const INK := Color("171b2b")
const IRON := Color("34314b")
const BRASS := Color("be6717")
const GOLD := Color("ffbd40")
const CREAM := Color("ffe7ac")
const HOT := Color("e41527")
const RED := Color("890e2c")
const NAVY := Color("1d417d")
const JADE := Color("00a982")
const MINT := Color("64ffd9")

static func casing(f: K,c: Color,r: float,h: float,z := -0.39,length := 0.64) -> void:
	f.block(Vector3(0,0,z),Vector3(r*2.0,h*2.0,length),c,r*0.32,Vector3.ZERO,0.026)
	f.block(Vector3(0,0,z-length*0.5),Vector3(r*1.85,h*1.84,0.14),INK,r*0.23)
	f.block(Vector3(0,0,z-length*0.5-0.066),Vector3(r*1.36,h*1.3,0.084),BRASS,r*0.21)
	f.block(Vector3(0,0,z-length*0.5-0.112),Vector3(r,h*0.88,0.035),IRON,0.04)
	for s: int in [-1,1]:
		var at := Vector3(s*r,-h*0.28,z+length*0.21)
		hub(f,at,s,0.113)
		f.block(Vector3(s*(r-0.055),h*0.13,z-length*0.32),Vector3(0.147,h*1.77,0.084),GOLD,0.026)
		f.block(Vector3(s*0.161,h*0.9,z-0.26),Vector3(0.094,0.187,0.102),BRASS,0.018)
	f.block(Vector3(0,h*0.9+0.085,z-0.26),Vector3(0.39,0.085,0.101),INK,0.02)

static func hub(f: K,at: Vector3,sign_x: float,r: float) -> void:
	var sideways := Vector3.RIGHT*sign_x
	f.wheel(at,r*1.12,0.096,INK,SIDE)
	f.wheel(at+sideways*0.041,r*0.94,0.088,GOLD,SIDE)
	f.wheel(at+sideways*0.083,r*0.52,0.064,BRASS,SIDE,6)
	f.wheel(at+sideways*0.12,r*0.32,0.021,CREAM,SIDE,6)

static func band(f: K,a: Vector3,b: Vector3,w: float,h: float,c: Color) -> void:
	var direction := a.direction_to(b)
	var up := Vector3.FORWARD if absf(direction.y)>0.98 else Vector3.UP
	f.block((a+b)*0.5,Vector3(w,h,a.distance_to(b)+0.017),c,w*0.21,Basis.looking_at(direction,up,true).get_euler(),w*0.075)

static func ring(f: K,o: Vector3,r: float,w: float,depth: float,c: Color,rot := Vector3.ZERO,n := 10) -> void:
	var turn := Basis.from_euler(rot)
	var step := TAU/n
	for j in n:
		var pose := turn*Basis(Vector3.BACK,step*j)
		f.block(o+pose.y*r,Vector3(2.0*tan(step*0.5)*r+w*0.35,w,depth),c,0.016,pose.get_euler(),w*0.087)

static func socket(f: K,at: Vector3,r: float,accent: Color) -> void:
	f.wheel(at-Vector3.BACK*0.055,r,0.137,accent)
	f.wheel(at+Vector3.BACK*0.012,r*0.68,0.048,INK)
	f.wheel(at+Vector3.BACK*0.039,r*0.42,0.012,BRASS)
	f.wheel(at+Vector3.BACK*0.047,r*0.28,0.015,INK)

static func tip(f: K,at: Vector3,w: float,d: float,depth: float,c: Color,rot := Vector3.ZERO) -> void:
	var pose := Basis.from_euler(rot)*Basis.from_euler(TOP)
	f.profile(at,PackedVector2Array([Vector2(-w,0),Vector2(w,0),Vector2(0,d)]),depth,c,pose.get_euler(),minf(w*0.1,0.012))

static func gem(f: K,at: Vector3,r: float,c: Color,rot := Vector3.ZERO) -> void:
	# Three stepped facets catch the key even when the centre is unlit.
	f.wheel(at,r,r*0.70,c,rot,10)
	var depth := Basis.from_euler(rot).z*r
	for sign_z in [-1,1]:
		f.wheel(at+depth*sign_z*0.45,r*0.88,r*0.39,c,rot,10)
		f.wheel(at+depth*sign_z*0.7,r*0.68,r*0.27,c,rot,10)
		f.wheel(at+depth*sign_z*0.856,r*0.44,r*0.134,c,rot,10)

static func glow(led: K,rig: Node3D,c: Color) -> void:
	var mat := K.led(c,1.59)
	mat.resource_local_to_scene = true
	led.finish(rig,"Ember",Vector3.ZERO,mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
