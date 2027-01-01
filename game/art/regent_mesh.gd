extends "warden_mesh.gd"
## The foundry and the lotus shrine. Each guardian has one indexed mesh.
## Local +Z faces the visitor. Rigid groups above 600 have a dedicated shader.
const COPPER := Color("b45323")
const FIRED := Color("86223a")
const COAL := Color("2d1d30")
const BEAK := Color("ffac37")
const KING := Color("39dcac")
const ENAMEL := Color("0b877f")
const DEEP := Color("083952")
const LILY := Color("ffafbf")
const TIPS := Color("fcf5dc")
const GLAZE := Color("aceffd")

func build(kind: int) -> ArrayMesh:
	if kind<K.FOUNDRY: return super.build(kind)
	match kind:
		K.FOUNDRY: _foundry()
		K.PEACOCK: _peacock()
	surface.index()
	return surface.commit()

# A fluted plate, broad across the shoulder and pointed at both ends.
func _leaf(p: Vector3,frame: Basis,w: float,h: float,d: float,paint: Color) -> void:
	var points := PackedVector2Array()
	for v: Vector2 in [Vector2(0,-0.5),Vector2(0.331,-0.254),Vector2(0.5,0.049),
			Vector2(0.406,0.261),Vector2(0,0.5),Vector2(-0.406,0.261),
			Vector2(-0.5,0.049),Vector2(-0.331,-0.254)]:
		points.append(v*Vector2(w,h))
	profile(p,points,d,paint,frame.get_euler(),minf(0.023,0.052*w))

func _inlay(p: Vector3,frame: Basis,size: float,tint: Color) -> void:
	block(p,Vector3(0.226,0.226,0.081)*size,GOLD,0.049,
		(frame*Basis(Vector3.BACK,PI*0.25)).get_euler())
	block(p+frame.z*0.059*size,Vector3(0.147,0.147,0.054)*size,tint,0.028,
		(frame*Basis(Vector3.BACK,PI*0.25)).get_euler())

func _foundry() -> void:
	# The two halves of the toothed base counterrotate.
	_joint(600)
	wheel(Vector3(0,0.26,0),2.029,0.491,COAL,TOP,16)
	wheel(Vector3(0,0.344,0),2.068,0.246,TARNISH,TOP,16)
	wheel(Vector3(0,0.497,0),1.89,0.193,GILT,TOP,16)
	_joint(600,0.831)
	wheel(Vector3(0,0.61,0),1.772,0.141,EMBER,TOP,16)
	_joint(601)
	_hoop(Vector3(0,0.729,0),1.774,0.308,COPPER,Basis.from_euler(TOP),16)
	for i in 16:
		var axis := Basis(Vector3.UP,i*TAU/16.0)
		var p := axis.z*1.946+Vector3.UP*0.521
		_joint(601)
		block(p,Vector3(0.407,0.733,0.464),FURNACE,0.065,axis.get_euler())
		block(p+axis.z*0.051+axis.y*0.113,Vector3(0.447,0.521,0.507),BRASS,0.047,axis.get_euler())
		block(p+axis.z*0.051+axis.y*0.396,Vector3(0.424,0.061,0.484),GILT,0.025,axis.get_euler())
		if i%2==0:
			wheel(p+axis.z*0.316+axis.y*0.125,0.109,0.061,COAL,axis.get_euler(),6)
	# Overlapping throat plates follow the arc back towards the jaw.
	for i in 5:
		var z := -sin(i*0.743)*0.659
		var y := 0.977+i*0.469
		var r := 1.343-0.119*i
		_joint(602+i)
		wheel(Vector3(0,y,z),r,0.614,COAL,TOP,12)
		_box(0,y+0.084,z+r*0.738,1.69-0.109*i,0.52,0.681,METAL,0.103)
		_box(0,y-0.053,z+r*0.738+0.307,1.677-0.11*i,0.28,0.131,CINDER,0.05)
		_joint(602+i,1.25)
		_box(0,y+0.156,z+r*0.738+0.348,1.183-0.091*i,0.112,0.095,EMBER,0.043)
		_box(0,y+0.156,z+r*0.738+0.4,0.695-0.07*i,0.067,0.022,GILT,0.011)
		for side in [-1,1]:
			_joint(602+i)
			var axis := Basis.from_euler(Vector3(-0.363,side*0.81,-side*0.47))
			var p := Vector3(side*0.871*r,y,z+0.334)
			_leaf(p,axis,0.835,1.257,0.364,BLOOD)
			_leaf(p+axis.z*0.176,axis,0.783,1.163,0.141,BRASS)
			_leaf(p+axis.z*0.241+axis.y*0.085,axis,0.706,1.014,0.104,SHELL)
			_leaf(p+axis.z*0.297+axis.y*0.168,axis,0.443,0.63,0.087,FIRED)
			_box(side*r*0.701,y+0.221,z-0.584,0.659,0.722,1.13,BLOOD,0.164,
				Vector3(0.538,-side*0.159,side*0.304))
	_dragon_head()
	for side in [-1,1]:
		_hammer(side)
	_celestial_bell()

