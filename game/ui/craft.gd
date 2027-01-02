extends Control
## Etched brass, jade enamel and illuminated glass for the 1920 x 1080 canvas.
const Catalog := preload("res://battle/build.gd")
const Roster := preload("res://battle/encounter.gd")
var GUN_COUNT := Catalog.WEAPONS.size()
# Retain the working set of full-resolution portraits, not all 128 textures.
var illustrations: Dictionary[int, Texture2D] = {}
var last_seen: Dictionary[int, int] = {}
var page_epoch := 0
const FACE := preload("panda.png")
const INK := Color("08121f")
const PLATE := Color("101e31")
const PANEL := Color("122438")
const GOLD := Color("ffc85a")
const LIGHT := Color("fff4d6")
const DIM := Color("b6ccdc")
const JADE := Color("60ffcf")
const RED := Color("ff554c")
const TONES := Catalog.TONES
const VIEW := Rect2(0,0,1920,1080)
const NIGHT := preload("night.png")
const CLERK := preload("clerk.png")
const HUES := Catalog.Upgrades.HUES
const BRASS := Color("b47830")
const EDGE := Color("52837c")
const ICE := Color("bffff1")
const DARK := Color("08101e")
var font: Font
var number: Font
var gleam := GradientTexture2D.new()
var clock := 0.0
var _widths: Dictionary = {}
static var _moons: Dictionary = {}

func _picture(group: int,id: int) -> Texture2D:
	var key := group*256+id
	if not illustrations.has(key):
		illustrations[key] = preload("res://art/bakery.gd").portrait(group,id)
	last_seen[key] = page_epoch
	return illustrations[key]

func _trim_pictures() -> void:
	# Never evict a texture while the current canvas still references it.
	for key in last_seen.keys():
		if last_seen[key]<page_epoch-1 and (key>=256 or last_seen[key]<page_epoch-3 or illustrations.size()>24):
			illustrations.erase(key)
			last_seen.erase(key)

func _theme() -> void:
	for id in 3:
		_picture(0,id)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var local_face: FontFile = load("res://web/VoidfireSC.otf")
	if OS.has_feature("web"):
		font = local_face
		number = font
	else:
		var face := SystemFont.new()
		face.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"])
		face.font_weight = 760
		face.fallbacks = [local_face]
		font = face
		var digits := SystemFont.new()
		digits.font_names = PackedStringArray(["Bahnschrift","Arial Black","Segoe UI"])
		digits.font_weight = 850
		digits.fallbacks = [local_face]
		number = digits
	preload("type_cache.gd").prepare(self,font,number)
	draw.connect(func(): _plate_slot = 0)
	var g := Gradient.new()
	g.set_color(0,Color.WHITE)
	g.set_color(1,Color(1,1,1,0))
	g.add_point(0.48,Color(1,1,1,0.3))
	gleam.gradient = g
	gleam.width = 256
	gleam.height = 256
	gleam.fill = GradientTexture2D.FILL_RADIAL
	gleam.fill_from = Vector2(0.5,0.5)
	gleam.fill_to = Vector2(1,0.5)

func _string_width(f: Font, s: String, px: int, numeric: bool) -> float:
	var key := (px*2+int(numeric))*1000003 ^ hash(s)
	var cached: Variant = _widths.get(key)
	if cached != null and cached[0] == s and cached[1] == px and cached[2] == numeric:
		return cached[3]
	var w := f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if _widths.size() > 512:
		_widths.clear()
	_widths[key] = [s,px,numeric,w]
	return w

