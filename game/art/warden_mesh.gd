extends "coast_mesh.gd"
## Parade champions 400–539. Units share the established eye slit and brass
## heart, with one recognizable moving prop even in silhouette.
const SCROLL := Color("1e9793")
const TEAL := Color("054e61")
const CINDER := Color("332536")
const FURNACE := Color("650f1d")
const METAL := Color("574158")
const BLOSSOM := Color("ff6594")
const PEONY := Color("ca2663")
const RAIL := Color("123c9e")
const ORBIT := Color("5d3197")
const BOREAL := Color("3970cd")
const AZURE := Color("63f4f0")

func build(kind: int) -> ArrayMesh:
	if kind<K.BARGE: return super.build(kind)
	match kind:
		K.BARGE: _barge()
		K.BULL: _buffalo()
		K.WEAVER: _weaver()
		K.STAG: _stag()
		K.ENGINE: _express()
		K.ORRERY: _orrery()
		K.MASK: _puppet()
	surface.index()
	return surface.commit()

func _bar(a: Vector3,b: Vector3,width: float,paint: Color,thick := -1.0) -> void:
	var rot := Basis(Quaternion(Vector3.BACK,a.direction_to(b)))
	block(a.lerp(b,0.5),Vector3(width,thick if thick>0 else width,a.distance_to(b)+width*0.223),
		paint,width*0.117,rot.get_euler(),minf(0.021,width*0.071))

func _strand(a: Vector3,b: Vector3,c: Vector3,width: float,paint: Color) -> void:
	_bar(a,b,width,paint)
	_bar(b,c,width*0.76,paint)

func _hoop(center: Vector3,r: float,tube: float,paint: Color,axes := Basis.IDENTITY,count := 20) -> void:
	for i in count:
		var frame := axes*Basis(Vector3.BACK,TAU*i/count)
		block(center+frame.y*r,Vector3(2.0*r*tan(PI/count)+tube*0.137,tube,tube),paint,
			tube*0.11,frame.get_euler(),minf(0.013,tube*0.091))

func _knot(p: Vector3,size := 1.0) -> void:
	wheel(p,0.112*size,0.143*size,GOLD,TOP)
	for i in [-1,0,1]:
		_box(p.x+i*0.058*size,p.y-0.194*size,p.z,0.061*size,0.259*size,0.086*size,
			SHELL if i else LACQUER,0.01,Vector3(0,0,0.186*i))

func _barge() -> void:
	_joint(400)
	_box(0,1.586,0.038,1.892,1.397,3.047,BLOOD,0.472)
	_box(0,1.917,0.011,1.941,0.834,3.18,LACQUER,0.312)
	_box(0,1.184,0.224,1.847,0.634,2.92,IVORY,0.223)
	_box(0,1.277,1.507,1.568,0.438,0.574,BONE,0.139)
	_box(0,1.794,1.373,1.774,0.854,0.806,SHELL,0.319)
	_box(0,1.338,1.739,1.462,0.273,0.187,IVORY,0.095)
	_visor(400,1.636,1.756,1.443,LACQUER,0.133)
	_box(0,2.162,1.206,1.372,0.224,0.617,SHELL,0.084)
	_box(0,2.217,1.275,0.347,0.114,0.367,GILT,0.024,Vector3(0,PI/4,0))
	_box(0,2.287,1.275,0.207,0.071,0.222,TEAL,0.02,Vector3(0,PI/4,0))
	for s in [-1,1]:
		_joint(400)
		# Rope guards flank the jade seal on the raised bow.
		for k in 3:
			tile(Vector3(s*(0.228+0.143*k),2.302,1.301),Vector3(0.091,0.326-0.053*k,0.119),
				BURNISHED if k!=1 else GILDING,Vector3(-PI/2,s*0.468,0))
		_box(s*0.319,2.059,1.681,0.519,0.131,0.21,SCROLL,0.047,Vector3(0,0,s*0.288))
		_box(s*0.618,2.151,1.681,0.191,0.24,0.217,SCROLL,0.055)
		_box(s*0.598,2.159,1.796,0.089,0.089,0.056,TEAL)
		_box(s*0.881,1.563,1.307,0.149,0.328,0.451,GILT,0.061)
		_box(s*0.956,1.573,1.312,0.105,0.191,0.242,TEAL,0.039)
		_box(s*1.039,1.683,0.111,0.674,0.28,0.382,BRASS)
		for i in 3:
			_box(s*0.64,1.266,0.637+0.19*i,0.12,0.218,0.112,APRICOT)
		_joint(401 if s>0 else 402)
		var tilt := Vector3(0,-s*0.28,-s*0.219)
		_box(s*1.112,0.963,1.399,0.919,0.153,0.717,SCROLL,0.044,tilt)
		_box(s*1.445,0.881,1.671,0.736,0.147,0.641,TEAL,0.039,tilt)
		_box(s*1.626,0.842,1.73,0.457,0.161,0.609,SHELL,0.036,tilt)
		_box(s*1.606,0.937,1.781,0.107,0.038,0.312,GILT,0.014,tilt)
		_box(s*1.523,0.96,1.947,0.248,0.048,0.091,GILT,0.012,tilt)
		var j := 403 if s>0 else 404
		_joint(j)
		var x: float = s*1.394
		wheel(Vector3(x,1.634,0.429),0.447,1.972,CINDER,Vector3.ZERO,10)
		wheel(Vector3(x,1.634,0.319),0.464,1.326,BLOOD,Vector3.ZERO,10)
		for z in [-0.417,0.037,0.784,1.256]:
			wheel(Vector3(x,1.634,z),0.493,0.129,BRASS,Vector3.ZERO,10)
			wheel(Vector3(x,1.634,z+0.062),0.492,0.041,GILT,Vector3.ZERO,10)
		_hoop(Vector3(x,1.634,1.398),0.424,0.126,GOLD,Basis.IDENTITY,10)
		_hoop(Vector3(x,1.634,1.441),0.294,0.075,TARNISH,Basis.IDENTITY,10)
		_joint(j,1.183)
		wheel(Vector3(x,1.634,1.433),0.166,0.105,EMBER)
		_joint(j,1.9)
		wheel(Vector3(x,1.634,1.492),0.09,0.042,GILT)
	_joint(405)
	_box(0,1.584,-1.736,1.329,0.834,0.766,SCROLL,0.293,Vector3(0.229,0,0))
	_box(0,1.883,-2.139,0.803,0.756,0.832,LACQUER,0.146,Vector3(0.66,0,0))
	_box(0,2.191,-2.468,0.529,0.627,0.771,POLAR,0.115,Vector3(0.78,0,0))
	for s in [-1,1]:
		_joint(406 if s>0 else 407)
		var tilt := Vector3(0,-0.157*s,0.531*s)
		_box(s*0.476,2.61,-2.734,1.066,0.524,0.334,POLAR,0.152,tilt)
		_box(s*0.954,2.928,-2.701,0.563,0.435,0.299,INLET,0.137,tilt)
		_box(s*1.191,3.134,-2.668,0.225,0.327,0.212,SCROLL,0.069,tilt)
		_box(s*0.636,2.692,-2.514,0.766,0.096,0.046,GILT,0.013,tilt)
		_box(s*0.678,2.606,-2.493,0.098,0.163,0.052,GILT)
	_joint(408)
	_knot(Vector3(0,1.103,1.656))
	_joint(409)
	_box(0,2.344,-0.18,1.506,0.183,1.72,TARNISH)
	_box(0,2.448,-0.18,1.579,0.068,1.793,GILT)
	_box(0,2.756,-0.18,0.826,0.559,0.933,TEAL)
	_joint(409,0.779)
	_box(0,2.771,-0.18,0.865,0.34,0.963,APRICOT)
	_joint(409)
	for s in [-1,1]:
		for u in [-1,1]:
			_box(s*0.62,3.151,-0.18+u*0.608,0.192,0.143,0.16,SCROLL,0.052,Vector3(u*-0.254,0,s*0.507))
			_box(s*0.725,3.242,-0.18+u*0.63,0.117,0.156,0.122,GILT,0.046)
		_box(s*0.549,2.599,-0.18,0.057,0.075,1.631,BRASS)
		_box(0,2.59,-0.18+s*0.799,1.475,0.072,0.071,BRASS)
		_box(s*0.444,2.726,-0.18,0.079,0.52,0.113,BLOOD)
		_box(0,2.726,-0.18+s*0.476,0.117,0.52,0.079,BLOOD)
		for u in [-1,1]:
			_box(s*0.409,2.736,-0.18+u*0.449,0.108,0.531,0.111,SHELL)
	for i in 3:
		_box(0,3.035+i*0.121,-0.18,1.246-0.292*i,0.157,1.326-0.291*i,TEAL if i!=1 else SCROLL,0.048)
	wheel(Vector3(0,3.391,-0.18),0.174,0.187,GOLD,TOP)
	for i in 4:
		var p := Vector3(0.667*(1-2*(i%2)),2.817,-0.18+0.783*(1-2*(i/2)))
		_joint(410+i)
		_box(p.x,2.617,p.z,0.069,0.385,0.069,BRASS)
		wheel(p,0.193,0.41,TARNISH,TOP)
		_joint(410+i,1.09)
		wheel(p,0.203,0.284,APRICOT,TOP)
		_joint(410+i)
		wheel(p+Vector3.UP*0.223,0.118,0.065,GILT,TOP)

