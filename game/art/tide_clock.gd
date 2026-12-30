extends RefCounted
## Sub-deck observatory. The walking surface remains at y = 0.
const K := preload("kit.gd")
const COPPER := Color("b67039")
const GILT := Color("efa84f")
const BRASS := Color("875134")
const IRON := Color("213953")
const ENAMEL := Color("067580")
const PORCELAIN := Color("f0dfbd")
const VERMILION := Color("dc4e23")
const JADE := Color("4ad8c0")
const TOP := Vector3(-PI/2,0,0)
const NO_SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

class Fish:
	var pivot: Node3D
	var links: Array[Node3D] = []
	var fins: Array[Node3D] = []
	var offset: float
	var speed: float
	var bank: float
	var extent: float

	func swim(t: float) -> void:
		# Elliptical patrols. The turn at an end accelerates the tail before
		# the head returns past the other fish in the opposite lane.
		var a := offset + t*speed
		var bend := pow(absf(cos(a)),14.0)
		var beat := t*3.2 + a*1.34 + 0.72*sin(a*2.0)
		var dx := -extent*sin(a)
		var dz := 0.74*cos(a)
		pivot.position = Vector3(bank+extent*cos(a),-0.74+0.13*sin(beat*0.44),-0.62+0.74*sin(a))
		pivot.rotation = Vector3(0.11*sin(beat*0.52)+bend*0.25,
			atan2(-dz,dx)+0.051*sin(beat),0.041*sin(beat*0.65))
		for i in links.size():
			links[i].rotation.y = (0.124+i*0.092+bend*0.118)*sin(beat-0.61*i)
			links[i].rotation.z = 0.072*cos(beat*0.68-0.74*i)
		for i in 2:
			fins[i].rotation.x = (2*i-1)*(0.22+0.36*sin(beat+1.27))
			fins[i].rotation.y = (2*i-1)*(0.34+0.16*cos(beat))

var gears: Array[Node3D] = []
var fish: Array[Fish] = []
var coat := ShaderMaterial.new()
var root: Node3D
var glass := ShaderMaterial.new()
var pane := MeshInstance3D.new()

func build(parent: Node3D, half: Vector2) -> void:
	root = K.pivot(parent,"TidalVault")
	coat.shader = preload("submerged.gdshader")
	var lens := PlaneMesh.new()
	lens.size = half*2.0
	glass.shader = preload("glass.gdshader")
	glass.render_priority = -90
	glass.set_shader_parameter(&"bounds",half)
	pane.mesh = lens
	pane.layers = 2
	pane.material_override = glass
	pane.cast_shadow = NO_SHADOW
	pane.name = "WalkableGlass"
	pane.position.y = -0.002
	root.add_child(pane)
	_basin(half)
	_orrery()
	for side in [-1,1]:
		for i in 3:
			_koi(side,i,half)
	advance(0)

func _basin(half: Vector2) -> void:
	var wall := K.new()
	for side in [-1,1]:
		for flank in [-1,1]:
			var size := half.x-6.7
			var at := Vector3(side*(4.0+size*0.5),-1.13,flank*1.74)
			wall.block(at,Vector3(size,2.19,0.188),IRON)
			wall.block(at+Vector3(0,0.39,-flank*0.087),Vector3(size,0.118,0.103),ENAMEL)
			wall.block(at+Vector3(0,0.66,-flank*0.10),Vector3(size,0.056,0.112),BRASS)
			for j in int(size/1.6):
				var x: float = side*(4.8+j*1.60)
				wall.block(Vector3(x,-1.16,flank*1.65),Vector3(0.202,2.24,0.202),Color("395b68"))
				wall.block(Vector3(x,-0.28,flank*1.56),Vector3(0.279,0.27,0.21),COPPER)
				wall.block(Vector3(x,-1.77,flank*1.08),Vector3(0.13,0.114,1.58),IRON,0.01,
					Vector3(-flank*0.64,0,0))
		for j in int(half.x)-4:
			wall.block(Vector3(side*(3.78+j),-2.10,0),Vector3(0.954,0.15,3.55),
				Color("134463") if j%3 else Color("1e5775"))
	for i in 48:
		var a := i*TAU/48
		var v := Vector3(sin(a),0,cos(a))
		if absf(v.z)>0.45:
			wall.block(Vector3.DOWN*1.19+v*4.25,Vector3(0.567,2.28,0.205),IRON if i%2 else ENAMEL,
				0.023,Vector3(0,a,0))
			wall.block(Vector3.DOWN*0.34+v*4.09,Vector3(0.281,0.221,0.235),BRASS,0.036,Vector3(0,a,0))
		wall.block(Vector3.DOWN*1.96+v*3.64,Vector3(0.239,0.25,0.69),COPPER if i%6==0 else IRON,0.04,Vector3(0,a,0))
	wall.wheel(Vector3(0,-2.12,0),4.15,0.158,Color("153049"),TOP,48)
	_submerge(wall,root,"Cloisonne")

