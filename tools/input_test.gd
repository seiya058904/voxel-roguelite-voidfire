extends SceneTree

# Exercise the real entry scene and UI tree exclusively via InputEvent.
# Legacy runner uses a sandbox copy. The v2 runner redirects APPDATA to a
# dedicated directory below output/v2, verified before entering the scene.
# Two named shop-only fixtures run on temporary builds. Neither stock nor
# currency from those builds can carry into the live campaign or its retry.
const Pilot := preload("res://battle/pilot.gd")
const Build := preload("res://battle/build.gd")
const World := preload("res://battle/world.gd")
const Stage := preload("res://battle/stage.gd")
var app
var passed := 0
var failures: Array[String] = []
var moving := []
var choices := 0
var cursor := Vector2.ZERO

func _initialize() -> void:
	call_deferred("_run")

func _frames(n := 2) -> void:
	for frame in n:
		await process_frame

func _check(ok: bool, what: String) -> bool:
	if ok:
		passed += 1
		print("OK ", what)
	else:
		failures.append(what)
		print("FAILED ", what)
	return ok

func _finish() -> void:
	print("INPUT ", "PASS" if failures.is_empty() else "FAIL", " passed=",passed, " failures=", failures)
	quit(0 if failures.is_empty() else 1)

func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _key(code: Key, down: bool, ctrl := false, shift := false) -> void:
	var e := InputEventKey.new()
	e.pressed = down
	e.keycode = code
	e.physical_keycode = code
	e.ctrl_pressed = ctrl
	e.shift_pressed = shift
	_send(e)

func _tap(code: Key, n := 1) -> void:
	_key(code,true)
	await _frames(n)
	_key(code,false)
	await _frames()

func _undo_keys() -> void:
	_key(KEY_CTRL,true,true)
	_key(KEY_Z,true,true)
	await _frames(1)
	_key(KEY_Z,false,true)
	_key(KEY_CTRL,false)
	await _frames()

func _backtab() -> void:
	_key(KEY_SHIFT,true,false,true)
	_key(KEY_TAB,true,false,true)
	await _frames(1)
	_key(KEY_TAB,false,false,true)
	_key(KEY_SHIFT,false)
	await _frames()

