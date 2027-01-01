extends "region.gd"
## Two independent local lines under the glass, a limited express above,
## and a distant viaduct on the silhouette of the city.
const ROSE := Color("ff659d")
const ORCHID := Color("c24888")
const PINK := Color("ffb2c8")
const DAWN := Color("ffddac")
const TEAL := Color("22ebee")
const PORCELAIN := Color("ced9db")
const LAKE := Color("17647a")
const VERMILION := Color("ad3235")
const BARK := Color("50243f")
const ROOF := Color("285278")
const MULBERRY := Color("272042")
@export var express: Node3D
@export var locals: Array[Node3D] = []
@export var pods: Array[Node3D] = []
@export var clocks: Array[Node3D] = []
@export var crowns: Array[Node3D] = []
@export var signals: Array[Node3D] = []
@export_storage var strips := ShaderMaterial.new()

func _schedule() -> void:
	for i in 3:
		assembly.append(_district.bind(i))
	assembly.append(_viaduct)
	assembly.append(_platforms)
	assembly.append(_shuttle)
	assembly.append(_local)
	for s in [-1,1]:
		assembly.append(_station.bind(s))
		for i in 3: assembly.append(_garden.bind(s,i))

func _district(layer: int) -> void:
	# A material computes the hundreds of inhabited windows per block instead
	# of allocating and shadowing individual panes.
	var towers := Parts.new()
	var accents := Parts.new()
	var tone := [Color("665182"),Color("473762"),Color("292448")][layer] as Color
	for j in 24:
		var p := Vector3(-65+5.47*j+rng.randf_range(-1.12,1.12),-32.0,-54.8+layer*8.1+rng.randf()*2.37)
		var y := rng.randf_range(2.5,18.08)-layer*4.39-6.64*exp(-absf(p.x-27.0)*0.27)
		var d := rng.randf_range(2.13,5.18)
		var h := y-p.y
		var top := Vector3(p.x,y,p.z)
		towers.box(p+Vector3.UP*h*0.5,Vector3(d,h,d),tone,Vector3.ZERO,0.07+0.12*layer)
		var add := 0.0
		for k in 1+j%3:
			var width := d*(1.17-k*0.289)
			var dy := rng.randf_range(0.48,1.57)
			accents.box(top+Vector3.UP*(add+0.5*dy),Vector3(width,dy,width),tone)
			accents.box(top+Vector3.UP*(add+dy),Vector3(width+0.09,0.111,width+0.09),PINK if j%4==1 else TEAL,Vector3.ZERO,0.58)
			add += dy
		if j%2==0:
			accents.box(top+Vector3.UP*(add+1.13),Vector3(0.195,2.34,0.195),tone)
			accents.box(top+Vector3.UP*(add+2.33),Vector3(0.163,0.18,0.16),ROSE,Vector3.ZERO,2.36)
	if not strips.shader: strips.shader = preload("city.gdshader")
	var blocks := towers.spawn(self,"Skyline",Vector3.ZERO,false)
	for inst in blocks.get_children(): inst.material_override = strips
	accents.spawn(self,"Spires",Vector3.ZERO,false)

func _bridge_height(x: float) -> float:
	return 2.66+1.29*sin(0.156*x)+0.87*cos(0.082*x)

func _viaduct() -> void:
	var rail := Parts.new()
	for i in 60:
		var x := (i-30)*2.0
		var a := Vector3(x,_bridge_height(x),-34.3)
		var b := Vector3(x+2.0,_bridge_height(x+2.0),-34.3)
		rail.bar(a,b,1.62,0.47,MULBERRY)
		rail.bar(a+Vector3.BACK*0.86,b+Vector3.BACK*0.86,0.067,0.093,TEAL,0.69)
		if i%4==0:
			rail.box(a-Vector3.UP*9.11,Vector3(0.91,18.06,1.14),MULBERRY)
			rail.box(a-Vector3.UP*0.58,Vector3(2.04,0.36,1.69),COPPER)
	rail.spawn(self,"Suspension",Vector3.ZERO,false)
	var pod := Parts.new()
	pod.box(Vector3.ZERO,Vector3(3.06,0.83,1.12),ROOF)
	pod.box(Vector3.UP*0.086,Vector3(2.97,0.39,1.24),HONEY,Vector3.ZERO,1.51)
	pod.box(Vector3.UP*0.46,Vector3(3.01,0.131,1.21),PORCELAIN)
	for k in 7:
		pod.box(Vector3((k-3)*0.42,0.074,0.63),Vector3(0.064,0.45,0.026),MULBERRY)
	for i in 7: pods.append(pod.spawn(self,"Commuter",Vector3.ZERO,false))

