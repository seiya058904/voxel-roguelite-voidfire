extends Node3D
## The carrier owns aim and levitation. Articulated parts are local to the gun.

const K := preload("kit.gd")
const Build := preload("res://battle/build.gd")
const Gun := Build.Gun
const Mechanical := preload("kinetic_rigs.gd")
const Power := preload("energy_rigs.gd")
const Gadget := preload("device_rigs.gd")
const Traverse := preload("traverse.gd")
const Chambers := preload("chambers.gd")
const Ammunition := preload("munitions.gd")
const SIDE := Vector3(0, PI / 2, 0)
const TOP := Vector3(-PI / 2, 0, 0)
const COAL := Color("1c182a")
const METAL := Color("423950")
const BRASS := Color("d77c13")
const GOLD := Color("ffc23b")
const VERMILION := Color("ef2325")
const LACQUER := Color("a70a1b")
const JADE := Color("05bd79")
const FOREST := Color("056055")
const MINT := Color("0affcc")
const ROSE := Color("e52979")
const VIOLET := Color("7138c8")
const INDIGO := Color("331a69")
const ICE := Color("42ddff")
const EMERALD := Color("79ed36")
const ACTIONS := {
	Gun.WHEEL: ^"Rotor", Gun.RAIL: ^"MagneticRails", Gun.ROCKET: ^"Volley",
	Gun.FAN: ^"Fan", Gun.LASER: ^"Iris", Gun.ARC: ^"Fork", Gun.FROST: ^"Lotus",
	Gun.GRAVITY: ^"Orrery", Gun.MORTAR: ^"Chamber", Gun.BLADE: ^"Saw",
}

static var _models: Dictionary[int, PackedScene] = {}
static var _alloy: ShaderMaterial
var _kind: int
var stroke_no := 0
var carrier: Traverse
var fittings := Chambers.new()
var _opposing: Node3D
var _tip := 0.0
var _glass: MeshInstance3D
var _action: Node3D
var _receiver: MeshInstance3D
var _pressure := -1.0
var _jet: Node3D
var _tassel: Node3D
var _coils: Node3D
var _glow: StandardMaterial3D
var _hatches: Array[Node3D] = []
var _trim: Node3D
var _fins: Node3D
var _vane_light: StandardMaterial3D
var _bore_heat: StandardMaterial3D
var _rank := 0


func _init(kind: int = 0) -> void:
	_kind = kind
	carrier = Traverse.new(kind)
	name = Build.WEAPONS[kind][5]
	var rig := _model(kind).instantiate()
	add_child(rig)
	fittings.connect_pins(rig,kind)
	_receiver = rig.get_node("Receiver")
	_jet = rig.get_node("Induction")
	_glass = rig.get_node_or_null("Glass")
	_action = rig.get_node(ACTIONS.get(kind,^"Servo"))
	_opposing = rig.get_node_or_null("Return")
	_trim = rig.get_node("Gilding")
	_fins = rig.get_node("Fins")
	_vane_light = (_fins.get_node("VaneLight") as MeshInstance3D).material_override
	if kind == 0:
		_bore_heat = (_action.get_node("HotBores") as MeshInstance3D).material_override
	elif kind == 1:
		_coils = rig.get_node("Coils")
		_glow = (_coils as MeshInstance3D).material_override
	elif kind == 2:
		_tassel = rig.get_node("Silk")
		for i in 4:
			_hatches.append(rig.get_node("Hatch%d" % i))
	elif kind >= Gun.FAN:
		_coils = rig.get_node("Ember")
		_glow = (_coils as MeshInstance3D).material_override
		_tassel = rig.get_node_or_null("Silk")
	pose(0.0, 0.0, 0.0)


# Load newly purchased models together during a wave transition. Do not
# create speculative mounts or schedule work when browsing the shop.
static func prepare(mounts: Array) -> void:
	# Single-thread exports load the same cached models on first use.
	if OS.has_feature("web") or not preload("bakery.gd").packaged:
		return
	var pending := {}
	for mount: Build.Mount in mounts:
		var kind := mount.kind
		if _models.has(kind) or pending.has(kind): continue
		var path := "res://baked/gun%d.scn"%kind
		if ResourceLoader.load_threaded_request(path,"PackedScene")==OK:
			pending[kind] = path
	for kind in pending:
		var model: PackedScene = ResourceLoader.load_threaded_get(pending[kind])
		if model: _models[kind] = model

static func warmup() -> void:
	for kind in Build.WEAPONS:
		_model(kind)


static func _model(kind: int) -> PackedScene:
	# Reuse meshes across mounts. The rail's animated emission stays per instance.
	if _models.has(kind):
		return _models[kind]
	var path := "res://baked/gun%d.scn"%kind
	if preload("bakery.gd").available(path):
		var packed := load(path) as PackedScene
		_models[kind] = packed
		return packed
	var rig := Node3D.new()
	rig.name = "Assembly"
	var frame := K.new()
	match kind:
		Gun.WHEEL: _gatling(frame, rig)
		Gun.RAIL: _rail(frame, rig)
		Gun.ROCKET: _salvo(frame, rig)
		Gun.FAN: _fan(frame, rig)
		Gun.LASER: _laser(frame, rig)
		Gun.ARC: _arc(frame, rig)
		Gun.FROST: _frost(frame, rig)
		Gun.GRAVITY: _gravity(frame, rig)
		Gun.MORTAR: _mortar(frame, rig)
		Gun.BLADE: _blade(frame, rig)
		_:
			if kind>=Gun.KITE:
				Gadget.model(frame,rig,kind)
			elif kind>=Gun.DRAGON:
				Power.model(frame,rig,kind)
			else:
				Mechanical.model(frame,rig,kind)
	Chambers.build(frame,rig,kind)
	_suspension(frame, rig, kind)
	frame.finish(rig, "Receiver")
	_upgrades(rig, kind)
	if not _alloy:
		_alloy = ShaderMaterial.new()
		_alloy.shader = preload("tool_steel.gdshader")
	for part: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		part.owner = rig
		if part.material_override==K.enamel:
			part.material_override = _alloy
	var model := PackedScene.new()
	var error := model.pack(rig)
	rig.free()
	assert(error == OK)
	_models[kind] = model
	return model


