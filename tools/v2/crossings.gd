extends "res://test/regents_test.gd"
## Assess coverage of a single already-locked pattern at five ranges and
## three board locations. These are scripted paths, not player loss rates.
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for k in C.GUARDIANS:
		if not args.is_empty() and not str(k) in args: continue
		var records := {}
		for tier in 3:
			for cycle in 4:
				for index in 15:
					var angle := TAU*fmod(index*0.61803398875,1.0)
					var dist := [4.0,7.0,9.0,12.0,16.0][index%5] as float
					var ray := Vector3.BACK.rotated(Vector3.UP,angle)
					var at := Vector3.ZERO
					if index>=5:
						at = Vector3(signf(ray.x)*(W.LIMIT.x-1.6),0,0)
						if index>=10: at.z = signf(ray.z)*(W.LIMIT.z-0.4)
					for input in 9:
						var w := _trial(k)
						w.player = at
						var e := w.summon(k,at-ray*dist)
						e.age = 3.0
						e.cycle = cycle
						e.tier = tier
						e.hp = e.max_hp*[1.0,0.56,0.22][tier]
						var attack := E._pattern(w,e)
						E._windup(w,e,attack)
						var hp := w.gear.hp
						var push := Vector3.ZERO if input==0 else Vector3.RIGHT.rotated(Vector3.UP,input*PI/4.0)
						var ticks := ceili((e.delay+3.85)/DT)
						for tick in ticks:
							w.step(DT,Vector3.ZERO if tick<12 else push)
							if w.gear.hp<hp: break
							if e.state==W.Act.RECOVER:
								e.cd = 999.0
								if w.orbs.is_empty(): break
						if not records.has(attack): records[attack] = [0,0,0,0,0,0,0,0]
						var bin := 0 if input==0 else 2+floori(index/5.0)*2
						var stats: Array = records[attack]
						stats[bin] += int(w.gear.hp<hp)
						stats[bin+1] += 1
		for attack in records:
			var stats: Array = records[attack]
			var out := []
			for i in range(0,8,2): out.append(roundi(100.0*stats[i]/stats[i+1]))
			print(k," ",E.Art.keys()[attack]," still/centre/edge/corner % ",out," hits/trials ",stats)
	quit()
