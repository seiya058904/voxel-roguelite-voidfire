extends Node3D
## North-market buildings, elevated shuttle track and cargo gantries.
## All moving loads stay beyond the playable edge.

const K := preload("kit.gd")
const TOP := Vector3(-PI / 2, 0, 0)
const INK := Color("151630")
const BLUE := Color("294963")
const STEEL := Color("484d6b")
const BRASS := Color("c77a2b")
const WOOD := Color("742a30")
const JADE := Color("156d78")
const AMBER := Color("ff800c")
const RED := Color("d4321a")
const AQUA := Color("32dbfa")

@export var train: Array[Node3D] = []
@export var district_half := 32.0
@export var freight_z := 42.0
var close := false
@export var track: Array[Node3D] = []
@export var loads: Array[Node3D] = []
var district := K.new()
var neon := K.new()

func build(extent: Vector2, lights: ShaderMaterial) -> void:
	district_half = extent.x
	freight_z = 2.0 * extent.y
	var shore := K.pivot(self, "NorthQuay", Vector3(0,0,-extent.y))
	_track(shore, lights)
	_batch(shore,lights,"SkyLine")
	track.assign([shore.get_node("SkyLine"),shore.get_node("SkyLineLamps")])
	for side in [-1,1]:
		_crane(shore, lights, side, extent.x)
		_canals(side)
	_batch(shore, lights, "SouthernWharf")
	for side in [-1,1]:
		_cherry(Vector3(side*20.178, 0.16, -1.248), side)
		_cherry(Vector3(side*7.177, 1.711, -3.524), -side)
	for data in [[-17.14,4.1,2.26,1],[-13.08,4.0,2.03,0],[-9.27,3.54,2.25,0],[13.02,4.0,3.32,0],[17.04,3.94,2.66,2]]:
		_tea_house(data[0],data[1],data[2],data[3])
	# A tiled gatehouse sits above the van and red awnings.
	district.block(Vector3(0.34,3.658,-2.321),Vector3(6.81,2.282,1.684),INK)
	for n in 8:
		var x := 0.34+(n-3.5)*0.776
		neon.block(Vector3(x,4.006,-1.462),Vector3(0.622,1.086,0.067),Color("d86518"))
		district.block(Vector3(x,4.041,-1.394),Vector3(0.069,1.238,0.079),WOOD)
	district.block(Vector3(0.34,4.001,-1.377),Vector3(6.861,0.064,0.104),WOOD)
	district.block(Vector3(0.34,3.48,-1.226),Vector3(7.084,0.126,0.511),BRASS)
	for side in [-1,1]:
		var at := Vector3(0.34+side*3.338,4.094,-1.182)
		district.block(at,Vector3(0.464,1.418,0.416),WOOD)
		neon.block(at+Vector3.BACK*0.228,Vector3(0.223,0.831,0.068),RED)
	_roof(0.34,4.696,7.159,-0.974,2)
	_bowl(shore, lights)
	_batch(shore, lights, "TeaHouses")
	move(0.0)


func _batch(parent: Node3D, lights: ShaderMaterial, label: String) -> void:
	# The north facades and south dock are far apart. Batch by location so
	# a central camera need not submit every off-screen building.
	var material := K.enamel.duplicate() as StandardMaterial3D
	material.roughness = 0.548
	district.finish(parent,label,Vector3.ZERO,material)
	neon.finish(parent,label+"Lamps",Vector3.ZERO,lights).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	district = K.new()
	neon = K.new()

