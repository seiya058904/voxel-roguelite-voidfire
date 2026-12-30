extends RefCounted
## A local parts tray. Repeated beveled solids share vertices and each articulated
## group submits at most three MultiMeshes. Transforms and pigments stay per part.
const K := preload("../kit.gd")
const TOP := Vector3(-PI/2,0,0)
const SIDE := Vector3(0,PI/2,0)
const NO_SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
enum Shape { BRICK, DRUM, GEM }
static var meshes: Array[Mesh] = []
static var ceramic: ShaderMaterial
var poses: Array = [[],[],[]]
var colors: Array = [[],[],[]]
var finishes: Array = [[],[],[]]

static func _prime() -> void:
	if ceramic:
		return
	var block := K.new()
	block.block(Vector3.ZERO,Vector3.ONE,Color.WHITE,0.058,Vector3.ZERO,0.026)
	var drum := K.new()
	drum.wheel(Vector3.ZERO,0.5,1,Color.WHITE,Vector3.ZERO,12)
	var gem := K.new()
	gem.profile(Vector3.ZERO,PackedVector2Array([Vector2(-0.46,-0.29),Vector2(-0.35,-0.5),
			Vector2(0.28,-0.5),Vector2(0.5,-0.25),Vector2(0.5,0.25),Vector2(0.16,0.5),
			Vector2(-0.31,0.5),Vector2(-0.49,0.32)]),1.0,Color.WHITE,Vector3.ZERO,0.089)
	for k in [block,drum,gem]:
		k.surface.index()
		meshes.append(k.surface.commit())
	ceramic = ShaderMaterial.new()
	ceramic.shader = preload("lacquer.gdshader")

func solid(kind: int,at: Vector3,size: Vector3,color: Color,frame: Basis,heat: float,metal: float) -> void:
	poses[kind].append(Transform3D(frame*Basis.from_scale(size),at))
	colors[kind].append(color)
	finishes[kind].append(Color(heat,metal,0,1))

func box(at: Vector3,size: Vector3,color: Color,angles := Vector3.ZERO,heat := 0.0,metal := 0.08) -> void:
	solid(Shape.BRICK,at,size,color,Basis.from_euler(angles),heat,metal)

func drum(at: Vector3,radius: float,depth: float,color: Color,angles := Vector3.ZERO,heat := 0.0,metal := 0.28) -> void:
	solid(Shape.DRUM,at,Vector3(2*radius,2*radius,depth),color,Basis.from_euler(angles),heat,metal)

func gem(at: Vector3,size: Vector3,color: Color,angles := Vector3.ZERO,heat := 0.0) -> void:
	solid(Shape.GEM,at,size,color,Basis.from_euler(angles),heat,0.17)

func bar(a: Vector3,b: Vector3,width: float,height: float,color: Color,heat := 0.0,metal := 0.25) -> void:
	var aim := b-a
	if aim.length_squared()<0.00001:
		return
	var up := Vector3.FORWARD if absf(aim.normalized().y)>0.99 else Vector3.UP
	solid(Shape.BRICK,(a+b)*0.5,Vector3(width,height,aim.length()+0.012),color,
			Basis.looking_at(aim,up),heat,metal)

func pipe(a: Vector3,b: Vector3,width: float,color: Color,heat := 0.0) -> void:
	var aim := b-a
	if aim.length_squared()<0.00001:
		return
	var up := Vector3.FORWARD if absf(aim.normalized().y)>0.99 else Vector3.UP
	solid(Shape.DRUM,(a+b)*0.5,Vector3(width,width,aim.length()+0.018),color,
			Basis.looking_at(aim,up),heat,0.48)

# Ring normals along local +Z by default; 'pose' can place a ring in any plane.
func ring(at: Vector3,radius: float,depth: float,thick: float,color: Color,segments := 24,
		pose := Basis.IDENTITY,heat := 0.0,start := 0.0,end := TAU) -> void:
	var arc := (end-start)/segments
	var w := (radius+thick*0.5)*2.0*tan(arc*0.5)
	for i in segments:
		var rot := pose*Basis(Vector3.BACK,start+arc*(i+0.5))
		solid(Shape.BRICK,at+rot.y*radius,Vector3(w,thick,depth),color,rot,heat,0.48)

func spawn(owner: Node3D,label: String,at := Vector3.ZERO,shade := true,layer := 1) -> Node3D:
	_prime()
	var node := K.pivot(owner,label,at)
	for kind in poses.size():
		var count: int = poses[kind].size()
		if count==0:
			continue
		var group := MultiMesh.new()
		group.transform_format = MultiMesh.TRANSFORM_3D
		group.use_colors = true
		group.use_custom_data = true
		group.mesh = meshes[kind]
		group.instance_count = count
		for i in count:
			group.set_instance_transform(i,poses[kind][i])
			group.set_instance_color(i,colors[kind][i])
			group.set_instance_custom_data(i,finishes[kind][i])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = group
		inst.material_override = ceramic
		inst.layers = layer
		if not shade:
			inst.cast_shadow = NO_SHADOW
		node.add_child(inst)
	return node