func _text(s: String, center: Vector2, px: int, color: Color = LIGHT, numeric := false, left := false, edge := 0) -> void:
	var f := number if numeric else font
	var width := _string_width(f,s,px,numeric)
	var at := center + Vector2(0 if left else -width/2, (f.get_ascent(px)-f.get_descent(px))/2)
	at = at.round()
	if edge:
		draw_string_outline(f,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,edge,INK)
	draw_string(f,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

# Shop offers and notes contain both full-width Han glyphs and narrow
# digits. Keep a fixed column width in both the system and the Web font.
func _fit_text(s: String, center: Vector2, width: float, px: int, color := LIGHT, edge := 0) -> void:
	var measured := _string_width(font,s,px,false)
	if measured>width:
		px = floori(px*(width-2)/measured)
	_text(s,center,px,color,false,false,edge)

func _two_lines(s: String, center: Vector2, width: float, px: int, color := LIGHT) -> void:
	if font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<=width:
		_text(s,center,px,color)
		return
	var split := -1
	for separator in ["，"," · ","、"," "]:
		var at := s.find(separator)
		while at>=0:
			if absi(at-s.length()/2)<absi(split-s.length()/2):
				split = at
			at = s.find(separator,at+1)
		if split>=s.length()/3 and split<=s.length()*2/3:
			break
	if split<s.length()/4 or split>s.length()*3/4:
		split = s.length()/2
		while split<s.length() and s[split] in "0123456789.%":
			split += 1
	var first := s.left(split).strip_edges()
	var second := s.substr(split).strip_edges().trim_prefix("，").trim_prefix("、").trim_prefix("·").strip_edges()
	_fit_text(first,center-Vector2(0,px*0.59),width,px,color)
	_fit_text(second,center+Vector2(0,px*0.59),width,px,color)

func _glow(at: Vector2, size: Vector2, c: Color) -> void:
	draw_texture_rect(gleam,Rect2(at-size/2,size),false,c)

func _rim(r: Rect2, bevel: float) -> PackedVector2Array:
	var p := r.position
	var x := r.size.x
	var y := r.size.y
	var d := minf(bevel,minf(x,y)/2)
	return PackedVector2Array([p+Vector2(d,0),p+Vector2(x-d,0),p+Vector2(x,d),p+Vector2(x,y-d),
		p+Vector2(x-d,y),p+Vector2(d,y),p+Vector2(0,y-d),p+Vector2(0,d)])

func _cut(r: Rect2, c: Color, bevel := 12.0) -> void:
	draw_colored_polygon(_rim(r,bevel),c)

func _enamel(r: Rect2, a: Color, b: Color, bevel := 12.0) -> void:
	draw_polygon(_rim(r,bevel),PackedColorArray([a,a,a,b,b,b,b,a]))

# Preserve the five original layers and their triangulation, but submit a
# single indexed batch. This keeps thin brass edges and gradient corners exact.
class PlateBatch:
	var rect: Rect2
	var fill: Color
	var edge: Color
	var trim: float
	var positions := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func layer(path: PackedVector2Array, a: Color, b: Color) -> void:
		for vertex in Geometry2D.triangulate_polygon(path):
			indices.append(positions.size()+vertex)
		positions.append_array(path)
		colors.append_array(PackedColorArray([a,a,a,b,b,b,b,a]))

var _plates: Array[PlateBatch] = []
var _plate_slot := 0

func _panel(r: Rect2, fill := PLATE, line := GOLD, trim := 3.0) -> void:
	var cut := minf(21,r.size.y*0.185)
	# One entry per draw slot, bounded by the largest visible interface. Moving
	# a panel or pulsing its border never adds entries to the cache.
	if _plate_slot == _plates.size():
		_plates.append(null)
	var panel := _plates[_plate_slot]
	if not panel or panel.rect!=r or panel.fill!=fill or panel.edge!=line or panel.trim!=trim:
		panel = PlateBatch.new()
		panel.rect = r
		panel.fill = fill
		panel.edge = line
		panel.trim = trim
		const SHADE := Color(0.008,0.014,0.025,0.88)
		const OUTLINE := Color("050b14")
		panel.layer(_rim(Rect2(r.position+Vector2(0,5),r.size),cut),SHADE,SHADE)
		panel.layer(_rim(r.grow(2),cut+1),OUTLINE,OUTLINE)
		panel.layer(_rim(r,cut),line.lightened(0.32),line.darkened(0.48))
		panel.layer(_rim(r.grow(-trim),cut-1),line.darkened(0.81),line.darkened(0.81))
		panel.layer(_rim(r.grow(-trim-2),cut-3),fill.lightened(0.045),fill.darkened(0.36))
		_plates[_plate_slot] = panel
	_plate_slot += 1
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),panel.indices,panel.positions,panel.colors)
	draw_line(r.position+Vector2(cut,1),r.position+Vector2(r.size.x-cut,1),line.lightened(0.59),1.5)
	draw_line(Vector2(r.position.x+cut,r.end.y-1),r.end-Vector2(cut,1),line.darkened(0.19),2)
	if line==GOLD or line==BRASS:
		_glow(Vector2(r.get_center().x,r.position.y),Vector2(minf(150,r.size.x*0.7),13),Color(1,0.79,0.38,0.53))
		_glow(Vector2(r.get_center().x,r.end.y-1),Vector2(minf(103,r.size.x*0.58),12),Color(1,0.58,0.15,0.52))