func _buffalo() -> void:
	_joint(420)
	_box(0,1.363,-0.16,1.651,1.506,2.163,CINDER,0.339)
	_box(0,1.417,-0.138,1.762,1.468,0.784,FURNACE,0.276)
	_box(0,1.451,-0.117,1.821,1.471,0.193,BRASS,0.287)
	_box(0,1.689,-0.974,1.587,1.011,0.812,METAL,0.181)
	_box(0,2.099,-0.578,1.174,0.253,1.281,TARNISH,0.106)
	for i in range(-2,3):
		var slot := Vector3(0.166*i,2.233,-0.703)
		tile(slot,Vector3(0.146,0.646,0.087),GUN,TOP)
		_joint(420,1.14)
		tile(slot+Vector3.UP*0.046,Vector3(0.073,0.499,0.047),EMBER,TOP)
		_joint(420)
	for s in [-1,1]:
		_joint(420)
		_box(s*0.512,1.854,0.051,0.237,0.62,1.582,BLOOD,0.112,Vector3(0,0,s*0.497))
		_box(s*0.536,2.143,-0.126,0.261,0.127,0.374,SHELL,0.043)
		for i in 3:
			_box(s*0.866,1.282,-0.58-i*0.217,0.117,0.498,0.149,GUN,0.044,Vector3(-0.22,0,0))
			_joint(420,0.937)
			_box(s*0.935,1.305,-0.58-i*0.217,0.028,0.289,0.071,EMBER,0.018,Vector3(-0.22,0,0))
			_joint(420)
		_joint(423 if s>0 else 424)
		_box(s*0.837,1.04,-0.88,0.721,0.933,0.735,CINDER,0.153,Vector3(0.15,0,0))
		_box(s*0.846,1.301,-0.949,0.783,0.482,0.823,BLOOD,0.127,Vector3(0.21,0,0))
		_box(s*0.936,0.609,-0.981,0.504,0.688,0.534,FURNACE,0.096,Vector3(-0.222,0,0))
		_box(s*0.936,0.374,-0.92,0.588,0.157,0.638,BRASS,0.036)
		_box(s*0.936,0.186,-0.849,0.635,0.374,0.718,GUN,0.098)
		for u in [-1,1]:
			_box(s*0.936+u*0.141,0.129,-0.479,0.23,0.267,0.189,GOLD,0.055)
		var j := 421 if s>0 else 422
		_joint(j)
		_box(s*1.129,1.404,0.631,0.792,0.972,0.982,METAL,0.239)
		wheel(Vector3(s*1.417,1.391,0.631),0.378,0.296,TARNISH,SIDE)
		wheel(Vector3(s*1.58,1.391,0.631),0.212,0.175,GILT,SIDE)
		_box(s*1.22,0.943,0.947,0.478,0.841,0.526,GUN,0.067,Vector3(-0.745,0,0))
		var axis := Vector3(0.655,0,0)
		wheel(Vector3(s*1.274,0.823,1.037),0.528,0.814,LACQUER,axis,10)
		wheel(Vector3(s*1.274,1.021,0.78),0.574,0.141,BRASS,axis,10)
		wheel(Vector3(s*1.274,0.653,1.273),0.578,0.166,TARNISH,axis,10)
		wheel(Vector3(s*1.274,0.592,1.354),0.554,0.071,GOLD,axis,10)
		for i in 3:
			_box(s*(1.027+0.257*i),0.466,1.463,0.247,0.611,0.479,CINDER,0.09,axis)
			_box(s*(1.027+0.257*i),0.187,1.516,0.226,0.367,0.291,METAL if i==1 else BRASS,0.06,Vector3(0.194,0,0))
		_joint(j,1.24)
		_box(s*1.762,0.839,1.028,0.067,0.141,0.427,EMBER,0.018,axis)
	_joint(425)
	_box(0,1.48,1.106,1.563,1.04,1.01,BLACKBERRY,0.213)
	_box(0,1.838,1.084,1.605,0.669,0.912,CINDER,0.177)
	_box(0,2.124,1.092,0.588,0.146,0.756,METAL,0.051)
	_visor(425,1.542,1.619,1.297,METAL,0.163)
	_box(0,1.172,1.684,0.934,0.476,0.456,METAL,0.107)
	_box(0,1.183,1.881,0.798,0.231,0.157,CINDER,0.059)
	for s in [-1,1]:
		_box(s*0.238,1.197,1.959,0.142,0.127,0.032,BLACK,0.022)
	_hoop(Vector3(0,1.086,1.949),0.215,0.092,GOLD,Basis.IDENTITY,8)
	for s in [-1,1]:
		_joint(425)
		_box(s*0.797,1.74,0.948,0.419,0.231,0.352,PLUM,0.088,Vector3(-0.418,0,s*0.324))
		wheel(Vector3(s*0.679,1.889,1.269),0.257,0.269,BRASS,SIDE)
		var joints := [Vector3(0.688,1.905,1.289),Vector3(1.078,1.952,1.411),
			Vector3(1.378,2.151,1.471),Vector3(1.393,2.462,1.388),Vector3(1.194,2.741,1.216),
			Vector3(1.089,2.832,0.972)]
		for i in joints.size()-1:
			_joint(425,0.5+i*0.124)
			var flip := Vector3(s,1,1)
			var a: Vector3 = joints[i]*flip
			var b: Vector3 = joints[i+1]*flip
			var width := 0.436-i*0.069
			_bar(a,b,width,APRICOT if i<3 else EMBER)
			_box(b.x,b.y,b.z,width*0.861,width*0.86,width*0.927,GOLD if i<3 else ORANGE,0.046)
	_joint(426)
	_knot(Vector3(0,0.841,1.949),1.24)
	_joint(427)
	_box(0,2.462,-0.637,0.759,0.688,0.741,CINDER,0.106)
	_box(0,2.766,-0.637,0.939,0.181,0.873,BRASS,0.054)
	_box(0,2.883,-0.637,0.873,0.099,0.836,METAL,0.066)
	_joint(427,1.547)
	_box(0,2.489,-0.637,0.326,0.339,0.763,EMBER,0.044)
	_box(0,2.507,-0.637,0.78,0.237,0.762,EMBER,0.112)
	_box(0,2.93,-0.637,0.555,0.033,0.567,EMBER,0.013)
	_joint(428)
	_bar(Vector3(0,1.699,-1.246),Vector3(0,1.319,-1.811),0.135,BRASS)
	_knot(Vector3(0,1.31,-1.817),1.548)

