extends "region.gd"
## The wetland lives on two levels. Petals hinge above tessellated leaves,
## tadpoles weave below a dense glass aqueduct.
const MOSS := Color("607838")
const MINT := Color("58efbd")
const JADE := Color("087970")
const OBSIDIAN := Color("163047")
const PINK := Color("ff6995")
const PLUM := Color("883776")
const PALE := Color("ffb6ae")
const GREEN := Color("237561")
@export var blooms: Array[Node3D] = []
var flower_prototype: Node3D
@export var mushrooms: Array[Node3D] = []
@export var drifters: Array[MultiMeshInstance3D] = []
@export var wheels: Array[Node3D] = []
@export_storage var fins: Array[Transform3D] = []
@export_storage var falls := ShaderMaterial.new()
@export_storage var caps := ShaderMaterial.new()

func _schedule() -> void:
	falls.shader = preload("falls.gdshader")
	caps.shader = preload("canopy.gdshader")
	assembly.append(_ridges)
	assembly.append(_stream)
	for s in [-1,1]:
		assembly.append(_terrace.bind(s))
		assembly.append(_grove.bind(s))
		assembly.append(_mill.bind(s))
	assembly.append(_fungus.bind(Vector3(0,0.23,-half.y-5.6),2.26))

func _grove(s: int) -> void:
	for i in 4:
		var at := Vector3((6.3+i*7.1)*s,0.52,-half.y-2.1-rng.randf_range(0,1.2))
		if i%2==0:
			_fungus(at,1.96 if i==0 else 1.49)
			_lotus(at+Vector3(s*2.64,-0.16,1.21),0.69)
		else:
			_lotus(at if i==1 else at+Vector3(1.53*s,0,0),1.36 if i==1 else 1.21)
			_fungus(at+Vector3(-s*3.11,-0.44,-0.52),0.69)
	for j in 4:
		var p := Vector3(s*(half.x+2.7),-0.53,-15.5+10.34*j)
		if j%2:
			_fungus(p,1.38)
		else:
			_lotus(p,1.33)

func _mill(s: int) -> void:
	# The wheel is carried by two bearings. The channel ends just outside the
	# scoop radius. Neither its shadow nor the falling water marks a hazard.
	var center := Vector3(17.28*s,1.81,-half.y-1.92)
	var oak := Color("66382e")
	var reed := Color("c99052")
	var frame := Parts.new()
	for side in [-1,1]:
		frame.bar(Vector3(side*1.24,-2.04,0.57),Vector3(0,0,0.57),0.17,0.21,oak)
		frame.bar(Vector3(side*1.24,-2.04,-0.57),Vector3(0,0,-0.57),0.17,0.21,oak)
		frame.box(Vector3(side*0.49,2.18,-0.82),Vector3(0.14,0.33,2.29),reed)
	frame.box(Vector3(0,2.07,-0.85),Vector3(0.97,0.131,2.18),oak)
	frame.box(Vector3(0,2.16,-0.87),Vector3(0.86,0.067,2.22),MINT,Vector3.ZERO,0.39)
	frame.drum(Vector3.ZERO,0.21,1.57,BRASS)
	frame.spawn(self,"BambooSluice",center)
	var rotor := Parts.new()
	for s_z in [-1,1]:
		rotor.ring(Vector3(0,0,s_z*0.362),1.47,0.137,0.162,reed,24)
		rotor.ring(Vector3(0,0,s_z*0.439),1.46,0.024,0.051,BRASS,24)
	rotor.drum(Vector3.ZERO,0.34,0.98,oak)
	rotor.drum(Vector3(0,0,0.53),0.29,0.14,BRASS)
	for i in 12:
		var a := i*TAU/12
		var axis := Vector3(-sin(a),cos(a),0)
		var rot := Vector3(0,0,a)
		rotor.box(axis*0.85,Vector3(0.123,1.37,0.27),reed,rot)
		rotor.box(axis*1.63,Vector3(0.32,0.33,0.82),oak,rot)
		rotor.box(axis*1.79,Vector3(0.347,0.046,0.83),JADE,rot)
		rotor.drum(axis*1.49+Vector3.BACK*0.468,0.064,0.073,BRASS)
	wheels.append(rotor.spawn(self,"Waterwheel",center,false))
	_cascade(center+Vector3(0.56*s,1.83,0.49),0.63)

