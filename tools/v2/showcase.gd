extends "review.gd"
## Release pack footage. No assignment of player stats, inventory, hostile
## state or damage. A cut may skip time or switch to a separate seeded run.
## Play the same edit list against the audio sample clock and the viewport.
const Pilot := preload("res://battle/pilot.gd")
const Runup := preload("runup.gd")
const DT := 1.0/60.0
const SEED := 41037
const RATE := 44100
const SAMPLES := RATE/60
const MUSIC := "Voidfire-2.1.0-Master.f32"
const FEATURE := "Voidfire-2.1.0-Showcase-1080p60.mp4"

var writer := {}
var tap := AudioEffectCapture.new()
var bus: FileAccess
var start := 0
var photos := false
var film := false
var mixdown := false
var live := false
var frames := 0
var sheet := PackedStringArray()
var delivered := ""
var action := ""
var music_peak := 0.0
var wait_max := 0
var grabs := 0
var armed := 0

func _error(reason: String) -> void:
	push_error(reason)
	rc = 1

func _open() -> void:
	if mixdown:
		if int(AudioServer.get_mix_rate())!=RATE:
			_error("Use a 44.1 kHz Godot mixer")
			return
		var take := destination.path_join(MUSIC)
		if FileAccess.file_exists(take):
			_error("Use a fresh destination for the mix")
			return
		bus=FileAccess.open(take,FileAccess.WRITE)
		tap.buffer_length=1.0
		AudioServer.add_bus_effect(0,tap)
	if film:
		var recording := OS.get_environment("VOIDFIRE_AUDIO")
		if not FileAccess.file_exists(recording):
			_error("Supply the matching master mix")
			return
		var size := FileAccess.open(recording,FileAccess.READ).get_length()
		var seconds := size/(8.0*RATE)
		delivered=destination.path_join(FEATURE)
		if FileAccess.file_exists(delivered) or seconds<30 or size%(8*SAMPLES)!=0:
			_error("Output exists or audio length is invalid")
			return
		var fade := "fade=in:0:15,fade=out:%d:37,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p"%int(seconds*60.0-37)
		var opts := ["-hide_banner","-loglevel","error","-nostdin","-n","-f","rawvideo","-pixel_format","rgb24",
			"-video_size","1920x1080","-framerate","60","-i","pipe:0","-f","f32le","-ar","44100","-ac","2",
			"-i",recording,"-vf",fade,"-af","afade=in:st=0:d=0.2,afade=out:st=%.3f:d=0.71"%(seconds-0.71),
			"-c:v","libx264","-threads","7","-preset","fast","-crf","16","-profile:v","high","-level:v","4.2",
			"-colorspace","bt709","-color_primaries","bt709","-color_trc","bt709","-g","120",
			"-c:a","aac","-b:a","256k","-movflags","+faststart","-metadata","title=Voxel Roguelite - Voidfire 2.1.0",
			"-metadata","artist=seiya058904",delivered]
		writer = OS.execute_with_pipe("ffmpeg.exe",opts,true)
		if writer.is_empty(): _error("FFmpeg unavailable")

func _slate(label: String) -> void:
	action=label
	start=frames
	print("CUT ",label," frame=",frames," wave=",app.w.wave+1," phase=",app.w.phase," time=",snappedf(app.w.time,0.01)," kills=",app.w.gear.kills)
	if mixdown:
		var n := tap.get_frames_available()
		if n>0: tap.get_buffer(n)
		armed = tap.get_discarded_frames()

func _mix(local: int,total: int) -> void:
	var deadline := Time.get_ticks_msec()+3000
	while not tap.can_get_buffer(SAMPLES):
		if Time.get_ticks_msec()>deadline:
			_error("Audio clock stopped")
			return
		await process_frame
	if tap.get_discarded_frames()!=armed: _error("Capture overrun within a take")
	wait_max=maxi(wait_max,tap.get_frames_available())
	var sound := tap.get_buffer(SAMPLES)
	for j in SAMPLES:
		var from := local*SAMPLES+j
		var edge := minf(from,total*SAMPLES-1-from)
		sound[j] *= smoothstep(0,1040,edge)
		music_peak = maxf(music_peak,maxf(absf(sound[j].x),absf(sound[j].y)))
	bus.store_buffer(sound.to_byte_array())

