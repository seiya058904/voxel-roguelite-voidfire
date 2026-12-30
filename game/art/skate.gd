extends MeshInstance3D
## One persistent surface in stage coordinates. Each ribbon interpolates a
## short, fixed-rate history so its length does not depend on rendering FPS.
const Panda := preload("panda.gd")
const SAMPLES := 13
const RATE := 56.0
const STEP := 1.0/RATE
var paint := ShaderMaterial.new()
var knots := PackedVector4Array()
var strikes := PackedVector4Array()
var last := PackedVector4Array()
var weight := 0.0
var unspent := 0.0
var active := [false,false]
var mark := 0
var taps := 0
var release := 0.0
var lit := false

signal contact(side: int, slide: bool)

func build(dimensions: Vector2) -> void:
	var quads := SurfaceTool.new()
	var index := 4*SAMPLES
	quads.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		for k in SAMPLES:
			for s in 2:
				quads.set_uv(Vector2(k/float(SAMPLES-1),s))
				quads.add_vertex(Vector3(k,s,i))
			if k:
				var a := (i*SAMPLES+k-1)*2
				for n in [a,a+1,a+2,a+2,a+1,a+3]:
					quads.add_index(n)
	for id in 5:
		for v in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
			quads.set_uv(v)
			quads.add_vertex(Vector3(v.x,v.y,id+2))
			quads.add_index(index)
			index += 1
	mesh = quads.commit()
	material_override = paint
	paint.shader = preload("skate.gdshader")
	paint.render_priority = -18
	paint.set_shader_parameter(&"bounds",dimensions)
	custom_aabb = AABB(Vector3(-dimensions.x-2,-0.4,-dimensions.y-2),
		Vector3(dimensions.x*2+4,1,dimensions.y*2+4))
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	knots.resize(SAMPLES*2)
	strikes.resize(4)
	last.resize(2)
	clear()

func clear() -> void:
	visible = false
	mark = 0
	taps = 0
	active.fill(false)
	lit = false
	weight = 0.0
	unspent = 0.0
	release = 0.0
	strikes.fill(Vector4(0,0,1,0))

func _trace(index: int, at: Vector4, dt: float) -> void:
	var start := index*SAMPLES
	var before := last[index]
	var distance := Vector2(before.x-at.x,before.y-at.y).length_squared()
	if not lit or distance>6.25:
		for i in SAMPLES:
			knots[start+i] = at
	else:
		var time := STEP-unspent
		while time<=dt:
			for j in range(SAMPLES-1,1,-1):
				knots[start+j] = knots[start+j-1]
			knots[start+1] = before.lerp(at,clampf(time/maxf(dt,0.00001),0,1))
			time += STEP
		knots[start] = at
	last[index] = at

func advance(dt: float, body: Node3D, panda: Panda, run: float, hurt: float, end: bool, fx) -> void:
	if end:
		visible = false
		return
	if lit and dt<=0: return
	release -= dt
	visible = true
	var axis := body.basis.z.normalized()
	var right := body.basis.x.normalized()
	var braking := panda.skid
	var stress := minf(1.0,braking+0.97*absf(panda.lean))
	var skid := braking>0.458 and release<=0
	weight = lerpf(weight,run,1.0-exp(-dt*41.0))
	for i in 4: strikes[i].z = minf(1, strikes[i].z+dt*4.85)
	for i in 2:
		var foot := panda.boots[i]
		var side := i*2-1
		var rear := foot.to_global(Vector3(0,-0.113,-0.415))
		var at := body.to_global(Vector3(side*0.352,0,-0.376))
		# Keep the nozzle attached at the tip. Damp the free leg's forward
		# swing to avoid a loop in the footprint when it overtakes the body.
		var trail := at.lerp(rear,0.46+0.25*stress)
		_trace(i,Vector4(trail.x,trail.z,weight,stress),dt)
		var touch: bool = panda.grounded[i] and not active[i] and run>0.63
		active[i] = panda.grounded[i]
		if hurt>0.17 or not (touch or skid): continue
		var point := foot.to_global(Vector3(0.074*side,-0.207,-0.149))
		point.y = 0.068
		var push := right*side
		strikes[mark%4] = Vector4(point.x,point.z,0.0,side*maxf(0.16,stress))
		mark += 1
		var strength := 0.937+stress*1.53
		for k in (5 if skid else 3):
			var drift := (push*(0.443+0.426*k)-axis*(1.428-0.236*k)+Vector3.UP*(0.611+0.218*k))*strength
			fx._debris(point,drift,0.044 if k%2 else 0.081,fx.HONEY if k%2 and stress>0.23 else fx.JADE,
				0.123+k*0.017,10.54,k%2==1)
		if not skid or i==0:
			contact.emit(i,skid)
			taps += 1
	if skid: release = 0.27
	lit = true
	unspent = fposmod(unspent+dt,STEP)
	paint.set_shader_parameter(&"knots",knots)
	paint.set_shader_parameter(&"strikes",strikes)
	paint.set_shader_parameter(&"heading",Vector4(body.position.x,body.position.z,axis.x,axis.z))
	paint.set_shader_parameter(&"mode",Vector4(weight,stress,smoothstep(0.0,0.49,hurt),0.0))