func _ridges() -> void:
	var cliffs := Parts.new()
	var stems := Parts.new()
	for i in 3:
		for j in 24:
			var x := -54.0+4.76*j+2*i
			var h := rng.randf_range(0.86,5.27)+sin(x*0.397+i)*2.4-i*1.72
			var at := Vector3(x,h,-45.3+6.1*i)
			var rock := [Color("426a74"),Color("2e566b"),Color("19374f")][i] as Color
			for k in 8:
				var pos := at+Vector3(rng.randf_range(-1.76,1.76),rng.randf_range(-2,1.2),rng.randf_range(-2.03,2.03))
				var width := rng.randf_range(1.15,2.16)
				cliffs.gem(pos-Vector3.UP*6,Vector3(width,12.3,width),rock.lightened(rng.randf()*0.08))
				cliffs.gem(pos,Vector3(width*1.11,0.61,width*1.14),MOSS)
				if k%2==0:
					stems.box(pos+Vector3.UP*0.65,Vector3(0.18,1.49,0.18),OBSIDIAN)
					stems.gem(pos+Vector3.UP*1.44,Vector3(1.49,0.76,1.3),PINK if j%3==0 else GREEN)
			if i==2 and j%3==1:
				_cascade(at+Vector3(0,0.37,3.2),2.31)
	cliffs.spawn(self,"Karst",Vector3.ZERO,false)
	stems.spawn(self,"CloudForest",Vector3.ZERO,false)

