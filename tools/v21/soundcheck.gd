extends SceneTree
## Fast routing/integration checks by default. Add -- --capture for tests
## paced by the audio mixer. Never derives a display FPS from the mix clock.
const Mixer := preload("res://audio/mixer.gd")
const RATE := 44100
const SHOTS := ["round","rail","salvo","scatter","laser","arc"]
const INTERVALS := [5,27,42,20,4,21]
var mix := Mixer.new()
var checks := 0
var failures := 0
var master := AudioEffectCapture.new()

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		failures += 1

func _occupy(_n: int) -> void:
	OS.delay_msec(180)

func _cold() -> void:
	# Simulate workers being occupied by other work when START follows
	# destination selection on the same frame. This is not a graphics test.
	var workers: int = ProjectSettings.get_setting("threading/worker_pool/max_threads")
	if workers!=4:
		print("COLD occupancy skipped for worker count ",workers)
		return
	var busy := WorkerThreadPool.add_group_task(_occupy,4,4,true)
	OS.delay_msec(8)
	var before := Time.get_ticks_usec()
	mix.region(4)
	mix.scene(0,false)
	var rail := Time.get_ticks_usec()-before
	before = Time.get_ticks_usec()
	mix.region(2)
	mix.scene(12,false)
	var lotus := Time.get_ticks_usec()-before
	var deferred := not mix.music.stream
	var still_busy := not WorkerThreadPool.is_group_task_completed(busy)
	WorkerThreadPool.wait_for_group_task_completion(busy)
	print("COLD workers=",workers," rail_us=",rail," lotus_us=",lotus," deferred=",deferred)
	_check(still_busy,"cold score must not wait on occupied workers")
	var end := Time.get_ticks_msec()+2300
	while not mix.requests.is_empty() and Time.get_ticks_msec()<end:
		mix._process(.001)
		await process_frame
	_check(mix.requests.is_empty(),"all requests accounted for")
	_check(mix.music.stream!=null and mix.music.stream.resource_path.ends_with("rush_lotus.ogg"),"no obsolete score")
	_check(mix.air.stream!=null and mix.air.stream.resource_path.ends_with("air_lotus.ogg"),"no obsolete ambience")
	mix.track(false)

func _loaded() -> bool:
	var end := Time.get_ticks_msec()+2000
	while Time.get_ticks_msec()<end:
		mix._poll()
		if mix.next_air.is_empty() and mix.requests.size()==1 and mix.requests.has(mix.next_score):
			if ResourceLoader.load_threaded_get_status(mix.requests[mix.next_score])==ResourceLoader.THREAD_LOAD_LOADED:
				return true
		await process_frame
	_check(false,"missing prefetch "+mix.next_score)
	return false

