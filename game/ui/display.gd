extends "compendium.gd"

const STICK_RADIUS := 110.0
const DEAD_ZONE := 13.0
const STANDARD_VIEW := preload("res://battle/stage.gd").DEFAULT_VIEW
var inspecting := -1
var weapon_detail := -1

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_theme()
	_sync_cursor()
	get_viewport().size_changed.connect(_sync_cursor)
	get_window().mouse_exited.connect(_leave_window)
	get_window().focus_exited.connect(_leave_window)

func _sync_cursor() -> void:
	if touch_mode:
		release_stick()
	else:
		cursor_at = get_local_mouse_position()

func _leave_window() -> void:
	if booth:
		booth.touch = false
	cursor_at = Vector2(-100,-100)
	pressed_key = ""

func notify(value: String, seconds := 1.5) -> void:
	banner = value
	banner_time = seconds

func changed() -> void:
	release_stick()
	page_epoch += 1
	book = false
	chart = false
	result_page = 0
	detail_page = 0
	prediction_at = -1.0
	coronation = 0.0
	reset_motion()
	keyboard = ""
	pressed_key = ""
	mouse_key = ""
	zones.clear()
	fade = 0.0
	selected = -1
	inspecting = -1
	weapon_detail = -1
	part_detail = -1
	recent.clear()
	pickup_time = 0
	pickup_count = 0
	if w:
		shown_coins = w.gear.coins
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	banner_time = 0.0
	# _process schedules the draw before presentation. Redrawing from physics
	# as well would lay out the whole shop twice on the first visible frame.

func _process(dt: float) -> void:
	clock += dt
	advance_motion(dt)
	_advance_booth(dt)
	fade = minf(1,fade+dt*6)
	hurt = maxf(0,hurt-dt*2.4)
	banner_time = maxf(0,banner_time-dt)
	wave_blink = maxf(0,wave_blink-dt)
	if w and not menu and not pause and w.phase==World.Phase.FIGHT:
		_avoid_player(dt)
		coronation = maxf(0,coronation-dt)
		if w.gear.coins > shown_coins:
			pickup_count = (pickup_count if pickup_time>0.0 else 0)+w.gear.coins-shown_coins
			pickup_time = 0.68
		pickup_time -= dt
		shown_coins = w.gear.coins
		for i in range(recent.size()-1,-1,-1):
			recent[i].age += dt
			if recent[i].age>=0.56:
				recent.remove_at(i)
	pointer = cursor_at if not demo and keyboard.is_empty() else Vector2(-100,-100)
	var key := ""
	for z in zones:
		if z.bounds.has_point(pointer) or z.key==keyboard:
			key = z.key
			break
	if mouse_key!=key:
		mouse_key = key
		focus_time = 0
		if not key.is_empty() and age>0.22:
			hover.emit()
		Input.set_default_cursor_shape(Input.CURSOR_ARROW if key=="" or not keyboard.is_empty() else Input.CURSOR_POINTING_HAND)
	focus_time = minf(1,focus_time+dt*10.0) if room_motion else 1.0
	queue_redraw()

func _activate(z: Dictionary) -> void:
	# A second, deliberate tap is needed to discard a live run.
	if touch_mode and pause and z.action in ["retry","home"] and (release_action!=z.action or clock>=confirm_until):
		release_action = z.action
		confirm_until = clock+3.0
		command.emit("browse",0)
		return
	release_action = ""
	if z.action in ["atlas","dismiss","library","return","shelf","page","specimen","grade","ledger","details","related","reset_angle"]:
		weapon_detail = -1
		_browse(z.action,z.n)
		return
	if z.action=="review":
		weapon_detail = -1
		part_detail = z.n
		return
	if z.action=="weapon":
		weapon_detail = z.n if weapon_detail!=z.n else -1
		return
	if z.action in ["inspect","sample"]:
		inspecting = z.n if inspecting!=z.n else -1
		selected = -1
		return
	if z.action!="lock":
		inspecting = -1
	# When the focused button disappears after a trade, a second Enter must
	# inspect a mount instead of leaving the shop or buying something else.
	var follow: bool = not keyboard.is_empty() and z.action in ["buy","fuse","merge","sell","undo"]
	var dest: int = z.n
	if follow:
		var b := w.gear
		match z.action:
			"buy": dest = b.guns.size() if b.offers[z.n]<Build.WEAPONS.size() else 0
			"fuse": dest = b.match_base(b.offers[z.n])
			"merge": dest -= int(b.pair(z.n)<z.n)
	command.emit(z.action,z.n)
	if follow:
		keyboard = "slot"+str(clampi(dest,0,w.gear.guns.size()-1))

func _navigate(event: InputEventKey) -> bool:
	if not event.pressed or event.echo or zones.is_empty() or (not menu and not pause and w.phase==World.Phase.FIGHT):
		return false
	var code := event.keycode
	var current := -1
	for i in zones.size():
		if zones[i].key==keyboard:
			current = i
			break
	if code in [KEY_ENTER,KEY_KP_ENTER] and keyboard!="":
		if current>=0:
			_activate(zones[current])
		return true
	if code==KEY_TAB:
		if current<0 and event.shift_pressed:
			current = 0
		var next := posmod(current+(-1 if event.shift_pressed else 1),zones.size())
		keyboard = zones[next].key
		return true
	if code not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		return false
	var axis := Vector2(float(code==KEY_RIGHT)-float(code==KEY_LEFT),float(code==KEY_DOWN)-float(code==KEY_UP))
	if current<0:
		var default_action := "start_gun" if menu else ("pause" if pause else ("buy" if w.phase==World.Phase.SHOP else "choice"))
		if chart:
			keyboard = "station"+str(station)
			return true
		if book:
			default_action = "specimen"
		for i in zones.size():
			if zones[i].action==default_action or (default_action=="buy" and zones[i].action=="fuse"):
				current = i
				break
		keyboard = zones[maxi(0,current)].key
		return true
	var best := INF
	var from: Vector2 = zones[current].bounds.get_center()
	for z in zones:
		var d: Vector2 = z.bounds.get_center()-from
		var along := d.dot(axis)
		if along<10:
			continue
		var cost := along+absf(d.cross(axis))*1.85
		if cost<best:
			best = cost
			keyboard = z.key
	return true

func _touch(event: InputEventScreenTouch) -> void:
	var at := event.position
	if event.pressed and not event.canceled:
		if not VIEW.has_point(at):
			return
		# A button touch cannot turn into a move, or vice versa. The second
		# thumb can still change the view or pause while the first is steering.
		for z in zones:
			if z.bounds.has_point(at):
				if pad_finger<0:
					keyboard = ""
					pad_finger = event.index
					pressed_key = z.key
					pressed_at = at
					cursor_at = at
				return
		if menu and book and booth and pad_finger<0 and TOUCH_GLASS.has_point(at):
			pad_finger = event.index
			pressed_key = ""
			booth.inertial = 0.0
			booth.touch = true
		elif not menu and not pause and w and w.phase==World.Phase.FIGHT and finger<0:
			finger = event.index
			stick_origin = at
			stick = Vector2.ZERO
		return
	if event.index==finger:
		finger = -1
		stick = Vector2.ZERO
	elif event.index==pad_finger:
		pad_finger = -1
		var down := pressed_key
		pressed_key = ""
		cursor_at = Vector2(-100,-100)
		if booth and booth.touch:
			booth.touch = false
			if event.canceled: booth.inertial = 0.0
		elif not event.canceled:
			for z in zones:
				if down==z.key and (z.bounds.has_point(at) or pressed_at.distance_to(at)<8):
					_activate(z)
					break

func _drag(event: InputEventScreenDrag) -> void:
	if event.index==finger:
		var offset := event.position-stick_origin
		# Follow an overextended thumb. Reversing no longer means dragging
		# all the way back across the screen to the initial contact point.
		if offset.length_squared()>STICK_RADIUS*STICK_RADIUS:
			offset = offset.limit_length(STICK_RADIUS)
			stick_origin = event.position-offset
		var power := clampf((offset.length()-DEAD_ZONE)/(STICK_RADIUS-DEAD_ZONE),0,1)
		stick = offset.normalized()*power
	elif event.index==pad_finger:
		if booth and booth.touch:
			booth.swivel(event.relative)
		elif pressed_at.distance_to(event.position)>52.0:
			pressed_key = ""
			cursor_at = Vector2(-100,-100)

