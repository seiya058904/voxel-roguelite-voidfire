extends SceneTree
## No renderer needed. Counts are indexed geometry, not measured GPU time.
const Foe := preload("res://art/foe.gd")
const Stage := preload("res://battle/stage.gd")
const World := Stage.World
const K := Foe.Fight.Kind
const PATROL := [K.MOUSE,K.BUN,K.SAUCER,K.HARE,K.LANTERN,K.FISH,K.PARASOL,K.CENSER,K.CRAB,K.RATTLE]
const V2_TRIANGLES := [3000,2552,2352,1860,1412,1320,2284,1560,1620,1596]
const V2_JOINTS := [5,4,4,4,3,4,3,4,5,4]
const DT := 1.0/60.0
var issues := 0
var checks := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		issues += 1
		print("FAIL ",message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	var totals := Vector3i.ZERO
	for kind: int in K.values():
		var foe := Foe.new(kind)
		var copy := Foe.new(kind)
		var mesh := foe.body.mesh
		var label: String = Foe.NAMES[kind]
		check(mesh.get_surface_count()==1 and mesh==copy.body.mesh and
				foe.body.material_override==copy.body.material_override, label+" surface reuse")
		var data := mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
		var joints := {}
		var invalid := 0
		var finishes := 0
		for i in points.size():
			if not (points[i].is_finite() and uvs[i].is_finite() and uvs[i].x==roundf(uvs[i].x)):
				invalid += 1
			joints[int(uvs[i].x)] = true
			if colors[i].a<0.8: finishes += 1
		var flat := 0
		var inverted := 0
		for i in range(0,indices.size(),3):
			var a := points[indices[i]]
			var b := points[indices[i+1]]
			var c := points[indices[i+2]]
			var cross := (b-a).cross(c-a)
			if cross.length_squared()<1.0e-16:
				flat += 1
			elif kind in PATROL:
				var direction := cross.normalized()
				for j in 3:
					if direction.dot(normals[indices[i+j]]) > -0.999: inverted += 1
		check(invalid==0 and colors.size()==points.size(),label+" finite")
		if kind in PATROL:
			totals += Vector3i(points.size(),indices.size()/3,joints.size())
			if not baseline:
				var index := PATROL.find(kind)
				check(flat==0, label+" empty triangles")
				check(inverted==0,label+" winding and normals")
				check(finishes>0,label+" enamel or metal")
				check(indices.size()<=3*V2_TRIANGLES[index],label+" geometry budget")
				check(joints.size()>V2_JOINTS[index],label+" moving groups")
			print("%s %d vertices %d triangles %d joints %d empty floor %.4f"%[
				label,points.size(),indices.size()/3,joints.size(),flat,mesh.get_aabb().position.y])
		foe.free()
		copy.free()
	print("PATROL totals vertices, triangles, joints ",totals,"  all species ",K.size())
	if not baseline:
		var field := Stage.new()
		root.add_child(field)
		_knockback(field)
		_breaks(field)
		field.queue_free()
		await process_frame
		await process_frame
	print("FOE_REVIEW checks=",checks," failures=",issues)
	quit(int(issues>0))


func _knockback(field: Stage) -> void:
	# Exercise the real World -> Stage pose path rather than the shader in
	# isolation. Debris and motion parameters are observable without a GPU.
	var w := World.new(41037)
	w.timer = 99.0
	w.gear.guns[0].cooldown = 99.0
	w.fx.connect(field.effects.emit)
	w.player = Vector3(0,0,10)
	for i in PATROL.size():
		var e := w.summon(PATROL[i],Vector3((i-4.5)*2.5,0,-3))
		e.age = 0.8
		e.cd = 99.0
	field.attach(w)
	for e in w.enemies:
		w._hit(e,1.0,Vector3.RIGHT,5.8,0)
	var landed := {}
	for i in 54:
		w.step(DT,Vector3.ZERO)
		field.update(DT)
		for e in w.enemies:
			var model = field.units[e]
			var state: Vector3 = model._reaction
			if i==0:
				var local := Vector3(state.x,0,state.y)
				check((model.basis*local).normalized().dot(Vector3.RIGHT)>0.999,
					"world-space strike direction %d"%e.kind)
				check(state.z<0.0 and e.lift>0,"take-off %d"%e.kind)
			if state.z>0.0:
				check(e.lift==0.0,"landing while still aloft")
				landed[e.kind] = true
			if i==53: check(state==Vector3.ZERO,"recovered %d"%e.kind)
	check(landed.size()==PATROL.size(),"ten landings")
	for e in w.enemies:
		w._hit(e,1000.0,Vector3.LEFT,6.0,0)
	w.step(DT,Vector3.ZERO)
	field.update(DT)
	check(field.units.is_empty() and field.effects.particles.size()>=130,"ten break events")
	for kind in PATROL:
		var model = field._take(kind)
		check(model._reaction==Vector3.ZERO and not model._airborne,"pooled reset")
		field._return_model(model,kind)
	for i in 88: field.effects.draw_frame(w,DT)
	check(field.effects.particles.is_empty() and field.effects.pulses.is_empty(),"debris retired")
	print("KNOCKBACK 10 launches, landings, recoveries, kills and rig reuses")


func _breaks(field: Stage) -> void:
	var f := field.effects
	var sample: Array[Vector3] = [Vector3.RIGHT,Vector3.LEFT,Vector3.ZERO,Vector3.UP]
	for reduced in [false,true]:
		f.low = reduced
		var capacity: int = f.LOW_DEBRIS if reduced else f.FULL_DEBRIS
		for dir in sample:
			var signatures := {}
			for kind: int in K.values():
				f.reset()
				f.rng.seed = 334
				f.emit("break",Vector3.UP,dir,kind)
				var n := 38 if Foe.Fight.is_elite(kind) else 7
				if reduced: n = ceili(n*0.5)
				check(f.particles.size()>=n,"fragment count %d"%kind)
				for i in n:
					var p := f.particles[i]
					check(p.size.is_finite() and p.v.is_finite() and p.life>0,"valid fragment")
				if kind in PATROL:
					var p := f.particles[0]
					signatures[[p.size,p.v,p.clr,p.gravity]] = true
			check(signatures.size()==PATROL.size(),"distinct first fragments")
		for remaining in range(5):
			f.reset()
			for i in capacity-remaining:
				f._debris(Vector3.UP,Vector3.ZERO,0.11,Color.WHITE,0.3)
			var sentinel = f.particles.back()
			f.emit("break",Vector3.UP,Vector3.LEFT,K.CENSER)
			check(f.particles.size()==capacity and sentinel.v==Vector3.ZERO and
					sentinel.clr==Color.WHITE and sentinel.size==Vector3.ONE*0.11,"bounded pool")
		f.reset()
		check(f.particles.is_empty() and f.pulses.is_empty(),"reset")
		print("BREAKS ",K.size()," species x ",sample.size()," directions, pool ",capacity)