func _dragon_head() -> void:
	_joint(610)
	_box(0,3.744,0.303,2.802,1.723,1.976,COAL,0.514)
	_box(0,3.877,0.965,2.62,1.309,1.267,BLACK,0.312)
	_box(0,4.254,0.491,2.324,0.947,1.88,FURNACE,0.381)
	_box(0,4.407,0.838,1.219,0.543,1.767,SHELL,0.161)
	_box(0,4.451,1.383,0.54,0.363,0.879,BRASS,0.1,Vector3(0.253,0,0))
	_box(0,4.472,1.713,0.394,0.469,0.192,GILT,0.106,Vector3(0.143,0,PI/4))
	_box(0,4.472,1.816,0.237,0.237,0.048,SHELL,0.052,Vector3(0,0,PI/4))
	# Soot-black lip frames the molten throat behind the ivory fangs.
	_box(0,3.238,1.487,1.846,1.126,0.439,FURNACE,0.214)
	_joint(610,1.061)
	_box(0,3.233,1.724,1.344,0.943,0.194,EMBER,0.211)
	_joint(610,2.206)
	wheel(Vector3(0,3.164,1.833),0.339,0.181,SUN)
	_joint(610)
	_box(0,3.633,1.824,1.887,0.564,1.232,BLOOD,0.171)
	_box(0,3.616,2.045,2.059,0.47,0.998,COPPER,0.19)
	_box(0,3.474,2.047,1.945,0.164,1.094,BRASS,0.046)
	_box(0,3.386,2.052,1.854,0.086,1.029,COAL)
	_box(0,3.846,2.025,1.516,0.314,0.949,BEAK,0.105)
	_joint(611)
	_box(0,2.873,1.816,1.778,0.472,1.331,FURNACE,0.157)
	_box(0,2.716,1.79,1.394,0.287,1.161,COPPER,0.104)
	_box(0,2.941,2.04,1.891,0.212,1.002,GOLD,0.079)
	_joint(611,0.848)
	_box(0,3.083,1.943,1.384,0.118,0.909,EMBER,0.032)
	for i in 5:
		_box((i-2)*0.207,2.713,2.403,0.103,0.154,0.092,APRICOT)
	for s in [-1,1]:
		_joint(610)
		_box(s*0.446,3.895,2.382,0.507,0.367,0.391,COPPER,0.119)
		_box(s*0.466,3.902,2.592,0.321,0.203,0.076,COAL,0.084,Vector3(0,0,0.221*s))
		_box(s*0.482,3.892,2.632,0.164,0.058,0.029,EMBER)
		_leaf(Vector3(s*0.824,3.348,2.384),Basis(Vector3.BACK,-s*0.216),0.284,0.788,0.223,IVORY)
		_joint(611)
		_leaf(Vector3(s*0.681,3.041,2.336),Basis(Vector3.BACK,-s*0.376),0.216,0.521,0.169,IVORY)
		_joint(610)
		var ang := Vector3(0,-0.135*s,0.324*s)
		_box(s*0.829,4.026,1.553,1.161,0.589,0.317,BLACK,0.129,ang)
		_box(s*0.827,4.293,1.622,1.566,0.331,0.366,METAL,0.064,ang)
		_box(s*1.222,4.424,1.657,0.281,0.337,0.406,BRASS,0.093,ang)
		_joint(610,2.761)
		_box(s*0.769,4.001,1.741,0.887,0.173,0.105,HOT,0.067,ang)
		_box(s*0.744,4.001,1.797,0.578,0.089,0.043,IVORY,0.034,ang)
		_joint(610)
		wheel(Vector3(s*1.169,3.586,1.347),0.416,0.526,COPPER)
		wheel(Vector3(s*1.195,3.588,1.649),0.342,0.174,COAL)
		wheel(Vector3(s*1.195,3.588,1.768),0.216,0.104,GOLD)
		var cam := Vector3(s*1.195,3.588,1.83)
		_stud(cam,0.138,0.076,FURNACE,Vector3.ZERO,6)
		tile(cam+Vector3.BACK*0.045,Vector3(0.178,0.062,0.052),SUN,Vector3(0,0,s*0.484))
		for i in 3:
			tile(Vector3(s*(0.626+i*0.171),4.27+i*0.055,1.813),Vector3(0.069,0.213,0.081),BRASS,ang)
		_antler(s)
		_mane(s)
		_whisker(s)