func _cascade(at: Vector3,width: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(width,14)
	var water := MeshInstance3D.new()
	water.mesh = q
	water.position = at-Vector3.UP*7
	water.material_override = falls
	water.cast_shadow = Parts.NO_SHADOW
	add_child(water)

func _terrace(side: int) -> void:
	var bank := Parts.new()
	for i in 46:
		# A single wrap-around AABB forces both distant banks through every
		# camera and shadow cascade. Split at corners and along the banks.
		if i in [13,26,36]:
			bank.spawn(self,"HangingGarden")
			bank = Parts.new()
		var north := i<26
		var x: float = (i+0.5)*1.32 if north else half.x+2.56
		var z := -half.y-2.93 if north else -20.0+2.07*(i-26)
		var p := Vector3(x*side,-1.93,z)
		for j in 4:
			var spread := Vector3(0.0,0.0,-1.49) if north else Vector3(1.36*side,0,0)
			var h := rng.randf_range(0.41,1.32)+float(j*j)*rng.randf_range(0.18,0.52)-0.42
			var top := p+spread*(j-1)+Vector3.UP*(h+1.84)
			bank.gem(top-Vector3.UP*4.6,Vector3(2.0,9.12,2.13),GREEN.darkened(0.63) if i%2 else OBSIDIAN)
			bank.box(top,Vector3(2.11,0.26,2.24),MOSS if h>0 else GREEN)
			if j==3 and north and i%6==2:
				_cascade(top+Vector3(0,-0.05,1.14),1.95)
			if j>0 and rng.randf()>0.62:
				continue
			for k in 2:
				var root := top+Vector3((k-0.5)*0.65+rng.randf_range(-0.19,0.19),0.12,1.08)
				_vine(bank,root,rng.randi_range(3,14),i+j*5+k)
	bank.spawn(self,"HangingGarden")
	bank = Parts.new()
	for i in 14:
		var p := Vector3((0.1+i*2.41)*side,-0.34,half.y+1.22)
		var rock := Vector3(rng.randf_range(1.4,2.62),rng.randf_range(1.4,3.3),1.73)
		bank.gem(p-Vector3.UP*rock.y*0.52,rock,OBSIDIAN)
		bank.gem(p,Vector3(rock.x,0.32,rock.z),MOSS)
		for k in 4:
			_vine(bank,p+Vector3(0.49*k-0.73,0.11,0.72),rng.randi_range(4,16),i+k)
		if i%4==1:
			_lotus(p+Vector3(0,-1.4,2.48),0.78)
	for i in 5:
		var p := Vector3(side*(2.8+i*6.89),0,-half.y-0.55)
		bank.box(p,Vector3(0.77,1.97,0.81),OBSIDIAN)
		bank.box(p+Vector3.UP*1.16,Vector3(0.62,0.85,0.59),HONEY,Vector3.ZERO,1.88)
		bank.box(p+Vector3.UP*1.66,Vector3(0.87,0.18,0.77),COPPER)
		bank.gem(p+Vector3.UP*1.79,Vector3(0.52,0.23,0.47),BRASS)
		lamp(p+Vector3(0,1.31,0.86),HONEY,1.18,3.3)
	bank.spawn(self,"HangingGarden")

func _vine(bank: Parts,root: Vector3,count: int,seed_id: int) -> void:
	var tail := root
	for j in count:
		var d := -1.0 if j%2 else 1.0
		var a := seed_id+0.685*j
		var tip := root+Vector3(0.112*sin(a),-0.203*(j+1),0.084*cos(a)+0.161)
		bank.bar(tail,tip,0.103,0.125,GREEN)
		var width := 0.315-0.138*float(j)/count
		if j%3 or j==0:
			var col := [Color("519f57"),Color("89af45"),Color("279b65")][(seed_id+j)%3] as Color
			var off := Vector3(0.106*d,-0.051,0.046)
			bank.gem(tip+off,Vector3(width,0.17,0.145),col,Vector3(0.35,-0.42*d,-0.511*d))
		tail = tip
	if seed_id%3==0:
		bank.gem(tail,Vector3(0.123,0.256,0.136),PINK if seed_id%2 else MINT,Vector3.ZERO,1.06)

func _fungus(at: Vector3,scale_factor: float) -> void:
	var root := Parts.new()
	var cap := Parts.new()
	root.drum(Vector3(0,1.1,0),0.236,2.83,PLUM,TOP,0.38)
	root.drum(Vector3(0,0.22,0),0.533,0.39,JADE,TOP)
	for j in 12:
		var a := TAU*j/12
		var dir := Vector3(sin(a),0,cos(a))
		root.bar(dir*0.137+Vector3.UP*1.19,dir*0.783+Vector3.UP*2.48,0.169,0.162,PINK,0.81)
		root.bar(dir*0.194+Vector3.UP*0.72,dir*0.673+Vector3.UP*0.064,0.221,0.219,PLUM)
		cap.bar(dir*0.129,dir*1.56+Vector3.UP*0.02,0.133,0.124,PALE,0.59)
	for j in 5:
		var r := 1.72-sqrt(float(j))*0.094-j*j*0.052
		cap.drum(Vector3.UP*(j*0.178+0.18),r,0.207,JADE.lightened(0.06*j),TOP,0.63)
		for k in 16:
			var a := k*TAU/16+j*0.3
			var pos := Vector3(sin(a)*(r-0.035),0.183*j+0.189,cos(a)*(r-0.035))
			cap.box(pos,Vector3(0.086,0.073,0.11),MINT,Vector3(0,a,0),1.72 if k%3 else 0.96)
	for j in 9:
		var a := TAU*j/9
		var pos := Vector3(sin(a)*1.43,-0.04,cos(a)*1.43)
		var h := 0.28+rng.randf()*0.51
		cap.pipe(pos,pos-Vector3.UP*h,0.031,JADE)
		cap.gem(pos-Vector3.UP*h,Vector3(0.106,0.24,0.106),MINT,Vector3.ZERO,1.27)
	var trunk := root.spawn(self,"Gills",at)
	trunk.scale = Vector3.ONE*scale_factor
	var crown := cap.spawn(trunk,"Mycelium",Vector3.UP*2.36)
	mushrooms.append(crown)
	var halo := MeshInstance3D.new()
	var veil := SphereMesh.new()
	veil.radius = 1.83
	veil.height = 1.132
	veil.radial_segments = 12
	veil.rings = 6
	veil.is_hemisphere = true
	halo.mesh = veil
	halo.material_override = caps
	halo.position.y = 0.051
	halo.cast_shadow = Parts.NO_SHADOW
	crown.add_child(halo)
	if scale_factor>1.46:
		lamp(at+Vector3.UP*(2.37*scale_factor),MINT,2.95,7.31)

func _lotus(at: Vector3,amount: float) -> void:
	# Copies share the immutable petal buffers. Each pair of pivots keeps
	# its own animation phase and world-space transform.
	if not flower_prototype:
		flower_prototype = _flower()
	var flower := flower_prototype if blooms.is_empty() else flower_prototype.duplicate(0) as Node3D
	if not flower.get_parent():
		add_child(flower)
	flower.position = at
	flower.scale = Vector3.ONE*amount
	blooms.append(flower.get_node("Outer"))
	blooms.append(flower.get_node("Inner"))
	if amount>0.99:
		lamp(at+Vector3(0,1.59,1.26),PINK,2.08,4.74)

func _flower() -> Node3D:
	var base := Parts.new()
	var outer := Parts.new()
	var inner := Parts.new()
	base.drum(Vector3.ZERO,1.72,0.36,JADE,TOP)
	base.drum(Vector3.UP*0.88,0.59,1.17,HONEY,TOP,1.48)
	for i in 12:
		var a := i*TAU/12
		var d := Vector3(sin(a),0,cos(a))
		base.box(d*1.44,Vector3(0.77,0.213,1.38),GREEN,Vector3(0,a,0))
		var filament := d*0.33+Vector3.UP*1.31
		var tip := d*0.454+Vector3.UP*(1.66+0.084*sin(i*11))
		base.pipe(filament,tip,0.036,BRASS,0.31)
		base.gem(tip,Vector3(0.127,0.213,0.126),Color("ffeb96"),Vector3(0,a,0),1.27)
	for j in 2:
		var target := outer if j==0 else inner
		var angle := 0.968-j*0.451
		for i in 9:
			var a := TAU*(i+j*0.5)/9.0
			var axis := Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,angle)
			var p := Vector3(sin(a),0,cos(a))*(0.59-0.23*j)
			for k in 6:
				var t := (k+0.5)/6.0
				var size := Vector3((0.125+sin(pow(t,0.78)*PI)*0.86)*(1.0-0.28*j),0.294,0.146)
				var center := p+axis*Vector3(0,t*1.62,0.13*sin(t*PI))
				var tint := [PLUM,Color("bd4275"),Color("e85080"),PINK,Color("ff93ad"),PALE][k] as Color
				target.solid(Parts.Shape.GEM if k==5 else Parts.Shape.BRICK,center,size,tint,axis,0.165+t*0.36,0.02)
				if k>1:
					target.solid(Parts.Shape.BRICK,center+axis.z*0.076,Vector3(0.045,0.266,0.02),PALE,axis,0.7,0.06)
	var flower := base.spawn(self,"Lotus")
	outer.spawn(flower,"Outer",Vector3.UP*0.225)
	inner.spawn(flower,"Inner",Vector3.UP*0.226)
	return flower

