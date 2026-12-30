extends SceneTree
## Player kinematics only. Use the same input and dt for each trial.
const World := preload("res://battle/world.gd")
const DT := 1.0/60

func _initialize() -> void:
	print("width,depth,profile,mps,full_speed_ticks,stop_ticks,stop_m,reverse_ticks,one_axis_s,diagonal_mps")
	for span in [Vector2(64,42),World.ARENA]:
		for profile in [0,1,2]:
			var w := World.new(41037)
			w.gear.base_speed = [7.125,World.Build.BASE_SPEED,World.Build.BASE_SPEED*1.38][profile]
			w.timer = 1000
			w.player = Vector3.ZERO
			var speed := w.gear.speed()
			var start := 0
			while w.velocity.x<speed-0.0001:
				w.step(DT,Vector3.RIGHT)
				start+=1
				assert(start<15)
			var at := w.player.x
			var stop := 0
			while not w.velocity.is_zero_approx():
				w.step(DT,Vector3.ZERO)
				stop+=1
				assert(stop<15)
			var slide := w.player.x-at
			w.velocity = Vector3.RIGHT*speed
			var rev := 0
			while w.velocity.x>-speed+0.0001:
				w.step(DT,Vector3.LEFT)
				rev+=1
				assert(rev<20)
			for i in 20:
				w.step(DT,Vector3(1,0,1))
			assert(absf(w.velocity.length()-speed)<0.0002)
			print("%d,%d,%d,%.3f,%d,%d,%.4f,%d,%.3f,%.4f"%[span.x,span.y,profile,speed,start,stop,slide,rev,(span.x-1.1)/speed,w.velocity.length()])
	var test := World.new(41037)
	test.timer = 1000
	for dir in [Vector3(1,0,1),Vector3(1,0,-1),Vector3(-1,0,-1),Vector3(-1,0,1)]:
		test.player = World.LIMIT*dir
		test.velocity = Vector3.ZERO
		test.step(DT,dir)
		assert(test.player.is_equal_approx(World.LIMIT*dir))
		for j in 100:
			var point := test.border(j%4)
			assert(point.is_equal_approx(point.clamp(-World.LIMIT,World.LIMIT)))
			assert(point.distance_squared_to(test.player)>108)
	print("PASS corners 400, diagonal, brake, reverse")
	quit()