static func _upgrades(rig: Node3D, kind: int) -> void:
	var gold := K.new()
	var lamps := K.new()
	var lens := K.new()
	var tint: Color = Build.TONES[kind]
	# Tier II bolts on a saddle. Tier III opens a pair of illuminated vanes.
	var y: float
	var z: float
	if kind>=Gun.KITE:
		y = Gadget.HEIGHT[kind-Gun.KITE]
		z = Gadget.BACK[kind-Gun.KITE]
	elif kind>=Gun.DRAGON:
		y = Power.HEIGHT[kind-Gun.DRAGON]
		z = Power.BACK[kind-Gun.DRAGON]
	elif kind>=Gun.TWIN:
		y = Mechanical.HEIGHT[kind-Gun.TWIN]
		z = Mechanical.BACK[kind-Gun.TWIN]
	else:
		y = [0.35,0.35,0.45,0.26,0.28,0.38,0.34,0.29,0.43,0.25][kind]
		z = [-0.26,-0.32,-0.32,-0.45,-0.39,-0.41,-0.45,-0.49,-0.36,-0.44][kind]
	var rake := 0.37 + 0.17*(kind%3)
	for s in [-1, 1]:
		gold.block(Vector3(s*0.284,y-0.112,z),Vector3(0.116,0.275,0.285),BRASS,0.021)
		gold.block(Vector3(s*0.282,y,z),Vector3(0.178,0.146,0.575),GOLD,0.038)
		gold.block(Vector3(s*0.282,y+0.062,z),Vector3(0.113,0.058,0.452),METAL,0.012)
		for i in 3:
			gold.block(Vector3(s*0.282,y+0.091,z-0.113+i*0.113),Vector3(0.081,0.032,0.064),tint,0.008)
		var seat := Vector3(s*0.36,y-0.07,z-0.08)
		var slant := Vector3(-0.46,-s*0.22,-s*rake)
		var edge := Basis.from_euler(slant).y
		var pivot := seat+edge*0.21
		lamps.block(pivot,Vector3(0.153,0.446,0.273),COAL,0.032,slant)
		lamps.block(pivot+edge*0.059,Vector3(0.171,0.277,0.255),GOLD,0.018,slant)
		match kind:
			Gun.WHEEL:
				# Twin ammunition belts feeding the rotor.
				for j in 4:
					var p := seat+Vector3(s*0.076,0.139,0.148-j*0.168)
					lamps.wheel(p,0.089,0.39,BRASS,SIDE)
					lens.wheel(p+Vector3.RIGHT*s*0.199,0.063,0.082,tint,SIDE)
			Gun.RAIL:
				lamps.block(pivot+Vector3.BACK*0.293,Vector3(0.175,0.164,0.967),FOREST,0.029)
				lens.block(pivot+Vector3(0,0.084,0.277),Vector3(0.109,0.054,0.873),tint,0.011)
				lamps.block(pivot+Vector3.BACK*0.736,Vector3(0.199,0.201,0.131),GOLD,0.024)
			Gun.ROCKET:
				lamps.wheel(pivot,0.184,0.704,VERMILION)
				for j in [-1,1]:
					lamps.wheel(pivot+Vector3.BACK*j*0.319,0.193,0.095,GOLD)
					lens.wheel(pivot+Vector3.BACK*j*0.366,0.126,0.064,tint)
			Gun.FAN:
				for j in 3:
					var turn := Vector3(-0.33-j*0.35,0,-s*(0.89-j*0.25))
					var axis := Basis.from_euler(turn).y
					lamps.block(seat+axis*0.314,Vector3(0.117,0.601,0.128),LACQUER,0.021,turn)
					lens.block(seat+axis*0.587,Vector3(0.126,0.139,0.129),tint,0.024,turn)
			Gun.LASER:
				_ring(lamps,pivot,0.233,0.073,0.165,K.WHITE,8,slant)
				lens.wheel(pivot,0.142,0.271,tint,slant)
			Gun.ARC:
				for j in 3:
					var cap := pivot+edge*(0.068+j*0.111)
					lamps.block(cap,Vector3(0.221,0.112,0.202),GOLD,0.032,slant)
					lens.block(cap+edge*0.061,Vector3(0.142,0.091,0.127),tint,0.024,slant)
			Gun.FROST:
				lamps.block(pivot+edge*0.041,Vector3(0.22,0.398,0.252),K.WHITE,0.079,slant)
				lens.profile(pivot+edge*0.196,PackedVector2Array([Vector2(-0.096,0),
					Vector2(0.096,0),Vector2(0,0.352)]),0.21,tint,slant)
			Gun.GRAVITY:
				_ring(lamps,pivot,0.229,0.056,0.097,GOLD,10,Vector3(0.41,s*0.612,0.66))
				lens.wheel(pivot+edge*0.24,0.107,0.139,tint)
			Gun.MORTAR:
				var vent := seat+Vector3(s*0.084,0.149,-0.25)
				lamps.wheel(vent,0.165,0.593,METAL,TOP)
				lamps.wheel(vent+Vector3.UP*0.289,0.193,0.118,BRASS,TOP)
				lens.wheel(vent+Vector3.UP*0.341,0.127,0.056,tint,TOP)
			Gun.BLADE:
				var vane := Vector3(-1.28,s*0.46,-s*0.12)
				lamps.block(pivot,Vector3(0.148,0.694,0.158),JADE,0.039,vane)
				lens.block(pivot+Vector3.UP*0.063,Vector3(0.106,0.65,0.089),tint,0.025,vane)
			_:
				if kind>=Gun.KITE:
					Gadget.fins(lamps,lens,kind,s,pivot,edge,tint)
				elif kind>=Gun.DRAGON:
					Power.fins(lamps,lens,kind,s,pivot,edge,tint)
				else:
					Mechanical.fins(lamps,lens,kind,s,pivot,edge,tint)
	gold.finish(rig, "Gilding").visible = false
	var wings := lamps.finish(rig,"Fins")
	var illuminated := K.led(tint,2.55)
	illuminated.resource_local_to_scene = true
	lens.finish(wings,"VaneLight",Vector3.ZERO,illuminated).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wings.visible = false


func set_rank(rank: int) -> void:
	if _rank == rank:
		return
	_rank = rank
	_trim.visible = rank >= 1
	_fins.visible = rank >= 2


