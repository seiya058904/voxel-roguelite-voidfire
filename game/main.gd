extends Node3D

const World := preload("battle/world.gd")
const Stage := preload("battle/stage.gd")
const Display := preload("ui/display.gd")
const Mixer := preload("audio/mixer.gd")
const Replay := preload("replay.gd")
const SETTINGS := "user://preferences.cfg"

var skipping := false
var field := Stage.new()
var ui := Display.new()
var sound := Mixer.new()
var w: World
var replay: Replay
var next_impact := 0.0
var hit_stop := 0.0
var slow := 0.0
var config := ConfigFile.new()
var rng := RandomNumberGenerator.new()
var browser: JavaScriptObject
var browser_event: JavaScriptObject
var warming := false
var warming_stage := 0
var warmed := false

func _ready() -> void:
	DisplayServer.window_set_title("体素肉鸽：虚空火力  |  Voxel Roguelite: Voidfire")
	rng.randomize()
	var args := OS.get_cmdline_user_args()
	if args.has("--replay"):
		replay = Replay.new(self,args)
	add_child(field)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.camera = field.camera
	ui.effects = field.effects
	ui.command.connect(act)
	ui.demo = replay!=null
	ui.hover.connect(func(): sound.cue("hover"))
	if OS.has_feature("web"):
		# World integrates movement and collisions in _physics_process.
		# Empty physics spaces otherwise allocate four uncollected worker
		# groups per tick in the single-thread Godot 4.8 template.
		PhysicsServer2D.set_active(false)
		PhysicsServer3D.set_active(false)
		browser = JavaScriptBridge.get_interface("VoidfireWeb")
		if browser:
			ui.touch_mode = bool(browser.touch)
			ui.soft = bool(browser.economy)
			AudioServer.set_bus_mute(0,true)
			browser_event = JavaScriptBridge.create_callback(_browser_event)
			browser.listen(browser_event)
	if not replay and _load_preferences():
		ui.soft = _option("view","low",ui.soft)
		ui.mute = _option("sound","muted",false)
		ui.tremor = _option("view","shake",true)
		ui.guidance = _option("view","guidance",true)
		ui.room_motion = _option("view","animation",true)
		var raw: Variant = config.get_value("view","size",Stage.DEFAULT_VIEW)
		var saved_view := float(raw) if (raw is int or raw is float) and is_finite(raw) else Stage.DEFAULT_VIEW
		if _option("view","panorama",is_equal_approx(saved_view,Stage.OLD_PANORAMA)):
			saved_view = Stage.FAR_VIEW
		field.view = clampf(saved_view,Stage.CLOSE_VIEW,Stage.FAR_VIEW)
	sound.muted = ui.mute
	add_child(sound)
	field.skate.contact.connect(sound.footstep)
	sound.mute(ui.mute)
	field.effects.touch_mode = ui.touch_mode
	field.quality(ui.soft)
	field.strength = 1.0 if ui.tremor else 0.0
	_home()
	if browser:
		await RenderingServer.frame_post_draw
		browser.ready()

func _browser_event(args: Array) -> void:
	if args[0]=="suspend":
		_focus_lost()
		AudioServer.set_bus_mute(0,true)
	elif args[0]=="gesture":
		AudioServer.set_bus_mute(0,ui.mute)
	elif args[0]=="touch":
		ui.touch_mode = true
		field.effects.touch_mode = true
	elif args[0]=="cancel":
		ui.release_stick()
	elif args[0]=="blur":
		_focus_lost()

func _load_preferences() -> bool:
	if not browser:
		return config.load(SETTINGS)==OK
	# The shell restores only this game's preferences, never another
	# GitHub Pages project's /userfs or a partially read configuration.
	if browser.preferences == null:
		return false
	var saved := ConfigFile.new()
	if saved.parse(browser.preferences)!=OK or not (saved.has_section("view") or saved.has_section("sound")):
		browser.protect()
		return false
	for section in saved.get_sections():
		for key in saved.get_section_keys(section):
			var value: Variant = saved.get_value(section,key)
			if section=="view" and key=="size":
				if (value is float or value is int) and is_finite(value):
					continue
			elif value is bool:
				continue
			browser.protect()
			return false
	config = saved
	return true

