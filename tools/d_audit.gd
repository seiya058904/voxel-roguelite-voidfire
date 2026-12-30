extends SceneTree
## Exercise the actual scene callbacks and viewport input in a headless fixture.
## --replay skips player preferences. The harness replaces only the pilot; no
## audio/display preferences are saved by the simulated hotkeys.
const W := preload("res://battle/world.gd")
const B := W.Build
const E := W.Encounter
const DT := 1.0/60.0
class TraceDisplay extends "res://ui/display.gd":
	var gold_modules := 0
	func _draw() -> void:
		gold_modules = 0
		super()
	func _panel(r: Rect2,fill := PLATE,line := GOLD,trim := 3.0) -> void:
		if pause and r.size==Vector2(94,77) and line==GOLD:
			gold_modules += 1
		super(r,fill,line,trim)
class Host extends "res://main.gd":
	func _save() -> void:
		pass
var app: Host
var failures: Array[String] = []
var passed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
		passed += 1
	else:
		print("FAIL ", label)
		failures.append(label)

func _frames(n := 2) -> void:
	for i in n:
		await process_frame

func _tap(key: Key, ctrl := false) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		event.ctrl_pressed = ctrl
		root.push_input(event,true)

func _home_after_defeat() -> void:
	_tap(KEY_2)
	await _frames()
	_tap(KEY_ENTER)
	await _frames()
	check(not app.ui.menu and app.w.gear.guns[0].kind==1,"number key selects railgun and Enter starts")
	var w := app.w
	w.gear.hp = 1
	w.invincible = 0.0
	w.enemies.clear()
	w.summon(0,w.player)
	app.advance(DT,Vector3.ZERO)
	await _frames()
	check(w.phase==W.Phase.LOST,"contact with lethal clockwork mouse reaches defeat")
	_tap(KEY_ESCAPE)
	await _frames()
	var first := app.w.elapsed
	var spin: float = app.field.actor.rotation.y
	await _frames(12)
	print("HOME elapsed=",first," -> ",app.w.elapsed," hold=",app.hit_stop)
	check(app.ui.menu and app.w.elapsed>first and app.field.actor.rotation.y!=spin,"returning from defeat animates the title diorama")

func _shop() -> void:
	app.act("start")
	var w := app.w
	w.enemies.clear()
	w.time = W.DURATION[0]
	app.advance(DT,Vector3.ZERO)
	var b := w.gear
	b.coins = 150
	await _frames()
	check(w.phase==W.Phase.SHOP and b.offers.size()==4,"wave completion opens four live offers")
	_tap(KEY_RIGHT)
	await _frames()
	check(app.ui.keyboard=="buy0","direction key selects first purchase")
	var old := b.offers[0]
	var count := b.guns.size()
	_tap(KEY_R)
	var fresh := b.offers[0]
	_tap(KEY_ENTER)
	await _frames()
	print("ROLL old=",old," new=",fresh," mounts=",count," -> ",b.guns.size()," wallet=",b.coins)
	check(old!=fresh and count==b.guns.size(),"refresh and confirm in same input batch cannot purchase unseen stock")
	app.act("start")
	w = app.w
	w.enemies.clear()
	w.time = W.DURATION[0]
	app.advance(DT,Vector3.ZERO)
	b = w.gear
	var kind := b.guns[0].kind
	b.guns[0].rank = 1
	for i in [0,2,3,4,5]:
		b.guns.append(B.Mount.new(i))
	b.offers[0] = kind
	b.coins = 2*b.price(kind)-1
	await _frames()
	check(not app.ui.zones.any(func(z): return z.key=="fuse0"),"no third-tier action one battery short")
	b.coins += 1
	await _frames()
	check(app.ui.zones.any(func(z): return z.key=="fuse0"),"third-tier action enabled at two base prices")
	_tap(KEY_RIGHT)
	await _frames()
	check(app.ui.keyboard=="fuse0" and app.ui.preview_slot==0,"keyboard previews the second-tier commission")
	_tap(KEY_ENTER)
	await _frames()
	check(b.guns.size()==6 and b.guns[0].rank==2 and b.coins==0 and b.offers[0]==-1,"full-rack commission spends exact price and keeps six mounts")
	_tap(KEY_Z,true)
	await _frames()
	check(b.guns[0].rank==1 and b.coins==2*b.price(kind) and b.offers[0]==kind,"Ctrl+Z restores commission, mount and price")

