extends RefCounted
## A stepped basalt shelf. Emit the exposed faces only, with a darker
## independent side palette and a ring of uplift around each impact.

const CELL := 0.285
const EMPTY := -4.5
const CRATERS := [
	Vector3(-25.06, -12.81, 1.72), Vector3(-23.78, -9.472, 0.531),
	Vector3(-24.16, 1.13, 0.914), Vector3(-23.35, 15.90, 1.38),
	Vector3(24.93, -4.12, 0.82), Vector3(24.841, 9.79, 1.64),
	Vector3(24.81, 12.201, 0.515), Vector3(22.28, 15.849, 0.72),
	Vector3(14.36, -16.23, 0.914), Vector3(-18.93, -15.973, 0.658),
	Vector3(21.62, -17.57, 1.62), Vector3(24.35, 1.74, 1.27),
]

var terrain := SurfaceTool.new()
var elevations := {}
var rand := RandomNumberGenerator.new()


func build(parent: Node3D, extent: Vector2) -> void:
	rand.seed = 0x766f78
	terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spread := extent / Vector2(22, 14.5)
	var across_count := ceili(100 * spread.x)
	var deep_count := ceili(70 * spread.y)
	for x in range(-across_count, across_count):
		for z in range(-deep_count, deep_count):
			var p := (Vector2(x, z) + Vector2(0.5, 0.5)) * CELL
			var height := _ground(p / spread)
			if height > EMPTY:
				elevations[Vector2i(x, z)] = height
	for index: Vector2i in elevations:
		var y: float = elevations[index]
		var origin := Vector3(index.x * CELL, y, index.y * CELL)
		var across := Vector3.RIGHT * CELL
		var back := Vector3.BACK * CELL
		var tone := rand.randf_range(0.78, 0.921) * clampf(1.0 + y * 0.14, 0.53, 1.0)
		var strata := 0.51 + sin(origin.x * 0.644 + origin.z * 0.686) * 0.405
		_face(origin, back, across, Color("393b5f").lerp(Color("4f5075"), strata) * tone)
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var lower: float = elevations.get(index + dir, EMPTY)
			if lower >= y:
				continue
			var descent := Vector3.DOWN * (y - lower)
			if dir == Vector2i.LEFT:
				_face(origin, descent, back, Color("36304b") * tone)
			elif dir == Vector2i.RIGHT:
				_face(origin + across, back, descent, Color("303051") * tone)
			else:
				_face(origin + back, descent, across, Color("262544") * tone)
	# Lunar ice deposits share the basalt mesh and its directional shadows.
	for site in [Vector2(-23.35, -2.32), Vector2(-24.06, 10.795),
			Vector2(23.41, -11.66), Vector2(-16.91, -15.83), Vector2(17.864, -16.28)]:
		_outcrop(site * spread)
	terrain.index()
	var island := MeshInstance3D.new()
	island.name = "Basalt"
	island.mesh = terrain.commit()
	var rock := StandardMaterial3D.new()
	rock.vertex_color_use_as_albedo = true
	rock.vertex_color_is_srgb = true
	rock.roughness = 0.948
	island.material_override = rock
	parent.add_child(island)


func _ground(p: Vector2) -> float:
	var x := absf(p.x)
	var z := p.y
	if x < 22.57 and z > -14.801 and (z < 15.35 or x < 18.1):
		return EMPTY
	if x < 14.5 and z < -14.8:
		return EMPTY
	if x >= 22.57 and x < 24.16 and absf(absf(z) - 6.0) < 1.94:
		return -0.584
	# Keep the signed X for the strata to give each spur its own silhouette.
	var ridge := sin(p.x * 1.36 + z * 0.763) + sin(z * 1.265 - p.x) * 0.52
	ridge += cos(z * 3.8 - p.x * 0.67) * 0.37
	var crest := sin(p.x * 0.726 + z * 0.465) + 0.6 * sin(z * 0.998 + p.x * 0.38)
	# A ragged saddle in the crater wall frames the planet to the north-west.
	if z < -14.65 and absf(p.x + 12.506) < 5.42 + ridge * 0.32 + (14.65 + z) * 0.145:
		return EMPTY
	if x > 25.96 + 0.70 * ridge + crest * 0.663 or z < -17.68 + crest * 0.97 or z > 17.44 + ridge * 0.53:
		return EMPTY
	var y := -0.53 + ridge * 0.241 + crest * 0.126 + rand.randf_range(-0.042, 0.042)
	if z < -14.68:
		y += (1.0 - smoothstep(-16.62, -14.75, z)) * (1.04 + 0.51 * ridge)
	if z > 15.15:
		y -= 0.716
	for crater in CRATERS:
		var radius: float = p.distance_to(Vector2(crater.x, crater.y)) / crater.z
		if radius < 1.35:
			var ring := 1.0 - smoothstep(0.09, 0.43, absf(radius - 0.98))
			var impact := (0.401 * ring - 0.314 * (1.0 - smoothstep(0.37, 0.72, radius)))
			y += impact * crater.z
	return snappedf(y, 0.186)


func _outcrop(site: Vector2) -> void:
	var count := rand.randi_range(3, 5)
	var height := rand.randf_range(0.71, 1.19)
	var angle := rand.randf_range(0.0, TAU)
	for i in count:
		angle += 2.16
		var dir := Vector2(cos(angle), sin(angle))
		var p := site + dir * (0.332 if i else 0.0)
		var base: float = elevations.get(Vector2i((p / CELL).floor()), EMPTY)
		if base == EMPTY:
			continue
		var up := Vector3(dir.x * 0.395, 1, dir.y * 0.395)
		var frame := Basis.looking_at(up, Vector3.UP)
		var size := height * (rand.randf_range(0.37, 0.63) if i else 1.0)
		var seat := Vector3(p.x, base, p.y) - up * 0.25
		var shaft := up * (0.25 + size * 0.74)
		var tip := seat + shaft + up * size * 0.29
		for side in 5:
			var a := TAU * side / 5
			var b := TAU * (side + 1) / 5
			var foot := seat + frame * Vector3(cos(a), sin(a), 0) * size * 0.226
			var edge := frame * Vector3(cos(b) - cos(a), sin(b) - sin(a), 0) * size * 0.226
			_face(foot, shaft, edge, Color("215476") if side % 2 else Color("316e8a"))
			var shoulder := foot + shaft
			terrain.set_color(Color("568fa8"))
			terrain.set_normal((tip - shoulder).cross(edge).normalized())
			terrain.add_vertex(shoulder)
			terrain.add_vertex(shoulder + edge)
			terrain.add_vertex(tip)


func _face(at: Vector3, a: Vector3, b: Vector3, color: Color) -> void:
	color.a = 1.0
	terrain.set_color(color)
	terrain.set_normal(a.cross(b).normalized())
	terrain.add_vertex(at)
	terrain.add_vertex(at + b)
	terrain.add_vertex(at + a)
	terrain.add_vertex(at + a)
	terrain.add_vertex(at + b)
	terrain.add_vertex(at + a + b)
