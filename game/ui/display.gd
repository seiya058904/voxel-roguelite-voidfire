extends "motion.gd"
## Draw and hit-test the same surfaces in design coordinates.
const World := preload("res://battle/world.gd")
const Build := preload("res://battle/build.gd")
const Advice := preload("advice.gd")
const Effects := preload("res://battle/effects.gd")
const LOGO := preload("logo.png")
var guidance := true
var prediction_at := -1.0
var predicted := Vector3.ZERO
var camera: Camera3D
var effects: Effects
var version: String = ProjectSettings.get_setting("application/config/version","")
var pointed := -1
var part_detail := -1
var recent: Array[Dictionary] = []
var pickup_count := 0
var pickup_time := 0.0
var shown_coins := 0
var previous_hp := 0
var tray_offset := 0.0
var lion_offset := 0.0
signal command(key: String, n: int)
signal hover
var keyboard := ""
var demo := false
var w: World
var menu := true
var pause := false
var mute := false
var soft := false
var tremor := true
var starting := 0
var selected := -1
var fade := 0.0
var pointer := Vector2(-1,-1)
var cursor_at := Vector2(-1,-1)
var preview_slot := -1
var zones: Array[Dictionary] = []
var banner := ""
var banner_time := 0.0
var mouse_key := ""
var pressed_key := ""
var pressed_at := Vector2.ZERO
var hurt := 0.0
var wave_blink := 0.0
var coronation := 0.0
var sun_phase := 0
var focus_time := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_theme()
	_sync_cursor()
	get_viewport().size_changed.connect(_sync_cursor)
	get_window().mouse_exited.connect(_leave_window)
	get_window().focus_exited.connect(_leave_window)

func _sync_cursor() -> void:
	cursor_at = get_local_mouse_position()

func _leave_window() -> void:
	cursor_at = Vector2(-100,-100)
	pressed_key = ""

func notify(value: String, seconds := 1.5) -> void:
	banner = value
	banner_time = seconds

func changed() -> void:
	prediction_at = -1.0
	coronation = 0.0
	reset_motion()
	keyboard = ""
	pressed_key = ""
	mouse_key = ""
	zones.clear()
	fade = 0.0
	selected = -1
	part_detail = -1
	recent.clear()
	pickup_time = 0
	pickup_count = 0
	if w:
		shown_coins = w.gear.coins
		previous_hp = w.gear.hp
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	banner_time = 0.0
	# _process schedules the draw before presentation. Redrawing from physics
	# as well would lay out the whole shop twice on the first visible frame.

func _process(dt: float) -> void:
	clock += dt
	advance_motion(dt)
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
		if previous_hp != w.gear.hp:
			var delta := w.gear.hp-previous_hp
			popup("%+d"%delta,w.player+Vector3.UP*2.04,JADE if delta>0 else RED,true)
			previous_hp = w.gear.hp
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
	if z.action=="review":
		part_detail = z.n
		return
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

func _input(event: InputEvent) -> void:
	if demo:
		return
	# Do not apply a second press to an offer that has yet to be drawn.
	if transaction_pending and w and w.phase==World.Phase.SHOP:
		if event is InputEventMouseButton or (event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_R,KEY_Z]):
			pressed_key = ""
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		pressed_key = ""
	if event is InputEventKey and _navigate(event):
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


func _zone(r: Rect2, action: String, n := 0) -> bool:
	var id := action+str(n)
	zones.append({"bounds":r,"key":id,"action":action,"n":n})
	return r.has_point(pointer) or keyboard==id

func _button(r: Rect2, title: String, action: String, n := 0, primary := false, enabled := true, px := 26) -> void:
	var lit := enabled and _zone(r,action,n)
	if lit and room_motion:
		r.position.y += 3.0 if pressed_key == action+str(n) else -3.0*focus_time
	var line := ICE if lit else (Color("fff19b") if primary else EDGE)
	var bg := (JADE if lit else GOLD) if primary else (Color("155456") if lit else PANEL)
	if enabled and primary:
		_glow(r.get_center(),r.size*1.50,Color(GOLD,0.74 if lit else 0.24))
		var size := r.grow(4 if lit else 1)
		draw_texture_rect(ACTION,Rect2(size.position+Vector2(0,5),size.size),false,Color(0.01,0.02,0.04,0.68))
		var tint := Color(1.15,1.19,1.32) if lit else Color.WHITE
		draw_texture_rect(ACTION,size,false,tint if pressed_key!=action+str(n) else Color(0.94,0.82,0.73))
		if lit:
			if room_motion:
				_twinkle(Vector2(r.position.x+0.14*r.size.x,r.position.y+5),13+4*sin(clock*9),LIGHT)
			draw_line(Vector2(r.position.x+24,r.end.y+4),r.end+Vector2(-24,4),JADE,4)
	else:
		_panel(r,bg if enabled else INK,line if enabled else Color("324651"))
	_text(title,r.get_center()-Vector2(0,2 if primary and enabled else 0),px,(Color("31180e") if primary else LIGHT) if enabled else Color("768689"))


