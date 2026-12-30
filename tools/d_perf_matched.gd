extends "matched.gd"
## Instrumentation only. Run matched.gd itself for official throughput.
var trace: FileAccess
var begin_process := 0
var begin_ui := 0
var begin_render := 0
var last_render := 0
var step_us := 0
var view_id: RID

func _start() -> void:
	super()
	trace = FileAccess.open(path + ".csv",FileAccess.WRITE)
	trace.store_line("step,post_gap_us,step_us,process_us,canvas_us,draw_us,setup_ms,viewport_cpu_ms,viewport_gpu_ms,primitives,objects,draw_calls")
	view_id = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view_id,true)
	process_frame.connect(func(): begin_process = Time.get_ticks_usec())
	host.ui.draw.connect(func(): begin_ui = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func(): begin_render = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(_write_trace)

func _physics_process_custom() -> void:
	var start := Time.get_ticks_usec()
	super()
	step_us += Time.get_ticks_usec()-start

func _write_trace() -> void:
	var now := Time.get_ticks_usec()
	if frames>120:
		trace.store_line("%d,%d,%d,%d,%d,%d,%.6f,%.6f,%.6f,%d,%d,%d" % [
			frames,now-last_render,step_us,begin_ui-begin_process,begin_render-begin_ui,now-begin_render,
			RenderingServer.get_frame_setup_time_cpu(),
			RenderingServer.viewport_get_measured_render_time_cpu(view_id),
			RenderingServer.viewport_get_measured_render_time_gpu(view_id),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	last_render = now
	step_us = 0
