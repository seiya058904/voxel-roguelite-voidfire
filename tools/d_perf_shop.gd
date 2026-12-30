extends "first_use.gd"
## Profile the first shop in a real run. Write first_use.csv plus stage timing
## samples. --warm loads only the proposed glyph pass from this checkout and
## applies it to the existing 0.2.0 pack for an isolated comparison.
var stages: FileAccess
var first_ui := 0
var process_start := 0
var redraws := 0
var ui_start := 0
var pre_draw := 0
var prior := 0
var seen_shop := 0

func _start() -> void:
	super()
	var args := OS.get_cmdline_user_args()
	if not host:
		return
	stages = FileAccess.open(args[-1]+".timing",FileAccess.WRITE)
	stages.store_line("frame,delta_us,to_first_ui_us,first_ui_to_process_us,process_to_last_ui_us,canvas_us,draw_us,redraws")
	host.ui.draw.connect(_on_redraw)
	process_frame.connect(func(): process_start = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func(): pre_draw = Time.get_ticks_usec())
	if "--warm" in args:
		var file: String = get_script().resource_path.get_base_dir().path_join("../game/ui/type_cache.gd")
		var cache := load(file) as GDScript
		cache.prepare(host.ui,host.ui.font,host.ui.number)

func _on_redraw() -> void:
	ui_start = Time.get_ticks_usec()
	if redraws==0:
		first_ui = ui_start
	redraws += 1

func _record() -> void:
	if finished:
		return
	var now := Time.get_ticks_usec()
	if prior>0:
		stages.store_line("%d,%d,%d,%d,%d,%d,%d,%d"%[index,now-prior,first_ui-prior,process_start-first_ui,ui_start-process_start,pre_draw-ui_start,now-pre_draw,redraws])
	redraws = 0
	prior = now
	super()
	if host.w.phase==World.Phase.SHOP:
		seen_shop += 1
	if seen_shop==24:
		finished = true
		log_file.close()
		stages.close()
		print("OBSERVED ",index," frames ",known.keys())
		quit(0)