func _mount(r: Rect2, tint := GOLD, length := 45.0) -> void:
	# Four separate folded metal caps with a hot inner edge.
	for i in 4:
		var d := Vector2(1 if i%2==0 else -1,1 if i<2 else -1)
		var at := r.get_center()-d*r.size/2
		var p := PackedVector2Array()
		for v in [Vector2(0,length),Vector2(0,19),Vector2(19,0),Vector2(length,0),
			Vector2(length-7,7),Vector2(22,7),Vector2(7,22),Vector2(7,length-7)]:
			p.append(at+v*d)
		draw_colored_polygon(p,tint if i<2 else tint.darkened(0.15))
		draw_line(at+d*Vector2(0,19),at+d*Vector2(19,0),tint.lightened(0.68),2.5)
		draw_circle(at+d*Vector2(11.5,11.5),2.7,tint.darkened(0.70))
		draw_circle(at+d*Vector2(11.5,11.5),1.6,tint.lightened(0.4))
		if length>41:
			var detail := PackedVector2Array()
			for v in [Vector2(11,length+24),Vector2(11,31),Vector2(31,11),Vector2(length+24,11)]:
				detail.append(at+v*d)
			draw_polyline(detail,Color(tint,0.57),1.5,true)
			draw_circle(detail[0],2.4,tint)
			draw_circle(detail[3],2.4,tint)

func _knot(at: Vector2, s := 1.0) -> void:
	draw_rect(Rect2(at-Vector2(2,15)*s,Vector2(4,28)*s),Color("b51f16"))
	for i in 4:
		var v := at+Vector2.RIGHT.rotated(i*PI/2)*s*7.3
		draw_circle(v,6*s,Color("951723"),false,5*s)
		draw_circle(v,5*s,Color("ff5433"),false,2*s)
	draw_circle(at,3*s,GOLD)
	draw_circle(at+Vector2(0,16*s),4*s,JADE)
	for i in 5:
		var v := Vector2((i-2)*2.5,0)
		draw_line(at+(Vector2(0,21)+v*0.42)*s,at+(Vector2(0,42)+v)*s,Color("fa3920") if i%2 else Color("b31b15"),3*s)
	draw_line(at+Vector2(-4,23)*s,at+Vector2(4,23)*s,GOLD,3*s)

func _wing(at: Vector2, sign_x: float, s := 1.0) -> void:
	var path := PackedVector2Array()
	for v in [Vector2(0,-8),Vector2(22,-8),Vector2(22,9),Vector2(49,9),Vector2(49,-7),Vector2(35,-7),
		Vector2(35,-20),Vector2(62,-20),Vector2(62,22),Vector2(8,22),Vector2(8,8),Vector2(0,8)]:
		path.append(at+v*Vector2(sign_x,1)*s)
	draw_polyline(path,Color("321915"),11*s)
	draw_polyline(path,BRASS,7*s)
	draw_polyline(path,GOLD,3*s)

func _sign(at: Vector2, title: String, size_x := 468.0, px := 59) -> void:
	var w := maxf(size_x*0.76,(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+98.0))
	var h := float(px+38)
	var r := Rect2(at-Vector2(w,h)*0.5,Vector2(w,h))
	_glow(at,Vector2(w*1.62,h*1.8),Color("051627cf"))
	_cut(Rect2(r.position+Vector2(0,6),r.size),Color("02091ed4"),23)
	_enamel(r,Color("1f3543"),Color("091623"),23)
	_border(r,SILK,23,2.1)
	_border(r.grow(-6),Color("c28043a9"),18,1.3)
	for side in [-1,1]:
		var pin := at+Vector2(w*0.5*side,0)
		_glow(pin,Vector2(71,92),Color("fe97394d"))
		_clover(pin,SILK,1.33)
		_knot(pin+Vector2(0,h*0.5-1),0.70)
	_text(title,at+Vector2(0,2),px,Color("673923"))
	_text(title,at-Vector2(0,2),px,SILK)
	_glow(at-Vector2(0,h*0.5),Vector2(w*0.8,21),Color("ffe19870"))

