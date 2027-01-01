extends "ux.gd"
## Check the actual strings and point sizes passed to both Godot font faces.
## Run after the Web font import. No screenshot or graphics device is needed.
class Probe extends "res://ui/display.gd":
	var limit := INF
	var problems := {}
	var rows := {}
	var positions := []
	var smallest := 255
	var smallest_text := ""

	func _draw() -> void:
		positions.clear()
		super()

	func _button(r: Rect2,title: String,action: String,n := 0,primary := false,enabled := true,px := 26) -> void:
		limit = r.size.x-(75 if action=="library" else 12)
		super(r,title,action,n,primary,enabled,px)
		limit = INF

	func _fit_text(s: String, center: Vector2, width: float, px: int, color := LIGHT, edge := 0) -> void:
		limit = width
		super(s,center,width,px,color,edge)
		limit = INF

	func _text(s: String, center: Vector2, px: int, color := LIGHT, numeric := false, left := false, edge := 0) -> void:
		super(s,center,px,color,numeric,left,edge)
		if center.is_zero_approx(): return
		var f := number if numeric else font
		var width := f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var start := center.x if left else center.x-width/2
		var bounds := Rect2(start,center.y-px*0.45,width,px*0.9)
		if width>limit or not VIEW.encloses(bounds):
			problems["%s width %.1f / %.1f %s"%[s,width,limit,bounds]] = true
		if limit!=INF and smallest>px:
			smallest = px
			smallest_text = s
		if f is FontFile and not rows.has(s):
			for i in s.length():
				if not f.has_char(s.unicode_at(i)):
					problems["missing glyph "+s[i]] = true
		rows[s] = true
		if menu or pause or w.phase!=World.Phase.FIGHT or center.y<128:
			for prev in positions:
				if prev[0]!=s and prev[1].intersects(bounds):
					problems["overlap %s %s"%[prev[0],s]] = true
			positions.append([s,bounds])

func press(action: String,n := 0,id := 7) -> void:
	if app.ui.touch_mode:
		await super(action,n,id)
	else:
		await click(action,n)

func catalogue() -> void:
	var u := app.ui
	u.room_motion = false
	app.rng.seed = 41037
	await _frame(2)
	await press("library")
	for shelf in u.CATEGORIES.size():
		await press("shelf",shelf)
		for i in u.browsing.size():
			if i and i%u.PAGE==0: await press("page",1)
			await press("specimen",u.browsing[i])
			if shelf in [0,4]:
				for rank in [1,2,0]:
					await press("grade",rank)
	await press("return")
	await press("start")
	var b := app.w.gear
	app.w.wave = 13
	b.level = 15
	b.coins = 1204
	b.max_hp = 42
	b.hp = 11
	app.field.view = app.field.FAR_VIEW
	await _frame(40)
	app.w.wave = 14
	await _frame(2)
	app.field.view = app.field.DEFAULT_VIEW
	app.w.wave = 0
	b.coins = 0
	app.w.set_phase(World.Phase.CHOICE)
	for i in range(0,B.MODS.size(),3):
		b.choices.assign(range(i,mini(i+3,B.MODS.size())))
		await _frame(2)
	b.choices.clear()
	b.open_shop()
	app.w.set_phase(World.Phase.SHOP)
	for i in B.MODS.size():
		b.offers.assign([i%B.WEAPONS.size(),(i+1)%B.WEAPONS.size(),(i+2)%B.WEAPONS.size(),B.WEAPONS.size()+i])
		u.inspecting = 3
		await _frame(2)
	b.modules[B.Chip.PARASOL] = 1
	b.offers[3] = B.WEAPONS.size()+B.Chip.PARASOL
	b.locked[3] = true
	await _frame(2)
	app.act("home")

func _run() -> void:
	app = TouchApp.new()
	app.ui.free()
	var u := Probe.new()
	app.ui = u
	root.add_child(app)
	app.set_physics_process(false)
	var desktop := u.font
	var digits := u.number
	var web: Font = load("res://web/VoidfireSC.otf")
	check(web!=null,"Web face missing")
	if not web:
		quit(rc)
		return
	for layout_name in ["phone","web","desktop"]:
		u.touch_mode = layout_name=="phone"
		u.font = desktop if layout_name=="desktop" else web
		u.number = digits if layout_name=="desktop" else web
		await catalogue()
		if u.touch_mode:
			await browse()
			await controls()
			await commerce()
			check(u.rows.keys().any(func(s): return "分弹簧 将暂停联动" in s),"warn about lost synergy before selling")
			check(u.rows.has("解锁并刷新可换货"),"explain a capped, locked offer")
		for issue in u.problems:
			check(false,issue)
		print("TYPE ",layout_name," labels=",u.rows.size()," smallest=",u.smallest," text=",u.smallest_text)
		u.problems.clear()
		u.rows.clear()
		u.smallest = 255
	print("TYPE ", "PASS" if not rc else "FAIL")
	quit(rc)