func _submerge(k: K, parent: Node3D, label: String, at := Vector3.ZERO) -> MeshInstance3D:
	var m := k.finish(parent,label,at,coat)
	m.cast_shadow = NO_SHADOW
	m.layers = 2
	return m

func _orrery() -> void:
	var hub := K.new()
	for i in 8:
		var a := TAU*i/8
		hub.block(Vector3(1.93*sin(a),-1.81,1.93*cos(a)),Vector3(0.134,0.261,3.5),
			BRASS,0.021,Vector3(0,a,0))
	hub.wheel(Vector3(0,-1.60,0),0.893,0.317,BRASS,TOP,16)
	hub.wheel(Vector3(0,-1.51,0),0.823,0.241,ENAMEL,TOP,16)
	hub.wheel(Vector3(0,-1.072,0),0.28,0.91,GILT,TOP)
	# Latitudes of a faceted copper sun.
	for i in range(-3,4):
		var r := sqrt(0.511-0.043*i*i)
		hub.wheel(Vector3(0,-0.932+i*0.207,0),r,0.212,GILT if i else COPPER,TOP,16)
	_submerge(hub,root,"Meridian",Vector3(0,0,-0.66))
	for i in 4:
		var radius: float = [1.26,1.96,2.74,3.52][i]
		var hoop := K.new()
		var count := 20+i*8
		for j in count:
			var a := TAU*j/count
			var v := Vector3(sin(a),0,cos(a))
			var rot := Vector3(0,a,0)
			hoop.block(v*radius,Vector3(2.0*radius*tan(PI/count)+0.025,0.113,0.077+i*0.014),
				COPPER if i%2 else GILT,0.018,rot)
			if j%4==0:
				hoop.block(v*radius,Vector3(0.144,0.169,0.205),BRASS,0.019,rot)
				hoop.block(v*radius+Vector3.UP*0.096,Vector3(0.108,0.033,0.18),
					JADE if i%2 else GILT,0.008,rot)
		var at := Vector3(0,0,radius)
		var size := 0.15+0.046*i
		var tint: Color = [PORCELAIN,ENAMEL,GILT,JADE][i]
		hoop.wheel(at,size,0.31,tint,TOP,10)
		hoop.wheel(at+Vector3.UP*0.169,size*0.71,0.071,tint.lightened(0.21),TOP)
		hoop.wheel(at,size*1.15,0.076,COPPER,TOP,10)
		var plane := K.pivot(root,"SolarPlane%d"%i,Vector3(0,-0.81-i*0.162,-0.64))
		plane.rotation = Vector3(0.31-0.084*i,i*0.98,0.157*sin(i*2.5))
		gears.append(_submerge(hoop,plane,"Epicycle"))

