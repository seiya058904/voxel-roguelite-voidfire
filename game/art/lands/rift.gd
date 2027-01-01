extends "region.gd"
## Broken observatory. The center and the satellite orbit sit below glass;
## all stone fragments that cross the eye line remain outside play.
const GOLD := Color("f0b458")
const STAR := Color("ffd488")
const DARK := Color("201c3b")
const BASALT := Color("41375b")
const CHISEL := Color("776b98")
const AMETHYST := Color("a852ff")
const IRIS := Color("eeacff")
@export var orbs: Array[Node3D] = []
@export var circles: Array[Node3D] = []
@export var shards: Array[Node3D] = []
@export var armillaries: Array[Node3D] = []
@export_storage var anchors := PackedVector3Array()
@export var sight: Node3D
@export var aperture: Node3D
@export_storage var whirl := ShaderMaterial.new()

func _schedule() -> void:
	assembly.append(_well)
	assembly.append(_gateway)
	assembly.append(_sentinel)
	assembly.append(_islands)
	for side in [-1,1]:
		assembly.append(_border.bind(side))
		for corner in 6: assembly.append(_spire.bind(side,corner))

func _well() -> void:
	var void_mesh := PlaneMesh.new()
	void_mesh.size = Vector2(14.33,14.33)
	var field := MeshInstance3D.new()
	field.mesh = void_mesh
	field.position = Vector3(0,-1.466,-1.29)
	field.layers = 2
	field.cast_shadow = Parts.NO_SHADOW
	whirl.shader = preload("vortex.gdshader")
	field.material_override = whirl
	add_child(field)
	var rails := Parts.new()
	var gilding := Parts.new()
	for i in 2:
		var radius := 11.3+(i-0.5)*1.62
		rails.ring(Vector3.ZERO,radius,0.33,0.069,AMETHYST,96,HORIZONTAL,0.96)
		rails.ring(Vector3.UP*0.116,radius,0.113,0.069,BRASS,96,HORIZONTAL)
	rails.ring(Vector3.DOWN*0.78,11.3,0.187,3.84,DARK,96,HORIZONTAL)
	rails.ring(Vector3.DOWN*0.59,11.3,0.084,0.082,BRASS,96,HORIZONTAL,0.59)
	for i in 72:
		var a := TAU*i/72
		var p := Vector3(sin(a),0,cos(a))*11.29
		rails.box(p+Vector3.DOWN*0.56,Vector3(0.041,0.087,1.2),CHISEL if i%3 else IRIS,Vector3(0,a,0),0.42)
	rails.spawn(self,"EllipticTrack",Vector3(0,-0.629,-0.594),false,2).scale.x = 1.0/0.69
	for i in 2:
		var radius := 4.63-1.28*i
		gilding.ring(Vector3.DOWN*0.29,radius,0.143,0.117,COPPER,64,HORIZONTAL,0.32)
		for j in 9:
			var phase := TAU*j/9.0
			var pos := Vector3(sin(phase),0,cos(phase))*radius
			gilding.gem(pos-Vector3.UP*0.26,Vector3(0.31,0.24,0.31),IRIS if j%3 else STAR,TOP,0.84)
	aperture = gilding.spawn(self,"EventHorizon",Vector3(0,-0.32,-0.56),false,2)
	var star := Parts.new()
	star.drum(Vector3.ZERO,0.42,0.39,BASALT,TOP,0.081)
	star.drum(Vector3.UP*0.209,0.29,0.15,BRASS,TOP,0.28)
	star.gem(Vector3.UP*0.306,Vector3(0.354,0.364,0.167),GOLD,TOP,0.372)
	star.ring(Vector3.ZERO,0.563,0.079,0.062,BRASS,14,Basis(Vector3.RIGHT,0.94),0.59)
	for i in 11:
		orbs.append(star.spawn(self,"Moonlet",Vector3.ZERO,false,2))

