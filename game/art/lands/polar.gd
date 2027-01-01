extends "region.gd"
## The port is driven by three coaxial calendar wheels. A wind-filled lateen
## and a small gaff sail pivot around separate masts on each gliding ice yacht.
const SNOW := Color("d7e8f9")
const CERAMIC := Color("a5b7cf")
const CLOUD := Color("788aad")
const FROST := Color("74dafe")
const AZURE := Color("448cc0")
const HEAT := Color("ff7823")
const MAROON := Color("79253b")
const DECK := Color("7c3f36")
const SIGNAL := Color("f84836")
@export var dials: Array[Node3D] = []
@export var ships: Array[Node3D] = []
@export var sails: Array[Node3D] = []
@export var lamp_heat: Array[OmniLight3D] = []
@export var lenses: Array[Node3D] = []

func _schedule() -> void:
	assembly.append(_summit)
	assembly.append(_clock)
	assembly.append(_quay)
	for side in [-1,1]:
		assembly.append(_ice.bind(side))
		assembly.append(_ship.bind(side))
		assembly.append(_lighthouse.bind(side))

func _lighthouse(side: int) -> void:
	var foot := Vector3(19.73*side,0.11,-half.y-1.92)
	var pier := Parts.new()
	for i in 5:
		pier.drum(Vector3.UP*(i*0.31),1.12-i*0.086,0.333,CLOUD if i%2 else BLUE,TOP)
	for h in [1.37,1.56,3.03]:
		pier.drum(Vector3.UP*h,0.92,0.154,BRASS if h<3.0 else IRON,TOP)
	for i in 8:
		var angle := TAU*i/8
		var column := Vector3(0.762*sin(angle),2.29,0.762*cos(angle))
		pier.box(column,Vector3(0.09,1.43,0.098),IRON,Vector3(0,angle,0))
		for dy in [-0.58,0.58]:
			pier.box(column+Vector3.UP*dy,Vector3(0.158,0.14,0.143),BRASS,Vector3(0,angle,0))
	for i in 4:
		pier.drum(Vector3.UP*(3.19+0.141*i),1.02-i*0.21,0.161,SNOW if i!=1 else CERAMIC,TOP)
	pier.drum(Vector3.UP*3.87,0.099,0.53,COPPER,TOP)
	pier.gem(Vector3.UP*4.16,Vector3(0.27,0.29,0.27),HEAT,TOP,1.3)
	pier.spawn(self,"Breakwater",foot)
	var lens := Parts.new()
	for i in range(-3,4):
		lens.drum(Vector3.UP*0.139*i,0.512-0.018*i*i,0.114,HONEY if i%2 else HEAT,TOP,1.34)
	for s in [-1,1]:
		lens.drum(Vector3(0,0,0.47*s),0.41,0.154,COPPER)
		lens.drum(Vector3(0,0,0.564*s),0.339,0.068,HONEY,Vector3.ZERO,1.85)
		lens.drum(Vector3(0,0,0.612*s),0.218,0.071,WHITE,Vector3.ZERO,1.63)
	lenses.append(lens.spawn(self,"Fresnel",foot+Vector3.UP*2.29,false))

func _summit() -> void:
	# Stagger ridges to leave a low pass facing the polar dawn.
	var mountain := Parts.new()
	for layer in 3:
		var color := [Color("616493"),Color("373e78"),Color("22396b")][layer] as Color
		for i in 14:
			var x := -54.0+8.6*i+layer*1.53
			var peak := rng.randf_range(4.6,12.34)-layer*2.18-6.41*exp(-absf(x-19.5)*0.19)
			for col in range(-6,7):
				var top := Vector3(x+col*0.97,peak-absf(col)*0.91+rng.randf_range(-0.5,0.43),-54.8+layer*7.14+rng.randf_range(-0.9,0.9))
				var h := maxf(1.0,top.y+14.0)
				mountain.gem(top-Vector3.UP*h*0.5,Vector3(1.57,h,3.63),color)
				if col<0 and rng.randf()>0.42 and abs(col)>2:
					continue
				var drift := rng.randf_range(0.42,1.61) if col<0 else rng.randf_range(1.81,3.67)
				mountain.box(top-Vector3.UP*(drift*0.5-0.38),Vector3(1.46,drift,3.71),CLOUD if col<0 else CERAMIC)
	mountain.spawn(self,"PolarDivide",Vector3.ZERO,false)

