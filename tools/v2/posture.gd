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
	for i in 4:
		var t := [0.221,0.39,0.41,0.65][i] as float
		panda.move_body(DT,1.0,0.38,0.2,-0.4)
		if i<2:
			panda.pose(t,1.0,float(i))
		else:
			field.actor.position.y = panda.finish_pose(t,i==2)
		await shot(["run","ouch","joy","defeat"][i],3)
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