func _health(at: Vector2) -> void:
	var b := w.gear
	var frame := Rect2(at,Vector2(115,115))
	var low := b.hp*3 <= b.max_hp
	var line := GOLD.lerp(RED,0.74+0.24*sin(clock*8)) if low else GOLD
	_panel(Rect2(at+Vector2(26,11),Vector2(409,93)),Color("0b3e39"),line,5)
	_panel(frame,Color("176259"),line,5)
	_icon(FACE,at+Vector2(57,56),103)
	_mount(frame,line,37)
	var cells := mini(12,b.max_hp)
	var part := 285.0/cells
	for i in cells:
		var r := Rect2(at+Vector2(132+part*i,26),Vector2(part-2,35))
		_cut(r,Color("501c22"),5)
		r.size.x *= clampf(float(b.hp)/b.max_hp*cells-i,0,1)
		if r.size.x>0.01:
			_enamel(r,Color("ff5144"),Color("b6141b"),5)
			if r.size.x>6:
				draw_rect(Rect2(r.position+Vector2(3,3),Vector2(r.size.x-6,4)),Color("ffaf77"))
	_text("%d / %d" % [b.hp,b.max_hp],at+Vector2(275,43),23,LIGHT,true,false,6)
	_meter(Rect2(at+Vector2(134,73),Vector2(208,13)),float(b.xp)/b.needed,JADE)
	_text("Lv.%d" % b.level,at+Vector2(382,79),20,LIGHT,true)

func _slots(at: Vector2, in_shop: bool, span := 102.0, cooldown := false) -> void:
	var b := w.gear
	var tray := Rect2(at-Vector2(span*3+6,span*0.48),Vector2(span*6+12,span*0.96))
	if cooldown:
		for side in [-1,1]:
			_wing(at+Vector2(side*(span*3),-2),side,0.75)
			_knot(at+Vector2(side*(span*3+27),19),0.73)
	_panel(tray,Color("123233"),GOLD if cooldown else EDGE)
	for i in 6:
		var p := at+Vector2((i-2.5)*span,0)
		var r := Rect2(p-Vector2(span-6,span*0.79)/2,Vector2(span-6,span*0.79))
		var full := i < b.guns.size()
		var on := in_shop and full and (_zone(r,"slot",i) or selected == i)
		var match_gun := full and in_shop and b.pair(i)>=0
		var preview := in_shop and i==preview_slot
		var trim := JADE if on or preview or match_gun else (GOLD if full else Color("304c51"))
		_panel(r,Color("145552") if on or preview else Color("092929"),trim,3 if full else 1.5)
		if full:
			var g := b.guns[i]
			_glow(p,Vector2(span*0.94,span*0.68),Color(TONES[g.kind],0.17))
			_weapon(p-Vector2(0,3),g.kind,span*0.82)
			if in_shop or g.rank > 0:
				_text(["I","II","III"][g.rank],r.position+Vector2(17,16),18,LIGHT,true,false,4)
			if preview:
				_text("→"+Build.STARS[g.rank+1],r.end-Vector2(28,16),19,JADE,false,false,4)
			if match_gun:
				_text("合",Vector2(r.end.x-15,r.position.y+16),16,JADE,false,false,4)
			if cooldown:
				var f := clampf(1.0-g.cooldown/b.interval(g),0,1)
				_meter(Rect2(r.position.x+11,r.end.y-15,r.size.x-22,9),f,JADE)
		elif preview:
			var opacity := 0.6+0.14*sin(clock*6) if room_motion else 0.72
			draw_texture_rect(ICONS[pointed],Rect2(p-Vector2(47,31),Vector2(94,62)),false,Color(1,1,1,opacity))
			_text("+",r.end-Vector2(17,18),27,JADE,true,false,4)
		else:
			_text("+",p,26,Color("537370"),true)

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

func popup(label: String, at: Vector3, tint: Color, vital: bool) -> void:
	if not vital:
		if recent.size()>=4 or not guidance or w.player.distance_to(at)<2.4:
			return
		for existing in recent:
			if existing.at.distance_to(at)<2.45 and existing.age<0.32:
				return
	recent.append({"text":label, "at":at, "color":tint, "age":0.0, "vital":vital})

