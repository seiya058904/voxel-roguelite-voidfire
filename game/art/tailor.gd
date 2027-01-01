extends RefCounted
## Repair crew dress. The lens, capacitor and silk each have a single moving
## surface. Gold and leather that do not move share the nearest rigid part.
const K := preload("kit.gd")
const WINE := Color("8e0e27")
const FIRE := Color("e7192e")
const BERRY := Color("bc1024")
const SADDLE := Color("693431")
const LEATHER := Color("3e2024")
const STEEL := Color("292034")
const GOLD := Color("ffbf31")
const BRASS := Color("c27119")
const BOIL := Color("ffefb2")
const INK := Color("160f21")
const ROWS := 18
const FOLD_ROWS := 13
const STEP := 1.932 / ROWS
const PIN := Vector3(0.473,0.831,-0.378)
const DRIVE := Vector3(0,0.424,-0.662)
var pack: MeshInstance3D
var silk := ShaderMaterial.new()
var tassel: MeshInstance3D
var seam := PackedVector3Array()
var short_seam := PackedVector3Array()
var crossways := PackedVector3Array()
var slots := 1
var wind := Vector2.ZERO
var gust := Vector2.ZERO
var glow := 0.0

func reset() -> void:
	wind = Vector2.ZERO
	gust = Vector2.ZERO
	glow = 0.0
	slots = 1

func step(dt: float, run: float, turn: float) -> void:
	# Let the free end carry past a sharp turn. Two scalar damped springs
	# solved for arbitrary dt, with a longer response than the torso.
	var distance := wind-Vector2(run,turn)
	var spring := gust+distance*11.0
	var decay := exp(-11.0*dt)
	wind += (distance+spring*dt)*decay-distance
	gust = (gust-11.0*spring*dt)*decay
	glow *= exp(-7.7*dt)

func animate(clock: float, speed: float, kick: Vector2, impact: float, fall := 0.0, jump := 0.0) -> void:
	var rush := lerpf(wind.x,speed,0.36)
	var burn := clampf(glow+0.096*(1.0+sin(clock*4.75)),0.0,1.0)
	pack.set_instance_shader_parameter(&"drive",Vector4(slots,rush,burn,impact))
	var arc := clock*2.97
	var yaw := lerpf(0.341,1.49,rush)+wind.y*0.76+kick.x
	var sweep := 0.144*sin(clock*2.11)-gust.y*0.046
	var lift := 0.176*jump+0.136*impact
	seam[0] = PIN
	short_seam[0] = PIN+Vector3(0.012,0.027,-0.058)
	var drag := clampf(0.053*gust.y-0.32*kick.x,-0.215,0.215)
	for i in ROWS+1:
		var u := i / float(ROWS)
		var pull := smoothstep(0.02,0.55,u)
		var wave := arc-7.31*u
		var phi := lerpf(1.149,yaw+sweep*sin(wave),pull)
		var pitch := (0.321+0.284*pull-0.132*rush)*sin(wave-1.43)
		pitch += 0.163*cos(arc*0.635-3.83*u) + lift - 0.063 - 0.014*gust.x
		pitch += kick.y*0.87
		pitch = lerpf(pitch,-1.035+0.255*u+0.458*smoothstep(0.85,1.0,u),fall*smoothstep(0.02,0.31,u))
		phi = lerpf(phi,0.282,fall*pull)
		var tangent := Vector3(cos(phi)*cos(pitch),sin(pitch),-sin(phi)*cos(pitch))
		var roll := 0.368*sin(wave+0.32)+0.079+0.394*rush
		var up := Vector3.UP.slide(tangent).normalized().rotated(tangent,roll)
		crossways[i] = up
		if i<ROWS: seam[i+1] = seam[i]+tangent*STEP
		if i<FOLD_ROWS:
			# Fold the shorter end up from the knot. It reacts sooner to
			# turns but its tip still has the same fixed link length.
			var sway := clock*4.31-4.1*i/FOLD_ROWS
			var angle := (0.366+0.219*sin(sway))*(1.0-fall)+0.13*fall
			var side := (0.17+drag+0.137*cos(sway))*(1.0-fall)
			var short_dir := (tangent+up*angle-tangent.cross(up)*side).normalized()
			short_seam[i+1] = short_seam[i]+short_dir*STEP
	silk.set_shader_parameter(&"seam",seam)
	silk.set_shader_parameter(&"short_seam",short_seam)
	silk.set_shader_parameter(&"crossways",crossways)
	tassel.position = seam[ROWS]-crossways[ROWS]*0.124
	tassel.rotation = Vector3(rush*1.089+0.285*sin(arc-1.78)+jump*0.381-0.053*gust.x,
		0.27+0.85*sin(arc*0.41),0.189+0.386*sin(arc-2.84)+wind.y*0.59-0.08*gust.y)