func _floret(p: Vector3,r: float,axis: Basis,tint: Color) -> void:
	for i in 5:
		var frame := axis*Basis(Vector3.BACK,TAU*i/5.0)
		block(p+frame.y*0.57*r,Vector3(r*0.63,r*0.784,r*0.288),tint,r*0.183,frame.get_euler(),0.014)
	wheel(p+axis.z*r*0.113,0.248*r,0.287*r,GILT,axis.get_euler(),6)

func _weaver() -> void:
	_joint(440)
	_box(0,1.096,-0.38,1.681,1.026,2.341,LEAF,0.374)
	_box(0,1.364,-0.137,1.786,0.451,1.828,REED,0.19)
	_box(0,1.51,-0.015,1.777,0.273,0.776,TARNISH,0.071)
	_joint(441)
	_box(0,1.193,1.122,1.463,0.93,1.079,LEAF,0.252)
	_box(0,1.438,1.229,1.391,0.597,0.977,REED,0.161)
	_box(0,1.669,1.079,1.24,0.208,0.739,SCROLL,0.094)
	_floret(Vector3(0,1.799,1.218),0.252,Basis(Vector3.RIGHT,-1.392),GOLD)
	_visor(441,1.23,1.681,1.205,BRASS,0.134)
	_box(0,1.499,1.727,0.317,0.273,0.139,GILT,0.053,Vector3(0,0,PI/4))
	_box(0,1.515,1.805,0.169,0.16,0.034,TEAL,0.037,Vector3(0,0,PI/4))
	for s in [-1,1]:
		_box(s*0.424,0.907,1.617,0.149,0.354,0.222,IVORY,0.046,Vector3(-0.177,0,-s*0.244))
		_box(s*0.772,1.195,1.214,0.163,0.43,0.49,BRASS,0.06)
		var cap := Vector3(s*0.859,1.195,1.214)
		var face := Vector3(0,s*PI/2,0)
		_stud(cap,0.193,0.081,CLOISONNE,face)
		_floret(cap+Vector3.RIGHT*0.062*s,0.124,Basis.from_euler(face),GILDING)
	_joint(442)
	_knot(Vector3(0,0.871,1.702),1.181)
	_joint(443)
	var crown := Vector3(0,1.976,-1.046)
	var rose := Color("8c205c")
	for i in 6:
		var height := -0.624+i*0.296
		wheel(crown+Vector3.UP*height,0.966*sqrt(1.0-height*height),0.356,rose if i<4 else PEONY,TOP,12)
	for j in 3:
		var count: int = [9,8,5][j]
		var tilt: float = [-0.054,0.512,1.021][j]
		for i in count:
			var a := TAU*(i+0.41*j)/count
			var rot := Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,-tilt)*Basis(Vector3.BACK,0.374*i)
			var at := crown+rot.z*1.061
			_floret(at,0.421-0.029*j,rot,[BLOSSOM,Color("ff9eb6"),PEONY,Color("eb3a91")][(i+2*j)%4])
	_floret(crown+Vector3.UP*1.109,0.39,Basis(Vector3.RIGHT,-PI*0.5),BLOSSOM)
	for s in [-1,1]:
		_joint(443)
		_box(s*0.987,1.974,-1.476,0.626,0.172,1.436,REED,0.064,Vector3(0.781,-s*0.672,0.273*s))
		_box(s*1.114,2.141,-1.578,0.553,0.142,1.249,LIME,0.05,Vector3(0.977,-s*0.694,0.24*s))
		_joint(440)
		_box(s*0.704,1.708,0.419,0.128,0.837,0.146,TARNISH,0.021,Vector3(0.266,0,0))
		_joint(444)
		wheel(Vector3(s*0.792,2.093,0.561),0.42,0.146,BRASS,SIDE,10)
		wheel(Vector3(s*0.854,2.093,0.561),0.312,0.128,TEAL,SIDE,10)
		wheel(Vector3(s*0.946,2.093,0.561),0.173,0.124,GILT,SIDE)
	for i in 11:
		wheel(Vector3((i-5)*0.127,2.093,0.561),0.334,0.141,IVORY if i%3 else BONE,SIDE,10)
	for s in [-1,1]:
		for i in 4:
			var j := (445 if s>0 else 449)+i
			_joint(j)
			var z := 0.783-0.565*i
			var start := Vector3(0.663*s,1.147,z)
			var knee := Vector3(s*(1.317+0.302*sin(i*PI/3.0)),1.701-0.131*i,z*1.431)
			var elbow := Vector3(s*(1.786+0.255*sin(i*PI/3.0)),0.826,z*1.721)
			var foot := Vector3(s*(1.94+0.261*sin(i*PI/3.0)),0.038,z*1.832)
			if i==0:
				elbow = Vector3(1.378*s,1.047,1.707)
				foot = Vector3(1.192*s,0.89,2.014)
			_bar(start,knee,0.296,LEAF)
			_bar(knee,elbow,0.228,REED)
			_bar(elbow,foot,0.187,TEAL)
			for hinge: Vector3 in [knee,elbow]:
				_box(hinge.x,hinge.y,hinge.z,0.312,0.281,0.286,BRASS,0.055)
				_box(hinge.x,hinge.y+0.143,hinge.z,0.233,0.064,0.193,GILT,0.023)
			if i==0:
				wheel(foot,0.209,0.253,BRASS)
				_joint(j,0.227)
				_bar(foot,Vector3(s*0.971,0.681,2.993),0.138,GOLD)
				_bar(Vector3(s*0.971,0.681,2.993),Vector3(s*0.842,0.739,3.042),0.096,GILT)
			else:
				_box(foot.x,0.112,foot.z,0.225,0.222,0.247,BRASS,0.058)

