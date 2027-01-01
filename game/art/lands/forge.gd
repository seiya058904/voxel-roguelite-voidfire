extends "region.gd"
## Dragon smelters on the north wall feed the underground line. The flywheels,
## downstroke and the orange-hot billet share a single mechanical phase.
const RED := Color("9e2f26")
const OXIDE := Color("541f27")
const FIRE := Color("ff720a")
const FLARE := Color("ffd261")
const STONE := Color("323343")
@export var wheels: Array[Node3D] = []
@export var hammers: Array[Node3D] = []
@export var stock: Array[Node3D] = []
@export var cages: Array[Node3D] = []
@export var furnace: Array[OmniLight3D] = []

func _schedule() -> void:
	assembly.append(_mountains)
	assembly.append(_wall)
	assembly.append(_casting_line)
	for side in [-1,1]:
		for x in [10.0,23.75]:
			assembly.append(_dragon.bind(Vector3(side*x,0,-half.y-2.97)))
		for i in 2:
			assembly.append(_press.bind(Vector3((16.9+i*13.06)*side,0,-half.y-2.75)))
		assembly.append(_bridge.bind(side))
	assembly.append(_gyroscope)

func _mountains() -> void:
	var ash := Parts.new()
	var volcano := Parts.new()
	for i in 81:
		var x := -59.0+i*1.52
		var h := 4.1+sin(i*0.311)*2.8+rng.randf_range(-1.1,1.5)
		ash.gem(Vector3(x,-15+h,-45),Vector3(4.61,29,7.13),Color("182842"))
		for k in 4:
			var q := Vector3(x+0.52*k,h*0.98-7-rng.randf()*2,-37+k)
			ash.gem(q,Vector3(1.82,12,3.9),Color("222e45") if k%2 else STONE)
		if i%6==0:
			var p := Vector3(x+1.2,-3.14,-35.6)
			var tall := 4.5+float(i%5)
			volcano.drum(p+Vector3.UP*tall*0.5,1.26,tall,IRON,TOP)
			volcano.drum(p+Vector3.UP*tall,1.33,0.76,BRASS,TOP)
			volcano.drum(p+Vector3.UP*(tall-1.35),1.28,0.36,FIRE,TOP,1.16)
	ash.spawn(self,"BrokenBasalt",Vector3.ZERO,false)
	volcano.spawn(self,"HighStacks",Vector3.ZERO,false)

func _wall() -> void:
	var row := Parts.new()
	row.box(Vector3(0,-3.0,-half.y-4.0),Vector3(74,5.9,7.78),IRON)
	for i in 18:
		var x := i*4.1-34.85
		var at := Vector3(x,0,-half.y-4.67)
		row.box(at+Vector3.UP*1.57,Vector3(4.08,3.14,2.14),STONE)
		for j in 3:
			row.box(at+Vector3(0,0.36+j*1.09,1.02),Vector3(3.94,0.94,0.21),BLACK)
		row.box(at+Vector3(0,3.07,0),Vector3(4.1,0.46,3.04),BLUE)
		var y := 1.2+0.42*(i%2)
		row.pipe(at+Vector3(-2.11,y,1.59),at+Vector3(2.11,y,1.59),0.48,FIRE,2.22)
		for s in [-1,1]:
			row.drum(at+Vector3(s*1.69,y,1.59),0.36,0.32,COPPER,SIDE)
			row.drum(at+Vector3(s*1.57,y,1.59),0.37,0.068,BRASS,SIDE)
			row.box(at+Vector3(s*1.8,1.51,1.23),Vector3(0.37,3.57,0.49),BLUE)
		if i%2==0:
			_stack(row,at+Vector3(-0.83,2.85,-1.84),3.54+i%3)
	row.spawn(self,"KilnWall")

func _stack(m: Parts,p: Vector3,h: float) -> void:
	m.drum(p+Vector3.UP*h*0.5,0.88,h,STONE,TOP)
	for y in [0.51,h-1.64,h-0.39]:
		m.drum(p+Vector3.UP*y,1.04,0.26,COPPER,TOP)
		m.drum(p+Vector3.UP*(y-0.18),1.01,0.12,BLACK,TOP)
	for i in 12:
		var a := TAU*i/12
		m.box(p+Vector3(sin(a)*0.89,h-1.01,cos(a)*0.89),Vector3(0.148,0.76,0.08),FIRE,Vector3(0,a,0),1.91)
	m.drum(p+Vector3.UP*h,0.97,0.143,IRON,TOP)
	m.drum(p+Vector3.UP*(h+0.081),0.79,0.065,HONEY,TOP,1.83)