static func _suspension(frame: K, rig: Node3D, kind: int) -> void:
	var z := -0.245 if kind != 2 else -0.083
	frame.wheel(Vector3(0, -0.305, z), 0.257, 0.137, COAL, TOP)
	frame.wheel(Vector3(0, -0.387, z), 0.283, 0.084, GOLD, TOP)
	frame.collar(Vector3(0,-0.458,z),0.242,0.154,0.081,METAL,TOP)
	# Expansion gauges in the brass shoe follow the receiver's pressure.
	# Alpha is an inlay marker on opaque steel, never transparency.
	var tint := Color(Build.TONES[kind],0.42)
	for i in 6:
		var a := i*TAU/6.0
		var axis := Vector3(sin(a),0,cos(a))
		var foot := Vector3(0,-0.391,z)+axis*0.269
		frame.tile(foot,Vector3(0.143,0.092,0.052),COAL,Vector3(0,a,0))
		frame.tile(foot+axis*0.027,Vector3(0.095,0.041,0.022),tint,Vector3(0,a,0))
	var plume := K.new()
	plume.wheel(Vector3.ZERO, 0.165, 0.068, MINT, TOP)
	plume.wheel(Vector3(0,-0.07,0),0.088,0.093,MINT,TOP,6)
	for i in 3:
		var a := TAU*i/3.0
		plume.tile(Vector3(0.121*sin(a),-0.048,0.121*cos(a)),Vector3(0.051,0.067,0.042),MINT,Vector3(0,a,0))
	plume.finish(rig, "Induction", Vector3(0, -0.512, z), K.led(MINT, 2.4))
	if kind not in [Gun.ROCKET,Gun.FAN,Gun.ARC,Gun.FROST,Gun.GRAVITY,Gun.MORTAR,Gun.FUSE,Gun.GONG,Gun.MINE,Gun.LAMP]:
		return
	# Knotted silk charms hang clear of the induction stabilizer.
	var anchor := Vector3(-0.325,-0.235,-0.56)
	if kind == Gun.FAN:
		anchor = Vector3(-0.286,-0.125,-0.592)
	elif kind == Gun.ARC:
		anchor = Vector3(-0.268,-0.128,-0.659)
	elif kind == Gun.MORTAR:
		anchor = Vector3(-0.368,-0.275,-0.233)
	elif kind == Gun.MINE:
		anchor = Vector3(-0.245,0.166,0.545)
	elif kind == Gun.LAMP:
		anchor = Vector3(0,-0.322,0.292)
	elif kind == Gun.FUSE:
		anchor = Vector3(-0.387,-0.241,-0.526)
	elif kind == Gun.FROST:
		anchor = Vector3(-0.275,-0.17,-0.536)
	elif kind == Gun.GRAVITY:
		anchor = Vector3(-0.274,-0.209,-0.41)
	frame.wheel(anchor, 0.074, 0.102, GOLD, SIDE)
	var silk := K.new()
	var cord := VIOLET if kind==Gun.ARC else VERMILION
	silk.block(Vector3(0, -0.079, 0), Vector3(0.032, 0.168, 0.039), LACQUER, 0.005)
	silk.block(Vector3(0, -0.147, 0), Vector3(0.132, 0.114, 0.134), cord if kind in [Gun.ARC,Gun.FAN] else Color("aadd46"), 0.025)
	silk.block(Vector3(0, -0.218, 0), Vector3(0.099, 0.065, 0.094), GOLD, 0.011)
	for i in [-1, 0, 1]:
		silk.block(Vector3(0, -0.341, i * 0.051), Vector3(0.085, 0.193, 0.047),
				cord if i != 0 else (INDIGO if kind==Gun.ARC else LACQUER), 0.008, Vector3(-i * 0.154, 0, 0))
	var charm := silk.finish(rig,"Silk",anchor)
	if kind == Gun.MORTAR:
		charm.scale = Vector3.ONE*0.68


static func _gatling(frame: K, rig: Node3D) -> void:
	frame.block(Vector3(0, 0, -0.323), Vector3(0.597, 0.568, 0.91), COAL, 0.079)
	frame.block(Vector3(0, 0, -0.706), Vector3(0.629, 0.611, 0.098), GOLD, 0.077)
	frame.block(Vector3(0, 0, -0.784), Vector3(0.395, 0.386, 0.107), METAL, 0.059)
	frame.block(Vector3(0, 0, -0.839), Vector3(0.256, 0.202, 0.045), MINT, 0.028)
	frame.block(Vector3(0, 0, -0.269), Vector3(0.69, 0.652, 0.597), K.ORANGE, 0.083, Vector3.ZERO, 0.025)
	frame.block(Vector3(0, 0.339, -0.27), Vector3(0.314, 0.077, 0.338), BRASS, 0.021)
	frame.block(Vector3(0, 0.397, -0.27), Vector3(0.236, 0.126, 0.243), GOLD, 0.023)
	frame.block(Vector3(0, 0.454, -0.276), Vector3(0.104, 0.029, 0.114), COAL, 0.006)
	frame.block(Vector3(0, 0.332, -0.564), Vector3(0.279, 0.11, 0.148), GOLD, 0.018)
	for s in [-1, 1]:
		frame.block(Vector3(s * 0.118, 0.395, -0.269), Vector3(0.144, 0.062, 0.026), COAL, 0.009, SIDE)
		frame.block(Vector3(s * 0.348, 0, -0.263), Vector3(0.393, 0.238, 0.063), BRASS, 0.02, SIDE)
		frame.block(Vector3(s * 0.381, 0, -0.263), Vector3(0.328, 0.167, 0.046), COAL, 0.021, SIDE)
		for i in [-1, 0, 1]:
			frame.block(Vector3(s * 0.409, 0, -0.26 + i * 0.091), Vector3(0.043, 0.123, 0.015),
					K.STEEL, 0.006, Vector3(0.28, PI / 2, 0))
		frame.block(Vector3(s * 0.3, 0.046, -0.591), Vector3(0.034, 0.149, 0.074), GOLD, 0.011)
	frame.wheel(Vector3(0, 0, 0.086), 0.349, 0.147, METAL)
	frame.wheel(Vector3(0, 0, 0.153), 0.31, 0.051, K.STEEL)
	# Guard over the belt, two cold bands on the stator and six hot bores.
	for z in [-0.528,-0.199]:
		frame.block(Vector3(-0.228,0.361,z),Vector3(0.079,0.207,0.069),GOLD,0.015)
	frame.block(Vector3(-0.228,0.464,-0.361),Vector3(0.092,0.079,0.407),COAL,0.02)
	frame.tile(Vector3(-0.228,0.505,-0.36),Vector3(0.059,0.271,0.024),BRASS,TOP)
	frame.collar(Vector3(0,0,0.257),0.304,0.286,0.218,COAL)
	for z in [0.213,0.319]:
		frame.collar(Vector3(0,0,z),0.322,0.296,0.061,Color("20d0db",0.42))
	var rotary := K.new()
	rotary.wheel(Vector3(0, 0, 0.458), 0.099, 0.616, COAL)
	for z in [0.51, 0.641]:
		rotary.wheel(Vector3(0, 0, z), 0.306, 0.106, COAL, Vector3.ZERO, 12)
		rotary.collar(Vector3(0,0,z+0.021),0.312,0.284,0.046,METAL,Vector3.ZERO,12)
	for i in 6:
		var p := Vector3(cos(TAU * i / 6), sin(TAU * i / 6), 0) * 0.178
		rotary.wheel(p + Vector3(0, 0, 0.465), 0.084, 0.646, K.STEEL)
		rotary.wheel(p + Vector3(0, 0, 0.73), 0.097, 0.084, METAL)
		rotary.collar(p+Vector3.BACK*0.791,0.093,0.064,0.062,GOLD,Vector3.ZERO,8,Color("150d17"))
		rotary.wheel(p+Vector3.BACK*0.782,0.073,0.017,Color("090914"))
	rotary.wheel(Vector3(0, 0, 0.764), 0.088, 0.057, BRASS)
	var rotor := rotary.finish(rig,"Rotor")
	var inlay := K.new()
	for i in 6:
		var v := Vector3(cos(TAU*i/6),sin(TAU*i/6),0)
		inlay.wheel(v*0.178+Vector3.BACK*0.793,0.025,0.009,GOLD)
		frame.block(Vector3(0.335*v.x,0.335*v.y,0.083),Vector3(0.066,0.096,0.207),BRASS,
			0.014,Vector3(0,0,TAU*i/6))
	var light := K.led(Color("ff590a"),0.0)
	light.albedo_color = Color("140b11")
	light.resource_local_to_scene = true
	inlay.finish(rotor,"HotBores",Vector3.ZERO,light)


