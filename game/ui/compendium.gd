extends "motion.gd"
## Draw and hit-test the same surfaces in design coordinates.
const World := preload("res://battle/world.gd")
const Build := preload("res://battle/build.gd")
const Advice := preload("advice.gd")
const Effects := preload("res://battle/effects.gd")
const CARDS := [preload("maps/moon.webp"),preload("maps/forge.webp"),preload("maps/lotus.webp"),preload("maps/polar.webp"),
	preload("maps/rail.webp"),preload("maps/rift.webp")]
const LOGO := preload("voidfire.png")
var guidance := true
var prediction_at := -1.0
var predicted := Vector3.ZERO
var camera: Camera3D
var effects: Effects
var version: String = ProjectSettings.get_setting_with_override("application/config/version")
var pointed := -1
var part_detail := -1
var recent: Array[Dictionary] = []
var pickup_count := 0
var pickup_time := 0.0
var shown_coins := 0
var tray_offset := 0.0
var lion_offset := 0.0
var buff_offset := 0.0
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
var station := 0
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
var touch_mode := OS.has_feature("web") and DisplayServer.is_touchscreen_available():
	set(value):
		if touch_mode == value:
			return
		touch_mode = value
		release_stick()
		zones.clear()
		queue_redraw()
var finger := -1
var stick_origin := Vector2.ZERO
var stick := Vector2.ZERO
var pad_finger := -1
var release_action := ""
var confirm_until := 0.0

const Booth := preload("res://art/exhibit.gd")
const PAGE := 12
const CATEGORIES := ["武器","强化","怪物","精英","首领"]
const GLASS := Rect2(1095,135,744,496)
const TOUCH_GLASS := Rect2(1158,136,624,416)
var book := false
var chart := false
var target_station := -1
var category := 0
var leaf := 0
var subject := 0
var grade := 0
var browsing: Array[int] = []
var booth: Booth
var basis_gear := Build.new(41037)
var result_page := 0
var detail_page := 0

func release_stick() -> void:
	finger = -1
	stick = Vector2.ZERO
	pad_finger = -1
	pressed_key = ""
	release_action = ""
	if touch_mode:
		cursor_at = Vector2(-100,-100)
	if booth:
		booth.touch = false
		booth.inertial = 0.0

func _zone(r: Rect2, action: String, n := 0) -> bool:
	var id := action+str(n)
	zones.append({"bounds":r,"key":id,"action":action,"n":n})
	return r.has_point(pointer) or keyboard==id