func settle(basis: Basis, height: float) -> void:
	# The pendant falls sideways on touching the ground. Work in torso space
	# so the end of the silk and the hinge at the top of the knot stay one.
	var up := basis.inverse()*Vector3.UP
	var y := height+tassel.position.dot(up)
	var allowable := clampf((y-0.081)/0.389,-0.5,1.0)
	var down := tassel.basis*Vector3.DOWN
	var amount := -down.dot(up)
	if amount<=allowable: return
	var away := Vector3(0.84,0,-0.44).slide(up).normalized()
	var side := down.slide(up).lerp(away,smoothstep(0.0,0.61,amount-allowable)).normalized()
	var roll := side*sqrt(maxf(0.0,1.0-allowable*allowable))-up*allowable
	tassel.basis = Basis(Quaternion(down,roll))*tassel.basis

func mount(torso: Node3D, jacket: K) -> void:
	jacket.block(Vector3(0,0.784,0),Vector3(1.245,0.222,1.016),WINE,0.093,Vector3(0,0,0.037),0.043)
	jacket.block(Vector3(0,0.811,0.012),Vector3(1.294,0.172,0.992),FIRE,0.063,Vector3(0,0.041,-0.052),0.052)
	jacket.block(Vector3(-0.081,0.793,0.5),Vector3(1.032,0.153,0.141),BERRY,0.053,Vector3(0,-0.023,-0.105),0.043)
	jacket.block(Vector3(0.073,0.762,0.493),Vector3(0.946,0.115,0.116),FIRE,0.048,Vector3(-0.04,0.098,0.134),0.041)
	# Crossed turns of the neck wrap join in a stepped fold below the chin.
	jacket.profile(Vector3(0,0.724,0.53),PackedVector2Array([
		Vector2(-0.43,0.004),Vector2(-0.122,-0.162),Vector2(0.297,0.05),
		Vector2(0.14,0.11),Vector2(-0.418,0.087)]),0.107,BERRY,Vector3.ZERO,0.012)
	jacket.block(Vector3(0.195,0.738,0.567),Vector3(0.656,0.092,0.071),FIRE,0.028,Vector3(0,0.059,0.344))
	jacket.block(PIN,Vector3(0.349,0.291,0.306),BERRY,0.099,Vector3(0.093,0.291,-0.313),0.049)
	_power(torso,jacket)
	_scarf(torso)

func _power(torso: Node3D, jacket: K) -> void:
	jacket.block(Vector3(0,0.426,-0.468),Vector3(0.934,0.653,0.313),SADDLE,0.077)
	jacket.block(Vector3(0,0.421,-0.617),Vector3(0.874,0.641,0.146),LEATHER,0.079)
	for side in [-1,1]:
		jacket.block(Vector3(0.452*side,0.426,-0.532),Vector3(0.082,0.61,0.235),BRASS,0.024)
		jacket.block(Vector3(0.382*side,0.426,-0.632),Vector3(0.079,0.565,0.164),SADDLE,0.021)
	var disk := K.new()
	disk.surface.set_uv(Vector2.ZERO)
	disk.wheel(Vector3.ZERO,0.319,0.186,INK,Vector3.ZERO,12)
	disk.wheel(Vector3.FORWARD*0.089,0.254,0.132,BRASS,Vector3.ZERO,12)
	disk.wheel(Vector3.FORWARD*0.15,0.203,0.089,GOLD,Vector3.ZERO,12)
	disk.wheel(Vector3.FORWARD*0.176,0.163,0.086,STEEL,Vector3.ZERO,12)
	disk.surface.set_uv(Vector2(0,1))
	disk.wheel(Vector3.FORWARD*0.209,0.116,0.062,K.CYAN,Vector3.ZERO,12)
	for i in 6:
		var angle := TAU*i/6.0
		var turn := Vector3(0,0,angle)
		var spoke := Vector3(-sin(angle),cos(angle),0)
		var length := 0.178 if i%3==0 else 0.266
		var at := spoke*(0.235+length*0.5)
		disk.surface.set_uv(Vector2(i+1,0))
		disk.block(at+Vector3.FORWARD*0.05,Vector3(0.19,length+0.04,0.142),BRASS,0.035,turn)
		disk.block(at+Vector3.FORWARD*0.127,Vector3(0.164,length,0.079),GOLD,0.024,turn)
		disk.block(at+Vector3.FORWARD*0.163,Vector3(0.093,length-0.063,0.033),SADDLE,0.018,turn)
		disk.surface.set_uv(Vector2(i+1,1))
		disk.block(at+Vector3.FORWARD*0.18,Vector3(0.062,length-0.098,0.023),K.CYAN,0.009,turn)
		disk.block(spoke*0.185+Vector3.FORWARD*0.217,Vector3(0.029,0.044,0.018),K.CYAN,0.003,turn)
	var power := ShaderMaterial.new()
	power.shader = preload("dynamo.gdshader")
	pack = disk.finish(torso,"SixSockets",DRIVE,power)
	pack.extra_cull_margin = 0.07