func _option(section: String,key: String,fallback: bool) -> bool:
	var value: Variant = config.get_value(section,key,fallback)
	return value if value is bool else fallback

func _save() -> void:
	if replay:
		return
	config.set_value("view","low",ui.soft)
	config.set_value("view","shake",ui.tremor)
	config.set_value("view","guidance",ui.guidance)
	config.set_value("view","animation",ui.room_motion)
	config.set_value("sound","muted",ui.mute)
	config.set_value("view","size",field.view)
	config.set_value("view","panorama",field.view>=Stage.FAR_VIEW-0.05)
	if browser:
		browser.save(config.encode_to_text())
	elif config.save(SETTINGS) != OK:
		ui.notify("本次设置无法保存")

func _home() -> void:
	hit_stop = 0.0
	slow = 0.0
	ui.hurt = 0.0
	ui.menu = true
	ui.pause = false
	ui.changed()
	w = World.new(41037,ui.starting,ui.station)
	sound.region(ui.station)
	ui.w = w
	field.attach(w,true)
	if sound.battle:
		sound.track(false)

func _begin(same := false) -> void:
	sound.reset_run()
	ui.hurt = 0.0
	var value := w.seed_value if same or replay else rng.randi()
	w = World.new(value,ui.starting,ui.station)
	ui.w = w
	ui.menu = false
	ui.pause = false
	slow = 0
	hit_stop = 0
	w.fx.connect(_effect)
	w.screen.connect(_phase)
	w.start_wave()
	field.attach(w)
	if browser and not warmed:
		browser.enteredBattle()
		if replay: warmed = true
	sound.scene(w.wave,false)

func _phase() -> void:
	if w.time<0.1:
		next_impact = 0
		hit_stop = 0.0
		slow = 0.0
	if skipping:
		return
	ui.changed()
	sound.region(w.station)
	sound.scene(w.wave,w.phase in [World.Phase.SHOP, World.Phase.CLEARED, World.Phase.LOST])
	match w.phase:
		World.Phase.FIGHT:
			if w.time<0.1:
				ui.wave_blink = 1.5
		World.Phase.CHOICE:
			sound.cue("choice")
		World.Phase.SHOP,World.Phase.CLEARED:
			sound.cue("clear")
		World.Phase.LOST:
			sound.cue("hurt",0.66)

func _effect(key: String, a: Vector3, b: Vector3, value: float) -> void:
	var source := w.hit_source if key=="hit" or key=="critical" else w.arsenal.burst_source
	if not skipping:
		field.effects.emit(key,a,b,value,w.arsenal.firing_rank,w.last_boss,source,w.arsenal.burst_echo)
		if w.arsenal.firing_mount and w.arsenal.firing_mount.flash_key()==key:
			field.effects.latch(w.arsenal.firing_mount)
		field.accent(key,a,b,value,w.arsenal.firing_rank)
		if key=="arrival" or key=="phase":
			ui.coronation = 1.09
			ui.sun_phase = 0 if key=="arrival" else int(value)
	if key=="hurt":
		if not skipping:
			ui.popup("-%d"%roundi(value),a+Vector3.UP*2.48,Display.RED,true)
		ui.hurt=1
		hit_stop=0.051
	elif key=="mend" and not skipping:
		ui.popup("+%d"%roundi(value),a+Vector3.UP*2.48,Display.JADE,true)
	elif key=="parasol" and not skipping:
		ui.popup("抵挡",a+Vector3.UP*2.68,Display.GOLD,true)
	elif key=="critical" and not skipping:
		ui.popup("%d!"%roundi(value),a,Display.GOLD,false)
	elif key=="break" and World.Encounter.is_elite(int(value)):
		hit_stop=0.065
		slow=0.69 if World.Encounter.is_boss(int(value)) else 0.4
	elif key=="phase":
		hit_stop=0.055
	elif key=="burst" and value>2.7 and hit_stop<=0 and w.time>next_impact:
		hit_stop = 0.012
		next_impact = w.time+1.6
	if not skipping:
		sound.combat(key,value,w.arsenal.firing_rank,w.last_boss,a-w.player,source,w.arsenal.burst_echo)

