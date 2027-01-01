extends SceneTree
## Run with --headless, optionally -- --baked for the packaged meshes.
## Compare source tags with the same external script and -- --baseline.
const Foe := preload("res://art/foe.gd")
const Panda := preload("res://art/panda.gd")
const Weapon := preload("res://art/weapon.gd")
const Upgrade := preload("res://art/modules.gd")
const Stage := preload("res://battle/stage.gd")
const Bakery := preload("res://art/bakery.gd")
var failures := 0
var checks := 0
var baseline := "--baseline" in OS.get_cmdline_user_args()

func _initialize() -> void:
	_check(Bakery.packaged == ("--baked" in OS.get_cmdline_user_args() or
		FileAccess.file_exists("res://project.binary")), "source/baked path")
	_run.call_deferred()

func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		print("FAIL ", label)

func _mesh(shape: Mesh, label: String, smooth_cloth: bool) -> Vector3i:
	var data := shape.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array
	if data[Mesh.ARRAY_INDEX] == null:
		index = PackedInt32Array(range(points.size()))
	else:
		index = data[Mesh.ARRAY_INDEX]
	var degenerate := 0
	var inverted := 0
	var invalid := 0
	var flat_shaded := shape is ArrayMesh and not smooth_cloth
	for i in points.size():
		if not points[i].is_finite() or not normals[i].is_finite() or absf(normals[i].length_squared()-1.0)>0.001:
			invalid += 1
	for i in range(0,index.size(),3):
		var a := points[index[i]]
		var normal := (points[index[i+2]]-a).cross(points[index[i+1]]-a)
		if normal.length_squared() < 1.0e-16:
			degenerate += 1
		else:
			normal = normal.normalized()
			for j in 3:
				if normal.dot(normals[index[i+j]]) < (0.999 if flat_shaded else 0.0):
					inverted += 1
	# Godot duplicates the two pole rows for sphere UV seams.
	if shape is SphereMesh and degenerate==shape.radial_segments*2:
		print("Sphere poles ",label," ",degenerate)
		degenerate = 0
	if degenerate or inverted or invalid:
		print("invalid ",label," vertices ",invalid," tiny ",degenerate," reversed ",inverted)
		if not baseline:
			failures += 1
	return Vector3i(points.size(), index.size()/3, 1)

func _actor(actor: Node3D, label: String) -> Vector3i:
	var stats := Vector3i.ZERO
	for item: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		_check(item.mesh.get_surface_count()==1,label+" mesh grouping")
		var cloth := item.material_override is ShaderMaterial and item.name==&"Brocade" and item.get_parent().name==&"Jacket"
		stats += _mesh(item.mesh,label+"/"+String(item.name),cloth)
	print(label," ",stats)
	return stats

# Leave the probes dynamically bound so this script can also run unchanged
# against a checkout that predates the new actor fields with --baseline.
func _scarf(panda) -> void:
	var maximum := 0.0
	var step_error := 0.0
	for hz: float in [20.0,30.0,60.0,120.0,165.0]:
		panda.reset_motion()
		for i in int(hz*2.0):
			var t := float(i)/hz
			var turn := 1.0 if t<0.5 else -1.0
			if i==int(hz*0.25): panda.impulse(Vector3(1,0,-1),8.0,true)
			panda.move_body(1.0/hz,1.0,turn,1.0,-turn,0.0,turn*0.24)
			panda.pose(t,1.0,0.0)
			maximum = maxf(maximum,panda.trailing.length())
			for hem: PackedVector3Array in [panda.trim.seam,panda.trim.short_seam]:
				for k in range(1,hem.size()):
					step_error = maxf(step_error,absf(hem[k].distance_to(hem[k-1])-panda.trim.STEP))
			_check(panda.trim.tassel.transform.is_finite(),"bell transform")
		var lag: Vector2 = panda.trailing
		panda.move_body(0.0,0.0,0.0,0.0,0.0)
		_check(panda.trailing.is_equal_approx(lag),"pause holds the harness")
		panda.move_body(1.5,0.0,0.0,0.0,0.0)
		_check(panda.trailing.length()<0.001,"harness recovers on long frame")
	_check(panda.trim.seam.size()==19 and panda.trim.short_seam.size()==14,"split scarf")
	_check(step_error<0.00001,"inextensible hems")
	_check(maximum>0.1 and maximum<0.8,"damped overshoot")
	panda.pose(182.57,0.0)
	var silk: PackedVector3Array = panda.trim.seam.duplicate()
	panda.finish_pose(0.0,true,182.57)
	_check(silk==panda.trim.seam,"victory keeps the wind phase")
	print("SCARF 5 rates longest link error ",step_error," peak lag ",maximum)

func _receiver(weapon,kind: int) -> void:
	var color: PackedColorArray = weapon._receiver.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var lit := 0
	for tint in color:
		if tint.a<0.7: lit += 1
	_check(lit>=144,"six pressure windows on gun %d"%kind)
	var second := Weapon.new(kind)
	_check(second._receiver.mesh==weapon._receiver.mesh,"shared weapon mesh")
	for rank in 3:
		weapon.set_rank(rank)
		weapon.pose(0.0,0.0,0.0)
		_check(weapon._pressure==0.0 and weapon._trim.visible==(rank>=1) and weapon._fins.visible==(rank>=2),
			"rest state gun %d rank %d"%[kind,rank])
		weapon.pose(1.0,0.0,1.0)
		_check(is_equal_approx(weapon._pressure,0.61),"charge")
		weapon.pose(1.1,1.0,1.0)
		_check(weapon._pressure==1.0 and second._pressure==0.0,"per-mount discharge")
		_check(weapon._jet.transform.is_finite() and weapon._action.transform.is_finite(),"weapon transform")
		if kind==0:
			_check(weapon._bore_heat.emission_energy_multiplier>3.0 and second._bore_heat.emission_energy_multiplier==0.0,
				"cold and hot bores")
	second.free()

