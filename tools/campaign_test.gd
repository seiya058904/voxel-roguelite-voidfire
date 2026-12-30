extends SceneTree
const World := preload("res://battle/world.gd")
const Pilot := preload("res://battle/pilot.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size()>0 else 3
	var wins := 0
	for i in n:
		wins += int(run(41037+int(i/3)*1707,i%3))
	print("SIMULATIONS ",wins,"/",n)
	quit(0 if wins>0 else 1)

func run(seed_value: int, gun: int) -> bool:
	var w := World.new(seed_value,gun)
	w.start_wave()
	var peak := 0
	var b := w.gear
	var prev := -1
	for tick in 60*1050:
		if w.wave != prev:
			var rack := []
			for g in b.guns:
				rack.append([g.kind,g.rank])
			print("SHIFT ",w.wave+1," hp ",b.hp," lv ",b.level," coins ",b.coins," kills ",b.kills," peak ",peak," elapsed ",roundi(w.elapsed)," rack ",rack)
			prev = w.wave
			peak = 0
		match w.phase:
			World.Phase.FIGHT:
				w.step(1.0/60,Pilot.steer(w))
				peak = maxi(peak,w.enemies.size())
			World.Phase.CHOICE: w.level_up(Pilot.choice(b))
			World.Phase.SHOP:
				var cmd := Pilot.purchase(b,gun)
				match cmd[0]:
					"buy": b.buy(cmd[1])
					"fuse": b.fuse(cmd[1])
					"merge": b.merge(cmd[1])
					"refresh": b.reroll()
					_: w.next_wave()
			_: break
	print("RESULT ",seed_value," ",gun," ",World.Phase.keys()[w.phase]," wave ",w.wave+1," HP ",b.hp," kills ",b.kills," time ",snappedf(w.elapsed,0.1)," last ",w.last_hit," dealt ",b.dealt," mods ",b.modules)
	return w.phase==World.Phase.CLEARED