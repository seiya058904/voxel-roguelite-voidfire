extends SceneTree
## Run in the original game or isolated code-only copies built by stride_trials.py.
## All trials advance real combat at 60 Hz. Route 1 deliberately rides the rail.
const W := preload("res://battle/world.gd")
const Pilot := preload("res://battle/pilot.gd")
const DT := 1.0/60.0
var pain := 0
var pickup := -1.0
var subject: W

func _initialize() -> void:
	print("CASE ",W.ARENA," mps=",W.Build.BASE_SPEED," launch=",W.ACCELERATION)
	for stack in [0,2]:
		_drive(stack)
	print("ROWS seed,site,wave,route,opener,time,first_kill,first_cell,kills,payout,damage,travel,edge_s,empty_s,packed_s,peak,min_gap")
	for seed_value in [41037,78211]:
		for wave in [0,12]:
			for route in 2:
				for opener in 3:
					_trial(seed_value,3*int(seed_value==78211),wave,route,opener)
	quit()

func _drive(stack: int) -> void:
	var w := W.new(41037)
	w.gear.modules[2] = stack
	w.gear.modules[6] = stack
	var speed := w.speed()
	w.player = Vector3.ZERO
	w.timer = 1000
	var up := 0
	var stop := 0
	var reverse := 0
	var side := 0
	for i in 24:
		w.step(DT,Vector3.RIGHT)
		if is_equal_approx(w.velocity.x,speed):
			up = i+1
			break
	var at := w.player.x
	for i in 24:
		w.step(DT,Vector3.ZERO)
		if w.velocity.is_zero_approx():
			stop = i+1
			break
	var slide := w.player.x-at
	w.velocity = Vector3.RIGHT*speed
	var ahead := w.player.x
	var overshoot := 0.0
	for i in 24:
		w.step(DT,Vector3.LEFT)
		overshoot = maxf(overshoot,w.player.x-ahead)
		if is_equal_approx(w.velocity.x,-speed):
			reverse = i+1
			break
	for i in 24:
		w.step(DT,Vector3.BACK)
		if is_equal_approx(w.velocity.z,speed):
			side = i+1
			break
	w.player = -W.LIMIT
	w.velocity = Vector3.ZERO
	var span := 0.0
	for i in 720:
		w.step(DT,Vector3.RIGHT)
		if w.player.x==W.LIMIT.x:
			span = (i+1)*DT
			break
	print("DRIVE stacks=%s mps=%.4f ticks %s/%s/%s/%s slide=%.4f overshoot=%.4f cross_s=%.3f"%[
		stack,speed,up,stop,reverse,side,slide,overshoot,span])

func _cue(key,_a,_b,n) -> void:
	if key=="hurt": pain+=int(n)
	if key=="pickup" and pickup<0: pickup = subject.time

func _trial(seed_value: int,site: int,wave: int,route: int,opener: int) -> void:
	var w := W.new(seed_value,opener,site)
	subject = w
	var b := w.gear
	if wave:
		b.guns.clear()
		for kind in [opener,12,19,26,7,29]:
			var mount := W.Build.Mount.new(kind)
			mount.rank = 2
			b.guns.append(mount)
	w.wave = wave
	w.start_wave()
	w.fx.connect(_cue)
	var first := -1.0
	pain = 0
	pickup = -1.0
	var path := 0.0
	var edge := 0
	var empty := 0
	var packed := 0
	var peak := 0
	var tight := INF
	var move := Vector3.ZERO
	var waypoint := 0
	for frame in 60*36:
		if w.phase==W.Phase.CHOICE:
			w.level_up(Pilot.choice(b))
		if w.phase!=W.Phase.FIGHT: break
		if route==0: move = Pilot.steer(w)
		else:
			# A keyboard D-W-A-S route, with a normal human-sized overshoot
			# at each wall and no invulnerability or opponent look-ahead.
			var previous := [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK][waypoint%4] as Vector3
			if previous.dot(w.player)>absf(previous.dot(W.LIMIT))-0.18:
				waypoint += 1
			move = [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK][waypoint%4]
		var from := w.player
		w.step(DT,move)
		path += w.player.distance_to(from)
		if first<0 and b.kills>0: first = w.time
		if (W.LIMIT.x-absf(w.player.x)<1.8 or W.LIMIT.z-absf(w.player.z)<1.8): edge+=1
		var gap := INF
		var nearby := 0
		for e in w.enemies:
			var d := e.p.distance_to(w.player)-e.radius-W.PLAYER_R
			gap = minf(gap,d)
			if d<=4.0: nearby+=1
		if gap>W.REACH: empty+=1
		if nearby>=5: packed+=1
		peak = maxi(peak,w.enemies.size())
		tight = minf(tight,gap)
	print("ROWS %d,%d,%d,%d,%d,%.3f,%.3f,%.3f,%d,%d,%d,%.2f,%.3f,%.3f,%.3f,%d,%.3f"%[
		seed_value,site,wave+1,route,opener,w.time,first,pickup,b.kills,w.payout,pain,path,edge*DT,empty*DT,packed*DT,peak,tight])