func _pause_focus() -> void:
	app.act("start")
	app.w.gear.modules[1]=1
	app.w.gear.modules[4]=1
	app.w.gear.modules[11]=1
	_tap(KEY_ESCAPE)
	await _frames()
	check(app.ui.pause,"Escape pauses combat")
	_tap(KEY_TAB)
	await _frames()
	_tap(KEY_TAB)
	await _frames()
	print("PAUSE focus=",app.ui.keyboard," selected_frames=",(app.ui as TraceDisplay).gold_modules)
	check(app.ui.keyboard=="review4" and (app.ui as TraceDisplay).gold_modules==1,"pause shows only one active module frame")
	_tap(KEY_ESCAPE)
	await _frames()
	check(not app.ui.pause,"Escape resumes combat")

func _camera() -> void:
	var field := app.field
	var w := app.w
	w.enemies.clear()
	var crow := w.summon(E.FINAL,Vector3.ZERO)
	crow.age = 2.0
	field.effects.shake = 0
	var safe := Rect2(Vector2.ZERO,root.get_visible_rect().size)
	var min_y := INF
	var count := 0
	var outside := 0
	var overlap := 0
	var zooms: Array[float] = [field.CLOSE_VIEW,field.DEFAULT_VIEW,field.OLD_PANORAMA,field.FAR_VIEW]
	for tick in 25:
		zooms.append(field.CLOSE_VIEW+1.1*(tick+1))
	for view in zooms:
		field.view = view
		for x: float in [-W.LIMIT.x,-20.0,-9.0,0.0,9.0,20.0,W.LIMIT.x]:
			for z: float in [-W.LIMIT.z,-12.0,0.0,12.0,W.LIMIT.z]:
				for direction in 8:
					w.player = Vector3(x,0,z)
					crow.p = (w.player+Vector3.BACK.rotated(Vector3.UP,direction*PI/4)*11).clamp(-W.LIMIT,W.LIMIT)
					field.camera.size = view
					field.actor.position = w.player
					field.focus = w.player
					field._camera(3.0)
					app.ui.lion_offset = 0.0
					app.ui.tray_offset = 0.0
					app.ui._avoid_player(3.0)
					var head := field.camera.unproject_position(field.panda.eyes.global_position)
					var feet := field.camera.unproject_position(w.player)
					min_y = minf(min_y,head.y)
					count += 1
					if not safe.has_point(head) or not safe.has_point(feet):
						outside += 1
					var hud := [Rect2(26,20,435,115),Rect2(798,14,324,97),Rect2(1662,28,231,68),
							Rect2(740+roundf(app.ui.lion_offset),128,467,50),
							Rect2(645+roundf(app.ui.tray_offset),957,630,100)]
					for box: Rect2 in hud:
						if box.has_point(head) or box.has_point(feet):
							overlap += 1
							if overlap<=3:
								print("HUD overlap ",view," player=",w.player," boss=",crow.p," head=",head," feet=",feet," box=",box)
	print("CAMERA positions=",count," outside=",outside," HUD_overlap=",overlap," min_head_y=",min_y," viewport=",safe)
	check(outside==0,"eyes and feet remain inside the viewport under boss pull")
	check(overlap==0,"eyes and feet avoid core HUD under settled boss pull")
	field.view = field.DEFAULT_VIEW