func _take(local: int,total: int,banner: String) -> void:
	if rc: return
	app._process(DT)
	# Freeze the environment during cut setup. Advance its mechanisms once
	# per delivered frame just like the stage and the UI.
	var market := app.field.market
	if not root.disable_3d: market._process(DT)
	market.set_process(false)
	app.ui._process(DT)
	app.sound._process(DT)
	if mixdown:
		await _mix(local,total)
	elif live and (film or (photos and (local==total/2 or local==total-6 or not banner.is_empty()))):
		await process_frame
		await RenderingServer.frame_post_draw
		var pixels := root.get_texture().get_image()
		if pixels.get_size()!=Vector2i(1920,1080):
			_error("Viewport size changed")
			return
		if film:
			pixels.convert(Image.FORMAT_RGB8)
			if not writer.stdio.store_buffer(pixels.get_data()):
				_error("FFmpeg pipe failed")
				return
		if not banner.is_empty() or photos and not film:
			var label := banner if not banner.is_empty() else action+"-"+str(local)
			if pixels.save_webp(destination.path_join(label+".webp"),true,0.94)!=OK: _error("Missing "+label)
			grabs+=1
	elif local%39==0:
		await process_frame
	frames+=1
	if local==total-1:
		var w := app.w
		sheet.append("%s,%d,%d,%d,%d,%d,%.4f,%d,%d,%d"%[action,start,frames,w.station,w.wave+1,w.phase,w.time,w.gear.kills,w.gear.hp,w.gear.guns.size()])

func _end() -> void:
	app.sound.shutdown()
	if mixdown:
		bus.close()
		AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
		if music_peak>1.0 or music_peak<0.09: _error("Invalid master level")
		print("MIX seconds=",frames*DT," stereo_peak=",music_peak," backlog_samples=",wait_max)
	if film:
		writer.stdio.close()
		var deadline := Time.get_ticks_msec()+45000
		while OS.is_process_running(writer.pid) and Time.get_ticks_msec()<deadline: await process_frame
		var code := OS.get_process_exit_code(writer.pid)
		if code!=0:
			print(writer.stderr.get_buffer(4096).get_string_from_utf8())
			_error("FFmpeg exit "+str(code))
		var expected := FileAccess.open(OS.get_environment("VOIDFIRE_AUDIO"),FileAccess.READ).get_length()
		if expected!=8*SAMPLES*frames: _error("Different sample and picture counts")
	var file := FileAccess.open(destination.path_join("edit.csv"),FileAccess.WRITE)
	file.store_line("scene,first,exclusive_end,site,wave,state,seconds,kills,hp,guns")
	file.store_line("\n".join(sheet))
	file.close()
	print("REEL frames=",frames," seconds=",frames*DT," shots=",grabs," rc=",rc)
	await _frame(7)
	quit(rc)

func _menu() -> void:
	var u := app.ui
	_slate("opening")
	for j in 162:
		if j==104: u.keyboard="atlas0"
		await _take(j,162,"title" if j==74 else "")
	u._browse("atlas")
	_slate("routes")
	for j in 154:
		if j==18: u.keyboard="station1"
		if j==57: u.keyboard="station2"
		if j==94: u.keyboard="station5"
		await _take(j,154,"atlas" if j==122 else "")
	app.act("station",0)
	app._begin(true)

func _seek(seconds: float, until := -1) -> void:
	# Use normal world ticks, including hit stop. Skip only drawing and mixing
	# up to the cut, then render several ticks of pre-roll.
	var w := app.w
	app.skipping=true
	for j in 6500:
		if w.phase==until or (until<0 and w.time>=seconds): break
		match w.phase:
			World.Phase.CHOICE: w.level_up(Pilot.choice(w.gear))
			World.Phase.FIGHT: app.advance(DT,Pilot.steer(w))
			_: break
	app.skipping=false
	if until>=0 and w.phase!=until:
		_error("Missing stop "+str(until))
		return
	app.ui.hurt=0
	app.ui.wave_blink=0
	app.ui.changed()
	app.field.attach(w)
	app._phase()

func _advance() -> void:
	var w := app.w
	if w.phase==World.Phase.FIGHT:
		app.advance(DT,Pilot.steer(w))
	if w.phase==World.Phase.CHOICE: app.act("choice",Pilot.choice(w.gear))

func _play(label: String,second: float,length: int,view: float,photo := 97) -> void:
	if rc: return
	app.field.view=view
	if second>0:
		_seek(maxf(0,second-0.47))
		while app.w.time<second and app.w.phase in [World.Phase.FIGHT,World.Phase.CHOICE] and not rc:
			_advance()
			app._process(DT)
			app.ui._process(DT)
			app.sound._process(DT)
			if app.w.time>=second: break
	await _frame(3)
	_slate(label)
	for j in length:
		if app.w.phase in [World.Phase.LOST,World.Phase.SHOP]:
			_error("Early stop in "+label)
			return
		_advance()
		var mark := label if j==photo else ""
		if label=="hound" and j==length-41: mark="clear"
		if label=="market" and j==105: app.field.view=app.field.DEFAULT_VIEW
		if label=="orbit" and j==140: app.field.view=app.field.FAR_VIEW
		await _take(j,length,mark)