func _ice(side: int) -> void:
	var outcrop := Parts.new()
	for j in 92:
		var p := Vector3.ZERO
		if j<25:
			p = Vector3(11.6+j*0.94,-1.47,-half.y-9.11)
			p.z -= 1.56*sin(0.7*j)
		elif j<65:
			p = Vector3(half.x+2.11+rng.randf()*1.23,-1.72,-23.9+1.22*(j-25))
		else:
			p = Vector3((j-65)*1.32,-2.48,half.y+2.88+rng.randf()*1.77)
		p.x *= side
		for i in 3:
			var reach := rng.randf_range(0.27,1.32)+0.63*sin(j*0.79+2.83*side)
			var at := p+Vector3(rng.randf_range(-0.75,0.75),reach*3.38,rng.randf_range(-1.16,1.16))
			if j<25:
				at.y -= 1.51*exp(-absf(absf(at.x)-24.0)*0.32)
			if j>=65: at.y = minf(-0.81,at.y-2.58)
			var h := maxf(1.3,at.y+8.0)
			var d := rng.randf_range(1.11,2.31)
			var tint := AZURE.lerp(FROST,rng.randf_range(0.13,0.68))
			outcrop.gem(at-Vector3.UP*h*0.5,Vector3(d,d,h),tint,TOP,0.19)
			outcrop.gem(at-Vector3.UP*0.22,Vector3(d+0.053,d+0.053,0.396),SNOW,TOP,0.11)
			if i!=0: continue
			var tip := at+Vector3(0,-0.29,d*0.473)
			outcrop.box(tip-Vector3.UP*1.04,Vector3(0.103,2.38,0.096),FROST,Vector3.ZERO,0.61)
			outcrop.box(tip-Vector3.UP*0.31,Vector3(0.142,1.017,0.148),SNOW)
	outcrop.spawn(self,"Crevasse",Vector3.ZERO,false)

func _clock() -> void:
	var axle := Parts.new()
	var mid := Vector3(0,-0.34,-half.y-3.24)
	axle.drum(Vector3(0,0,-1.64),8.61,0.86,IRON)
	axle.ring(Vector3(0,0,-1.19),7.81,0.65,0.34,BLUE,48)
	axle.drum(Vector3(0,0,-0.3),2.07,2.59,COPPER)
	axle.drum(Vector3(0,0,1.03),1.71,0.14,HEAT,Vector3.ZERO,2.1)
	for i in 9:
		axle.box(Vector3((i-4)*0.34,0.76,1.19),Vector3(0.121,2.12,0.114),BLACK)
	for i in 3:
		var cog := Parts.new()
		var r := 2.59+i*2.31
		var teeth := [12,18,24][i] as int
		cog.ring(Vector3.ZERO,r,0.96,0.71,CERAMIC,48)
		cog.ring(Vector3(0,0,0.54),r+0.21,0.15,0.12,SNOW,48,Basis.IDENTITY,0.21)
		cog.ring(Vector3(0,0,0.53),r-0.35,0.18,0.147,BRASS,48)
		cog.ring(Vector3(0,0,0.5),r-0.16,0.04,0.079,BLACK,48)
		cog.ring(Vector3(0,0,-0.26),r+1.16,0.37,0.29,BLUE,48)
		for k in teeth:
			var rot := Basis(Vector3.BACK,TAU*k/teeth)
			var d := rot.y
			var size := 2.26 if i==2 and k%3==0 else 1.16
			cog.solid(Parts.Shape.BRICK,d*(r+0.42+size*0.48),Vector3(0.692,size,0.72),SNOW if k%3==0 else CLOUD,rot,0.0,0.32)
			cog.solid(Parts.Shape.BRICK,d*(r+0.78)+Vector3.BACK*0.41,Vector3(0.39,0.69,0.18),COPPER if k%3==0 else CERAMIC,rot,0.0,0.31)
			cog.solid(Parts.Shape.BRICK,d*r+Vector3.BACK*0.508,Vector3(0.21,0.183,0.092),FROST if k%3 else HEAT,rot,1.69,0.14)
			if k%3==0:
				cog.drum(d*(r+1.02)+Vector3.BACK*0.481,0.123,0.12,BLACK)
		dials.append(cog.spawn(self,"Almanac",mid+Vector3(0,0,0.57-0.43*i)))
	for side in [-1,1]:
		for pipe in 3:
			var start := Vector3(6.18*side,5.16-0.87*pipe,-1.64)
			var elbow := Vector3((9.62+pipe*1.13)*side,start.y,start.z)
			var foot := Vector3(elbow.x,0.51,0.77)
			var turn := Vector3(elbow.x,foot.y,elbow.z)
			axle.pipe(start,elbow,0.61,COPPER)
			axle.pipe(turn,elbow,0.61,COPPER)
			axle.pipe(foot,turn,0.61,COPPER)
			axle.drum(elbow,0.445,0.7,BRASS)
			for segment in 3:
				axle.drum(elbow-Vector3.UP*(0.71+segment),0.373,0.141,IRON,TOP)
				axle.drum(elbow-Vector3.RIGHT*((0.59+segment)*side),0.383,0.129,IRON,SIDE)
			for j in 3:
				var post := foot+Vector3((j-1)*0.263,0,0.19)
				axle.box(post,Vector3(0.13,1.38,0.14),HONEY,Vector3.ZERO,2.38)
			axle.box(foot-Vector3.BACK*0.31,Vector3(1.05,1.72,0.92),IRON)
			axle.box(foot+Vector3.UP*0.913,Vector3(1.11,0.22,1.16),CERAMIC)
	axle.spawn(self,"SteamLines",mid)
	lamp(mid+Vector3(0,1.49,2.12),HEAT,5.9,6.3)

