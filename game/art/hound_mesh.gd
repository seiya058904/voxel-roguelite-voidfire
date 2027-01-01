extends "signal_mesh.gd"
## Celestial watchdog. The shoulders, four paws, mouth, scarf, comet tails
## and eclipse disc all belong to one indexed surface, groups 840–929.
const COAT := Color("211c43")
const SATIN := Color("463361")
const CREAM := Color("fff2dd")
const ROSE := Color("ff977f")
const MULBERRY := Color("67137e")
const VELVET := Color("a628bc")
const STARDUST := Color("ffebf0")
const DUSK := Color("40138e")

func build(kind: int) -> ArrayMesh:
	if kind<K.HOUND: return super.build(kind)
	_guard_dog()
	surface.index()
	return surface.commit()

func _guard_dog() -> void:
	_joint(840)
	_box(0,1.89,-0.272,2.163,1.787,3.404,COAT,0.53)
	_box(0,1.991,-1.464,1.951,1.659,1.424,SATIN,0.626)
	_box(0,1.841,-1.847,1.773,1.365,1.12,COAT,0.434)
	_box(0,2.147,0.571,2.419,1.991,1.851,COAT,0.642)
	_box(0,1.421,0.713,1.892,1.311,1.683,BONE,0.521)
	_box(0,1.643,1.206,1.807,1.354,1.088,CREAM,0.559)
	_box(0,1.594,1.653,1.274,1.039,0.441,WHITE,0.385)
	_box(0,2.641,0.963,2.22,1.61,1.537,SATIN,0.652)
	for s in [-1.0,1.0]:
		var frame := Basis.from_euler(Vector3(0,1.493*s,0.314))
		var p := Vector3(1.012*s,2.153,-0.563)
		_leaf(p,frame,1.462,1.633,0.252,BRASS)
		_leaf(p+frame.z*0.081,frame,1.35,1.517,0.193,COAT)
		_inlay(p+frame.z*0.171,frame,1.93,SUN)
	_snarling()
	_cravat()
	for i in 4: _leg(i)
	for i in 3: _comet(i)
	_black_sun()

