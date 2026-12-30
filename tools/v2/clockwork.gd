extends SceneTree
## Use the transforms of the actual instanced parts, not illustration poses.
const Weapon := preload("res://art/weapon.gd")
const Gun := Weapon.Gun
const Detail := Weapon.Chambers.Clockwork
var rc := 0
var samples := 0
var points := 0
var min_gaps := Vector2(INF,INF)
var roll := 0.0
var cycles := {}

func _initialize() -> void:
	_run.call_deferred()

func _require(ok: bool, clue: String) -> void:
	if not ok:
		if rc==0: print("FAIL ",clue)
		rc = 1

func _radii(part: MeshInstance3D) -> Vector2:
	var pts: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var m := part.transform
	var radii := Vector2(INF,0)
	for v in pts:
		var r := (m*v).distance_squared_to(Detail.ORIGIN)
		radii.x = minf(radii.x,r)
		radii.y = maxf(radii.y,r)
	points += pts.size()
	return Vector2(sqrt(radii.x),sqrt(radii.y))

func _sweep(k: int, grade: int) -> void:
	var g := Weapon.Build.Mount.new(k)
	g.pos = Vector3(7,1.0,3)
	g.previous = g.pos
	g.aim = Vector3(1,0.015,0.11).normalized()
	g.previous_aim = g.aim
	g.rank = grade
	var gun := Weapon.new(k)
	root.add_child(gun)
	var parts := gun.fittings.pieces
	_require(parts.size()==Detail.NAMES[k].size(),"Missing mechanism on %d"%k)
	var start := []
	var travel := PackedFloat32Array()
	travel.resize(parts.size())
	var empty := 0
	for sample in 97:
		if sample==31: g.discharge()
		g.charge = 0.0 if sample>=31 else sample/30.0
		var t := sample/100.0+grade*1.73
		gun.carrier.present(gun,g,t,1.0,grade)
		for j in parts.size():
			var tr := parts[j].transform
			if not sample: start.append(tr)
			var a: Transform3D = start[j]
			var d := tr.origin.distance_to(a.origin)+tr.basis.y.distance_to(a.basis.y)
			d += tr.basis.z.distance_to(a.basis.z)+tr.basis.x.distance_to(a.basis.x)
			travel[j] = maxf(travel[j],d)
			_require(tr.is_finite() and tr.basis.determinant()>0.002,"Degenerate clockwork transform")
		match k:
			Gun.GRAVITY:
				var center := _radii(parts[1])
				var ring := _radii(gun._action)
				var outer := _radii(parts[0])
				min_gaps = min_gaps.min(Vector2(ring.x-center.y,outer.x-ring.y))
			Gun.BLADE:
				var visible := gun._action.visible
				_require(visible==gun._coils.visible,"Ghost saw light")
				if not visible: empty+=1
				if sample in [0,30,31,90]: _require(visible,"Empty launcher at rest")
				if sample>=34 and sample<=45: _require(not visible,"Duplicate saw at launch")
				if visible:
					var a := gun._action.to_global(Vector3.ZERO)
					var b := gun._coils.to_global(Vector3(0,0.108,0.299))
					roll = maxf(roll,a.distance_to(b))
			Gun.ARC:
				var point := parts[1].to_global(Vector3.UP*0.239)
				_require(point.distance_to(parts[2].to_global(Vector3.RIGHT*0.161))<0.0001,"Floating spark")
			Gun.MORTAR:
				_require(0.666+gun._action.position.z-0.0475>0.33,"Return line through muzzle")
				_require(0.515+parts[1].position.y-0.1005<0.529,"Separated lid")
		samples+=1
	if k==Gun.BLADE: _require(empty>=12 and empty<27,"Slow reload")
	_require(Array(travel).min()>0.049,"Seized joint on %d"%k)
	cycles[k] = parts.size()
	gun.free()

func _run() -> void:
	for kind in Detail.NAMES:
		for tier in 3: _sweep(kind,tier)
	print("CLOCKWORK ",cycles," poses=",samples," radial vertex gaps=",min_gaps," vertices=",points," blade error=",roll)
	_require(min_gaps.x>0.014 and min_gaps.y>0.014,"Gimbal collision")
	_require(roll<0.00001,"Inlay out of contact")
	quit(rc)
