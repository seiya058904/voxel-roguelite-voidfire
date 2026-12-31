extends "review.gd"
## Menu, codex, end states and tab order. Snapshots are fixtures, not claimed runs.

func check(ok: bool, reason: String) -> void:
	if not ok:
		print("FAIL ",reason)
		rc = 1

func send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(key: Key) -> void:
	for pressed in [true,false]:
		var ev := InputEventKey.new()
		ev.pressed = pressed
		ev.keycode = key
		ev.physical_keycode = key
		send(ev)
	await _frame(2)

func click(action: String,n := 0) -> void:
	for z in app.ui.zones:
		if z.action!=action or z.n!=n:
			continue
		var pos: Vector2 = root.get_final_transform()*z.bounds.get_center()
		for pressed in [true,false]:
			var ev := InputEventMouseButton.new()
			ev.position = pos
			ev.global_position = pos
			ev.pressed = pressed
			ev.button_index = MOUSE_BUTTON_LEFT
			send(ev)
		await _frame(2)
		return
	check(false,"No matching control %s %d"%[action,n])

func silhouette(label: String) -> void:
	if DisplayServer.get_name()=="headless" or "--bounds" not in args:
		return
	var booth := app.ui.booth
	var bounds := booth.get_texture().get_image().get_used_rect()
	var safe := Rect2i(Vector2i.ZERO,booth.size).grow(-5)
	check(bounds.has_area() and safe.encloses(bounds),"clipping %s %s"%[label,bounds])

func _run() -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.rng.seed = 41037
	var u := app.ui
	var rng_before := app.rng.state
	await shot("title",33)
	await click("library")
	check(u.book and u.category==0 and u.booth!=null,"opens")
	if not u.booth:
		quit(1)
		return
	await tap(KEY_ENTER)
	check(u.menu and u.book,"enter does not leak")
	await tap(KEY_Q)
	check(absf(u.booth.turn)>0.12,"rotate")
	u.booth.touch = true
	app.notification(Main.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not u.booth.touch and u.booth.inertial==0,"focus lost during drag")
	await tap(KEY_HOME)
	check(u.booth.turn==0 and u.booth.pitch==0,"reset angle")
	await click("specimen",2)
	await click("grade",2)
	check(u.booth.identity==Vector3i(0,2,2),"3D rank III")
	await shot("armory",21)
	await click("shelf",1)
	await click("specimen",2)
	await shot("mods",14)
	await click("shelf",2)
	await click("specimen",1)
	await shot("foes",14)
	await click("shelf",3)
	await click("specimen",11)
	await shot("elite",21)
	await click("shelf",4)
	await click("grade",2)
	await shot("boss",17)
	silhouette("boss")
	var count := 0
	for section in u.CATEGORIES.size():
		await click("shelf",section)
		for i in u.browsing.size():
			if i and i%u.PAGE==0:
				await tap(KEY_PAGEDOWN)
			var item: int = u.browsing[i]
			await click("specimen",item)
			check(u.booth.model and u.booth.identity.y==item and u.booth.identity.x==mini(2,section),"preview %d %d"%[section,item])
			if DisplayServer.get_name()!="headless" and "--bounds" in args:
				await _frame(5)
				silhouette("%d/%d"%[section,item])
				if section>=3 and "--poses" in args:
					for pose: float in [1.431,2.28,2.401,5.83,6.15]:
						u.booth.t = pose
						await _frame(2)
						silhouette("pose %d at %.2f"%[item,pose])
					u.booth.t = 0
				if section in [0,4]:
					for rank in [1,2,0]:
						await click("grade",rank)
						await _frame(3)
						silhouette("grade %d/%d/%d"%[rank,section,item])
			if section==0 and "--detail%d"%item in args:
				await click("grade",2)
				await shot("piece%d"%item,15)
				await click("grade",0)
			if section==1 and "--part%d"%item in args:
				await shot("part%d"%item,17)
			if section>=2 and "--foe%d"%item in args:
				await shot("foe%d"%item,17)
			count += 1
	check(count==World.Build.WEAPONS.size()+World.Build.MODS.size()+World.Encounter.NAMES.size(),"all items reachable")
	await tap(KEY_ESCAPE)
	check(not u.book and u.menu and u.booth.render_target_update_mode==SubViewport.UPDATE_DISABLED,"closes and stops")
	check(app.rng.state==rng_before,"browsing consumes no run RNG")
	await click("start")
	var w := app.w
	var b := w.gear
	w.phase = World.Phase.CHOICE
	b.choices.assign([6,1,4])
	if "--links" in args:
		b.guns.append(World.Build.Mount.new(World.Build.Gun.RAIL))
		b.guns.append(World.Build.Mount.new(World.Build.Gun.FAN))
		b.choices.assign([World.Chip.SPLIT,World.Chip.REVERSE,World.Chip.FAN])
	check_text()
	if "--mix" in args:
		b.choices.assign([World.Chip.SKATES,World.Chip.GOURD,World.Chip.LION])
		b.hp = 4
	u.changed()
	await shot("choice",35)
	w.phase = World.Phase.SHOP
	b.coins = 51
	b.open_shop()
	b.offers.assign([8,0,2,World.Build.WEAPONS.size()+2])
	if "--mix" in args:
		b.offers.assign([28,0,29,World.Build.WEAPONS.size()+World.Chip.TOKEN])
		b.choices.clear()
	if "--links" in args:
		b.offers.assign([23,0,31,World.Build.WEAPONS.size()+World.Chip.REVERSE])
		b.choices.clear()
	u.changed()
	u.keyboard = "buy3" if "--links" in args else "buy0"
	await shot("shop",36)
	if "--links" in args:
		check(u.pointed==World.Build.WEAPONS.size()+World.Chip.REVERSE,"shop keyboard highlights matching build")
		await click("buy",3)
		check(b.modules[World.Chip.REVERSE]==1,"linked shop purchase")
	await click("lock",2)
	await click("buy",1)
	await click("slot",1)
	await shot("trade",36)
	w.phase = World.Phase.FIGHT
	app.act("pause")
	b.modules.fill(1)
	await shot("pause",10)
	if World.Build.MODS.size()>16:
		await click("details",1)
		check(u.detail_page==1,"pause second page")
		await click("review",World.Chip.HEART)
		check(u.part_detail==World.Chip.HEART,"review installed module")
		if "--mix" in args: await shot("page_two",16)
		if "--links" in args:
			await click("details",1)
			check(u.detail_page==2,"pause third page")
			await click("review",World.Chip.FAN)
			check(u.part_detail==World.Chip.FAN,"review linked module")
			await shot("page_three",16)
	app.act("pause")
	for id in World.Build.WEAPONS:
		b.record_damage(id,3000.0/(id+1))
	w.last_hit = World.Encounter.FINAL
	w.elapsed = 371
	b.kills = 4182
	b.level = 14
	w.wave = 14
	w.phase = World.Phase.LOST
	u.changed()
	await shot("defeat",32)
	silhouette("defeat")
	w.phase = World.Phase.CLEARED
	u.changed()
	await shot("clear",29)
	silhouette("clear")
	await shot("happy",50)
	silhouette("happy")
	print("CODEX ", "PASS" if not rc else "FAIL"," previews=",count)
	quit(rc)