func _quay() -> void:
	var pier := Parts.new()
	for s in [-1,1]:
		var a := Vector3(s*18.0,-0.3,-half.y-1.59)
		pier.box(a,Vector3(32,0.37,1.87),BLUE)
		for i in 28:
			var p := Vector3(s*(0.5+1.14*i),0.041,a.z)
			pier.box(p,Vector3(1.11,0.241,1.79),CLOUD)
			if (i+2)%6==0:
				var dock := p+Vector3(0.98*s if i>19 else 0.0,0,0.49)
				pier.drum(dock,0.41,1.2,IRON,TOP)
				pier.drum(dock+Vector3.UP*0.61,0.352,0.22,COPPER,TOP)
				pier.drum(dock+Vector3.UP*0.97,0.245,0.62,HONEY,TOP,2.53)
				pier.drum(dock+Vector3.UP*1.29,0.41,0.11,IRON,TOP)
				pier.drum(dock+Vector3.UP*1.4,0.297,0.097,SNOW,TOP)
				for k in 4:
					var b := dock+Vector3(0.231,0,0.176).rotated(Vector3.UP,k*TAU/4)
					pier.box(b+Vector3.UP*1.06,Vector3(0.038,0.69,0.042),COPPER)
				lamp_heat.append(lamp(dock+Vector3(0,0.93,0.38),HEAT,2.97,4.46))
		for i in 98:
			var pos := Vector3(s*(i%49)*0.681,0.31,1 if i<49 else -1)
			pos.z *= half.y+0.49
			pier.gem(pos,Vector3(0.82,rng.randf_range(0.37,0.82),rng.randf_range(0.15,0.43)),SNOW,TOP)
			if i%2==0:
				pos.z *= 1.027
				var length := rng.randf_range(0.21,1.59)
				pier.gem(pos-Vector3.UP*length*0.5,Vector3(0.38,0.39,length),FROST,TOP,0.32)
	pier.spawn(self,"SnowDrifts",Vector3.ZERO,false)