func _hits() -> void:
	if not camera:
		return
	for hit in recent:
		var p := camera.unproject_position(hit.at)
		p.y -= 27+hit.age*84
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

func _fight() -> void:
	if hurt>0:
		draw_rect(VIEW,Color(1,0.08,0.08,0.095*hurt))
		draw_rect(VIEW,Color(1,0.12,0.1,0.82*hurt),false,19)
	_hits()
	_arrows()
	_health(Vector2(26,20))
	if badge_time>0:
		var p := Vector2(165-273*pow(maxf(0,badge_time-1.12)/0.2,3),188)
		_panel(Rect2(p-Vector2(138,36),Vector2(276,72)),PANEL,JADE,2)
		_icon(PARTS[module_badge],p-Vector2(92,0),74)
		_text(Build.MODS[module_badge][0]+" ×"+str(w.gear.modules[module_badge]),p+Vector2(31,0),22,ICE)
	_panel(Rect2(844,22,232,88),Color("0c3835"),GOLD,5)
	for x in [844,1076]:
		_panel(Rect2(x-13,37,26,59),Color("a8211c"),GOLD)
		_knot(Vector2(x,64),0.97)
	var count := ceili(w.remaining())
	if w.wave==World.DURATION.size()-1 or (count==0 and w.boss):
		_text("终战" if w.wave==World.DURATION.size()-1 else "击败精英",Vector2(960,54),32,GOLD)
	else:
		_text("%02d:%02d" % [count/60,count%60],Vector2(960,55),45,LIGHT if count>5 else RED,true)
	_text("第 %d / %d 波" % [w.wave+1,World.DURATION.size()],Vector2(960,93),19,JADE)
	_panel(Rect2(1662,28,153,68),Color("0c3835"),GOLD,4)
	_chip(Vector2(1698,62),1.19)
	_text(str(w.gear.coins),Vector2(1759,62),33,LIGHT,true)
	if pickup_time>0.0:
		_text("+%d"%pickup_count,Vector2(1755,119-13*pickup_time),23,JADE,true,false,5)
	_button(Rect2(1830,29,63,66),"Ⅱ","pause",0,false,true,25)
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
		var wind := e.state==World.Act.WIND
		draw_set_transform(Vector2(roundf(lion_offset),0))
		_panel(Rect2(740,128,467,50),INK,GOLD if wind else BRASS)
		_meter(Rect2(794,139,290,28),e.hp/e.max_hp,Color("ff3831"))
		_icon(FOES[e.kind],Vector2(757,149),91)
		var state: String = Roster.NAMES[e.kind]
		if e.kind == Roster.FINAL:
			for part in Roster.THRESHOLDS:
				var x: float = 794+290*part
				draw_line(Vector2(x,139),Vector2(x,167),GOLD,3.0)
			state = Roster.TITLES[e.tier]
			if Roster.damage_cap(e)<=0.001:
				state = "护盾"
			elif e.guard>0:
				state = "减伤"
		if wind:
			state = Roster.tell(e)
		elif e.kind==3 and e.hp<e.max_hp*0.5:
			state = "狂暴"
		_text(state,Vector2(1145,153),21,GOLD if wind else LIGHT)
		if wind:
			_meter(Rect2(1106,166,80,6),e.wind,GOLD)
		draw_set_transform(Vector2.ZERO)
	if coronation>0.0 and w.boss and w.boss.kind==Roster.FINAL:
		var glide := smoothstep(0.0,0.26,coronation)
		var center := Vector2(960+roundf(lion_offset),211)
		var tone := Color(GOLD,glide)
		var label: String = Roster.TITLES[sun_phase]
		_cut(Rect2(center-Vector2(129,22),Vector2(258,44)),Color(0.16,0.049,0.04,0.9*glide),14)
		_text("蚀日金乌  ·  "+label,center,24,Color(LIGHT,glide),false,false,3)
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
		_text(World.Campaign.NAMES[w.wave]+"    /    第 %d 波"%(w.wave+1),at,35,Color(LIGHT,a),false,false,9)
	_slots(Vector2(960+roundf(tray_offset),1007),false,103,true)

