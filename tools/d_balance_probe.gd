extends SceneTree
## Runs against either the old exported pack or the current source with the
## same --script path. Pure simulation. No graphics, no changes to preferences.
const World := preload("res://battle/world.gd")
const DT := 1.0/60.0
const SEED := 41037

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(1)
		return
	var f := FileAccess.open(args[0],FileAccess.WRITE)
	if not f:
		push_error("Could not open result file")
		quit(1)
		return
	var runs := []
	for stack in [0,2]:
		runs.append(_drive(stack))
	for n in [120,240,360]:
		runs.append(_crowd(n))
	f.store_string(JSON.stringify({
		"engine":Engine.get_version_info().string,
		"version":ProjectSettings.get_setting("application/config/version"),
		"rows":runs
	}))
	f.close()
	quit()

func _empty(stack: int) -> World:
	var w := World.new(SEED)
	w.timer = 1000.0
	w.gear.modules[2] = stack
	w.gear.modules[6] = stack
	return w

func _collect(stack: int, metres: float) -> int:
	var w := _empty(stack)
	var cell := World.Cell.new()
	cell.p = Vector3.RIGHT*metres
	cell.amount = 1
	w.cells.append(cell)
	for tick in 600:
		w.step(DT,Vector3.ZERO)
		if w.gear.coins==1:
			return tick+1
	return -1

func _drive(stack: int) -> Dictionary:
	var w := _empty(stack)
	var top := w.gear.speed()
	var launch := 0
	var brake := 0
	var reverse := 0
	for tick in 30:
		w.step(DT,Vector3.RIGHT)
		if is_equal_approx(w.velocity.x,top):
			launch = tick+1
			break
	var at := w.player.x
	for tick in 30:
		w.step(DT,Vector3.ZERO)
		if w.velocity.is_zero_approx():
			brake = tick+1
			break
	var slide := w.player.x-at
	w.velocity.x = top
	for tick in 30:
		w.step(DT,Vector3.LEFT)
		if is_equal_approx(w.velocity.x,-top):
			reverse = tick+1
			break
	w.player.x = World.LIMIT.x
	w.velocity.x = top
	w.step(DT,Vector3.RIGHT)
	var wall := w.velocity.x
	var turn := 0
	for tick in 30:
		w.step(DT,Vector3.LEFT)
		if w.player.x<World.LIMIT.x:
			turn = tick+1
			break
	var result := {"boost_stacks":stack,"speed":top,"launch_ticks":launch,
		"brake_ticks":brake,"reverse_ticks":reverse,"brake_m":slide,
		"wall_outward":wall,"leave_wall_ticks":turn,
		"pickup_ticks_3m":_collect(stack,3),"pickup_ticks_7m":_collect(stack,7),
		"pickup_ticks_28m":_collect(stack,28)}
	print("Drive ",result)
	return result

func _crowd(n: int) -> Dictionary:
	# Reset all positions before every measured pass. This isolates neighbour
	# traversal from any change to AI, aim, input, the director or the camera.
	var w := _empty(0)
	var initial := PackedVector3Array()
	for i in n:
		var pos := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)*(3.0+float(i%17)*0.43)
		w.summon([0,2,0,4,1,0,5,6,7,8,9][i%11],pos)
		initial.append(pos)
	var measured := PackedInt32Array()
	for frame in 360:
		for i in n:
			w.enemies[i].p = initial[i]
		var begin := Time.get_ticks_usec()
		w._separate()
		var cost := Time.get_ticks_usec()-begin
		if frame>=60:
			measured.append(cost)
	var poses := PackedVector3Array()
	for e in w.enemies:
		poses.append(e.p)
	var ordered := measured.duplicate()
	ordered.sort()
	var median := (ordered[149]+ordered[150])/2.0
	print("Crowd ",n," median_us ",median," p95_us ",ordered[284]," fingerprint ",hash(poses))
	return {"crowd":n,"positions_hash":hash(poses),"median_us":median,
		"p95_us":ordered[284],"separation_us":Array(measured)}