func _travel(foe) -> void:
	foe.heading = PI-0.096
	foe.pose(0.0,0.0,0.0)
	foe.pose(0.12,0.0,0.0)
	_check(is_zero_approx(foe._held_time),"stationary preview")
	foe.heading = -PI+0.096
	foe.position.z = 0.056
	foe.pose(0.22,0.0,0.0)
	_check(foe._bank>0.0 and foe._bank<0.083,"turn across PI")
	if foe._seconds_per_metre>0.0:
		_check(foe._held_time>0.0 and foe._held_time<=0.081001,"step distance")
	var drive: float = foe._odometer
	var held: float = foe._held_time
	var bank: float = foe._bank
	if foe._walk or foe._train: _check(drive>0.0,"drive advances")
	foe.pose(0.22,0.0,0.0)
	_check(foe._odometer==drive and foe._bank==bank and foe._held_time==held,"pause must preserve pose")
	foe.pose(0.31,0.0,0.0,false,0,0.0,1.0)
	if foe._small:
		_check(is_equal_approx(foe._held_time-held,0.09),"frost holds the clock")
	held = foe._held_time
	foe.pose(0.39,0.94,0.0,false,0,0.0,1.0)
	_check(foe._held_time==held,"frost cannot postpone a locked attack")
	foe.pose(0.42,0.0,0.0)
	_check(foe._released==0.42,"release stroke")
	foe.reset_pose()
	_check(foe._odometer==0.0 and not foe._travelling and foe._bank==0.0 and foe._held_time==0.0,"pooled reset")

func _victory() -> void:
	# End a real battle while moving. The world stops translating before
	# the celebration finishes, but renders continue between physics ticks.
	var field := Stage.new()
	root.add_child(field)
	var w := Stage.World.new(41037)
	w.wave = 14
	w.start_wave()
	w.enemies.clear()
	w.time = 49.0
	w.elapsed = 482.2
	w.velocity = Vector3.RIGHT*w.speed()
	var boss := w.summon(Foe.Fight.Kind.CROW,w.player+Vector3(4,0,-3))
	boss.tier = 2
	boss.cycle = 2
	boss.age = 41.11
	boss.state = Stage.World.Act.RECOVER
	boss.hp = 1.0
	field.attach(w)
	w.arsenal._schedule(Weapon.Gun.MORTAR,boss.p,30.0,2.0,0.0)
	w.step(1.0/60.0,Vector3.RIGHT)
	_check(w.final_clock==0.0 and w.player.distance_to(w.previous_player)>0.1,"win in motion")
	field.update(1.0/60.0)
	var drift := field.actor.position.slide(Vector3.UP).distance_to(w.player)
	var stride := field.step_time
	var lift := 0.0
	for tick in 60:
		w.step(1.0/60.0,Vector3.ZERO)
		for frame in 2:
			field.update(1.0/120.0)
			drift = maxf(drift,field.actor.position.slide(Vector3.UP).distance_to(w.player))
			lift = maxf(lift,field.actor.position.y)
	_check(drift<0.00001 and field.step_time==stride,"fixed victory footprint")
	_check(lift>0.68 and field.actor.position.y<0.01,"celebration jump")
	print("VICTORY 120 frames max horizontal drift ",drift," m, lift ",lift," m")
	field.free()

func _run() -> void:
	print("Baked ",Bakery.packaged," (vertices, triangles, surfaces)")
	var panda := Panda.new()
	root.add_child(panda)
	print("TOTAL panda ",_actor(panda,"Pilot"))
	if not baseline: _scarf(panda)
	panda.free()
	var guns := Vector3i.ZERO
	for kind: int in Weapon.Build.WEAPONS:
		if Bakery.packaged: _check(Bakery.available("res://baked/gun%d.scn"%kind),"missing baked weapon")
		var weapon := Weapon.new(kind)
		guns += _actor(weapon,"Gun %d"%kind)
		if not baseline: _receiver(weapon,kind)
		weapon.free()
	print("TOTAL guns ",guns)
	var foes := Vector3i.ZERO
	for kind: int in Foe.Fight.Kind.values():
		if Bakery.packaged: _check(Bakery.available("res://baked/foe%d.res"%kind),"missing baked foe")
		var foe := Foe.new(kind)
		var stats := _actor(foe, Foe.NAMES[kind])
		_check(stats.z==1 and foe.body.mesh==Foe.geometry(kind),"foe sharing")
		if not baseline: _travel(foe)
		foes += stats
		foe.free()
	print("TOTAL foes ",foes)
	# These icon sources also depend on Kit and tool_steel, but never join a
	# combat scene. Account for them separately from actor geometry.
	var upgrades := Vector3i.ZERO
	for kind in Upgrade.NAMES.size():
		var upgrade := Upgrade.new(kind)
		upgrades += _actor(upgrade,"Upgrade "+String(Upgrade.NAMES[kind]))
		upgrade.free()
	print("TOTAL upgrade sources ",upgrades)
	if not baseline: _victory()
	print("TOTAL checks ",checks)
	print("TOTAL failures ",failures)
	quit(int(failures>0))