func _cherry(at: Vector3, side: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(at.x)*5210.0) + side
	district.block(at-Vector3.UP*1.729, Vector3(1.874,4.169,1.778),INK)
	district.block(at-Vector3.UP*0.056, Vector3(1.871,1.046,1.823),STEEL)
	for n in 4:
		district.block(at+Vector3(-0.57+n*0.37,0.178,0.93),Vector3(0.249,0.357,0.073),INK)
		neon.block(at+Vector3(-0.57+n*0.37,0.223,0.971),Vector3(0.171,0.074,0.026),AMBER)
	district.block(at+Vector3.UP*0.46, Vector3(1.979,0.167,1.954),BRASS)
	district.block(at+Vector3.UP*0.548,Vector3(1.697,0.123,1.614),INK)
	district.block(at+Vector3.UP*1.06,Vector3(0.289,1.35,0.315),INK,0.034,Vector3(0,0,side*0.171))
	district.block(at+Vector3.UP*1.768,Vector3(0.213,0.934,0.25),WOOD)
	for i in 5:
		var a := (i-2) * 0.534
		var stem := Vector3(sin(a),cos(a),0)
		var pivot := at + Vector3.UP*(1.284+0.156*i) + Vector3(-0.135*side,0,-0.152*(i%2))
		district.block(pivot+stem*0.694,Vector3(0.161,1.421,0.194),WOOD if i%2 else INK,0.029,Vector3(0,0,-a))
		for j in 9:
			var p := pivot + stem*1.336 + Vector3(rng.randf_range(-0.467,0.457),rng.randf_range(-0.205,0.256),rng.randf_range(-0.33,0.385))
			var petals := Vector3(rng.randf_range(0.231,0.491),rng.randf_range(0.14,0.332),0.418)
			var shade := [Color("f75577"), Color("c82055"), Color("ff91b0"), Color("ff6087")][j%4] as Color
			district.block(p,petals,shade,0.044)
			if j%3==0:
				neon.block(p+Vector3(0.04,0.081,0.16),Vector3(0.15,0.102,0.143),Color("e54463"))

func _canals(side: int) -> void:
	var dock := Vector3(0,-1.451,freight_z+2.644)
	district.block(dock+Vector3(side*12.487,0,0),Vector3(18.488,0.516,3.771),INK)
	district.block(dock+Vector3(side*12.487,0.263,0),Vector3(17.974,0.081,3.685),BLUE)
	for k in 13:
		var x := (4.34 + 1.369*k) * side
		district.block(dock+Vector3(x,0.316,0.031),Vector3(1.325,0.023,3.503),STEEL if k%3 else Color("373653"))
		if k%3==0:
			neon.block(dock+Vector3(x,0.331,1.413),Vector3(0.68,0.054,0.112),Color("008bb4"))
	neon.block(dock+Vector3(12.487*side,0.131,1.873),Vector3(17.974,0.049,0.053),Color("1777b3"))
	# Recessed freight shutters and gold work lights under the gantry.
	for k in 3:
		var bay := dock+Vector3(side*(5.249+6.652*k),0.871,-1.791)
		district.block(bay,Vector3(2.915,0.964,0.462),STEEL)
		district.block(bay+Vector3.BACK*0.246,Vector3(2.657,0.742,0.144),INK)
		for n in 6:
			neon.block(bay+Vector3((n-2.5)*0.398,0.058,0.321),Vector3(0.289,0.538,0.057),Color("ac4d0f"))
		neon.block(bay+Vector3(0,0.409,0.322),Vector3(2.731,0.056,0.064),AMBER)
	for i in 7:
		var seat := dock+Vector3(side*(4.18+i*2.687),0.296,1.647)
		district.block(seat,Vector3(0.644,0.547,0.581),INK)
		neon.block(seat+Vector3.UP*0.285,Vector3(0.42,0.096,0.315),AMBER)
	for j in 3:
		var bay := dock+Vector3(side*(12.82+1.335*j),0.836,-0.334+0.472*(j%2))
		district.block(bay,Vector3(1.238,1.064,1.442),RED if j==1 else JADE)
		for i in [-1,1]:
			district.block(bay+Vector3(i*0.376,0,0),Vector3(0.086,1.109,1.486),INK)
		neon.block(bay+Vector3(0,0,0.74),Vector3(0.353,0.141,0.052),AMBER)

