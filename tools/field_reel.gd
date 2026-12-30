extends SceneTree
## Three ten-second loadout studies. Wave 3, forced respawns, fixed III guns, extra HP.
## Run in the desktop renderer at 1920x1080 and 60 Hz. No changes to the game or saves.
const Main := preload("res://main.gd")
const World := Main.World
const Build := World.Build
const AMOUNTS := [120,240,360]
const TACTICS := ["穿列与折返","冻结与爆破","引力与电弧"]
const ARRAYS := [[0,1,2,3,4,9],[6,2,8,5,7,1],[3,4,5,6,7,8]]
var host: Main
var label := Label.new()
var segment := -1
var frame := 0
var folder: String
var close_ticks := 0
var top := 0
var peak := 0

func _initialize() -> void:
	_start.call_deferred()

func _start() -> void:
	if not OS.get_cmdline_user_args().has("--replay") or DisplayServer.get_name()=="headless":
		quit(1)
		return
	folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	host = Main.new()
	root.add_child(host)
	var layer := CanvasLayer.new()
	layer.layer = 5
	host.add_child(layer)
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"])
	face.font_weight = 700
	label.add_theme_font_override("font",face)
	label.add_theme_font_size_override("font_size",24)
	label.add_theme_constant_override("outline_size",10)
	label.add_theme_color_override("font_outline_color",Color("061326"))
	label.add_theme_color_override("font_color",Color("fff4d6"))
	label.position = Vector2(42,985)
	layer.add_child(label)
	host.replay.stress = true
	_next()

func _next() -> void:
	if segment >= 0:
		print("FIELD ", segment+1," peak=",top," orbs=",peak," defeats=",host.w.gear.kills," hp=",host.w.gear.hp)
	segment += 1
	if segment==AMOUNTS.size():
		host.sound.shutdown()
		close_ticks = 6
		return
	frame = 0
	peak = 0
	top = 0
	host.act("start")
	host.replay.target_crowd = AMOUNTS[segment]
	host.replay.profile_id = 0
	var w := host.w
	w.gear.guns.clear()
	for i in ARRAYS[segment]:
		var g := Build.Mount.new(i)
		g.rank = 2
		w.gear.guns.append(g)
	w.gear.needed = 99999
	w.gear.max_hp = 99
	w.gear.hp = 99
	w.wave = 2
	w.start_wave()
	host.field.view = 23.8
	host.field.attach(w)
	label.text = "压力演示    /    %s\n固定枪架    ·    补至 %d 名敌人" % [TACTICS[segment],AMOUNTS[segment]]

func _process(_delta: float) -> bool:
	if segment < 0: return false
	if close_ticks > 0:
		close_ticks -= 1
		if close_ticks==0: quit()
		return false
	top = maxi(top,host.w.enemies.size())
	peak = maxi(peak,host.w.orbs.size())
	frame += 1
	if frame==600:
		_next()
		return false
	host.field.view = lerpf(23.8,31.5,smoothstep(316.0,430.0,frame))
	if frame in [168,265,354,488]:
		_capture("%s/crowd-%d-%03d.png"%[folder,AMOUNTS[segment],frame])
	return false

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(path)!=OK:
		quit(1)