func _antler(s: int) -> void:
	_joint(610)
	var root := Vector3(s*0.814,4.363,0.894)
	var elbow := Vector3(s*1.192,5.039,0.127)
	var tip := Vector3(s*2.027,5.358,-0.747)
	wheel(root,0.331,0.477,BRASS,TOP)
	_bar(root,elbow,0.333,GOLD)
	_bar(elbow,tip,0.269,BEAK)
	_bar(tip,tip+Vector3(s*0.089,0.34,-0.237),0.198,GILT)
	var prong := elbow+Vector3(-s*0.114,0.502,-0.221)
	_strand(elbow,prong,prong+Vector3(-s*0.308,0.112,0.131),0.217,BEAK)
	_bar(prong+Vector3(-s*0.308,0.079,0.131),prong+Vector3(-s*0.287,-0.102,0.193),0.113,GILT)
	_box(s*1.65,5.252,-0.371,0.186,0.424,0.152,GILT,0.042,Vector3(0.22,0,-0.095*s))

func _mane(s: int) -> void:
	_joint(610)
	_box(s*1.292,4.137,0.282,1.192,0.553,0.389,COAL,0.137,Vector3(0,0.377*s,0.497*s))
	_box(s*1.459,4.18,0.436,0.488,0.224,0.138,BRASS,0.082,Vector3(0,0.377*s,0.497*s))
	for i in 5:
		var position := Vector3(s*(0.409+0.664*sin(0.681*i)),4.384-0.333*i,-0.944)
		var tilt := Vector3(-0.18+0.207*i,-0.148*s+0.193*i*s,0.323*s)
		_joint(620+i)
		block(position,Vector3(0.721,0.582,1.901),BLOOD,0.164,tilt)
		var frame := Basis.from_euler(tilt)
		block(position-frame.z*0.674+frame.y*0.136,
			Vector3(0.571,0.486,1.241),LACQUER,0.144,tilt)
		block(position-frame.z*1.312,Vector3(0.39,0.307,0.647),CARMINE,0.122,(frame*Basis(Vector3.RIGHT,-0.294)).get_euler())
		block(position-frame.z*0.07+frame.y*0.206,Vector3(0.191,0.23,1.428),SHELL,0.064,tilt)

func _whisker(s: int) -> void:
	# Sweep the curled tip back towards the cheek. Joints on either side
	# of each bend use the identical hinge position in the vertex program.
	var points := [Vector3(1.159,3.579,1.783),Vector3(1.544,3.612,2.18),
		Vector3(1.883,3.252,2.463),Vector3(2.177,2.912,2.425),Vector3(2.589,2.949,2.229),
		Vector3(2.791,3.209,2.024),Vector3(2.644,3.489,1.931),
		Vector3(2.389,3.446,1.982),Vector3(2.36,3.273,2.01)]
	var mirror := Vector3(s,1,1)
	var base := 612 if s>0 else 615
	for i in points.size()-1:
		_joint(base+(0 if i<1 else (1 if i<3 else 2)),0.13)
		_bar(points[i]*mirror,points[i+1]*mirror,0.178-i*0.01,GILT if i>2 else BEAK)