func _input(event: InputEvent) -> void:
	if demo:
		return
	if touch_mode and (event is InputEventScreenTouch or event is InputEventScreenDrag or
			(event is InputEventMouse and (event.device==InputEvent.DEVICE_ID_EMULATION or pad_finger>=0))):
		if transaction_pending:
			release_stick()
		elif event is InputEventScreenTouch:
			_touch(event)
		elif event is InputEventScreenDrag:
			_drag(event)
		get_viewport().set_input_as_handled()
		return
	# Several levels can arrive with the last pickup. Each decision needs
	# a drawn set of cards, even for keyboard shortcuts handled by Main.
	if w and not menu and (zones.is_empty() or transaction_pending):
		var choice: bool = w.phase==World.Phase.CHOICE and event is InputEventKey and event.keycode in [KEY_1,KEY_2,KEY_3]
		var shop: bool = w.phase==World.Phase.SHOP and (event is InputEventMouseButton or (
			event is InputEventKey and event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_R,KEY_Z]))
		if choice or shop:
			pressed_key = ""
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		pressed_key = ""
		if event.keycode==KEY_ESCAPE:
			inspecting = -1
	if _book_input(event) or (event is InputEventKey and _navigate(event)):
		get_viewport().set_input_as_handled()
		return
	# Hover, drag and release must use the same viewport coordinates, even with black bars.
	if event is InputEventMouse:
		cursor_at = event.position
	if event is InputEventMouseMotion and not event.relative.is_zero_approx():
		keyboard = ""
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		if not menu and w.phase==World.Phase.SHOP:
			pressed_key = ""
			selected = -1
			inspecting = -1
			keyboard = ""
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		keyboard = ""
		var down := pressed_key
		pressed_key = ""
		for z in zones:
			# A moving offer can slide out from under a stationary pointer
			# between press and release. Never transfer the press to a new key.
			var held: bool = not event.pressed and down==z.key and pressed_at.distance_squared_to(event.position)<9.0
			if held or z.bounds.has_point(event.position):
				if event.pressed:
					pressed_key = z.key
					pressed_at = event.position
				elif z.key == down:
					_activate(z)
				get_viewport().set_input_as_handled()
				return
		pressed_key = ""


func _glass(r: Rect2, rim: Color, hot := false) -> void:
	_cut(Rect2(r.position+Vector2(0,3),r.size),Color("020915ce"),18)
	_enamel(r,Color("164448f7") if hot else Color("102335f3"),Color("04111ef3"),18)
	_border(r,rim,18,3 if hot else 2)

