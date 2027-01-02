extends MultiMeshInstance3D
## Six short-lived reflections, one submission. Only the near edge of the
## projected socket lights up. No link is drawn across hostile fire.
const Build := preload("res://battle/build.gd")
var paint := ShaderMaterial.new()
var count := 0

func build(extents: Vector2) -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE*1.86
	quad.material = paint
	paint.shader = preload("inductor.gdshader")
	paint.render_priority = -21
	paint.set_shader_parameter(&"bounds",extents)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = quad
	batch.instance_count = Build.CAPACITY
	batch.custom_aabb = AABB(Vector3(-extents.x-2,-0.12,-extents.y-2),Vector3(extents.x*2+4,0.4,extents.y*2+4))
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clear()

func clear() -> void:
	count = 0
	multimesh.visible_instance_count = 0

func pulse(gun: Node3D, g: Build.Mount) -> void:
	if count >= multimesh.instance_count: return
	var motor = gun.carrier
	var power: float = clampf(0.624*motor.brace,0,1)
	var age: float = minf(1.0,motor.age/minf(0.292,motor.loadout.w))
	if age>=1.0 and power<0.12: return
	var origin := gun.position
	origin.y = 0.065
	var forward := gun.basis.z.normalized()
	var yaw := atan2(forward.x,forward.z)
	var pose := Transform3D(Basis(Vector3.UP,yaw),origin)
	var tint: Color = Build.TONES[g.kind]
	multimesh.set_instance_transform(count,pose)
	multimesh.set_instance_color(count,tint)
	multimesh.set_instance_custom_data(count,Color(age,power,g.rank*0.5,motor.strength))
	count += 1

func submit() -> void:
	multimesh.visible_instance_count = count
	count = 0