func _title() -> void:
	var shade := PackedVector2Array([Vector2.ZERO,Vector2(1150,0),Vector2(1040,1080),Vector2(0,1080)])
	var left := Color("071021f9")
	var right := Color("01152800")
	draw_polygon(shade,PackedColorArray([left,right,right,left]))
	var logo := Rect2(79,108+reveal(0),726,307)
	draw_texture_rect(LOGO,Rect2(logo.position+Vector2(0,8),logo.size),false,Color(0.01,0.02,0.05,0.69))
	draw_texture_rect(LOGO,logo,false)
	if room_motion:
		_twinkle(logo.position+Vector2(232,251),12+sin(clock*3)*8,LIGHT)
	_text("VOXEL  ROGUELITE:  VOIDFIRE",Vector2(427,454),34,GOLD,true,false,6)
	_panel(Rect2(96,515,641,309),Color("071a27"),EDGE,3)
	_mount(Rect2(96,515,641,309),BRASS,42)
	_text("选择初始武器",Vector2(120,568),27,LIGHT,false,true,6)
	_text("月面夜市    /    守住 %d 波" % World.DURATION.size(),Vector2(443,568),23,DIM,false,true,5)
	for i in 3:
		var r := Rect2(120+i*202,607,186,125)
		var on := _zone(r,"start_gun",i)
		if on and room_motion:
			r.position.y -= 4*focus_time
		_panel(r,Color("155256") if starting==i else PLATE,JADE if on else (GOLD if starting==i else Color("446167")))
		_glow(r.get_center(),Vector2(166,111),Color(TONES[i],0.26))
		_weapon(r.get_center(),i,152.0 if on else 141.0)
		if starting==i: _mount(r,GOLD,35)
		_text(str(i+1),r.position+Vector2(18,21),20,DIM,true)
	var show := starting
	for i in 3:
		if mouse_key=="start_gun"+str(i):
			show = i
	_text(Build.WEAPONS[show][0],Vector2(129,774),27,TONES[show],false,true,4)
	var opener := ["连射推敌，适合边走边打","引敌排成一线，蓄力贯穿","优先炸远敌，首轮补近防"]
	_text(opener[show],Vector2(286,774),24,LIGHT,false,true,4)
	_button(Rect2(120,840,389,88),"开始战斗   ↵","start",0,true,true,34)
	_button(Rect2(526,840,185,88),"退出","exit")
	_text("WASD / 方向键移动   ·   自动开火   ·   滚轮缩放   ·   Tab 全景",Vector2(120,989),24,LIGHT,false,true,5)
	_button(Rect2(1665,38,208,55),"声音  "+("关" if mute else "开"),"mute",0,false,true,22)
	_text("v"+version,Vector2(1829,1021),21,DIM,true,false,4)


func _upgrade() -> void:
	_night()
	_festival()
	_sign(Vector2(960,98+reveal(0)*0.5),"强化选择")
	var b := w.gear
	_panel(Rect2(856,143,208,48),Color("084038"),GOLD)
	_text("LV. %02d  >  %02d" % [b.level,b.level+1],Vector2(960,167),24,ICE,true)
	var suggested := Advice.suggested(w) if guidance else -1
	for i in b.choices.size():
		var id := b.choices[i]
		var info: Array = Build.MODS[id]
		var r := Rect2(221+i*504+(3-b.choices.size())*252,248,470,551)
		var entrance := reveal(i)
		var lit := _zone(r.grow_individual(0,30,0,36+entrance),"choice",i)
		var focus := id==suggested
		var hue: Color = HUES[id]
		var rim := JADE if lit else (GOLD if focus else Color("b59154"))
		r.position.y += entrance - (12*focus_time if lit and room_motion else 0.0)
		if room_motion and lit and pressed_key=="choice"+str(i):
			r.position.y += 7
		var p := r.get_center()
		if lit or focus:
			_cut(r.grow(7),Color(rim,0.24),24)
			_glow(p-Vector2(0,275),Vector2(550,140),Color(rim,0.66))
		_enamel(r.grow(-9),hue.darkened(0.83),hue.darkened(0.93),34)
		_frame(r,lit,focus)
		_glow(p-Vector2(0,113),Vector2(453,349),Color(hue,0.48))
		_pad(p-Vector2(0,6),232,hue)
		_icon(PARTS[id],p-Vector2(0,123+(sin(clock*2+i)*4 if room_motion else 0)),260 if lit else 244)
		if focus:
			_panel(Rect2(p.x-136,p.y-298,272,51),Color("084438"),GOLD)
			_text(Advice.reason(w,id),p-Vector2(0,273),24,LIGHT)
		if b.modules[id]>0:
			_text("×%d"%b.modules[id],p+Vector2(150,-185),21,LIGHT,false,false,4)
		_text(info[0],p+Vector2(0,49),41,LIGHT,false,false,6)
		draw_line(p+Vector2(-166,90),p+Vector2(166,90),Color(rim,0.62),2)
		_text(info[1],p+Vector2(0,123),23,LIGHT)
		_text(Advice.STATS[id],p+Vector2(0,164),20,DIM)
		for k in 2:
			var pos := p+Vector2(-97+194*k,208)
			_panel(Rect2(pos-Vector2(75,21),Vector2(150,43)),Color("104541") if k else DARK,EDGE if k else Color("475864"),2)
			_text(Advice.stat(b,id,k==1),pos,21,JADE if k else LIGHT)
		_text("→",p+Vector2(0,208),27,GOLD)
		_panel(Rect2(p.x-40,p.y+250,80,56),GOLD,LIGHT,2)
		_text(str(i+1),p+Vector2(0,277),34,INK,true)
		if room_motion and (lit or focus):
			_twinkle(p+Vector2(92,-224),7+sin(clock*5)*4,LIGHT)
	_panel(Rect2(292,881,1336,145),Color("071e24"),BRASS)
	_health(Vector2(325,895))
	_text("已装备",Vector2(888,951),26,LIGHT)
	_slots(Vector2(1286,952),false,98)