func _dragon(at: Vector3) -> void:
	var face := Parts.new()
	face.box(Vector3(0,1.44,-0.36),Vector3(5.57,3.11,2.49),OXIDE)
	face.box(Vector3(0,0.832,0.97),Vector3(2.73,1.94,0.44),BLACK)
	face.box(Vector3(0,0.74,1.22),Vector3(2.31,1.53,0.11),FIRE,Vector3.ZERO,4.17)
	for i in 11:
		face.box(Vector3((i-5)*0.184,0.58,1.33),Vector3(0.113,1.1+0.43*sin(i*4.19),0.063),HONEY,Vector3.ZERO,3.7)
	face.box(Vector3(0,0.024,1.78),Vector3(2.28,0.098,1.04),FIRE,Vector3.ZERO,2.55)
	for s in [-1,1]:
		face.box(Vector3(s*2.11,1.61,0.73),Vector3(1.49,3.42,1.3),IRON)
		face.box(Vector3(s*1.75,1.0,1.46),Vector3(0.61,2.02,0.56),RED)
		for h in [0.15,1.73]:
			face.box(Vector3(1.75*s,h,1.47),Vector3(0.82,0.26,0.67),BRASS)
		face.box(Vector3(s*1.05,2.786,1.18),Vector3(2.19,1.39,1.21),RED,Vector3(0,0,0.19*s))
		face.box(Vector3(s*1.25,2.61,1.83),Vector3(1.36,0.5,0.18),BLACK,Vector3(0,0,0.31*s))
		face.box(Vector3(s*1.25,2.62,1.98),Vector3(0.88,0.223,0.14),HONEY,Vector3(0,0,0.34*s),3.8)
		face.box(Vector3(s*1.38,3.05,1.97),Vector3(2.35,0.31,0.32),BRASS,Vector3(0,0,0.315*s))
		face.bar(Vector3(s*1.33,3.48,1.3),Vector3(s*2.42,4.53,0.47),0.44,0.57,BRASS)
		face.bar(Vector3(s*2.34,4.49,0.47),Vector3(s*2.61,5.16,0.21),0.27,0.32,HONEY)
		for j in 3:
			face.box(Vector3(s*(2.17+j*0.193),2.24-j*0.386,1.76),Vector3(0.93,0.34,0.28),COPPER,Vector3(0,0,s*0.26))
		face.box(Vector3(0.51*s,2.18,2.07),Vector3(1.15,0.63,0.79),RED)
		face.box(Vector3(0.6*s,2.26,2.5),Vector3(0.41,0.24,0.123),BLACK)
		face.box(Vector3(0.95*s,1.47,1.84),Vector3(0.29,0.62,0.37),WHITE,Vector3(0,0,-0.23*s))
		face.bar(Vector3(0.86*s,1.8,2.10),Vector3(2.36*s,1.38,2.22),0.139,0.115,BRASS)
		face.bar(Vector3(2.36*s,1.38,2.22),Vector3(2.91*s,1.6,2.12),0.131,0.13,BRASS)
		face.bar(Vector3(2.91*s,1.6,2.12),Vector3(2.91*s,1.99,2.12),0.14,0.12,BRASS)
	face.box(Vector3(0,3.48,1.34),Vector3(0.84,0.87,0.53),COPPER,Vector3(0,0,PI/4))
	face.box(Vector3(0,3.48,1.65),Vector3(0.47,0.47,0.19),FIRE,Vector3(0,0,PI/4),2.6)
	face.box(Vector3(0,1.79,1.94),Vector3(2.38,0.19,0.49),BRASS)
	for s in [-1,1]:
		for stud in 4:
			face.drum(Vector3(s*(0.61+0.46*stud),2.807+0.147*stud,2.154),0.068,0.083,HONEY)
		face.box(Vector3(0.6*s,2.26,2.582),Vector3(0.26,0.078,0.088),FIRE,Vector3.ZERO,1.7)
		face.box(Vector3(s*1.28,2.36,1.962),Vector3(1.29,0.064,0.08),COPPER,Vector3(0,0,s*0.27))
	var head := face.spawn(self,"Dragon",at)
	if absf(at.x)>18.0:
		head.scale = Vector3.ONE*0.82
	furnace.append(lamp(at+Vector3(0,0.87,2.13),FIRE,5.18,6.47))

