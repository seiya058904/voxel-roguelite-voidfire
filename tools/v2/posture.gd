extends "review.gd"
## Validate stance and stride on the actual joint transforms. Render only
## selected poses, keeping the same lighting and camera as the title.
const DT := 1.0/120.0

func _bounds(pump: Node3D) -> PackedVector2Array:
	var points := PackedVector2Array()
	for m in [pump,pump.get_child(0)]:
		var vertices: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in vertices:
			points.append(Vector2(p.z,p.y))
	return Geometry2D.convex_hull(points)

func _lowest(pump: Node3D, hull: PackedVector2Array) -> float:
	var base := pump.global_transform
	var result := INF
	for v in hull:
		result = minf(result,(base*Vector3(0,v.y,v.x)).y)
	return result

func _expect(value: bool, msg: String) -> void:
	print("PASS " if value else "FAIL ",msg)
	if not value:
		rc = 1

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.ui.demo = true
	app.ui.visible = false
	var field := app.field
	var panda := field.panda
	var hull := _bounds(panda.boots[0])
	var nearest := INF
	var max_lift := 0.0
	var miss := 0.0
	for i in 1056:
		app.w.elapsed = DT*i
		field.update(0.0)
		for boot in panda.boots:
			max_lift = maxf(max_lift,absf(_lowest(boot,hull)))
		if i*DT>=3.0 and i*DT<=4.0:
			var contact := panda.head.to_global(panda.EAR_CONTACT)
			miss = maxf(miss,contact.distance_to(panda.wrists[1].to_global(Vector3(0,-0.363,0))))
		for hand in panda.wrists:
			var center: Vector3 = hand.to_global(Vector3(0,-0.33,0))
			nearest = minf(nearest,center.distance_to(app.w.gear.guns[0].pos))
	_expect(max_lift<=0.013,"1056 guard samples, sole height %.5fm"%max_lift)
	_expect(miss<=0.01,"glove to receiver maximum error %.4fm"%miss)
	_expect(nearest>0.63,"wrist to gun centre min %.3fm"%nearest)
	for t in [0.87,3.33]:
		app.w.elapsed = t
		field.update(0.0)
		await shot("pose%d"%int(t*100),11)
	var low := INF
	var high := 0.0
	for j in 6:
		for i in 300:
			panda.pose(i/504.0,j/5.0)
			for b in panda.boots:
				var y := _lowest(b,hull)
				low = minf(low,y)
				high = maxf(high,y)
	_expect(low>=-0.012 and high>=0.26,"1800 stride samples, vertical bounds %.4f..%.4fm"%[low,high])
	_endings(panda,hull)
	for i in 4:
		var t := [0.221,0.39,0.41,0.65][i] as float
		panda.move_body(DT,1.0,0.38,0.2,-0.4)
		if i<2:
			panda.pose(t,1.0,float(i))
		else:
			field.actor.position.y = panda.finish_pose(t,i==2)
		await shot(["run","ouch","joy","defeat"][i],3)
	if "--details" in args:
		var angle := field.actor.rotation.y
		field.actor.position.y = 0.0
		panda.reset_motion()
		for t in [1,3,6]:
			panda.trim.slots = t
			field.actor.rotation.y = PI-0.41+t*0.129
			panda.pose(t*0.332,0.0)
			await shot("ports%d"%t,4)
		field.actor.rotation.y = angle
		for j in 2:
			for t in [0.13,0.31,0.47,0.91,1.37,2.26]:
				field.actor.position.y = panda.finish_pose(t,bool(j))
				await shot(("leap" if j else "down")+str(roundi(t*100)),4)
		field.actor.position.y = 0.0
	app.act("start")
	for i in 10:
		app.advance(DT*2,Vector3.LEFT)
		field.update(2*DT)
	await _frame(2)
	app.act("pause")
	field.update(0.0)
	var part := panda.wrists[0].global_transform
	var fish := field.market.tide.fish[0].pivot.global_transform
	var before := field.market.clock
	for i in 30:
		field.update(0.0)
	await _frame(4)
	_expect(field.market.clock==before and fish==field.market.tide.fish[0].pivot.global_transform and part==panda.wrists[0].global_transform,
		"paused market and pose")
	_expect(field.market.festival.mirror.render_target_update_mode==SubViewport.UPDATE_DISABLED,"reflection camera disabled in battle")
	quit(rc)

func _endings(panda: Main.Stage.Panda, hull: PackedVector2Array) -> void:
	var field := app.field
	var low := 0.0
	var high := 0.0
	var hands := INF
	var tassel := INF
	var bad := 0
	var stretch := 0.0
	var low_t := 0.0
	var bottom := 0.0
	var hem := INF
	var swing: Array[PackedVector3Array] = []
	for wrist: MeshInstance3D in panda.wrists:
		var finger: PackedVector3Array = wrist.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var vertices := PackedVector3Array()
		for v in finger:
			if v.y< -0.28: vertices.append(v)
		swing.append(vertices)
	for outcome in 2:
		for i in 264:
			var time := DT*i
			var lift := panda.finish_pose(time,bool(outcome))
			field.actor.position.y = lift
			for b in panda.boots:
				var y := _lowest(b,hull)
				low = minf(y,low)
				if lift<=0.0: high = maxf(y,high)
			for k in panda.trim.ROWS:
				var length := panda.trim.seam[k+1].distance_to(panda.trim.seam[k])
				stretch = maxf(stretch,absf(length-panda.trim.STEP))
			var end := panda.trim.tassel
			if end.to_global(Vector3.DOWN*0.369).y<tassel:
				tassel = end.to_global(Vector3.DOWN*0.369).y
				bottom = time+3.0*outcome
			hem = minf(hem,end.global_position.y)
			if (panda.grit.visible==panda.smile.visible or
				int(panda.dizzy.visible)+int(panda.cheer.visible)+int(panda.mood.visible)+int(panda.eyes.visible)!=1):
				bad += 1
			for m in 2:
				var hand := panda.wrists[m].global_transform
				for v in swing[m]:
					var level := (hand*v).y
					if level<hands:
						hands = level
						low_t = time+3.0*outcome
	_expect(low>=-0.012 and high<=0.012,"528 result poses, floor %.4f..%.4f m"%[low,high])
	_expect(bad==0 and stretch<0.00001,"expression states, scarf segment drift %.8f m"%stretch)
	print("Min height time (win+3s) %.3fs tassel, %.3fs knuckles, knot %.3fm"%[bottom,low_t,hem])
	_expect(tassel>=-0.012 and hands>=-0.012,"tassel and knuckles, floor %.4f / %.4f m"%[tassel,hands])
	field.actor.position.y = 0
	panda.reset_motion()