func _goods(i: int, r: Rect2) -> void:
	var b := w.gear
	var id := b.offers[i]
	if not b.locked[i]:
		r.position.y += clampf(reveal(i)+reveal(i,true),-4.0,17.0)
	var p := r.get_center()
	var lit := r.has_point(pointer) or keyboard in ["buy"+str(i),"lock"+str(i),"fuse"+str(i)]
	if id < 0:
		_panel(r.grow(-7),Color("09151e"),Color("34484b"))
		draw_texture_rect(CASING,r.grow(6),false,Color(0.44,0.49,0.48))
		if stamps[i]>=0:
			draw_set_transform(p-Vector2(0,56))
			if stamps[i]<GUN_COUNT:
				draw_texture_rect(ICONS[stamps[i]],Rect2(-95,-63,190,126),false,Color(0.68,0.87,0.86,0.46))
			else:
				draw_texture_rect(PARTS[stamps[i]-GUN_COUNT],Rect2(-69,-69,138,138),false,Color(0.68,0.87,0.86,0.46))
			draw_set_transform(Vector2.ZERO)
		draw_set_transform(p+Vector2(0,20),-0.10)
		_panel(Rect2(-94,-35,188,70),Color("0f3034"),JADE,3)
		_text("已购入",Vector2.ZERO,31,JADE)
		draw_set_transform(Vector2.ZERO)
		_text("刷新后补货",p+Vector2(0,139),22,DIM)
		return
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
	_enamel(r.grow(-8),Color("0e4345") if lit else Color("0b3032"),Color("07121a"),30)
	_frame(r,lit,b.locked[i] or match_index>=0)
	_glow(p-Vector2(0,98),Vector2(380,244),Color(hue,0.27))
	_pad(p-Vector2(0,14),214,hue)
	var y: float = p.y-91-(sin(clock*2+i)*3+6*(1-fade) if room_motion else 0)
	if gun:
		_weapon(Vector2(p.x,y),id,268 if lit else 246)
	else:
		_icon(PARTS[mod],Vector2(p.x,y),175 if lit else 161)
	if match_index>=0:
		_panel(Rect2(r.position+Vector2(47,34),Vector2(112,41)),Color("512c13"),GOLD,2)
		_text("升 "+Build.STARS[b.guns[match_index].rank+1]+" 阶" if fusion else "可合成",r.position+Vector2(103,54),21,GOLD)
	_button(Rect2(r.end.x-141,r.position.y+32,97,45),"解锁" if b.locked[i] else "锁定","lock",i,b.locked[i],true,20)
	_text(info[0],p+Vector2(0,29),34,LIGHT,false,false,5)
	_text(info[1],p+Vector2(0,80),21,DIM)
	_cut(Rect2(p+Vector2(-173,108),Vector2(346,49)),DARK,9)
	var detail: String
	if gun:
		var trial := Build.Mount.new(id)
		var base := b.damage(trial)
		if fusion:
			var equipped := b.guns[match_index]
			trial.rank = equipped.rank+1
			detail = "首击 %.1f → %.1f" % [b.damage(equipped),b.damage(trial)]
		else:
			detail = "首击 %.1f     间隔 %.2f 秒" % [base,b.interval(trial)]
	else:
		detail = ("%s  %s → %s" % [Advice.STATS[mod],Advice.stat(b,mod,false),Advice.stat(b,mod,true)]) if possible else b.requirement(mod)
	_text(detail,p+Vector2(0,132),18 if detail.length()>19 else 20,GOLD if match_index>=0 else JADE)
	var label := ("购入合成   " if fusion else "购买   ")+str(price)
	if fusion and b.guns[match_index].rank==1:
		label = "升 Ⅲ 阶   %d" % price
	if not possible:
		label = "枪位已满" if gun else b.requirement(mod)
	elif gap>0:
		label = "还差 %d 枚电池" % gap
	_button(Rect2(p.x-146,p.y+166,292,66),label,"fuse" if fusion else "buy",i,true,possible and gap<=0,26)