func _press(at: Vector3) -> void:
	var mold := Parts.new()
	mold.box(Vector3(0,0.26,0),Vector3(3.07,0.71,2.28),IRON)
	mold.box(Vector3(0,0.605,0),Vector3(2.47,0.138,2.07),COPPER)
	mold.box(Vector3(0,0.773,0),Vector3(1.71,0.225,1.41),HONEY,Vector3.ZERO,2.74)
	for side in [-1,1]:
		mold.box(Vector3(1.47*side,2.535,-0.42),Vector3(0.47,5.15,1.47),IRON)
		for i in 6:
			mold.box(Vector3(1.47*side,i*0.79+0.43,0.31),Vector3(0.53,0.17,0.17),BRASS,Vector3(0,0,PI/5))
	mold.box(Vector3(0,5,0),Vector3(3.75,0.49,1.71),BLUE)
	mold.drum(Vector3(0,4.74,0),0.76,0.69,COPPER,TOP)
	mold.spawn(self,"Press",at)
	var hammer := Parts.new()
	hammer.drum(Vector3(0,1.61,0),0.42,3.37,BRASS,TOP)
	hammer.box(Vector3.ZERO,Vector3(2.27,1.01,1.72),STONE)
	hammer.box(Vector3(0,0.38,0),Vector3(2.34,0.21,1.81),COPPER)
	hammer.box(Vector3(0,-0.39,0),Vector3(2.34,0.17,1.81),BLUE)
	hammer.box(Vector3(0,0,0.89),Vector3(0.42,0.42,0.096),HONEY,Vector3(0,0,PI/4),0.68)
	hammers.append(hammer.spawn(self,"Hammer",at))

func _gear(at: Vector3,r: float,yaw := 0.0) -> void:
	var rim := Parts.new()
	rim.ring(Vector3.ZERO,r,0.45,0.34,BRASS,28)
	rim.ring(Vector3.ZERO,r-0.22,0.41,0.119,COPPER,24)
	for i in 16:
		var a := i*PI/8
		rim.box(Vector3.UP.rotated(Vector3.BACK,a)*(r+0.234),Vector3(0.23,0.31,0.49),BRASS,Vector3(0,0,a))
		if i%2==0:
			rim.box(Vector3.UP.rotated(Vector3.BACK,a)*r*0.49,Vector3(0.18,r*0.78,0.265),COPPER,Vector3(0,0,a))
	rim.drum(Vector3.ZERO,0.53,0.68,IRON)
	rim.drum(Vector3.ZERO,0.339,0.744,HONEY)
	var wheel := rim.spawn(self,"Flywheel",at)
	wheel.rotation.y = yaw
	wheels.append(wheel)

func _bridge(side: int) -> void:
	var bank := Parts.new()
	var x := (half.x+2.9)*side
	bank.box(Vector3(x,-1.366,0),Vector3(5.54,2.56,half.y*2),IRON)
	for i in 6:
		var p := Vector3(x,0,i*6.84-16.84)
		_stack(bank,p+Vector3(side,0,0),2.53+(i%2)*1.75)
		_gear(p+Vector3(-1.35*side,1.54,0),1.38,-side*1.19)
		bank.bar(p+Vector3(0,1.53,0),p+Vector3(-2.39*side,1.53,0),0.35,0.35,BRASS)
		bank.pipe(p+Vector3(0,0.46,-3.6),p+Vector3(0,0.46,3.4),0.51,FIRE,1.71)
		bank.drum(p+Vector3(0,0.46,-2.3),0.41,0.19,COPPER)
	bank.spawn(self,"Pumps")