func _stag() -> void:
	_joint(460)
	_box(0,1.382,-0.148,1.098,0.994,2.196,INLET,0.247)
	_box(0,1.662,-0.148,1.147,0.523,1.727,POLAR,0.158)
	_box(0,1.749,-0.269,1.193,0.483,0.57,BRASS,0.116)
	_box(0,1.892,-0.269,1.088,0.24,0.614,BOREAL,0.053)
	_box(0,2.032,-0.269,0.289,0.084,0.314,GILT,0.026,Vector3(0,PI/4,0))
	_box(0,1.865,0.844,0.932,1.32,0.896,BOREAL,0.219,Vector3(0.422,0,0))
	for s in [-1,1]:
		for i in 3:
			_box(s*(0.186+i*0.033),1.468+i*0.251,1.131+i*0.117,0.437,0.354,0.324,
				IVORY if i==0 else FROST,0.091,Vector3(0.325,s*0.359,s*0.563))
		_box(s*0.576,1.674,-0.169,0.071,0.124,0.772,GOLD,0.024)
		_box(s*0.583,1.521,0.161,0.089,0.406,0.096,GOLD,0.026)
		_box(s*0.587,1.348,-0.008,0.091,0.094,0.427,GOLD,0.025)
		_box(s*0.599,1.433,-0.258,0.109,0.233,0.093,GOLD,0.022)
		_box(s*0.589,1.499,-0.18,0.107,0.095,0.147,GOLD,0.019)
		_box(s*0.532,1.521,-0.68,0.16,0.66,0.487,GOLD,0.035,Vector3(-0.25,0,0))
		_box(s*0.534,1.556,-0.668,0.189,0.459,0.327,POLAR,0.027,Vector3(-0.25,0,0))
		_box(s*0.589,1.572,-0.664,0.136,0.203,0.124,GILT,0.023)
	for s in [-1,1]:
		for u in [-1,1]:
			var j := (461 if s>0 else 462)+(2 if u<0 else 0)
			var pin := Vector3(0.486*s,1.346,0.819*u)
			var mid := Vector3(0.622*s,0.737,1.015*u)
			var end := Vector3(0.656*s,0.219,0.986*u)
			_joint(j)
			_bar(pin,mid,0.373,POLAR)
			wheel(pin,0.338,0.357,BRASS,SIDE)
			wheel(pin+Vector3.RIGHT*0.18*s,0.272,0.111,INLET,SIDE)
			_joint(j,0.73)
			_floret(pin+Vector3.RIGHT*0.268*s,0.212,Basis(Vector3.UP,s*PI*0.5),ICE)
			_box(s*0.737,pin.y,pin.z,0.065,0.224,0.224,ICE,0.034,Vector3(0.781,0,0))
			_joint(j)
			_bar(mid,end,0.172,STEEL)
			_stud(mid,0.202,0.294,INLET,Vector3(0,s*PI/2,0))
			_stud(mid+Vector3.RIGHT*s*0.161,0.118,0.075,GILDING,Vector3(0,s*PI/2,0),6)
			for i in 3:
				wheel(mid.lerp(end,0.124+0.287*i),0.162,0.082,GILT if i==0 else PEARL,TOP)
			_box(end.x,end.y,end.z,0.331,0.255,0.372,BRASS,0.063)
			for toe in [-1,1]:
				_box(end.x+toe*0.092,0.093,end.z+0.043,0.162,0.187,0.383,INLET,0.041)
	_joint(465)
	_box(0,2.494,1.157,1.09,0.84,1.106,INLET,0.225)
	_box(0,2.714,1.307,0.964,0.47,0.946,BOREAL,0.151)
	_box(0,2.242,1.734,0.763,0.462,0.727,FROST,0.139)
	_box(0,2.269,2.064,0.511,0.193,0.229,INLET,0.057)
	_visor(465,2.527,1.756,0.982,FROST)
	_box(0,2.819,1.824,0.26,0.264,0.118,GOLD,0.024,Vector3(0,0,0.785))
	_box(0,2.951,1.384,0.103,0.069,0.86,GILT)
	for s in [-1,1]:
		_joint(465)
		_box(s*0.628,2.555,0.972,0.412,0.218,0.334,SNOW,0.07,Vector3(0,0,s*0.616))
		_box(s*0.681,2.596,1.118,0.262,0.121,0.074,INLET,0.031,Vector3(0,0,s*0.616))
		wheel(Vector3(s*0.363,2.941,1.193),0.184,0.176,BRASS,TOP)
		var j := 466 if s>0 else 467
		var mirror := Vector3(s,1,1)
		var a := mirror*Vector3(0.383,2.973,1.209)
		var b := mirror*Vector3(0.743,3.372,1.002)
		var c := mirror*Vector3(1.27,3.481,0.809)
		var d := mirror*Vector3(1.691,3.832,0.523)
		_joint(j,0.46)
		_bar(a,b,0.237,ICE)
		_bar(b,c,0.226,AZURE)
		_bar(c,d,0.186,ICE)
		_joint(j,0.914)
		_bar(d,d+Vector3(s*0.057,0.314,-0.159),0.142,FROST)
		_strand(b,mirror*Vector3(0.682,3.676,1.213),mirror*Vector3(0.881,3.872,1.249),0.128,AZURE)
		_strand(c,mirror*Vector3(1.19,3.862,0.832),mirror*Vector3(1.36,4.091,0.701),0.153,AZURE)
		_bar(d,d+Vector3(s*0.356,0.086,-0.323),0.121,ICE)
	_joint(468)
	_box(0,1.766,-1.404,0.436,0.606,0.547,FROST,0.143,Vector3(-0.679,0,0))
	_box(0,2.02,-1.628,0.279,0.327,0.396,WHITE,0.072,Vector3(-0.737,0,0))
	_joint(469)
	_knot(Vector3(0,1.379,1.283),1.342)