func _snarling() -> void:
	_joint(841)
	_box(0,3.121,1.479,2.68,2.147,1.742,COAT,0.686)
	_box(0,3.176,1.971,2.923,1.817,0.909,COAT,0.652)
	_box(0,3.191,2.139,2.624,1.862,0.906,COAT,0.61)
	_box(0,3.293,2.482,2.117,1.404,0.467,COAT,0.549)
	_box(0,3.647,1.792,1.991,1.094,0.936,SATIN,0.487)
	_box(0,3.635,2.137,1.527,0.973,0.833,COAT,0.392)
	# A crescent-shaped inlay frames the same eclipse as the ground seal.
	var mark := Vector3(0,3.777,2.599)
	_stud(mark,0.271,0.218,BLACK)
	_stud(mark+Vector3.BACK*0.116,0.211,0.065,BEAK)
	_stud(mark+Vector3(0,0.055,0.159),0.172,0.058,COAT)
	tile(mark+Vector3(0,0.057,0.193),Vector3(0.093,0.093,0.052),GILT,Vector3(0,0,PI/4))
	_box(0,2.858,2.59,0.972,0.834,0.793,CREAM,0.216)
	_box(0,2.682,2.893,1.205,0.631,0.621,BONE,0.277)
	_box(0,2.848,3.216,0.497,0.285,0.276,BLACK,0.079)
	_box(0,2.928,3.277,0.317,0.112,0.188,IRON,0.048)
	_box(0,2.703,3.251,0.048,0.157,0.052,BLACK,0.013)
	# Dark recess behind the moving lower jaw.
	_box(0,2.526,2.517,1.41,0.653,0.656,FURNACE,0.231)
	_box(0,2.457,2.79,1.101,0.504,0.252,BLACK,0.149)
	_joint(842)
	_box(0,2.282,2.616,1.366,0.381,1.18,BONE,0.176)
	_box(0,2.312,2.959,1.147,0.323,0.584,CREAM,0.115)
	_box(0,2.49,2.89,1.194,0.166,0.728,BLOOD,0.062)
	_box(0,2.534,3.085,0.679,0.138,0.348,ROSE,0.061)
	for s in [-1.0,1.0]:
		_joint(842)
		_leaf(Vector3(0.493*s,2.532,3.061),Basis(Vector3.BACK,-0.096*s),0.188,0.446,0.168,CREAM)
		_joint(841)
		var cheek := Vector3(0.93*s,2.776,2.366)
		var smile := Basis.from_euler(Vector3(0,0.418*s,0.392*s))
		block(cheek,Vector3(1.197,0.78,0.756),CREAM,0.234,smile.get_euler())
		block(cheek+Vector3(-0.212*s,-0.072,0.189),Vector3(1.037,0.76,0.641),WHITE,0.243,smile.get_euler())
		_box(0.266*s,2.719,3.084,0.554,0.512,0.404,CREAM,0.168,Vector3(0,0.123*s,0.164*s))
		_box(0.547*s,2.617,3.014,0.351,0.312,0.326,BONE,0.081)
		_leaf(Vector3(0.642*s,2.487,3.153),Basis(Vector3.BACK,-0.234*s),0.209,0.607,0.211,GILT)
		_box(0.676*s,2.573,3.249,0.107,0.212,0.045,IVORY,0.042,Vector3(0,0,-0.217*s))
		var lid := Basis.from_euler(Vector3(-0.101,0.282*s,0.396*s))
		var eye := Vector3(0.627*s,3.249,2.68)
		block(eye,Vector3(0.984,0.506,0.318),BLACK,0.182,lid.get_euler())
		_joint(841,1.26)
		block(eye+lid.z*0.151,Vector3(0.695,0.311,0.16),WAX,0.149,lid.get_euler())
		_joint(841,2.253)
		wheel(eye+lid.z*0.251-lid.x*s*0.044,0.132,0.097,SUN,lid.get_euler(),8)
		wheel(eye+lid.z*0.309-lid.x*s*0.067,0.079,0.041,CREAM,lid.get_euler(),6)
		_joint(841)
		block(eye+lid.y*0.189+lid.z*0.196,Vector3(1.076,0.193,0.192),COAT,0.064,lid.get_euler())
		block(eye+lid.y*0.317+lid.z*0.208+lid.x*s*0.096,Vector3(0.894,0.207,0.236),CREAM,0.089,lid.get_euler())
		block(eye+lid.y*0.339+lid.z*0.208+lid.x*s*0.531,Vector3(0.243,0.135,0.193),BONE,0.058,lid.get_euler())
		# Stepped ears in independent cups. A pale tuft frames the X of each brow.
		_joint(843 if s<0 else 844)
		var flap := Basis.from_euler(Vector3(-0.146,0.559*s,-0.373*s))
		var base := Vector3(1.003*s,3.728,1.796)
		for i in 5:
			var pt := base+flap.y*(0.214*i)
			var width := 1.141-0.21*i
			block(pt,Vector3(width,0.452,0.603-0.061*i),COAT,0.113,flap.get_euler())
			block(pt-flap.y*0.083+flap.z*(0.302-0.029*i),Vector3(width*0.583,0.271,0.107),
				ROSE if i<3 else BONE,0.067,flap.get_euler())
			if i<3: block(pt-flap.x*s*width*0.277+flap.z*(0.374-0.031*i),Vector3(0.134,0.253,0.064),
				IVORY,0.039,flap.get_euler())

func _cravat() -> void:
	_joint(845)
	for i in 3:
		var p := Vector3(0,2.465+0.188*i,0.858-0.15*i)
		wheel(p,1.467+i*0.069,0.432,[MULBERRY,VELVET,NIGHT][i],Vector3(-1.122,0,0.14-0.126*i),12)
	for s in [-1.0,1.0]:
		_joint(845)
		var curl := Vector3(0.397*s,1.929,1.818)
		_hoop(curl,0.186,0.111,BRASS,Basis.IDENTITY,8)
		_hoop(curl+Vector3.BACK*0.066,0.179,0.079,GILT,Basis.IDENTITY,8)
		wheel(curl+Vector3.BACK*0.071,0.079,0.085,GOLD)
		_bar(Vector3(0,1.669,1.917),curl,0.079,SUN)
		for j in 3:
			tile(Vector3(s*(0.674+0.137*j),1.989+0.089*j,1.851-j*0.112),Vector3(0.092,0.239,0.145),
				BEAK if j==0 else COPPER,Vector3(-0.396,s*0.563,-s*0.348))
		_joint(846 if s<0 else 847)
		_bar(curl+Vector3(0,0,-0.019),Vector3(0.203*s,1.459,1.892),0.047,BRASS)
		_knot(Vector3(0.203*s,1.467,1.892),1.216)
		_ribbon_end(s)
	_joint(845)
	_inlay(Vector3(0,1.953,1.938),Basis.IDENTITY,2.23,GILT)

func _silk(s: float,u: float,edge: float,depth: float) -> Vector3:
	var arc := u*TAU*0.91+s*0.547
	var tilt := sin(arc+0.521)*0.669+0.273
	var axis := Vector3(s*sin(tilt),cos(tilt),0)
	var normal := Vector3(s*cos(tilt),-sin(tilt),0)
	var center := Vector3(s*(1.156+1.71*sin(u*1.83)),2.711+0.365*sin(arc),0.984-3.128*u)
	return center+axis*edge+normal*depth

