extends MultiMeshInstance3D
## Highlights are instanced once per event. The shader ages them on the same
## clock as the shells. A pause or a freeze-frame holds both exactly in place.
const COUNT := 48
const FLOOR := Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
var pigment := ShaderMaterial.new()
var cursor := 0
var elapsed := 0.0
var until := 0.0
var last_glint := -1.0
var next_flare := 0.0
var eye := Basis.IDENTITY

func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pigment.shader = preload("afterglow.gdshader")
	pigment.render_priority = -14
	var sheet := QuadMesh.new()
	sheet.material = pigment
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.use_colors = true
	multimesh.mesh = sheet
	multimesh.instance_count = COUNT
	multimesh.custom_aabb = AABB(Vector3(-52,-2,-42),Vector3(104,18,84))
	clear()

func clear() -> void:
	multimesh.visible_instance_count = 0
	cursor = 0
	elapsed = 0.0
	until = 0.0
	last_glint = -1.0
	next_flare = 0.0
	visible = false

func advance(dt: float, player: Vector3) -> void:
	elapsed += dt
	if not visible:
		return
	if elapsed>=until:
		visible = false
		return
	pigment.set_shader_parameter(&"time",elapsed)
	pigment.set_shader_parameter(&"hero",player+Vector3.UP*0.94)

func _ink(at: Vector3, basis_local: Basis, width: float, duration: float, shape: int, tint: Color) -> void:
	var i := cursor%COUNT
	multimesh.set_instance_transform(i,Transform3D(basis_local.scaled_local(Vector3(width,width,1)),at))
	multimesh.set_instance_color(i,tint)
	multimesh.set_instance_custom_data(i,Color(elapsed,1.0/duration,shape,i*1.783))
	cursor += 1
	if cursor<=COUNT:
		multimesh.visible_instance_count = cursor
	visible = true
	until = maxf(until,elapsed+duration)

func strike(at: Vector3, direction: Vector3, damage: float) -> void:
	var axis := Vector2(direction.dot(eye.x),direction.dot(eye.y))
	var turn := axis.angle() if axis.length_squared()>0.01 else cursor*0.77
	var orient := eye*Basis(Vector3.BACK,turn)
	_ink(at+eye.z*0.34,orient,2.13+smoothstep(6,48,damage)*1.67,0.215,0,Color(1.0,0.34,0.023,0.88))
	if elapsed-last_glint>0.10:
		last_glint = elapsed
		_ink(Vector3(at.x,0.026,at.z),FLOOR,3.49,0.32,1,Color(1.0,0.32,0.024,0.46))

func rupture(at: Vector3, radius: float, elite: bool, solar: bool) -> void:
	if not elite and elapsed<next_flare:
		return
	next_flare = elapsed+0.052
	var width := 29.0 if solar else (16.0 if elite else radius*2.49)
	_ink(Vector3(at.x,0.027,at.z),FLOOR,width,1.12 if solar else (0.63 if elite else 0.43),
		2 if elite else 1,Color(1.0,0.46,0.038,0.93 if elite else 0.62))
	if elite:
		_ink(at+eye.z*0.24,eye,13.5 if solar else 8.5,0.48,3,Color(1.0,0.51,0.064,0.99))