func _shop() -> void:
	_night()
	_festival()
	var b := w.gear
	_sign(Vector2(360,100),"夜市补给",437,57)
	_clerk(Vector2(710,100),187)
	_enamel(Rect2(621,169,177,12),GOLD,BRASS,5)
	_glow(Vector2(710,170),Vector2(282,22),Color(1,0.56,0.11,0.82))
	_text("第 %d 波完成" % (w.wave+1),Vector2(832,80),32,LIGHT,false,true,6)
	_text("击破 %d    ·    电池已回收" % w.wave_kills,Vector2(832,120),22,DIM,false,true,4)
	for mark in World.DURATION.size():
		var at := Vector2(837+mark*24,159)
		var tint := JADE if mark<=w.wave else Color("506575")
		if World.Campaign.CHAMPION[mark]>=0:
			tint = GOLD if mark<=w.wave else Color("bd8152")
			draw_colored_polygon(PackedVector2Array([at+Vector2(0,-7),at+Vector2(7,0),at+Vector2(0,7),at+Vector2(-7,0)]),tint)
		else:
			draw_rect(Rect2(at-Vector2(7,2),Vector2(14,4)),tint)
		if mark == w.wave+1:
			draw_circle(at,9+sin(clock*5),LIGHT,false,1.5,true)
	_panel(Rect2(1255,63,209,84),Color("0d3932"),GOLD,4)
	_chip(Vector2(1307,106),1.54)
	_text(str(b.coins),Vector2(1392,106),42,JADE,true)
	var refresh := "刷新  [R]   −%d" % b.reroll_cost
	if not b.can_reroll():
		refresh = "差 %d 枚电池"%(b.reroll_cost-b.coins) if b.coins<b.reroll_cost else "暂无可刷新商品"
	_button(Rect2(1489,64,308,83),refresh,"refresh",0,false,b.can_reroll(),26)
	pointed = -1
	preview_slot = -1
	for i in b.offers.size():
		var r := Rect2(111+i*430,196,408,533)
		_goods(i,r)
	_panel(Rect2(111,763,1698,242),Color("0a2427"),BRASS,4)
	_mount(Rect2(111,763,1698,242),GOLD,53)
	_text("已装备    %d / 6" % b.guns.size(),Vector2(156,815),29,LIGHT,false,true)
	_button(Rect2(559,789,269,50),"撤回交易   Ctrl+Z","undo",0,false,not b.undo_state.is_empty(),21)
	_slots(Vector2(493,916),true,112)
	if selected>=0 and selected < b.guns.size():
		var g := b.guns[selected]
		var pair := b.pair(selected)
		var detail := "首击 %.1f    间隔 %.2f 秒" % [b.damage(g),b.interval(g)]
		if pair>=0:
			var trial := Build.Mount.new(g.kind)
			trial.rank = g.rank+1
			detail = "合成后首击 %.1f → %.1f" % [b.damage(g),b.damage(trial)]
		_text(Build.WEAPONS[g.kind][0]+" "+Build.STARS[g.rank],Vector2(1141,818),28)
		_text(detail,Vector2(1141,866),22,JADE)
		_button(Rect2(916,908,213,60),"合成升阶" if pair>=0 else ("已满阶" if g.rank==2 else "缺同阶武器"),"merge",selected,false,pair>=0,23)
		_button(Rect2(1153,908,213,60),"出售  +%d"%b.refund(selected) if b.guns.size()>1 else "保留最后一把","sell",selected,false,b.guns.size()>1,23)
	elif preview_slot>=0:
		var replace := preview_slot if b.guns.size()==Build.CAPACITY else -1
		var change := "升至 %s 阶" % Build.STARS[b.guns[replace].rank+1] if replace>=0 else "装入新枪"
		_weapon(Vector2(986,885),pointed,139)
		_text("第 %d 格    ·    %s" % [preview_slot+1,change],Vector2(1217,849),26,GOLD)
		_text("首击合计  %.1f → %.1f" % [b.volley(),b.volley(-1,pointed,replace)],Vector2(1217,913),21,JADE)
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
			_text("选中带「合」的武器即可升阶",Vector2(1142,939),23,LIGHT)
		else:
			var kind: int = World.Campaign.SCOUT[w.wave+1]
			_icon(FOES[kind],Vector2(987,883),143)
			_text("下一波  ·  "+World.Campaign.NAMES[w.wave+1],Vector2(1223,849),26,GOLD)
			_text(Roster.TAGS[kind] if kind==Roster.FINAL else Roster.HINTS[kind],Vector2(1223,913),21,DIM)
	_button(Rect2(1439,833,327,101),"下一波    ›","next",0,true,true,37)
	var hint := "选中武器可出售或合成    ·    锁定会保留商品    ·    未花完的电池可留到下波"
	if selected>=0:
		hint = "右键或 Esc 取消选择"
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
	elif mouse_key=="refresh0":
		hint = "补齐空位，换掉未锁定的商品    ·    刷新后无法撤回上笔交易"
	elif mouse_key.begins_with("merge"):
		hint = "两把同阶武器合为一把    ·    腾出 1 个枪位    ·    不消耗电池"
	elif mouse_key.begins_with("sell") and selected>=0 and selected<b.guns.size():
		hint = "出售后共有 %d 枚电池    ·    可按 Ctrl+Z 撤回" % (b.coins+b.refund(selected))
	elif mouse_key=="undo0":
		hint = "还原最近一笔交易，其他商品的锁定状态保持不变"
	elif mouse_key=="next0":
		hint = "未花完的电池可以带走    ·    下一波开始后无法撤回交易"
	elif preview_slot>=0 and b.guns.size()==Build.CAPACITY:
		if b.guns[preview_slot].rank==1:
			hint += "    ·    按两把 Ⅰ 阶的价格，将第 %d 格升至 Ⅲ 阶" % (preview_slot+1)
		else:
			hint += "    ·    直接升级第 %d 个枪位，不占新位置" % (preview_slot+1)
	if banner_time>0:
		hint = banner
	_text(hint,Vector2(960,1040),22,LIGHT,false,false,6)
	_trade_fx()