func _ribbon_end(s: float) -> void:
	# Neighbours share identical edge positions and use one continuous
	# shader bend, even when the hound is fully extended during a leap.
	_joint(848 if s<0 else 853)
	var edges := PackedVector2Array([Vector2(-0.364,-0.061),Vector2(-0.364,0.063),
		Vector2(-0.311,0.063),Vector2(-0.203,0.063),Vector2(0.288,0.063),Vector2(0.336,0.063),
		Vector2(0.336,-0.061),Vector2(0.288,-0.061),Vector2(-0.203,-0.061),Vector2(-0.311,-0.061)])
	var colors := [MULBERRY,GILT,MULBERRY,VELVET,AMETHYST,NIGHT,VELVET,MULBERRY,NIGHT,GILT]
	for i in 16:
		for j in edges.size():
			var a := edges[j]
			var b := edges[(j+1)%edges.size()]
			var p := _silk(s,i/16.0,a.x,a.y)
			var q := _silk(s,i/16.0,b.x,b.y)
			var r := _silk(s,(i+1)/16.0,b.x,b.y)
			var v := _silk(s,(i+1)/16.0,a.x,a.y)
			surface.set_color(colors[j] if i!=15 else GOLD)
			if s<0:
				_tri(p,q,r)
				_tri(p,r,v)
			else:
				_tri(p,r,q)
				_tri(p,v,r)
	var end := _silk(s,1,0.0,0.0)
	_bar(_silk(s,1,-0.344,0),_silk(s,1,0.323,0),0.152,GILT,0.071)
	_knot(end-Vector3.UP*0.371)

func _leg(i: int) -> void:
	var s := -1.0 if i%2==0 else 1.0
	var front := i<2
	var base := 858+i*3
	var x := s*(1.331 if front else 1.109)
	var z := 1.378 if front else -1.339
	var anchor := Vector3(x,1.944,z-(0.44 if front else 0.16))
	var elbow := Vector3(x,1.302,z-(0.56 if front else -0.339))
	var wrist := Vector3(x,0.57,z+0.102)
	var width := 1.0 if front else 0.864
	_joint(base)
	_box(anchor.x,anchor.y,anchor.z,1.152,1.396,1.448,COAT,0.448)
	_bar(anchor,elbow,0.936,COAT)
	var axis := Basis.from_euler(Vector3(-0.312,s*1.374,-0.18))
	var plate := anchor+Vector3(s*0.484,0.053,0.0)
	_leaf(plate,axis,1.609,1.478,0.284,COPPER)
	_leaf(plate+axis.z*0.083,axis,1.512,1.381,0.244,GILT)
	_leaf(plate+axis.z*0.139+axis.y*0.029,axis,1.372,1.228,0.218,SATIN)
	_leaf(plate+axis.z*0.166+axis.y*0.051,axis,1.221,1.103,0.213,COAT)
	_inlay(plate+axis.z*0.281,axis,1.886,BEAK)
	_joint(base+1)
	_bar(elbow,wrist,width*0.836,COAT)
	wheel(elbow,0.473,0.948,BLACK,SIDE)
	wheel(elbow+Vector3.RIGHT*s*0.445,0.331,0.247,TARNISH,SIDE)
	wheel(elbow+Vector3.RIGHT*s*0.551,0.225,0.131,GILT,SIDE)
	wheel(elbow+Vector3.RIGHT*s*0.625,0.129,0.052,COAT,SIDE)
	tile(elbow+Vector3.RIGHT*s*0.659,Vector3(0.134,0.134,0.056),BEAK,Vector3(0,s*PI/2,PI/4))
	for k in 3:
		var pin := Vector3(s*0.563,cos(k*TAU/3)*0.259,sin(k*TAU/3)*0.259)
		_stud(elbow+pin,0.064,0.069,COPPER,Vector3(0,s*PI/2,0),6)
	var dst := elbow.direction_to(wrist)
	var frame := Basis(Quaternion(Vector3.BACK,dst))
	var belt := elbow.lerp(wrist,0.587)
	wheel(belt,width*0.61,0.587,BRASS,frame.get_euler())
	wheel(belt,width*0.623,0.319,COAT,frame.get_euler())
	for end in [-1.0,1.0]:
		wheel(belt+dst*end*0.254,width*0.661,0.098,GILT,frame.get_euler())
	for k in 4:
		var rim := frame*Basis(Vector3.BACK,k*PI*0.5+0.385)
		block(belt+rim.y*width*0.584,Vector3(0.236,0.11,0.261),GOLD,0.028,rim.get_euler())
	_joint(base+2)
	var palm := Vector3(x,0.346,z+0.409)
	block(palm,Vector3(1.201*width,0.624,1.223*width),COAT,0.254)
	block(palm+Vector3(0,0.036,0.241),Vector3(1.294*width,0.512,0.824*width),BONE,0.194)
	for j in 4:
		var part := j-1.5
		var toe := palm+Vector3(part*0.318*width,-0.054,(0.713-absf(part)*0.116)*width)
		block(toe,Vector3(0.343*width,0.506,0.737*width),CREAM,0.124,Vector3(0,0.102*part,0))
		_leaf(toe+Vector3(part*0.031,-0.085,0.337*width),
			Basis.from_euler(Vector3(-0.84,0.102*part,0)),0.181,0.474,0.195,BONE)
		_joint(base+2,2.106)
		wheel(toe-Vector3.UP*0.226,0.123,0.112,EMBER,TOP)
		_joint(base+2)
	_joint(base+2,1.766)
	wheel(palm-Vector3.UP*0.26,0.337,0.195,EMBER,TOP)
	wheel(palm-Vector3.UP*0.351,0.22,0.055,GILT,TOP)

