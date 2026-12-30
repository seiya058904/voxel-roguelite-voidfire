extends RefCounted
## A single illuminated course. Both collision and the moving strip start at
## the first unspent point, including round caps at the two ends.
const STEPS := 128
var hub: Vector3
var radial: Vector3
var start: float
var finish: float
var sweep: float
var span: float
var width: float
var dots := PackedVector3Array()
var pad: float

func _init(at: Vector3,heading: Vector3,outer: float,inner: float,angle: float,seconds: float,r: float) -> void:
	hub = at
	radial = heading
	start = outer
	finish = inner
	sweep = angle
	span = seconds
	width = r
	pad = 0.037 if outer!=inner else 0.069
	dots.resize(STEPS+1)
	for i in dots.size():
		var u := float(i)/STEPS
		dots[i] = hub+radial.rotated(Vector3.UP,sweep*u)*lerpf(start,finish,u)

func at(u: float) -> Vector3:
	var t := clampf(u,0.0,1.0)*STEPS
	var lo := mini(STEPS-1,floori(t))
	return dots[lo].lerp(dots[lo+1],t-lo)

func tangent(u: float) -> Vector3:
	return at(u-0.007).direction_to(at(u+0.007))

func closest(p: Vector3,lo: float,hi: float) -> float:
	var first := mini(floori(lo*STEPS),STEPS-1)
	var last := mini(floori(hi*STEPS),STEPS-1)
	var a := at(lo)
	var best := INF
	for i in range(first,last+1):
		var b := dots[i+1] if i!=last else at(hi)
		var near := a if a==b else Geometry3D.get_closest_point_to_segment(p,a,b)
		best = minf(best,p.distance_squared_to(near))
		a = b
	return sqrt(best)-width

func arrival(p: Vector3,margin: float,lo: float) -> float:
	var radius := width+margin
	var first := mini(floori(lo*STEPS),STEPS-1)
	for i in range(first,STEPS):
		var a := dots[i]
		var ab := dots[i+1]-a
		var delta := p-a
		var length := ab.length_squared()
		var projection := ab.dot(delta)/length
		var radial2 := delta.length_squared()-projection*projection*length
		if radial2>radius*radius: continue
		var offset := sqrt(maxf(0.0,(radius*radius-radial2)/length))
		if projection-offset>1.0 or i+projection+offset<maxf(i,lo*STEPS): continue
		return maxf(lo,(i+maxf(0.0,projection-offset))/STEPS)*span
	return INF