static func _rail(frame: K, rig: Node3D) -> void:
	frame.wheel(Vector3(0, 0, -0.334), 0.324, 0.82, COAL)
	frame.wheel(Vector3(0, 0, -0.688), 0.369, 0.074, GOLD)
	frame.wheel(Vector3(0, 0, -0.759), 0.243, 0.096, FOREST)
	frame.wheel(Vector3(0, 0, -0.814), 0.151, 0.036, MINT)
	frame.wheel(Vector3(0, 0, -0.311), 0.373, 0.476, FOREST)
	frame.wheel(Vector3(0, 0, -0.317), 0.378, 0.205, JADE)
	frame.wheel(Vector3(0, 0, -0.023), 0.369, 0.103, GOLD)
	frame.wheel(Vector3(0, 0, 0.244), 0.149, 0.498, FOREST)
	frame.wheel(Vector3(0, 0, 0.472), 0.165, 0.107, JADE)
	frame.wheel(Vector3(0, 0, 0.537), 0.134, 0.056, COAL)
	frame.block(Vector3(0, 0.355, -0.27), Vector3(0.231, 0.077, 0.239), GOLD, 0.016)
	frame.block(Vector3(0, 0.396, -0.27), Vector3(0.124, 0.023, 0.135), FOREST, 0.007)
	var slides := K.new()
	var prism := K.new()
	for s in [-1, 1]:
		frame.collar(Vector3(0,0,-0.318+s*0.128),0.392,0.346,0.048,BRASS)
		for j in 3:
			var rail := Vector3(s*0.141,0.305,-0.303+j*0.087)
			frame.tile(rail,Vector3(0.096,0.053,0.113),FOREST,TOP)
			frame.tile(rail+Vector3.UP*0.059,Vector3(0.073,0.039,0.034),Color(MINT,0.42),TOP)
		frame.block(Vector3(s * 0.297, -0.119, -0.279), Vector3(0.492, 0.19, 0.104), COAL, 0.03, SIDE)
		frame.wheel(Vector3(s * 0.356, -0.084, -0.336), 0.143, 0.086, GOLD, SIDE)
		frame.wheel(Vector3(s * 0.399, -0.084, -0.336), 0.104, 0.033, COAL, SIDE)
		frame.wheel(Vector3(s * 0.42, -0.084, -0.336), 0.076, 0.038, BRASS, SIDE)
		frame.block(Vector3(s * 0.263, -0.223, -0.029), Vector3(0.098, 0.087, 0.248), GOLD, 0.019)
		slides.block(Vector3(0, s * 0.102, 0.463), Vector3(0.322, 0.118, 0.107), BRASS, 0.021)
		for flank in [-1, 1]:
			slides.block(Vector3(flank * 0.093, s * 0.137, 0.615), Vector3(0.163, 0.091, 0.324), GOLD, 0.015)
			prism.block(Vector3(flank * 0.093, s * 0.083, 0.628), Vector3(0.091, 0.025, 0.249), MINT, 0.005)
	var rails := slides.finish(rig, "MagneticRails")
	var light := K.new()
	for i in 3:
		var r := 0.31 - i * 0.03
		var z := i * 0.164
		# Extruded annuli keep the bore open, even in a front-on view.
		for j in 12:
			var a := Vector2.from_angle((j + 0.5) * TAU / 12.0)
			var b := Vector2.from_angle((j + 1.5) * TAU / 12.0)
			light.profile(Vector3(0, 0, z), PackedVector2Array([
					a * (r - 0.062), a * r, b * r, b * (r - 0.062)]), 0.073, MINT, Vector3.ZERO, 0.003)
	var glow := K.led(Color("14ff94"), 1.1)
	glow.resource_local_to_scene = true
	light.finish(rig, "Coils", Vector3.ZERO, glow)
	prism.finish(rails, "ArcGuides", Vector3.ZERO, glow)
	var bore := K.new()
	bore.wheel(Vector3(0, 0, 0.557), 0.084, 0.037, MINT)
	bore.finish(rig, "Capacitor", Vector3.ZERO, glow)


static func _salvo(frame: K, rig: Node3D) -> void:
	frame.block(Vector3(0, 0, -0.261), Vector3(0.659, 0.649, 0.96), LACQUER, 0.069)
	frame.block(Vector3(0, 0, -0.611), Vector3(0.711, 0.681, 0.093), GOLD, 0.049)
	frame.block(Vector3(0, 0, -0.057), Vector3(0.726, 0.712, 0.498), VERMILION, 0.053)
	frame.block(Vector3(0, 0, 0.184), Vector3(0.704, 0.704, 0.064), COAL)
	for s in [-1, 1]:
		frame.block(Vector3(s * 0.173, 0.33, -0.225), Vector3(0.254, 0.156, 0.618), LACQUER, 0.034)
		frame.block(Vector3(s * 0.173, 0.38, -0.313), Vector3(0.267, 0.133, 0.297), VERMILION, 0.025)
		frame.block(Vector3(s * 0.173, 0.423, -0.082), Vector3(0.193, 0.046, 0.145), COAL, 0.019)
		var diamond := Vector3(0, PI / 2, PI / 4)
		frame.block(Vector3(s * 0.357, 0, -0.114), Vector3(0.582, 0.582, 0.063), LACQUER, 0.024, SIDE)
		frame.block(Vector3(s * 0.389, 0, -0.114), Vector3(0.382, 0.382, 0.042), GOLD, 0.014, diamond)
		frame.block(Vector3(s * 0.409, 0, -0.114), Vector3(0.31, 0.31, 0.022), LACQUER, 0.009, diamond)
		for i in 4:
			var p := Vector3(s * 0.428, cos(i * PI / 2) * 0.086, sin(i * PI / 2) * 0.086 - 0.114)
			frame.wheel(p, 0.063, 0.028, GOLD, SIDE)
			frame.wheel(p + Vector3(s * 0.016, 0, 0), 0.03, 0.011, LACQUER, SIDE)
		frame.wheel(Vector3(s * 0.431, 0, -0.114), 0.044, 0.038, GOLD, SIDE)
	var loaded := K.new()
	for i in 4:
		var side := -1 if i % 2 == 0 else 1
		var row := -1 if i < 2 else 1
		var p := Vector3(side * 0.177, row * 0.177, 0)
		frame.block(p + Vector3(0, 0, 0.372), Vector3(0.338, 0.338, 0.364), LACQUER, 0.037)
		frame.block(p + Vector3(0, 0, 0.539), Vector3(0.341, 0.341, 0.103), VERMILION, 0.023)
		frame.block(p + Vector3(0, 0, 0.591), Vector3(0.305, 0.305, 0.029), GOLD, 0.035)
		frame.block(p + Vector3(0, 0, 0.607), Vector3(0.245, 0.245, 0.032), COAL, 0.023)
		frame.wheel(p + Vector3(0, 0, -0.746), 0.129, 0.069, COAL)
		frame.wheel(p + Vector3(0, 0, -0.784), 0.083, 0.034, BRASS)
		loaded.wheel(p + Vector3(0, 0, 0.602), 0.096, 0.12, GOLD)
		loaded.wheel(p + Vector3(0, 0, 0.685), 0.088, 0.066, VERMILION)
		loaded.wheel(p + Vector3(0, 0, 0.727), 0.051, 0.044, GOLD)
		var lid := K.new()
		lid.block(Vector3(0, -row * 0.081, 0), Vector3(0.287, 0.175, 0.042), VERMILION, 0.015)
		lid.block(Vector3(0, -row * 0.161, 0), Vector3(0.271, 0.031, 0.059), GOLD, 0.008)
		lid.tile(Vector3(0,-row*0.079,0.024),Vector3(0.125,0.089,0.018),GOLD,Vector3(0,0,PI/4))
		lid.tile(Vector3(0,-row*0.079,0.033),Vector3(0.065,0.047,0.012),LACQUER,Vector3(0,0,PI/4))
		frame.collar(p+Vector3.FORWARD*0.806,0.096,0.061,0.037,BRASS)
		frame.wheel(p+Vector3.FORWARD*0.803,0.053,0.017,Color(VERMILION,0.42))
		lid.finish(rig, "Hatch%d" % i, p + Vector3(0, row * 0.148, 0.635))
	loaded.finish(rig, "Volley")