func _stream() -> void:
	var bed := Parts.new()
	bed.box(Vector3(0,-2.26,0),Vector3(64.1,0.23,24),Color("043c4c"),Vector3.ZERO,0.13)
	for i in 245:
		var x := rng.randf_range(-32,32)
		var at := Vector3(x,-1.9,rng.randf_range(-1.4,1.38)-1.31*sin(0.292*x)-1.17)
		var size := rng.randf_range(0.18,0.57)
		bed.gem(at,Vector3(size,0.41,size),Color("074954") if i%2 else Color("136367"))
	for s in [-1,1]:
		for z in [-1,1]:
			for k in 10:
				var center := Vector3(s*13,-0.74,4.2*z+2.52*sin(s*13*0.44)-0.65)
				var p := center+Vector3(rng.randf_range(-1.96,1.96),rng.randf_range(-0.39,0.11),rng.randf_range(-1.56,1.56))
				var size := rng.randf_range(0.19,0.63)
				for j in 8:
					var a := TAU*j/9.0
					bed.box(p+Vector3(sin(a),0,cos(a))*size*0.46,Vector3(0.45*size,0.063,size*0.89),GREEN.lightened(j*0.012),Vector3(0,a,0))
				if k%3==0:
					bed.gem(p+Vector3.UP*0.114,Vector3.ONE*size*0.43,PINK,Vector3.ZERO,0.54)
	bed.spawn(self,"Streambed",Vector3.ZERO,false,2)
	var fry := Parts.new()
	fry.gem(Vector3.ZERO,Vector3(0.29,0.173,0.43),BLACK)
	fry.bar(Vector3.ZERO,Vector3(0,0,-0.338),0.127,0.095,OBSIDIAN)
	fry.box(Vector3(0,-0.009,-0.399),Vector3(0.161,0.112,0.28),MINT,Vector3(0,0.36,0),0.43)
	# Two batches drive all 23 articulated silhouettes. Keep the positions,
	# yaw, coloured tail and lamp of each swimmer independent.
	var school := Parts.new()
	fins.assign(fry.poses[Parts.Shape.BRICK]+fry.poses[Parts.Shape.GEM])
	for i in 23:
		for kind in fry.poses.size():
			for j in fry.poses[kind].size():
				school.poses[kind].append(fry.poses[kind][j])
				school.colors[kind].append(fry.colors[kind][j])
				school.finishes[kind].append(fry.finishes[kind][j])
	var shoal := school.spawn(self,"Fry",Vector3.ZERO,false,2)
	for batch: MultiMeshInstance3D in shoal.get_children():
		batch.multimesh.custom_aabb = AABB(Vector3(-34,-1,-3),Vector3(68,1,6))
		drifters.append(batch)