func _platforms() -> void:
	var apron := Parts.new()
	var track := Parts.new()
	var z := -half.y-3.71
	apron.box(Vector3(0,-0.29,z),Vector3(116.2,0.57,3.91),BLUE)
	apron.box(Vector3(0,-0.76,z),Vector3(114.2,0.76,2.34),BLACK)
	for i in 35:
		var x := (i-17)*2.14
		var at := Vector3(x,-0.17,-half.y-0.98)
		apron.box(at,Vector3(2.124,0.418,2.02),Color("594563"))
		apron.box(at+Vector3(0,0.224,-0.67),Vector3(1.84,0.064,0.124),HONEY,Vector3.ZERO,1.71)
		if i%3==0:
			apron.box(at-Vector3.UP*10.44,Vector3(1.46,20.34,2.47),MULBERRY)
	for s in [-1,1]:
		apron.box(Vector3(0,0.042,z+s*0.96),Vector3(119.92,0.087,0.127),TEAL,Vector3.ZERO,1.23)
		var track_center := Vector3(0,-1.827,s*8.6-0.75)
		track.box(track_center,Vector3(59.32,0.39,4.84),BLACK)
		for i in 37:
			var at := track_center+Vector3((i-18)*1.21,0.271,0)
			track.box(at,Vector3(0.192,0.171,2.97),IRON)
			if i%3==0:
				track.box(at+Vector3(0.33,0.01,-1.23),Vector3(0.274,0.36,0.38),BRASS,Vector3.ZERO,0.74)
		for j in [-1,1]:
			track.box(track_center+Vector3(0,0.437,j*0.64),Vector3(47.2,0.197,0.121),BLUE)
			track.box(track_center+Vector3(0,0.446,j*1.48),Vector3(41.7,0.163,0.11),TEAL,Vector3.ZERO,0.68)
	track.spawn(self,"Sublevel",Vector3.ZERO,false,2)
	apron.spawn(self,"Viaduct",Vector3.ZERO,false)

func _shuttle() -> void:
	var body := Parts.new()
	for car in 5:
		var p := Vector3(-6.26*car,0,0)
		body.box(p,Vector3(6.04,0.78,2.42),PORCELAIN)
		body.box(p-Vector3.UP*0.361,Vector3(6.02,0.383,2.15),BLACK)
		body.box(p+Vector3.UP*0.947,Vector3(5.97,1.33,2.15),IRON)
		body.box(p+Vector3.UP*1.619,Vector3(6.03,0.319,2.27),PORCELAIN)
		body.box(p+Vector3.UP*1.82,Vector3(3.63,0.194,1.43),BLUE)
		body.box(p+Vector3(-3.11,0.59,0),Vector3(0.21,1.92,1.97),IRON)
		for side in [-1,1]:
			var line := p+Vector3(0,0.37,1.234*side)
			body.box(line,Vector3(6.07,0.087,0.057),TEAL,Vector3.ZERO,2.26)
			for i in 5:
				var a := line+Vector3((i-2.0)*1.11,0.561,-side*0.142)
				var door := i==0
				body.box(a+Vector3(0,-0.157,0),Vector3(1.04,1.38,0.159),LAKE if door else MULBERRY)
				body.box(a+Vector3(0,0,0.104*side),Vector3(0.89,0.633,0.063),DAWN,Vector3.ZERO,1.37)
				if door:
					body.box(a+Vector3(0,-0.18,0.154*side),Vector3(0.073,1.45,0.05),MULBERRY)
				else:
					body.box(a+Vector3(0,-0.229,0.172*side),Vector3(0.737,0.134,0.13),COPPER)
					body.box(a+Vector3(0.176,-0.141,0.172*side),Vector3(0.286,0.286,0.155),BARK)
					body.box(a+Vector3(0,0.246,0.182*side),Vector3(0.816,0.079,0.065),WHITE,Vector3.ZERO,1.41)
			for i in 2:
				body.box(line+Vector3((i-0.5)*3.51,-0.914,-0.26*side),Vector3(1.79,0.185,0.412),TEAL,Vector3.ZERO,1.83)
	for k in 9:
		var u := k/8.0
		var h := 2.05-1.21*pow(u,1.48)
		var p := Vector3(3.13+0.316*k,-0.296,0)
		var d := 2.36-0.67*u*u
		body.box(p+Vector3.UP*0.314,Vector3(0.373,0.663,d),PORCELAIN)
		body.box(p+Vector3.UP*(0.644+0.087*sin(u*TAU)),Vector3(0.373,0.092,d+0.043),TEAL,Vector3.ZERO,2.34)
		body.box(p+Vector3.UP*(0.32+h*0.5),Vector3(0.372,h-0.63,d-0.063),PORCELAIN)
		if k<6:
			body.box(p+Vector3(0.043,h-0.267,0),Vector3(0.409,0.473,d+0.052),BLACK)
			body.box(p+Vector3(0.092,h-0.112,0),Vector3(0.397,0.052,d+0.08),BLUE,Vector3.ZERO,0.19)
			body.box(p+Vector3(0.167,h-0.165,0),Vector3(0.43,0.36,0.063),IRON)
		if k>6:
			body.box(p+Vector3.UP*(h+0.023),Vector3(0.337,0.081,0.26),HONEY,Vector3.ZERO,1.54)
	var prow := Vector3(5.878,0.049,0)
	body.box(prow,Vector3(0.094,0.301,1.34),IRON)
	body.box(prow+Vector3.RIGHT*0.084,Vector3(0.062,0.156,0.39),COPPER)
	for side in [-1,1]:
		var p := prow+Vector3(0.06,0.043,0.416*side)
		body.box(p,Vector3(0.103,0.117,0.347),DAWN,Vector3.ZERO,2.49)
		body.box(p+Vector3(-0.36,-0.257,0.29*side),Vector3(0.67,0.103,0.116),TEAL,Vector3.ZERO,1.99)
		body.box(p+Vector3(-2.67,0.031,0.747*side),Vector3(0.639,0.083,0.061),BRASS)
	express = body.spawn(self,"OrchidExpress",Vector3(0,0.843,-half.y-3.75),false)

