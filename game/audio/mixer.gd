extends Node
## Capped voices and short retrigger gates keep rapid hits below the music and hazard cues.
const Encounter := preload("res://battle/encounter.gd")
const REGENT := preload("res://battle/regent_fx.gd")
const Sites := preload("res://battle/stations.gd")
const Build := preload("res://battle/build.gd")
const Gun := Build.Gun
const K := preload("res://battle/species.gd").Id
const BLAST := {Gun.ROCKET:"pop",Gun.MORTAR:"crater",Gun.FUSE:"cracker",Gun.CLUSTER:"shards",Gun.MINE:"coins"}
const MATERIAL := {
	K.MOUSE:"spring",K.BUN:"porcelain",K.SAUCER:"bronze",K.HARE:"spring",
	K.LANTERN:"silk",K.FISH:"porcelain",K.PARASOL:"silk",K.CENSER:"bronze",
	K.CRAB:"shellac",K.RATTLE:"shellac",K.TOP:"spring",K.SPARROW:"porcelain",
	K.SKEWER:"porcelain",K.ROLL:"porcelain",K.SCARAB:"bronze",K.APE:"bronze",
	K.KILN:"porcelain",K.FROG:"shellac",K.MANTIS:"spring",K.MOTH:"silk",
	K.SKATER:"spring",K.WALRUS:"bronze",K.RAY:"silk",K.FERRET:"porcelain",
	K.STAMP:"shellac",K.CRANE:"spring",K.COURIER:"shellac",K.JELLY:"silk",
	K.SQUID:"silk",K.SANDS:"porcelain"
}
const PAN := [-0.45,-0.21,0.21,0.45]
const ACCENTS := [18,19,30,31,32,33]
const CONTACTS := [25,26]
const IMPACTS := [28,29]
const STRIKES := [34,35]
# Build.Impact order. Short pitched attacks leave space for the full-length
# material of a broken enemy, and for the main explosive tail.
const ATTACKS := ["shellac","porcelain","spring","pop","silk","bronze"]
const ATTACK_PITCH := [1.42,1.18,1.31,1.63,1.24,1.55]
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
# Additional transients stay out of the action and danger voices.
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
var lobby: AudioStreamOggVorbis = load("res://audio/market.ogg")
var actions := range(15)
var music := AudioStreamPlayer.new()
var fading := AudioStreamPlayer.new()
var air := AudioStreamPlayer.new()
var fading_air := AudioStreamPlayer.new()
var station := -1
var pan_buses: Array[StringName] = []
var tones := {}
var ends := PackedFloat64Array()
var requests := {}
var next_score := ""
var next_air := ""
var current_score := ""
var score_cursor := 0.0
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
	for key in ["spring","porcelain","shellac","bronze","silk"] + BLAST.values():
		tones[key] = load("res://audio/tone_"+key+".wav")
	# Four shared stereo sends. The camera faces down -Z in battle, so the
	# lateral component from the listener is always world X. UI stays central.
	for i in (0 if OS.has_feature("web") else PAN.size()):
		var bus := AudioServer.get_bus_count()
		var label := StringName("Field_%s_%s"%[get_instance_id(),i])
		var stereo := AudioEffectPanner.new()
		stereo.pan = PAN[i]
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,label)
		AudioServer.set_bus_send(bus,&"Master")
		AudioServer.add_bus_effect(bus,stereo)
		pan_buses.append(label)
	for i in STRIKES[-1]+1:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
		faders.append(Vector2.ZERO)
		ends.append(0)
	add_child(music)
	add_child(fading)
	add_child(air)
	add_child(fading_air)
	region(0)
	track(false)

func shutdown() -> void:
	_shutdown = true
	muted = true
	set_process(false)
	music.stop()
	fading.stop()
	air.stop()
	fading_air.stop()
	for voice in voices:
		voice.stop()
	if not OS.has_feature("web"):
		for path in requests.values():
			ResourceLoader.load_threaded_get(path)
	requests.clear()

func _exit_tree() -> void:
	# MovieWriter mixes on the main thread. Replay calls shutdown several frames early.
	# An accelerated check can finish all six closing frames between audio callbacks.
	if not _shutdown:
		shutdown()
	if OS.has_feature("web"):
		return
	# Godot 4.7 frees stopped streams on a 512-frame mix. Some drivers request
	# smaller chunks, so wait for a callback past that block, bounded if stalled.
	var start := Time.get_ticks_usec()
	var block_us := 512.0 * 1_000_000.0 / AudioServer.get_mix_rate()
	while Time.get_ticks_usec() - start < 120_000:
		OS.delay_msec(1)
		var elapsed := Time.get_ticks_usec() - start
		if AudioServer.get_time_since_last_mix() * 1_000_000.0 < elapsed - block_us:
			break
	for bus in pan_buses:
		var index := AudioServer.get_bus_index(bus)
		if index>0:
			AudioServer.remove_bus(index)
	print_verbose("Audio shutdown: ", Time.get_ticks_usec() - start, " us")

