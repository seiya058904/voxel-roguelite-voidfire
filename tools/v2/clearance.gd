extends SceneTree
## Run the complete envelope of pitch and recoil against the low point of
## the hover cycle. Check actual bevel vertices wherever the AABB approaches
## the floor. This test intentionally includes straight up and straight down.
const Weapon := preload("res://art/weapon.gd")
const Build := Weapon.Build
const World := preload("res://battle/world.gd")
const ELEVATION := [-90,-76,-64,-45,-24,0,24,45,64,76,90]
var cases := 0
var intrusions := 0
var floor_y := INF
var note := ""
var hits := 0
var vertices := 0
var low := INF
var piece := ""
var angles := {}

func _initialize() -> void:
	_run.call_deferred()

func _hull(node: MeshInstance3D, points: PackedVector3Array) -> void:
	if not node.is_visible_in_tree(): return
	var world := node.global_transform
	var rough := world*node.mesh.get_aabb()
	if rough.position.y>minf(low,maxf(floor_y,0.045)): return
	var axis := world.basis.transposed().y
	var h := INF
	for p in points: h = minf(h,axis.dot(p))
	vertices += points.size()
	h += world.origin.y
	if h<low:
		low = h
		piece = node.name

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var reverse := "--opposite" in args
	var sweep := "--sweep" in args or reverse
	var angles_to_test: Array = range(-90,91,3) if sweep else ELEVATION
	for kind in Build.WEAPONS:
		var count := 0
		var mark := INF
		var ready := INF
		var by_tier := [INF,INF,INF]
		var which := ""
		var g := Build.Mount.new(kind)
		var rig := Weapon.new(kind)
		root.add_child(rig)
		var parts: Array[Node] = rig.find_children("*","MeshInstance3D",true,false)
		var cache: Array[PackedVector3Array] = []
		for child: MeshInstance3D in parts:
			cache.append(child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
		for tier in 3:
			g.rank = tier
			g.pos = Vector3(2.1,World.HOVER-World.BOB,0)
			g.previous = g.pos
			for angle: int in angles_to_test:
				g.aim = Vector3.BACK.rotated(Vector3.LEFT,deg_to_rad(angle))
				g.previous_aim = g.aim
				g.discharge()
				for step: int in [0,1,2,3,5,7,10,14,19,26,36,43]:
					var time := step/60.0+float(tier*220+angle+120)
					# Add a full bank of both signs for alternating yaw turns.
					if sweep:
						rig.carrier.bank = 0.29 if bool(angle%2)!=reverse else -0.29
						rig.carrier.last = time
					rig.carrier.present(rig,g,time,1.0,int(bool(angle%2)!=reverse))
					low = INF
					for i in parts.size(): _hull(parts[i],cache[i])
					if step==0 or step>=26: ready = minf(low,ready)
					by_tier[tier] = minf(by_tier[tier],low)
					if low<0.0:
						count+=1
						angles[angle] = angles.get(angle,0)+1
					if low<mark:
						mark = low
						which = "%s tier=%d pitch=%d tick=%d"%[piece,tier,angle,step]
					cases+=1
		if count:
			intrusions+=count
			hits+=1
			print("%d %s %d %.5fm "%[kind,Build.WEAPONS[kind][0],count,mark],which," release=%.4f"%ready," tier min ",by_tier)
		if mark<floor_y:
			floor_y = mark
			note = "%d %s"%[kind,which]
		rig.free()
	print("CLEARANCE %d poses, %d detail vertices checked, %d weapons %d intrusions, minimum %.5fm at %s"%[cases,vertices,hits,intrusions,floor_y,note]," by pitch ",angles)
	quit(int(intrusions>0 and "--baseline" not in OS.get_cmdline_user_args()))