func _gateway() -> void:
	var stone := Parts.new()
	var center := Vector3(0,0.1,-half.y-3.61)
	stone.box(Vector3.DOWN*1.89,Vector3(38.32,4.21,4.89),BASALT)
	for k in 3:
		var p := Vector3(0.0 if k==0 else (-11.0 if k==1 else 11.0),0,-0.34)
		var w := 8.76 if k==0 else 6.37
		var floors := 3 if k==0 else 2
		for level in floors:
			var base := p+Vector3.UP*level*1.8
			var width := w-level*1.381
			stone.box(base+Vector3.UP*0.89,Vector3(width,1.83,2.44),DARK)
			var panels := int(width/0.52)-1
			for j in panels:
				var post := base+Vector3((j-(panels-1)*0.5)*0.529,0.84,1.25)
				stone.box(post,Vector3(0.398,1.013,0.119),HONEY,Vector3.ZERO,1.49)
				stone.box(post+Vector3.UP*0.182,Vector3(0.51,0.062,0.22),BASALT)
			for s in [-1,1]:
				var post := base+Vector3(s*(width*0.5-0.27),0.89,1.24)
				stone.box(post,Vector3(0.43,1.78,0.41),CHISEL)
				stone.box(post-Vector3.UP*0.64,Vector3(0.52,0.336,0.52),COPPER)
			var roof := base+Vector3.UP*1.741
			stone.box(roof,Vector3(width+1.09,0.34,3.36),BASALT)
			stone.box(roof+Vector3.BACK*1.67,Vector3(width+1.21,0.116,0.11),GOLD,Vector3.ZERO,0.39)
			for s in [-1,1]:
				var corner := roof+Vector3(s*(width*0.5+0.762),0.174,0)
				stone.box(corner,Vector3(0.73,0.31,3.34),BASALT,Vector3(0,0,0.48*s))
				stone.box(corner+Vector3.BACK*1.67,Vector3(0.94,0.143,0.172),GOLD,Vector3(0,0,0.497*s),0.29)
	stone.spawn(self,"Temple",center)
	var core := center+Vector3(0,2.81,2.36)
	var drum := Parts.new()
	drum.drum(Vector3.ZERO,2.71,0.44,DARK)
	drum.drum(Vector3.BACK*0.255,0.539,0.077,STAR,Vector3.ZERO,1.98)
	drum.ring(Vector3.ZERO,2.79,0.394,0.184,COPPER,36)
	drum.spawn(self,"StarChart",core)
	for i in 3:
		var dial := Parts.new()
		var r := 2.34-i*0.56
		dial.ring(Vector3.ZERO,r,0.213,0.171,GOLD,32,Basis.IDENTITY,0.39)
		for j in 16:
			var axis := Vector3(sin(j*TAU/16),cos(j*TAU/16),0)
			dial.box(axis*r,Vector3(0.152,0.28,0.31),BRASS,Vector3(0,0,-j*TAU/16))
			if j%4==0:
				dial.drum(axis*r,0.213,0.34,STAR,Vector3.ZERO,1.26)
				dial.bar(axis*0.39,axis*r,0.091,0.113,BRASS)
		circles.append(dial.spawn(self,"Meridian",core+Vector3.BACK*(0.41+0.21*i)))
	lamp(core+Vector3.BACK*1.18,STAR,2.67,6.91)

func _sentinel() -> void:
	var frame := Parts.new()
	var center := Vector3(29.91,2.41,-half.y-2.19)
	frame.ring(Vector3.ZERO,1.19,0.143,0.117,GOLD,32,Basis.IDENTITY,0.59)
	frame.ring(Vector3.ZERO,1.48,0.187,0.142,COPPER,24)
	for i in 4:
		var pose := Basis(Vector3.BACK,i*PI/2)
		var d := pose.y
		var length := 1.0 if i%2 else 1.37
		for j in 7:
			var at := d*length*(0.451+j*0.251)
			var width := (1.0-j*0.132)*0.673
			frame.solid(Parts.Shape.BRICK,at,Vector3(width,0.361,width),BRASS,pose,0.28,0.47)
			frame.solid(Parts.Shape.BRICK,at+Vector3.BACK*width*0.51,Vector3(width*0.357,0.387,0.058),DARK,pose,0.0,0.15)
		frame.gem(d*1.49+Vector3.BACK*0.29,Vector3.ONE*0.224,STAR,Vector3.ZERO,2.07)
	frame.drum(Vector3.ZERO,0.97,0.66,DARK)
	for s in [-1,1]:
		for j in 12:
			var u := (j-5.5)*0.207
			var pos := Vector3(u,s*0.617*(1.0-pow(absf(u)/1.212,1.71)),0.481)
			frame.box(pos,Vector3(0.253,0.117,0.129),STAR,Vector3(0,0,-u*0.73*s),2.32)
	frame.drum(Vector3.BACK*0.517,0.491,0.183,STAR,Vector3.ZERO,1.31)
	frame.drum(Vector3.BACK*0.679,0.287,0.24,AMETHYST,Vector3.ZERO,1.69)
	frame.drum(Vector3.BACK*0.859,0.159,0.129,BLACK)
	sight = frame.spawn(self,"Watchman",center)
	sight.scale = Vector3.ONE*0.72
	lamp(center+Vector3(0,-0.91,1.31),GOLD,3.07,4.12)