func _button(r: Rect2, title: String, action: String, n := 0, primary := false, enabled := true, px := 26) -> void:
	var lit := enabled and _zone(r,action,n)
	var down := pressed_key == action+str(n)
	if lit and room_motion:
		r.position.y += 3.0 if down else -2.5*focus_time
	var purchase := action=="buy" or action=="fuse"
	var is_tab := action in ["shelf","grade"]
	var tint := LIGHT
	var cut := minf(20,r.size.y*0.20)
	if not enabled:
		_cut(r,Color("0b1625"),cut)
		_border(r,Color("3e505f"),cut)
		tint = Color("82979f")
	elif is_tab:
		if primary:
			_enamel(r,Color("193938"),Color("0e282a"),cut)
			_border(r,JADE,cut,2.0)
			_glow(Vector2(r.get_center().x,r.end.y),Vector2(120,20),Color(JADE,0.35))
			_clover(Vector2(r.get_center().x,r.end.y),JADE,0.73)
		elif lit:
			_cut(r,Color("172942"),cut)
			_border(r,SILK,cut)
		tint = ICE if primary else (SILK if lit else VELLUM)
	elif primary:
		var rim := ICE if purchase else SILK
		var top := Color("9ffbda") if purchase else Color("df4924")
		var bottom := Color("3cc1a7") if purchase else Color("a31f14")
		var p := r.get_center()
		var dy := r.size.y*0.5
		if lit:
			top = top.lightened(0.22)
			bottom = bottom.lightened(0.08)
		_cut(Rect2(r.position+Vector2(0,5),r.size),Color("000516bb"),cut)
		_enamel(r.grow(1.0),rim,rim.darkened(0.48),cut)
		_enamel(r.grow(-2.0),top,bottom,cut-2.0)
		_border(r.grow(-6.0),Color(rim,0.71 if not purchase else 0.43),cut-5.0,1.4)
		_glow(p-Vector2(0,dy),Vector2(r.size.x*0.94,19),Color(rim,0.46))
		if purchase:
			tint = Color("07221e")
		elif r.size.x>=248:
			var s := minf(r.size.y/96,r.size.x/480)
			_waves(Vector2(r.position.x+19,r.end.y-7),s,Color(SILK,0.36))
			_waves(r.end-Vector2(19,7),s,Color(SILK,0.20),-1)
			if room_motion and (lit or action=="start"):
				_twinkle(p+Vector2(r.size.x*0.31,-dy),9+4*sin(clock*3),LIGHT)
		if down:
			_cut(r,Color("3a121539"),cut)
	else:
		var rim := JADE if lit else (Color("85a3a8") if action in ["lock","mute","pause"] else Color("c8aa74"))
		_enamel(r,Color("17474e") if lit else Color("16283d"),Color("0b222c") if lit else Color("091421"),cut)
		_border(r,rim,cut,2.1 if lit else 1.35)
		if lit:
			_glow(Vector2(r.get_center().x,r.end.y),Vector2(r.size.x,23),Color(JADE,0.38))
			tint = ICE
	if touch_mode and enabled and down:
		_border(r.grow(5),ICE,cut+2,3.5)
	var left_icon := action=="library"
	if left_icon:
		_fan_emblem(r.get_center()-Vector2(52,-10),SILK,1.05)
	var center := r.get_center()+Vector2(20 if left_icon else 0,-1)
	if enabled and primary and not is_tab and not purchase:
		_text(title,center+Vector2(0,3),px,Color("6d170f"))
	_text(title,center,px,tint)

func _instructions() -> void:
	# Keep the progression legible when no keyboard or pointer is present.
	var start := Vector2(125,984)
	if touch_mode:
		var center := start+Vector2(20,0)
		var arrow := center+Vector2(13,-10)
		draw_circle(center,21,Color(JADE,0.14))
		draw_arc(center,21,0,TAU,24,JADE,2.3,true)
		draw_circle(arrow,11,ICE,true,-1,true)
		_text("拖动走位",start+Vector2(140,0),33,LIGHT,false,false,5)
	else:
		_text("WASD / 方向键移动",start+Vector2(84,0),23,LIGHT,false,false,5)
	_diamond(start+Vector2(246,0),4.5,SILK)
	_text("自动开火",start+Vector2(345,0),33 if touch_mode else 25,LIGHT,false,false,5)
	_diamond(start+Vector2(441,0),4.5,SILK)
	_chip(start+Vector2(490,0),1.42)
	_text("拾取升级",start+Vector2(599,0),33 if touch_mode else 25,ICE,false,false,5)

