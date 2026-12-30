extends "matched.gd"
## Use the original pack's VFX methods, wrapping only timers. This is a cost
## breakdown and has instrumentation overhead. Use matched.gd for throughput.
var tick_stops := false
var held_ticks := 0

class TimedEffects extends "res://battle/effects.gd":
	var trace: FileAccess
	var particle_us := 0
	var pulse_us := 0
	var cell_us := 0
	var orb_us := 0

	func _particles(w: World, dt: float) -> void:
		var begin := Time.get_ticks_usec()
		super(w,dt)
		particle_us += Time.get_ticks_usec()-begin

	func _draw_pulse(q: Pulse) -> void:
		var begin := Time.get_ticks_usec()
		super(q)
		pulse_us += Time.get_ticks_usec()-begin

	func _cells(w: World) -> void:
		var begin := Time.get_ticks_usec()
		super(w)
		cell_us += Time.get_ticks_usec()-begin

	func _projectile(orb: World.Orb) -> void:
		var begin := Time.get_ticks_usec()
		super(orb)
		orb_us += Time.get_ticks_usec()-begin

	func draw_frame(w: World, dt: float) -> void:
		particle_us = 0
		pulse_us = 0
		cell_us = 0
		orb_us = 0
		var begin := Time.get_ticks_usec()
		super(w,dt)
		var elapsed := Time.get_ticks_usec()-begin
		if w.elapsed>2.0:
			trace.store_line("%.5f,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%.6f,%.6f" % [
				w.elapsed,elapsed,particle_us,pulse_us,cell_us,orb_us,particles.size(),
				pulses.size(),w.cells.size(),w.orbs.size(),count,glints,dt,get_parent().get_parent().hit_stop])

func _start() -> void:
	super()
	tick_stops = "--tick-stops" in OS.get_cmdline_user_args()
	var field := host.field
	field.effects.free()
	var fx := TimedEffects.new()
	fx.trace = FileAccess.open(path+".csv",FileAccess.WRITE)
	fx.trace.store_line("elapsed,fx_us,particle_us,pulse_us,cell_us,orb_us,particles,pulses,cells,orbs,solids,glints,dt,hit_stop")
	field.effects = fx
	field.add_child(fx)
	fx.reset()

func _physics_process_custom() -> void:
	# Matched disables Main._physics_process and invokes World.step directly.
	# As a separate diagnostic only, restore the skipped hit-stop countdown
	# before the same 1,560 World steps. Wall time will be longer.
	if tick_stops and host.hit_stop>0.0:
		host.hit_stop -= 1.0/60.0
		held_ticks += 1
		return
	super()
	if done:
		print("HOLD TICKS ",held_ticks)