func _hammer(s: int) -> void:
	var j := 630 if s>0 else 631
	var center := Vector3(s*3.622,2.841,0.146)
	_joint(j)
	block(center,Vector3(1.745,1.721,1.557),COAL,0.331)
	for dir in [-1,1]:
		var p: Vector3 = center+Vector3.BACK*dir*0.709
		block(p,Vector3(1.851,1.821,0.327),METAL,0.351)
		block(p+Vector3.BACK*dir*0.156,Vector3(1.584,1.561,0.117),CINDER,0.33)
		for h in [-1,1]:
			block(p+Vector3(s*0.711,h*0.678,0.061),Vector3(0.216,0.578,0.442),BRASS,
				0.054,Vector3(0,0,s*h*PI/4))
		block(center+Vector3.RIGHT*dir*0.818,Vector3(0.189,0.642,0.718),BRASS,0.098,
			Vector3(PI/4,0,0))
		_inlay(center+Vector3.RIGHT*dir*0.939,Basis(Vector3.UP,PI*0.5*dir),1.727,FURNACE)
	wheel(center+Vector3.UP*0.947,0.43,0.224,COPPER,TOP)
	wheel(center+Vector3.UP*1.041,0.269,0.132,BEAK,TOP)
	collar(center+Vector3.UP*1.028,0.471,0.331,0.179,COAL,TOP,6)
	collar(center+Vector3.UP*1.121,0.487,0.323,0.079,GILT,TOP,6)
	_stud(center+Vector3.UP*1.12,0.172,0.071,FURNACE,TOP,6)
	wheel(center-Vector3.UP*0.944,0.372,0.242,BRASS,TOP)
	block(center+Vector3.BACK*0.926,Vector3(1.231,1.118,0.161),BLACK,0.145)
	for side in [-1,1]:
		var lintel := center+Vector3(0,side*0.536,1.021)
		tile(lintel,Vector3(1.144,0.128,0.096),COPPER)
		for x in [-1,1]:
			_stud(lintel+Vector3(x*0.491,0,0.047),0.074,0.069,GILT,Vector3.ZERO,6)
	_joint(j,1.51)
	for i in [-1,0,1]:
		block(center+Vector3(i*0.302,0,1.014),Vector3(0.191,0.759,0.111),EMBER,0.036)
		block(center+Vector3(i*0.302,0,1.073),Vector3(0.094,0.597,0.021),SUN,0.018)
	# Link centres follow the moving hammer and a fixed ring on the base.
	for i in 8:
		_joint(632+(0 if s>0 else 8)+i)
		var pivot := Vector3(1.856*s,0.797,-0.263)
		var q := float(i)/7.0
		var p := pivot.lerp(center-Vector3.UP*1.08,q)
		var face := Basis.from_euler(Vector3(0,PI/2 if i%2 else 0,0))
		_hoop(p,0.164,0.119,COPPER if i%3==0 else METAL,face,6)

func _celestial_bell() -> void:
	# Stored in its own coordinate frame. In the third phase it unfolds
	# above the horns, with a separately swinging incandescent clapper.
	_joint(650)
	for i in 5:
		var r := 2.013-0.198*i-0.15*int(i==4)
		var h := i*0.341
		wheel(Vector3(0,h,0),r,0.392,COAL if i%2 else CINDER,TOP,12)
		if i==0 or i==3:
			wheel(Vector3(0,h+0.154,0),r+0.046,0.102,BRASS,TOP,12)
			wheel(Vector3(0,h+0.206,0),r+0.062,0.052,GILT,TOP,12)
	for i in 6:
		var axis := Basis(Vector3.UP,i*TAU/6.0)
		var tilt := axis*Basis(Vector3.RIGHT,-0.513)
		var rib := axis*Vector3(0,0.678,1.652)
		block(rib,Vector3(0.276,1.742,0.193),COPPER,0.054,tilt.get_euler())
		_inlay(rib-tilt.y*0.487+tilt.z*0.135,tilt,1.475,BLOOD)
		_joint(650,1.22)
		block(rib+tilt.z*0.107+tilt.y*0.145,Vector3(0.116,0.694,0.079),SUN,0.021,tilt.get_euler())
		_joint(650)
	_hoop(Vector3(0,1.611,0),0.426,0.23,BEAK)
	_joint(650,1.073)
	wheel(Vector3(0,-0.196,0),1.806,0.075,EMBER,TOP,12)
	_joint(651)
	wheel(Vector3(0,-0.413,0),0.169,0.596,COPPER,TOP)
	_joint(651,1.857)
	_box(0,-0.762,0,0.481,0.481,0.481,GILT,0.117,Vector3(0.163,0.52,PI*0.25))