func _tea_house(x: float, width: float, h: float, style: int) -> void:
	var paint := [WOOD, JADE, Color("52334a")][style] as Color
	var eave := width*0.5
	# An open counter and two tiers of staggered paper windows.
	district.block(Vector3(x, h*0.5-0.13, -1.68), Vector3(width, h+0.22, 2.77), INK, 0.064)
	district.block(Vector3(x, 0.25, -0.27), Vector3(width-0.128,0.559,0.455), STEEL)
	district.block(Vector3(x, 0.575, -0.274), Vector3(width-0.051,0.177,0.518), BRASS)
	district.block(Vector3(x, h-0.234, -0.264), Vector3(width-0.07,0.55,0.467), paint)
	for n in 3:
		var u := x+(n-1) * width*0.296
		neon.block(Vector3(u, h*0.51, -0.292), Vector3(width*0.273,h-1.11,0.067), Color("c7480a") if n==1 else Color("8f3405"))
		neon.block(Vector3(u, h*0.51, -0.237), Vector3(width*0.227,h-1.45,0.052), Color("fb8a1b") if n==1 else Color("d26115"))
		district.block(Vector3(u-0.035, h*0.51, -0.178), Vector3(0.067,h-1.22,0.062), WOOD)
		district.block(Vector3(u+0.39, h*0.51, -0.178), Vector3(0.059,h-1.22,0.062), WOOD)
		if n!=1:
			for j in 2:
				var box_h := 0.389+0.19*sin(1.76*x+n+j*6.67)
				district.block(Vector3(u+0.341*j-0.173,0.673+box_h*0.5,-0.173), Vector3(0.293,box_h,0.244), WOOD if j==0 else STEEL)
				neon.block(Vector3(u+0.341*j-0.173,0.77,-0.044),Vector3(0.16,0.061,0.03),AMBER)
	for k in 3:
		# Tin tea caddies cast a stepped silhouette against the paper lattice.
		var jar := Vector3(x+(k-1)*0.429,0.877,-0.139)
		district.wheel(jar,0.183,0.476,INK,TOP)
		district.wheel(jar+Vector3.UP*0.257,0.162,0.059,BRASS,TOP)
		neon.block(jar+Vector3.BACK*0.176,Vector3(0.087,0.169,0.042),Color("bd350b"))
	for y in [h*0.54,h-0.923]:
		district.block(Vector3(x, y, -0.128), Vector3(width-0.18,0.079,0.046), WOOD)
	for side in [-1,1]:
		for i in 2:
			var u: float = x+side*(eave-0.136 if i==0 else width*0.147)
			district.block(Vector3(u, h*0.5, -0.228), Vector3(0.162,h,0.293), WOOD)
			for y in [0.711,h-0.659]:
				district.block(Vector3(u,y,-0.204),Vector3(0.187,0.104,0.317),BRASS)
	# Canvas valance and emblem.
	for i in 3:
		var u := x + (i-1)*0.462
		district.block(Vector3(u,h-0.511,-0.106), Vector3(0.438,0.537,0.126), RED if style!=1 else JADE)
		neon.block(Vector3(u,h-0.48,-0.035), Vector3(0.148,0.148,0.047), AMBER,0.024,Vector3(0,0,PI/4))
	district.block(Vector3(x,h-0.15,-0.273),Vector3(width+0.061,0.137,0.483),INK)
	neon.block(Vector3(x,h-0.079,-0.15),Vector3(width-0.617,0.033,0.051),AMBER)
	_roof(x,h,width,0.0,style)
	if style==2:
		district.block(Vector3(x,h+0.84,-2.181),Vector3(width*0.73,1.515,1.753),WOOD)
		for i in 5:
			var u := x + (i-2)*0.483
			neon.block(Vector3(u,h+1.157,-1.295),Vector3(0.321,0.516,0.081),Color("b65914"))
			district.block(Vector3(u,h+1.183,-1.242),Vector3(0.022,0.594,0.09),INK)
		_roof(x,h+1.533,width*0.841,-0.95,1)

func _roof(x: float, h: float, width: float, z: float, style: int) -> void:
	district.block(Vector3(x,h+0.143,z-1.37),Vector3(width,0.454,2.636),INK)
	var count := ceili(width/0.259)
	var trim := [Color("14535a"),Color("127267"),Color("215359")][style] as Color
	for i in count:
		var u := x + (i - 0.5*(count-1))*width/count
		var outer := absf(u-x)*2.0/width
		var lift := 0.74 * pow(outer,4.0)
		district.block(Vector3(u,h+0.389+lift,z-1.023),Vector3(width/count+0.002,0.222,1.998), Color("133844") if i%2 else trim,0.043,Vector3(0.26,0,0))
		district.block(Vector3(u,h+0.138+lift,z-0.109),Vector3(0.198,0.136,0.178),BRASS if outer>0.87 else STEEL)
		if i%2==0:
			district.block(Vector3(u,h+0.519+lift,z-1.019),Vector3(0.079,0.069,1.963),STEEL,0.025,Vector3(0.26,0,0))
		neon.block(Vector3(u,h+0.071+lift,z-0.052),Vector3(width/count+0.001,0.041,0.125),Color("da5a0c"))
		district.block(Vector3(u,h+0.529+lift,z-2.527),Vector3(width/count,0.204,1.113),INK if i%2 else BLUE,0.038,Vector3(-0.247,0,0))
	district.block(Vector3(x,h+0.773,z-1.946),Vector3(width*0.88,0.207,0.235),BRASS)
	for side in [-1,1]:
		var tip := Vector3(x+side*width*0.452,h+0.927,z-1.95)
		district.block(tip,Vector3(0.481,0.19,0.239),BRASS,0.062,Vector3(0,0,side*0.664))
		neon.block(tip+Vector3(0.157*side,0.202,0.0),Vector3(0.184,0.213,0.21),AMBER,0.072)