func _express() -> void:
	_joint(480)
	_box(0,0.653,-0.031,1.631,0.573,3.135,BLACKBERRY,0.139)
	_box(0,0.909,0.05,1.756,0.155,3.189,TARNISH,0.058)
	_box(0,0.989,0.05,1.758,0.072,3.181,GOLD,0.028)
	_box(0,1.123,0.033,1.68,0.295,3.033,INLET,0.067)
	_box(0,1.38,0.73,1.526,0.61,1.558,RAIL,0.127)
	_box(0,1.354,-0.834,1.54,0.716,1.51,RAIL,0.097)
	_box(0,1.669,-0.84,1.733,0.186,1.614,GILT,0.064)
	_box(0,1.753,-0.861,1.707,0.165,1.536,INLET,0.057)
	for s in [-1,1]:
		_joint(480)
		_box(s*0.818,1.391,-0.817,0.114,0.446,1.183,INK,0.033)
		_box(s*0.812,1.343,0.813,0.175,0.253,1.311,TARNISH,0.052)
		_joint(480,0.834)
		for i in 3:
			_box(s*0.884,1.382,-0.462-i*0.348,0.044,0.294,0.228,APRICOT,0.025)
			_box(s*0.905,1.359,1.204-i*0.327,0.078,0.103,0.215,APRICOT,0.019)
		for i in 3:
			var p := Vector3(0.837*s,0.417,0.981-i*0.967)
			_joint(481+i)
			wheel(p,0.431,0.278,IRON,SIDE,12)
			wheel(p+Vector3.RIGHT*s*0.134,0.353,0.126,RAIL,SIDE,12)
			_joint(481+i,1.353)
			_hoop(p+Vector3.RIGHT*s*0.211,0.277,0.05,ICE,Basis.from_euler(SIDE),12)
			_joint(481+i)
			for j in 4:
				var angle := j*PI/4.0
				_box(s*1.025,p.y,p.z,0.096,0.083,0.553,ENGINE,0.023,Vector3(angle,0,0))
			wheel(p+Vector3.RIGHT*s*0.231,0.147,0.139,BRASS,SIDE)
		_joint(484)
		_box(s*1.159,0.523,0.014,0.128,0.115,2.061,STEEL,0.034)
		for i in 3: wheel(Vector3(s*1.176,0.523,0.981-i*0.967),0.078,0.114,PEARL,SIDE)
	_joint(480)
	wheel(Vector3(0,1.287,1.542),0.473,0.246,TARNISH,Vector3.ZERO,10)
	wheel(Vector3(0,1.287,1.694),0.421,0.181,GOLD,Vector3.ZERO,10)
	wheel(Vector3(0,1.287,1.743),0.348,0.17,BRASS,Vector3.ZERO,10)
	_joint(480,1.253)
	wheel(Vector3(0,1.287,1.841),0.269,0.073,APRICOT,Vector3.ZERO,10)
	_joint(480,2.452)
	wheel(Vector3(0,1.287,1.886),0.159,0.039,IVORY)
	_joint(480)
	_box(0,0.565,1.677,1.445,0.628,0.309,INK_BLUE,0.074,Vector3(-0.423,0,0))
	for i in range(-2,3):
		_box(i*0.357,0.539,1.845,0.136,0.764,0.115,GOLD if i%2==0 else BRASS,0.02,Vector3(-0.444,0,i*-0.136))
	_box(0,0.221,2.002,1.774,0.124,0.166,GOLD,0.042)
	_box(0,0.829,1.729,1.604,0.131,0.138,GOLD,0.034)
	wheel(Vector3(0,1.925,1.159),0.161,0.554,GUN,TOP)
	wheel(Vector3(0,1.751,1.159),0.199,0.09,GOLD,TOP)
	wheel(Vector3(0,2.159,1.159),0.213,0.139,BRASS,TOP)
	collar(Vector3(0,2.249,1.159),0.219,0.151,0.112,GILDING,TOP,8,BLACK)
	_stud(Vector3(0,2.224,1.159),0.175,0.027,BLACK,TOP)
	_joint(488)
	_box(0,2.019,-0.158,1.049,0.903,1.049,GUN,0.163)
	_box(0,2.105,-0.084,1.23,0.564,0.989,INLET,0.134)
	_box(0,2.224,0.095,1.236,0.177,0.79,BRASS,0.076)
	for s in [-1,1]:
		_box(0.648*s,1.975,0.318,0.475,0.44,1.057,METAL,0.087,Vector3(0.369,0,0))
		_box(0.648*s,2.045,0.158,0.538,0.485,0.912,RAIL,0.112,Vector3(0.435,0,0))
		_box(0.648*s,1.954,0.44,0.54,0.457,0.135,GILT,0.029,Vector3(0.435,0,0))
		_box(0.648*s,1.849,0.817,0.481,0.291,0.449,STEEL,0.07)
		for i in 3: _box(s*(0.488+i*0.165),1.739,1.021,0.136,0.23,0.227,GUN,0.047)
	_joint(485)
	_box(0,2.646,0.242,1.707,1.133,1.27,METAL,0.297)
	_box(0,2.616,0.674,1.478,0.797,0.714,GUN,0.18)
	_box(0,2.687,0.854,1.712,0.406,0.275,BLACK,0.109)
	_visor(485,2.749,0.992,1.187,PEARL,0.121)
	_box(0,2.509,1.134,0.639,0.36,0.312,PEARL,0.114)
	_box(0,2.583,1.286,0.269,0.144,0.141,INK,0.041)
	for s in [-1,1]:
		var tilt := Vector3(0,0,s*0.467)
		_box(s*0.786,3.019,0.25,0.487,0.697,0.324,PEARL,0.127,-tilt)
		_box(s*0.81,3.063,0.416,0.312,0.422,0.11,BLACK,0.074,-tilt)
		_box(s*0.667,2.605,0.875,0.569,0.176,0.356,PEARL,0.053,-tilt)
		_box(s*0.646,2.506,0.757,0.432,0.271,0.43,RIM,0.069,tilt)
		_box(s*0.788,2.852,0.757,0.214,0.224,0.176,STEEL,0.047,-tilt)
	wheel(Vector3(0,3.224,0.316),0.633,0.29,INLET,TOP,10)
	wheel(Vector3(0,3.264,0.368),0.687,0.098,GOLD,TOP,10)
	wheel(Vector3(0,3.423,0.336),0.737,0.224,RAIL,TOP,10)
	_box(0,3.132,0.96,1.11,0.105,0.621,INK,0.116,Vector3(0.096,0,0))
	_box(0,3.392,1.048,0.384,0.22,0.148,BRASS,0.041)
	_box(0,3.412,1.146,0.162,0.137,0.061,GILT,0.022)
	_joint(486)
	_box(0,2.397,1.389,0.164,0.132,0.437,TARNISH,0.031)
	_box(0,2.384,1.573,0.231,0.216,0.242,GOLD,0.047)
	_box(0,2.394,1.706,0.136,0.094,0.071,INK,0.015)
	_joint(487)
	for i in 6:
		var p := Vector3(0.101+i*0.143,1.939+0.258*i,-0.882-0.361*i+0.024*i*i)
		var r := 0.441+0.486*sin(PI*(i+0.293)/6.0)
		_box(p.x,p.y,p.z,r,r*1.039,r*0.894,GUN if i%2==0 else RIM,r*0.23,Vector3(0.63,-0.502,0))
	for s in [-1,1]:
		_joint(490 if s>0 else 491)
		_knot(Vector3(s*0.701,0.984,1.659),1.29)