func _peacock() -> void:
	_pad()
	_plumage()
	_neck()
	for s in [-1,1]:
		_wing(s)
	for i in range(-3,4):
		_eye_feather(i)
	_aureole()

func _pad() -> void:
	_joint(660)
	wheel(Vector3(0,0.528,0),1.426,0.387,DEEP,TOP,12)
	wheel(Vector3(0,0.632,0),1.631,0.158,BRASS,TOP,12)
	wheel(Vector3(0,0.74,0),1.456,0.112,ENAMEL,TOP,12)
	wheel(Vector3(0,0.289,0),0.968,0.202,GOLD,TOP,12)
	_joint(660,1.084)
	wheel(Vector3(0,0.182,0),0.696,0.167,JADE,TOP,12)
	wheel(Vector3(0,0.864,0),0.635,0.227,SUN,TOP,12)
	for i in 10:
		var frame := Basis(Vector3.UP,(i+0.5)*TAU/10)
		var rise := frame*Basis(Vector3.RIGHT,1.187)
		var bud := frame*Vector3(0,0.683,1.468)
		_joint(661)
		_leaf(bud,rise,1.413,1.712,0.257,GOLD)
		_leaf(bud-rise.z*0.116,rise,1.326,1.603,0.103,DEEP)
		_leaf(bud-rise.z*0.174+rise.y*0.029,rise,1.116,1.454,0.059,ENAMEL)
		_leaf(bud-rise.z*0.214+rise.y*0.38,rise,0.502,0.533,0.039,KING)
		_joint(662+i%2)
		var angle := frame*Basis(Vector3.RIGHT,0.716)
		var point := frame*Vector3(0,1.288,1.139)
		_leaf(point,angle,1.133,1.671,0.224,PEONY)
		_leaf(point+angle.z*0.111,angle,1.083,1.611,0.108,LILY)
		_leaf(point+angle.z*0.166+angle.y*0.231,angle,0.779,1.097,0.061,TIPS)
		_leaf(point+angle.z*0.217-angle.y*0.093,angle,0.188,0.651,0.039,GILT)

func _plumage() -> void:
	_joint(665)
	_box(0,2.064,0.095,1.557,1.631,1.496,DEEP,0.501)
	_box(0,2.291,0.153,1.507,1.457,1.417,SNOW,0.444)
	_box(0,2.023,-0.471,1.283,1.102,1.379,ENAMEL,0.329)
	for s in [-1,1]:
		_joint(665)
		var frame := Basis.from_euler(Vector3(0.03,s*0.422,-0.519*s))
		var p := Vector3(0.506*s,2.158,0.591)
		_leaf(p,frame,0.834,1.836,0.342,BRASS)
		_leaf(p+frame.z*0.159,frame,0.74,1.707,0.178,KING)
		_leaf(p+frame.z*0.227-frame.y*0.105,frame,0.636,1.517,0.107,ENAMEL)
		_leaf(p+frame.z*0.294+frame.y*0.157,frame,0.479,1.049,0.081,SNOW)
		_joint(666)
		var ankle := Vector3(s*0.473,1.243,0.098)
		_bar(Vector3(s*0.471,1.828,0.44),ankle,0.319,TIPS)
		_bar(ankle,Vector3(s*0.557,0.981,0.365),0.187,BRASS)
		for t in [-1,0,1]:
			_bar(Vector3(s*0.557,0.941,0.365),Vector3(s*0.569+t*0.26,0.846,0.864),0.127,BEAK)
	_joint(665)
	_leaf(Vector3(0,2.197,0.867),Basis.IDENTITY,0.881,2.214,0.242,BRASS)
	_leaf(Vector3(0,2.197,0.966),Basis.IDENTITY,0.764,1.989,0.186,GILT)
	_leaf(Vector3(0,2.197,1.029),Basis.IDENTITY,0.692,1.84,0.164,DEEP)
	_joint(665,0.98)
	_leaf(Vector3(0,2.261,1.148),Basis.IDENTITY,0.471,1.271,0.135,KING)
	_joint(665,1.847)
	_leaf(Vector3(0,2.383,1.222),Basis.IDENTITY,0.277,0.739,0.083,TIPS)