# Quarter-circle arc between two straight rails. Each car follows the
# same arc-length coordinate, so couplings never swivel through a wall.
func _route(side: float, t: float) -> Vector3:
	var arc := clampf((t-10.0)/4.89, 0.0, PI*0.5)
	var exit := maxf(0.0,t-10.0-4.89*PI*0.5)
	var x := district_half-1.384 + minf(0.0,t-10.0) + 4.89*sin(arc)
	var z := 0.922 - 4.89*cos(arc) + exit
	var y := 2.251 - exit*0.261
	return Vector3(x * side,y,z)

func _track(parent:Node3D, lights:ShaderMaterial) -> void:
	for side in [-1,1]:
		district.block(Vector3((district_half-5.645)*side,-2.246,-2.584),Vector3(11.718,3.914,4.285),INK)
		district.block(Vector3((district_half-5.645)*side,-0.326,-2.584),Vector3(11.821,0.337,4.443),STEEL)
		# The ferry stairs are open to the track, with a continuous rail below.
		for k in [0,1,2,7,8,9,10]:
			var post := Vector3((district_half-10.763+k)*side,0.353,-1.022)
			district.block(post,Vector3(0.916,1.092,0.645),INK)
			district.block(post+Vector3.UP*0.509,Vector3(0.936,0.132,0.721),BRASS)
			neon.block(post+Vector3(0,0.194,0.33),Vector3(0.601,0.235,0.052),Color("d16b15"))
		for j in 8:
			var at := Vector3((district_half-10.864+j*1.376)*side,-0.126,-0.973)
			district.block(at,Vector3(1.307,0.372,0.979),INK)
			neon.block(at+Vector3.UP*0.204,Vector3(0.892,0.057,0.197),AMBER)
		for i in 24:
			var a := _route(side,i)
			var b := _route(side,i+1)
			var alignment := Basis.looking_at(b-a,Vector3.UP,true).get_euler()
			var mid := a.lerp(b,0.5)
			district.block(mid,Vector3(1.086,0.387,1.092),INK,0.069,alignment)
			district.block(mid+Vector3.UP*0.212,Vector3(1.148,0.14,1.137),STEEL,0.042,alignment)
			neon.block(mid+Vector3.UP*0.296,Vector3(0.234,0.057,1.087),Color("137fcf"),0.019,alignment)
			for sign in [-1,1]:
				var edge := mid + Basis.from_euler(alignment) * Vector3(sign*0.459,0.292,0)
				district.block(edge,Vector3(0.11,0.144,1.128),BLUE,0.017,alignment)
				neon.block(edge+Vector3.UP*0.076,Vector3(0.079,0.051,1.14), Color("34a6ff"),0.017,alignment)
			if i%5==2:
				district.block(mid+Vector3.DOWN*4.051,Vector3(0.664,8.084,0.783),BRASS)
				district.block(mid+Vector3.DOWN*2.495,Vector3(1.134,0.913,1.171),INK)
				district.block(mid+Vector3.DOWN*2.065,Vector3(0.888,0.128,0.983),BRASS)
				district.block(mid+Vector3.DOWN*0.49,Vector3(1.179,0.54,1.221),INK)
				neon.block(mid+Vector3.DOWN*0.56,Vector3(1.211,0.155,1.25),AMBER)
				neon.block(mid+Vector3(0,-1.591,0.391),Vector3(0.143,1.327,0.063),AMBER)
		_station(_route(side,0),false)
		_station(_route(side,24.0),true)
	for i in 3:
		var car := K.pivot(parent,"JadeExpress")
		var casing := K.new()
		var trim := K.new()
		var face := Color("1c8b8e") if i!=0 else Color("c86a1a")
		casing.block(Vector3.ZERO,Vector3(1.034,0.938,2.052),face,0.191,Vector3.ZERO,0.121)
		casing.block(Vector3.UP*0.089,Vector3(1.069,0.626,2.062),INK,0.137,Vector3.ZERO,0.114)
		casing.block(Vector3.UP*0.427,Vector3(0.938,0.153,1.934),Color("94b3bf"))
		for sign in [-1,1]:
			casing.block(Vector3(0,0.051,sign*1.028),Vector3(0.889,0.618,0.084),INK,0.13)
			trim.block(Vector3(0,0.051,sign*1.073),Vector3(0.643,0.305,0.036),AQUA)
			for j in 3:
				var spot := Vector3(sign*0.538,0.057,(j-1)*0.534)
				trim.block(spot,Vector3(0.038,0.38,0.418),Color("1796aa"))
				trim.block(spot+Vector3(sign*0.011,-0.053,0),Vector3(0.041,0.208,0.213),AQUA)
			trim.block(Vector3(sign*0.52,-0.305,0.0),Vector3(0.033,0.051,1.711),AQUA)
		casing.finish(car,"Couplings").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trim.finish(car,"Commuters",Vector3.ZERO,lights).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		train.append(car)
		var other: Node3D = car.duplicate()
		parent.add_child(other)
		train.append(other)