func _queue(key: String) -> void:
	if requests.has(key):
		return
	var path := "res://audio/"+key+".ogg"
	if OS.has_feature("web") or ResourceLoader.load_threaded_request(path,"AudioStreamOggVorbis")==OK:
		requests[key] = path
	else:
		push_error("Cannot request "+path)

func _play_loop(player: AudioStreamPlayer, stream: AudioStreamOggVorbis, at: float, gain: float) -> void:
	stream.loop = true
	player.stop()
	player.stream = stream
	player.volume_db = -80.0 if muted else gain
	player.play(fmod(at,stream.get_length()))
	player.stream_paused = muted
	if muted: player.volume_db = gain

func region(site: int) -> void:
	if site==station or _shutdown or site<0 or site>=Sites.KEYS.size():
		return
	station = site
	bookmarks.clear()
	# Only a confirmed choice, never hovering, starts disk work. Keep one
	# future score. A rapid route switch may obsolete a still-running job.
	next_air = "air_"+str(Sites.KEYS[site])
	next_score = _score("night")
	_queue(next_air)
	_queue(next_score)

func _poll() -> void:
	for key in requests.keys():
		if key==next_score and key!=current_score:
			continue
		var path: String = requests[key]
		var status := ResourceLoader.THREAD_LOAD_LOADED if OS.has_feature("web") else ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		requests.erase(key)
		if status!=ResourceLoader.THREAD_LOAD_LOADED:
			push_error("Cannot load "+path)
			continue
		# A direct launch may run on the very frame of a region change.
		# Only take a completed job, and discard any superseded result.
		if key!=next_air and key!=current_score and OS.has_feature("web"):
			continue
		var stream: AudioStreamOggVorbis = load(path) if OS.has_feature("web") else ResourceLoader.load_threaded_get(path)
		if key==next_air:
			var former := air
			air = fading_air
			fading_air = former
			_play_loop(air,stream,0.0,-57.0)
			next_air = ""
		elif key==current_score:
			# A delayed downbeat should still enter softly even if the old
			# track has already faded away while a worker was busy.
			if cross>0.0:
				old_gain = fading.volume_linear if fading.stream else 0.0
				cross = 0.0
			_play_loop(music,stream,score_cursor,-58.0)

func _battle_theme(wave: int) -> String:
	if wave==14: return "eclipse"
	return "rush" if wave in [2,5,8] or wave>=9 else "night"

func _score(id: String) -> String:
	if station>0 and id in ["night","rush"]:
		return id+"_"+str(Sites.KEYS[station])
	return id

func scene(wave: int, resting: bool) -> void:
	var id := "market" if resting else _battle_theme(wave)
	var key := _score(id)
	if _shutdown or (theme==id and current_score==key):
		return
	battle = not resting
	if music.stream and not theme.is_empty() and theme!=id:
		bookmarks[theme] = music.get_playback_position()
	# Resume the market and battle arrangements between waves. A fresh run
	# and the solar entrance always start on their opening downbeat.
	score_cursor = float(bookmarks.get(id,0.0)) if id!="eclipse" else 0.0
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
	new_db = THEME_DB[id]
	music.stop()
	music.stream = null
	music.volume_db = -58.0 if cross < 1.0 else new_db
	theme = id
	current_score = key
	# The shop is the earliest point that needs the next battle song.
	# Do not retain an extra arrangement during the fights themselves.
	next_score = _score(_battle_theme((wave+1)%15)) if resting else ""
	if resting:
		_play_loop(music,lobby,score_cursor,music.volume_db)
		_queue(next_score)
	else:
		_queue(key)
		_poll()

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
	ends.fill(0)
	density = 0.0
	eclipse_tier = 0
	coda = 0.0
	for voice in voices:
		voice.stop()
	# A retry while paused can request the same track, bypassing scene().
	if battle:
		fading.stop()
		fading.stream = null
		music.stop()
		music.stream = null
		theme = ""
		current_score = ""

func track(playing: bool) -> void:
	scene(0,not playing)

func _retire_muted_tails() -> void:
	# A muted transition has no audible tail. Never resume an old room
	# or a superseded score when the player enables sound much later.
	if fading.stream:
		fading.stop()
		fading.stream = null
	if fading_air.stream:
		fading_air.stop()
		fading_air.stream = null
	cross = 1.0