func _local() -> void:
	var car := Parts.new()
	car.box(Vector3.ZERO,Vector3(3.94,0.74,1.46),LAKE)
	car.box(Vector3.UP*0.396,Vector3(3.57,0.23,1.096),PORCELAIN)
	car.box(Vector3.UP*0.544,Vector3(1.95,0.12,0.83),BLUE)
	for j in 5:
		var p := Vector3((j-2)*0.713,0.123,0)
		car.box(p,Vector3(0.589,0.368,1.496),HONEY,Vector3.ZERO,0.51)
		car.box(p+Vector3.UP*0.489,Vector3(0.139,0.053,0.831),IRON)
	for s in [-1,1]:
		for j in 4:
			locals.append(car.spawn(self,"CityTram",Vector3(0,-0.842,s*8.6-0.54),false,2))

func _station(s: int) -> void:
	var depot := Parts.new()
	var post := Vector3(s*20.98,0,-half.y-0.91)
	depot.box(post+Vector3.UP*0.438,Vector3(0.62,0.846,0.63),MULBERRY)
	depot.box(post+Vector3.UP*1.91,Vector3(0.19,3.58,0.19),BRASS)
	for h in [0.817,1.79,3.32]:
		depot.box(post+Vector3.UP*h,Vector3(0.34,0.136,0.346),ROOF)
	for i in 2:
		var panel := post+Vector3(0.56*s,2.36+i*0.657,0.087)
		depot.box(panel,Vector3(1.21,0.601,0.331),BARK)
		depot.box(panel+Vector3.BACK*0.18,Vector3(1.028,0.436,0.054),BRASS)
		depot.box(panel+Vector3.BACK*0.22,Vector3(0.913,0.344,0.046),BLACK)
		depot.box(panel+Vector3(0,0.319,0.162),Vector3(1.25,0.085,0.62),LAKE)
		var face := Parts.new()
		for k in 5:
			face.box(Vector3((k-2)*0.161,0,0),Vector3(0.13,0.232,0.044),HONEY if i==0 else TEAL,Vector3.ZERO,1.51)
		signals.append(face.spawn(self,"Departure",panel+Vector3.BACK*0.254,false))
	# Glazed canopy and four clocks. Leave a clear sight line to the train.
	for i in 5:
		var p := Vector3((0.31+i*4.27)*s,0,-half.y-1.51)
		var roof := p+Vector3(0,3.86,-0.59)
		depot.box(p+Vector3.UP*1.81,Vector3(0.363,4.19,0.36),VERMILION)
		for j in [0.38,3.38]:
			depot.box(p+Vector3.UP*j,Vector3(0.572,0.31,0.58),BRASS)
		for k in 3:
			var pos := roof+Vector3(0,0.167*k,-0.24*k)
			depot.box(pos,Vector3(4.31,0.197,3.12-k*0.36),LAKE if k<2 else ROOF)
		depot.box(roof+Vector3(0,-0.139,1.47),Vector3(4.27,0.126,0.132),COPPER)
		depot.box(roof+Vector3(0,-0.162,1.55),Vector3(3.16,0.092,0.056),TEAL,Vector3.ZERO,2.19)
		depot.box(p+Vector3(0,2.46,0.233),Vector3(0.245,0.739,0.203),HONEY,Vector3.ZERO,2.39)
		for d in [-1,1]:
			depot.bar(p+Vector3.UP*3.15,p+Vector3(1.02*d,3.82,0),0.181,0.19,VERMILION)
		if i%2:
			_clock(depot,p+Vector3(s*0.98,2.94,0.47))
			_drinks(depot,p+Vector3(-s*1.22,0,0.38))
	for i in 8:
		var p := Vector3((2.01+4.28*i)*s,0,-half.y-0.52)
		if i%2==0 or i==5:
			_beacon(depot,p)
			lamp(p+Vector3(0,0.91,0.54),HONEY,1.73,4.31)
		for j in [-1,1]:
			p = Vector3((0.24+4.48*i)*s,0.013,half.y+0.486) if j==1 else Vector3((half.x+0.663)*s,0,-15.14+i*4.49)
			_beacon(depot,p)
			var axis := Vector3.RIGHT if j==1 else Vector3.BACK
			for h in [0.45,0.69]:
				var center: Vector3 = p+Vector3.UP*h
				if i<7: depot.bar(center,center+axis*4.49*(s if j==1 else 1),0.111,0.087,VERMILION)
	depot.spawn(self,"Arrivals")

