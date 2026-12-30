extends RefCounted
## Reach the *previous shop* through real world steps and real transactions.
## Leave the last purchase and launch under control of the caller.
const W := preload("res://battle/world.gd")
const Pilot := preload("res://battle/pilot.gd")

static func transact(b: W.Build,cmd: Array) -> bool:
	match cmd[0]:
		"buy": return b.buy(cmd[1])
		"fuse": return b.fuse(cmd[1])
		"merge": return b.merge(cmd[1])
		"refresh": return b.reroll()
	return false

static func play(tree: SceneTree,site: int,opening: int,seed_value: int,target: int) -> W:
	var w := W.new(seed_value,opening,site)
	w.start_wave()
	for i in 60*1080:
		match w.phase:
			W.Phase.FIGHT: w.step(1.0/60.0,Pilot.steer(w))
			W.Phase.CHOICE: w.level_up(Pilot.choice(w.gear))
			W.Phase.SHOP:
				var cmd := Pilot.purchase(w.gear,opening)
				if cmd[0]=="next":
					if w.wave+1==target: return w
					w.next_wave()
				elif not transact(w.gear,cmd):
					push_error("Preceding purchase failed")
					return null
			_: return null
		if i%120==119: await tree.process_frame
	return null

static func launch(app,world: W) -> void:
	app.sound.reset_run()
	app.hit_stop = 0.0
	app.slow = 0
	app.w = world
	app.ui.w = world
	app.ui.hurt = 0
	app.ui.menu = false
	app.ui.pause = false
	world.fx.connect(app._effect)
	world.screen.connect(app._phase)
	app.act("next")
