extends "craft.gd"
## A single presentation clock. No UI transition can wait on or advance combat.
var age := 0.0
var trails: Array[Dictionary] = []
var last_trade := -2.0
var last_change := 0
var module_badge := -1
var badge_time := 0.0
var refresh_age := 5.0
var stamps := [-1,-1,-1,-1]
var old_stamps := []
var room_motion := true
var transaction_pending := false

func reset_motion() -> void:
	transaction_pending = false
	age = 0
	trails.clear()
	last_trade = -2
	refresh_age = 5
	stamps.fill(-1)
	old_stamps.clear()
	badge_time = 0.0

func advance_motion(dt: float) -> void:
	age += dt
	refresh_age += dt
	badge_time = maxf(0,badge_time-dt)
	for i in range(trails.size()-1,-1,-1):
		if age-trails[i].start>0.72:
			trails.remove_at(i)

func reveal(i: int, refresh := false) -> float:
	if not room_motion:
		return 0.0
	var t := clampf(((refresh_age if refresh else age)-i*0.047)/0.30,0,1)
	return 36.0*(1-t)*(1-t)*(1.0-2.3*t)

func slot_position(i: int) -> Vector2:
	return Vector2(493+(i-2.5)*112,916)

func trade(key: String, index: int, kind: int, target: int, delta: int, rank := -1) -> void:
	transaction_pending = true
	page_epoch += 1
	last_change = delta
	last_trade = age
	var at := Vector2(315+430*index,370)
	var dest := slot_position(target)
	if key=="refresh":
		stamps.fill(-1)
		old_stamps.clear()
		refresh_age = 0
		return
	if key=="undo":
		if old_stamps.size()==4:
			stamps = old_stamps.duplicate()
		old_stamps.clear()
		trails.clear()
		return
	old_stamps = stamps.duplicate()
	if key in ["buy","fuse"]:
		stamps[index] = kind
		if kind>=GUN_COUNT:
			dest = Vector2(710,137)
	if key=="sell":
		at = slot_position(index)
		dest = Vector2(1306,105)
	elif key=="merge":
		at = slot_position(index)
	if room_motion:
		trails.append({"start":age,"id":kind,"at":at,"dest":dest,"rank":rank,"sale":key=="sell"})

func _twinkle(p: Vector2, size: float, color: Color) -> void:
	if size<1.0:
		return
	_glow(p,Vector2.ONE*size*4,Color(color,0.46))
	var pt := PackedVector2Array()
	for i in 8:
		pt.append(p+Vector2.UP.rotated(PI*i/4)*(size if i%2==0 else size*0.24))
	draw_colored_polygon(pt,color)

func _trade_fx() -> void:
	var elapsed := age-last_trade
	if elapsed<0.91 and last_change!=0:
		var pos := Vector2(1375,182-26*elapsed)
		_text("%+d"%last_change,pos,26,JADE if last_change>0 else GOLD,true,false,5)
	for move in trails:
		var d: float = age-move.start
		var kind: int = move.id
		var hue: Color = TONES[kind] if kind<GUN_COUNT else HUES[kind-GUN_COUNT]
		var t := smoothstep(0,0.34,d)
		var dest: Vector2 = move.dest
		if d<0.34:
			var at: Vector2 = move.at
			var p := at.lerp(dest,t)-Vector2(0,88*sin(t*PI))
			for i in 7:
				var prev := maxf(0,t-i*0.02)
				var q := at.lerp(dest,prev)-Vector2(0,88*sin(prev*PI))
				_glow(q,Vector2(109,72),Color(hue,0.26-0.032*i))
			if move.sale:
				_chip(p,1.64)
			elif kind<GUN_COUNT:
				_weapon(p,kind,lerpf(151,87,t))
			else:
				_icon(_picture(1,kind-GUN_COUNT),p,lerpf(119,59,t))
		else:
			var m := (d-0.34)/0.38
			var burst := 1.0-smoothstep(0.0,1.0,m)
			_glow(dest,Vector2(194,167),Color(hue,0.68*burst))
			for i in 9:
				var drift := Vector2.RIGHT.rotated(TAU*i/9)*(28+sqrt(m)*(42+i%3*17))
				_twinkle(dest+drift,burst*(7+i%3*3),Color(LIGHT,burst))
			if move.rank>0:
				_text(["Ⅰ","Ⅱ","Ⅲ"][move.rank],dest-Vector2(0,45+m*30),30,GOLD,false,false,6)

func _festival() -> void:
	if not room_motion:
		return
	for i in 36:
		var t := fmod(clock*0.21+0.47*i,1)
		var pos := Vector2(90+fmod(i*253.0,1755)+17*sin(7*t+i),1080*(1-t))
		var c := GOLD if i%3 else JADE
		_glow(pos,Vector2.ONE*12,Color(c,0.34*sin(t*PI)))
		draw_rect(Rect2(pos,Vector2.ONE*(1.8+i%3)),Color(c,0.77*sin(t*PI)))

func _celebration() -> void:
	if not room_motion:
		return
	for i in 5:
		var t := fmod(maxf(0,age-0.46*i),3.0)
		if t<=0 or t>1.1:
			continue
		var center := Vector2(185 if i%2==0 else 1735,112+(i%3)*242)
		var tint: Color = [GOLD,JADE,RED][i%3]
		for j in 16:
			var v := Vector2.UP.rotated(j*TAU/16+0.24*i)
			var at := center+v*(1-exp(-t*4))*(98+(j%2)*35)+Vector2.DOWN*44*t*t
			_twinkle(at,8*(1.1-t),tint)
			draw_line(at,at-v*(12-9*t),Color(tint,1.0-t/1.1),3)