func _star(p: Vector3,r: float,frame: Basis) -> void:
	for i in 4:
		var f := frame*Basis(Vector3.BACK,PI/2*i)
		block(p+f.y*r*0.462,Vector3(r*0.481,r*0.927,r*0.443),GILT,r*0.131,f.get_euler(),0.017)
	block(p+frame.z*0.06,Vector3(r*0.843,r*0.843,r*0.438),GOLD,r*0.114,(frame*Basis(Vector3.BACK,0.785)).get_euler(),0.015)

func _planet(j: int,p: Vector3,r: float,rings: bool) -> void:
	_joint(j)
	wheel(p,r,r*0.865,BRASS,TOP,10)
	wheel(p,r*0.876,r*1.37,GOLD,TOP,10)
	wheel(p,r*0.551,r*1.741,GILT,TOP)
	_joint(j,0.764)
	wheel(p,r*1.013,r*0.233,GILT,TOP,10)
	if rings:
		_joint(j,0.292)
		_hoop(p,r*1.442,r*0.164,GILT,Basis.from_euler(Vector3(-1.217,0,0.472)),14)

func _orrery() -> void:
	_joint(500)
	wheel(Vector3(0,1.131,0),1.571,1.157,NIGHT,TOP,12)
	wheel(Vector3(0,0.707,0),1.475,0.294,TARNISH,TOP,12)
	wheel(Vector3(0,1.174,0),1.706,0.203,GOLD,TOP,12)
	wheel(Vector3(0,1.599,0),1.621,0.64,ORBIT,TOP,12)
	wheel(Vector3(0,1.951,0),1.341,0.293,NIGHT,TOP,12)
	wheel(Vector3(0,2.073,0),1.224,0.191,BRASS,TOP,12)
	wheel(Vector3(0,2.167,0),1.145,0.077,GILT,TOP,12)
	wheel(Vector3(0,2.233,0),0.861,0.14,NIGHT,TOP,12)
	for i in 24:
		var theta := i*TAU/24.0
		var tick := Vector3(sin(theta)*0.966,2.203,cos(theta)*0.966)
		tile(tick,Vector3(0.084 if i%3==0 else 0.057,0.188 if i%3==0 else 0.118,0.044),
			CLOISONNE if i%3==0 else BURNISHED,Vector3(-PI/2,theta,0))
	for i in 10:
		var a := i*TAU/10.0
		var orientation := Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,-0.524)
		var p := Vector3(1.566*sin(a),1.592,1.566*cos(a))
		block(p,Vector3(0.923,0.831,0.202),VIOLET if i%2==0 else ORBIT,0.094,orientation.get_euler(),0.026)
		block(p+orientation.z*0.093,Vector3(0.568,0.596,0.114),NIGHT,0.062,orientation.get_euler(),0.027)
		_star(p+orientation.z*0.193,0.217,orientation)
		block(p-orientation.y*0.403,Vector3(1.067,0.117,0.242),GILT,0.036,orientation.get_euler(),0.024)
	for s in [-1,1]:
		for u in [-1,1]:
			_joint((501 if s>0 else 502)+(2 if u<0 else 0))
			var lean := Vector3(0,0,0.279*s)
			_box(s*1.287,0.71,u*1.122,0.791,0.995,0.846,TEAL,0.179,lean)
			_box(s*1.347,0.738,u*1.18,0.813,0.567,0.891,SCROLL,0.122,lean)
			_box(s*1.423,0.333,u*1.249,0.722,0.534,0.723,TEAL,0.109)
			_box(s*1.417,0.776,u*1.636,0.376,0.312,0.117,TEAL,0.057)
			_box(s*1.417,0.781,u*1.692,0.193,0.171,0.069,SEA,0.022)
			for toe in 3:
				_box(s*(1.213+toe*0.231),0.173,u*1.622,0.193,0.316,0.269,GOLD,0.041,Vector3(-0.197*u,0,0))
	_joint(505)
	wheel(Vector3(0,0.951,1.591),0.505,1.118,INK,Vector3.ZERO,10)
	for i in 3: wheel(Vector3(0,0.951,1.497+i*0.276),0.471,0.127,BRASS,Vector3.ZERO,10)
	_box(0,0.957,2.221,1.186,0.892,1.104,ORBIT,0.217)
	_box(0,0.996,2.694,1.157,0.814,0.242,BONE,0.172)
	_visor(505,0.958,2.815,0.974,IVORY)
	_box(0,1.324,2.717,0.377,0.234,0.296,GILT,0.035)
	_box(0,1.339,2.894,0.213,0.157,0.082,BRASS,0.017)
	for s in [-1,1]:
		_joint(505)
		wheel(Vector3(0.568*s,0.941,2.324),0.304,0.181,BRASS,SIDE)
		wheel(Vector3(0.677*s,0.941,2.324),0.187,0.137,ORBIT,SIDE)
		_joint(506 if s>0 else 507)
		_knot(Vector3(1.768*s,1.172,-0.024),1.733)
	_joint(508)
	wheel(Vector3(0,2.618,0),0.179,0.817,GOLD,TOP)
	wheel(Vector3(0,2.404,0),0.476,0.25,TARNISH,TOP)
	wheel(Vector3(0,2.521,0),0.396,0.106,GOLD,TOP)
	var center := Vector3(0,2.953,0)
	_planet(509,center,0.347,false)
	_joint(510)
	_hoop(center,1.191,0.081,GILT,Basis(Vector3.UP,-0.445),24)
	_joint(511)
	_hoop(center,1.513,0.06,GOLD,Basis(Vector3.RIGHT,-1.299),26)
	_joint(512)
	_hoop(center,1.877,0.047,GILT,Basis(Vector3.RIGHT,-1.85),30)
	for i in 4:
		var v := Vector3(1 if i%2==0 else -1,0,0)
		_planet(513+i,center+v*(1.513 if i<2 else 1.877),[0.111,0.178,0.258,0.133][i],i==2)
	_joint(517)
	_box(0,0.862,-1.569,0.423,0.427,1.21,TEAL,0.117,Vector3(-0.21,0,0))
	wheel(Vector3(0,0.713,-2.14),0.157,0.198,GOLD)