func _station(at: Vector3, exhaust: bool) -> void:
	# A ribbed depot masks each carriage as it enters or leaves the curve.
	district.block(at-Vector3.UP*1.087,Vector3(2.624,5.417,2.464),INK)
	district.block(at+Vector3.UP*1.577,Vector3(2.864,0.164,2.697),BRASS)
	district.block(at+Vector3.UP*1.714,Vector3(2.98,0.161,2.787),BLUE)
	for i in 8:
		district.block(at+Vector3((i-3.5)*0.353,1.877,0),Vector3(0.319,0.313,2.727),STEEL if i%2 else INK)
	for side in [-1,1]:
		district.block(at+Vector3(side*1.174,-0.341,1.234),Vector3(0.282,3.749,0.247),STEEL)
		district.block(at+Vector3(0,1.907,1.281*side),Vector3(2.878,0.258,0.193),INK)
		neon.block(at+Vector3(0,1.929,1.397*side),Vector3(2.634,0.073,0.051),AMBER)
		neon.block(at+Vector3(side*1.174,0.301,1.378),Vector3(0.086,1.887,0.054),Color("f26909"))
	for i in 4:
		var p := at+Vector3((i-1.5)*0.442,0.689,1.252)
		neon.block(p,Vector3(0.346,0.729,0.058),Color("cd580d") if not exhaust else Color("008aa2"))
		district.block(p+Vector3.BACK*0.063,Vector3(0.054,0.809,0.043),WOOD)
	for i in 3:
		district.block(at+Vector3(0,-0.375-i*0.296,1.328),Vector3(1.714,0.112,0.178),BLUE)
	neon.block(at+Vector3(0,1.28,1.284),Vector3(1.906,0.096,0.067),AMBER)


func _bowl(parent: Node3D, lights: ShaderMaterial) -> void:
	var sign := K.pivot(parent,"SteamingBowl",Vector3(12.93,3.91,-0.764))
	sign.rotation.x = -0.265
	var ceramic := K.new()
	var broth := K.new()
	# Stepped porcelain, glazed lip and hot broth.
	for i in 6:
		var y := i*0.164
		ceramic.wheel(Vector3(0,y,0), 0.991+0.191*i,0.201,RED if i>0 else INK,TOP,16)
	broth.wheel(Vector3(0,0.871,0),1.965,0.072,Color("f45009"),TOP,16)
	ceramic.wheel(Vector3(0,0.946,0),1.984,0.109,Color("fbd8aa"),TOP,16)
	broth.wheel(Vector3(0,1.011,0),1.788,0.079,Color("c15002"),TOP,16)
	for i in 6:
		var a := TAU*i/6.0
		var p := Vector3(cos(a)*1.036,1.117,sin(a)*1.036)
		ceramic.wheel(p,0.353,0.127,Color("ffca43"),TOP,10)
		ceramic.wheel(p+Vector3.UP*0.067,0.223,0.125,BRASS,TOP,10)
	for i in 7:
		var a := i*2.79
		var p := Vector3(-0.734+cos(a)*0.437,1.241+0.073*i,-0.169+sin(a)*0.53)
		ceramic.block(p,Vector3(0.503,0.502,0.19),Color("65ac16") if i%2 else Color("258011"),0.129,Vector3(a,0,a*2.0))
	var egg := Vector3(0.504,1.246,0.693)
	ceramic.wheel(egg,0.608,0.221,Color("fff8da"), TOP,12)
	broth.wheel(egg+Vector3.UP*0.17,0.254,0.178,AMBER,TOP,12)
	for i in 2:
		var c := Vector3(1.708,1.859,-0.299-0.397*i)
		var angle := Vector3(0,0.051,0.409+i*0.172)
		ceramic.block(c,Vector3(4.097,0.134,0.137),BRASS,0.029,angle)
		broth.block(c+Vector3(0,0.06,0.015),Vector3(4.125,0.067,0.073),AMBER,0.019,angle)
	ceramic.finish(sign,"Porcelain")
	broth.finish(sign,"Tamago",Vector3.ZERO,lights)
	var plume := preload("stalls.gd").new()
	for x in [-0.43,0.29]:
		plume._steam(sign,Vector3(x,1.52,0.26),1.55)