func _title() -> void:
	var left := Color("061225ff")
	var mid := Color("091324d9")
	var clear := Color("0a162600")
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(496,0),Vector2(546,1080),Vector2(0,1080)]),PackedColorArray([left,mid,mid,left]))
	draw_polygon(PackedVector2Array([Vector2(496,0),Vector2(1009,0),Vector2(902,1080),Vector2(546,1080)]),PackedColorArray([mid,clear,clear,mid]))
	var logo := Rect2(58,71+reveal(0),739,266)
	draw_texture_rect(LOGO,Rect2(logo.position+Vector2(0,9),logo.size),false,Color(0.01,0.02,0.05,0.75))
	draw_texture_rect(LOGO,logo,false)
	if room_motion:
		_twinkle(logo.position+Vector2(182,142),9+sin(clock*2.6)*6,LIGHT)
	_rule(Vector2(114,371),60,SILK)
	_text("体素肉鸽",Vector2(245,370),26,SILK,false,false,4)
	_clover(Vector2(322,371),SILK,0.74)
	_text("VOXEL  ROGUELITE   /   VOIDFIRE",Vector2(526,370),24,SILK,true,false,4)
	_text("出战武器",Vector2(112,474),36 if touch_mode else 32,LIGHT,false,true,4)
	var show := starting
	for i in 3:
		var r := Rect2(110+i*210,550,191,151)
		var on := _zone(r,"start_gun",i)
		if on:
			show = i
			if room_motion:
				r.position.y -= 5*focus_time
		_leaf(r,on,starting==i,TONES[i])
		_weapon(r.get_center()+Vector2(0,5),i,166 if on else 156)
		if not touch_mode:
			_text(str(i+1),r.position+Vector2(22,21),19,ICE if starting==i else SILVER,true)
	_itinerary()
	_text(Build.WEAPONS[show][0],Vector2(112,752),34 if touch_mode else 30,TONES[show],false,true,5)
	_diamond(Vector2(270,752),4.0,SILK)
	var opener := ["连射推敌，适合边走边打","引敌排成一线，蓄力贯穿","首架炸远敌，副架守近身"]
	_text(opener[show],Vector2(291,752),32 if touch_mode else 26,LIGHT,false,true,5)
	_button(Rect2(110,802,385,128 if touch_mode else 105),"开始战斗   ›","start",0,true,true,42 if touch_mode else 37)
	_button(Rect2(518,802,203,128 if touch_mode else 105),"图鉴","library",0,false,true,36 if touch_mode else 29)
	_instructions()
	if touch_mode:
		_button(Rect2(1466,40,220,112),"声音  "+("关" if mute else "开"),"mute",0,false,true,33)
		_button(Rect2(1709,40,164,112),"全屏","fullscreen",0,false,true,33)
	else:
		_button(Rect2(1556,44,171,53),"声音  "+("关" if mute else "开"),"mute",0,false,true,22)
		if OS.has_feature("web"):
			_button(Rect2(1745,44,128,53),"全屏","fullscreen",0,false,true,22)
		else:
			_button(Rect2(1745,44,128,53),"退出","exit",0,false,true,22)
	_text("v"+version,Vector2(1795 if OS.has_feature("web") else 1829,1021),21,DIM,true,false,4)

func _shelf(group: int) -> void:
	category = group
	leaf = 0
	grade = 0
	browsing.clear()
	if group==0:
		browsing.assign(Build.WEAPONS.keys())
	elif group==1:
		browsing.assign(range(Build.MODS.size()))
	else:
		for id in Roster.NAMES.size():
			var section := 4 if Roster.is_boss(id) else (3 if Roster.is_elite(id) else 2)
			if section==group:
				browsing.append(id)
	subject = browsing[0]

func _browse(action: String,n := 0) -> void:
	if action in ["library","return","shelf","page","related"]: page_epoch += 1
	var keys := not keyboard.is_empty()
	match action:
		"atlas":
			chart = true
			target_station = station
			age = 0.0
		"dismiss":
			chart = false
			age = 0.62
		"library":
			book = true
			_shelf(0)
			subject = starting
		"return":
			book = false
		"shelf":
			_shelf(n)
		"page":
			leaf = posmod(leaf+n,ceili(browsing.size()/float(PAGE)))
			subject = browsing[leaf*PAGE]
		"specimen":
			subject = n
		"grade":
			grade = n
		"related":
			# Select the linked entry on its own shelf. The third-level
			# anchor is the only rank-limited partner in this catalogue.
			var target: Vector2i = _partners()[n]
			var anchor := category==1 and target.x==0 and not Build.fits(subject,target.y,0)
			_shelf(target.x)
			subject = target.y
			leaf = browsing.find(subject)/PAGE
			grade = Build.MAX_RANK if anchor else 0
		"reset_angle":
			if booth: booth.reset_angle()
		"ledger":
			result_page += n
		"details":
			detail_page += n
			part_detail = -1
		_:
			return
	if keys:
		match action:
			"library","page","related": keyboard = "specimen"+str(subject)
			"return": keyboard = "library0"
			"atlas": keyboard = "station"+str(station)
			"dismiss": keyboard = "atlas0"
			"ledger","details": keyboard = ""
	pressed_key = ""
	mouse_key = ""
	zones.clear()
	command.emit("browse",n)
	queue_redraw()