func _mouse(p: Vector2, down: bool, button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.position = p
	e.global_position = p
	e.button_index = button
	if down and button==MOUSE_BUTTON_LEFT:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	if down and button==MOUSE_BUTTON_RIGHT:
		e.button_mask = MOUSE_BUTTON_MASK_RIGHT
	e.pressed = down
	_send(e)

func _motion(point: Vector2, drag_from := Vector2.INF) -> void:
	var xform := root.get_final_transform()
	var e := InputEventMouseMotion.new()
	e.position = xform*point
	e.global_position = e.position
	e.relative = e.position-xform*cursor
	cursor = point
	if drag_from!=Vector2.INF:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	_send(e)

func _click(point: Vector2, button := MOUSE_BUTTON_LEFT, release := Vector2.INF) -> void:
	var xform := root.get_final_transform()
	var p := xform*point
	_motion(point)
	await _frames(1)
	_mouse(p,true,button)
	await _frames(1)
	if release!=Vector2.INF:
		_motion(release,point)
		await _frames(1)
	_mouse(p if release == Vector2.INF else xform*release,false,button)
	await _frames()

func _center(action: String, n := 0) -> Vector2:
	for zone in app.ui.zones:
		if zone.action==action and zone.n==n:
			return zone.bounds.get_center()
	_check(false, "missing live control %s [%d]" % [action,n])
	return Vector2(2,2)

func _press(action: String, n := 0) -> void:
	await _click(_center(action,n))

func _active(action: String) -> bool:
	return app.ui.zones.any(func(z): return z.action==action)

func _focus_is(action: String, n := 0) -> bool:
	return app.ui.keyboard==action+str(n) and app.ui.mouse_key==app.ui.keyboard

func _focus_menu() -> void:
	await _backtab()
	print("REVERSE FIRST focused=",app.ui.keyboard," last=",app.ui.zones[-1].key)
	_check(app.ui.keyboard==app.ui.zones[-1].key,"Shift+Tab from no focus selects last control")
	_motion(Vector2(290,662))
	await _frames()
	_check(app.ui.keyboard.is_empty(),"mouse motion alone clears keyboard focus")
	await _tap(KEY_TAB)
	_check(_focus_is("start_gun",0),"Tab focuses first gun without selecting it")
	await _tap(KEY_RIGHT)
	_check(_focus_is("start_gun",1) and app.ui.starting==0,"right arrow previews railgun")
	await _tap(KEY_RIGHT)
	await _backtab()
	_check(_focus_is("start_gun",1),"Shift+Tab reverses focus")
	if _focus_is("start_gun",1):
		await _tap(KEY_ENTER)
	_check(app.ui.menu and app.ui.starting==1 and app.ui.keyboard.is_empty(),
			"Enter confirms focused railgun without starting combat")
	await _tap(KEY_TAB)
	_motion(Vector2(579,653))
	await _frames()
	print("POINTER TAKEOVER key=",app.ui.mouse_key," pointer=",app.ui.pointer)
	_check(app.ui.keyboard.is_empty() and app.ui.mouse_key=="start_gun2",
			"moving over missile art transfers the highlight from keyboard to mouse")
	await _tap(KEY_TAB)
	_motion(Vector2(580,653))
	await _frames()
	_check(app.ui.mouse_key=="start_gun2" and app.ui.pointer.distance_to(Vector2(580,653))<0.1,
			"one-pixel motion takes over at the event position")
	await _click(Vector2(579,653))
	_check(app.ui.menu and app.ui.starting==2 and app.ui.keyboard.is_empty(),
			"mouse confirms the illustrated missile after keyboard navigation")

func _focus_pause() -> void:
	var view: float = app.field.view
	await _tap(KEY_TAB)
	_check(_focus_is("pause") and app.field.view==view,"paused Tab focuses Resume without zooming")
	await _tap(KEY_DOWN)
	_check(_focus_is("mute"),"down arrow moves pause focus to audio")
	await _tap(KEY_UP)
	_check(_focus_is("pause"),"up arrow returns to Resume")

func _keyboard_buy(slot: int) -> void:
	for attempt in app.ui.zones.size():
		await _tap(KEY_TAB)
		if _focus_is("buy",slot):
			break
	if not _check(_focus_is("buy",slot),"Tab reaches the advertised shop purchase"):
		await _buy(slot)
		return
	_check(app.ui.preview_slot==app.w.gear.guns.size(),"purchase previews the first empty slot")
	await _capture("preview")
	await _tap(KEY_ENTER)
	print("AFTER PURCHASE focused=",app.ui.keyboard," live=",app.ui.zones.map(func(z): return z.key))
	_check(_focus_is("slot",app.w.gear.guns.size()-1),
			"keyboard purchase transfers focus to the new mount")

func _capture(label: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var pixels := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("user://input-%s.png" % label)
	if pixels.save_png(path)!=OK:
		_check(false, "screenshot "+label)

func _move(keys: Array) -> void:
	for code in moving:
		if code not in keys:
			_key(code,false)
	for code in keys:
		if code not in moving:
			_key(code,true)
	moving = keys

func _steer(w: World) -> Array:
	var direction := Pilot.steer(w)
	var keys := []
	if absf(direction.x)>0.39:
		keys.append(KEY_D if direction.x>0 else KEY_A)
	if absf(direction.z)>0.39:
		keys.append(KEY_S if direction.z>0 else KEY_W)
	return keys

func _upgrade() -> void:
	var gear = app.w.gear
	await _frames(2)
	var level: int = gear.level
	var options: Array = gear.choices.duplicate()
	var count := 0
	for id in Build.MODS.size():
		count += int(gear.allowed(id))
	if not _check(options.size()==mini(3,count) and count>0 and app.ui.zones.filter(func(z): return z.action=="choice").size()==options.size(),"upgrade count at level %d" % level):
		return
	if choices==0:
		await _capture("upgrade")
		await _tap(KEY_ENTER)
		_check(app.w.phase==World.Phase.CHOICE and gear.level==level, "Enter does not skip mandatory choice")
	var pick := Pilot.choice(gear)
	var before: int = gear.modules[options[pick]]
	# Probe the artwork independently of the hit box. On the 1080p canvas the
	# panel spans y=248..799, lifts 12 px, and the numbered badge ends at 829.
	var body := Vector2(_center("choice",pick).x,523.5)
	var method := "keyboard"
	match choices:
		0:
			await _click(body,MOUSE_BUTTON_LEFT,Vector2(body.x,855))
			if not _check(app.w.phase==World.Phase.CHOICE and gear.level==level and gear.choices==options
					and app.ui.pressed_key.is_empty(),"drag off upgrade card and release cancels the choice"):
				return
			method = "card center"
			await _click(body)
		1:
			method = "number badge center"
			await _click(Vector2(body.x,801))
		2:
			method = "raised hover edge"
			_motion(body)
			await _frames(8)
			_check(app.ui.mouse_key=="choice"+str(pick) and app.ui.focus_time>0.9,
					"hover raises the intended card before testing its top edge")
			await _click(Vector2(body.x,241))
		4:
			method = "number badge lower edge"
			_motion(Vector2(body.x,855))
			await _frames(8)
			await _click(Vector2(body.x,823))
		5:
			method = "Tab, arrows and Enter"
			var view: float = app.field.view
			await _tap(KEY_TAB)
			await _tap(KEY_RIGHT)
			if pick!=1:
				await _tap(KEY_LEFT if pick==0 else KEY_RIGHT)
			_check(_focus_is("choice",pick) and app.field.view==view,
					"arrow keys preview upgrade without zooming the battle")
			await _tap(KEY_ENTER)
		_:
			if choices%2==0:
				method = "mouse"
				await _press("choice",pick)
			else:
				await _tap(KEY_1+pick)
	var worked := _check(gear.level==level+1 and gear.modules[options[pick]]==before+1,
			"%s upgrade %d" % [method,pick+1])
	if choices==0 and worked and app.w.phase==World.Phase.FIGHT:
		_check(app.ui.module_badge==options[pick] and app.ui.badge_time>0,
				"equipped badge displays the chosen module during combat")
		await _capture("equipped")
	if not worked and gear.level==level and app.w.phase==World.Phase.CHOICE:
		# Preserve the failure and still cover subsequent controls and waves.
		await _tap(KEY_1+pick)
	choices += 1

func _wave(stand_still := false) -> void:
	var w: World = app.w
	var captured := false
	for frame in 60*90:
		if app.ui.pause:
			_check(false,"window focus lost during wave")
			break
		if w.phase==World.Phase.CHOICE:
			_move([])
			await _upgrade()
			if w.phase==World.Phase.CHOICE and not failures.is_empty() and failures[-1].begins_with("upgrade count"):
				break
		elif w.phase==World.Phase.FIGHT:
			_move([] if stand_still else _steer(w))
			await _frames(1)
			if not captured and w.time>14 and w.phase==World.Phase.FIGHT:
				captured = true
				await _capture("wave-%d" % (w.wave+1) if not stand_still else "stationary")
		else:
			break
	_move([])
	await _frames()
	print("WAVE seed=",w.seed_value," wave=",w.wave+1," phase=",World.Phase.keys()[w.phase]," time=",snappedf(w.time,0.01)," hp=",w.gear.hp," kills=",w.gear.kills," coins=",w.gear.coins," guns=",w.gear.guns.size()," level=",w.gear.level)

func _lock(i: int) -> void:
	await _press("lock",i)

func _buy(i: int) -> void:
	await _press("buy",i)

func _fixture(wallet: int) -> Build:
	var b := Build.new(41037)
	b.open_shop()
	b.coins = wallet
	app.w.gear = b
	app.ui.changed()
	print("FIXTURE shop=",app.w.wave+1," wallet=",wallet," temporary build; no combat")
	await _frames()
	return b

func _restore(real: Build) -> void:
	app.w.gear = real
	app.ui.changed()
	await _frames()
	print("RESTORED live build coins=",real.coins," guns=",real.guns.size()," shelf=",real.offers)

func _cancel_purchase(key: Key) -> void:
	var b: Build = app.w.gear
	var before := b.coins
	var debit := b.reroll_cost if key==KEY_R else 0
	var old := b.offers[0]
	var point := _center("buy",0)
	var pixel := root.get_final_transform()*point
	_motion(point)
	await _frames()
	_mouse(pixel,true,MOUSE_BUTTON_LEFT)
	await _frames()
	_check(app.ui.pressed_key=="buy0","mouse-down registers the original offer")
	await _tap(key)
	await _frames(25)
	_mouse(pixel,false,MOUSE_BUTTON_LEFT)
	await _frames()
	_check(b.coins==before-debit and b.guns.size()==1 and b.offers[0]>=0
			and (old!=b.offers[0])==(key==KEY_R) and app.ui.pressed_key.is_empty(),
			"release after %s cancels held purchase"%("reroll" if key==KEY_R else "Escape"))

func _shop() -> void:
	var b := await _fixture(180)
	var initial: Array = b.offers.duplicate()
	var coins: int = b.coins
	var refresh := _center("refresh")
	for slot in 4:
		await _lock(slot)
	_check(not b.locked.has(false),"lock all four offers")
	await _click(refresh)
	_check(initial==b.offers and b.coins==coins,"all locked prevents refresh billing")
	await _tap(KEY_R)
	_check(initial==b.offers and b.coins==coins and b.reroll_cost==3,
			"R cannot charge for locked stock")
	await _lock(2)
	await _capture("one-unlocked")
	await _click(refresh)
	print("SINGLE FREE SLOT before=",initial," after=",b.offers," charged=",coins-b.coins)
	_check(_active("refresh") and b.offers[2] not in initial and b.coins==coins-3 and
			b.offers[0]==initial[0] and b.offers[1]==initial[1] and b.offers[3]==initial[3],
			"one unlocked gun draws from the larger pool, charging only for a real change")
	await _lock(1)
	var prior := b.offers.duplicate()
	coins = b.coins
	await _click(refresh)
	_check(b.coins==coins-5 and b.offers[1] not in prior and b.offers[2] not in prior
			and b.offers[1]!=b.offers[2],"two unlocked guns change without duplicating visible stock")
	await _lock(3)
	var price: int = b.reroll_cost
	coins = b.coins
	await _tap(KEY_R)
	_check(b.locked[0] and b.offers[0]==initial[0] and b.offers[3]!=initial[3] and b.coins==coins-price
			and b.reroll_cost==price+2 and app.ui.last_change==-price,
			"R changes module, preserves locked item and reports the correct price")
	await _lock(0)
	_check(not b.locked.has(true),"unlock clicked item")
	await _cancel_purchase(KEY_ESCAPE)
	await _cancel_purchase(KEY_R)
	# Known stock isolates keyboard follow-up from shop RNG.
	b.offers.assign([0,1,2,Build.WEAPONS.size()+3])
	await _frames(28)
	var duplicate: int = b.offers.find(0)
	var sold_out := _center("buy",duplicate)
	coins = b.coins
	await _keyboard_buy(duplicate)
	if not _check(b.guns.size()==2 and b.offers[duplicate]==-1 and b.coins==coins-23,"buy duplicate machinegun"):
		return
	_check(app.ui.last_change==-23 and app.ui.stamps[duplicate]==0
			and app.ui.trails.any(func(m): return m.id==0 and not m.sale),
			"purchase shows the correct sold item, debit and transfer")
	await _capture("purchase")
	await _tap(KEY_ENTER)
	_check(app.w.phase==World.Phase.SHOP and app.ui.selected==app.w.gear.guns.size()-1,
			"second Enter inspects the new mount and cannot leave shop")
	await _tap(KEY_ESCAPE)
	await _click(sold_out)
	_check(b.guns.size()==2 and b.coins==coins-23, "sold out slot cannot charge twice")
	await _click(Vector2(325,929))
	_check(app.ui.selected==1,"visible second weapon selects its slot")
	await _tap(KEY_TAB)
	await _click(Vector2(858,818),MOUSE_BUTTON_RIGHT)
	_check(app.ui.selected==-1 and app.ui.keyboard.is_empty() and b.guns.size()==2 and b.coins==coins-23,
			"right click deselects the gun and clears focus without a transaction")
	await _press("slot",1)
	_check(app.ui.selected==1,"click second equipped gun")
	await _tap(KEY_TAB)
	await _tap(KEY_ESCAPE)
	_check(app.w.phase==World.Phase.SHOP and app.ui.selected==-1 and app.ui.keyboard.is_empty()
			and not app.ui.pause and b.coins==coins-23 and b.guns.size()==2,
			"Escape clears shop selection without leaving or spending")
	if app.ui.selected==-1:
		await _press("slot",1)
	var sell := _center("sell",1)
	await _capture("merge")
	await _press("merge",1)
	_check(b.guns.size()==1 and b.guns[0].rank==1 and app.ui.selected==-1,"merge selected duplicate")
	_check(app.ui.last_change==0 and app.ui.trails.any(func(m): return m.id==0 and m.rank==1),
			"merge animation carries the resulting tier and no debit")
	await _capture("merged")
	await _press("slot",0)
	coins = b.coins
	await _click(sell)
	_check(b.guns.size()==1 and b.coins==coins, "last gun cannot be sold")
	var railgun: int = b.offers.find(1)
	await _buy(railgun)
	if _check(b.guns.size()==2 and b.guns[1].kind==1,"buy railgun"):
		await _press("slot",1)
		coins = b.coins
		await _capture("sell")
		await _press("sell",1)
		_check(b.guns.size()==1 and b.guns[0].kind==0 and b.coins==coins+14 and app.ui.selected==-1,"sell railgun for 14")
		_check(app.ui.last_change==14 and app.ui.trails.any(func(m): return m.sale and m.id==1),
				"sale animation and credit match the railgun refund")
		await _press("undo")
		_check(app.ui.trails.is_empty() and app.ui.last_change==-14,"undo clears sale animation and reverses credit")
		if _check(b.guns.size()==2 and b.guns[1].kind==1 and b.coins==coins and not _active("undo"),"undo sale without granting a second undo"):
			if app.ui.selected!=1:
				await _press("slot",1)
			await _press("sell",1)
	await _buy(b.offers.find(2))
	_check(b.guns.size()==2 and b.has_weapon(2),"missile purchase uses its original slot")
	var item := b.offers[Build.MOD_SLOT]
	var price_before := b.price(item)
	var hp := b.hp
	coins = b.coins
	await _buy(Build.MOD_SLOT)
	_check(b.hp==hp+3 and b.coins==coins-price_before and b.price(item)==price_before+Build.MOD_INCREMENT
			and app.ui.stamps[Build.MOD_SLOT]==item,"buy armor at quoted price, raise later module prices")
	await _undo_keys()
	_check(b.hp==hp and b.coins==coins and b.price(item)==price_before and b.offers[Build.MOD_SLOT]==item,
			"undo restores health, stock and the module price tier")

func _fill_shop() -> void:
	var b := await _fixture(380)
	# Cover every new gun through its real hover, purchase, stamp and undo paths.
	for gun in Build.WEAPONS:
		if gun<3:
			continue
		b.offers.assign([gun,0,1,Build.WEAPONS.size()+8])
		await _frames()
		var before := b.coins
		_motion(_center("buy",0))
		await _frames()
		var projected := b.volley(-1,gun)
		_check(app.ui.preview_slot==1 and app.ui.pointed==gun,"preview new gun %d in slot two"%gun)
		await _buy(0)
		_check(b.guns.size()==2 and b.guns[1].kind==gun and is_equal_approx(b.volley(),projected)
				and app.ui.stamps[0]==gun and b.coins==before-b.price(gun),"match preview after buying gun %d"%gun)
		if gun==6:
			_check(app.ui.zones.any(func(z): return z.key=="buy3"),"frost gun enables matching module")
		await _undo_keys()
		_check(b.guns.size()==1 and b.coins==before and b.offers[0]==gun
				and not app.ui.zones.any(func(z): return z.key=="buy3"),"undo new gun %d and revalidate conditional stock"%gun)
	b.offers.assign([3,4,5,Build.WEAPONS.size()+9])
	await _frames()
	for i in Build.GUN_SLOTS:
		await _buy(i)
	var price := b.reroll_cost
	var balance := b.coins
	await _press("refresh")
	_check(not b.offers.has(-1) and b.coins==balance-price and app.ui.stamps.count(-1)==4,
			"mouse refresh clears purchase stamps and replenishes sold slots")
	b.offers.assign([6,9,1,Build.WEAPONS.size()+9])
	await _frames()
	await _buy(0)
	await _buy(1)
	if not _check(b.guns.size()==Build.CAPACITY,"reach full inventory through purchases"):
		return
	_check(not app.ui.zones.any(func(z): return z.key=="buy2" or z.key=="fuse2"),
			"full rack rejects unmatched weapon")
	await _press("refresh")
	b.offers.assign([9,7,8,Build.WEAPONS.size()+9])
	await _frames()
	var target := b.match_base(9)
	var coins := b.coins
	_motion(_center("fuse",0))
	await _frames()
	_check(app.ui.preview_slot==target and target==5,"preview shows exact fusion target when full")
	var expected := b.volley(-1,9,target)
	await _capture("full")
	await _press("fuse",0)
	if _check(b.guns.size()==Build.CAPACITY and b.coins==coins-b.price(9) and b.offers[0]==-1
			and b.guns[target].rank==1 and is_equal_approx(b.volley(),expected),"buy and fuse moon blade at full capacity"):
		_check(app.ui.stamps[0]==9 and app.ui.last_change==-b.price(9)
				and app.ui.trails.is_empty()==(not app.ui.room_motion),
				"full fusion respects interface motion setting while preserving debit and stamp")
		await _undo_keys()
		_check(b.guns.size()==Build.CAPACITY and b.coins==coins and b.offers[0]==9 and b.guns[target].rank==0,
				"Ctrl+Z restores the full fusion")
		await _press("fuse",0)
		b.offers[0] = 9
		await _frames()
		var before_top := b.coins
		var price_top := 2*b.price(9)
		var top := b.volley(-1,9,target)
		await _lock(0)
		_motion(_center("fuse",0))
		await _frames()
		_check(b.locked[0] and b.offer_price(9)==price_top and app.ui.preview_slot==target,
				"locked rank III offer previews two base guns on the matching mount")
		await _capture("rank-three")
		await _press("fuse",0)
		_check(b.guns[target].rank==2 and b.coins==before_top-price_top and is_equal_approx(b.volley(),top)
				and not b.locked[0] and app.ui.banner.contains("Ⅲ"),"rank III preview matches debit, slot, feedback and damage")
		await _undo_keys()
		_check(b.guns[target].rank==1 and b.coins==before_top and b.locked[0] and b.offers[0]==9,
				"undo rank III restores lock, item, rank and entire payment")

func _live_shop() -> void:
	# The real campaign has no injected resources or wave skips.
	for i in 24:
		var cmd := Pilot.purchase(app.w.gear)
		if cmd[0]=="next":
			return
		if cmd[0]=="merge":
			await _press("slot",cmd[1])
		await _press(cmd[0],cmd[1])
		if not failures.is_empty():
			return
	_check(false,"live shop did not converge")

func _review() -> void:
	await _tap(KEY_ESCAPE)
	var installed := 0
	for count in app.w.gear.modules:
		installed += int(count>0)
	var widgets: Array = app.ui.zones.filter(func(z): return z.action=="review")
	if _check(app.ui.pause and installed>0 and widgets.size()==installed,"paused build shows installed modules"):
		var id: int = widgets[-1].n
		await _press("review",id)
		_check(app.ui.part_detail==id and app.w.gear.modules[id]>0,"click installed module to review it")
		await _capture("review")
	await _press("motion")
	_check(not app.ui.room_motion,"disable interface effects from pause")
	await _tap(KEY_ESCAPE)
	_check(not app.ui.pause and app.ui.part_detail==-1,"review clears when combat resumes")

func _run() -> void:
	var data_dir := ProjectSettings.globalize_path("user://").trim_suffix("/")
	var old := data_dir.get_file()=="Voidfire-InputReview-D" and OS.get_user_data_dir().get_file()=="Voidfire-InputReview-D"
	var output := ProjectSettings.globalize_path("res://../output/v2/").simplify_path().trim_suffix("/")+"/"
	var profile := OS.get_environment("APPDATA").replace("\\","/").simplify_path()
	var isolated := profile.begins_with(output) and profile.ends_with("/profile") and data_dir==profile+"/Voidfire" and OS.get_user_data_dir()==data_dir
	if not _check(isolated or old, "test profile isolated"):
		_finish()
		return
	var entry: String = ProjectSettings.get_setting("application/run/main_scene")
	if not _check(entry=="res://main.tscn" and change_scene_to_file(entry)==OK,"load game entry scene"):
		_finish()
		return
	await scene_changed
	await _frames(4)
	app = current_scene
	if not _check(app != null and app.get("ui") != null, "entry scene created its interface"):
		_finish()
		return
	print("Viewport ",root.get_visible_rect(), " final=", root.get_final_transform()," zones=",app.ui.zones.size())
	if not _check(app.ui.menu and app.replay==null and app.ui.zones.size()>=6,"title has clickable controls and normal input"):
		_finish()
		return
	_check(app.ui.illustrations.size()==3,"only starter portraits resident at title")
	for i in Build.WEAPONS:
		_check(ResourceLoader.exists(Build.icon_path(i)),"weapon art "+str(i))
	for i in Build.MODS.size():
		_check(ResourceLoader.exists("res://ui/mod%d.png"%i),"upgrade art "+str(i))
	for i in World.Encounter.NAMES.size():
		_check(ResourceLoader.exists("res://ui/foe%d.png"%i),"foe art "+str(i))
	app.rng.seed = 41037
	await _capture("title")
	if app.ui.mute:
		await _press("mute")
	await _click(_center("start"), MOUSE_BUTTON_LEFT, Vector2(10,10))
	_check(app.ui.menu, "dragging outward cancels Start")
	await _focus_menu()
	await _click(Vector2(387,651))
	_check(app.ui.starting==1 and app.w.gear.guns[0].kind==1,"mouse chooses railgun")
	await _tap(KEY_ENTER)
	_check(not app.ui.menu and app.w.gear.guns[0].kind==1 and app.w.time>0,"Enter starts railgun")
	await _tap(KEY_D,4)
	_check(app.w.player.x>0.1,"D moves right")
	var at: float = app.w.player.z
	await _tap(KEY_DOWN,4)
	_check(app.w.player.z>at+0.1,"arrow moves down")
	await _tap(KEY_ESCAPE)
	var pos: Vector3 = app.w.player
	var t: float = app.w.time
	var seed_value: int = app.w.seed_value
	await _tap(KEY_A,4)
	_check(app.ui.pause and app.w.time==t and app.w.player==pos,"Esc pause freezes position and clock")
	await _capture("pause")
	await _focus_pause()
	await _tap(KEY_ENTER)
	_check(not app.ui.pause and app.w.time>t,"Enter resumes")
	await _press("pause")
	if not _check(app.ui.pause,"pause button"):
		_finish()
		return
	await _press("retry")
	_check(not app.ui.pause and app.w.seed_value==seed_value and app.w.time<t and app.w.player==World.START,"same seed restart")
	await _tap(KEY_P)
	await _press("home")
	_check(app.ui.menu and not app.ui.pause, "P then Home button")
	await _tap(KEY_3)
	await _press("start")
	_check(not app.ui.menu and app.w.gear.guns[0].kind==2, "3 and click Start open missiles")
	if app.field.view>=Stage.FAR_VIEW-0.05:
		await _tap(KEY_TAB)
	await _tap(KEY_TAB)
	_check(is_equal_approx(app.field.view,Stage.FAR_VIEW), "Tab panorama")
	await _tap(KEY_TAB)
	_check(is_equal_approx(app.field.view,Stage.DEFAULT_VIEW), "Tab returns to default")
	await _click(root.get_visible_rect().get_center(),MOUSE_BUTTON_WHEEL_UP)
	_check(is_equal_approx(app.field.view,Stage.DEFAULT_VIEW-1.1), "wheel up zoom")
	await _click(root.get_visible_rect().get_center(),MOUSE_BUTTON_WHEEL_DOWN)
	_check(is_equal_approx(app.field.view,Stage.DEFAULT_VIEW), "wheel down zoom")
	await _tap(KEY_SPACE)
	_check(app.ui.pause,"Space pause")
	var muted: bool = app.ui.mute
	await _tap(KEY_M)
	_check(app.ui.mute!=muted and app.sound.muted==app.ui.mute,"M mute mirrored by audio mixer")
	await _press("mute")
	_check(app.ui.mute==muted,"pause mute button")
	var tremor: bool = app.ui.tremor
	await _press("shake")
	_check(app.ui.tremor!=tremor and app.field.strength==float(app.ui.tremor),"shake button")
	await _press("shake")
	var soft: bool = app.ui.soft
	await _press("quality")
	_check(app.ui.soft!=soft, "graphics quality button")
	await _press("quality")
	var guidance: bool = app.ui.guidance
	await _press("guidance")
	_check(app.ui.guidance!=guidance,"guidance button")
	await _press("guidance")
	if not app.ui.room_motion:
		await _press("motion")
	await _click(Vector2(1451,612))
	var motion_cfg := ConfigFile.new()
	_check(not app.ui.room_motion and motion_cfg.load("user://preferences.cfg")==OK
			and motion_cfg.get_value("view","animation")==false,"motion-off preference saved")
	await _press("motion")
	var cfg := ConfigFile.new()
	_check(cfg.load("user://preferences.cfg")==OK and cfg.get_value("view","shake")==tremor
			and cfg.get_value("view","low")==soft and cfg.get_value("sound","muted")==muted
			and cfg.get_value("view","guidance")==guidance and cfg.get_value("view","animation")==true,
			"isolated preferences persisted")
	await _press("pause")
	_check(not app.ui.pause, "resume button")
	await _tap(KEY_P)
	await _press("home")
	await _tap(KEY_1)
	await _tap(KEY_ENTER)
	_check(not app.ui.menu and app.w.gear.guns[0].kind==0,"1 and Enter open machinegun")
	await _wave()
	if not _check(app.w.phase==World.Phase.SHOP and choices>=2,"wave one reaches shop after multiple upgrades"):
		_finish()
		return
	await _capture("shop")
	var live: Build = app.w.gear
	var real_coins := live.coins
	_check(live.has_weapon(0) and live.offers.has(0) and live.coins>=live.price(0),"first real shop offers an affordable starter pair")
	await _shop()
	await _restore(live)
	_check(live.coins==real_coins and live.guns.size()==1,"fixture stock and wallet do not enter wave two")
	await _lock(Build.MOD_SLOT)
	_check(live.locked[Build.MOD_SLOT],"lock real module across waves")
	await _live_shop()
	var carried: int = app.w.gear.offers[3]
	var coins: int = app.w.gear.coins
	await _press("next")
	_check(app.w.phase==World.Phase.FIGHT and app.w.wave==1 and app.w.gear.coins==coins,"Next button preserves currency")
	await _review()
	await _wave()
	if not _check(app.w.phase==World.Phase.SHOP,"wave two reaches shop"):
		_finish()
		return
	_check(app.w.gear.locked[3] and app.w.gear.offers[3]==carried,"locked item still available in next shop")
	await _fill_shop()
	await _capture("loadout")
	await _restore(live)
	await _lock(Build.MOD_SLOT)
	await _live_shop()
	await _tap(KEY_ENTER)
	_check(app.w.phase==World.Phase.FIGHT and app.w.wave==2,"Enter starts wave three")
	await _tap(KEY_ESCAPE)
	await _press("motion")
	_check(app.ui.pause and app.ui.room_motion,"re-enable interface effects before wave three")
	await _tap(KEY_ESCAPE)
	for index in range(2,World.DURATION.size()):
		await _wave()
		if index+1==World.DURATION.size():
			break
		if not _check(app.w.phase==World.Phase.SHOP and app.w.wave==index,"complete live wave %d"%(index+1)):
			_finish()
			return
		await _live_shop()
		await _press("next")
	if not _check(app.w.phase==World.Phase.CLEARED and app.w.boss_seen and app.w.boss==null
			and app.w.last_boss==World.Encounter.FINAL and app.w.gear.guns.size()==Build.CAPACITY,
			"final boss defeated and full live campaign cleared via InputEvent"):
		_finish()
		return
	await _capture("ending")
	var missing := []
	for cue in ["hover","purchase","lock","unlock","undo","merge","refresh","equip","drop"]:
		if not app.sound.previous.has(cue) or app.sound.clips.get(cue)==null:
			missing.append(cue)
	_check(missing.is_empty(),"all nine UI sound events dispatched, missing %s" % [missing])
	seed_value = app.w.seed_value
	await _press("retry")
	_check(app.w.phase==World.Phase.FIGHT and app.w.wave==0 and app.w.gear.level==1 and app.w.gear.guns.size()==1 and app.w.seed_value!=seed_value,"victory retry starts clean with a new seed")
	await _tap(KEY_ESCAPE)
	await _press("home")
	await _tap(KEY_3)
	await _tap(KEY_ENTER)
	for wave in 4:
		await _wave(true)
		if app.w.phase!=World.Phase.SHOP:
			break
		await _tap(KEY_ENTER)
	if _check(app.w.phase==World.Phase.LOST,"stationary challenge reaches defeat"):
		await _capture("defeat")
		seed_value = app.w.seed_value
		await _tap(KEY_ENTER)
		_check(app.w.phase==World.Phase.FIGHT and app.w.wave==0 and app.w.gear.guns.size()==1 and app.w.gear.hp==app.w.gear.max_hp and app.w.seed_value==seed_value,"defeat Enter restarts same seed at full HP")
	_finish()