func _hem(ribbon: SurfaceTool, rows: int, first: int) -> int:
	var section := PackedVector2Array([Vector2(-1.0,-0.019),Vector2(-0.934,0.006),
		Vector2(-0.65,0.013),Vector2(-0.21,0.006),Vector2(0.59,0.024),Vector2(0.95,0.007),Vector2(1.0,-0.017)])
	for i in rows+1:
		var u := i/float(rows)
		var width := 0.118+0.085*smoothstep(0.06,0.47,u)-0.064*smoothstep(0.86,1.0,u)
		if first>0: width *= 0.78
		for j in section.size():
			var side := section[j]
			var prev := section[maxi(0,j-1)]
			var next := section[mini(j+1,section.size()-1)]
			ribbon.set_uv(Vector2(u if first==0 else u+2.0,side.x*0.5+0.5))
			ribbon.set_normal(Vector3(0,prev.y-next.y,(next.x-prev.x)*width).normalized())
			ribbon.add_vertex(Vector3(i*STEP,side.x*width,side.y))
			if i>0 and j>0:
				var id := first+i*section.size()+j
				var back := id-section.size()
				for index in [back-1,back,id-1,id-1,back,id]:
					ribbon.add_index(index)
	return first+(rows+1)*section.size()

func _scarf(torso: Node3D) -> void:
	seam.resize(ROWS+1)
	short_seam.resize(FOLD_ROWS+1)
	crossways.resize(ROWS+1)
	var ribbon := SurfaceTool.new()
	ribbon.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first := _hem(ribbon,ROWS,0)
	_hem(ribbon,FOLD_ROWS,first)
	var piece := MeshInstance3D.new()
	piece.name = "Brocade"
	piece.mesh = ribbon.commit()
	silk.shader = preload("brocade.gdshader")
	piece.material_override = silk
	piece.custom_aabb = AABB(PIN-2.19*Vector3.ONE,Vector3.ONE*4.38)
	torso.add_child(piece)
	var bob := K.new()
	for i in 2:
		var center := Vector3.DOWN*(0.044+0.082*i)
		var frame := Basis(Vector3.UP,i*PI/2.0)
		for side in [-1,1]:
			bob.block(center+frame.x*0.037*side,Vector3(0.022,0.083,0.024),BRASS,0.006,frame.get_euler())
			bob.block(center+frame.y*0.043*side,Vector3(0.089,0.027,0.031),GOLD,0.009,frame.get_euler())
	bob.wheel(Vector3.DOWN*0.188,0.059,0.074,BERRY,Vector3(-PI/2,0,0))
	bob.block(Vector3.DOWN*0.263,Vector3(0.155,0.151,0.154),GOLD,0.027)
	bob.block(Vector3.DOWN*0.316,Vector3(0.181,0.062,0.18),BRASS,0.014)
	bob.block(Vector3.DOWN*0.334,Vector3(0.187,0.036,0.185),GOLD,0.011)
	bob.wheel(Vector3.DOWN*0.351,0.047,0.036,WINE,Vector3(-PI/2,0,0))
	tassel = bob.finish(torso,"Tassel")