func mute(value: bool) -> void:
	if _shutdown:
		return
	if value or muted:
		_retire_muted_tails()
	muted = value
	music.stream_paused = muted
	fading.stream_paused = muted
	air.stream_paused = muted
	fading_air.stream_paused = muted
	if muted:
		for v in voices:
			v.stop()
		ends.fill(0)

func _process(dt: float) -> void:
	if requests.size()>(0 if next_score.is_empty() else 1):
		_poll()
	mix_time += dt*1000.0
	duck = maxf(0.0,duck-dt*2.6)
	alert = maxf(0.0,alert-dt)
	_rebalance()
	density = maxf(0.0,density-dt*19.0)
	if muted:
		_retire_muted_tails()
		return
	if theme.is_empty():
		return
	# Independent, non-beat-aligned environment loops bridge waves and shops.
	var bed := (-27.5 if battle or dim else -21.5)-dip
	var level := air.volume_db
	if level != bed:
		air.volume_db = move_toward(level,bed,dt*86.0)
	if fading_air.stream:
		fading_air.volume_db = move_toward(fading_air.volume_db,-58.0,dt*113.0)
		if fading_air.volume_db<=-58.0:
			fading_air.stop()
			fading_air.stream = null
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
			fading.stream = null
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

# Prefer a free channel. If every tail is still active, retire the one with
# the least time left, never the newest hit simply because the pool wrapped.
func _free(pool: Array) -> int:
	var best: int = pool[0]
	for i in pool:
		if ends[i]<=mix_time: return i
		if ends[i]<ends[best]: best = i
	return best

func _play(index: int, relative: Vector3) -> void:
	var voice := voices[index]
	# Web Audio samples ignore AudioEffectPanner. Keep the same voice
	# priorities, gain envelopes and original stereo recordings on Master.
	if not pan_buses.is_empty() and index!=16 and index!=17 and index!=27:
		var x := absf(relative.x)
		if x<0.82:
			voice.bus = &"Master"
		else:
			var send := 0 if x>=6.0 else 1
			voice.bus = pan_buses[send if relative.x<0 else 3-send]
	ends[index] = mix_time+1000.0*voice.stream.get_length()/voice.pitch_scale
	voice.play()

func _layer(key: String, index: int, pitch: float, gain := 0.0, relative := Vector3.ZERO) -> void:
	var params: Array = LAYERS[key]
	if mix_time-float(layer_times.get(key,-2000.0)) < params[1]:
		return
	layer_times[key] = mix_time
	var v := voices[index]
	v.stream = layers[key]
	v.pitch_scale = pitch
	_level(index,params[0]+gain-(0.0 if index==21 else density*0.65),0.0 if index==21 else 1.25)
	_play(index,relative)

func _court(key: String, layer: int, pitch := 1.0, relative := Vector3.ZERO) -> void:
	var params: Array = CUES[key]
	var now := int(mix_time)
	if now-int(previous.get(key,-2000))<params[1]: return
	previous[key] = now
	var voice := voices[layer]
	voice.stream = clips[key]
	_level(layer,params[0],0)
	voice.pitch_scale = pitch
	_play(layer,relative)
	duck = maxf(duck,1.0 if layer==21 else 0.61)
	_rebalance()

func _contact(key: String, pitch: float, relative: Vector3, blast: bool) -> void:
	var index := _free(IMPACTS if blast else CONTACTS)
	var v := voices[index]
	v.stream = tones[key]
	v.pitch_scale = pitch
	_level(index,(-14.5 if blast else -20.0)-density*0.68,1.14)
	_play(index,relative)

func _strike(source: int, power: float, relative: Vector3, critical: bool) -> void:
	# Gate the whole impact layer, not each victim of the same blast. A crit
	# can lead the next beat earlier. It still cannot evict a hazard tell.
	if source<0 or mix_time-float(layer_times.get("hit",-2000.0))<(64.0 if critical else 104.0):
		return
	layer_times["hit"] = mix_time
	var index := _free(STRIKES)
	var voice := voices[index]
	var family := Build.impact(source)
	var weight := smoothstep(4.0,47.0,power)
	voice.stream = tones[ATTACKS[family]]
	voice.pitch_scale = ATTACK_PITCH[family]*(1.04-0.18*weight)
	var distance := clampf((relative.length()-4.0)*0.38,0.0,4.0)
	_level(index,-22.0+weight*3.0-distance-density*0.77,1.34)
	_play(index,relative)