static func _ember(light: K, rig: Node3D, tint: Color) -> void:
	var lamp := K.led(tint,1.5)
	lamp.resource_local_to_scene = true
	var piece := light.finish(rig,"Ember",Vector3.ZERO,lamp)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# Open polygon rings leave a real bore, even in the orthographic top view.
static func _ring(body: K, at: Vector3, r: float, band: float, depth: float, tint: Color,
		sides := 12, rotation := Vector3.ZERO) -> void:
	for i in sides:
		var a := Vector2.from_angle((i+0.50)*TAU/sides)
		var b := Vector2.from_angle((i+1.50)*TAU/sides)
		body.profile(at,PackedVector2Array([a*(r-band),a*r,b*r,b*(r-band)]),
				depth,tint,rotation,0.004)


static func _fan(frame: K, rig: Node3D) -> void:
	# Lacquered hinge and five separate, splayed barrels.
	frame.block(Vector3(0,0,-0.42),Vector3(0.56,0.42,0.88),COAL,0.082)
	frame.block(Vector3(0,0,-0.68),Vector3(0.62,0.46,0.22),LACQUER,0.071)
	frame.block(Vector3(0,0,-0.52),Vector3(0.65,0.48,0.094),GOLD,0.069)
	for s in [-1,1]:
		frame.block(Vector3(s*0.28,0,-0.19),Vector3(0.22,0.35,0.53),VERMILION,0.06,Vector3(0,s*0.41,0))
		frame.wheel(Vector3(s*0.412,0,-0.128),0.124,0.066,GOLD,SIDE)
		frame.wheel(Vector3(s*0.452,0,-0.128),0.073,0.044,COAL,SIDE)
	frame.wheel(Vector3(0,0.184,-0.129),0.27,0.12,BRASS,TOP)
	frame.wheel(Vector3(0,0.245,-0.129),0.213,0.064,GOLD,TOP)
	frame.wheel(Vector3(0,0.287,-0.129),0.151,0.061,LACQUER,TOP)
	var light := K.new()
	light.block(Vector3(0,0.326,-0.129),Vector3(0.126,0.024,0.126),GOLD,0.012,Vector3(0,PI/4,0))
	var fan := K.new()
	for i in range(-2,3):
		var yaw := Vector3(0,i*0.276,0)
		var axis := Vector3.BACK.rotated(Vector3.UP,yaw.y)
		var base := Vector3(0,0,-0.195)
		fan.block(base+axis*0.535,Vector3(0.158,0.295,0.626),BRASS,0.038,yaw)
		fan.block(base+axis*0.634,Vector3(0.168,0.323,0.315),GOLD,0.043,yaw)
		fan.block(base+axis*0.788,Vector3(0.207,0.336,0.093),LACQUER,0.041,yaw)
		fan.block(base+axis*0.908,Vector3(0.229,0.351,0.163),GOLD,0.049,yaw)
		fan.block(base+axis*0.985,Vector3(0.209,0.307,0.057),METAL,0.033,yaw)
		fan.block(base+axis*1.011,Vector3(0.14,0.243,0.02),COAL,0.027,yaw)
		fan.tile(base+axis*1.02,Vector3(0.082,0.128,0.012),BRASS,yaw)
		fan.tile(base+axis*1.029,Vector3(0.061,0.101,0.012),COAL,yaw)
		var crown := base+axis*0.693+Vector3.UP*0.172
		fan.block(crown,Vector3(0.159,0.036,0.364),BRASS,0.011,yaw)
		fan.block(crown+Vector3.UP*0.018,Vector3(0.126,0.033,0.306),VERMILION,0.011,yaw)
		fan.block(crown+Vector3.UP*0.036,Vector3(0.067,0.01,0.067),GOLD,0.004,yaw+Vector3.UP*PI/4)
		fan.wheel(crown-axis*0.119+Vector3.UP*0.042,0.024,0.018,GOLD,TOP)
		fan.wheel(crown+axis*0.119+Vector3.UP*0.042,0.024,0.018,GOLD,TOP)
	fan.finish(rig,"Fan")
	_ember(light,rig,Color("ffae2e"))


static func _laser(frame: K, rig: Node3D) -> void:
	# Porcelain cladding around a pink oscillator. A mechanical iris spins near the tip.
	frame.wheel(Vector3(0,0,-0.03),0.182,1.713,COAL)
	frame.wheel(Vector3(0,0,-0.437),0.295,0.754,ROSE)
	frame.wheel(Vector3(0,0,-0.763),0.314,0.077,GOLD)
	frame.wheel(Vector3(0,0,-0.665),0.321,0.104,METAL)
	frame.wheel(Vector3(0,0,-0.46),0.331,0.315,K.WHITE)
	frame.wheel(Vector3(0,0,-0.096),0.31,0.089,GOLD)
	frame.wheel(Vector3(0,0,0.071),0.26,0.22,METAL)
	var light := K.new()
	for s in [-1,1]:
		frame.block(Vector3(0.222*s,0,-0.269),Vector3(0.139,0.235,0.758),K.PEARL,0.042)
		frame.block(Vector3(0.26*s,0,0.176),Vector3(0.138,0.274,0.549),K.WHITE,0.037)
		frame.block(Vector3(0.328*s,0,0.158),Vector3(0.039,0.163,0.363),LACQUER,0.01)
		light.block(Vector3(0.348*s,0,0.152),Vector3(0.022,0.066,0.302),ROSE,0.008)
	for i in 4:
		var fin := Vector3(0,0.326,-0.389+i*0.13)
		frame.block(fin,Vector3(0.237,0.191,0.076),METAL,0.023)
		frame.block(fin+Vector3.UP*0.087,Vector3(0.223,0.043,0.078),K.PEARL,0.015)
	frame.wheel(Vector3(0,0,0.527),0.202,0.573,ROSE)
	frame.wheel(Vector3(0,0,0.824),0.149,0.131,GOLD)
	light.wheel(Vector3(0,0,0.887),0.092,0.081,K.WHITE)
	var iris := K.new()
	for i in 4:
		iris.tile(Vector3.UP.rotated(Vector3.BACK,i*PI/2)*0.262+Vector3.BACK*0.727,
			Vector3(0.123,0.069,0.041),K.WHITE,Vector3(0,0,i*PI/2))
	_ring(iris,Vector3(0,0,0.602),0.331,0.094,0.168,COAL,8)
	_ring(iris,Vector3(0,0,0.693),0.307,0.063,0.069,GOLD,8)
	iris.finish(rig,"Iris")
	_ember(light,rig,Color("ff479e"))