func _islands() -> void:
	var sky := Parts.new()
	for i in 41:
		var at := Vector3(rng.randf_range(-52,52),rng.randf_range(-9.94,12.51),rng.randf_range(-51.58,-32.44))
		if absf(at.x-24.61)<7.38 and at.y>-0.89:
			at.x += 11.2
		var size := rng.randf_range(0.23,1.76)
		for j in 4:
			var p := at-Vector3.UP*(0.71*j*size)
			var w := (1.0-j*0.25)*size
			sky.gem(p,Vector3(2.53*w,1.038*size,w*1.96),BASALT if j%2 else DARK,Vector3(0.061,j*1.06,0.03))
		sky.box(at+Vector3.UP*0.459*size,Vector3(2.34,0.116,1.84)*size,BRASS,Vector3.ZERO,0.37)
		if i%3!=0:
			var spire := at+Vector3.UP*size
			sky.box(spire,Vector3(1.11,0.92,1.08)*size,DARK)
			sky.box(spire+Vector3.UP*0.41*size,Vector3(1.54,0.137,1.49)*size,CHISEL)
			sky.box(spire+Vector3.BACK*0.54*size,Vector3(0.86,0.324,0.107)*size,STAR,Vector3.ZERO,1.91)
	sky.spawn(self,"Remnants",Vector3.ZERO,false)

func _border(side: int) -> void:
	var col := Parts.new()
	for j in 21:
		var north := j<10
		var p := Vector3((1.119+3.31*j)*side,0.0,-half.y-0.49) if north else Vector3(side*(half.x+0.52),0,-19.81+3.92*(j-10))
		var h := 1.293 if j%3==2 else 0.763
		col.box(p+Vector3.UP*(0.5*h-0.39),Vector3(0.679,h+0.84,0.68),CHISEL)
		col.box(p+Vector3.UP*h,Vector3(0.812,0.148,0.829),DARK)
		col.box(p+Vector3.UP*(h+0.095),Vector3(0.78,0.092,0.79),GOLD)
		col.gem(p+Vector3.UP*(h+0.31),Vector3(0.328,0.436,0.339),STAR,Vector3.ZERO,1.713)
		if j<10 and j%3==1:
			lamp(p+Vector3(0,1.16,0.46),STAR,1.67,4.17)
		if j in [9,20]: continue
		var target := p+(Vector3.RIGHT*side*3.31 if north else Vector3.BACK*3.92)
		for y in [0.271,0.61]:
			col.bar(p+Vector3.UP*y,target+Vector3.UP*y,0.176,0.134,BASALT)
		for k in 6:
			col.box(p.lerp(target,(k+0.5)/6.0)+Vector3.UP*0.458,Vector3(0.125,0.419,0.116),CHISEL)
	for j in 7:
		var p := Vector3((j+0.38)*side*4.89,-1.29,half.y+0.936)
		col.gem(p,Vector3(2.21,4.94,1.11),DARK,Vector3(0,0,0.157*side))
		col.box(p+Vector3.UP*1.22,Vector3(2.47,0.31,1.363),GOLD)
		col.gem(p+Vector3.BACK*0.41,Vector3(0.53,2.83,0.613),AMETHYST,Vector3.ZERO,1.26)
	col.spawn(self,"Parapet",Vector3.ZERO,false)
	var base := Vector3(side*20.17,0,-half.y-2.31)
	var mount := Parts.new()
	for k in 4:
		mount.drum(Vector3.UP*(0.09+k*0.23),1.33-k*0.183,0.24,DARK if k%2==0 else BRASS,TOP)
	mount.drum(Vector3.UP*1.13,0.291,0.738,BASALT,TOP)
	var pole := Vector3.UP*2.68
	for i in range(-3,4):
		var r := 0.71-0.179*absi(i)
		mount.gem(pole+Vector3.UP*(i*0.262),Vector3(r,0.28,r),AMETHYST if i%2 else IRIS,Vector3(0,i*0.31,0),0.88)
	mount.spawn(self,"Astrolabe",base)
	for index in 2:
		var arc := Parts.new()
		var radius := 1.11+0.253*index
		arc.ring(Vector3.ZERO,radius,0.137,0.121,GOLD,24)
		for k in 8:
			var a := TAU*k/8
			var p := Vector3(sin(a),cos(a),0)*radius
			arc.box(p,Vector3(0.19,0.193,0.224),COPPER,Vector3(0,0,-a))
			arc.drum(p+Vector3.BACK*0.122,0.054,0.042,STAR,Vector3.ZERO,0.42)
		armillaries.append(arc.spawn(self,"GiltOrbit",base+pole,false))