func _pause() -> void:
	var b := w.gear
	_panel(Rect2(177,138,1566,802),Color("081c27"),BRASS,5)
	_mount(Rect2(177,138,1566,802),GOLD,67)
	_sign(Vector2(960,141),"战斗暂停",420,52)
	_health(Vector2(265,250))
	_text(World.Campaign.NAMES[w.wave]+"   /   第 %d 波" % (w.wave+1),Vector2(932,276),24,GOLD)
	_text("击破  %d" % b.kills,Vector2(932,327),32,LIGHT)
	_slots(Vector2(675,461),false,134)
	_text("已装强化",Vector2(270,583),28,LIGHT,false,true)
	_text("移速 %.2f   ·   暴击 %d%%   ·   拾取 %.2f m"%[b.speed(),roundi(b.crit_rate()*100),b.pickup_radius()],Vector2(871,583),22,JADE)
	var slot := 0
	var review := part_detail
	var installed: Array[int] = []
	for id in b.modules.size():
		if b.modules[id]<=0:
			continue
		var r := Rect2(271+(slot%8)*102,615+(slot/8)*81,94,77)
		var hovered := _zone(r,"review",id)
		if hovered or review < 0:
			review = id
		installed.append(id)
		slot += 1
	# Resolve hover and keyboard focus before drawing any fallback selection.
	slot = 0
	for id in installed:
		var r := Rect2(271+(slot%8)*102,615+(slot/8)*81,94,77)
		_panel(r,PANEL,GOLD if review==id else EDGE,2)
		_icon(PARTS[id],r.get_center(),79)
		_text("×%d"%b.modules[id],r.end-Vector2(19,12),18,LIGHT,false,false,5)
		slot += 1
	if review>=0:
		_text(Build.MODS[review][0]+"   ·   "+Build.MODS[review][1],Vector2(677,815),25,LIGHT)
	else:
		_text("拾取电池，升级后选择强化",Vector2(677,684),26,DIM)
	_text("全枪首击  %.1f    ·    理论频率  %s" % [b.volley(),Advice.stat(b,0,false)],Vector2(677,880),23,DIM)
	_button(Rect2(1190,246,450,79),"继续战斗","pause",0,true,true,31)
	_button(Rect2(1190,349,450,63),"声音     "+("关" if mute else "开"),"mute")
	_button(Rect2(1190,429,450,63),"画质     "+("流畅" if soft else "精致"),"quality")
	_button(Rect2(1190,509,450,63),"镜头震动     "+("开" if tremor else "关"),"shake")
	_button(Rect2(1190,589,218,63),"战术提示  "+("开" if guidance else "关"),"guidance",0,false,true,23)
	_button(Rect2(1422,589,218,63),"界面动效  "+("开" if room_motion else "关"),"motion",0,false,true,23)
	_button(Rect2(1190,694,450,63),"重新开始","retry")
	_button(Rect2(1190,774,450,63),"返回首页","home")
	_text("F11 全屏    ·    滚轮缩放    ·    战斗中 Tab 全景    ·    M 静音",Vector2(960,991),24,DIM,false,false,5)