static func _arc(frame: K, rig: Node3D) -> void:
	# Double thunder drum with brass lugs and a charged tuning fork.
	frame.block(Vector3(0,0,-0.314),Vector3(0.512,0.534,0.875),INDIGO,0.098)
	frame.block(Vector3(0,0,-0.679),Vector3(0.563,0.581,0.108),GOLD,0.084)
	frame.wheel(Vector3(0,0,-0.224),0.39,0.712,VIOLET,SIDE)
	frame.wheel(Vector3(0,0,-0.224),0.375,0.759,GOLD,SIDE)
	frame.wheel(Vector3(0,0,-0.224),0.306,0.804,INDIGO,SIDE)
	frame.wheel(Vector3(0,0,-0.224),0.263,0.831,VIOLET,SIDE)
	var fork := K.new()
	var light := K.new()
	for s in [-1,1]:
		for i in 8:
			var a := i*TAU/8
			frame.wheel(Vector3(s*0.389,cos(a)*0.333,-0.224+sin(a)*0.333),0.041,0.055,BRASS,SIDE)
		# Split zigzag inlay on the drum heads.
		for k in [-1,1]:
			light.block(Vector3(s*0.429,k*0.094,-0.224+k*0.028),Vector3(0.042,0.272,0.069),K.WHITE,0.012,Vector3(0.706,0,0))
		light.block(Vector3(s*0.429,0,-0.224),Vector3(0.043,0.061,0.229),K.WHITE,0.012)
		var root := Vector3(s*0.237,0,0)
		fork.block(root+Vector3.BACK*0.34,Vector3(0.195,0.278,0.716),METAL,0.045)
		for i in 3:
			fork.block(root+Vector3.BACK*(0.188+i*0.131),Vector3(0.241,0.323,0.073),GOLD,0.025)
		fork.wheel(root+Vector3.BACK*0.682,0.167,0.24,VIOLET)
		fork.wheel(root+Vector3.BACK*0.764,0.173,0.11,GOLD)
		fork.collar(root+Vector3.BACK*0.812,0.144,0.091,0.073,INDIGO)
		fork.wheel(root+Vector3.BACK*0.832,0.104,0.072,K.WHITE)
	light.wheel(Vector3(0,0,0.313),0.089,0.471,ICE)
	fork.finish(rig,"Fork")
	_ember(light,rig,Color("bc9eff"))


static func _frost(frame: K, rig: Node3D) -> void:
	# Six white petals surround the exposed ice lance.
	frame.wheel(Vector3(0,0,-0.287),0.299,0.998,K.INK)
	frame.wheel(Vector3(0,0,-0.593),0.329,0.269,K.BLUE)
	frame.wheel(Vector3(0,0,-0.721),0.331,0.074,GOLD)
	frame.wheel(Vector3(0,0,-0.331),0.342,0.264,K.WHITE)
	frame.wheel(Vector3(0,0,-0.148),0.352,0.138,K.BLUE)
	frame.wheel(Vector3(0,0,-0.074),0.354,0.063,GOLD)
	var petals := K.new()
	var light := K.new()
	for s in [-1,1]:
		frame.wheel(Vector3(s*0.367,0,-0.417),0.194,0.075,GOLD,SIDE)
		frame.wheel(Vector3(s*0.405,0,-0.417),0.156,0.052,K.BLUE,SIDE)
		for j in 3:
			light.block(Vector3(s*0.438,0,-0.417),Vector3(0.037,0.253,0.035),K.WHITE,0.007,Vector3(j*PI/3,0,0))
	for i in 6:
		var a := TAU*i/6
		var v := Vector3(cos(a),sin(a),0)
		var rot := Vector3(0,0,a)
		frame.block(v*0.32+Vector3.FORWARD*0.451,Vector3(0.081,0.138,0.41),K.INK,0.02,rot)
		if i%3 != 0:
			light.block(v*0.358+Vector3.FORWARD*0.451,Vector3(0.043,0.056,0.268),ICE,0.014,rot)
		petals.block(v*0.299+Vector3.BACK*0.29,Vector3(0.148,0.293,0.438),K.BLUE,0.041,rot)
		petals.block(v*0.352+Vector3.BACK*0.359,Vector3(0.121,0.209,0.389),K.WHITE,0.052,rot)
		petals.block(v*0.372+Vector3.BACK*0.576,Vector3(0.086,0.124,0.188),ICE,0.029,rot)
		petals.tile(v*0.415+Vector3.BACK*0.543,Vector3(0.173,0.062,0.028),K.BLUE,
			(Basis.from_euler(rot)*Basis(Vector3.UP,PI/2)).get_euler())
		petals.block(v*0.322+Vector3.BACK*0.256,Vector3(0.221,0.262,0.065),GOLD,0.039,rot)
	light.wheel(Vector3(0,0,0.414),0.178,0.491,K.WHITE,Vector3.ZERO,6)
	light.wheel(Vector3(0,0,0.714),0.091,0.167,K.WHITE,Vector3.ZERO,6)
	petals.finish(rig,"Lotus")
	_ember(light,rig,ICE)


