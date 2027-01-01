extends RefCounted
## Populate the same font atlases CanvasItem will use. Outlined titles require
## a separate raster per glyph and stroke width. Keep this on the main thread.
const Catalog := preload("res://battle/build.gd")
const Campaign := preload("res://battle/campaign.gd")
const Roster := preload("res://battle/encounter.gd")
const DIGITS := "0123456789"

static func prepare(owner: Control, font: Font, number: Font) -> void:
	if DisplayServer.get_name()=="headless" or not owner.is_inside_tree():
		return
	var tree := owner.get_tree()
	# The entry scene provides the browser's input capabilities after
	# adding the display. Prepare only the sizes used by this layout.
	await tree.process_frame
	if not is_instance_valid(owner) or not owner.is_inside_tree():
		return
	var mobile: bool = owner.get("touch_mode")==true
	var words := [
		[35,9,Campaign.NAMES[0]+" / 第1波"], [41 if mobile else 22,0 if mobile else 5,"第 / 波"+DIGITS],
		[36 if mobile else 24,6 if mobile else 5,DIGITS+" /",true],
		[64 if mobile else 42,6,DIGITS+":",true], [31 if mobile else 21,4,"Lv."+DIGITS,true],
		[46 if mobile else 34,0 if mobile else 5,DIGITS,true], [31 if mobile else 24,5,"+"+DIGITS,true],
		[59,0,"强化选择"], [34 if mobile else 26,0,"已装备"], [57,0,"夜市补给"],
		[35 if mobile else 32,6,"第波完成 "+DIGITS], [29 if mobile else 23,4,"击破 · 电池已回收"+DIGITS],
		[31 if mobile else 23,6,"点卡面预览 · 锁定可保留商品 刷新后无法撤回交易" if mobile else "选中武器可出售或合成 · 锁定会保留商品 未花完的电池可留到下波"],
		[31 if mobile else 20,0,"锁定解锁"], [30 if mobile else 21,0,"首击间隔秒. "+DIGITS],
		[32 if mobile else 21,0,"撤回交易 Ctrl+Z可合成"],
		[33 if mobile else 26,0,"刷新 [R] −购买还差枚电池下一波 ·"+Campaign.NAMES[1]+DIGITS],
		[33 if mobile else 29,0,"已装备 / "+DIGITS], [40 if mobile else 37,0,"下一波 ›"], [42,0,DIGITS,true],
		[25 if mobile else 19,4,"I",true], [30 if mobile else 23,0,Roster.HINTS[Campaign.SCOUT[1]]],
	]
	if mobile:
		words.append_array([[46,6,DIGITS+"/",true],[37,4,"Lv."+DIGITS,true],[37,0,DIGITS+".×"]])
	for info in Catalog.MODS:
		words.append([46 if mobile else 41,6,info[0]])
		words.append([34 if mobile else 25,0,info[1]])
	for info in Catalog.WEAPONS.values()+Catalog.MODS:
		words.append([38 if mobile else 34,5,info[0]])
		words.append([32 if mobile else 23,0,info[1]])
	for name in Campaign.NAMES.slice(1)+Campaign.PARADE:
		words.append([35,9,name])
	var ts := TextServerManager.get_primary_interface()
	var until := Time.get_ticks_usec()+300
	for row in words:
		var rids := (number if row.size()==4 else font).get_rids()
		if rids.is_empty():
			continue
		var rid := rids[0]
		var px: int = row[0]
		var stroke: int = row[1]
		var s: String = row[2]
		for i in s.length():
			var glyph := ts.font_get_glyph_index(rid,px,s.unicode_at(i),0)
			if glyph==0:
				continue
			ts.font_render_glyph(rid,Vector2i(px,0),glyph)
			if stroke:
				ts.font_render_glyph(rid,Vector2i(px,stroke),glyph)
			if Time.get_ticks_usec()>=until:
				await tree.process_frame
				if not is_instance_valid(owner) or not owner.is_inside_tree():
					return
				until = Time.get_ticks_usec()+300