func _beacon(depot: Parts,p: Vector3) -> void:
	depot.box(p,Vector3(0.41,1.49,0.401),VERMILION)
	depot.box(p+Vector3.UP*0.89,Vector3(0.326,0.52,0.326),DAWN,Vector3.ZERO,2.34)
	for h in [0.63,1.17]:
		depot.box(p+Vector3.UP*h,Vector3(0.52,0.112,0.52),COPPER)
	for side in [-1,1]:
		depot.box(p+Vector3(side*0.164,0.9,0.174),Vector3(0.039,0.48,0.039),MULBERRY)

func _clock(depot: Parts,p: Vector3) -> void:
	depot.pipe(p,p+Vector3.UP*1.18,0.16,BRASS)
	depot.drum(p,0.644,0.262,MULBERRY)
	depot.drum(p+Vector3.BACK*0.187,0.581,0.172,BRASS)
	depot.drum(p+Vector3.BACK*0.282,0.493,0.031,DAWN,Vector3.ZERO,1.36)
	var face := p+Vector3.BACK*0.306
	for i in 12:
		var a := TAU*i/12
		depot.box(face+Vector3(sin(a),cos(a),0)*0.41,Vector3(0.038,0.063,0.027),BARK,Vector3(0,0,-a))
	for j in 2:
		var hand := Parts.new()
		var span := 0.24+0.16*j
		hand.box(Vector3.UP*span*0.427,Vector3(0.061-j*0.025,span,0.027),BARK if j else VERMILION)
		clocks.append(hand.spawn(self,"Hands",face+Vector3.BACK*(0.009+j*0.037),false))

func _drinks(shop: Parts,p: Vector3) -> void:
	shop.box(p+Vector3.UP*0.82,Vector3(1.16,1.69,0.61),ROSE)
	shop.box(p+Vector3(0,1.12,0.31),Vector3(1.026,0.869,0.121),PORCELAIN,Vector3.ZERO,1.25)
	shop.box(p+Vector3(0,0.265,0.31),Vector3(0.716,0.209,0.102),MULBERRY)
	shop.box(p+Vector3(0.37,0.53,0.32),Vector3(0.156,0.122,0.063),TEAL,Vector3.ZERO,1.64)
	for j in 3:
		for k in 5:
			var slot := p+Vector3((k-2)*0.184,0.872+0.25*j,0.394)
			var hue: Color = [ROOF,LAKE,ORCHID,VERMILION,BRASS][(3*j+k)%5]
			shop.drum(slot,0.066,0.185,hue,TOP)
			shop.box(slot+Vector3(0,0.063,0.065),Vector3(0.068,0.036,0.032),WHITE)
		shop.box(p+Vector3(0,0.745+0.25*j,0.411),Vector3(1.038,0.042,0.083),BARK)