func _koi(side: int, i: int, half: Vector2) -> void:
	var unit := Fish.new()
	unit.pivot = K.pivot(root,"CourierKoi")
	unit.speed = 0.13 + (0.004 if side>0 else 0.0)
	unit.offset = i*TAU/3+0.774*side
	unit.bank = (half.x*0.5+0.18)*side
	unit.extent = half.x*0.5-5.38
	unit.pivot.scale = Vector3.ONE*[1.01,0.846,1.15][i]
	var shell := K.new()
	var accent: Color = [VERMILION,ENAMEL,COPPER][i]
	var nacre := PORCELAIN if i!=1 else Color("41b9ad")
	shell.block(Vector3(0.347,0,0),Vector3(0.694,0.574,0.628),nacre,0.166,Vector3.ZERO,0.101)
	shell.block(Vector3(0.343,0.259,0),Vector3(0.382,0.087,0.329),accent,0.024,Vector3.ZERO,0.037)
	shell.block(Vector3(0.677,-0.092,0),Vector3(0.142,0.106,0.32),GILT)
	shell.wheel(Vector3(0,0,0),0.37,0.097,GILT,Vector3(0,PI/2,0),10)
	for s in [-1,1]:
		var at := Vector3(0.503,0.087,s*0.283)
		shell.wheel(at,0.127,0.098,COPPER)
		shell.wheel(at+Vector3.BACK*s*0.056,0.090,0.037,IRON)
		shell.wheel(at+Vector3(0.016,0.013,0.082*s),0.046,0.025,JADE)
		shell.block(Vector3(0.175,0.004,s*0.31),Vector3(0.091,0.342,0.065),accent,
			0.015,Vector3(0,0,0.30))
		shell.block(Vector3(0.687,-0.122,s*0.252),Vector3(0.052,0.051,0.381),COPPER,
			0.008,Vector3(0.40*s,-0.69*s,0))
		var fan := K.new()
		for ray in 3:
			fan.block(Vector3(-0.218+ray*0.104,0,s*(0.23-ray*0.028)),Vector3(0.122,0.073,0.477-ray*0.061),
				GILT if ray==2 else accent,0.025,Vector3(0,-0.27*s,0))
		unit.fins.append(_submerge(fan,unit.pivot,"Fan",Vector3(-0.23,0,s*0.25)))
	_submerge(shell,unit.pivot,"Koi")
	var joint := unit.pivot
	for k in 3:
		var piece := K.new()
		var size := 0.685-0.158*k
		piece.block(Vector3(-0.192,0,0),Vector3(0.419,size*0.927,size),
			accent if k!=1 else nacre,0.111,Vector3.ZERO,0.082)
		piece.block(Vector3(-0.337,0,0),Vector3(0.056,size*0.846,size*0.99),GILT,0.015,Vector3.ZERO,0.018)
		piece.block(Vector3(-0.193,size*0.48,0),Vector3(0.336,0.115,0.087),COPPER,0.025,Vector3(0,0,-0.116))
		joint = _submerge(piece,joint,"Scale",Vector3.LEFT*(0.376 if k else 0.0))
		unit.links.append(joint)
	var tail := K.new()
	for s in [-1,1]:
		tail.block(Vector3(-0.28,0,0.132*s),Vector3(0.633,0.126,0.208),accent,0.039,Vector3(0,s*0.492,0))
		tail.block(Vector3(-0.408,0,0.239*s),Vector3(0.366,0.072,0.074),GILT,0.023,Vector3(0,s*0.511,0))
	unit.links.append(_submerge(tail,joint,"Rudder",Vector3.LEFT*0.351))
	fish.append(unit)

func advance(t: float) -> void:
	coat.set_shader_parameter(&"clock",t)
	glass.set_shader_parameter(&"clock",t)
	for i in gears.size():
		gears[i].rotation.y = i*1.31+(1-2*(i%2))*t*(0.38-0.076*i)
	for unit in fish:
		unit.swim(t)

func sunset(eclipse: Vector2) -> void:
	coat.set_shader_parameter(&"eclipse",eclipse)
	glass.set_shader_parameter(&"eclipse",eclipse)
