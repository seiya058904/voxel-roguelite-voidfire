extends Control
## Etched brass, jade enamel and illuminated glass for the 1920 x 1080 canvas.
const Catalog := preload("res://battle/build.gd")
const Roster := preload("res://battle/encounter.gd")
var GUN_COUNT := Catalog.WEAPONS.size()
var ICONS: Dictionary[int, Texture2D] = {}
var PARTS: Array[Texture2D] = []
var FOES: Array[Texture2D] = []
const FACE := preload("panda.png")
const INK := Color("08121f")
const PLATE := Color("0b262f")
const PANEL := Color("0f2d35")
const GOLD := Color("ffc85a")
const LIGHT := Color("fff4d6")
const DIM := Color("a4c6c5")
const JADE := Color("60ffcf")
const RED := Color("ff554c")
const TONES := Catalog.TONES
const VIEW := Rect2(0,0,1920,1080)
const NIGHT := preload("night.png")
const PLACARD := preload("placard.png")
const CASING := preload("casing.png")
const ACTION := preload("action.png")
const CLERK := preload("clerk.png")
const HUES := [Color("ff9526"),Color("fb5787"),Color("fa6159"),Color("58b9ff"),
	Color("ff4d52"),Color("ff8227"),Color("2fe6fc"),Color("40ffc2"),
	Color("59d8ff"),Color("ad93ff"),Color("ff892e"),Color("ff5c4a")]
const BRASS := Color("b47830")
const EDGE := Color("52837c")
const ICE := Color("bffff1")
const DARK := Color("06171c")
var font := SystemFont.new()
var number := SystemFont.new()
var gleam := GradientTexture2D.new()
var clock := 0.0

func _theme() -> void:
	for id in Catalog.WEAPONS:
		ICONS[id] = load(Catalog.icon_path(id))
	for id in Catalog.MODS.size():
		PARTS.append(load("res://ui/mod%d.png"%id))
	for id in Roster.NAMES.size():
		FOES.append(load("res://ui/foe%d.png"%id))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"])
	font.font_weight = 760
	number.font_names = PackedStringArray(["Bahnschrift","Arial Black","Segoe UI"])
	number.font_weight = 850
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

func _text(s: String, center: Vector2, px: int, color: Color = LIGHT, numeric := false, left := false, edge := 0) -> void:
	var f := number if numeric else font
	var width := f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var at := center + Vector2(0 if left else -width/2, (f.get_ascent(px)-f.get_descent(px))/2)
	at = at.round()
	if edge:
		draw_string_outline(f,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,edge,INK)
	draw_string(f,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)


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
	var size := Vector2(size_x*1.24,189)
	var r := Rect2(at-size/2-Vector2(0,4),size)
	draw_texture_rect(PLACARD,Rect2(r.position+Vector2(0,6),r.size),false,Color(0,0,0,0.58))
	draw_texture_rect(PLACARD,r,false)
	_text(title,at+Vector2(0,4),px,Color("9b3e10"),false,false,7)
	_text(title,at-Vector2(0,2),px,Color("ffe19b"))
	_glow(at-Vector2(0,47),Vector2(190,12),Color(1,0.95,0.47,0.58))
	for side in [-1,1]:
		_glow(at+Vector2(side*size.x*0.434,0),Vector2(130,146),Color(1,0.22,0.03,0.27))

func _frame(r: Rect2, hot: bool, focus: bool) -> void:
	var tone := Color(1.15,1.10,1.12) if hot else (Color.WHITE if focus else Color(0.69,0.79,0.86))
	draw_texture_rect(CASING,r.grow(9),false,tone)
	if hot:
		_glow(Vector2(r.get_center().x,r.position.y+15),Vector2(347,57),Color(1,0.85,0.29,0.72))
		_glow(Vector2(r.get_center().x,r.end.y-14),Vector2(278,42),Color(1,0.61,0.11,0.59))

func _clerk(at: Vector2, width: float) -> void:
	var size := Vector2(width,width*0.75)
	_glow(at,size*1.4,Color(1,0.54,0.13,0.22))
	draw_texture_rect(CLERK,Rect2(at-size/2,size),false)

func _night() -> void:
	draw_texture_rect(NIGHT,VIEW,false)
	draw_rect(VIEW,Color(0.01,0.02,0.055,0.42))
	for i in 4:
		var d := Vector2(1 if i%2==0 else -1,1 if i<2 else -1)
		var origin := VIEW.get_center()-d*Vector2(937,517)
		var path := PackedVector2Array()
		for p in [Vector2(0,120),Vector2(0,0),Vector2(38,0),Vector2(38,19),Vector2(0,19),Vector2(0,38),
			Vector2(19,38),Vector2(19,0),Vector2(120,0)]:
			path.append(origin+p*d)
		draw_polyline(path,Color("734426"),6)
		draw_polyline(path,GOLD,2)

func _pad(at: Vector2, width: float, c: Color) -> void:
	var cone := PackedVector2Array([at+Vector2(-width*0.78,-191),at+Vector2(width*0.78,-191),
		at+Vector2(width*0.41,-4),at+Vector2(-width*0.41,-4)])
	draw_polygon(cone,PackedColorArray([Color(c,0),Color(c,0),Color(c,0.25),Color(c,0.25)]))
	var base := Rect2(at-Vector2(width/2,7),Vector2(width,16))
	_glow(at-Vector2(0,49),Vector2(width*1.72,202),Color(c,0.33))
	_cut(base,Color("050914"),7)
	_enamel(base.grow(-2),c.darkened(0.43),c.darkened(0.95),6)
	_glow(at-Vector2(0,6),Vector2(width*1.34,37),Color(c,0.9))
	draw_line(at-Vector2(width*0.43,5),at+Vector2(width*0.43,-5),c.lightened(0.55),2)
	draw_rect(Rect2(at-Vector2(27,1),Vector2(54,5)),c)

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
	draw_texture_rect(ICONS[id],Rect2(p-size/2,size),false)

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