func _routes() -> void:
	_check(mix.pan_buses.size()==4,"stereo sends")
	_check(Mixer.MATERIAL.size()==30,"ordinary enemies")
	_check(Mixer.TIMBRES.size()==34,"armed mounts")
	_check(Mixer.BLAST.size()==5,"explosive payloads")
	var peaks := [0,0,0,0,0]
	for i in 19:
		mix.region(i%6)
	if not await _loaded(): return
	_check(mix.air.stream.resource_path.ends_with("air_moon.ogg"),"latest confirmed station wins")
	for site in Mixer.Sites.KEYS.size():
		var location := str(Mixer.Sites.KEYS[site])
		var start := Time.get_ticks_usec()
		mix.region(site)
		peaks[0] = maxi(peaks[0],Time.get_ticks_usec()-start)
		if not await _loaded(): return
		_check(mix.air.stream.resource_path.ends_with("air_"+location+".ogg"),location+" environment")
		for j in 4:
			if j==1 or j==2:
				mix.scene(1 if j==1 else 13,true)
				if not await _loaded(): return
			start = Time.get_ticks_usec()
			mix.scene([0,2,14,0][j],j==3)
			peaks[j+1] = maxi(peaks[j+1],Time.get_ticks_usec()-start)
			mix._process(0.67)
			var suffix := "_"+location if site!=0 and j<2 else ""
			var expected: String = ["night","rush","eclipse","market"][j]+suffix
			_check(mix.music.stream.resource_path.ends_with(expected+".ogg"),expected)
			_check(mix.music.stream.loop and mix.air.stream.loop,"continuous "+expected)
			_check(not mix.fading.stream and not mix.fading_air.stream,"outgoing streams retired")
		mix.mute(true)
		_check(mix.music.stream_paused and mix.air.stream_paused,"all music paused")
		mix.mute(false)
	print("MUSIC foreground us peaks (queue region, night, rush, eclipse, market) ",peaks)
	mix.mute(true)
	mix.region(4)
	mix.scene(0,false)
	var deadline := Time.get_ticks_msec()+2300
	while not mix.requests.is_empty() and Time.get_ticks_msec()<deadline:
		mix._poll()
		await process_frame
	mix._process(.67)
	_check(mix.requests.is_empty() and not mix.fading.stream and not mix.fading_air.stream,"muted crossfade retires")
	_check(mix.music.stream_paused and mix.air.stream_paused,"new streams muted")
	mix.mute(false)
	_check(mix.music.stream.resource_path.ends_with("night_rail.ogg") and mix.air.stream.resource_path.ends_with("air_rail.ogg"),
			"resume only the active destination")
	mix.track(false)
	mix._process(.67)
	for kind in Mixer.MATERIAL:
		mix.reset_run()
		mix.combat("break",kind)
		_check(mix.voices[25].stream==mix.tones[Mixer.MATERIAL[kind]],"material "+str(kind))
	for kind in Mixer.BLAST:
		mix.reset_run()
		mix.combat("burst",2.9,0,-1,Vector3.LEFT*8,kind)
		var first := mix.voices[28]
		_check(first.stream==mix.tones[Mixer.BLAST[kind]],"blast "+str(kind))
		mix.combat("burst",2.9,0,-1,Vector3.RIGHT*8,kind)
		_check(mix.next==1 and mix.ends[29]==0,"no duplicate tail")
		mix._process(.11)
		mix.combat("burst",2.9,0,-1,Vector3.RIGHT*8,kind,true)
		_check(first.pitch_scale<mix.voices[29].pitch_scale,"echo "+str(kind))
	for key in Mixer.TIMBRES:
		for rank in 3:
			mix.reset_run()
			mix.combat(key,1,rank,-1,Vector3.RIGHT*2)
			mix.combat(key,1,rank,-1,Vector3.LEFT*2)
			_check(mix.voices[0].stream==mix.clips[key] and mix.next==1,"one trigger "+key)
			_check(mix.voices[0].bus==mix.pan_buses[2],"inner pan "+key)
			_check((mix.ends[18]>mix.mix_time)==(rank>0) and mix.ends[19]==0,"one accent "+key)
	mix.reset_run()
	for key in SHOTS: mix.combat(key,1,2)
	for channel in Mixer.ACCENTS:
		_check(mix.ends[channel]>mix.mix_time,"all six accents survive their first block")
	mix.combat("warn",1)
	mix._process(.017)
	mix.combat("warn",13)
	var stop := mix.ends[27]
	mix._process(.017)
	mix.combat("warn",13)
	_check(mix.voices[27].stream==mix.clips.warn and mix.ends[27]==stop,"priority tell and cooldown")
	_check(mix.ends[17]>mix.mix_time and mix.voices[17].pitch_scale>mix.voices[27].pitch_scale,"common tell preserved")
	mix.ends.fill(mix.mix_time+200)
	mix.ends[3] = mix.mix_time+15
	_check(mix._free(mix.actions)==3,"steal shortest tail")
	mix.ends[8] = mix.mix_time-1
	_check(mix._free(mix.actions)==8,"free voice before live tail")

func _wait(frames: int) -> bool:
	var deadline := Time.get_ticks_msec()+1600
	while not master.can_get_buffer(frames):
		if Time.get_ticks_msec()>deadline:
			_check(false,"audio clock stalled")
			return false
		await process_frame
	return true