func _neck() -> void:
	# Cross the neck behind the beak. Distributed joints keep the S visible
	# from the arena camera as the head dips to scatter the seed volley.
	var path := [Vector3(0,2.704,0.328),Vector3(0.142,3.034,0.441),
		Vector3(0.057,3.356,0.358),Vector3(-0.194,3.691,0.254),
		Vector3(-0.21,4.014,0.311),Vector3(-0.086,4.213,0.613),Vector3(0,4.256,0.929)]
	for i in path.size()-1:
		var r := 0.489-0.031*i
		_joint(668+i)
		var a: Vector3 = path[i]
		var b: Vector3 = path[i+1]
		_bar(a,b,r,TIPS)
		wheel(b,r*0.587,r*0.903,SNOW,TOP)
		if i in [0,4]:
			wheel(b,r*0.667,0.121,BEAK,TOP)
			wheel(b+Vector3.UP*0.038,r*0.693,0.036,GILT,TOP)
	_joint(674)
	_box(0,4.363,1.127,0.932,0.917,1.168,DEEP,0.28)
	_box(0,4.453,1.179,0.861,0.684,1.16,COAL,0.212)
	_box(0,4.469,0.734,0.807,0.803,0.63,ENAMEL,0.238)
	_box(0,4.778,1.269,0.338,0.24,0.873,GILT,0.067)
	_box(0,4.751,1.688,0.224,0.336,0.118,JADE,0.038,Vector3(0,0,0.641))
	for s in [-1,1]:
		_joint(674)
		var angle := Vector3(0,s*0.418,0.477*s)
		_box(s*0.301,4.466,1.653,0.579,0.312,0.197,BLACK,0.071,angle)
		_box(s*0.369,4.623,1.608,0.747,0.127,0.259,BEAK,0.044,angle)
		_joint(674,2.579)
		_box(s*0.309,4.454,1.748,0.398,0.144,0.065,HOT,0.069,angle)
		_joint(674)
		_leaf(Vector3(0.549*s,4.518,0.889),
			Basis.from_euler(Vector3(-0.731,s*0.427,-s*0.724)),0.418,1.264,0.194,ENAMEL)
		_box(s*0.449,4.356,1.049,0.183,0.473,0.438,BRASS,0.077,Vector3(0.786,0,0))
		wheel(Vector3(s*0.556,4.356,1.049),0.171,0.126,PEONY,SIDE)
	_box(0,4.331,1.824,0.421,0.291,0.511,COPPER,0.093,Vector3(0.288,0,0))
	_box(0,4.301,1.986,0.321,0.221,0.519,BEAK,0.081,Vector3(0.389,0,0))
	_box(0,4.172,2.189,0.193,0.174,0.359,GILT,0.078,Vector3(0.439,0,0))
	_joint(675)
	_box(0,4.113,1.899,0.311,0.142,0.669,GOLD,0.059,Vector3(0.276,0,0))
	for s in [-1,0,1]:
		_joint(677+s)
		var a := Vector3(s*0.108,4.724,1.074)
		var b := Vector3(s*0.462,5.44-0.185*absf(s),0.597)
		_bar(a,b,0.086,GOLD)
		var node := Basis.from_euler(Vector3(-0.45,0,-s*0.387))
		_leaf(b,node,0.249,0.43,0.178,GILT)
		_joint(677+s,1.212)
		_leaf(b+node.z*0.093,node,0.156,0.263,0.075,JADE)