# A curled stack of irregular, stepped tufts. Two thinner strands are
# nested in the main plume until it separates at the health gates.
func _comet(branch: int) -> void:
	var path := PackedVector2Array([
		Vector2(1.861,-1.593),Vector2(2.024,-2.145),Vector2(2.323,-2.78),Vector2(2.697,-3.41),
		Vector2(3.216,-3.834),Vector2(3.773,-3.941),Vector2(4.284,-3.712),Vector2(4.646,-3.238),
		Vector2(4.848,-2.663),Vector2(4.833,-2.099),Vector2(4.607,-1.611),Vector2(4.272,-1.357),
		Vector2(3.894,-1.386),Vector2(3.629,-1.684),Vector2(3.562,-1.997),Vector2(3.716,-2.271)
	])
	var width := 1.0 if branch==0 else 0.513
	for i in path.size():
		var p := Vector3(0,path[i].x,path[i].y)
		var before := path[maxi(0,i-1)]
		var after := path[mini(path.size()-1,i+1)]
		var axis := Basis(Vector3.RIGHT,atan2(before.x-after.x,after.y-before.y))
		var r := width*maxf(0.213,0.577+sin(i*0.233)*0.788-0.021*i)
		var j := 870+branch*16+i
		_joint(j,0.457)
		block(p,Vector3(1.16*r,r,0.924-0.023*i),Color([DUSK,COAT,NIGHT][i%3],0.327),r*0.317,axis.get_euler())
		for s in [-1,1]:
			var y := 0.29*sin(1.427*i+1.71*s)
			var edge := p+axis*Vector3(0.502*r*s,y*r,0)
			_joint(j,0.827)
			block(edge,Vector3(0.223*r,0.566*r,0.78-0.018*i),Color(ORBIT,0.347),r*0.096,axis.get_euler())
			if (i+s)%3==0:
				_joint(j,1.673)
				_inlay(edge+axis.x*(0.11*s*r),axis*Basis(Vector3.UP,s*PI*0.5),width*0.877,STARDUST)
			elif i%2==0:
				_joint(j,1.671)
				var dot := p+axis*Vector3(s*0.318*r,-0.471*r,-0.046)
				block(dot,Vector3(0.13,0.136,0.397)*width,AMETHYST,0.043,axis.get_euler())
		_joint(j,1.384)
		if i>11:
			block(p+axis.y*r*0.439,Vector3(0.616*r,0.173*r,0.467),VELVET,0.036,axis.get_euler())
		if i%3==1:
			block(p-axis.y*r*0.429,Vector3(0.694*r,0.177*r,0.521),Color(DUSK,0.341),0.031,axis.get_euler())

func _black_sun() -> void:
	_joint(918)
	for i in range(-4,5):
		var y := 0.123*i
		var r := sqrt(0.607*0.607-y*y)
		wheel(Vector3(0,y,0),r,0.129,Color("080418",0.157),TOP,12)
	_joint(919,2.231)
	_hoop(Vector3.ZERO,0.616,0.087,EMBER,Basis.IDENTITY,16)
	_hoop(Vector3.ZERO,0.596,0.057,GILT,Basis.IDENTITY,16)
	_joint(920,2.379)
	_hoop(Vector3.ZERO,0.863,0.042,BEAK,Basis.from_euler(TOP),20)
	for i in 7:
		var turn := Basis(Vector3.UP,i*TAU/7.0)
		block(turn.z*0.96,Vector3(0.084,0.077,0.082),IVORY,0.017,turn.get_euler())
