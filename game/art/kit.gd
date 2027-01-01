extends RefCounted
## Build a single, flat-shaded mesh per articulated part. Coordinates are local
## to its pivot. Profiles run counterclockwise in XY and extrude along Z.

const WHITE := Color("fff9ee")
const PEARL := Color("c0cbe3")
const BLUE := Color("0047e5")
const INK := Color("191e35")
const IRON := Color("323752")
const STEEL := Color("6c7993")
const ORANGE := Color("ff5b00")
const RED := Color("da2104")
const GOLD := Color("ff9e06")
const CYAN := Color("32ecff")
const QUARTER := PI / 2.0

static var enamel: StandardMaterial3D
var surface := SurfaceTool.new()


func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not enamel:
		enamel = StandardMaterial3D.new()
		enamel.vertex_color_use_as_albedo = true
		enamel.vertex_color_is_srgb = true
		enamel.roughness = 0.37
		enamel.metallic = 0.06


static func pivot(parent: Node3D, label: String, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = at
	parent.add_child(node)
	return node


static func led(color: Color, power: float) -> StandardMaterial3D:
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = color
	lamp.emission_enabled = true
	lamp.emission = color
	lamp.emission_energy_multiplier = power
	return lamp


func finish(parent: Node3D, label: String, at := Vector3.ZERO, material: Material = null) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.position = at
	surface.index()
	piece.mesh = surface.commit()
	piece.material_override = enamel if material == null else material
	parent.add_child(piece)
	return piece


func block(at: Vector3, size: Vector3, paint: Color, cut := 0.035,
		rotation := Vector3.ZERO, bevel := 0.014) -> void:
	assert(size.x>0.0 and size.y>0.0 and size.z>0.0,"Block has empty or inverted faces at %s"%at)
	var x := size.x * 0.5
	var y := size.y * 0.5
	var c := minf(cut, minf(x, y) * 0.9)
	var points := PackedVector2Array([
		Vector2(-x + c, -y), Vector2(x - c, -y), Vector2(x, -y + c), Vector2(x, y - c),
		Vector2(x - c, y), Vector2(-x + c, y), Vector2(-x, y - c), Vector2(-x, -y + c),
	])
	profile(at, points, size.z, paint, rotation, minf(bevel, minf(x, y) * 0.6))


func wheel(at: Vector3, radius: float, depth: float, paint: Color,
		rotation := Vector3.ZERO, sides := 8) -> void:
	var points := PackedVector2Array()
	for i in sides:
		var a := TAU * (i + 0.5) / sides
		points.append(Vector2(cos(a), sin(a)) * radius)
	profile(at, points, depth, paint, rotation, minf(0.012, radius * 0.1))


func profile(at: Vector3, points: PackedVector2Array, depth: float, paint: Color,
		rotation := Vector3.ZERO, bevel := 0.012) -> void:
	var half := depth * 0.5
	var lip := minf(half * 0.65, bevel)
	var pose := Transform3D(Basis.from_euler(rotation), at)
	# An equal perpendicular inset keeps the sides of every bevel planar.
	# Limit it at the shortest edge before two mitres can meet or invert.
	var corners := PackedVector2Array()
	var width := lip * 2.41421356 # Original chamfer on a regular octagon.
	for i in points.size():
		var prev := (points[i-1]-points[i]).normalized()
		var next := (points[(i+1)%points.size()]-points[i]).normalized()
		corners.append((prev+next)/maxf(absf(prev.cross(next)),0.00001))
	for i in points.size():
		var edge := points[i]-points[i-1]
		var retreat := (corners[i-1]-corners[i]).dot(edge)
		if retreat>0.0:
			width = minf(width,0.78*edge.length_squared()/retreat)
	var rings: Array[PackedVector3Array] = []
	for i in 4:
		rings.append(PackedVector3Array())
	for i in points.size():
		var p := points[i]
		var inner := p + corners[i]*width
		rings[0].append(pose * Vector3(inner.x, inner.y, -half))
		rings[1].append(pose * Vector3(p.x, p.y, -half + lip))
		rings[2].append(pose * Vector3(p.x, p.y, half - lip))
		rings[3].append(pose * Vector3(inner.x, inner.y, half))
	surface.set_color(paint)
	# Share exactly one normal per face. Recomputing it per triangle
	# introduces round-off differences which defeat SurfaceTool.index().
	for face in [0,3]:
		surface.set_normal(-pose.basis.z if face==0 else pose.basis.z)
		var cap := rings[face]
		for i in range(1,points.size()-1):
			surface.add_vertex(cap[0])
			surface.add_vertex(cap[i] if face==0 else cap[i+1])
			surface.add_vertex(cap[i+1] if face==0 else cap[i])
	for level in 3:
		var a := rings[level]
		var b := rings[level + 1]
		for i in points.size():
			var j := (i + 1) % points.size()
			_wall(a[i],a[j],b[j],b[i])


func _wall(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	surface.set_normal((b-a).cross(d-a).normalized())
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(b)
	surface.add_vertex(a)
	surface.add_vertex(d)
	surface.add_vertex(c)


# Recessed bores need real inner faces. Sweep one chamfered cross-section
# around the axis without emitting hidden end caps between segments.
func collar(at: Vector3, outer: float, inner: float, depth: float, paint: Color,
		rotation := Vector3.ZERO, sides := 8, lining := Color.TRANSPARENT) -> void:
	var frame := Basis.from_euler(rotation)
	var h := depth*0.5
	var b := minf((outer-inner)*0.22,h*0.34)
	var section := PackedVector2Array([Vector2(inner+b,-h),Vector2(outer-b,-h),
		Vector2(outer,-h+b),Vector2(outer,h-b),Vector2(outer-b,h),Vector2(inner+b,h),
		Vector2(inner,h-b),Vector2(inner,-h+b)])
	surface.set_color(paint)
	var previous := PackedVector3Array()
	for i in sides+1:
		var angle := TAU*((i%sides)+0.5)/sides
		var spoke := frame.x*cos(angle)+frame.y*sin(angle)
		var ring := PackedVector3Array()
		for v in section:
			ring.append(at+spoke*v.x+frame.z*v.y)
		if i>0:
			for j in ring.size():
				if lining.a>0.0:
					surface.set_color(lining if j==7 else paint)
				_wall(previous[j-1],ring[j-1],ring[j],previous[j])
		previous = ring


# Stamp thin inlays with a raised front and four sloping side faces.
func tile(at: Vector3, size: Vector3, paint: Color, rotation := Vector3.ZERO) -> void:
	var frame := Basis.from_euler(rotation)
	var w := frame.x*size.x*0.5
	var h := frame.y*size.y*0.5
	var z := frame.z*size.z*0.5
	var edge := PackedVector3Array([-w-h,w-h,w+h,-w+h])
	surface.set_color(paint)
	_wall(at-z+edge[3],at-z+edge[2],at-z+edge[1],at-z+edge[0])
	for i in 4:
		_wall(at-z+edge[i-1],at-z+edge[i],at+z+edge[i]*0.81,at+z+edge[i-1]*0.81)
	_wall(at+z+edge[0]*0.81,at+z+edge[1]*0.81,at+z+edge[2]*0.81,at+z+edge[3]*0.81)


func _tri(a: Vector3, b: Vector3, c: Vector3) -> void:
	surface.set_normal((b - a).cross(c - a).normalized())
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(b)