func _health(at: Vector2, wide := false) -> void:
	var b := w.gear
	var low := b.hp*3 <= b.max_hp
	var line := GOLD.lerp(RED,0.78+0.18*sin(clock*8)) if low else SILK
	var crest := at+Vector2(56,55)
	_glow(at+Vector2(190,57),Vector2(687,231),Color("040b1adf"))
	if wide:
		_glass(Rect2(at+Vector2(45,6),Vector2(586,99)),Color(line,0.72))
	elif touch_mode:
		_cut(Rect2(at+Vector2(49,5),Vector2(390,99)),Color("041022e8"),16)
	else:
		_cut(Rect2(at+Vector2(49,19),Vector2(382,72)),Color("0410229f"),16)
	var frame := Rect2(at+Vector2(4,3),Vector2(104,104))
	_enamel(frame,Color("133342"),Color("081529"),25)
	_border(frame,line,25,2.25)
	_icon(FACE,crest,93)
	_clover(crest+Vector2(0,52),line,0.86)
	var cells := mini(12,b.max_hp)
	var part := (365.0 if wide else 284.0)/cells
	for i in cells:
		var r := Rect2(at+Vector2(124+part*i,17 if touch_mode else 28),Vector2(part-2,44 if touch_mode else 27))
		var verts := PackedVector2Array([r.position+Vector2(7,0),Vector2(r.end.x+7,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
		draw_colored_polygon(verts,Color("451a26"))
		var f := clampf(float(b.hp)/b.max_hp*cells-i,0,1)
		if f>0.005:
			verts[1] = verts[0].lerp(verts[1],f)
			verts[2] = verts[3].lerp(verts[2],f)
			draw_polygon(verts,PackedColorArray([Color("ff7654"),Color("ff6048"),Color("ca1e26"),Color("bc1720")]))
			draw_line(verts[0]+Vector2(0,1),verts[1]+Vector2(0,1),Color("ffd296"),2,true)
	if wide:
		_text("%d/%d" % [b.hp,b.max_hp],at+Vector2(309,37),46,LIGHT,true,false,6)
	else:
		_text("%d / %d" % [b.hp,b.max_hp],at+Vector2(269,40),36 if touch_mode else 24,LIGHT,true,false,6 if touch_mode else 5)
	var bar := Rect2(at+Vector2(124,75),Vector2(365 if wide else 198,14)) if touch_mode else Rect2(at+Vector2(124,69),Vector2(216,9))
	_cut(bar,Color("304553"),3)
	bar.size.x *= clampf(float(b.xp)/b.needed,0,1)
	if bar.size.x>0.1:
		_enamel(bar,ICE,JADE.darkened(0.31),3)
	if wide:
		_text("Lv.%d" % b.level,at+Vector2(558,55),37,ICE,true,false,4)
	else:
		_text("Lv.%d" % b.level,at+Vector2(377,82 if touch_mode else 73),31 if touch_mode else 21,ICE,true,false,4)

func _slots(at: Vector2, in_shop: bool, span := 102.0, cooldown := false, link := -1) -> void:
	var b := w.gear
	if cooldown:
		_glow(at,Vector2(span*9,209),Color("030919ab"))
	for i in 6:
		var p := at+Vector2((i-2.5)*span,0)
		var size := Vector2(span-8,maxf(span*0.79,108.0 if touch_mode and in_shop else 0.0))
		var r := Rect2(p-size/2,size)
		var full := i < b.guns.size()
		var on := in_shop and full and (_zone(r,"slot",i) or selected == i)
		var match_gun := full and in_shop and b.pair(i)>=0
		var preview := in_shop and i==preview_slot
		var paired := link>=0 and full and Build.fits(link,b.guns[i].kind,b.guns[i].rank)
		var trim := JADE if on or preview or match_gun or paired else (SILK if full else Color("73838eaa"))
		if paired:
			_glow(p,Vector2(span*1.49,span*1.28),Color(JADE,0.52))
		_cut(r,Color("0f474e") if on or preview else (Color("081120df") if full or not cooldown else Color("08112087")),10)
		_border(r,trim,10,2.6 if on or paired else 1.5)
		if on:
			_clover(Vector2(p.x,r.end.y),JADE,0.84)
		if full:
			var g := b.guns[i]
			_glow(p,Vector2(span*0.94,span*0.68),Color(TONES[g.kind],0.17))
			_weapon(p-Vector2(0,5 if cooldown else 1),g.kind,span*0.83)
			if paired:
				var tag := Rect2(p.x-34,r.end.y-12,68,31)
				_cut(tag.grow(2),INK,8)
				_cut(tag,JADE,7)
				_text("联动",tag.get_center(),24 if touch_mode else 20,INK)
			if in_shop or g.rank > 0:
				_text(["I","II","III"][g.rank],r.position+Vector2(19,16),25 if touch_mode else 19,LIGHT if g.rank<2 else GOLD,true,false,4)
			if preview:
				_text("→"+Build.STARS[g.rank+1],r.end-Vector2(28,16),19,JADE,false,false,4)
			if match_gun:
				_text("合",Vector2(r.end.x-19,r.position.y+18),26 if touch_mode else 18,JADE,false,false,4)
			if cooldown:
				var f := clampf(1.0-g.cooldown/w.interval(g),0,1)
				for j in 6:
					var offset := j-2.5
					var a := p+Vector2(offset*12,30.0-0.53*offset*offset)
					var b_pos := a+Vector2(10.0,-offset*0.92)
					var progress := clampf(f*6-j,0,1)
					draw_line(a-Vector2(5,0),b_pos-Vector2(5,0),Color("435664"),4.6,true)
					if progress>0:
						draw_line(a-Vector2(5,0),a.lerp(b_pos,progress)-Vector2(5,0),JADE,4.6,true)
		elif preview:
			var opacity := 0.6+0.14*sin(clock*6) if room_motion else 0.72
			draw_texture_rect(_picture(0,pointed),Rect2(p-Vector2(47,31),Vector2(94,62)),false,Color(1,1,1,opacity))
			_text("+",r.end-Vector2(17,18),27,JADE,true,false,4)
		else:
			_text("+",p,23,Color("829aa5"),true)

func _avoid_player(dt: float) -> void:
	if not camera:
		return
	var hero := camera.unproject_position(w.player)
	var dx := hero.x-960
	var sign_x := -1.0 if dx>=0 else 1.0
	# Hold the chosen side near the midline. A small movement must not flip the tray.
	var tray := 0.0
	if hero.y>855 and absf(dx)<456:
		var side := signf(tray_offset) if absf(tray_offset)>22 and absf(dx)<72 else sign_x
		tray = side*smoothstep(855,932,hero.y)*514
	var lion := 0.0
	if hero.y<315 and absf(dx)<358:
		var side := signf(lion_offset) if absf(lion_offset)>22 and absf(dx)<72 else sign_x
		lion = side*(1.0-smoothstep(234,315,hero.y))*413
	tray_offset = lerpf(tray_offset,tray,1-exp(-dt*14))
	lion_offset = lerpf(lion_offset,lion,1-exp(-dt*14))
	# Keep active effects below the health gauge and clear of the boss tray.
	# In panorama the visor can reach this row at the upper left.
	var near_left := hero.x<(374 if buff_offset>22 else 325)
	var corner := 1.0-smoothstep(315,420,hero.y) if near_left else 0.0
	buff_offset = lerpf(buff_offset,corner*382,1-exp(-dt*14))

func popup(label: String, at: Vector3, tint: Color, vital: bool) -> void:
	if not vital:
		if recent.size()>=4 or not guidance or w.player.distance_to(at)<2.4:
			return
		for existing in recent:
			if existing.at.distance_to(at)<2.45 and existing.age<0.32:
				return
	var shift := 0.0
	if vital:
		for existing in recent:
			if existing.vital and existing.age<0.28 and existing.at.distance_to(at)<1.6:
				if label.begins_with("+") and existing.text.begins_with("+"):
					existing.text = "+%d"%(int(label)+int(existing.text))
					existing.age = 0.0
					return
				existing.shift = -32.0
				shift = 32.0
	recent.append({"text":label, "at":at, "color":tint, "age":0.0, "vital":vital, "shift":shift})

func _hits() -> void:
	if not camera:
		return
	for hit in recent:
		var p := camera.unproject_position(hit.at)
		p.y -= 27+hit.age*84
		p.x += hit.shift
		if p.y<145 or p.y>950:
			continue
		var color: Color = hit.color
		color.a = 1.0-smoothstep(0.33,0.56,hit.age)
		if hit.vital or not room_motion:
			_text(hit.text,p,32 if hit.vital else 23,color,true,false,4)
		else:
			var flash := 1.0-smoothstep(0.03,0.21,hit.age)
			var side := -1.0 if hit.at.x<w.player.x else 1.0
			p.x += side*(1.0-flash)*17
			draw_set_transform(p,-side*0.113*flash,Vector2.ONE*(1.0+flash*0.36))
			_text(hit.text,Vector2.ZERO,24,color.lerp(LIGHT,flash*0.89),true,false,5)
			draw_set_transform(Vector2.ZERO)

func _arrows() -> void:
	if not guidance or not camera:
		return
	if prediction_at != w.elapsed:
		predicted = Advice.escape(w)
		prediction_at = w.elapsed
	var path := predicted
	if path.is_zero_approx():
		return
	var here := camera.unproject_position(w.player)
	var axis := (camera.unproject_position(w.player+path)-here).normalized()
	var side := axis.orthogonal()
	var center := here+axis*(53+sin(clock*14)*4)
	_glow(center,Vector2(82,83),Color(0.05,0.95,0.65,0.42))
	for n in 2:
		var p := center+axis*(n*12)
		var pts := PackedVector2Array([p-side*11,p+axis*9,p+side*11])
		draw_polyline(pts,Color("053031"),10,true)
		draw_polyline(pts,ICE,5,true)

func _indicators() -> void:
	var boost := w.boosts
	var ids := Build.Chip
	var at := Vector2(52+roundf(buff_offset),157)
	for id in [ids.PARASOL,ids.GOURD,ids.TRIPOD,ids.SKATES,ids.SWALLOW,ids.DRUM]:
		if not w.gear.modules[id]:
			continue
		var f := 0.0
		match id:
			ids.PARASOL: f = 0 if boost.protected_once else 1
			ids.GOURD: f = 0 if boost.treated else 1
			ids.TRIPOD: f = boost.idle/0.5
			ids.SKATES: f = boost.sprint
			ids.SWALLOW: f = boost.gust
			ids.DRUM: f = boost.beat
		if f<=0.0:
			if id==ids.SKATES: f = boost.travel/22.0
			elif id==ids.DRUM: f = boost.combo/20.0
			else:
				at.x += 43
				continue
		var tint: Color = HUES[id]
		_diamond(at,25,Color(INK,0.89))
		_icon(_picture(1,id),at,39)
		draw_line(at+Vector2(-16,20),at+Vector2(16,20),INK,4)
		draw_line(at+Vector2(-16,20),at+Vector2(-16+32*f,20),tint,3)
		at.x += 43

func _first_steps() -> void:
	if not guidance or demo or w.wave!=0 or w.time<1.6 or w.time>9.0 or w.gear.picked>0:
		return
	var idle := w.player.distance_squared_to(World.START)<0.1 and w.velocity.is_zero_approx()
	if not idle and w.cells.is_empty(): return
	var center := Vector2(960,850)
	if camera and camera.unproject_position(w.player).distance_to(center)<295:
		return
	var hint := "靠近电池，升级强化"
	if idle:
		hint = "拖动走位，自动开火" if touch_mode else "WASD 或方向键移动，自动开火"
	var wide := 510 if idle and not touch_mode else 429
	var r := Rect2(center-Vector2(wide,76)*0.5,Vector2(wide,76))
	_cut(r,Color("071627ee"),17)
	_border(r,Color(ICE,0.76),17,1.8)
	var p := Vector2(r.position.x+44,center.y)
	if idle:
		var phase := clock*3.3 if room_motion else 0.0
		draw_arc(p,23,0,TAU,28,JADE,2.5,true)
		draw_circle(p+Vector2.RIGHT.rotated(phase)*15,12,ICE,true,-1,true)
	else:
		_chip(p,1.5)
	_text(hint,center+Vector2(27,0),35 if touch_mode else 27,LIGHT)

func _thumbstick() -> void:
	if finger<0: return
	var p := stick_origin
	draw_circle(p,STICK_RADIUS,Color(INK,0.33))
	draw_arc(p,STICK_RADIUS,0,TAU,48,Color(ICE,0.65),3.5,true)
	for dir in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
		_diamond(p+dir*STICK_RADIUS,7,Color(ICE,0.7))
	if not stick.is_zero_approx():
		var angle := stick.angle()
		draw_arc(p,STICK_RADIUS,angle-0.57,angle+0.57,16,JADE,9,true)
		var tip := p+stick.normalized()*(STICK_RADIUS+25)
		_diamond(tip,10,JADE)
	var knob := p+stick*STICK_RADIUS
	draw_circle(knob,44,Color(INK,0.68))
	draw_circle(knob,41,Color(LIGHT,0.76))
	draw_circle(knob,33,Color(JADE,0.81),false,4.0,true)

func _guard_mark(p: Vector2) -> void:
	# Keep the phase lock visible when a committed attack takes the name
	# field. Match the gold shield on the guardian itself.
	var rim := PackedVector2Array()
	for v in [Vector2(0,-17),Vector2(16,-12),Vector2(14,5),Vector2(0,18),Vector2(-14,5),Vector2(-16,-12)]:
		rim.append(p+v)
	draw_colored_polygon(rim,INK)
	rim.append(rim[0])
	draw_polyline(rim,GOLD,3.5,true)
	_diamond(p,7,SILK)

func _mission_clock() -> void:
	var countdown := Vector2(960,63)
	if touch_mode:
		_glass(Rect2(686,18,674,99),Color("b89b75be"))
		countdown = Vector2(911,50)
		for side in [-1,1]:
			var p := countdown+Vector2(144*side,4)
			_coin_moon(p,19,SILK,-0.68*side)
		draw_line(Vector2(1112,36),Vector2(1112,99),Color("b89b75bf"),2)
		_route_marks(Vector2(743,99),w.wave-1)
		_fit_text("第 %d/%d 波" % [w.wave+1,World.DURATION.size()],Vector2(1235,66),219,41,LIGHT)
	else:
		_glow(Vector2(960,37),Vector2(563,245),Color("020719fc"))
		var origin := Vector2(960,28)
		for sign_x in [-1,1]:
			draw_line(origin+Vector2(79*sign_x,0),origin+Vector2(155*sign_x,0),SILK,1.6)
			_diamond(origin+Vector2(159*sign_x,0),3.0,SILK)
			for j in 2:
				_coin_moon(origin+Vector2(sign_x*(30+28*j),0),9.6-j*1.4,Color(SILK,0.88),sign_x*(0.42+0.29*j))
		_glow(origin,Vector2(65,61),Color("ffc4566d"))
		draw_circle(origin,13,SILK,true,-1,true)
		draw_circle(origin,10.6,Color("fff4cf"),false,1.5,true)
		_text("第 %d / %d 波" % [w.wave+1,World.DURATION.size()],Vector2(960,103),22,ICE,false,false,5)
	var count := ceili(w.remaining())
	if w.wave==World.DURATION.size()-1 or (count==0 and w.boss):
		_text("终战" if w.wave==World.DURATION.size()-1 else "击败精英",countdown,45 if touch_mode else 32,GOLD,false,false,6)
	else:
		_text("%02d:%02d" % [count/60,count%60],countdown,64 if touch_mode else 42,LIGHT if count>5 else RED,true,false,6)

func _zoom_control() -> void:
	# In the panorama the hero can walk behind either lower corner.
	# Keep both actions above the camera's protected sightline.
	var hit := Rect2(1557,8,188,120)
	var lit := _zone(hit,"zoom")
	var focus := hit.get_center()
	var tint := JADE if lit else SILK
	_glass(hit.grow(-8),tint,lit)
	var lens := focus-Vector2(53,5)
	draw_circle(lens,14,tint,false,5,true)
	draw_line(lens+Vector2(10,10),lens+Vector2(24,24),tint,6,true)
	# Include temporary boss camera motion instead of displaying a fixed
	# button label that disagrees with the current orthographic scale.
	var ratio := STANDARD_VIEW/camera.size if camera and camera.size>0 else 1.0
	var value := "%.1f×"%ratio if absf(ratio-1.0)<0.005 else "%.2f×"%ratio
	_fit_text(value,focus+Vector2(24,-1),99,37,ICE if lit else LIGHT)

func _combat_controls() -> void:
	var wallet := Vector2(1488,66) if touch_mode else Vector2(1763,65)
	if touch_mode:
		_glass(Rect2(1378,18,168,99),Color("b89b75be"))
		_chip(Vector2(1413,69),1.64)
		_fit_text(str(w.gear.coins),wallet,97,46,LIGHT)
		_zoom_control()
	else:
		_glow(Vector2(1785,54),Vector2(436,174),Color("020719df"))
		_chip(wallet-Vector2(70,0),1.24)
		_text(str(w.gear.coins),wallet,34,LIGHT,true,false,5)
	if pickup_time>0.0:
		var lift := 79 if touch_mode else 54
		if touch_mode and w.boss and lion_offset>216:
			wallet.x = 1665
		_text("+%d"%pickup_count,wallet+Vector2(0,lift-13*pickup_time),31 if touch_mode else 24,JADE,true,false,5)
	var pause_rect := Rect2(1757,3,134,134) if touch_mode else Rect2(1820,22,80,80)
	var lit := _zone(pause_rect,"pause")
	if touch_mode:
		_glass(pause_rect.grow(-9),JADE if lit else SILK,lit)
	else:
		draw_line(Vector2(1811,42),Vector2(1811,81),SILK,1.5)
		_diamond(Vector2(1811,61),3.4,SILK)
	for side in [-1,1]:
		var p := pause_rect.get_center()+Vector2(side*(14 if touch_mode else 9),0)
		var half := Vector2(8,26) if touch_mode else Vector2(5.5,16)
		var r := Rect2(p-half,half*2)
		_cut(r.grow(2),INK,3)
		_enamel(r,ICE if lit else LIGHT,JADE if lit else SILK,2)

func _fight() -> void:
	if hurt>0:
		draw_rect(VIEW,Color(1,0.08,0.08,0.095*hurt))
		draw_rect(VIEW,Color(1,0.12,0.1,0.82*hurt),false,19)
	_hits()
	_arrows()
	_health(Vector2(26,13) if touch_mode else Vector2(26,20),touch_mode)
	_indicators()
	if badge_time>0:
		var p := Vector2(165+roundf(buff_offset)-319*pow(maxf(0,badge_time-1.12)/0.2,3),226)
		_panel(Rect2(p-Vector2(138,36),Vector2(276,72)),PANEL,JADE,2)
		_icon(_picture(1,module_badge),p-Vector2(92,0),74)
		_text(Build.MODS[module_badge][0]+" ×"+str(w.gear.modules[module_badge]),p+Vector2(31,0),22,ICE)
	_mission_clock()
	_combat_controls()
	if effects and guidance and effects.streak>=5:
		var age_s := effects.clock-effects.last_break
		if age_s<0.49 and (not camera or camera.unproject_position(w.player).distance_to(Vector2(1790,179))>176):
			var fade_s := 1.0-smoothstep(0.34,0.49,age_s)
			var pulse := 1-smoothstep(0,0.14,age_s) if room_motion else 0.0
			var at := Vector2(1778,177-4*pulse)
			_glow(at,Vector2(186,74),Color(0.96,0.34,0.028,fade_s*(0.18+0.21*pulse)))
			_text("连破",at-Vector2(33,1),22,Color(LIGHT,fade_s),false,false,5)
			_text("×%d" % effects.streak,at+Vector2(32,0),32,Color(GOLD,fade_s),true,false,5)
			draw_line(at+Vector2(-54,25),at+Vector2(55-108*age_s/0.49,25),Color(GOLD,fade_s),3)
	if w.boss:
		var e := w.boss
		var wind := e.state in [World.Act.WIND,World.Act.SEQUENCE]
		draw_set_transform(Vector2(roundf(lion_offset),0))
		_panel(Rect2(740,128,467,54),INK,GOLD if wind else BRASS)
		_meter(Rect2(794,138,290,31),e.hp/e.max_hp,Color("ff3831"))
		_icon(_picture(2,e.kind),Vector2(757,149),91)
		var state: String = Roster.NAMES[e.kind]
		if Roster.is_boss(e.kind):
			for part in Roster.THRESHOLDS:
				var x: float = 794+290*part
				draw_line(Vector2(x,139),Vector2(x,167),GOLD,3.0)
				_diamond(Vector2(x,139),5.2,GOLD)
			state = Roster.title(e.kind,e.tier)
			if Roster.damage_cap(e)<=0.0:
				state = "护盾"
				_guard_mark(Vector2(814,153))
			elif e.guard>0:
				state = "减伤"
		if wind:
			var attack := Roster.tell(e)
			if not attack.is_empty(): state = attack
		elif e.kind==3 and e.hp<e.max_hp*0.5:
			state = "狂暴"
		_fit_text(state,Vector2(1145,153),113,30 if touch_mode else 23,GOLD if wind else LIGHT)
		if wind:
			var charge := clampf(e.wind,0,1) if e.state==World.Act.WIND else 1.0
			_meter(Rect2(794,172,290,10),charge,GOLD)
			_diamond(Vector2(794+290*charge,177),6,ICE)
		draw_set_transform(Vector2.ZERO)
	if coronation>0.0 and w.boss and Roster.is_boss(w.boss.kind):
		var glide := smoothstep(0.0,0.26,coronation)
		var center := Vector2(960+roundf(lion_offset),211)
		var tone := Color(GOLD,glide)
		var label := Roster.title(w.boss.kind,sun_phase)
		_cut(Rect2(center-Vector2(129,22),Vector2(258,44)),Color(0.16,0.049,0.04,0.9*glide),14)
		_text(Roster.NAMES[w.boss.kind]+"  ·  "+label,center,24,Color(LIGHT,glide),false,false,3)
		for side in [-1,1]:
			for i in 3:
				var a := center+Vector2(side*(118+i*6),9-i*8)
				draw_line(a,a+Vector2(side*14,-11),tone,4.0,true)
				draw_line(a+Vector2(side*14,-11),a+Vector2(side*(27+glide*(46+i*15)),-11),tone,3.0,true)
	elif wave_blink > 0.0 and not w.boss:
		var a := smoothstep(0.0,0.38,wave_blink)
		var at := Vector2(960,195+(wave_blink*6 if room_motion else 0))
		for s in [-1,1]:
			draw_line(at+Vector2(194*s,0),at+Vector2((194+54*a)*s,0),Color(GOLD,a),2)
			draw_circle(at+Vector2(194*s,0),4,Color(GOLD,a))
		_text(w.wave_name()+"    /    第 %d 波"%(w.wave+1),at,35,Color(LIGHT,a),false,false,9)
	_first_steps()
	_slots(Vector2(960+roundf(tray_offset),1007),false,103,true)
	_thumbstick()

func _upgrade() -> void:
	_night()
	_festival()
	_sign(Vector2(960,98+reveal(0)*0.5),"强化选择")
	var b := w.gear
	_panel(Rect2(856,143,208,48),Color("084038"),GOLD)
	_text("LV. %02d  >  %02d" % [b.level,b.level+1],Vector2(960,167),28 if touch_mode else 24,ICE,true)
	var suggested := Advice.suggested(w) if guidance else -1
	var link := suggested
	for i in b.choices.size():
		var id := b.choices[i]
		var info: Array = Build.MODS[id]
		var r := Rect2(221+i*504+(3-b.choices.size())*252,248,470,551)
		if touch_mode:
			r = Rect2(97+i*586+(3-b.choices.size())*293,243,554,568)
		var entrance := reveal(i)
		var lit := _zone(r.grow_individual(0,30,0,36+entrance),"choice",i)
		var focus := id==suggested
		if lit:
			link = id
		var hue: Color = HUES[id]
		var rim := JADE if lit else (GOLD if focus else Color("b59154"))
		r.position.y += entrance - (12*focus_time if lit and room_motion else 0.0)
		if room_motion and lit and pressed_key=="choice"+str(i):
			r.position.y += 7
		var p := r.get_center()
		if lit or focus:
			_cut(r.grow(7),Color(rim,0.24),24)
			_glow(p-Vector2(0,275),Vector2(550,140),Color(rim,0.66))
		_enamel(r.grow(-3),Color("1a2d41").lerp(hue.darkened(0.75),0.42),Color("071124"),17)
		_frame(r,lit,focus)
		_glow(p-Vector2(0,113),Vector2(453,349),Color(hue,0.48))
		_pad(p-Vector2(0,6),232,hue)
		_icon(_picture(1,id),p-Vector2(0,134+(sin(clock*2+i)*4 if room_motion else 0)),251 if lit else 238)
		if focus:
			var wide := 388 if touch_mode else 300
			_panel(Rect2(p.x-wide*0.5,p.y-301,wide,55),Color("084438"),GOLD)
			_fit_text(Advice.reason(w,id),p-Vector2(0,274),wide-29,31 if touch_mode else 25,LIGHT)
		if b.modules[id]>0:
			_text("×%d"%b.modules[id],p+Vector2(164,-185),32 if touch_mode else 23,LIGHT,false,false,4)
		_text(info[0],p+Vector2(0,16),46 if touch_mode else 41,LIGHT,false,false,6)
		draw_line(p+Vector2(-166,53),p+Vector2(166,53),Color(rim,0.62),2)
		_two_lines(info[1],p+Vector2(0,102),r.size.x-48,34 if touch_mode else 25)
		var label := Advice.label(b,id)
		if Build.MATCHES.has(id) and not focus:
			var paired := b.partner(id)
			if paired>=0:
				label += "   ·   "+Build.WEAPONS[paired][0]
			elif id in [Build.Chip.SNOW,Build.Chip.SHATTER] and b.modules[Build.Chip.LION]:
				label += "   ·   "+Build.MODS[Build.Chip.LION][0]
		_fit_text(label,p+Vector2(0,164),r.size.x-55,30 if touch_mode else 23,DIM)
		for k in 2:
			var pos := p+Vector2((k-0.5)*(264 if touch_mode else 204),216)
			var wide := 205 if touch_mode else 164
			_panel(Rect2(pos-Vector2(wide*0.5,25),Vector2(wide,50)),Color("104541") if k else DARK,EDGE if k else Color("475864"),2)
			_fit_text(Advice.stat(b,id,k==1),pos,wide-14,31 if touch_mode else 23,JADE if k else LIGHT)
		_text("→",p+Vector2(0,216),34 if touch_mode else 27,GOLD)
		if touch_mode:
			_panel(Rect2(p.x-108,p.y+261,216,59),JADE if lit else GOLD,LIGHT,2)
			_text("选取",p+Vector2(0,289),33,INK)
		else:
			_panel(Rect2(p.x-40,p.y+250,80,56),GOLD,LIGHT,2)
			_text(str(i+1),p+Vector2(0,277),34,INK,true)
		if room_motion and (lit or focus):
			_twinkle(p+Vector2(92,-224),7+sin(clock*5)*4,LIGHT)
	_cut(Rect2(292,881,1336,145),LACQUER,18)
	_border(Rect2(292,881,1336,145),Color("ab905d"),18)
	_health(Vector2(325,895))
	_text("已装备",Vector2(872,951),34 if touch_mode else 26,LIGHT)
	_slots(Vector2(1286,952),false,104,false,link)

func _goods(i: int, r: Rect2) -> void:
	var b := w.gear
	var id := b.offers[i]
	if not b.locked[i]:
		r.position.y += clampf(reveal(i)+reveal(i,true),-4.0,17.0)
	var p := r.get_center()
	var lit := r.has_point(pointer) or keyboard in ["buy"+str(i),"lock"+str(i),"fuse"+str(i),"inspect"+str(i),"sample"+str(i)]
	if id < 0:
		_panel(r.grow(-7),Color("09151e"),Color("34484b"))
		_border(r.grow(-4),Color("43505b"),16)
		if stamps[i]>=0:
			draw_set_transform(p-Vector2(0,56))
			if stamps[i]<GUN_COUNT:
				draw_texture_rect(_picture(0,stamps[i]),Rect2(-95,-63,190,126),false,Color(0.68,0.87,0.86,0.46))
			else:
				draw_texture_rect(_picture(1,stamps[i]-GUN_COUNT),Rect2(-69,-69,138,138),false,Color(0.68,0.87,0.86,0.46))
			draw_set_transform(Vector2.ZERO)
		draw_set_transform(p+Vector2(0,20),-0.10)
		_panel(Rect2(-94,-35,188,70),Color("0f3034"),JADE,3)
		_text("已购入",Vector2.ZERO,31,JADE)
		draw_set_transform(Vector2.ZERO)
		_text("刷新后补货",p+Vector2(0,139),32 if touch_mode else 23,DIM)
		return
	if touch_mode:
		# Inspecting the artwork never spends batteries. Keep the comparison
		# visible after the finger lifts, including on disabled offers.
		_zone(Rect2(r.position+Vector2(15,16),Vector2(r.size.x-186,118)),"sample",i)
		_zone(Rect2(r.position+Vector2(15,134),Vector2(r.size.x-30,r.size.y-279)),"inspect",i)
		lit = lit or (inspecting==i and mouse_key.is_empty() and keyboard.is_empty())
	var gun := id<Build.WEAPONS.size()
	var mod := id-Build.WEAPONS.size()
	var info: Array = Build.WEAPONS[id] if gun else Build.MODS[mod]
	var hue: Color = TONES[id] if gun else HUES[mod]
	var match_index := b.match_base(id)
	var full := gun and b.guns.size()==Build.CAPACITY
	var fusion := full and match_index>=0
	var possible := not full or fusion if gun else b.allowed(mod)
	var price := b.offer_price(id)
	var gap := price-b.coins
	if lit and mouse_key != "lock"+str(i):
		pointed = id
		if gun and possible and gap<=0:
			preview_slot = match_index if fusion else b.guns.size()
	_enamel(r.grow(-3),Color("12363d") if lit else (Color("352821") if b.locked[i] else Color("132237")),Color("071123"),17)
	_frame(r,lit,b.locked[i] or match_index>=0)
	for side in [-1,1]:
		_waves(p+Vector2(184*side,-11),1.2,Color(SILK,0.12),-side)
	if b.locked[i]:
		_glow(p-Vector2(98,134),Vector2(236,226),Color("ffc26b54"))
		_coin_moon(p-Vector2(98,134),60,Color("ffd99645"))
	var pedestal := p-Vector2(67,91) if touch_mode else p-Vector2(0,14)
	_glow(pedestal-Vector2(0,84),Vector2(345,214),Color(hue,0.27))
	_pad(pedestal,187 if touch_mode else 214,hue)
	var art := pedestal-Vector2(0,77+(sin(clock*2+i)*3+6*(1-fade) if room_motion else 0))
	if gun:
		_weapon(art,id,(218 if touch_mode else 246)+(16 if lit else 0))
	else:
		_icon(_picture(1,mod),art,(148 if touch_mode else 161)+(9 if lit else 0))
	if match_index>=0:
		var tag := Rect2(r.end.x-164,r.position.y+138,137,51) if touch_mode else Rect2(r.position+Vector2(47,34),Vector2(112,41))
		_panel(tag,Color("512c13"),GOLD,2)
		_text("升 "+Build.STARS[b.guns[match_index].rank+1]+" 阶" if fusion else "可合成",tag.get_center(),28 if touch_mode else 21,GOLD)
	var lock_area := Rect2(r.end.x-164,r.position.y+26,137,102) if touch_mode else Rect2(r.end.x-141,r.position.y+32,97,45)
	_button(lock_area,"解锁" if b.locked[i] else "锁定","lock",i,b.locked[i],true,31 if touch_mode else 20)
	_text(info[0],p+Vector2(0,-63 if touch_mode else 29),38 if touch_mode else 34,LIGHT,false,false,5)
	if touch_mode:
		_two_lines(info[1],p+Vector2(0,14),r.size.x-38,32,VELLUM)
	else:
		_fit_text(info[1],p+Vector2(0,80),r.size.x-20,23,DIM)
	var stats := Rect2(p+Vector2(-192,73),Vector2(384,54)) if touch_mode else Rect2(p+Vector2(-173,108),Vector2(346,49))
	_cut(stats,DARK,9)
	var detail: String
	if gun:
		var trial := Build.Mount.new(id)
		var base := b.damage(trial)
		if fusion:
			var equipped := b.guns[match_index]
			trial.rank = equipped.rank+1
			detail = "首击 %.1f → %.1f" % [b.damage(equipped),b.damage(trial)]
		else:
			detail = "首击 %.1f   间隔 %.2f 秒" % [base,b.interval(trial)]
	else:
		detail = ("%s  %s → %s" % [Advice.label(b,mod),Advice.stat(b,mod,false),Advice.stat(b,mod,true)]) if possible else b.requirement(mod)
		if touch_mode and possible:
			detail = Advice.label(b,mod)+"  "+Advice.stat(b,mod,true)
	_fit_text(detail,stats.get_center(),stats.size.x-9,30 if touch_mode else 21,GOLD if match_index>=0 else JADE)
	var label := ("购入合成   " if fusion else "购买   ")+str(price)
	if fusion and b.guns[match_index].rank==1:
		label = "升 Ⅲ 阶   %d" % price
	if not possible:
		label = "枪位已满" if gun else b.requirement(mod)
	elif gap>0:
		label = "还差 %d 枚电池" % gap
	var purchase := Rect2(p.x-174,p.y+141,348,120) if touch_mode else Rect2(p.x-146,p.y+166,292,66)
	_button(purchase,label,"fuse" if fusion else "buy",i,true,possible and gap<=0,33 if touch_mode else 26)

func _route_marks(at: Vector2, wave: int) -> void:
	for mark in World.DURATION.size():
		var p := at+Vector2(mark*24,0)
		var tint := JADE if mark<=wave else Color("506575")
		if World.Campaign.champion(w.station,mark)>=0:
			tint = GOLD if mark<=wave else Color("bd8152")
			_diamond(p,7,tint)
		else:
			draw_rect(Rect2(p-Vector2(7,2),Vector2(14,4)),tint)
		if mark==wave+1:
			draw_circle(p,9+(sin(clock*5) if room_motion else 0.0),LIGHT,false,1.5,true)

func _shop() -> void:
	_night()
	_festival()
	var b := w.gear
	_sign(Vector2(360,100),"夜市补给" if w.station==0 else "航行补给",437,57)
	if touch_mode:
		_button(Rect2(566,44,221,112),"撤回交易","undo",0,false,not b.undo_state.is_empty(),32)
	else:
		_clerk(Vector2(692,101),175)
		_rule(Vector2(611,165),161)
	_text("第 %d 波完成" % (w.wave+1),Vector2(832,71),35 if touch_mode else 32,LIGHT,false,true,6)
	_text("击破 %d    ·    电池已回收" % w.wave_kills,Vector2(832,117),29 if touch_mode else 23,DIM,false,true,4)
	_route_marks(Vector2(837,159),w.wave)
	_cut(Rect2(1255,63,209,84),INK,15)
	_border(Rect2(1255,63,209,84),EDGE,15)
	_chip(Vector2(1307,106),1.54)
	_text(str(b.coins),Vector2(1392,106),42,JADE,true)
	var refresh := "刷新  [R]   −%d" % b.reroll_cost if b.reroll_cost else "免费刷新  [R]"
	if touch_mode:
		refresh = "刷新   −%d" % b.reroll_cost if b.reroll_cost else "免费刷新"
	var can_refresh := b.can_reroll()
	if not can_refresh:
		refresh = "差 %d 枚电池"%(b.reroll_cost-b.coins) if b.coins<b.reroll_cost else "暂无可刷新商品"
	_button(Rect2(1489,43,321,117) if touch_mode else Rect2(1489,64,308,83),refresh,"refresh",0,false,can_refresh,33 if touch_mode else 26)
	pointed = -1
	preview_slot = -1
	for i in b.offers.size():
		var r := Rect2(106+i*430,183,418,552) if touch_mode else Rect2(111+i*430,196,408,533)
		_goods(i,r)
	_enamel(Rect2(111,763,1698,242),Color("142538"),Color("081425"),18)
	_border(Rect2(111,763,1698,242),Color("b39a6d"),18)
	_edging(Rect2(111,763,1698,242),SILK)
	_text("已装备    %d / 6" % b.guns.size(),Vector2(156,815),33 if touch_mode else 29,LIGHT,false,true)
	if touch_mode:
		_text("点武器可合成或出售",Vector2(622,816),30,DIM)
	else:
		_button(Rect2(559,789,269,50),"撤回交易   Ctrl+Z","undo",0,false,not b.undo_state.is_empty(),21)
	_slots(Vector2(493,916),true,112,false,pointed-GUN_COUNT)
	if selected>=0 and selected < b.guns.size():
		var g := b.guns[selected]
		var pair := b.pair(selected)
		var detail := "首击 %.1f    间隔 %.2f 秒" % [b.damage(g),b.interval(g)]
		if pair>=0:
			var trial := Build.Mount.new(g.kind)
			trial.rank = g.rank+1
			detail = "合成后首击 %.1f → %.1f" % [b.damage(g),b.damage(trial)]
		_text(Build.WEAPONS[g.kind][0]+" "+Build.STARS[g.rank],Vector2(1141,807),34 if touch_mode else 29)
		_fit_text(detail,Vector2(1141,851),475,30 if touch_mode else 23,JADE)
		var merge_zone := Rect2(893,882,235,102) if touch_mode else Rect2(916,908,213,60)
		var sale_zone := Rect2(1151,882,235,102) if touch_mode else Rect2(1153,908,213,60)
		_button(merge_zone,"合成升阶" if pair>=0 else ("已满阶" if g.rank==2 else "缺同阶武器"),"merge",selected,false,pair>=0,30 if touch_mode else 23)
		_button(sale_zone,"出售  +%d"%b.refund(selected) if b.guns.size()>1 else "保留最后一把","sell",selected,false,b.guns.size()>1,30 if touch_mode else 23)
	elif pointed>=GUN_COUNT:
		var mod := pointed-GUN_COUNT
		var gun := b.partner(mod)
		if gun>=0:
			_weapon(Vector2(989,883),gun,144)
		else:
			_icon(_picture(1,mod),Vector2(989,883),116)
		var why := Advice.reason(w,mod)
		if why.is_empty(): why = Advice.label(b,mod)
		var label := Advice.stat(b,mod,false)+" → "+Advice.stat(b,mod,true)
		if not b.allowed(mod):
			why = b.requirement(mod)
			label = "找到适配武器后可购买"
			if why!=b.weapon_requirement(mod):
				label = "解锁并刷新可换货" if b.locked[Build.MOD_SLOT] else "刷新可换货"
		_fit_text(why,Vector2(1220,849),374,33 if touch_mode else 26,GOLD)
		_fit_text(label,Vector2(1220,913),374,30 if touch_mode else 23,JADE)
	elif preview_slot>=0:
		var replace := preview_slot if b.guns.size()==Build.CAPACITY else -1
		var change := "升至 %s 阶" % Build.STARS[b.guns[replace].rank+1] if replace>=0 else "装入新枪"
		_weapon(Vector2(986,885),pointed,139)
		_text("第 %d 格  ·  %s" % [preview_slot+1,change],Vector2(1217,849),32 if touch_mode else 26,GOLD)
		_fit_text("首击合计  %.1f → %.1f" % [b.volley(),b.volley(-1,pointed,replace)],Vector2(1217,913),377,30 if touch_mode else 23,JADE)
	elif pointed>=0:
		_text(Build.WEAPONS[pointed][0],Vector2(1142,831),32 if touch_mode else 26,GOLD)
		_two_lines(Build.action_note(pointed,0),Vector2(1142,914),490,31 if touch_mode else 24,ICE)
	else:
		var pair := -1
		for i in b.guns.size():
			if b.pair(i)>=0:
				pair = i
				break
		if pair>=0:
			var g := b.guns[pair]
			_weapon(Vector2(1002,869),g.kind,106)
			_text("+",Vector2(1078,869),32,GOLD,true)
			_weapon(Vector2(1158,869),g.kind,106)
			_text("→  "+Build.STARS[g.rank+1],Vector2(1294,869),32,JADE)
			_text("选中带「合」的武器即可升阶",Vector2(1142,939),30 if touch_mode else 23,LIGHT)
		else:
			var kind: int = World.Campaign.scout(w.station,w.wave+1)
			_icon(_picture(2,kind),Vector2(987,883),143)
			_fit_text("下一波  ·  "+w.wave_name(w.wave+1),Vector2(1223,832),353,32 if touch_mode else 26,GOLD)
			_two_lines(Roster.TAGS[kind] if Roster.is_boss(kind) else Roster.HINTS[kind],Vector2(1223,909),353,30 if touch_mode else 23,DIM)
	_button(Rect2(1439,817,327,132) if touch_mode else Rect2(1439,833,327,101),"下一波    ›","next",0,true,true,40 if touch_mode else 37)
	var hint := "选中武器可出售或合成    ·    锁定会保留商品    ·    未花完的电池可留到下波"
	if touch_mode:
		hint = "点卡面预览   ·   锁定可保留商品   ·   刷新后无法撤回交易"
	if selected>=0:
		hint = "再点一次取消选择" if touch_mode else "右键或 Esc 取消选择"
	if not keyboard.is_empty():
		hint = "方向键 / Tab 切换    ·    回车确认    ·    Esc 取消选择"
	if pointed>=0 and b.coins>=b.offer_price(pointed) and ((pointed<GUN_COUNT and (b.guns.size()<6 or b.match_base(pointed)>=0)) or (pointed>=GUN_COUNT and b.allowed(pointed-GUN_COUNT))):
		hint = "购入后剩余 %d 枚电池" % (b.coins-b.offer_price(pointed))
		if pointed<GUN_COUNT and b.guns.size()<6 and b.match_base(pointed)>=0:
			hint += "    ·    购入后选中同阶武器，可合成或保留双枪"
	if pointed>=GUN_COUNT and b.allowed(pointed-GUN_COUNT):
		hint += "    ·    每购一件强化，后续强化价格 +%d" % Build.MOD_INCREMENT
	elif preview_slot>=0 and b.match_base(pointed)<0:
		hint += "    ·    每枪计一次基础命中，不含暴击、连锁和持续伤害"
	if mouse_key.begins_with("lock"):
		var index := mouse_key.right(1).to_int()
		hint = "锁定后，刷新时会保留这件商品" if w.wave+2==World.DURATION.size() else "锁定后，刷新和进入下个商店都会保留这件商品"
		if b.locked[index]:
			hint = "解锁后，刷新时不再保留这件商品"
		if w.wave+3==World.DURATION.size() and b.offers[index]==GUN_COUNT+Build.Chip.ABACUS:
			hint = "翡翠算盘仅在本店刷新时保留，末次补给自动换货"
	elif mouse_key=="refresh0":
		hint = "补齐空位，换掉未锁定的商品    ·    刷新后无法撤回上笔交易"
	elif mouse_key.begins_with("merge"):
		hint = "两把同阶武器合为一把    ·    腾出 1 个枪位    ·    不消耗电池"
	elif (mouse_key.begins_with("sell") or touch_mode) and selected>=0 and selected<b.guns.size() and b.guns.size()>1:
		hint = "出售后共有 %d 枚电池" % (b.coins+b.refund(selected))
		hint += "    ·    可撤回交易" if touch_mode else "    ·    可按 Ctrl+Z 撤回"
		var lost := b.severed_by_sale(selected)
		if not lost.is_empty():
			var names := lost.split("、")
			if names.size()>4: lost = "%s 等 %d 项强化"%[names[0],names.size()]
			hint = lost+" 将暂停联动    ·    "+hint
	elif mouse_key=="undo0":
		hint = "还原最近一笔交易，其他商品的锁定状态保持不变"
	elif mouse_key=="next0":
		hint = "未花完的电池可以带走    ·    下一波开始后无法撤回交易"
	elif preview_slot>=0 and b.guns.size()==Build.CAPACITY:
		if b.guns[preview_slot].rank==1:
			hint += "    ·    按两把 Ⅰ 阶的价格，将第 %d 格升至 Ⅲ 阶" % (preview_slot+1)
		else:
			hint += "    ·    直接升级第 %d 个枪位，不占新位置" % (preview_slot+1)
	if banner_time>0 and (not touch_mode or (selected<0 and inspecting<0)):
		hint = banner
	_fit_text(hint,Vector2(960,1040),1740,31 if touch_mode else 23,LIGHT,6)
	_trade_fx()

func _module_slot(slot: int) -> Rect2:
	if touch_mode:
		return Rect2(159+(slot%8)*119,513+(slot/8)*115,109,105)
	return Rect2(271+(slot%8)*102,615+(slot/8)*81,94,77)

func _pause_touch_buttons() -> void:
	_button(Rect2(1170,173,609,125),"继续战斗","pause",0,true,true,40)
	_button(Rect2(1170,320,294,110),"声音   "+("关" if mute else "开"),"mute",0,false,true,35)
	_button(Rect2(1485,320,294,110),"画质   "+("流畅" if soft else "精致"),"quality",0,false,true,35)
	_button(Rect2(1170,450,294,110),"镜头震动   "+("开" if tremor else "关"),"shake",0,false,true,34)
	_button(Rect2(1485,450,294,110),"战术提示   "+("开" if guidance else "关"),"guidance",0,false,true,34)
	_button(Rect2(1170,580,294,110),"界面动效   "+("开" if room_motion else "关"),"motion",0,false,true,34)
	_button(Rect2(1485,580,294,110),"切换全屏","fullscreen",0,false,true,34)
	var restart := release_action=="retry" and clock<confirm_until
	var leave := release_action=="home" and clock<confirm_until
	_button(Rect2(1170,730,609,108),"再点一次，重新开局" if restart else "重新开始","retry",0,restart,true,34)
	_button(Rect2(1170,858,609,108),"再点一次，结束本局" if leave else "返回首页","home",0,leave,true,34)

func _pause() -> void:
	var b := w.gear
	var panel := Rect2(96,83,1734,927) if touch_mode else Rect2(177,138,1566,802)
	_enamel(panel,Color("12253a"),Color("081327"),21)
	_border(panel,SILK,21)
	_edging(panel,SILK)
	_sign(Vector2(960,panel.position.y+3),"战斗暂停",420,52)
	_health(Vector2(155,173) if touch_mode else Vector2(265,250))
	var shift := Vector2(857,204) if touch_mode else Vector2(932,276)
	_text(w.wave_name()+"   /   第 %d 波" % (w.wave+1),shift,33 if touch_mode else 25,GOLD)
	_text("击破  %d" % b.kills,shift+Vector2(0,51),34,LIGHT)
	_text("已装强化",Vector2(158,471) if touch_mode else Vector2(270,583),33 if touch_mode else 28,LIGHT,false,true)
	_text("移速 %.2f   ·   暴击 %d%%   ·   拾取 %.2f m"%[w.speed(),roundi(w.chance()*100),b.pickup_radius()],Vector2(773,471) if touch_mode else Vector2(871,583),30 if touch_mode else 23,JADE)
	var slot := 0
	var review := part_detail
	var installed: Array[int] = []
	for id in b.modules.size():
		if b.modules[id]>0:
			installed.append(id)
	var pages := ceili(installed.size()/16.0)
	detail_page = clampi(detail_page,0,maxi(0,pages-1))
	installed = installed.slice(detail_page*16,detail_page*16+16)
	for id in installed:
		var r := _module_slot(slot)
		var hovered := _zone(r,"review",id)
		if hovered or review < 0:
			review = id
		slot += 1
	var tray := Vector2(628,364) if touch_mode else Vector2(675,461)
	var pitch := 154 if touch_mode else 134
	var gun := weapon_detail
	if mouse_key.begins_with("review"):
		gun = -1
	elif mouse_key.begins_with("weapon"):
		gun = mouse_key.trim_prefix("weapon").to_int()
	if gun>=b.guns.size():
		gun = -1
	if gun>=0:
		review = -1
	_slots(tray,false,pitch,false,review)
	# Resolve hover and keyboard focus before drawing any fallback selection.
	slot = 0
	for id in installed:
		var r := _module_slot(slot)
		var linked := gun>=0 and Build.fits(id,b.guns[gun].kind,b.guns[gun].rank)
		_panel(r,Color("08473f") if linked else PANEL,GOLD if review==id else (JADE if linked else EDGE),3 if linked else 2)
		_icon(_picture(1,id),r.get_center(),98 if touch_mode else 79)
		if not b.weapon_requirement(id).is_empty():
			_cut(r.grow(-4),Color("05102199"),10)
			_text("暂停",r.get_center(),29 if touch_mode else 23,GOLD,false,false,4)
		if b.modules[id]>1:
			_text("×%d"%b.modules[id],r.end-Vector2(23,16),26 if touch_mode else 18,LIGHT,false,false,5)
		slot += 1
	var text_at := Vector2(628,797) if touch_mode else Vector2(677,815)
	if gun>=0:
		var g := b.guns[gun]
		var label := "%s %s   ·   首击 %.1f   ·   间隔 %.2f 秒"%[Build.WEAPONS[g.kind][0],Build.STARS[g.rank],b.damage(g),b.interval(g)]
		_fit_text(label,text_at,879,34 if touch_mode else 26,ICE)
	elif review>=0:
		var label: String = Build.MODS[review][0]+"   ·   "+Build.MODS[review][1]
		var missing := b.weapon_requirement(review)
		if not missing.is_empty():
			label = Build.MODS[review][0]+" 暂停联动   ·   "+missing
		_fit_text(label,text_at,953 if touch_mode else 814,34 if touch_mode else 25,GOLD if not missing.is_empty() else LIGHT)
	if installed.is_empty():
		_text("拾取电池，升级后选择强化",Vector2(tray.x,614 if touch_mode else 675),33 if touch_mode else 27,DIM)
		if gun<0:
			_text("选择武器，查看首击与开火间隔",text_at,31 if touch_mode else 24,ICE)
	if pages>1:
		_page_keys(Vector2(368,922) if touch_mode else Vector2(456,881),detail_page,pages,"details")
	var x := (848 if touch_mode else 874) if pages>1 else int(tray.x)
	var stats := "首击合计 %.1f    ·    %s" % [b.volley(),Advice.stat(b,0,false)]
	_fit_text(stats,Vector2(x,922 if touch_mode else 880),510 if touch_mode else 425,31 if touch_mode else 22,DIM)
	if touch_mode:
		_pause_touch_buttons()
	else:
		_button(Rect2(1190,246,450,79),"继续战斗","pause",0,true,true,31)
		_button(Rect2(1190,349,450,63),"声音     "+("关" if mute else "开"),"mute")
		_button(Rect2(1190,429,450,63),"画质     "+("流畅" if soft else "精致"),"quality")
		_button(Rect2(1190,509,450,63),"镜头震动     "+("开" if tremor else "关"),"shake")
		_button(Rect2(1190,589,218,63),"战术提示  "+("开" if guidance else "关"),"guidance",0,false,true,23)
		_button(Rect2(1422,589,218,63),"界面动效  "+("开" if room_motion else "关"),"motion",0,false,true,23)
		_button(Rect2(1190,694,450,63),"重新开始","retry")
		_button(Rect2(1190,774,450,63),"返回首页","home")
		_text("F11 全屏    ·    滚轮缩放    ·    战斗中 Tab 全景    ·    M 静音",Vector2(960,991),24,DIM,false,false,5)
	for i in b.guns.size():
		var p := tray+Vector2((i-2.5)*pitch,0)
		var r := Rect2(p-Vector2(pitch-8,pitch*0.79)*0.5,Vector2(pitch-8,pitch*0.79))
		if _zone(r,"weapon",i) or gun==i:
			_border(r,JADE,10,3.0)

func _ending() -> void:
	_night()
	var win := w.phase==World.Phase.CLEARED
	_festival()
	var b := w.gear
	var elapsed := floori(w.elapsed)
	var tone := JADE if win else SILK
	var total := b.total_damage()
	var active := Build.WEAPONS.keys().filter(func(id): return b.damage_for(id)>0.0)
	active.sort_custom(func(a,c): return b.damage_for(a)>b.damage_for(c))
	var bounds := Rect2(752,126,1010,692)
	if win:
		_celebration()
	_enamel(bounds,Color("0e1d33e9"),Color("081526ee"),23)
	_border(bounds,Color("b19463"),23)
	_edging(bounds,SILK)
	_glow(Vector2(440,453),Vector2(716,630),Color(tone,0.21))
	draw_arc(Vector2(440,449),217,0,TAU,96,Color(tone,0.23),2,true)
	draw_arc(Vector2(440,449),226,-1.8,3.85,89,Color(tone,0.39),1.6,true)
	_glow(Vector2(440,668),Vector2(480,58),Color(tone,0.46))
	_portrait(Rect2(71,196,738,492))
	_text("守卫成功" if win else "机甲离线",Vector2(440,143),62,SILK,false,false,6)
	_route_marks(Vector2(272,211),w.wave if win else w.wave-1)
	var cause: String = "击败"+w.wave_name() if win else (Advice.HAZARDS[w.last_hit] if w.last_hit>=0 else w.wave_name())
	_text(World.Stations.NAMES[w.station]+"  ·  第 %d 波"%(w.wave+1),Vector2(440,696),33 if touch_mode else 28,tone,false,false,5)
	_text(cause if win else "败于"+cause,Vector2(440,749),36 if touch_mode else 31,LIGHT,false,false,5)
	if not win and w.last_hit>=0:
		_fit_text(Advice.HINTS[w.last_hit],Vector2(440,801),582,30 if touch_mode else 24,SILK,5)
	for i in 4:
		var x := 893+i*243
		_text(["击破","战斗时长","等级","有效伤害"][i],Vector2(x,195),31 if touch_mode else 25,VELLUM)
		_text([str(b.kills),"%02d:%02d"%[elapsed/60,elapsed%60],str(b.level),str(roundi(total))][i],Vector2(x,252),44,LIGHT,true)
	_rule(Vector2(814,310),888)
	if active.is_empty():
		_text("本局尚未命中",Vector2(1257,529),34 if touch_mode else 27,DIM)
	var pages := ceili(active.size()/6.0)
	result_page = clampi(result_page,0,maxi(0,pages-1))
	var part := active.slice(6*result_page,6*result_page+6)
	for j in part.size():
		var i: int = part[j]
		var y := 358+j*59
		var share := b.damage_for(i)/total
		var top := j==0 and result_page==0
		if top:
			_cut(Rect2(793,y-28,928,55),Color("f1af4517"),12)
			_diamond(Vector2(801,y),8,GOLD)
		_weapon(Vector2(859,y),i,91.0)
		_text(Build.WEAPONS[i][0],Vector2(998,y),31 if touch_mode else 24,SILK if top else LIGHT)
		var progress := smoothstep(0.044*j,0.39+0.044*j,age) if room_motion else 1.0
		_meter(Rect2(1092,y-9,323,18),share*progress,TONES[i])
		_text(str(roundi(b.damage_for(i))),Vector2(1502,y),31 if touch_mode else 25,LIGHT,true)
		_text("%.1f%%"%(share*100),Vector2(1648,y),31 if touch_mode else 24,TONES[i].lightened(0.25),true)
	_page_keys(Vector2(1257,747),result_page,pages,"ledger")
	if pages<=1 and not active.is_empty():
		_text("伤害占比    ·    同名武器合计",Vector2(1257,750),28 if touch_mode else 22,VELLUM)
	_slots(Vector2(538,918),false,116)
	_button(Rect2(1000,856,418,127),"再来一局   ›" if win else "重试本局   ›","retry",0,true,true,38 if touch_mode else 35)
	_button(Rect2(1444,856,309,127),"返回首页","home",0,false,true,35 if touch_mode else 30)

var _trim_epoch := -1

func _draw() -> void:
	zones.clear()
	if transaction_pending:
		inspecting = -1
	transaction_pending = false
	if illustrations.size()>24: page_epoch += 1
	if not w:
		return
	if menu:
		if chart:
			_atlas()
		elif book:
			_library()
		else:
			_title()
	elif pause:
		draw_rect(VIEW,Color(0.012,0.022,0.055,0.52+0.22*fade))
		_pause()
	elif w.phase == World.Phase.FIGHT:
		_fight()
	elif w.phase == World.Phase.CHOICE:
		_upgrade()
	elif w.phase == World.Phase.SHOP:
		_shop()
	else:
		_ending()
	if _trim_epoch!=page_epoch:
		_trim_pictures()
		_trim_epoch = page_epoch
	if not keyboard.is_empty() and not zones.any(func(z): return z.key==keyboard):
		keyboard = ""
	if banner_time>0 and w.phase!=World.Phase.SHOP:
		_text(banner,Vector2(960,896),28,GOLD,false,false,7)
