extends SceneTree
## Layout-only fixtures. Never record synthetic totals as campaign scores.
const World := preload("res://battle/world.gd")
const Display := preload("res://ui/display.gd")
const VALUES := [132133.7,6837.2,9107.8,15300.4,47310.6,27811.4,2977.5,700.8,20124.1,30.4]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	var w := World.new(41037)
	var ui := Display.new()
	ui.w = w
	ui.demo = true
	ui.menu = false
	ui.room_motion = false
	root.add_child(ui)
	var tag := Label.new()
	tag.position=Vector2(48,52)
	tag.text="结算排版测试  ·  模拟数据"
	tag.add_theme_font_size_override("font_size",24)
	tag.add_theme_constant_override("outline_size",7)
	root.add_child(tag)
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var b := w.gear
	for count in [0,1,5,6,9,10]:
		w.phase = World.Phase.LOST if count<2 else World.Phase.CLEARED
		w.last_hit = 13 if count else 3
		w.elapsed = 0.0 if not count else 522.6
		w.wave = 14
		b.dealt.clear()
		b.guns.clear()
		b.kills = count*370
		b.level=15
		var expected := 0.0
		for i in count:
			b.record_damage(i,VALUES[i])
			expected+=VALUES[i]
		for i in clampi(count,1,6):
			var g := World.Build.Mount.new(i)
			g.rank = i%3
			b.guns.append(g)
		ui.changed()
		for k in 5:
			await RenderingServer.frame_post_draw
		var keys := ui.zones.map(func(z):return z.key)
		if absf(b.total_damage()-expected)>0.001 or not keys.has("retry0") or not keys.has("home0"):
			push_error("Receipt check failed "+str(keys))
			quit(1)
			return
		var path := folder.path_join("receipt-%02d.png"%count)
		if root.get_texture().get_image().save_png(path)!=OK:
			quit(1)
			return
		print("LAYOUT ONLY ",count," expected=",expected," actual=",b.total_damage()," keys=",keys)
	quit()