func _onsets() -> void:
	# No background or accent. Record the first -56 dBFS sample after
	# triggering each dry weapon through the actual stereo sends.
	mix.music.stop()
	mix.air.stop()
	var latency := PackedFloat32Array()
	var minimum := INF
	for key in Mixer.TIMBRES:
		mix.reset_run()
		master.clear_buffer()
		if not await _wait(2048): return
		master.clear_buffer()
		var direction := 1 if latency.size()%2 else -1
		mix.combat(key,1,0,-1,Vector3.RIGHT*direction*8)
		if not await _wait(4096): return
		var signal_frames := master.get_buffer(4096)
		var energy := Vector2.ZERO
		var first := -1
		for i in signal_frames.size():
			var x := signal_frames[i]
			if first==-1 and maxf(absf(x.x),absf(x.y))>0.001585: first = i
			energy += x*x
		var separation := direction*linear_to_db(sqrt(energy.y/maxf(energy.x,0.0000001)))
		minimum = minf(minimum,separation)
		var ms := first*1000.0/RATE
		latency.append(ms)
		print("SHOT ",key," onset_ms=%.3f side_db=%.3f"%[ms,separation])
		_check(first>=0 and ms<50 and separation>2.0,"onset and direction "+key)
	latency.sort()
	print("ONSETS n=%d median=%.3f p95=%.3f max=%.3f min_side_db=%.3f"%[
		latency.size(),latency[16],latency[32],latency[-1],minimum])

func _barrage() -> void:
	mix.reset_run()
	mix.region(0)
	mix.scene(12,false)
	master.clear_buffer()
	var peak := 0.0
	var overs := 0
	var sum := 0.0
	var taps := 0
	for frame in 720:
		if frame%120==0:
			var site := frame/120
			mix.region(site)
			mix.scene(12,false)
			mix.combat("arrival",13 if site==0 else 40+site,0,13 if site==0 else 40+site)
		mix._process(1.0/60.0)
		for i in 6:
			if frame%INTERVALS[i]==0:
				mix.combat(SHOTS[i],1,2,-1,Vector3.RIGHT*(i-2.5))
		if frame%13==4:
			mix.combat("break",Mixer.MATERIAL.keys()[frame%30],0,-1,Vector3.LEFT*6.1)
		if frame%19==0:
			mix.combat("burst",3,2,-1,Vector3.RIGHT*4.1,Mixer.BLAST.keys()[frame%5])
		if frame%60==0: mix.combat("critical",1)
		if frame%60==13: mix.combat("warn",1)
		if frame%60==14: mix.combat("warn",13)
		if frame%120==92: mix.combat("hurt",1)
		if not await _wait(RATE/60): return
		for x in master.get_buffer(RATE/60):
			var high := maxf(absf(x.x),absf(x.y))
			if high>1.0: overs += 1
			peak = maxf(peak,high)
			sum += x.length_squared()
			taps += 1
	print("BARRAGE frames=%d peak=%.2f rms=%.2f dBFS overs=%d drops=%d"%[
		taps,linear_to_db(peak),linear_to_db(sqrt(sum/(2*taps))),overs,master.get_discarded_frames()])
	_check(peak>0.1 and overs==0 and master.get_discarded_frames()==0,"mix ceiling or underrun")

func _run() -> void:
	var original := AudioServer.get_bus_count()
	root.add_child(mix)
	mix.rng.seed = 41037
	mix.set_process(false)
	await _cold()
	await _routes()
	if "--capture" in OS.get_cmdline_user_args():
		_check(int(AudioServer.get_mix_rate())==RATE,"expected 44.1 kHz mixer")
		master.buffer_length = 0.5
		AudioServer.add_bus_effect(0,master)
		await _onsets()
		await _barrage()
		AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	mix.shutdown()
	mix.free()
	_check(AudioServer.get_bus_count()==original,"all temporary buses retired")
	print("SOUND checks=",checks," failures=",failures)
	quit(int(failures>0))
