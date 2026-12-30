extends "review.gd"
## Measure the projection of the animated enemy poses in the real codex.
## The calibration pass widens the lens for measuring clipped silhouettes only.
const Booth := preload("res://art/exhibit.gd")
func _run() -> void:
	if DisplayServer.get_name()=="headless":
		print("No silhouette measurement in headless mode")
		quit(1)
		return
	var exhibit := Booth.new()
	root.add_child(exhibit)
	var items := []
	for item in args:
		if item.is_valid_int(): items.append(int(item))
	if items.is_empty(): items = range(World.Encounter.Kind.BARGE,World.Encounter.NAMES.size())
	var calibrate := "--measure" in args
	for id in items:
		for grade in (3 if World.Encounter.is_boss(id) else 1):
			exhibit.select(Booth.Subject.ENEMY,id,grade)
			var original := exhibit.home_size
			if calibrate: exhibit.home_size *= 1.68
			var rect := Rect2i()
			var safe := Rect2i(Vector2i.ZERO,exhibit.size).grow(-5)
			var n := 0
			var points := []
			var fails := 0
			for i in 42: points.append(i*0.171)
			points.append_array([2.255,2.364,2.39,2.417,5.903,5.988,6.014,6.078])
			for moment in points:
				exhibit.t = moment
				exhibit.animate(0.0,true)
				await RenderingServer.frame_post_draw
				var used := exhibit.get_texture().get_image().get_used_rect()
				if not safe.encloses(used) or not used.has_area(): fails += 1
				rect = used if n==0 else rect.merge(used)
				n += 1
			var units := exhibit.home_size/exhibit.size.y
			var y := exhibit.anchor.y-(rect.get_center().y-exhibit.size.y*0.5)*units/cos(exhibit.elevation)
			var size := maxf(rect.size.y,rect.size.x/exhibit.size.aspect())*units*1.107
			print("EDGE ",id,".",grade," base=",snappedf(original,0.001)," y=",snappedf(exhibit.anchor.y,0.001),
				" bounds=",rect," fit=(",snappedf(size,0.01),",",snappedf(y,0.01),") fails=",fails)
			if fails>0: rc = 1
			if "--swivel" in args:
				var err := 0
				for a in 16:
					exhibit.resting = true
					exhibit.turn = TAU*a/16.0
					for h in [0.0,-0.68,0.68]:
						exhibit.pitch = h
						for point in [1.0,2.364,5.988]:
							exhibit.t = point
							exhibit.animate(0.0,true)
							await RenderingServer.frame_post_draw
							var used := exhibit.get_texture().get_image().get_used_rect()
							if not safe.encloses(used) or not used.has_area():
								if err<4: print("MISS ",id," ",a," ",h," ",point," ",used)
								err += 1
				exhibit.reset_angle()
				print("TURN ",id,".",grade," poses=144 missed=",err)
				if err>0: rc = 1
	exhibit.free()
	quit(rc)