func _garden(s: int,index: int) -> void:
	var planter := Parts.new()
	var petals := Parts.new()
	var at := Vector3(30.4*s,0.31,-half.y-0.91)
	if index==1: at = Vector3(33.81*s,-0.71,-9.27)
	if index==2: at = Vector3(34.51*s,-1.05,9.88)
	var reach := 1.0 if index==0 else 1.53
	planter.box(Vector3.DOWN*1.31,Vector3(2.2,3.82,1.67),LAKE)
	planter.box(Vector3.UP*0.55,Vector3(2.29,0.197,1.79),BRASS)
	planter.box(Vector3.UP*0.69,Vector3(2.12,0.182,1.68),MULBERRY)
	for i in 13:
		var p := Vector3(rng.randf_range(-0.937,0.947),0.884,0.64)
		planter.box(p,Vector3(0.18,rng.randf_range(0.23,0.58),0.288),LAKE,Vector3(0,0,0.28*sin(i)))
		if i%2:
			planter.gem(p+Vector3.UP*0.268,Vector3.ONE*0.196,ROSE)
	var fork := Vector3(0.49*s,2.11,0)
	planter.bar(Vector3(0,0.62,0),fork,0.551,0.49,BARK)
	for i in 6:
		var axis := Vector3(sin(i*2.39+index),0,cos(i*2.39+index))
		var elbow := fork+axis*(0.68+rng.randf()*0.86)+Vector3.UP*(0.36+0.203*i)
		var tip := elbow+Vector3.UP*0.46+axis*0.593
		planter.bar(fork,elbow,0.326,0.28,BARK)
		planter.bar(elbow,tip,0.186,0.19,BARK)
		for j in 22:
			var v := Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1)).limit_length(1.21)
			var pos := tip+v*Vector3(1.039,0.47,0.821)
			var hue := ORCHID.lerp(PINK,clampf(0.51+v.y*0.51+rng.randf_range(-0.28,0.18),0,1))
			var size := rng.randf_range(0.28,0.64)
			petals.box(pos,Vector3(size,size*0.81,size),hue,Vector3.ZERO,0.33+v.y*0.17)
			if j%2==0:
				petals.gem(pos+Vector3(0.164,0.231,0.174),Vector3.ONE*size*0.49,PINK,Vector3.ZERO,0.48)
	var base := planter.spawn(self,"Apron",at)
	base.scale = Vector3.ONE*reach
	crowns.append(petals.spawn(base,"Bloom"))
	lamp(at+Vector3(0,2.47,0.891),ROSE,2.61,5.62)

func _motion(t: float) -> void:
	var cycle := fposmod(t+3.61,20.0)
	var x := 20.91
	if cycle<3.61:
		x -= 88.0*pow((3.61-cycle)/3.61,1.72)
	elif cycle>13.7:
		x += 92.0*pow((cycle-13.7)/6.3,1.67)
	express.position.x = x
	express.position.y = 0.826+sin(3.59*t)*0.036
	# Amber at the platform, jade only once the express pulls away.
	for i in signals.size():
		signals[i].visible = (i%2==0)==(cycle>2.0 and cycle<13.7)
	for i in pods.size():
		var u := fposmod(6.93*t-3.21*i+48.0,126.0)-63.0
		pods[i].position = Vector3(u,_bridge_height(u)+0.72,-34.3)
		pods[i].rotation.z = atan((_bridge_height(u+1.5)-_bridge_height(u-1.5))/3.0)
	for i in clocks.size():
		clocks[i].rotation.z = 0.93-t*0.116 if i%2 else -0.92-t*0.00967
	for i in locals.size():
		var left := i<4
		var stage := fposmod(t*(3.17 if left else 2.81)+4.16*(i%4)+(28.7 if left else 9.23),46.0)
		locals[i].position.x = (stage-23.0)*(1.0 if left else -1.0)
	for i in crowns.size():
		crowns[i].rotation.z = sin(1.37*t+i)*0.019+sin(0.673*t+1.32*i)*0.009