func _book_input(event: InputEvent) -> bool:
	if not menu or not modal():
		return false
	if chart:
		if (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE) or (
				event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT):
			_browse("dismiss")
			return true
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			_browse("return")
			return true
		if event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
			_browse("page",1 if event.keycode==KEY_PAGEDOWN else -1)
			return true
		if event.keycode==KEY_HOME and booth:
			booth.reset_angle()
			return true
		if event.keycode in [KEY_Q,KEY_E] and booth:
			booth.swivel(Vector2(36 if event.keycode==KEY_E else -36,0))
			return true
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
			_browse("return")
			return true
		if event.button_index==MOUSE_BUTTON_LEFT and booth:
			if booth.touch or event.pressed and (TOUCH_GLASS if touch_mode else GLASS).has_point(event.position) and not zones.any(func(z): return z.bounds.has_point(event.position)):
				pressed_key = ""
				booth.touch = event.pressed
				booth.inertial = 0
				if event.double_click:
					booth.reset_angle()
				return true
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP] and browsing.size()>PAGE:
			_browse("page",1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			return true
	elif event is InputEventMouseMotion and booth and booth.touch:
		booth.swivel(event.relative)
		return true
	return false

func _advance_booth(dt: float) -> void:
	var result := w and not menu and w.phase in [World.Phase.LOST,World.Phase.CLEARED]
	if not (menu and book or result):
		if booth:
			booth.retire()
		return
	if not booth:
		booth = Booth.new()
		add_child(booth)
	if result:
		booth.select(Booth.Subject.RESULT,int(w.phase==World.Phase.CLEARED),w.gear.guns.size())
	else:
		booth.select(mini(2,category),subject,grade)
	booth.animate(dt,room_motion)

func _portrait(r: Rect2) -> void:
	if booth and booth.model and DisplayServer.get_name()!="headless":
		draw_texture_rect(booth.get_texture(),r,false)

func _page_keys(p: Vector2,current: int,count: int,action: String) -> void:
	if count<=1:
		return
	if touch_mode:
		_button(Rect2(p-Vector2(207,52),Vector2(109,104)),"‹",action,-1,false,current>0,55)
		_text("%02d / %02d"%[current+1,count],p,31,SILK,true)
		_button(Rect2(p+Vector2(98,-52),Vector2(109,104)),"›",action,1,false,current+1<count,55)
		return
	_button(Rect2(p-Vector2(176,26),Vector2(64,52)),"‹",action,-1,false,current>0,32)
	_text("%02d    /    %02d"%[current+1,count],p,24,SILK,true)
	_button(Rect2(p+Vector2(112,-26),Vector2(64,52)),"›",action,1,false,current+1<count,32)

func _back_button(action: String) -> void:
	if touch_mode:
		_button(Rect2(1610,28,221,110),"‹  返回",action,0,false,true,36)
	else:
		_button(Rect2(1616,52,207,60),"返回   Esc",action,0,false,true,24)

func _partners() -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	if category==0:
		for id in Build.MATCHES:
			if Build.fits(id,subject,grade):
				list.append(Vector2i(1,id))
	elif category==1:
		if Build.MATCHES.has(subject):
			for kind in Build.MATCHES[subject]:
				list.append(Vector2i(0,kind))
		if subject in [Build.Chip.SNOW,Build.Chip.SHATTER]:
			list.append(Vector2i(0,Build.Gun.HOOK))
			list.append(Vector2i(1,Build.Chip.LION))
		if subject==Build.Chip.LION:
			list.append(Vector2i(1,Build.Chip.SNOW))
			list.append(Vector2i(1,Build.Chip.SHATTER))
	return list

func _linked_entries() -> void:
	var items := _partners()
	if items.is_empty(): return
	var span := 116 if touch_mode else 104
	var x := 1555-span*items.size()
	var caption := "查看联动"
	for i in items.size():
		var pair := items[i]
		var p := Vector2(x+span*(i+0.5),82)
		var bounds := Vector2(106,100) if touch_mode else Vector2(94,78)
		var r := Rect2(p-bounds*0.5,bounds)
		var hot := _zone(r,"related",i)
		var gun := pair.x==0
		var id := pair.y
		var tint: Color = TONES[id] if gun else HUES[id]
		if hot:
			caption = Build.WEAPONS[id][0] if gun else Build.MODS[id][0]
		_enamel(r,Color("113f46") if hot else PANEL,INK,12)
		_border(r,JADE if hot else Color(tint,0.8),12,2.0)
		if gun:
			_weapon(p,id,bounds.x*0.97)
			if not Build.fits(subject,id,0):
				_text("Ⅲ",r.end-Vector2(21,16),22,GOLD,false,false,4)
		else:
			_icon(_picture(1,id),p,bounds.y*0.94)
	_text(caption,Vector2(x-103,81),32 if touch_mode else 25,ICE)

func _library() -> void:
	_night()
	draw_rect(VIEW,Color("061125c6"))
	_festival()
	_fan_emblem(Vector2(122,106),SILK,1.72)
	_text("虚空图鉴",Vector2(184,85),44,SILK,false,true)
	_text("C O D E X",Vector2(454,90),23,SILVER,true)
	_rule(Vector2(95,144),1730)
	_back_button("return")
	_linked_entries()
	for i in CATEGORIES.size():
		var count := browsing.size()
		var label: String = CATEGORIES[i]+("  %02d"%count if category==i else "")
		var tab := Rect2(96+192*i,154,178,106) if touch_mode else Rect2(96+192*i,184,170,59)
		_button(tab,label,"shelf",i,category==i,true,33 if touch_mode else 24)
	var gun := category==0
	var mod := category==1
	for i in mini(PAGE,browsing.size()-PAGE*leaf):
		var id := browsing[PAGE*leaf+i]
		var r := Rect2(97+239*(i%4),281+222*(i/4),216,200)
		if touch_mode:
			r = Rect2(97+239*(i%4),278+211*(i/4),216,194)
		var on := _zone(r,"specimen",id)
		var hue: Color = TONES[id] if gun else (HUES[id] if mod else GOLD)
		if on and room_motion:
			r.position.y -= focus_time*5
		_leaf(r,on,subject==id,hue)
		var p := r.get_center()
		if not touch_mode:
			_text("%02d"%(leaf*PAGE+i+1),r.position+Vector2(26,21),16,SILVER,true)
		if gun:
			_weapon(p-Vector2(0,16),id,199 if on else 186)
		else:
			_icon(_picture(1,id) if mod else _picture(2,id),p-Vector2(0,18),145 if on else 137)
		var label: String = Build.WEAPONS[id][0] if gun else (Build.MODS[id][0] if mod else Roster.NAMES[id])
		_text(label,p+Vector2(0,63),32 if touch_mode else 24,ICE if id==subject else LIGHT)
	_page_keys(Vector2(563,976 if touch_mode else 987),leaf,ceili(browsing.size()/float(PAGE)),"page")
	_rule(Vector2(1100,570 if touch_mode else 700),719,Color(SILK,0.72))
	var glass := TOUCH_GLASS if touch_mode else GLASS
	var p := glass.get_center()
	var radius := glass.size.y*0.412
	var hue: Color = TONES[subject] if gun else (HUES[subject] if mod else GOLD)
	_glow(p,Vector2(853,628),Color(hue,0.24))
	for i in 3:
		draw_arc(p,radius-9+9*i,-0.42-i*0.2,4.98+0.14*i,96,Color(SILK,0.26 if i==0 else 0.13),2.0,true)
	var t := clock*0.16 if room_motion else 0.0
	for v in 6:
		var at := p+Vector2.RIGHT.rotated(t+TAU*v/6)*radius
		_diamond(at,5.5,SILK,true)
		_glow(at,Vector2(31,31),Color(SILK,0.35))
	_glow(p+Vector2(0,radius+9),Vector2(465,44),Color(hue,0.51))
	_portrait(glass)
	if touch_mode:
		_text("拖动旋转",Vector2(1174,512),30,VELLUM,false,false,5)
		_button(Rect2(1714,453,135,100),"复位","reset_angle",0,false,true,32)
	else:
		_text("拖动或 Q / E 转向    ·    双击或 Home 复位",Vector2(1461,657),21,VELLUM)
	var name_text: String
	var action_text: String
	var notes: String
	var stats: Array
	if gun:
		var info: Array = Build.WEAPONS[subject]
		name_text = info[0]
		action_text = info[1]
		var trial := Build.Mount.new(subject)
		trial.rank = grade
		stats = [["单次首击","%.1f"%basis_gear.damage(trial)],["开火间隔","%.2f s"%basis_gear.interval(trial)],["基础售价",str(info[2])]]
		notes = Build.action_note(subject,grade)
	elif mod:
		var info: Array = Build.MODS[subject]
		name_text = info[0]
		action_text = info[1]
		var limit: int = Build.LIMITS[subject]
		stats = [["叠加上限",str(limit) if limit else "不限"],["基础售价",str(info[2])],["后续涨价","+%d"%Build.MOD_INCREMENT]]
		notes = Build.Upgrades.NOTES.get(subject,basis_gear.requirement(subject))
		if Build.MATCHES.has(subject) and not touch_mode:
			var links := Build.partner_names(subject)
			_text(links,Vector2(1461,620),20 if links.length()<30 else 18,JADE,false,false,4)
		if notes.is_empty():
			notes = "升级时可选，也可在商店购买"
	else:
		name_text = Roster.NAMES[subject]
		action_text = Roster.TAGS[subject]
		notes = Roster.HINTS[subject]
		var named := Roster.is_elite(subject)
		var hp := World.Campaign.champion_health(subject) if named else int(Roster.LIFE[subject])
		stats = [["出场生命" if named else "基础生命",str(hp)],["基础移速","%.2f"%Roster.SPEED[subject]],["电池掉落",str(Roster.DROPS[subject])]]
	if gun or category==4:
		for j in 3:
			var label: String = Build.STARS[j]+" 阶" if gun else Roster.title(subject,j)
			var r := Rect2(1400+j*152,590,136,104) if touch_mode else Rect2(1495+j*114,728,104,54)
			_button(r,label,"grade",j,j==grade,true,31 if touch_mode else 23)
	if touch_mode:
		_text(name_text,Vector2(1104,641),45,SILK,false,true)
		_fit_text(action_text,Vector2(1460,744),760,35,LIGHT)
		_two_lines(notes,Vector2(1460,827),760,32,VELLUM)
	else:
		_text(name_text,Vector2(1104,749),40,SILK,false,true)
		_text(action_text,Vector2(1106,817),26,LIGHT,false,true)
		_text(notes,Vector2(1106,866),23,DIM,false,true)
	for i in stats.size():
		var at := Vector2(1210+i*247,933)
		if i>0:
			draw_line(at-Vector2(124,1),at+Vector2(-124,65),Color(SILK,0.46),1.3)
		_text(stats[i][0],at,31 if touch_mode else 22,VELLUM)
		_text(stats[i][1],at+Vector2(0,53),39 if touch_mode else 34,ICE,stats[i][1]!="不限")

func modal() -> bool:
	return book or chart

func _compass(p: Vector2,ink: Color,s: float) -> void:
	draw_arc(p,14*s,-0.41,PI-0.49,24,ink,2.0*s,true)
	draw_arc(p,14*s,PI-0.41,TAU-0.49,24,ink,2.0*s,true)
	var needle := Vector2(0.42,-0.907)
	var arm := needle.orthogonal()
	for i in [-1,1]:
		draw_colored_polygon(PackedVector2Array([p-4.6*s*arm,p+needle*s*19.1*i,p+4.6*s*arm]),ink if i>0 else ink.darkened(0.41))
	draw_circle(p,2.21*s,INK)

func _itinerary() -> void:
	var r := Rect2(302,414 if touch_mode else 433,419,116 if touch_mode else 80)
	var over := _zone(r,"atlas")
	var pass_color: Color = World.Stations.COLORS[station]
	var ink := JADE if over else pass_color
	_enamel(r,Color("1b414c") if over else Color("172c41"),Color("0a1829"),11)
	_border(r,ink if over else Color(ink,0.74),11,1.8 if over else 1.23)
	var mid := r.get_center()
	_compass(mid+Vector2(-169,0),ink,1.22)
	_text(World.Stations.NAMES[station],mid-Vector2(70,0),33 if touch_mode else 29,LIGHT)
	_diamond(mid+Vector2(22,0),3.46,ink)
	_text("换战场",mid+Vector2(100,0),32 if touch_mode else 25,ink)
	var p := mid+Vector2(175,0)
	if over and room_motion: p.x += sin(clock*6)*2.5
	draw_polyline(PackedVector2Array([p+Vector2(-5,-7),p+Vector2(2,0),p+Vector2(-5,7)]),ink,2.93,true)

func _atlas() -> void:
	_night()
	draw_rect(VIEW,Color("030d1b98"))
	_festival()
	_compass(Vector2(128,88),SILK,1.66)
	_text("选择战场",Vector2(187,85),44,SILK,false,true)
	_text("A T L A S",Vector2(448,90),23,SILVER,true)
	_rule(Vector2(95,144),1730)
	_back_button("dismiss")
	var step := minf(326,1755.0/CARDS.size())
	var width := step-23
	var offset := 960-step*CARDS.size()*0.5
	target_station = station
	for i in CARDS.size():
		var r := Rect2(offset+i*step+11.5,211+reveal(i),width,631)
		var current := i==station
		var hot := _zone(r,"station",i)
		var tint: Color = World.Stations.COLORS[i]
		var edge := JADE if current else (SILK if hot else tint)
		if hot:
			target_station = i
			if room_motion:
				r.position.y += (-11 if pressed_key=="" else -3)*focus_time
		var p := r.get_center()
		if current or hot:
			_glow(p,Vector2(width+141,864),Color(tint,0.23))
		_cut(r.grow(6),Color("05101e"),17)
		_border(r.grow(5),edge if current or hot else Color(edge,0.41),16,2.63 if current else 1.42)
		# Sample the camera plate through a cut-corner mask. The zoom affects
		# only the artwork, never the label or the hit rectangle.
		var corners := _rim(r,11)
		var tex := PackedVector2Array()
		var zoom := 1.0+0.051*focus_time if hot and room_motion else 1.0
		var span := Vector2(480.0/1080,1.0)*maxf(r.size.x*1080/480,r.size.y)*zoom
		for v in corners:
			tex.append((v-p)/span+Vector2.ONE*0.5)
		var gain := 1.0 if hot or current else 0.907
		draw_polygon(corners,PackedColorArray([Color(gain,gain,gain)]),tex,CARDS[i])
		_enamel(Rect2(r.position,Vector2(width,178)),Color("041023a7"),Color("08132100"),11)
		_enamel(Rect2(r.position+Vector2(0,386),Vector2(width,245)),Color("07152b00"),Color("040b18ff"),11)
		_border(r,Color(edge,0.86),11,1.23)
		var badge := Vector2(p.x,r.position.y+42)
		_rule(badge-Vector2(66,0),31,tint)
		_rule(badge+Vector2(35,0),31,tint)
		_text("%02d"%(i+1),badge,24,LIGHT,true,false,5)
		var label := Vector2(p.x,r.end.y-120)
		_text(World.Stations.NAMES[i],label,42 if touch_mode else 38,LIGHT,false,false,5)
		var guardian: int = World.Campaign.GUARDIANS[i]
		_text(Roster.NAMES[guardian],label+Vector2(0,57),32 if touch_mode else 25,tint,false,false,4)
		if current:
			var seal := Rect2(p.x-55,r.end.y-14,110,42)
			_cut(seal,JADE,9)
			_text("已选",seal.get_center(),22,INK)
		elif hot:
			_twinkle(r.position+Vector2(26,1),11,ICE)
	var ink: Color = World.Stations.COLORS[target_station]
	_glow(Vector2(960,936),Vector2(872,153),Color(ink,0.136))
	_text(World.Stations.MOTTO[target_station],Vector2(960,921),35 if touch_mode else 31,ink,false,false,4)
	var hint := "轻触选择战场" if touch_mode else "方向键选择    ·    回车确认"
	_text("守住 %d 波，击败首领    ·    "%World.DURATION.size()+hint,Vector2(960,989),30 if touch_mode else 23,VELLUM)