func combat(key: String, value: float, rank := 0, boss := -1, relative := Vector3.ZERO, source := -1, echo := false) -> void:
	if muted:
		return
	if key=="hit" or key=="critical":
		_strike(source,value,relative,key=="critical")
		if key=="critical":
			_layer("critical",22,rng.randf_range(0.97,1.08),0.0,relative)
		return
	if REGENT.LIFE.has(key):
		# A secondary cue can overlap the main cast. An entire six-petal
		# pattern still produces only one chord, with no random detuning.
		_court(key,24 if key in ["waterdrop","coals","scatterseed","terminal","platform","packice","pad","afterstar"] else 23,1.0,relative)
		return
	if TIMBRES.has(key):
		var pitch := 1.0-0.061*rank
		if key == "laser":
			pitch += value*0.17
		elif key == "twin":
			pitch *= 0.912 if value>0.5 else 1.027
		if cue(key,pitch,relative) and rank>0:
			_layer(TIMBRES[key],_free(ACCENTS),pitch*(0.78 if key=="mortar" else 1.0),-5.0 if rank==1 else 0.0,relative)
		return
	if key=="ping":
		cue(key,NOTES[clampi(int(value),0,5)],relative)
		return
	if key=="cut":
		cue(key,1.096 if value<0 else 0.94,relative)
		return
	if key=="burst":
		# The payload belongs to the delayed detonation, not the latest shot.
		var pitch := clampf(1.18-0.077*value,0.79,1.09)*(1.14 if echo else 1.0)
		if cue(key,pitch,relative) and BLAST.has(source):
			_contact(BLAST[source],pitch,relative,true)
		return
	if key=="warn" and Encounter.is_elite(int(value)):
		# A common wind-up on the previous tick must not gate an elite tell.
		# Keep both sides audible even on an asymmetrical speaker setup.
		cue(key,0.81 if Encounter.is_boss(int(value)) else 0.90,relative,true)
		return
	if key=="break":
		kill_count = kill_count+1 if mix_time-last_kill<490.0 else 1
		last_kill = mix_time
		var pitch := 1.0+0.029*mini(kill_count-1,7)
		if cue(key,pitch,relative) and MATERIAL.has(int(value)):
			_contact(MATERIAL[int(value)],pitch,relative,false)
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
	if key=="arrival" or key=="phase":
		eclipse_tier = 0 if key=="arrival" else int(value)
		if REGENT.COURT.has(boss):
			_court(REGENT.COURT[boss][0],21,[1.0,1.122462,1.33484][eclipse_tier])
			return
		_layer("corona",21,[1.0,1.33484,1.498307][eclipse_tier])
		cue(key,1.0+0.073*eclipse_tier)
		return
	cue(key,1.0,relative)

func footstep(side: int, slide: bool) -> void:
	if muted or dim: return
	if slide:
		cue("brake")
	else:
		cue("heel",0.948 if side==0 else 1.054)

func cue(key: String, pitch := 1.0, relative := Vector3.ZERO, elite := false) -> bool:
	if muted:
		return false
	var is_ui := UI.has(key)
	if not is_ui and not CUES.has(key):
		return false
	var params: Array = UI[key] if is_ui else CUES[key]
	var now := int(mix_time)
	var gate := "elite_warn" if elite else key
	if now-int(previous.get(gate,-2000)) < params[1]:
		return false
	if elite:
		previous[gate] = now
	previous[key] = now
	var important := key in ["arrival","phase","hurt","warn","edict","lion","slam"]
	# A rain of simultaneous beams must not evict the player's hurt or warning cue.
	var reserved := 16 if key=="hurt" else (17 if key=="warn" else 15)
	var channel := reserved if important else next
	if elite and ends[17]>mix_time:
		channel = 27
	if not important and ends[next]>mix_time:
		channel = _free(actions)
	var v := voices[channel]
	if important:
		duck = maxf(duck,0.52 if key=="warn" else 1.0)
		if key=="warn": alert = maxf(alert,0.227 if elite else 0.18)
		if key=="hurt": alert = maxf(alert,0.296)
		_rebalance()
	else:
		next = (channel+1)%actions.size()
	v.stream = clips[key]
	# Preserve the chord intervals when moving between arrangements.
	if is_ui:
		v.pitch_scale = pitch * (0.943874 if theme=="night" else (1.05946 if battle else 1.0))
	elif key=="warn":
		v.pitch_scale = pitch
	else:
		v.pitch_scale = pitch * rng.randf_range(0.945,1.055)
	var background := not is_ui and not important
	var attenuation := clampf((relative.length()-5.0)*0.29,0.0,4.2) if background else 0.0
	_level(channel,params[0]-attenuation-(density*0.61 if background else 0.0),1.0 if background else 0.0)
	if TIMBRES.has(key) or key=="burst":
		density = minf(6.0,density+1.0)
	_play(channel,relative)
	return true