func _crane(parent: Node3D, lights: ShaderMaterial, side: int, edge: float) -> void:
	var x := side * (edge - 4.11)
	var width := 6.12
	var height := 2.287
	var origin := Vector3(x,height,freight_z+3.521)
	district.block(origin+Vector3(0,-3.567,0),Vector3(0.931,7.042,0.894),INK)
	district.block(origin+Vector3(0,-3.433,0.485),Vector3(0.579,6.811,0.419),STEEL)
	district.block(origin+Vector3(0,-5.208,0),Vector3(1.559,0.928,1.639),BRASS)
	for i in 3:
		district.block(origin+Vector3(0,-i-0.444,0.213),Vector3(0.794,0.779,1.085),INK)
		neon.block(origin+Vector3(0,-i-0.444,0.752),Vector3(0.173,0.38,0.059),AMBER)
	for y in [0.024,-0.642]:
		district.block(origin+Vector3((0.766-width*0.50)*side,y,0),Vector3(width,0.173,0.977),STEEL)
	for i in ceili(width):
		var u := (0.303-i)*side
		district.block(origin+Vector3(u,-0.354,0.269),Vector3(0.133,0.913,0.346),INK,0.027,Vector3(0,0,0.796 if i%2 else -0.796))
	district.block(origin+Vector3(0,-0.241,0),Vector3(1.07,1.182,1.182),BRASS,0.175)
	var hook := Vector3(x-side*(width*0.54),height-0.709,freight_z+3.612)
	district.block(hook+Vector3(0,0.273,0),Vector3(1.142,0.654,1.242),BRASS)
	district.wheel(hook+Vector3(0,0.374,0.639),0.262,0.125,INK)
	neon.wheel(hook+Vector3(0,0.374,0.712),0.142,0.048,AMBER)
	var load := K.pivot(parent,"SkyFreight",hook)
	var rig := K.new()
	var status := K.new()
	for s in [-1,1]:
		rig.block(Vector3(0.359*s,-1.127,0),Vector3(0.062,2.376,0.069),BRASS,0.012,Vector3(0,0,0.302*s))
		rig.block(Vector3(0.721*s,-2.804,0),Vector3(0.19,1.112,1.279),BRASS,0.042)
	rig.block(Vector3(0,-2.804,0),Vector3(1.949,1.002,1.152),STEEL)
	rig.block(Vector3(0,-2.786,0.599),Vector3(0.882,0.621,0.127),INK)
	status.block(Vector3(0,-2.834,0.676),Vector3(0.353,0.293,0.049),AMBER,0.055,Vector3(0,0,PI/4))
	rig.finish(load,"Slings")
	status.finish(load,"CargoSeal",Vector3.ZERO,lights)
	loads.append(load)

func display(show: bool) -> void:
	close = show
	for piece in track:
		piece.position.y = -2.239 if show else 0.0

func move(clock: float) -> void:
	for i in train.size():
		var side := 1 if i%2 else -1
		var t := fposmod(clock*3.77+15.67+6.51*(i%2)-2.28*floori(i*0.5),30.0)-3.0
		var car := train[i]
		car.visible = t>0.0 and t<24.0
		if not car.visible:
			continue
		car.position = _route(side,t)+Vector3.UP*(-1.47 if close else 0.769)
		car.basis = Basis.looking_at(_route(side,t+0.535)-_route(side,t-0.535),Vector3.UP,true)
	for i in loads.size():
		loads[i].rotation.z = 0.107 * sin(clock * 1.31 + 0.73 + i * 0.9)