func _finale() -> void:
	app.act("start")
	var field := app.field
	var w := app.w
	w.wave = 14
	w.start_wave()
	w.timer = 99.0
	w.enemies.clear()
	w.gear.modules[1] = 100000
	w.gear.hp = 99
	w.gear.max_hp = 99
	field.attach(w)
	var phases := {}
	var events := {}
	var casts := {}
	var observed_fall := false
	var last_tier := -1
	var committed := true
	w.fx.connect(func(key,_a,_b,_value): events[key]=1+int(events.get(key,0)))
	for tick in 1400:
		app.advance(DT,Vector3.ZERO)
		field.update(0.0 if app.hit_stop>0 else DT)
		if w.boss:
			var tier := w.boss.tier
			phases[tier] = true
			last_tier = tier
			if w.boss.state==W.Act.WIND and w.boss.wind>0.0:
				casts[tier] = w.boss.attack
				committed = committed and field.markers.has(w.boss) and field.markers[w.boss].parts.size()==w.boss.zones.size()
		if field.fall:
			observed_fall = true
		if w.phase!=W.Phase.FIGHT:
			break
	print("ECLIPSE tiers=",phases.keys()," casts=",casts," fall=",observed_fall," final_clock=",w.final_clock)
	check(phases.keys()==[0,1,2] and last_tier==2 and events.get("phase",0)==2,"damage gates survive an oversized hit")
	check(committed and casts.size()==3 and casts.get(2,-1)==E.Art.FEATHER and events.has("zap"),"each committed cast creates matching warning meshes and the final volley fires")
	check(w.phase==W.Phase.CLEARED and observed_fall and not field.fall and w.orbs.is_empty() and field.markers.is_empty(),"death performance finishes and clears projectiles and markers")
	await _frames()
	_tap(KEY_ESCAPE)
	await _frames()
	check(app.ui.menu and field.market.dusk==0.0 and field.market.corona==0.0 and app.sound.theme=="market","title resets eclipse light and music")

func _reuse() -> void:
	var field := app.field
	var valid := true
	var counts := []
	for cycle in 5:
		app.act("start")
		var w := app.w
		w.enemies.clear()
		for i in 120:
			var e := w.summon(0,Vector3(i%16,0,i/16))
			e.frozen = 0.6
			e.guard = 0.5
			e.flash = 0.9
		field.attach(w)
		for e in w.enemies:
			e.hp = 0
		w.enemies.clear()
		w.elapsed += DT
		field.update(DT)
		valid = valid and field.units.is_empty() and field.reserve[0].size()<=8
		for spare in field.reserve[0]:
			valid = valid and not spare.visible and spare._surface==Vector4.ZERO
		for i in 96:
			field.effects.emit("break",Vector3.ZERO,Vector3.RIGHT,0)
			field.effects.emit("round",Vector3.ZERO,Vector3.RIGHT,0)
		app.act("home")
		await _frames()
		var fx := field.effects
		valid = valid and fx.pulses.is_empty() and fx.particles.is_empty()
		valid = valid and fx.spare_particles.size()<=fx.FULL_DEBRIS and fx.spare_pulses.size()<=fx.MAX_PULSES
		counts.append(get_node_count())
	print("REUSE nodes_by_cycle=",counts," reserve=",field.reserve[0].size()," spares=",field.effects.spare_particles.size(),"/",field.effects.spare_pulses.size())
	check(valid and counts[1]==counts[-1],"foe, pulse and debris reuse is bounded across five forced reopens")

func _overtime() -> void:
	app.act("start")
	var w := app.w
	w.wave = 2
	w.start_wave()
	w.enemies.clear()
	w.time = W.DURATION[w.wave]+0.1
	w.gear.needed = 99999
	var lion := w.summon(3,w.player+Vector3.RIGHT*5)
	lion.age = 3
	lion.hp = 0.5
	var gun := w.gear.guns[0]
	gun.charge = 1.0
	gun.cooldown = 0.0
	gun.aim = gun.pos.direction_to(lion.center())
	app.field.attach(w)
	app.advance(DT,Vector3.ZERO)
	await _frames()
	check(w.phase==W.Phase.SHOP and w.boss==null,"overtime elite kill opens the shop")
	if w.phase!=W.Phase.SHOP:
		return
	_tap(KEY_ENTER)
	await _frames()
	for i in 8:
		app.advance(DT,Vector3.RIGHT)
	print("OVERTIME wave=",w.wave+1," time=",w.time," hold=",app.hit_stop," slow=",app.slow)
	check(w.wave==3 and is_equal_approx(w.time,DT*8),"new wave starts at full speed after overtime elite defeat")

func _run() -> void:
	if "--replay" not in OS.get_cmdline_user_args() or DisplayServer.get_name()!="headless":
		quit(2)
		return
	app = Host.new()
	app.ui.free()
	app.ui = TraceDisplay.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.replay = null
	app.ui.demo = false
	app.rng.seed = 41037
	await _frames()
	await _home_after_defeat()
	await _shop()
	await _pause_focus()
	await _overtime()
	_camera()
	await _finale()
	await _reuse()
	print("AUDIT passed=",passed," failures=",failures)
	quit(0 if failures.is_empty() else 1)