func check_text() -> void:
	var u := app.ui
	var b := app.w.gear
	var catalog := World.Build
	var width := 0.0
	for subject in [catalog.WEAPONS.values(),catalog.MODS]:
		for info in subject:
			var px := u.font.get_string_size(info[1],HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
			check(px<=399,"shop copy %s %.1f"%[info[0],px])
			width = maxf(width,px)
	for id in catalog.MODS.size():
		var label: String = u.Advice.label(b,id)
		var before: String = u.Advice.stat(b,id,false)
		var after: String = u.Advice.stat(b,id,true)
		var note: String = catalog.Upgrades.NOTES.get(id,b.requirement(id))
		var detail := "%s  %s → %s" % [label,before,after]
		var px := 18 if detail.length()>19 else 20
		check(u.font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<=340,"offer stat "+detail)
		check(u.font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x<=725,"library note "+note)
		var partners := catalog.partner_names(id)
		check(u.font.get_string_size(partners,HORIZONTAL_ALIGNMENT_LEFT,-1,20 if partners.length()<30 else 18).x<=711,"partners "+partners)
		if catalog.PARTNERS.has(id):
			for kind in catalog.PARTNERS[id]:
				var paired: String = label+"   ·   联动 · "+catalog.WEAPONS[kind][0]
				check(u.font.get_string_size(paired,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x<=443,"coupled stat "+paired)
		check(u.font.get_string_size(catalog.MODS[id][1],HORIZONTAL_ALIGNMENT_LEFT,-1,23).x<=443,"choice "+str(id))
	print("Maximum shelf copy ",width)
