extends Node
## Capped voices and short retrigger gates keep rapid hits below the music and hazard cues.
const Encounter := preload("res://battle/encounter.gd")
const REGENT := preload("res://battle/regent_fx.gd")
const MASTERS := ["round","rail","salvo","scatter","laser","arc","frost","gravity","mortar","blade"]
const CUES := {
	"round":[-16,52], "rail":[-12,90], "salvo":[-12.5,90], "burst":[-9,105],
	"break":[-16,75], "hurt":[-4.5,250], "zap":[-6,120], "slam":[-7,180],
	"laser":[-18,115], "arc":[-14,138], "gravity":[-12.5,220], "mortar":[-11.5,190],
	"blade":[-15.5,170], "scatter":[-13.5,122], "frost":[-17,155], "warn":[-13,205],
	"twin":[-15,39], "bow":[-12,125], "bank":[-16,158], "ping":[-20,62],
	"ram":[-11,210], "fuse":[-15,176], "cluster":[-13,185], "spall":[-19,130],
	"hook":[-14,231], "shear":[-15,127], "cut":[-16,67],
	"dragon":[-16,161], "prism":[-16,124], "thunder":[-18,207], "bolt":[-13,151],
	"spire":[-15,175], "gong":[-14,234], "dew":[-16,176], "solar":[-16,209],
	"aegis":[-16,159], "parry":[-15,108], "steam":[-19,242], "sunset":[-16,214],
	"kite":[-17,151], "dive":[-18,91], "fort":[-14,222], "sentry":[-15,77],
	"mine":[-15,176], "cash":[-18,194], "gate":[-14,211], "transit":[-17,188],
	"clock":[-17,246], "rewind":[-16,192], "dawn":[-15,251], "lamp":[-17,192],
	"lantern":[-18,124], "loom":[-16,234], "pluck":[-17,172],
	"parasol":[-10,244],"mend":[-13,267],"lionfrost":[-13,190],"beat":[-15,270],
	"petal":[-21,147],"tailshot":[-19,122],"skate":[-20,249],
	"thread":[-23,218],"bastion":[-17,268],"eclipse":[-16,314],"deflect":[-16,129],
	"duet":[-18,125],"chill":[-20,244],"feather":[-21,171],"seedfire":[-19,177],
	"whorl":[-17,216],"paired":[-16,172],"sugar":[-19,178],"carapace":[-20,184],
	"hammerfall":[-12,281],"pour":[-17,191],"croak":[-16,315],"snip":[-14,180],"spores":[-17,230],
	"shave":[-16,213],"ringbell":[-12,480],"floe":[-16,180],"shell":[-17,206],
	"punch":[-13,200],"signal":[-17,433],"unbox":[-15,217],"pearls":[-16,230],
	"reflection":[-14,311],"hourfall":[-16,279],
	"departure":[-11,460],"crossing":[-14,275],"stampede":[-10,404],"anvil":[-10,441],
	"forging":[-16,286],"broadside":[-11,461],"festoon":[-13,373],"web":[-14,270],
	"hatch":[-14,261],"antler":[-13,234],"aurora":[-14,416],"epicycle":[-11,512],
	"moonlit":[-18,291],"orbits":[-12,463],"unfold":[-12,218],"curtain":[-12,267],
	"paint":[-17,152],
	"kindle":[-9,540],"tongs":[-9,240],"sluice":[-10,279],"coals":[-12,219],
	"carillon":[-9,519],"shatterbell":[-8,923],"arise":[-9,574],"lilies":[-11,343],
	"waterdrop":[-14,171],"plumes":[-12,213],"scatterseed":[-12,269],"rosette":[-10,514],
	"blossomfall":[-9,946],
	"foghorn":[-9,591],"harpoons":[-12,434],"packice":[-12,792],"anchors":[-11,496],
	"snowflake":[-13,672],"glacierfall":[-8,644],"stationbell":[-10,672],"barrier":[-12,611],
	"departures":[-12,521],"terminal":[-14,493],"whistle":[-14,623],"strikehour":[-11,783],
	"platform":[-13,356],"lastcall":[-8,673],
	"starhowl":[-8,750],"pounce":[-8,182],"pad":[-12,110],"fangs":[-11,579],
	"crescent":[-12,490],"stardive":[-12,728],"afterstar":[-12,161],"starfall":[-9,319],
	"darkfall":[-8,900],
	"heel":[-23,100],"brake":[-18,237],
	"arrival":[-6,750], "phase":[-7,640], "edict":[-10,190], "call":[-14,460],
	"lion":[-4,500], "pickup":[-13,85], "click":[-5,40], "choice":[-5,230], "clear":[-5,400]
}
const UI := {
	"hover":[-23,125], "purchase":[-11,75], "lock":[-11,52], "unlock":[-12,52],
	"undo":[-13,70], "merge":[-9,127], "refresh":[-13,95], "equip":[-10,154], "drop":[-12,75]
}
# Additional transients stay out of the original 15 action and three danger voices.
const TIMBRES := {
	"round":"ratchet","rail":"induction","salvo":"exhaust","scatter":"pump",
	"laser":"focus","arc":"drum","gravity":"void","frost":"ice",
	"mortar":"exhaust","blade":"blade",
	"twin":"ratchet","bow":"induction","bank":"ice","ram":"drum",
	"fuse":"exhaust","cluster":"pump","hook":"ratchet","shear":"blade",
	"dragon":"exhaust","prism":"focus","thunder":"induction","spire":"ice",
	"gong":"drum","dew":"void","solar":"exhaust","aegis":"blade",
	"kite":"blade","fort":"pump","mine":"ratchet","gate":"void",
	"clock":"ice","dawn":"induction","lamp":"focus","loom":"blade"
}
const LAYERS := {
	"ratchet":[-17,84],"induction":[-16,140],"exhaust":[-17,195],"pump":[-16,160],
	"focus":[-22,163],"drum":[-17,170],"void":[-18,220],"ice":[-20,172],
	"blade":[-19,195],"critical":[-19,97],"chime":[-18,158],
	"corona":[-13,400],"dawn":[-8,1600]
}
const THEME_DB := {"market":-10.0,"night":-12.5,"rush":-9.0,"eclipse":-11.8}
const CROSSFADE := 0.55
const NOTES := [1.0,1.122462,1.334840,1.498307,1.781797,2.0]
var voices: Array[AudioStreamPlayer] = []
var clips: Dictionary = {}
var layers: Dictionary = {}
var layer_times: Dictionary = {}
var previous: Dictionary = {}
var music := AudioStreamPlayer.new()
var fading := AudioStreamPlayer.new()
var themes: Dictionary = {}
var theme := ""
var next := 0
var muted := false
var rng := RandomNumberGenerator.new()
var battle := false
var dim := false
var _shutdown := false
var mix_time := 0.0
var duck := 0.0
var alert := 0.0
var dip := 0.0
var faders := PackedVector2Array()
var accent := 18
var kill_count := 0
var last_kill := -1000.0
var density := 0.0
var cross := 1.0
var old_gain := 0.0
var new_db := -10.0
var bookmarks := {}
var eclipse_tier := 0
var coda := 0.0