func act(key: String, n := 0) -> void:
	if warming and key!="pause":
		return
	if key in ["buy","fuse","lock"] and (w.phase!=World.Phase.SHOP or n<0 or n>=w.gear.offers.size()):
		return
	if key=="slot" and (n<0 or n>=w.gear.guns.size()):
		return
	if key not in ["mute","buy","choice","merge","sell","refresh","fuse","undo","lock"]:
		sound.cue("click")
	match key:
		"browse":
			return
		"station":
			if ui.menu and n>=0 and n<field.market.LANDS.size():
				ui.station = n
				_home()
		"start_gun":
			if not ui.menu or n<0 or n>=3: return
			ui.starting = n
			_home()
		"start":
			if browser and not replay and not warmed:
				# Let the browser paint the transition before the synchronous
				# WebGL link. The first enemy and FX passes cost no game time.
				warming = true
				warming_stage = 0
				browser.prepare()
				await RenderingServer.frame_post_draw
				await get_tree().process_frame
				_begin()
				warming_stage = 1
				field.refresh_scene = true
				await RenderingServer.frame_post_draw
				warming_stage = 2
				field.refresh_scene = true
				await RenderingServer.frame_post_draw
				warming_stage = 0
				field.end_warm_battle()
				warmed = true
				warming = false
				browser.ready()
				if not browser.focused(): _focus_lost()
			else:
				_begin()
		"home":
			_home()
		"retry":
			_begin(w.phase == World.Phase.LOST or ui.pause)
		"exit":
			get_tree().quit()
		"fullscreen":
			_toggle_fullscreen()
		"zoom":
			field.view = Stage.DEFAULT_VIEW if field.view>=Stage.FAR_VIEW-0.05 else Stage.FAR_VIEW
			_save()
		"pause":
			if not ui.menu and w.phase==World.Phase.FIGHT:
				ui.pause = not ui.pause
				ui.changed()
		"mute":
			ui.mute = not ui.mute
			sound.mute(ui.mute)
			# A Web Audio sample may still have a buffered tail after pause.
			if browser: AudioServer.set_bus_mute(0,ui.mute)
			_save()
		"quality":
			ui.soft = not ui.soft
			field.quality(ui.soft)
			_save()
		"shake":
			ui.tremor = not ui.tremor
			field.strength = 1.0 if ui.tremor else 0.0
			_save()
		"guidance":
			ui.guidance = not ui.guidance
			_save()
		"motion":
			ui.room_motion = not ui.room_motion
			_save()
		"choice":
			if w.phase==World.Phase.CHOICE and n>=0 and n<w.gear.choices.size():
				var id := w.gear.choices[n]
				w.level_up(n)
				if w.phase==World.Phase.FIGHT:
					sound.cue("equip")
					ui.module_badge = id
					ui.badge_time = 1.32 if ui.room_motion else 1.1
		"next":
			if w.phase == World.Phase.SHOP:
				w.next_wave()
				if not skipping:
					field.attach(w)
		_:
			if w.phase == World.Phase.SHOP:
				_shop(key,n)

func _shop(key: String, n: int) -> void:
	ui.pressed_key = ""
	var b := w.gear
	var coins := b.coins
	match key:
		"refresh":
			if b.reroll():
				sound.cue("refresh")
				ui.trade(key,n,-1,0,b.coins-coins)
				ui.selected = -1
		"undo":
			if b.undo():
				sound.cue("undo")
				ui.trade(key,n,-1,0,b.coins-coins)
				ui.selected = -1
				ui.notify("已撤回交易")
		"fuse":
			var id := b.offers[n]
			var target := b.match_base(id)
			if b.fuse(n):
				sound.cue("merge")
				var rank := b.guns[target].rank
				ui.trade(key,n,id,target,b.coins-coins,rank)
				ui.selected = -1
				ui.notify("第 %d 格已升至 %s 阶" % [target+1,World.Build.STARS[rank]])
		"slot": ui.selected = n if ui.selected!=n else -1
		"lock":
			if b.offers[n]>=0:
				b.locked[n] = not b.locked[n]
				sound.cue("lock" if b.locked[n] else "unlock")
		"buy":
			var id := b.offers[n]
			if b.buy(n):
				sound.cue("purchase")
				ui.trade(key,n,id,b.guns.size()-1,b.coins-coins)
				ui.selected = -1
		"sell":
			if n<0 or n>=b.guns.size(): return
			var id := b.guns[n].kind
			if b.sell(n):
				sound.cue("drop")
				ui.trade(key,n,id,0,b.coins-coins)
				ui.selected = -1
		"merge":
			var pair := b.pair(n)
			if b.merge(n):
				var target := n-int(pair<n)
				sound.cue("merge")
				ui.trade(key,maxi(pair,n),b.guns[target].kind,target,0,b.guns[target].rank)
				ui.selected = -1
				ui.notify("武器已升阶")

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or (browser and what==NOTIFICATION_WM_WINDOW_FOCUS_OUT):
		_focus_lost()