func _eye_feather(index: int) -> void:
	# Seven feathers share one hinge origin and different rest heights.
	var j := 683+index
	var h := 4.355-absf(index)*0.257
	var hub := Vector3(0,1.544,-0.746)
	var tilt := Basis(Vector3.BACK,-index*0.427)
	var axis := Basis(Vector3.RIGHT,-0.361)*tilt
	var center := hub+axis.y*h*0.493
	_joint(j)
	_leaf(center,axis,1.693,h,0.276,BRASS)
	_leaf(center+axis.z*0.098,axis,1.624,h*0.978,0.209,DEEP)
	_leaf(center+axis.z*0.166,axis,1.528,h*0.933,0.167,ENAMEL)
	_leaf(center+axis.z*0.247+axis.y*h*0.056,axis,1.317,h*0.797,0.063,KING)
	_leaf(center+axis.z*0.28+axis.y*h*0.033,axis,1.096,h*0.761,0.058,ENAMEL)
	for s in [-1,1]:
		var rib := center+axis.z*0.297
		var top: Vector3 = rib+axis.x*s*0.498+axis.y*(h*0.139)
		_strand(rib-axis.y*h*0.271,top,rib+axis.y*h*0.313,0.061,GILT)
		_leaf(rib+axis.x*s*0.423-axis.y*0.167,axis*Basis(Vector3.BACK,-s*0.449),
			0.096,1.042,0.037,SEA)
		for k in 3:
			var barb := rib+axis*Vector3(s*(0.119+0.048*k),-0.598+0.237*k,0.033)
			tile(barb,Vector3(0.296+0.061*k,0.061,0.049),GILT if k==0 else DEEP,
				(axis*Basis(Vector3.BACK,s*0.516)).get_euler())
	var spot := center+axis.z*0.344+axis.y*h*0.195
	_leaf(spot,axis,0.989,1.591,0.154,BEAK)
	_leaf(spot+axis.z*0.061,axis,0.873,1.432,0.124,DEEP)
	_leaf(spot+axis.z*0.133,axis,0.697,1.279,0.108,TEAL)
	_joint(j,1.119)
	_leaf(spot+axis.z*0.189,axis,0.489,0.857,0.091,JADE)
	_joint(j,2.026)
	_leaf(spot+axis.z*0.24-axis.y*0.013,axis,0.279,0.497,0.056,GLAZE)
	_joint(j)
	_leaf(spot+axis.z*0.276-axis.y*0.016,axis,0.158,0.376,0.063,DEEP)
	_stud(spot+axis*Vector3(-0.054,0.092,0.315),0.059,0.053,IVORY,axis.get_euler(),6)

func _wing(s: int) -> void:
	var j := 690 if s>0 else 697
	var pivot := Vector3(0.621*s,2.59,0.354)
	var wrist := Vector3(1.493*s,2.961,0.241)
	_joint(j)
	_strand(pivot,pivot+Vector3(s*0.447,-0.106,0),wrist,0.291,TIPS)
	wheel(wrist,0.324,0.457,BRASS)
	wheel(wrist+Vector3.BACK*0.232,0.243,0.123,GILT)
	wheel(wrist+Vector3.BACK*0.309,0.153,0.066,PEONY)
	for i in 5:
		_joint(j+1+i)
		var axis := Basis.from_euler(Vector3(-0.141+0.081*i,s*0.086,-s*(1.238+i*0.361)))
		var length := 1.924-i*0.157
		var point := wrist+axis.y*length*0.478-axis.z*0.044*i
		_leaf(point,axis,0.663,length,0.188,PEONY)
		_leaf(point+axis.z*0.102,axis,0.581,length*0.979,0.096,BLOSSOM)
		_leaf(point+axis.z*0.155+axis.y*length*0.112,axis,0.441,length*0.744,0.063,LILY)
		_leaf(point+axis.z*0.183+axis.y*length*0.208,axis,0.271,length*0.513,0.057,TIPS)
		_leaf(point+axis.z*0.181-axis.y*length*0.157,axis,0.096,length*0.518,0.039,GILT)
	_joint(j+6)
	_bar(wrist,wrist+Vector3.DOWN*0.869,0.059,BRASS)
	var end := wrist+Vector3.DOWN*0.941
	wheel(end,0.165,0.183,GOLD,TOP)
	_leaf(end+Vector3.DOWN*0.249,Basis.IDENTITY,0.217,0.507,0.183,KING)
	for i in [-1,1]:
		_box(end.x+0.129*i,end.y-0.386,end.z,0.049,0.518,0.067,GILT)

func _aureole() -> void:
	_joint(704)
	_hoop(Vector3.ZERO,4.284,0.064,BEAK,Basis.IDENTITY,48)
	for i in 18:
		var j := 705+i%3
		_joint(j)
		var axis := Basis(Vector3.BACK,i*TAU/18.0)
		var point := axis.y*4.284
		_leaf(point,axis,0.437,0.986,0.191,GOLD)
		_leaf(point+axis.z*0.094,axis,0.396,0.914,0.141,PEONY)
		_joint(j,0.69)
		_leaf(point+axis.z*0.181,axis,0.263,0.734,0.073,BLOSSOM)
		_leaf(point+axis.z*0.229,axis,0.128,0.445,0.041,TIPS)
		_joint(704,1.206)
		wheel(Basis(Vector3.BACK,(i+0.5)*TAU/18.0).y*4.284,0.091,0.155,SUN)