func _spire(s: int,index: int) -> void:
	var mid := Vector3(s*(15.63+index*17.43),2.26,-half.y-6.7)
	if index>=2:
		mid = Vector3(s*(half.x+3.23),0.367,-16.21+(index-2)*10.21)
	var b := Parts.new()
	for i in 12:
		var bearing := Vector3(sin(TAU*i/12),0,cos(TAU*i/12))
		var h := rng.randf_range(1.41,3.48)
		var point := bearing*rng.randf_range(0.44,1.169)
		var tone := BASALT if i%2 else CHISEL
		var gap := rng.randf_range(0.436,1.016)
		b.gem(point+Vector3.UP*(2.71+gap)*0.5,Vector3(0.71,2.76-gap,0.769),tone,Vector3(0,0.52*i,0))
		b.gem(point*0.916-Vector3.UP*(0.5*h+gap),Vector3(0.766,h,0.78),tone.darkened(0.21))
		b.gem(point*0.679,Vector3(0.67,2.71,0.63),AMETHYST if i%3 else IRIS,Vector3(0.12,0.51*i,0.171),1.388)
	b.box(Vector3.UP*2.74,Vector3(3.43,0.32,3.34),GOLD)
	b.box(Vector3.UP*3.02,Vector3(3.18,0.341,3.19),DARK)
	for i in 4:
		var rot := Basis(Vector3.UP,i*PI/2)
		for k in 3:
			var p := rot*Vector3((k-1)*0.921,2.451,1.611)
			b.solid(Parts.Shape.BRICK,p,Vector3(0.556,0.62,0.079),BRASS,rot,0.329,0.28)
			b.solid(Parts.Shape.BRICK,p+rot.z*0.059,Vector3(0.27,0.26,0.031),DARK,rot,0.0,0.28)
	var piece := b.spawn(self,"Fracture",mid,false)
	piece.scale = Vector3.ONE*(1.26 if index==0 else rng.randf_range(0.91,1.32))
	shards.append(piece)
	anchors.append(mid)

func _motion(t: float) -> void:
	for i in armillaries.size():
		var angle := (0.384 if i%2 else -0.51)*t+float(i)*1.47
		armillaries[i].basis = Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,0.63 if i%2 else -0.84)
	whirl.set_shader_parameter(&"clock",t)
	aperture.rotation.y = -0.17*t
	sight.position.y = 2.33+0.239*sin(t*1.32)
	sight.rotation.y = sin(t*0.76)*0.319
	for i in orbs.size():
		var phase := TAU*i/orbs.size()+t*0.124
		orbs[i].position = Vector3(11.3*sin(phase)/0.69,-0.627,11.3*cos(phase)-0.57)
		orbs[i].rotation.y = -1.146*t+i
	for i in circles.size():
		circles[i].basis = Basis(Vector3.BACK,(t*0.387+i*0.96)*(-1 if i%2 else 1))*Basis(Vector3.RIGHT,sin(0.771*t+i*1.73)*0.61)
	for i in shards.size():
		var at := anchors[i]
		at.y += 0.52*sin(0.827*t+i*1.648)
		shards[i].position = at
		shards[i].rotation = Vector3(0.15*cos(i+0.31*t),0.42*i+0.167*t,0.32*sin(i+0.35*t))
