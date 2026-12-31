extends "../v2/review.gd"
## Deliberately recover the costs of eager loading. Do not use this variant
## for normal frame statistics. Run with the same package and a fresh profile.
const Stage := Main.Stage
var rows := PackedStringArray(["step,ms,load_ms,objects,nodes,resources,vram_mib,texture_mib,buffer_mib"])
var tick := 0
var pictures: Array[Texture2D] = []

func sample(key: String) -> void:
	var duration := (Time.get_ticks_usec()-tick)*0.001
	await _frame(45)
	rows.append("%s,%d,%.3f,%d,%d,%d,%.3f,%.3f,%.3f"%[
		key,Time.get_ticks_msec(),duration,
		Performance.get_monitor(Performance.OBJECT_COUNT),Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)/1048576.0])
	print(rows[-1])
	tick = Time.get_ticks_usec()

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	await _frame(160)
	tick = Time.get_ticks_usec()
	await sample("title")
	for id in [2,8,14,15,28,3]:
		pictures.append(app.ui._picture(0,id))
	await sample("rack_images")
	for id in [2,8,14,15,28,3]:
		Stage.Weapon._model(id)
	await sample("rack_scenes")
	Stage.Weapon.warmup()
	await sample("arsenal")
	for id in World.Encounter.NAMES.size():
		if not app.field.reserve[id].is_empty(): continue
		var foe := Stage.Foe.new(id)
		foe.visible = false
		app.field.add_child(foe)
		app.field.reserve[id].append(foe)
	await sample("bestiary")
	for group in 3:
		for id in [World.Build.WEAPONS.size(),World.Build.MODS.size(),World.Encounter.NAMES.size()][group]:
			pictures.append(app.ui._picture(group,id))
		await sample(["all_guns","all_mods","all_foes"][group])
	pictures.clear()
	app.ui.page_epoch += 2
	await sample("trimmed")
	FileAccess.open(destination.path_join("cost.csv"),FileAccess.WRITE).store_string("\n".join(rows))
	quit()