func _frame(r: Rect2, hot: bool, focus: bool) -> void:
	var tone := JADE if hot else (SILK if focus else Color("b4a078"))
	var line := Color(tone,0.26 if not (hot or focus) else 0.63)
	var f := r.grow(-3)
	_border(f,tone,17,3.0 if hot or focus else 1.65)
	_border(f.grow(-7),line,14,1.15)
	_edging(f,tone)
	for side in [-1,1]:
		var origin := f.get_center()+Vector2(0,side*f.size.y*0.5)
		if hot or focus:
			_glow(origin,Vector2(344,51),Color(tone,0.49))
			_clover(origin,tone)
		else:
			_diamond(origin,4,tone)
	if hot or focus:
		_glow(r.get_center()-Vector2(0,r.size.y*0.33),Vector2(r.size.x,r.size.y*0.6),Color(tone,0.087))

func _clerk(at: Vector2, width: float) -> void:
	var size := Vector2(width,width*0.75)
	_glow(at,size*1.4,Color(1,0.54,0.13,0.22))
	draw_texture_rect(CLERK,Rect2(at-size/2,size),false)

func _night() -> void:
	draw_texture_rect(NIGHT,VIEW,false)
	draw_rect(VIEW,Color("020d22a2"))
	_glow(Vector2(960,128),Vector2(1816,912),Color("20466855"))
	_edging(VIEW.grow(-25),SILK)
	for i in 4:
		var d := Vector2(1 if i%2==0 else -1,1 if i<2 else -1)
		var origin := VIEW.get_center()-d*Vector2(935,515)
		var path := PackedVector2Array()
		for p in [Vector2(0,130),Vector2(0,15),Vector2(15,0),Vector2(130,0)]:
			path.append(origin+p*d)
		draw_polyline(path,Color(SILK,0.7),2,true)
		_diamond(path[0],3,SILK)
		_diamond(path[3],3,SILK)

func _pad(at: Vector2, width: float, c: Color) -> void:
	var center := at-Vector2(0,88)
	_glow(center,Vector2(width*1.61,249),Color(c,0.21))
	draw_set_transform(at,0,Vector2(1,0.134))
	for i in 2:
		draw_arc(Vector2.ZERO,width*(0.56-i*0.084),0,TAU,51,Color(c,0.52 if i else 0.32),3.5,true)
	draw_set_transform(Vector2.ZERO)
	_glow(at,Vector2(width*1.31,23),Color(c,0.65))
	_diamond(at+Vector2(-0.56*width,0),3.6,SILK)
	_diamond(at+Vector2(0.56*width,0),3.6,SILK)

func _chip(p: Vector2, z := 1.0) -> void:
	var size := Vector2(24,29)*z
	_cut(Rect2(p-size/2,size),JADE,4)
	_cut(Rect2(p-size/2,size).grow(-2*z),Color("11504a"),3)
	draw_rect(Rect2(p+Vector2(-6,-18)*z,Vector2(12,4)*z),GOLD)
	var bolt := PackedVector2Array()
	for v in [Vector2(0,-10),Vector2(-7,1),Vector2(-1,1),Vector2(-3,10),Vector2(7,-2),Vector2(1,-2),Vector2(4,-10)]:
		bolt.append(p+v*z)
	draw_colored_polygon(bolt,JADE)
	_glow(p,Vector2(60,69)*z,Color(JADE,0.23))

func _weapon(p: Vector2, id: int, width: float) -> void:
	var size := Vector2(width,width*2/3)
	draw_texture_rect(_picture(0,id),Rect2(p-size/2,size),false)

func _icon(texture: Texture2D, p: Vector2, size: float) -> void:
	draw_texture_rect(texture,Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size),false)

func _meter(r: Rect2, fraction: float, hue: Color) -> void:
	_cut(r.grow(1.5),Color("6d5b37"),4)
	_cut(r,Color("050d14"),3)
	var part := r.grow(-2)
	part.size.x *= clampf(fraction,0,1)
	if part.size.x>0.05:
		_enamel(part,hue.lightened(0.14),hue.darkened(0.26),3)
		if part.size.x>9:
			draw_line(part.position+Vector2(3,1.5),Vector2(part.end.x-3,part.position.y+1.5),hue.lightened(0.5),2)

# Etched ornament is kept off the text line. The central knot is also the
# persistent selection mark, so selection does not depend on the colour rim.
const SILK := Color("ffdfa1")
const LACQUER := Color("0c192c")
const SILVER := Color("92a6b5")
const VELLUM := Color("c6d6e5")