func _mask(j: int,p: Vector3,r: float,tint: Color) -> void:
	_joint(j)
	block(p,Vector3(0.952,1.104,0.668)*r,tint,0.172*r)
	block(p+Vector3(0,-0.277,0.066)*r,Vector3(0.843,0.672,0.622)*r,tint,0.16*r)
	block(p+Vector3(0,-0.078,0.427)*r,Vector3(0.162,0.39,0.162)*r,tint,0.054*r)
	block(p+Vector3(0,0.306,0.372)*r,Vector3(0.119,0.34,0.076)*r,LACQUER if tint==IVORY else GILT,0.029,Vector3(0,0,PI/4.0))
	block(p+Vector3(0,-0.338,0.388)*r,Vector3(0.417,0.129,0.094)*r,BLOOD,0.027)
	for s in [-1,1]:
		var tilt := Vector3(0,0,0.431*s)
		block(p+Vector3(0.24*s,0.029,0.347)*r,Vector3(0.367,0.292,0.104)*r,BLACKBERRY,0.057*r,tilt)
		block(p+Vector3(0.25*s,0.211,0.387)*r,Vector3(0.438,0.076,0.074)*r,BLACK,0.017,tilt)
		block(p+Vector3(0.273*s,-0.432,0.372)*r,Vector3(0.113,0.264,0.09)*r,BLACK,0.032,tilt)
		tile(p+Vector3(0.297*s,-0.185,0.39)*r,Vector3(0.284,0.087,0.074)*r,
			VERMILION if tint==IVORY else GILDING,tilt)
		tile(p+Vector3(0.221*s,0.019,0.46)*r,Vector3(0.049,0.076,0.031)*r,MOONSTONE,tilt)
		_joint(j,2.5)
		block(p+Vector3(0.243*s,0.008,0.416)*r,Vector3(0.169,0.107,0.071)*r,HOT,0.024*r,tilt)
		_joint(j)

