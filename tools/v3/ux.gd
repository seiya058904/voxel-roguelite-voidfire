extends "../v2/book.gd"
## Drive the production Control with independent screen contacts. Layout-only
## fixtures are separate from the optional full campaign (--campaign).
const B := World.Build
const Pilot := preload("res://battle/pilot.gd")
class TouchApp extends Sample:
	func _load_preferences() -> bool:
		return false

var contacts := 0
var targets := 0
var shortest := INF

func point(action: String,n := 0) -> Vector2:
	for z in app.ui.zones:
		if z.action==action and z.n==n:
			return z.bounds.get_center()
	check(false,"no control %s %d" % [action,n])
	return Vector2.ZERO

func screen(id: int,p: Vector2,pressed: bool,canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = p
	event.pressed = pressed
	event.canceled = canceled
	root.push_input(event,true)
	contacts += 1

func drag(id: int,p: Vector2,delta := Vector2.ZERO) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = p
	event.relative = delta
	root.push_input(event,true)

func press(action: String,n := 0,id := 7) -> void:
	var p := point(action,n)
	screen(id,p,true)
	screen(id,p,false)
	await _frame(2)

func layout(label: String,frames := 4) -> void:
	if "--touch-shots" in args:
		await shot("touch-"+label,frames)
	else:
		await _frame(2)
	var u := app.ui
	check(not u.zones.is_empty(),label+" interactive")
	for i in u.zones.size():
		var z := u.zones[i]
		var r: Rect2 = z.bounds
		var length := minf(r.size.x,r.size.y)
		shortest = minf(shortest,length)
		targets += 1
		check(u.VIEW.encloses(r) and length>=96,label+" small or clipped "+z.key+str(r))
		for j in i:
			check(not r.intersects(u.zones[j].bounds),label+" overlap "+u.zones[j].key+" "+z.key)

func browse() -> void:
	var u := app.ui
	var rng_before := app.rng.state
	await layout("title",27)
	var p := point("start")
	screen(8,p,true)
	screen(8,p,false,true)
	check(u.menu,"canceled start")
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.device = InputEvent.DEVICE_ID_EMULATION
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = p
		mouse.pressed = down
		root.push_input(mouse,true)
	check(u.menu,"emulated mouse cannot repeat a touch")
	await press("atlas")
	await layout("atlas",28)
	await press("station",4)
	check(u.station==4 and not u.modal(),"route by touch")
	await press("atlas")
	await press("station",0)
	await press("start_gun",2)
	check(u.starting==2,"select starter")
	await press("start_gun",0)
	await press("library")
	await layout("codex",10)
	await press("grade",2)
	await press("related")
	check(u.category==1 and u.subject==B.Chip.SPLIT and u.leaf==2,"gun opens matching chip on its page")
	await press("related",1)
	check(u.category==0 and u.subject==B.Gun.TWIN,"chip opens matching gun")
	p = u.TOUCH_GLASS.get_center()
	screen(42,p,true)
	drag(42,p+Vector2(84,-19),Vector2(84,-19))
	screen(42,p,false)
	check(not u.booth.touch and u.booth.turn>0.4,"swivel the model")
	await press("reset_angle")
	check(is_zero_approx(u.booth.turn) and is_zero_approx(u.booth.pitch),"reset the model")
	await press("shelf",1)
	await press("page",1)
	await press("page",1)
	await press("page",1)
	await press("specimen",B.Chip.COALS)
	await layout("partners",10)
	await press("specimen",B.Chip.SNOW)
	await press("related",2)
	check(u.subject==B.Gun.HOOK and u.grade==2 and u.leaf==1,"rank-limited link")
	await press("related",u._partners().find(Vector2i(1,B.Chip.SHATTER)))
	await press("related",3)
	check(u.subject==B.Chip.LION,"ice interactions also work with frost on taking damage")
	await press("related",1)
	await press("related",2)
	check(u.subject==B.Gun.HOOK and u.grade==2,"ice damage bonus opens third-rank hook")
	await press("grade",1)
	check(not u._partners().has(Vector2i(1,B.Chip.SHATTER)),"second-rank hook has no frost")
	await press("shelf",4)
	await press("grade",2)
	await layout("guardian",10)
	await press("return")
	check(not u.modal() and app.rng.state==rng_before,"browse without consuming a seed")

func controls() -> void:
	var u := app.ui
	await press("start")
	check(not u.menu and app.w.phase==World.Phase.FIGHT,"start battle")
	var a := Vector2(365,750)
	screen(25,a,true)
	drag(25,a+Vector2(5,4))
	check(app._direction().is_zero_approx(),"ignore drift")
	drag(25,a+Vector2(300,0))
	check(app._direction()==Vector3.RIGHT and u.stick_origin.x>a.x,"follow an extended thumb")
	var view := app.field.view
	await press("zoom")
	check(app.field.view!=view and u.stick==Vector2.RIGHT and u.finger==25,"zoom while steering")
	drag(25,u.stick_origin-Vector2(80,0))
	check(u.stick.x<0 and u.stick.x> -1,"recover analog speed on reversal")
	await layout("fight",8)
	await press("pause")
	check(u.pause and u.finger<0 and u.stick==Vector2.ZERO,"pause cancels steering")
	screen(25,point("pause"),false)
	check(u.pause,"previous release cannot resume")
	await layout("pause",9)
	await press("retry")
	check(u.pause,"first tap does not discard run")
	await press("quality")
	check(u.soft,"toggle quality")
	await press("quality")
	await press("pause")
	screen(1,a,true)
	drag(1,a+Vector2(90,0))
	screen(1,a,false,true)
	check(u.finger<0 and u.stick==Vector2.ZERO,"canceled stick")
	screen(3,a,true)
	var p := point("zoom")
	screen(5,p,true)
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frame(2)
	check(u.pause and u.finger<0 and u.pad_finger<0 and u.pressed_key.is_empty(),"blur cancels both contacts")
	await press("home")
	check(not u.menu,"home requires confirmation")
	await press("home")
	check(u.menu,"confirm home")

func framing() -> void:
	await press("start")
	var field := app.field
	var w := app.w
	var view_before := field.view
	var covered := 0
	var count := 0
	for view in [field.CLOSE_VIEW,field.DEFAULT_VIEW,field.FAR_VIEW]:
		field.view = view
		for i in range(-5,6):
			for j in range(-5,6):
				w.player = World.LIMIT*Vector3(i*0.2,0,j*0.2)
				field.actor.position = w.player
				field.focus = w.player
				field._camera(3.0)
				var feet := field.camera.unproject_position(w.player)
				var eyes := field.camera.unproject_position(field.panda.eyes.global_position)
				for zone in app.ui.zones:
					if zone.bounds.has_point(feet) or zone.bounds.has_point(eyes):
						covered += 1
				count += 1
	print("TOUCH CAMERA positions=",count," control_overlap=",covered)
	check(covered==0,"touch controls keep eyes and feet clear")
	field.view = view_before
	app.act("home")
	await _frame(2)

func key_now(key: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.pressed = down
		event.keycode = key
		event.physical_keycode = key
		root.push_input(event,true)

func stacked_choices() -> void:
	await press("start")
	var w := app.w
	var b := w.gear
	b.coins = 200
	b.xp = 20
	w.ending = true
	w.resume()
	await _frame(2)
	key_now(KEY_1)
	key_now(KEY_2)
	check(w.phase==World.Phase.CHOICE and b.level==2,"one choice before redraw")
	await _frame(2)
	key_now(KEY_2)
	key_now(KEY_ENTER)
	check(w.phase==World.Phase.SHOP and b.level==3,"cannot skip opening shop")
	await _frame(2)
	if w.phase==World.Phase.SHOP:
		var coins := b.coins
		var p := point("buy")
		screen(11,p,true)
		app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		screen(11,p,false)
		check(b.coins==coins and app.ui.pad_finger<0,"release after blur cannot buy")
	app.act("home")
	await _frame(2)

func commerce() -> void:
	var u := app.ui
	await press("start")
	var w := app.w
	var b := w.gear
	screen(9,Vector2(436,696),true)
	b.xp = b.needed
	w.resume()
	b.choices.assign([B.Chip.SPLIT,B.Chip.ARMOR,B.Chip.HEART])
	await layout("choice",34)
	screen(9,point("choice",1),false)
	check(w.phase==World.Phase.CHOICE,"a movement gesture cannot buy an upgrade")
	var p := point("choice",1)
	screen(7,p,true)
	drag(7,point("choice",2))
	screen(7,p,false)
	check(w.phase==World.Phase.CHOICE,"drag-out and back cancels")
	await press("choice")
	check(b.modules[B.Chip.SPLIT]==1 and w.phase==World.Phase.FIGHT,"choose matching module")
	w.enemies.clear()
	w.time = World.DURATION[0]
	app.advance(1.0/60.0,Vector3.ZERO)
	b.coins = 224
	b.offers.assign([B.Gun.WHEEL,B.Gun.RAIL,B.Gun.ROCKET,B.WEAPONS.size()+B.Chip.SWALLOW])
	await layout("shop",34)
	await press("inspect",0)
	check(u.preview_slot==1 and b.guns.size()==1 and b.coins==224,"inspect without buying")
	await layout("preview")
	await press("lock",2)
	check(b.locked[2],"lock and inspect targets do not overlap")
	await press("buy")
	check(b.guns.size()==2 and u.inspecting<0,"buy one copy")
	await press("slot",1)
	await layout("merge")
	await press("merge",1)
	check(b.guns[0].rank==1 and b.guns.size()==1,"merge on touch")
	await press("undo")
	check(b.guns.size()==2 and b.locked[2],"undo preserves lock")
	await press("buy",1)
	await press("slot",2)
	await press("sell",2)
	check(b.guns.size()==2,"sell a spare")
	await press("undo")
	await press("slot",0)
	await press("merge",0)
	await press("slot",0)
	check(not b.severed_by_sale(0).is_empty(),"last matching gun previews a disabled upgrade")
	await layout("sale")
	await press("sell",0)
	check(not b.weapon_requirement(B.Chip.SPLIT).is_empty(),"selling the only cannon disables split")
	await press("undo")
	check(b.weapon_requirement(B.Chip.SPLIT).is_empty(),"undo reactivates split")
	for kind in [B.Gun.FAN,B.Gun.LASER,B.Gun.FROST,B.Gun.THUNDER]:
		b.guns.append(B.Mount.new(kind))
	b.offers[0] = B.Gun.WHEEL
	await _frame(2)
	await press("sample",0)
	check(u.preview_slot==0,"preview rank III commission in place")
	var balance := b.coins
	await layout("fuse")
	await press("fuse",0)
	check(b.guns.size()==B.CAPACITY and b.guns[0].rank==B.MAX_RANK and b.coins==balance-2*b.price(B.Gun.WHEEL),"full-rack rank III")
	await press("undo")
	check(b.guns[0].rank==1 and b.coins==balance,"reverse rank III")
	p = point("refresh")
	var before := b.coins
	var cost := b.reroll_cost
	for i in 2:
		screen(2,p,true)
		screen(2,p,false)
	check(b.coins==before-cost and b.locked[2] and b.offers[2]==B.Gun.ROCKET,"one reroll before redraw")
	await _frame(3)
	await press("next")
	check(w.wave==1 and w.phase==World.Phase.FIGHT,"shop to next wave")
	b.modules.fill(1)
	await press("pause")
	await press("details",1)
	await layout("modules")
	await press("weapon")
	check(u.weapon_detail==0,"inspect a mount on pause")
	await press("review",B.Chip.SPLIT)
	check(u.weapon_detail<0 and u.part_detail==B.Chip.SPLIT,"inspect a module")
	await press("details",1)
	check(u.detail_page==2 and u.part_detail<0,"last page clears stale module")
	await press("pause")
	for i in B.WEAPONS.size():
		b.record_damage(i,1000.0/(i+1))
	w.station = World.Stations.Site.POLAR
	w.wave = World.DURATION.size()-1
	w.last_hit = World.Encounter.Kind.ORCA
	w.set_phase(World.Phase.LOST)
	await layout("defeat",36)
	await press("ledger",1)
	check(u.result_page==1,"inspect second damage page")
	w.set_phase(World.Phase.CLEARED)
	await layout("clear",36)
	await press("home")
	check(u.menu,"end to home")

func campaign() -> void:
	# Fixed 60 Hz game ticks; feed analog input at 20 Hz. Rendering is
	# deliberately decoupled, so this says nothing about phone frame rate.
	app.rng.seed = 41037
	await press("start")
	var u := app.ui
	var w := app.w
	var shops := 0
	var upgrades := 0
	var ticks := 0
	while not rc and w.phase not in [World.Phase.LOST,World.Phase.CLEARED]:
		if w.phase==World.Phase.FIGHT:
			if u.finger<0:
				screen(24,Vector2(352,746),true)
			if ticks%3==0:
				var d := Pilot.steer(w)
				drag(24,u.stick_origin+Vector2(d.x,d.z)*u.STICK_RADIUS)
			app._physics_process(1.0/60)
			ticks += 1
			if ticks%10==0 or w.phase!=World.Phase.FIGHT:
				await _frame(2 if w.phase!=World.Phase.FIGHT else 1)
		elif w.phase==World.Phase.CHOICE:
			await press("choice",Pilot.choice(w.gear))
			upgrades += 1
		elif w.phase==World.Phase.SHOP:
			var action := Pilot.purchase(w.gear)
			if action[0]=="merge":
				await press("slot",action[1])
			if action[0]=="next": shops += 1
			await press(action[0],action[1])
	check(w.phase==World.Phase.CLEARED and shops==14 and upgrades>0,"complete a touch-controlled campaign")
	print("TOUCH ROUTE seed=",w.seed_value," ticks=",ticks," shops=",shops," upgrades=",upgrades," wave=",w.wave+1," hp=",w.gear.hp," kills=",w.gear.kills)

func _run() -> void:
	app = TouchApp.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.ui.touch_mode = true
	app.rng.seed = 41037
	await browse()
	await controls()
	await framing()
	await stacked_choices()
	await commerce()
	if "--campaign" in args and not rc:
		await campaign()
	print("TOUCH ", "PASS" if not rc else "FAIL", " contacts=",contacts, " targets=",targets, " shortest=",shortest)
	quit(rc)