func _ready() -> void:
	rng.randomize()
	for name_id in CUES:
		var take := "mk2_" if name_id in MASTERS else ""
		clips[name_id] = load("res://audio/"+take+name_id+".wav")
	for key in UI:
		clips[key] = load("res://audio/ui_"+key+".wav")
	for key in LAYERS:
		layers[key] = load("res://audio/d_"+key+".wav")
	for i in 25:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
		faders.append(Vector2.ZERO)
	add_child(music)
	add_child(fading)
	for key in ["market","night","rush","eclipse"]:
		var stream: AudioStreamOggVorbis = load("res://audio/"+key+".ogg")
		stream.loop = true
		themes[key] = stream
	track(false)

func shutdown() -> void:
	_shutdown = true
	muted = true
	set_process(false)
	music.stop()
	fading.stop()
	for voice in voices:
		voice.stop()

func _exit_tree() -> void:
	# MovieWriter mixes on the main thread. Replay calls shutdown several frames early.
	# An accelerated check can finish all six closing frames between audio callbacks.
	if not _shutdown:
		shutdown()
	# Godot 4.7 frees stopped streams on a 512-frame mix. Some drivers request
	# smaller chunks, so wait for a callback past that block, bounded if stalled.
	var start := Time.get_ticks_usec()
	var block_us := 512.0 * 1_000_000.0 / AudioServer.get_mix_rate()
	while Time.get_ticks_usec() - start < 120_000:
		OS.delay_msec(1)
		var elapsed := Time.get_ticks_usec() - start
		if AudioServer.get_time_since_last_mix() * 1_000_000.0 < elapsed - block_us:
			break
	print_verbose("Audio shutdown: ", Time.get_ticks_usec() - start, " us")