func _diamond(at: Vector2, s: float, color: Color, hollow := false) -> void:
	var p := PackedVector2Array([at+Vector2(0,-s),at+Vector2(s,0),at+Vector2(0,s),at+Vector2(-s,0)])
	if hollow:
		p.append(p[0])
		draw_polyline(p,color,1.8,true)
	else:
		draw_colored_polygon(p,color)

func _clover(at: Vector2,tone: Color,s := 1.0) -> void:
	_diamond(at,s*13,LACQUER)
	for axis in [Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT]:
		_diamond(at+axis*5.4*s,5.0*s,tone,true)
	_diamond(at,2.6*s,tone)

func _rule(at: Vector2,length: float,c: Color = SILK) -> void:
	var a := at+Vector2(length,0)
	draw_line(at,a,Color(c,c.a*0.61),1.5,true)
	_diamond(at,3.8,c)
	_diamond(a,3.8,c)

func _waves(at: Vector2,s: float,tone: Color,dir := 1.0) -> void:
	# Two nested scallops, drawn from a shared baseline for clipped corners.
	for j in 2:
		for k in 4:
			var r := (12.0+k*6.0)*s
			var p := at+Vector2((j*51.0+29.0)*s*dir,0)
			var begin := PI+0.41 if j or dir<0 else PI
			var end := TAU-0.41 if j or dir>0 else TAU
			draw_arc(p,r if not j else r*0.68,begin,end,18,tone,1.3,true)

func _border(r: Rect2,color: Color,cut := 12.0,width := 1.8) -> void:
	var points := _rim(r,cut)
	points.append(points[0])
	draw_polyline(points,color,width,true)

func _edging(r: Rect2,c: Color) -> void:
	for i in 4:
		var d := Vector2(1 if i%2==0 else -1,1 if i<2 else -1)
		var a := r.get_center()-r.size*d*0.5
		var p := PackedVector2Array()
		for v in [Vector2(5,30),Vector2(5,20),Vector2(12,20),Vector2(12,12),Vector2(20,12),Vector2(20,5),Vector2(30,5)]:
			p.append(a+v*d)
		draw_polyline(p,c,1.5,true)
		_diamond(a+Vector2(9,9)*d,3,c)

func _leaf(r: Rect2,lit: bool,picked: bool,hue: Color) -> void:
	var tone := JADE if picked else (SILK if lit else Color("78684f"))
	if picked or lit:
		_glow(r.get_center(),r.size*1.42,Color(tone,0.21))
	_enamel(r,Color("142537"),Color("081120"),13)
	if picked or lit:
		_enamel(r.grow(-2),Color(tone,0.14),Color(tone,0.05),12)
		_border(r.grow(-4),Color(tone,0.29),10)
	_glow(r.get_center(),r.size*0.96,Color(hue,0.21 if lit or picked else 0.11))
	_border(r,tone,13,3.0 if picked else (2.3 if lit else 1.4))
	if picked:
		var p := Vector2(r.get_center().x,r.end.y)
		_glow(p,Vector2(174,34),Color(tone,0.54))
		_clover(p,tone)
	elif lit:
		_edging(r,tone)

func _coin_moon(at: Vector2,radius: float,color: Color,phase := 0.0) -> void:
	var qphase := roundi(phase*1000.0)
	var unit: PackedVector2Array = _moons.get(qphase,PackedVector2Array())
	if unit.is_empty():
		var dir := -1.0 if phase>0.0 else 1.0
		var inner := dir*(absf(phase)*2.0-1.0)
		unit.resize(48)
		for i in 25:
			var a := PI*(float(i)/24.0-0.5)
			unit[i] = Vector2(cos(a)*dir,sin(a))
		for i in range(1,24):
			var a := PI*(0.5-float(i)/24.0)
			unit[24+i] = Vector2(cos(a)*inner,sin(a))
		if _moons.size() < 64:
			_moons[qphase] = unit
	var p := PackedVector2Array()
	p.resize(48)
	for i in 48:
		p[i] = at+unit[i]*radius
	draw_colored_polygon(p,color)

func _fan_emblem(p: Vector2,tint: Color,s := 1.0) -> void:
	for i in 9:
		var a := -1.18+i*0.265
		var b := a+0.222
		var x := Vector2.UP.rotated(a)
		var y := Vector2.UP.rotated(b)
		draw_colored_polygon(PackedVector2Array([p+x*9*s,p+x*25*s,p+y*25*s,p+y*9*s]),tint)
		draw_line(p+x*10*s,p,tint,1.1,true)
	_diamond(p,3.6*s,tint)