func _puppet() -> void:
	_joint(520)
	_box(0,1.894,0,0.94,0.991,0.624,BLOOD,0.089)
	_box(0,2.263,0,1.129,0.442,0.645,INK_BLUE,0.124)
	_box(0,2.269,0.338,0.714,0.35,0.151,LACQUER,0.051)
	for i in 3:
		_box(0,1.963+0.166*i,0.411,0.25,0.051,0.097,GILT)
	wheel(Vector3(0,1.754,0),0.554,0.176,GOLD,TOP,10)
	_box(0,1.751,0.561,0.282,0.272,0.107,GILT,0.043,Vector3(0,0,PI*0.25))
	_box(0,1.751,0.627,0.116,0.114,0.031,LACQUER,0.043,Vector3(0,0,PI*0.25))
	wheel(Vector3(0,2.427,0),0.287,0.312,BRASS,TOP)
	_joint(521)
	wheel(Vector3(0,1.093,0),0.517,0.998,BLOOD,TOP)
	wheel(Vector3(0,0.749,0),0.542,0.151,TARNISH,TOP)
	_joint(521,1.49)
	wheel(Vector3(0,0.519,0),0.399,0.548,SCARLET,TOP)
	wheel(Vector3(0,0.23,0),0.247,0.202,EMBER,TOP)
	for k in 2:
		for i in 12:
			var a := TAU*(i+0.47*k)/12.0
			var rot := Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,-0.706+k*0.176)
			var at := Vector3(sin(a)*(0.787-0.029*k),1.294-k*0.161,cos(a)*(0.787-0.029*k))
			_joint(522+k)
			var paint := SHELL if k==1 else (INK_BLUE if i%3 else LACQUER)
			block(at,Vector3(0.414,1.038,0.143),paint,0.036,rot.get_euler(),0.023)
			block(at-rot.y*0.366,Vector3(0.541,0.36,0.172),BLOOD if k else TARNISH,0.046,rot.get_euler(),0.014)
			block(at-rot.y*0.343+rot.z*0.073,Vector3(0.464,0.327,0.118),SHELL if k else LACQUER,0.021,rot.get_euler(),0.014)
			if k==0 and i%2==0: _star(at-rot.y*0.325+rot.z*0.103,0.128,rot)
	_joint(524)
	_box(0,3.028,-0.011,1.077,1.133,0.924,INK_BLUE,0.218)
	_mask(524,Vector3(0,3.046,0.344),0.989,IVORY)
	wheel(Vector3(0,3.621,-0.026),0.581,0.22,NIGHT,TOP,10)
	wheel(Vector3(0,3.687,-0.026),0.589,0.077,GILT,TOP,10)
	for i in range(-2,3):
		var tilt := Vector3(0,0,-i*0.281)
		_box(i*0.206,3.841-0.058*absf(i),0.369,0.186,0.507,0.164,BRASS,0.036,tilt)
		_box(i*0.242,3.925-0.074*absf(i),0.472,0.089,0.196,0.084,GILT,0.018,tilt)
	_box(0,3.823,0.529,0.293,0.282,0.181,GOLD,0.039)
	_box(0,3.817,0.651,0.143,0.144,0.071,LACQUER,0.024)
	for s in [-1,1]:
		_joint(524)
		wheel(Vector3(s*0.54,3.003,0.072),0.18,0.137,BRASS,SIDE)
		_joint(525 if s>0 else 526)
		for i in 11:
			var t := i/10.0
			var p := Vector3(s*(0.181+t*1.597),3.807+0.423*sin(t*PI)-0.563*t*t,0.041-0.887*t)
			var flake := Vector3(-0.278,-s*0.346,s*(0.621-t*1.486))
			_box(p.x,p.y,p.z,0.369,0.239-0.129*t,0.163,LACQUER,0.046,flake)
			_box(p.x,p.y+0.093-0.053*t,p.z+0.029,0.343,0.162-0.081*t,0.137,SHELL,0.031,flake)
			_box(p.x,p.y+0.115,p.z+0.092,0.174,0.128,0.034,SCARLET,0.022,flake)
		_mask(527 if s>0 else 528,Vector3(s*1.024,2.907,-0.229),0.745,SCROLL if s>0 else SHELL)
		var j := 529 if s>0 else 530
		_joint(j)
		var mirror := Vector3(s,1,1)
		var p := Vector3(1.393,1.891,0.616)*mirror
		var elbow := Vector3(0.977,1.843,0.128)*mirror
		_bar(Vector3(0.52,2.237,0)*mirror,elbow,0.294,METAL)
		_bar(elbow,p,0.239,GUN)
		wheel(Vector3(s*0.624,2.286,0.068),0.375,0.143,BRASS,TOP)
		wheel(Vector3(s*0.624,2.368,0.068),0.34,0.115,LACQUER,TOP)
		wheel(elbow,0.173,0.241,TARNISH)
		wheel(Vector3(1.269,1.873,0.518)*mirror,0.194,0.111,GOLD,Vector3(0,s*0.7,0))
		_box(p.x,p.y,p.z,0.286,0.29,0.271,PEARL,0.051)
		_joint(531 if s>0 else 532)
		for i in 7:
			var a: float = (0.147+i*0.271)*s
			var fan := Basis(Vector3.BACK,-a)*Basis(Vector3.UP,s*0.15)
			_bar(p,p+fan.y*1.242,0.048,TARNISH)
			if i==6: break
			var frame := Basis(Vector3.BACK,-a-0.1355*s)
			var at := p+frame.y*0.861
			block(at,Vector3(0.259,0.706,0.062),BRASS,0.021,frame.get_euler(),0.009)
			block(at+frame.y*0.193,Vector3(0.313,0.337,0.067),GOLD,0.027,frame.get_euler(),0.011)
			block(at+frame.y*0.313,Vector3(0.351,0.096,0.086),GILT,0.025,frame.get_euler(),0.014)
			if i%2==1: _star(at+frame.y*0.121,0.145,frame)
		_joint(533 if s>0 else 534)
		_knot(Vector3(2.553,1.636,0.616)*mirror,1.341)