func optics(head: Node3D, frame: K) -> void:
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Front mounting leans across one brow. The far strap wraps over the
	# crown, passing through a brass adjustment buckle before the back seam.
	frame.block(Vector3(-0.095,1.108,0.288),Vector3(0.434,0.093,0.187),LEATHER,0.029,Vector3(0,-0.443,0.051))
	frame.block(Vector3(-0.386,1.106,-0.122),Vector3(0.187,0.091,0.872),SADDLE,0.026,Vector3(0,0.481,0))
	frame.block(Vector3(-0.394,1.155,-0.134),Vector3(0.244,0.062,0.165),GOLD,0.017,Vector3(0,0.481,0))
	frame.block(Vector3(-0.394,1.19,-0.134),Vector3(0.151,0.039,0.101),LEATHER,0.015,Vector3(0,0.481,0))
	frame.block(Vector3(-0.605,1.037,-0.516),Vector3(0.187,0.146,0.193),LEATHER,0.025,Vector3(-0.64,0.482,0))
	frame.block(Vector3(-0.468,0.866,-0.577),Vector3(0.159,0.434,0.079),LEATHER,0.026,Vector3(0,0,0.611))
	frame.block(Vector3(0.201,0.726,-0.571),Vector3(1.19,0.157,0.084),SADDLE,0.029,Vector3(0,0,0.047))
	frame.block(Vector3(0.078,0.721,-0.619),Vector3(0.271,0.197,0.069),GOLD,0.026,Vector3(0,0,0.047))
	frame.block(Vector3(0.081,0.721,-0.659),Vector3(0.183,0.102,0.032),LEATHER,0.013,Vector3(0,0,0.047))
	frame.block(Vector3(0.152,0.729,-0.691),Vector3(0.137,0.052,0.033),BRASS,0.006,Vector3(0,0,0.047))
	for i in 3:
		frame.wheel(Vector3(-0.294+i*0.087,0.704+i*0.004,-0.62),0.021,0.015,INK)
	frame.block(Vector3(0.78,0.993,0.329),Vector3(0.108,0.153,0.363),LEATHER,0.036,Vector3(0.518,-0.19,-0.44))
	frame.block(Vector3(0.824,1.012,0.323),Vector3(0.113,0.167,0.097),GOLD,0.022,Vector3(0.633,-0.44,-0.475))
	frame.block(Vector3(0.803,0.867,0.123),Vector3(0.114,0.145,0.305),SADDLE,0.021,Vector3(-0.229,0,0))
	frame.block(Vector3(0.369,1.178,0.48),Vector3(0.243,0.097,0.128),SADDLE,0.036,Vector3(0,0,-0.292))
	for i in 2:
		var center := Vector3(0.143+i*0.434,1.216-i*0.121,0.418)
		var angle := Vector3(-0.652+0.121*i,0.142+0.232*i,-0.288)
		var basis := Basis.from_euler(angle)
		frame.wheel(center-basis.z*0.063,0.233,0.133,LEATHER,angle,12)
		frame.wheel(center,0.222,0.079,SADDLE,angle,12)
		frame.wheel(center+basis.z*0.054,0.211,0.096,BRASS,angle,12)
		frame.wheel(center+basis.z*0.088,0.203,0.054,GOLD,angle,12)
		frame.wheel(center+basis.z*0.107,0.161,0.021,BRASS,angle,12)
		for j in 12:
			var a := (j+0.5)*TAU/12
			var rim := Vector3(cos(a),sin(a),0)
			if j%3==1:
				frame.block(center+basis*(rim*0.201+Vector3.BACK*0.054),
					Vector3(0.046,0.062,0.081),BOIL,0.009,(basis*Basis(Vector3.BACK,a)).get_euler())
			elif j%3==0:
				frame.block(center+basis*(rim*0.174+Vector3.BACK*0.114),
					Vector3(0.035,0.027,0.013),BRASS,0.005,(basis*Basis(Vector3.BACK,a)).get_euler())
			for t in [Vector3.ZERO,rim.rotated(Vector3.BACK,TAU/12),rim]:
				glass.set_normal(basis.z)
				glass.set_uv(Vector2(t.x,t.y))
				glass.add_vertex(center+basis*(t*0.148+Vector3.BACK*0.119))
	var lens := MeshInstance3D.new()
	lens.name = "Amber"
	lens.mesh = glass.commit()
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("goggles.gdshader")
	lens.material_override = enamel
	head.add_child(lens)