func _opening() -> void:
	await _play("market",3.35,231,17.4,93)
	_seek(0,World.Phase.CHOICE)
	if rc: return
	var pick := Pilot.choice(app.w.gear)
	_slate("upgrade")
	for j in 117:
		if j==25: app.ui.keyboard="choice"+str(pick)
		if j==98: app.act("choice",pick)
		if j>=98: _advance()
		await _take(j,117,"choice" if j==75 else "")
	_seek(0,World.Phase.SHOP)
	var b := app.w.gear
	var same := b.offers.find(b.guns[0].kind)
	if same<0 or rc:
		_error("Expected a duplicate in the first stall")
		return
	_slate("shop")
	for j in 216:
		match j:
			18: app.ui.keyboard = "buy"+str(same)
			72:
				app.act("buy",same)
				app.ui.keyboard="slot1"
			103: app.act("slot",1)
			125: app.ui.keyboard="merge1"
			158:
				app.act("merge",1)
				app.ui.keyboard="slot0"
		var banner := "shop" if j==61 else ("combine" if j==148 else "")
		await _take(j,216,banner)
	if b.guns.size()!=1 or b.guns[0].rank!=1: _error("Merge did not complete")

func _book() -> void:
	app.act("home")
	var u := app.ui
	u._browse("library")
	u._browse("specimen",3)
	u.keyboard = "specimen3"
	_slate("workbench")
	for j in 189:
		if j==27: u._browse("grade",1)
		if j==51: u._browse("grade",2)
		if j==109:
			u._browse("shelf",4)
			u._browse("specimen",42)
			u._browse("grade",2)
			u.keyboard="specimen42"
		await _take(j,189,"fan" if j==81 else ("lily" if j==166 else ""))
	u._browse("shelf",2)
	u._browse("specimen",0)
	u.keyboard="specimen0"
	_slate("menagerie")
	for j in 158:
		if j==78:
			u._browse("specimen",6)
			u.keyboard="specimen6"
		await _take(j,158,"mouse" if j==48 else ("patrol" if j==135 else ""))
	u._browse("return")

func _load_site(site: int,opening: int,wave: int) -> void:
	if rc: return
	# Separate real campaigns. The loadout and purchases all come from Pilot.
	var w := await Runup.play(self,site,opening,SEED,wave-1)
	if not w:
		_error("Cannot reach "+str([site,opening,wave]))
		return
	app.ui.station=site
	app.ui.starting=opening
	Runup.launch(app,w)
	print("LOAD ",site," ",opening," ",wave," ",w.gear.guns.map(func(g):return [g.kind,g.rank+1]))
	await _frame(4)

func _run() -> void:
	live = DisplayServer.get_name()!="headless"
	mixdown = "--mix" in args
	photos = "--proof" in args
	film = "--film" in args
	if (mixdown and live) or (not live and (film or photos)):
		_error("Use --headless for sound only, rendered for picture")
		quit(rc)
		return
	app = Sample.new()
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.field.market.set_process(false)
	app.ui.set_process(false)
	app.ui.demo = true
	app.sound.set_process(false)
	app.sound.rng.seed=SEED
	app.rng.seed=SEED
	await _frame(15)
	_open()
	if rc: quit(rc); return
	await _menu()
	await _opening()
	await _book()
	if "--intro" not in args and not rc:
		await _load_site(1,2,13)
		await _play("salvo",14.1,296,19.81,113)
		await _load_site(4,1,12)
		await _play("skyline",11.45,247,22.31,111)
		await _load_site(3,0,13)
		await _play("orbit",16.96,268,21.3,62)
		await _load_site(0,0,15)
		await _play("crow",29.89,266,19.9,157)
		await _load_site(2,0,15)
		await _play("plumes",31.92,295,20.1,174)
		await _load_site(1,0,15)
		await _play("forge",36.21,272,20.6,184)
		await _load_site(3,0,15)
		await _play("whale",36.16,289,20.1,178)
		await _load_site(4,0,15)
		await _play("train",39.65,273,21.86,141)
		await _load_site(5,0,15)
		await _play("totality",37.19,281,20.6,173)
		await _play("hound",48.19,720,19.93,116)
		if app.w.phase!=World.Phase.CLEARED: _error("Missing finish")
	await _end()