func scene(wave: int, resting: bool) -> void:
	var id := "night"
	if resting:
		id = "market"
	elif wave == 14:
		id = "eclipse"
	elif wave in [2,5,8,11] or wave>=9:
		id = "rush"
	if theme==id or _shutdown:
		return
	battle = not resting
	if not theme.is_empty():
		bookmarks[theme] = music.get_playback_position()
	# Resume the market and battle arrangements between waves. A fresh run
	# and the solar entrance always start on their opening downbeat.
	var at := float(bookmarks.get(id,0.0)) if id!="eclipse" else 0.0
	if id != "eclipse":
		eclipse_tier = 0
		coda = 0.0
	kill_count = 0
	last_kill = -1000.0
	var former := music
	music = fading
	fading = former
	old_gain = fading.volume_linear
	cross = 1.0 if theme.is_empty() else 0.0
	music.stop()
	music.stream = themes[id]
	new_db = THEME_DB[id]
	music.volume_db = -58.0 if cross < 1.0 else new_db
	music.play(fmod(at,music.stream.get_length()))
	music.stream_paused = muted
	theme = id

func reset_run() -> void:
	previous.clear()
	layer_times.clear()
	bookmarks.clear()
	kill_count = 0
	last_kill = -1000.0
	duck = 0.0
	alert = 0.0
	dip = 0.0
	faders.fill(Vector2.ZERO)
	next = 0
	accent = 18
	density = 0.0
	eclipse_tier = 0
	coda = 0.0
	for voice in voices:
		voice.stop()
	# A retry while paused can request the same track, bypassing scene().
	if battle:
		fading.stop()
		music.stop()
		theme = ""

func track(playing: bool) -> void:
	scene(0,not playing)

func mute(value: bool) -> void:
	if _shutdown:
		return
	muted = value
	music.stream_paused = muted
	fading.stream_paused = muted
	if muted:
		for v in voices:
			v.stop()

func _process(dt: float) -> void:
	mix_time += dt*1000.0
	duck = maxf(0.0,duck-dt*2.6)
	alert = maxf(0.0,alert-dt)
	_rebalance()
	density = maxf(0.0,density-dt*19.0)
	if muted:
		return
	coda = maxf(0.0,coda-dt)
	var target: float = THEME_DB[theme]+eclipse_tier*0.70
	if dim:
		target = -20.0
	elif coda>0.0:
		target = -23.0
	new_db = move_toward(new_db,target-duck*4.5,dt*42.0)
	if cross < 1.0:
		cross = minf(cross+dt/CROSSFADE,1.0)
		var angle := cross*PI*0.5
		music.volume_linear = maxf(0.0001,db_to_linear(new_db)*sin(angle))
		fading.volume_linear = maxf(0.0001,old_gain*cos(angle))
		if cross >= 1.0:
			fading.stop()
	elif not is_equal_approx(music.volume_db,new_db):
		music.volume_db = new_db

# Relative levels belong to a note, not a voice slot. Move active tails as
# well as future transients under an alert, then release them smoothly.
func _level(index: int, db: float, amount: float) -> void:
	faders[index] = Vector2(db,amount)
	voices[index].volume_db = db-dip*amount

func _rebalance() -> void:
	var db := maxf(duck*4.0,5.6*smoothstep(0.0,0.098,alert))
	if is_equal_approx(db,dip): return
	dip = db
	for i in voices.size():
		var pair := faders[i]
		if pair.y>0.0:
			voices[i].volume_db = pair.x-db*pair.y

func _layer(key: String, index: int, pitch: float, gain := 0.0) -> void:
	var params: Array = LAYERS[key]
	if mix_time-float(layer_times.get(key,-2000.0)) < params[1]:
		return
	layer_times[key] = mix_time
	var v := voices[index]
	v.stream = layers[key]
	v.pitch_scale = pitch
	_level(index,params[0]+gain-(0.0 if index==21 else density*0.65),0.0 if index==21 else 1.25)
	v.play()

