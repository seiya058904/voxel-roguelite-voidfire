extends Node3D
## A single instance carries a full moving crown. UV.x is the shell,
## UV.y is the petal index. The critical seal uses its own smaller mesh.
const Kit := preload("kit.gd")
enum Form { FLUE, LOTUS, SQUIB, CLUSTER, MINE, PYRE }
var crowns := MultiMesh.new()
var seals := MultiMesh.new()
var chips := MultiMesh.new()
var pigment := ShaderMaterial.new()
var count := 0
var cracks := 0
var impacts := 0

func setup(capacity: int) -> void:
	pigment.shader = preload("combustion.gdshader")
	# Ground afterglow and strokes remain visible through the smoke.
	pigment.render_priority = -13
	_setup(crowns,_crown(),capacity)
	_setup(seals,_seal(),capacity)
	_setup(chips,_splinters(),capacity)

func _setup(bank: MultiMesh, mesh: Mesh, capacity: int) -> void:
	var node := MultiMeshInstance3D.new()
	bank.transform_format = MultiMesh.TRANSFORM_3D
	bank.use_custom_data = true
	bank.use_colors = bank==chips
	bank.mesh = mesh
	bank.instance_count = capacity
	bank.visible_instance_count = 0
	bank.custom_aabb = AABB(Vector3(-53,-6,-43),Vector3(106,25,86))
	node.multimesh = bank
	node.material_override = pigment
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func clear() -> void:
	count = 0
	cracks = 0
	impacts = 0
	end()

func begin(hero: Vector3) -> void:
	count = 0
	cracks = 0
	impacts = 0
	pigment.set_shader_parameter(&"hero",hero+Vector3.UP*0.89)

func end() -> void:
	crowns.visible_instance_count = count
	seals.visible_instance_count = cracks
	chips.visible_instance_count = impacts

func crown(at: Vector3, face: Basis, size: float, phase: float, form: int, echo: bool) -> void:
	if count >= crowns.instance_count: return
	var frame := Transform3D(face.scaled_local(Vector3.ONE*size),at)
	var spin := sin(at.x*61.42+at.z*14.72)
	crowns.set_instance_transform(count,frame)
	crowns.set_instance_custom_data(count,Color(phase,form,spin,float(echo)))
	count += 1

func crack(at: Vector3, plane: Basis, size: float, phase: float) -> void:
	if cracks >= seals.instance_count: return
	seals.set_instance_transform(cracks,Transform3D(plane.scaled_local(Vector3.ONE*size),at))
	seals.set_instance_custom_data(cracks,Color(phase,6,0,0))
	cracks += 1

func splinters(at: Vector3, plane: Basis, size: float, phase: float, family: int, tint: Color) -> void:
	if impacts >= chips.instance_count: return
	# One pulse submits one eight-chip cluster, including on critical hits.
	chips.set_instance_transform(impacts,Transform3D(plane.scaled_local(Vector3.ONE*size),at))
	chips.set_instance_custom_data(impacts,Color(phase,7,family,0))
	chips.set_instance_color(impacts,tint)
	impacts += 1

static func _splinters() -> ArrayMesh:
	# Eight folded slivers. The wider four bounce back along the firing axis.
	# Local +X runs along each sliver, then the shader rotates the whole fold.
	var body := Kit.new()
	var rim := [Vector3(-0.49,0,0),Vector3(-0.15,-0.14,0),Vector3(0.59,0,0),Vector3(-0.15,0.14,0)]
	var fold := Vector3(-0.139,0,0.105)
	body.surface.set_color(Color.WHITE)
	for i in 8:
		var angle: float = [-0.92,-0.34,0.19,0.69,1.32,2.36,3.48,4.61][i]
		body.surface.set_uv(Vector2(1.0 if i<4 else 0.0,i))
		body.surface.set_uv2(Vector2(-cos(angle),sin(angle)))
		for j in 4:
			body._tri(fold,rim[j],rim[(j+1)%4])
	body.surface.index()
	return body.surface.commit()

static func _crown() -> ArrayMesh:
	# Rounded, irregular eight-sided coals, from the outermost to the
	# innermost layer. Each coal has real thickness and rolls in 3D.
	var body := Kit.new()
	for layer in 4:
		var n := 8 if layer!=3 else 5
		for i in n:
			body.surface.set_uv(Vector2(layer,i))
			var a := TAU*i/n + 0.3927*(layer%2)
			body.surface.set_uv2(Vector2(cos(a),sin(a)))
			var b := 0.074*sin(i*6.9+layer*1.5)
			var contour := PackedVector2Array([Vector2(-0.45,-0.86),Vector2(0.6,-0.76),
				Vector2(0.95,-0.39),Vector2(0.93,0.32),Vector2(0.55,0.87+b),Vector2(-0.32,0.99),
				Vector2(-0.93,0.56),Vector2(-1.0,-0.3+b)])
			body.profile(Vector3.ZERO,contour,1.63,Color.WHITE,Vector3.ZERO,0.475)
	body.surface.index()
	return body.surface.commit()

static func _seal() -> ArrayMesh:
	var stone := Kit.new()
	var bezel := Color(0.98,0.42,0.044)
	var teal := Color(0.007,0.37,0.309)
	var ring := PackedVector2Array([Vector2(0.31,-0.209),Vector2(0.53,-0.441),Vector2(0.699,-0.293),
		Vector2(0.777,0.13),Vector2(0.685,0.293),Vector2(0.516,0.446),Vector2(0.288,0.207)])
	for i in 4:
		stone.surface.set_uv(Vector2(4,i))
		var a := 0.77+TAU*i/4.0
		stone.surface.set_uv2(Vector2(cos(a),sin(a)))
		stone.profile(Vector3.ZERO,ring,0.118,bezel,Vector3.ZERO,0.026)
		var inner := PackedVector2Array()
		for p in ring: inner.append(p.lerp(Vector2(0.56,0),0.166))
		stone.profile(Vector3(0,0,0.068),inner,0.039,teal)
		stone.block(Vector3(0.51,0,0.09),Vector3(0.107,0.107,0.028),bezel,0.012,Vector3(0,0,PI*0.25))
		for s in [-1,1]:
			stone.block(Vector3(0.55,0.147*s,0.091),Vector3(0.043,0.127,0.029),bezel,0.009,Vector3(0,0,-0.286*s))
	stone.surface.index()
	return stone.surface.commit()