func _ship(s: int) -> void:
	var hull := Parts.new()
	for i in 19:
		var u := (i-9)*0.111
		var p := Vector3(u*3.71,0.46*u*u,0)
		var width := 1.72*(1.0-pow(absf(u),2.62))+0.26
		for j in 4:
			hull.box(p+Vector3.UP*j*0.217,Vector3(0.459,0.243,width*(0.68+j*0.116)),[IRON,DECK,COPPER,DECK][j])
		hull.box(p+Vector3.UP*0.834,Vector3(0.487,0.109,width*1.07),BRASS)
		if i%2==1:
			hull.box(p+Vector3.UP*0.5,Vector3(0.179,0.138,width*1.05),HONEY,Vector3.ZERO,2.31)
		for side in [-1,1]:
			var bottom := p+Vector3(0,-0.34,0.46*side)
			hull.box(bottom,Vector3(0.469,0.121,0.081),FROST,Vector3.ZERO,1.16)
			if i%3==0:
				hull.bar(bottom,p+Vector3.UP*0.49,0.131,0.119,COPPER)
				hull.box(p+Vector3(0,0.992,width*0.51*side),Vector3(0.082,0.36,0.072),COPPER)
	hull.bar(Vector3(-2.85,1.09,0),Vector3(-4.63,1.72,0),0.171,0.176,BRASS)
	hull.box(Vector3(2.07,1.174,0),Vector3(1.49,0.62,1.05),MAROON)
	hull.box(Vector3(2.07,1.274,0),Vector3(1.51,0.237,1.074),HONEY,Vector3.ZERO,1.76)
	hull.box(Vector3(2.07,1.56,0),Vector3(1.72,0.125,1.24),COPPER)
	for i in 2:
		var foot := Vector3(-0.516+1.98*i,0.817,0)
		hull.pipe(foot,foot+Vector3.UP*(5.124-i),0.106,DECK)
		hull.bar(foot+Vector3.UP*(4.82-i),Vector3(-4.51+i*7.9,1.68,0),0.043,0.046,IRON)
	hull.box(Vector3(0.06,5.74,0),Vector3(1.27,0.286,0.094),SIGNAL)
	var ship := hull.spawn(self,"NorthWind")
	ships.append(ship)
	ship.scale = Vector3.ONE*0.91
	ship.rotation.y = 0.23 if s==1 else -2.87
	for i in 3:
		var sail := Parts.new()
		var sign_sail := -1 if i==0 else 1
		var mast := Vector3(-0.516+(1.98 if i==2 else 0.0),1.42+0.43*i,0)
		var height := 3.94-i*0.718
		for j in 18:
			var v := j/18.0
			var fill := 0.21+sin(PI*v)*0.42
			var length := (1.0-v*(0.93 if i==0 else 0.51))*(3.13 if i==0 else 1.63-i*0.125)
			var pos := Vector3((length*0.5+0.119)*sign_sail,height*(v+0.031),fill*0.39)
			sail.box(pos,Vector3(length,height/17.6,0.089),CLOUD if j%6==0 else SNOW,Vector3.ZERO,0.023,0.016)
			sail.box(pos+Vector3(length*0.48*sign_sail,0,0),Vector3(0.059,height/17,0.118),MAROON)
		sail.box(Vector3(0.625*sign_sail,1.027,0.26),Vector3(0.43,0.469,0.213),SIGNAL,Vector3(0,0,PI*0.25))
		sails.append(sail.spawn(ship,"Sail",mast))

func _motion(t: float) -> void:
	for i in lenses.size():
		lenses[i].rotation.y = 0.81*t+1.54*i
	for i in dials.size():
		var phase := t*(0.32-0.072*i)
		dials[i].rotation.z = signf(1.21-i*1.91)*(floorf(phase)+smoothstep(0.65,1.0,fposmod(phase,1.0)))*TAU/(12+i*6)
	for i in ships.size():
		var side := -1.0 if i==0 else 1.0
		ships[i].position = Vector3(side*(24.02+1.39*sin(0.18*t+i*0.59)),0.16+0.098*sin(1.43*t+i),-half.y-5.01)
		ships[i].rotation.z = 0.031*cos(t*1.86-1.34*i)
	for i in sails.size():
		sails[i].rotation.y = 0.129+0.127*sin(1.92*t+i*0.81)+0.021*sin(6.21*t)
	for i in lamp_heat.size():
		lamp_heat[i].light_energy = 2.86+0.23*sin(t*4.37+i)+0.07*cos(t*14.13-i)