func _court(key: String, layer: int, pitch := 1.0) -> void:
	var params: Array = CUES[key]
	var now := int(mix_time)
	if now-int(previous.get(key,-2000))<params[1]: return
	previous[key] = now
	var voice := voices[layer]
	voice.stream = clips[key]
	_level(layer,params[0],0)
	voice.pitch_scale = pitch
	voice.play()
	duck = maxf(duck,1.0 if layer==21 else 0.61)
	_rebalance()

func combat(key: String, value: float, rank := 0, boss := -1) -> void:
	if muted:
		return
	if REGENT.LIFE.has(key):
		# A secondary cue can overlap the main cast. An entire six-petal
		# pattern still produces only one chord, with no random detuning.
		_court(key,24 if key in ["waterdrop","coals","scatterseed","terminal","platform","packice","pad","afterstar"] else 23)
		return
	if TIMBRES.has(key):
		var pitch := 1.0-0.061*rank
		if key == "laser":
			pitch += value*0.17
		elif key == "twin":
			pitch *= 0.912 if value>0.5 else 1.027
		cue(key,pitch)
		if rank>0:
			_layer(TIMBRES[key],accent,pitch*(0.78 if key=="mortar" else 1.0),-5.0 if rank==1 else 0.0)
			accent = 37-accent
		return
	if key=="ping":
		cue(key,NOTES[clampi(int(value),0,5)])
		return
	if key=="cut":
		cue(key,1.096 if value<0 else 0.94)
		return
	if key=="break":
		kill_count = kill_count+1 if mix_time-last_kill<490.0 else 1
		last_kill = mix_time
		cue(key,1.0+0.029*mini(kill_count-1,7))
		if Encounter.is_boss(int(value)):
			duck = 1.0
			coda = 1.7
			if REGENT.COURT.has(int(value)):
				_court(REGENT.COURT[int(value)][1],21)
			else:
				_layer("dawn",21,1.0)
		elif kill_count%3==0:
			var note: float = NOTES[mini(5,kill_count/3-1)]
			_layer("chime",20,note*(1.05946 if theme=="night" else 1.0))
		return
	if key=="critical":
		_layer("critical",22,rng.randf_range(0.97,1.08))
		return
	if key in ["arrival","phase"]:
		eclipse_tier = 0 if key=="arrival" else int(value)
		if REGENT.COURT.has(boss):
			_court(REGENT.COURT[boss][0],21,[1.0,1.122462,1.33484][eclipse_tier])
			return
		_layer("corona",21,[1.0,1.33484,1.498307][eclipse_tier])
		cue(key,1.0+0.073*eclipse_tier)
		return
	cue(key)

func footstep(side: int, slide: bool) -> void:
	if muted or dim: return
	if slide:
		cue("brake")
	else:
		cue("heel",0.948 if side==0 else 1.054)

func cue(key: String, pitch := 1.0) -> void:
	if muted:
		return
	var is_ui := UI.has(key)
	if not is_ui and not CUES.has(key):
		return
	var params: Array = UI[key] if is_ui else CUES[key]
	var now := int(mix_time)
	if now-int(previous.get(key,-2000)) < params[1]:
		return
	previous[key] = now
	var important := key in ["arrival","phase","hurt","warn","edict","lion","slam"]
	# A rain of simultaneous beams must not evict the player's hurt or warning cue.
	var reserved := 16 if key=="hurt" else (17 if key=="warn" else 15)
	var channel := reserved if important else next
	var v := voices[channel]
	if important:
		duck = maxf(duck,0.52 if key=="warn" else 1.0)
		if key=="warn": alert = maxf(alert,0.144)
		if key=="hurt": alert = maxf(alert,0.197)
		_rebalance()
	else:
		next = (next+1)%15
	v.stream = clips[key]
	# Preserve the chord intervals when moving between arrangements.
	if is_ui:
		v.pitch_scale = pitch * (0.943874 if theme=="night" else (1.05946 if battle else 1.0))
	else:
		v.pitch_scale = pitch * rng.randf_range(0.945,1.055)
	var background := not is_ui and not important
	_level(channel,params[0]-(density*0.61 if background else 0.0),1.0 if background else 0.0)
	if TIMBRES.has(key) or key=="burst":
		density = minf(6.0,density+1.0)
	v.play()