func _casting_line() -> void:
	var pit := Parts.new()
	var billet := Parts.new()
	billet.box(Vector3.ZERO,Vector3(1.41,0.273,0.984),COPPER,Vector3.ZERO,0.53)
	billet.box(Vector3.UP*0.161,Vector3(1.173,0.074,0.84),FIRE,Vector3.ZERO,0.86)
	for side in [-1,1]:
		billet.box(Vector3(0.23*side,0.206,0),Vector3(0.052,0.038,0.46),HONEY,Vector3(0,side*0.37,0),0.42)
		billet.box(Vector3(0.63*side,0.084,0),Vector3(0.091,0.132,0.901),FLARE,Vector3.ZERO,0.84)
	for side in [-1,1]:
		var p := Vector3(13.0*side,-1.37,-0.83)
		pit.box(p,Vector3(14.11,0.48,5.6),BLACK)
		for j in 26:
			pit.drum(p+Vector3(j*0.54-6.75,0.42,0),0.214,2.04,BLUE if j%2 else IRON)
		for edge in [-1,1]:
			pit.box(p+Vector3(0,0.48,edge*1.18),Vector3(13.51,0.25,0.18),COPPER)
			pit.box(p+Vector3(0,0.61,edge*1.17),Vector3(13.51,0.065,0.08),FIRE,Vector3.ZERO,1.34)
			for k in 8:
				var clamp_at := p+Vector3((k-3.5)*1.76,0.56,edge*1.25)
				pit.box(clamp_at,Vector3(0.37,0.321,0.46),IRON)
				pit.box(clamp_at+Vector3.UP*0.17,Vector3(0.27,0.056,0.33),BRASS)
				pit.drum(clamp_at+Vector3.UP*0.21,0.081,0.053,BLACK,TOP)
				pit.box(clamp_at+Vector3(0,0.021,-edge*0.24),Vector3(0.24,0.107,0.03),HONEY,Vector3.ZERO,0.93)
		for i in 5:
			stock.append(billet.spawn(self,"HotIngot",Vector3(p.x,-0.597,-0.58),false,2))
	pit.spawn(self,"Feeders",Vector3.ZERO,false,2)

func _gyroscope() -> void:
	var crane := Parts.new()
	for s in [-1,1]:
		crane.box(Vector3(s*3.46,2.46,0),Vector3(0.76,5.48,0.89),BLACK)
		crane.box(Vector3(s*3.46,4.26,0),Vector3(1.03,0.386,1.09),BRASS)
	crane.box(Vector3(0,5.07,0),Vector3(8.2,0.56,1.24),IRON)
	crane.box(Vector3(0,5.14,0.62),Vector3(7.88,0.12,0.12),BRASS)
	crane.pipe(Vector3(0,5,0),Vector3(0,2.77,0),0.18,COPPER)
	crane.drum(Vector3(0,2.64,0),0.647,0.876,FIRE,TOP,3.28)
	var at := Vector3(0,0,-half.y-1.86)
	crane.spawn(self,"Balance",at)
	for i in 3:
		var dial := Parts.new()
		dial.ring(Vector3.ZERO,1.47+0.171*i,0.176,0.147,BRASS,24)
		cages.append(dial.spawn(self,"Gimbal",at+Vector3.UP*2.64))
	lamp(at+Vector3(0,2.55,0.91),HONEY,3.31,5.61)

func _motion(t: float) -> void:
	for i in hammers.size():
		var stroke := fmod(t*0.462+i*0.311,1.0)
		hammers[i].position.y = 1.39+1.89*smoothstep(0.069,0.73,stroke)*(1.0-smoothstep(0.77,0.976,stroke))
		furnace[i].light_energy = 4.34+0.37*sin(t*10.07+i)+0.64*sin(t*6.12+i*0.7)
	for i in wheels.size():
		wheels[i].rotation.z = (1 if i%2 else -1)*t*0.57
	for i in cages.size():
		cages[i].basis = Basis(Vector3.UP,t*(0.38+0.179*i))*Basis(Vector3.RIGHT,i*1.01+t*0.32)
	for i in stock.size():
		stock[i].position.x = (1.0 if i<5 else -1.0)*(6.06+fmod(t*1.06+(i%5)*2.79,13.95))
