extends "../v2/range.gd"
## Staged targets, real weapon dispatch. Check the trigger, effect latch
## and sound event before the next simulation tick or render callback.
var triggers := 0
var pairs := 0
var bursts := 0

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.ui.demo = true
	app.ui.visible = false
	app.rng.seed = 41037
	var mix := app.sound
	mix.set_process(false)
	mix.rng.seed = 41037
	app.act("start")
	var w := app.w
	var fx := app.field.effects
	for rank in 3:
		for first in range(0,World.Build.WEAPONS.size(),6):
			mix.reset_run()
			ready_range()
			var targets := []
			for kind in range(first,mini(first+6,World.Build.WEAPONS.size())):
				var g := mount(kind)
				g.rank = rank
				g.pos = w.anchor(kind-first)
				var point := g.pos.slide(Vector3.UP)
				targets.append(target(9,point+w.player.direction_to(point)*4.8))
			app.field.attach(w)
			for i in targets.size():
				fire(w.gear.guns[i],targets[i])
			for g in w.gear.guns:
				triggers += 1
				var cue := g.flash_key()
				var flashes := 0
				var emitted := 0
				for q in fx.pulses:
					if q.kind==cue and q.mount==g and q.trigger==g.ignition: flashes += 1
				for index in mix.actions:
					if mix.ends[index]>mix.mix_time and mix.voices[index].stream==mix.clips[cue]:
						emitted += 1
				if flashes==1 and emitted==1 and mix.previous.get(cue)==int(mix.mix_time):
					pairs += 1
				else:
					push_error("%s rank %d flashes %d sounds %d"%[cue,rank,flashes,emitted])
			await _frame(1)
	for source in mix.BLAST:
		mix.reset_run()
		fx.reset()
		w.arsenal._explode(w,source,w.player+Vector3.RIGHT*9,0,2.5)
		if fx.pulses.back().kind=="burst" and mix.voices[28].stream==mix.tones[mix.BLAST[source]] and mix.voices[28].bus==mix.pan_buses[3]:
			bursts += 1
	mix.shutdown()
	print("SOUND_ENTRY pairs=",pairs," triggers=",triggers," blasts=",bursts)
	quit(int(pairs!=102 or triggers!=102 or bursts!=5))