func _motion(t: float) -> void:
	for i in wheels.size():
		wheels[i].rotation.z = (1 if i==0 else -1)*(t*0.43+0.024*sin(t*2.6))
	falls.set_shader_parameter(&"clock",t)
	caps.set_shader_parameter(&"clock",t)
	for i in blooms.size():
		var breath := 0.5+0.5*sin(t*1.374+floori(i/2.0)*1.62-0.79*(i%2))
		blooms[i].scale = Vector3(1.0-0.086*breath,0.87+0.23*breath,1.0-0.086*breath)
		blooms[i].rotation.y = 0.072*sin(t*1.14+i)
	for i in mushrooms.size():
		mushrooms[i].rotation.z = 0.052*sin(t*1.43+3.47*i)
		mushrooms[i].rotation.y = t*0.076
	for i in 23:
		var s := 1 if i%2 else -1
		var x := s*(fposmod(i*6.21+t*0.817,66.0)-33.0)
		var z := -1.28*sin(x*0.292)+s*0.284+0.192*cos(t*2.31+i)
		var yaw := s*PI*0.5+0.414*cos(x*0.292)+0.227*sin(t*8.2+i)
		var fish := Transform3D(Basis(Vector3.UP,yaw),Vector3(x,-0.49,z-0.47))
		drifters[0].multimesh.set_instance_transform(2*i,fish*fins[0])
		drifters[0].multimesh.set_instance_transform(2*i+1,fish*fins[1])
		drifters[1].multimesh.set_instance_transform(i,fish*fins[2])