func _ending() -> void:
	_night()
	var win := w.phase==World.Phase.CLEARED
	_festival()
	if win:
		_celebration()
	var b := w.gear
	var elapsed := floori(w.elapsed)
	_panel(Rect2(285,166,1350,784),Color("0a2025"),GOLD,6)
	_mount(Rect2(285,166,1350,784),GOLD,70)
	_sign(Vector2(960,147),"夜市守住了" if win else "机甲离线",574,62)
	if win:
		_clerk(Vector2(479,315),239)
	else:
		_icon(FOES[maxi(0,w.last_hit)],Vector2(480,314),164)
	for i in 3:
		var x := 768+i*306
		_text(["击破","战斗时长","等级"][i],Vector2(x,266),24,DIM)
		_text([str(b.kills),"%02d:%02d"%[elapsed/60,elapsed%60],str(b.level)][i],Vector2(x,331),52,LIGHT,true)
	draw_line(Vector2(363,412),Vector2(1557,412),BRASS,2)
	_panel(Rect2(836,389,248,47),PANEL,GOLD)
	var total := b.total_damage()
	_text("有效伤害  %d" % roundi(total),Vector2(960,413),23,GOLD)
	var active := Build.WEAPONS.keys().filter(func(id): return b.damage_for(id)>0.0)
	active.sort_custom(func(a,c): return b.damage_for(a)>b.damage_for(c))
	if active.is_empty():
		_text("本局尚未命中",Vector2(960,571),27,DIM)
	var dual := active.size()>5
	var rows := ceili(active.size()/2.0) if dual else active.size()
	var gap := minf(85,268.0/maxi(rows,1))
	for j in active.size():
		var i: int = active[j]
		var x := 377 if not dual else 356+int(j/rows)*621
		var y := 578.0+(j%rows-(rows-1)*0.5)*gap
		var share := b.damage_for(i)/total
		_weapon(Vector2(x+43,y),i,minf(105.0,gap*1.55))
		_text(Build.WEAPONS[i][0],Vector2(x+(147 if dual else 191),y),21 if dual else 24)
		var progress := smoothstep(0.044*j,0.39+0.044*j,age) if room_motion else 1.0
		_meter(Rect2(x+(210 if dual else 280),y-9,181 if dual else 567,18),share*progress,TONES[i])
		_text(str(roundi(b.damage_for(i))),Vector2(x+(456 if dual else 971),y),24,LIGHT,true)
		_text("%.1f%%"%(share*100),Vector2(x+(557 if dual else 1114),y),22,TONES[i],true)
	if not win:
		var cause: String = Advice.HAZARDS[w.last_hit]+"   ·   "+Advice.HINTS[w.last_hit] if w.last_hit>=0 else World.Campaign.NAMES[w.wave]
		_text("第 %d 波   /   " % (w.wave+1) + cause,Vector2(960,749),25,GOLD)
	else:
		_text("守住全部 %d 波，蚀日金乌已击败" % World.DURATION.size(),Vector2(960,749),25,JADE)
	_slots(Vector2(684,854),false,100)
	_button(Rect2(1046,813,260,80),"再来一局   ↵" if win else "重试本局   ↵","retry",0,true,true,28)
	_button(Rect2(1331,813,213,80),"返回首页","home")

func _draw() -> void:
	zones.clear()
	transaction_pending = false
	if not w:
		return
	if menu:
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
	if not keyboard.is_empty() and not zones.any(func(z): return z.key==keyboard):
		keyboard = ""
	if banner_time>0 and w.phase!=World.Phase.SHOP:
		_text(banner,Vector2(960,896),28,GOLD,false,false,7)
