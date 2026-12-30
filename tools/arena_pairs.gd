extends SceneTree
## Run through tools/arena_pairs.py. Each variant changes only World.ARENA.
## Render one in six simulation frames and leave the choice of steering to Pilot.
const Main := preload("res://main.gd")
const World := Main.World
const Pilot := preload("res://battle/pilot.gd")
const RATES := [15,25,35]
var host: Main
var output: String
var first_fired := -1.0

func _initialize() -> void:
	_run.call_deferred()

func _fx(key: String,_p: Vector3,_q: Vector3,_power: float) -> void:
	if key=="round" and first_fired<0:
		first_fired=host.w.time

func _run() -> void:
	output = OS.get_cmdline_user_args()[-1]
	print("DIMENSIONS ",World.ARENA," clamp=",World.LIMIT)
	if not "--replay" in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	host=Main.new()
	root.add_child(host)
	host.set_physics_process(false)
	for pc in RATES:
		var mps: float=5.7*(1.0+pc*0.01)
		var bounds := World.new(41037)
		bounds.gear.base_speed=mps
		bounds.timer=10000
		bounds.player=-World.LIMIT
		var ticks:=0
		while ticks < 900 and bounds.player.x<World.LIMIT.x:
			bounds.step(1.0/60,Vector3.RIGHT)
			ticks+=1
		print("CROSS ",pc," ",mps," m/s from rest ticks=",ticks," x=",bounds.player.x)
		if not is_equal_approx(bounds.player.x,World.LIMIT.x):
			quit(1)
			return
		first_fired=-1.0
		host.act("start")
		var w:=host.w
		w.gear.base_speed=mps
		w.fx.connect(_fx)
		host.field.view=host.field.DEFAULT_VIEW
		var peak:=0
		var captured:=false
		for f in 2400:
			for j in 6:
				if w.phase==World.Phase.FIGHT:
					host.advance(1.0/60,Pilot.steer(w))
				elif w.phase==World.Phase.CHOICE:
					host.act("choice",Pilot.choice(w.gear))
				elif w.phase==World.Phase.SHOP and w.wave<2:
					var cmd:=Pilot.purchase(w.gear)
					host.act(cmd[0],cmd[1])
				else:
					break
				peak=maxi(peak,w.enemies.size())
			host.field.view=host.field.FAR_VIEW if w.wave==2 and w.time>=15 else host.field.DEFAULT_VIEW
			await RenderingServer.frame_post_draw
			if w.wave==2 and w.time>17.9 and not captured:
				captured=true
				var file:=output.path_join("arena-%d-%d.png"%[World.ARENA.x,pc])
				if root.get_texture().get_image().save_png(file)!=OK:
					quit(1)
					return
			if (w.wave==2 and w.phase==World.Phase.SHOP) or w.phase==World.Phase.LOST:
				break
		print("TRIAL ",pc," phase=",World.Phase.keys()[w.phase]," wave=",w.wave+1,
			" first_shot_s=",first_fired," elapsed=",w.elapsed," kills=",w.gear.kills,
			" peak=",peak," hp_after_shop=",w.gear.hp," guns=",w.gear.guns.size())
		if not captured or w.wave!=2 or w.phase!=World.Phase.SHOP:
			quit(1)
			return
	quit()
