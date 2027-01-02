extends Node3D
## A single marker per attack. Build its locked footprint only on windup,
## including each individual volley heading and the two rounded caps of a dash.
const World := preload("res://battle/world.gd")
const Encounter := preload("res://battle/encounter.gd")
static var course_strip: PlaneMesh
var parts: Array[MeshInstance3D] = []
var pieces: Array[MeshInstance3D] = []
var _last_charge := -1.0

# Keep inactive assemblies attached, with visibility disabled at the root.
# One ordinary marker and a volley share a single plane and shader.
class Bank:
	var idle: Array[Node3D] = []
	const LIMIT := 24

static func preheat(parent: Node3D,bank: Bank,plane: PlaneMesh) -> void:
	var node := new()
	node.visible = false
	parent.add_child(node)
	for i in 14:
		node._piece(plane)
	node.parts.clear()
	bank.idle.append(node)

static func retire(markers: Dictionary,e: World.Enemy,bank: Bank = null) -> void:
	if not markers.has(e):
		return
	var node: Node3D = markers[e]
	markers.erase(e)
	node.visible = false
	if bank and bank.idle.size()<Bank.LIMIT:
		bank.idle.append(node)
	else:
		node.queue_free()

static func sync(parent: Node3D,markers: Dictionary,e: World.Enemy,plane: PlaneMesh,bank: Bank = null) -> void:
	var moving := e.state == World.Act.DASH
	var delayed := e.state==World.Act.SEQUENCE
	if e.state!=World.Act.WIND and not moving and not delayed:
		retire(markers,e,bank)
		return
	var node = markers.get(e)
	if not node:
		node = bank.idle.pop_back() if bank and not bank.idle.is_empty() else new()
		if not node.get_parent():
			parent.add_child(node)
		node.parts.clear()
		node._last_charge = -1.0
		for z: Encounter.Zone in e.zones:
			node._add_zone(z,plane)
		for j in range(node.parts.size(),node.pieces.size()):
			node.pieces[j].visible = false
		node.visible = true
		markers[e] = node
	if moving:
		# The hot lion can release a volley from the landing point. Keep
		# those headings visible during travel and shorten only the dash.
		if e.attack==Encounter.Art.FREIGHT:
			var progress := Encounter.Wardens.progress(e,e.p)
			for i in e.zones.size():
				var route: Encounter.Zone = e.zones[i]
				_track(node.parts[i],route.a.lerp(route.b,progress),route.b)
		else:
			var path: Encounter.Zone = e.zones[e.segment]
			if e.segment>0: node.parts[e.segment-1].visible = false
			_track(node.parts[e.segment],e.p,path.b)
	if Encounter.Regents.delayed(e.kind):
		var time := e.delay+e.beat if delayed else e.delay*e.wind
		for i in e.zones.size():
			var z: Encounter.Zone = e.zones[i]
			var part: MeshInstance3D = node.parts[i]
			part.visible = not z.spent
			if z.spent: continue
			part.set_instance_shader_parameter(&"charge",minf(1.0,time/(e.delay+z.offset)))
			if z.form==Encounter.Form.TRACK:
				part.set_instance_shader_parameter(&"passed",z.remaining_rail())
			elif z.form==Encounter.Form.COURSE:
				part.set_instance_shader_parameter(&"passed",clampf(z.cursor-z.orbit.pad,0.0,1.0))
		return
	var ch := 1.0 if moving else e.wind
	if ch != node._last_charge:
		node._last_charge = ch
		for part: MeshInstance3D in node.parts:
			part.set_instance_shader_parameter(&"charge",ch)


static func _track(lane: MeshInstance3D,from: Vector3,to: Vector3) -> void:
	var length := from.distance_to(to)
	lane.position = from.lerp(to,0.5)+Vector3.UP*0.045
	lane.scale.z = length+lane.scale.x
	lane.set_instance_shader_parameter(&"extent",length/lane.scale.x)
	lane.set_instance_shader_parameter(&"repeats",maxf(2.0,length*0.76))

func _piece(plane: PlaneMesh) -> MeshInstance3D:
	if parts.size()>=pieces.size():
		var shape := MeshInstance3D.new()
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shape)
		pieces.append(shape)
	var part := pieces[parts.size()]
	if part.mesh!=plane: part.mesh = plane
	part.visible = true
	parts.append(part)
	return part

func _add_zone(z: Encounter.Zone,plane: PlaneMesh) -> void:
	var vector := z.b-z.a
	var length := vector.length()
	if z.form == Encounter.Form.SHOT and length < 0.06:
		return
	if z.form==Encounter.Form.COURSE:
		# Two extra rows form the round caps. Each strip costs one instance,
		# regardless of the number of steps in the locked collision path.
		if not course_strip or course_strip.material!=plane.material:
			course_strip = PlaneMesh.new()
			course_strip.size = Vector2.ONE
			course_strip.subdivide_depth = Encounter.Arc.STEPS+1
			course_strip.material = plane.material
		plane = course_strip
	var m := _piece(plane)
	m.position = z.a.lerp(z.b,0.5) + Vector3.UP*0.045
	m.rotation.y = atan2(vector.x,vector.z) if length > 0.0001 else 0.0
	var width := 2.0*z.radius
	var along := length+width
	var extent := length/width
	var aperture := z.inner/z.radius
	if z.form==Encounter.Form.GONG:
		m.rotation.y = atan2(z.axis.x,z.axis.z)
		extent = z.gong_opening()/z.radius
	elif z.form==Encounter.Form.COURSE:
		var path := z.orbit
		width = 2.0*(maxf(path.start,path.finish)+1.54*path.width)
		along = width
		length = absf(path.sweep)*(path.start+path.finish)*0.5
		m.rotation.y = atan2(z.axis.x,z.axis.z)
		m.set_instance_shader_parameter(&"orbit",Vector4(path.start/width,path.finish/width,path.sweep,path.width/width))
		m.set_instance_shader_parameter(&"passed",0.0)
	elif z.form==Encounter.Form.TRACK:
		width = 2.0*(absf(z.inner)+z.radius)
		extent = signf(z.inner)*length/width
		aperture = 2.0*z.radius/width
		m.set_instance_shader_parameter(&"passed",0.0)
	elif z.form==Encounter.Form.PETAL:
		width = 2.0*(z.inner+z.radius)
		extent = length/width
		aperture = 2.0*z.radius/width
	m.scale = Vector3(width,1.0,along)
	m.set_instance_shader_parameter(&"form",z.form)
	m.set_instance_shader_parameter(&"delay_beat",z.offset)
	m.set_instance_shader_parameter(&"aperture",aperture)
	m.set_instance_shader_parameter(&"extent",extent)
	m.set_instance_shader_parameter(&"repeats",maxf(2.0,length*0.76))
