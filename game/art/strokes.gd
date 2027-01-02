extends MultiMeshInstance3D
## One translucent batch for hard-edged traces, smoke, magnetic ribbons and
## flares. Lighting stays in Effects.glow. Local +X always runs tail to tip.
## Flat marks use a 2-triangle quad; only HELIX uses a subdivided ribbon mesh.
enum Mark { SPARK, VENT, FEATHER, LENS, SLIP, GLASS, HELIX, METEOR, WHORL, MOON, THREAD }
# Two overlapping 11-trace fans from all six mounts at peak firing rate.
const CAPACITY := 768
const HELIX_CAPACITY := 256
var paper := ShaderMaterial.new()
var helix_node: MultiMeshInstance3D
var helix_batch := MultiMesh.new()
var count := 0
var flat_count := 0
var helix_count := 0
var overflow := 0
var peak := 0
var face := Basis.IDENTITY

func _ready() -> void:
	paper.shader = preload("strokes.gdshader")
	paper.render_priority = -12
	var flat_quad := QuadMesh.new()
	flat_quad.material = paper
	var bank := MultiMesh.new()
	bank.transform_format = MultiMesh.TRANSFORM_3D
	bank.use_colors = true
	bank.use_custom_data = true
	bank.mesh = flat_quad
	bank.instance_count = CAPACITY
	bank.custom_aabb = AABB(Vector3(-55,-4,-44),Vector3(110,26,88))
	multimesh = bank
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var strip := QuadMesh.new()
	strip.subdivide_width = 35
	strip.material = paper
	helix_batch.transform_format = MultiMesh.TRANSFORM_3D
	helix_batch.use_colors = true
	helix_batch.use_custom_data = true
	helix_batch.mesh = strip
	helix_batch.instance_count = HELIX_CAPACITY
	helix_batch.custom_aabb = AABB(Vector3(-55,-4,-44),Vector3(110,26,88))
	helix_node = MultiMeshInstance3D.new()
	helix_node.multimesh = helix_batch
	helix_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(helix_node)
	clear()

func clear() -> void:
	count = 0
	flat_count = 0
	helix_count = 0
	peak = 0
	overflow = 0
	multimesh.visible_instance_count = 0
	helix_batch.visible_instance_count = 0

func begin(camera: Basis, hero: Vector3) -> void:
	count = 0
	flat_count = 0
	helix_count = 0
	face = camera
	paper.set_shader_parameter(&"hero",hero+Vector3.UP*0.9)

func end() -> void:
	peak = maxi(count,peak)
	multimesh.visible_instance_count = flat_count
	helix_batch.visible_instance_count = helix_count

func stamp(mark: Mark, center: Vector3, plane: Basis, length: float, width: float, tint: Color,
		gain: float, phase := 0.0, bend := 0.0, part := 0.0) -> void:
	if gain<0.015 or length<0.004 or width<0.003: return
	if count>=CAPACITY:
		overflow += 1
		return
	var frame := plane.scaled_local(Vector3(length,width,width))
	var xf := Transform3D(frame,center)
	var col := Color(tint,clampf(gain,0,1))
	var custom := Color(float(mark),phase,bend,part)
	if mark == Mark.HELIX and helix_count < HELIX_CAPACITY:
		helix_batch.set_instance_transform(helix_count,xf)
		helix_batch.set_instance_color(helix_count,col)
		helix_batch.set_instance_custom_data(helix_count,custom)
		helix_count += 1
	else:
		multimesh.set_instance_transform(flat_count,xf)
		multimesh.set_instance_color(flat_count,col)
		multimesh.set_instance_custom_data(flat_count,custom)
		flat_count += 1
	count += 1

func stroke(mark: Mark, start: Vector3, tip: Vector3, width: float, tint: Color, gain: float,
		phase := 0.0, bend := 0.0, part := 0.0) -> void:
	var x := tip-start
	var length := x.length()
	if length<0.008: return
	x /= length
	var y := face.z.cross(x)
	if y.length_squared()<=0.0001: y = face.y.slide(x)
	y = y.normalized()
	stamp(mark,start.lerp(tip,0.5),Basis(x,y,x.cross(y)),length,width,tint,gain,phase,bend,part)

func lens(at: Vector3, dir: Vector3, radius: float, tint: Color, gain: float, phase: float, heft: float) -> void:
	# Preserve a small visible rim when the lens would be edge-on.
	var z := dir
	var dot := z.dot(face.z)
	if absf(dot)<0.293:
		z = (z+face.z*((-0.293 if dot<0 else 0.293)-dot)).normalized()
	var x := z.cross(face.y)
	if x.length_squared()<0.0001: x = z.cross(face.x)
	x = x.normalized()
	stamp(Mark.LENS,at,Basis(x,z.cross(x),z),radius*2.3,radius*2.3,tint,gain,phase,heft)