static func _gravity(frame: K, rig: Node3D) -> void:
	# A tilted armillary sphere orbits the floating dark core.
	frame.block(Vector3(0,0,-0.503),Vector3(0.661,0.583,0.664),INDIGO,0.121)
	frame.block(Vector3(0,0,-0.662),Vector3(0.694,0.617,0.107),GOLD,0.152)
	frame.block(Vector3(0,0,-0.375),Vector3(0.703,0.624,0.113),VIOLET,0.167)
	var orbit := K.new()
	var light := K.new()
	for s in [-1,1]:
		frame.wheel(Vector3(s*0.34,0,-0.444),0.154,0.071,BRASS,SIDE)
		frame.wheel(Vector3(s*0.372,0,-0.444),0.124,0.074,GOLD,SIDE)
		frame.wheel(Vector3(s*0.409,0,-0.444),0.076,0.047,INDIGO,SIDE)
		frame.block(Vector3(0,s*0.123,-0.138),Vector3(0.131,0.113,0.361),GOLD,0.021)
		light.block(Vector3(s*0.434,0,-0.444),Vector3(0.047,0.077,0.077),VIOLET,0.009,Vector3(PI/4,0,0))
	frame.wheel(Vector3(0,0.293,-0.45),0.19,0.094,GOLD,TOP)
	frame.wheel(Vector3(0,0.329,-0.45),0.143,0.074,INDIGO,TOP)
	light.block(Vector3(0,0.387,-0.45),Vector3(0.154,0.09,0.124),VIOLET,0.019,Vector3(0,PI/4,0))
	var center := Chambers.Clockwork.ORIGIN
	_ring(orbit,center,0.461,0.054,0.081,VIOLET,16,Vector3(1.183,0,0))
	_ring(orbit,center,0.474,0.023,0.049,GOLD,16,Vector3(1.183,0,0))
	for s in [-1,1]:
		orbit.block(center+Vector3.RIGHT*0.442*s,Vector3(0.095,0.137,0.117),BRASS,0.04)
		orbit.block(center+Vector3.RIGHT*0.495*s,Vector3(0.04,0.104,0.098),K.WHITE,0.019)
		orbit.collar(center+Vector3.RIGHT*0.446*s,0.123,0.081,0.047,GOLD,SIDE)
	frame.wheel(center,0.169,0.157,INDIGO)
	for s in [-1,1]:
		frame.wheel(center+Vector3.BACK*0.087*s,0.127,0.062,BRASS)
		light.wheel(center+Vector3.BACK*0.129*s,0.094,0.067,K.WHITE)
	light.wheel(center,0.174,0.077,VIOLET)
	orbit.finish(rig,"Orrery")
	_ember(light,rig,Color("d252ff"))


static func _mortar(frame: K, rig: Node3D) -> void:
	# Thick furnace barrel, two independent smoke stacks, pressure gauge.
	frame.wheel(Vector3(0,0,-0.353),0.458,0.867,COAL)
	frame.wheel(Vector3(0,0,-0.656),0.479,0.163,BRASS)
	frame.wheel(Vector3(0,0,-0.338),0.478,0.453,LACQUER)
	frame.wheel(Vector3(0,0,-0.111),0.487,0.117,GOLD)
	var light := K.new()
	var stacks := K.new()
	for s in [-1,1]:
		var p := Vector3(s*0.366,0,-0.366)
		frame.wheel(p+Vector3.UP*0.246,0.128,0.55,COAL,TOP)
		frame.wheel(p+Vector3.UP*0.467,0.168,0.122,GOLD,TOP)
		frame.wheel(p+Vector3.UP*0.532,0.125,0.053,METAL,TOP)
		frame.collar(p+Vector3.UP*0.564,0.112,0.071,0.058,BRASS,TOP)
		for j in 3:
			frame.tile(p+Vector3(0,0.19+j*0.079,0.117),Vector3(0.154,0.042,0.031),BRASS)
		stacks.wheel(p+Vector3.UP*0.562,0.077,0.028,K.ORANGE,TOP)
		frame.wheel(p+Vector3.RIGHT*s*0.11,0.174,0.107,GOLD,SIDE)
		frame.wheel(p+Vector3.RIGHT*s*0.153,0.137,0.071,K.WHITE,SIDE)
	var barrel := K.new()
	_ring(barrel,Vector3.BACK*0.262,0.371,0.108,0.65,METAL,8)
	for i in 3:
		_ring(barrel,Vector3.BACK*(0.111+i*0.11),0.407,0.046,0.068,K.ORANGE,8)
	_ring(barrel,Vector3.BACK*0.546,0.458,0.178,0.145,COAL,8)
	_ring(barrel,Vector3.BACK*0.666,0.466,0.182,0.095,GOLD,8)
	light.wheel(Vector3.BACK*0.095,0.271,0.061,K.ORANGE)
	_ring(light,Vector3.BACK*0.593,0.271,0.044,0.074,K.ORANGE,8)
	stacks.finish(rig,"Boilers",Vector3.ZERO,K.led(Color("ff822d"),1.94))
	barrel.finish(rig,"Chamber")
	_ember(light,rig,Color("ff620d"))


static func _blade(frame: K, rig: Node3D) -> void:
	# Low slung twin guides and an exposed horizontal saw.
	frame.block(Vector3(0,0,-0.424),Vector3(0.689,0.447,0.812),FOREST,0.112)
	frame.block(Vector3(0,0,-0.743),Vector3(0.719,0.463,0.094),GOLD,0.086)
	frame.block(Vector3(0,0,-0.465),Vector3(0.748,0.469,0.231),JADE,0.087)
	for s in [-1,1]:
		frame.block(Vector3(0.277*s,-0.117,0.125),Vector3(0.18,0.183,0.993),COAL,0.042)
		frame.block(Vector3(0.277*s,-0.117,0.582),Vector3(0.21,0.214,0.144),GOLD,0.041)
		frame.wheel(Vector3(0.374*s,0,-0.337),0.122,0.114,K.WHITE,SIDE)
		frame.wheel(Vector3(0.434*s,0,-0.337),0.083,0.059,COAL,SIDE)
		frame.wheel(Vector3(0.467*s,0,-0.337),0.041,0.058,EMERALD,SIDE)
	var saw := K.new()
	var light := K.new()
	var center := Vector3(0,0.108,0.299)
	saw.wheel(Vector3.ZERO,0.442,0.129,EMERALD,TOP,12)
	saw.wheel(Vector3.UP*0.071,0.365,0.09,COAL,TOP,12)
	saw.wheel(Vector3.UP*0.119,0.235,0.074,GOLD,TOP)
	saw.wheel(Vector3.UP*0.155,0.145,0.064,FOREST,TOP)
	for i in 8:
		var a := i*TAU/8
		var v := Vector3(cos(a),0,sin(a))
		Ammunition.tooth(saw,a,K.WHITE)
		saw.wheel(v*0.302+Vector3.UP*0.119,0.039,0.028,EMERALD,TOP)
		saw.tile(v*0.304+Vector3.UP*0.119,Vector3(0.104,0.039,0.019),K.WHITE,
			(Basis(Vector3.UP,-a-PI/8)*Basis.from_euler(TOP)).get_euler())
	for i in 3:
		var rib := Vector3(0,0.211,-0.299-i*0.133)
		frame.block(rib,Vector3(0.382,0.082,0.077),GOLD,0.029)
		frame.block(rib+Vector3.UP*0.044,Vector3(0.228,0.041,0.077),COAL,0.009)
	light.wheel(center+Vector3.UP*0.186,0.083,0.043,EMERALD,TOP)
	saw.finish(rig,"Saw",center)
	_ember(light,rig,EMERALD)


