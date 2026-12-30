extends "review.gd"
## Exercise liftoff, braking and two independent floor contacts at real
## player speeds. The camera closeups do not contribute performance data.
const DT := 1.0/60.0
var steps := [0,0]
var brakes := 0

func _check(ok: bool, message: String) -> void:
	print("PASS " if ok else "FAIL ",message)
	if not ok: rc = 1

func _meter(index: int, slide: bool) -> void:
	if slide: brakes += 1
	else: steps[index] += 1

func _sole(boot: Node3D, profile: PackedVector2Array) -> float:
	var low := INF
	for p in profile:
		low = minf(low, boot.to_global(Vector3(0,p.y,p.x)).y)
	return low

func _straight(rate: int, speed: float) -> void:
	var field := app.field
	var runner := field.panda
	var fixed := [false,false]
	var planted := [Vector3.ZERO,Vector3.ZERO]
	var drift := 0.0
	var floor_error := 0.0
	var dt := 1.0/rate
	var history := 0.0
	field.actor.rotation = Vector3.ZERO
	runner.reset_motion()
	field.skate.clear()
	steps.fill(0)
	for tick in 2*rate:
		var t := tick*dt
		var distance := t*speed
		field.actor.position = Vector3(0,0,-11+distance)
		runner.move_body(dt,1.0,0,0,0)
		runner.pose(t,1.0,0,distance*runner.BEATS_PER_M)
		field.skate.advance(dt,field.actor,runner,1.0,0,false,field.effects)
		for i in 2:
			if runner.grounded[i]:
				var sole := runner.boots[i].to_global(Vector3(0,-0.251,0))
				if fixed[i]: drift = maxf(drift,sole.distance_to(planted[i]))
				else: planted[i] = sole
				floor_error = maxf(floor_error,absf(sole.y))
			fixed[i] = runner.grounded[i]
		if t>0.4:
			var tail := field.skate.knots[12]
			history += field.actor.position.z-tail.y
	var target := 2.0*speed/runner.STRIDE_M
	var trail := history/(2*rate-floori(0.4*rate)-1)
	_check(drift<0.003 and floor_error<0.008 and absf(steps[0]-target)<1.25 and
		absf(steps[1]-target)<1.25 and absf(trail-speed*0.205-0.236)<0.215,
		"%d Hz %.3f m/s: planted drift %.5f m, vertical %.5f m, contacts %s, trail %.3f m"%
		[rate,speed,drift,floor_error,steps,trail])

func _detail(label: String, eye := Vector3(4.45,6.3,8.2), size := 5.36) -> void:
	if "--no-shots" in args: return
	var field := app.field
	var lens := field.camera
	var previous := lens.transform
	var old := lens.size
	var center := field.actor.position+Vector3.UP*0.951
	lens.size = size
	lens.look_at_from_position(center+eye,center)
	field.effects.draw_frame(app.w,0.0,field.actor.position.slide(Vector3.UP))
	await shot(label,4)
	lens.size = old
	lens.transform = previous
	field.effects.draw_frame(app.w,0.0,field.actor.position.slide(Vector3.UP))

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.ui.visible = false
	app.ui.demo = true
	app.rng.seed = 41037
	app.act("start")
	var field := app.field
	var runner := field.panda
	var w := app.w
	field.skate.contact.connect(_meter)
	for rate: int in [20,30,60,120,165]:
		_straight(rate,7.8)
		_straight(rate,10.764)
	steps.fill(0)
	brakes = 0
	w.enemies.clear()
	w.timer = 999
	field.attach(w)
	_check(not field.skate.taps and not field.skate.mark and not field.skate.weight,"fresh contact history")
	var low := INF
	var gap := 0.0
	var top_angle := 0.0
	var side_max := 0.0
	var skid_max := 0.0
	var first := 0.0
	for i in 141:
		var a := field.actor.rotation.y
		var dir := Vector3.RIGHT
		if i>=43: dir = Vector3.BACK
		if i>=68: dir = Vector3.ZERO
		if i>=91: dir = Vector3.BACK
		if i>=106: dir = Vector3.FORWARD
		app.advance(DT,dir)
		field.update(DT)
		top_angle = maxf(top_angle,absf(angle_difference(a,field.actor.rotation.y)))
		side_max = maxf(side_max,absf(runner.lean))
		skid_max = maxf(skid_max,runner.skid)
		gap = maxf(gap,field.actor.position.distance_to(w.player))
		for boot in runner.boots:
			low = minf(low,_sole(boot,runner.sole_profile))
		if i==2:
			first = runner.push
			await _detail("launch")
		if i==27: await _detail("stride")
		if i==44: await _detail("pivot",Vector3(-4.4,5.3,8))
		if i==50: await _detail("curl",Vector3(2,13,4))
		if i==70: await _detail("slide",Vector3(-3.4,3.32,9))
		if i==109: await _detail("reverse")
		if i==136: await _detail("jets",Vector3(0,7,8))
	_check(low>=-0.01 and gap<0.132 and top_angle<=31.41*DT and first>0.5,
		"141 ticks: sole %.5f m visual lag %.4f m turn %.4f rad start %.3f"%[low,gap,top_angle,first])
	_check(skid_max>0.85 and side_max>0.41 and brakes==2 and steps[0]>2 and steps[1]>2,
		"skid %.3f bank %.3f brake taps %d steps %s"%[skid_max,side_max,brakes,steps])
	var circle := w.summon(3,w.player+Vector3(2.14,0,-0.298))
	circle.age = 0.8
	World.Encounter._windup(w,circle,World.Encounter.Art.STOMP)
	circle.wind = 0.734
	circle.delay = 0.295
	app.advance(DT,Vector3.LEFT)
	field.update(DT)
	await _detail("danger",field.EYE,9.0)
	app.ui.visible = true
	await shot("warning",8)
	app.act("pause")
	var knots := field.skate.knots.duplicate()
	var marks := field.skate.strikes.duplicate()
	var dist := field.step_time
	for i in 8: field.update(0.0)
	_check(field.skate.knots==knots and field.skate.strikes==marks and field.step_time==dist,"pause holds contact marks")
	app.act("retry")
	_check(field.skate.mark==0 and field.skate.weight==0 and not runner.skid,"retry releases brakes")
	app.act("home")
	_check(not field.skate.visible,"no combat marks in hub")
	quit(rc)
