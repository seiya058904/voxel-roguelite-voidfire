extends SceneTree
## Record only this test process' own master bus. The audio thread, not
## rendering speed, supplies the clock. A short one-shot strip leads into
## a repeated six-gun bank under the normal battle theme and warning cues.
const Mixer := preload("res://audio/mixer.gd")
const KEYS := ["round","rail","salvo","scatter","laser","arc","frost","gravity","mortar","blade"]
const PERIOD := [5,27,42,20,4,21]
var mixer := Mixer.new()
var capture := AudioEffectCapture.new()
var history := PackedVector2Array()
var lead := AudioEffectCapture.new()
var warnings := PackedVector2Array()
var tap := 0
var rate := 0
var last := -1
var rc := 0

func _initialize() -> void:
	_run.call_deferred()

func _drain() -> void:
	var size := mini(capture.get_frames_available(),lead.get_frames_available())
	if size>0:
		history.append_array(capture.get_buffer(size))
		warnings.append_array(lead.get_buffer(size))

func _clock(tick: int) -> void:
	mixer._process(1.0/60.0)
	if tick<276:
		if tick%27==8 and tick<270: mixer.combat(KEYS[tick/27],1.0)
		return
	if tick==276:
		mixer.reset_run()
		mixer.scene(12,false)
		mixer.fading.stop()
	var j := tick-276
	if j>=322: return
	for i in 6:
		if j%PERIOD[i]==0: mixer.combat(KEYS[i],1.0,2)
	if j%13==4: mixer.combat("break",0)
	if j%24==16: mixer.combat("burst",3)
	if j%60==0: mixer.combat("critical",1)
	if j==132 or j==231: mixer.combat("warn",1)
	if j==257: mixer.combat("hurt",1)

func _report(label: String, start: int, end: int) -> void:
	var peak := 0.0
	var sum := 0.0
	var overs := 0
	for j in range(start,end):
		var v := history[j]
		var high := maxf(absf(v.x),absf(v.y))
		peak = maxf(peak,high)
		sum += v.length_squared()
		if high>1.0: overs+=1
	var rms := sqrt(sum/(2*(end-start)))
	if overs or peak<0.02 or rms<0.003: rc = 1
	print("MASTER %s peak %.2f rms %.2f dBFS overs %d"%[label,linear_to_db(peak),linear_to_db(rms),overs])

func _run() -> void:
	rate = int(AudioServer.get_mix_rate())
	capture.buffer_length = 0.45
	root.add_child(mixer)
	mixer.set_process(false)
	mixer.rng.seed = 41037
	mixer.music.stop()
	mixer.fading.stop()
	# Tap only the protected voices. Compare their actual contribution
	# against everything else at the same sample, rather than max volume.
	lead.buffer_length = 0.45
	tap = AudioServer.get_bus_count()
	AudioServer.add_bus()
	AudioServer.set_bus_name(tap,"Probe")
	AudioServer.set_bus_send(tap,"Master")
	for i in [16,17]: mixer.voices[i].bus = "Probe"
	AudioServer.lock()
	AudioServer.add_bus_effect(tap,lead)
	AudioServer.add_bus_effect(0,capture)
	AudioServer.unlock()
	var start := Time.get_ticks_msec()
	while history.size()<11*rate and Time.get_ticks_msec()-start<17000:
		_drain()
		if history.size()==0 and Time.get_ticks_msec()-start>1500: break
		var expected := int(history.size()*60.0/rate)
		while last<expected:
			last+=1
			_clock(last)
		await process_frame
	mixer.shutdown()
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	AudioServer.remove_bus(tap)
	print("MIX ",AudioServer.get_driver_name()," rate=",rate," frames=",history.size()," dropped=",capture.get_discarded_frames())
	if history.size()<11*rate or capture.get_discarded_frames()>0:
		quit(1)
		return
	_report("solo",0,int(4.6*rate))
	_report("bank",int(4.6*rate),11*rate)
	print("TAP ",warnings.size()," drops=",lead.get_discarded_frames())
	if warnings.size()==history.size() and lead.get_discarded_frames()==0:
		for frame in [132,231,257]:
			var first := int((276+frame-2)*rate/60.0)
			var cue := 0.0
			var mask := 0.0
			var aligned := 0
			for s in range(first,first+int(rate*0.31)):
				if warnings[s].length_squared()<=0.0000001: continue
				cue+=warnings[s].length_squared()
				mask+=(history[s]-warnings[s]).length_squared()
				aligned+=1
			var ratio := linear_to_db(sqrt(cue/maxf(mask,0.000001)))
			print("HAZARD tick %d audible_samples %d cue/background %.2f dB"%[frame,aligned,ratio])
			if aligned<rate/20 or ratio<(-6.5 if frame==257 else -5.5): rc = 1
	else:
		push_error("Cue capture out of sync")
		rc = 1
	var args := OS.get_cmdline_user_args()
	if args.size()>0:
		var f := FileAccess.open("user://"+args[0].get_file()+".f32",FileAccess.WRITE)
		f.store_buffer(history.to_byte_array())
		print("MIX file ",f.get_path_absolute())
		f.close()
	quit(rc)