func pose(t: float, kick: float, charge: float) -> void:
	var stroke := clampf(kick, 0.0, 1.0)
	# Fast slide return, then a small damped overshoot before locking.
	var hit := stroke*stroke*(1.0+0.12*_rank)-0.126*sin(stroke*PI)
	var fill := clampf(charge, 0.0, 1.0)
	var pressure := clampf(fill*0.61+stroke*0.79+carrier.heat*0.38,0.0,1.0)
	if _pressure!=pressure:
		_pressure = pressure
		_receiver.set_instance_shader_parameter(&"pressure",pressure)
	if not fittings.pieces.is_empty(): fittings.animate(_kind,t,hit,fill,_rank)
	_jet.rotation.y = t*(2.35+_rank*0.7)+hit*0.7
	_jet.scale.y = 0.94 + 0.123 * sin(t * 13.7 + _kind) + 0.43 * hit
	if _rank >= 1:
		_trim.position.z = 0.062*fill-0.128*hit
	if _rank >= 2:
		_fins.scale.x = 1.0 + fill*0.12 + hit*0.25
		_fins.position.z = -0.13*hit
		_fins.rotation.x = -0.11*fill+0.27*hit
		_vane_light.emission_energy_multiplier = 1.34+1.37*fill+1.95*stroke
	if _kind >= Gun.FAN:
		_glow.emission_energy_multiplier = 1.04 + 1.33 * fill * fill + 1.79 * hit
		_tip = Build.MUZZLES[_kind]
	if _glass:
		_glass.set_instance_shader_parameter("seconds",t+0.21*hit)
	if _tassel:
		_tassel.rotation = Vector3(0.189+0.213*sin(5.4*t+_kind)+0.56*hit,0,-0.17+0.12*sin(4.3*t))
	match _kind:
		0:
			_bore_heat.emission_energy_multiplier = 0.46*fill*fill + 3.52*stroke
			_action.rotation.z = t * (5.74+1.42*_rank) - hit * 0.285
			_action.position.z = -0.061 * hit
			_tip = 0.822 + _action.position.z
		1:
			_action.position.z = 0.049 * fill - 0.108 * hit
			_action.scale.y = 1.0+_rank*(0.11*fill+0.26*hit)
			_coils.position.z = 0.094 + 0.071 * fill
			_coils.scale.z = 1.0 - 0.104 * fill
			_coils.rotation.z = t * 0.873
			_glow.emission_energy_multiplier = 0.73 + fill * fill * 2.51 + 1.16 * hit
			_tip = 0.833
		2:
			_action.position.z = -0.194 + smoothstep(0.74, 1.0, fill) * 0.201 - hit * 0.206
			for i in 4:
				var row := -1 if i < 2 else 1
				var opening := clampf((fill - 0.028 * i) * 1.63 + hit * 1.4, 0.0, 1.0)
				_hatches[i].rotation.x = -row * (0.167 + opening * 1.41)
			_tip = 0.831
		Gun.FAN:
			_action.scale.x = 0.88 + 0.16*fill + 0.19*hit + _rank*0.068
			_action.position.z = -0.135*hit
		Gun.LASER:
			_action.rotation.z = t*(3.71+1.83*_rank) + 0.174*hit
			_action.position.z = 0.045*fill - 0.073*hit
		Gun.ARC:
			_action.scale.x = 1.12 - 0.27*fill + 0.32*hit
			_action.position.z = 0.044*(fill-1.0) - 0.088*hit
		Gun.FROST:
			_action.rotation.z = t*0.714 - 0.294*hit
			_action.scale.x = 0.773 + 0.095*fill + 0.154*hit
			_action.scale.y = _action.scale.x
			_coils.position.z = 0.047*fill - 0.118*hit
		Gun.GRAVITY:
			_action.rotation.z = t*(2.23+_rank*0.56) + hit*0.62
			_action.rotation.z += 0.212*fill
		Gun.MORTAR:
			_action.position.z = 0.05*(fill-1.0) - 0.178*hit
			_coils.position.z = _action.position.z
		Gun.BLADE:
			_action.rotation.y = t*(8.12+1.64*_rank) + fill*0.45 - hit*1.224
			_seat(1.0-0.64*hit,0.293*hit)
		_:
			if _kind>=Gun.KITE:
				Gadget.pose(_kind,_action,_opposing,_coils,t,hit,fill)
			elif _kind>=Gun.DRAGON:
				Power.pose(_kind,_action,_opposing,_coils,t,hit,fill)
			else:
				Mechanical.pose(_kind,_action,_opposing,_coils,t,hit,fill,stroke_no)


func _seat(size: float, offset: float) -> void:
	var show_disc := size>0.062
	_action.visible = show_disc
	_coils.visible = show_disc
	if not show_disc: return
	_action.position.z = 0.299+offset
	_action.scale = Vector3.ONE*size
	_coils.scale = _action.scale
	_coils.position = _action.position-Vector3(0,0.108,0.299)*size

func response(motion: Traverse) -> void:
	# The chamber returns before the much lighter fins and ornaments.
	var heat := motion.heat
	var fire := motion.flash
	var flex := motion.pressure-0.384*motion.after
	_jet.rotation.x = 0.291*flex-0.16*motion.bank
	_jet.scale.y += 0.134*motion.after
	if _tassel:
		_tassel.rotation.x += motion.after*0.59
		_tassel.rotation.z -= motion.bank*0.827
		_lift_silk()
	if _rank>=2:
		_fins.rotation.z = 0.077*motion.bank-0.111*motion.after
		_vane_light.emission_energy_multiplier += fire*1.275
	if _glow: _glow.emission_energy_multiplier += fire*1.12
	if _kind==Gun.WHEEL:
		_action.rotation.z = motion.spin
		_bore_heat.emission_energy_multiplier += heat*1.36+fire*1.47
	elif _kind==Gun.BLADE:
		# The carriage is visibly empty until the next blank indexes up
		# from the cassette. The world owns all discs already in flight.
		if motion.age<0.012:
			_seat(1.0,motion.age*11.4)
		else:
			var feed := smoothstep(0.145,0.289,motion.age)
			_seat(feed,-0.231*(1.0-feed))


func _lift_silk() -> void:
	# Model the fringe as a rigid pendulum about its pin. Swing the
	# threads out over the deck when a bank puts the knot close to it.
	var y := position.y+(basis*_tassel.position).y
	var size := basis.y.length()*_tassel.scale.y
	if y>size*0.58: return
	var up := basis.transposed().y.normalized()
	var down := -_tassel.basis.y.normalized()
	var limit := clampf((y-0.046-size*0.099)/(0.445*size),-0.5,1.0)
	if -down.dot(up)<=limit: return
	var away := down.slide(up)
	if away.length_squared()<0.0001:
		away = Vector3(-0.713,0,-0.52).slide(up)
	if away.is_zero_approx(): away = Vector3.RIGHT
	var swung := away.normalized()*sqrt(1.0-limit*limit)-up*limit
	_tassel.basis = Basis(Quaternion(down,swung))*_tassel.basis


func firing_tip() -> Vector3:
	# Track the moving member, including the fore-and-aft travel between
	# its fully charged rest position and maximum compression.
	if _kind==Gun.RAIL:
		return _action.to_global(Vector3(0,0,_tip-0.049))
	if _kind in [Gun.FAN,Gun.ARC,Gun.MORTAR]:
		return _action.to_global(Vector3(0,0,_tip))
	if _kind!=Gun.TWIN: return muzzle()
	var left := stroke_no%2==1
	var slide := _action if left else _opposing
	return slide.to_global(Vector3(-0.194 if left else 0.194,0,_tip))


func muzzle() -> Vector3:
	return to_global(Vector3(0, 0, _tip))