func _focus_lost() -> void:
	if is_node_ready() and w and not replay and not ui.demo:
		ui.release_stick()
		if not ui.menu and not ui.pause and w.phase==World.Phase.FIGHT:
			act("pause")

func _toggle_fullscreen() -> void:
	if browser:
		browser.fullscreen()
	else:
		var full := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _unhandled_input(event: InputEvent) -> void:
	if replay or not w:
		return
	if event is InputEventMouseButton and event.pressed and not ui.menu and not ui.pause and w.phase==World.Phase.FIGHT:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			field.view = clampf(field.view + (-1.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.1),Stage.CLOSE_VIEW,Stage.FAR_VIEW)
			_save()
	if not event is InputEventKey or event.echo or not event.pressed:
		return
	var code: Key = event.keycode
	if code==KEY_F11:
		_toggle_fullscreen()
	elif code==KEY_M:
		act("mute")
	elif ui.menu and ui.modal():
		return
	elif not ui.menu and w.phase==World.Phase.SHOP and code==KEY_Z and event.ctrl_pressed:
		act("undo")
	elif not ui.menu and w.phase==World.Phase.SHOP and code==KEY_R:
		act("refresh")
	elif not ui.menu and w.phase==World.Phase.SHOP and code==KEY_ESCAPE:
		ui.selected = -1
		ui.keyboard = ""
	elif code==KEY_TAB and not ui.menu and not ui.pause and w.phase==World.Phase.FIGHT:
		field.view = Stage.DEFAULT_VIEW if field.view>=Stage.FAR_VIEW-0.05 else Stage.FAR_VIEW
		_save()
	elif code in [KEY_ENTER,KEY_KP_ENTER]:
		if ui.menu: act("start")
		elif ui.pause: act("pause")
		elif w.phase==World.Phase.SHOP: act("next")
		elif w.phase in [World.Phase.LOST,World.Phase.CLEARED]: act("retry")
	elif code in [KEY_ESCAPE,KEY_SPACE,KEY_P]:
		if w.phase in [World.Phase.LOST,World.Phase.CLEARED]: act("home")
		else: act("pause")
	elif code>=KEY_1 and code<=KEY_3:
		if ui.menu: act("start_gun",code-KEY_1)
		elif w.phase==World.Phase.CHOICE: act("choice",code-KEY_1)

func _direction() -> Vector3:
	var v := Vector3(
		float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var arrows := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	v += Vector3(arrows.x,0,arrows.y)
	if ui.touch_mode:
		v += Vector3(ui.stick.x,0,ui.stick.y)
	return v.limit_length()

func _physics_process(dt: float) -> void:
	if warming:
		return
	var direction := replay.before_step() if replay else _direction()
	if ui.menu or ui.pause or w.phase!=World.Phase.FIGHT:
		return
	advance(dt,direction)

func advance(dt: float, direction: Vector3) -> void:
	if hit_stop>0:
		hit_stop -= dt
		return
	if slow>0:
		slow -= dt
		dt *= 0.37
	w.step(dt,direction)

func _process(dt: float) -> void:
	var active := not ui.pause and not warming and w.phase==World.Phase.FIGHT
	sound.dim = ui.pause or w.phase==World.Phase.CHOICE
	var frame_delta := minf(dt,0.1) if active and hit_stop<=0 else 0.0
	var hide_stage := ui.modal() if ui.menu else w.phase!=World.Phase.FIGHT
	if get_viewport().disable_3d!=hide_stage:
		get_viewport().disable_3d = hide_stage
		field.market.covered(hide_stage)
	if not hide_stage:
		field.update(frame_delta)
		if warming_stage > 0 and not ui.menu:
			field.warm_battle(warming_stage == 2)
	if replay:
		replay.measure()
