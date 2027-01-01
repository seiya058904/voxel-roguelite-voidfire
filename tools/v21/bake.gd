extends SceneTree
## Lossless build-time snapshots. Used by Windows and Web.
const Stage := preload("res://battle/stage.gd")
const Bakery := preload("res://art/bakery.gd")
const OUT := "res://baked/"
var saved := 0

func _initialize() -> void:
	_run.call_deferred()

func _save(resource: Resource,filename: String,flags := ResourceSaver.FLAG_COMPRESS) -> void:
	if ResourceSaver.save(resource,OUT+filename,flags)!=OK:
		push_error("Geometry export failed: "+filename)
		return
	saved += 1

func _run() -> void:
	if Bakery.packaged or DirAccess.make_dir_recursive_absolute(OUT)!=OK:
		quit(1)
		return
	var started := Time.get_ticks_msec()
	for kind in Stage.Build.WEAPONS:
		_save(Stage.Weapon._model(kind),"gun%d.scn"%kind)
	print("Arsenal ms ",Time.get_ticks_msec()-started)
	started = Time.get_ticks_msec()
	for kind in Stage.World.Encounter.NAMES.size():
		_save(Stage.Foe.Parts.new().build(kind),"foe%d.res"%kind)
	print("Bestiary ms ",Time.get_ticks_msec()-started)
	for i in Stage.Market.LANDS.size():
		started = Time.get_ticks_msec()
		var land: Node3D
		if i==0:
			var moon := Stage.Market.Moon.new()
			moon.build(Stage.World.ARENA*0.5)
			land = moon
		else:
			var region: Stage.Market.Region = Stage.Market.LANDS[i].new()
			region.setup(i,Stage.World.ARENA*0.5,null)
			region.assemble(0)
			land = region
		for child in land.find_children("*","",true,false):
			child.owner = land
		var scene := PackedScene.new()
		if scene.pack(land)==OK:
			_save(scene,"land%d.scn"%i)
		print("District ",i," build + pack ms ",Time.get_ticks_msec()-started)
		land.free()
	# Use the editor-imported pixels, including its alpha-border processing.
	# The release contains only the fast, losslessly compressed representation.
	var counts := [Stage.Build.WEAPONS.size(),Stage.Build.MODS.size(),Stage.World.Encounter.NAMES.size()]
	for group in counts.size():
		for id in counts[group]:
			var key: String = Bakery.PORTRAITS[group]+str(id)
			var pixels := Bakery.portrait(group,id).get_image()
			var icon := Bakery.new()
			icon.encode(pixels)
			_save(icon,"icon_"+key+".res",0)
			var copy: Image = load(OUT+"icon_"+key+".res").decode()
			if copy.get_data()!=pixels.get_data() or copy.get_size()!=pixels.get_size():
				push_error("Lossy portrait "+key)
	print("BAKED ",saved)
	quit(int(saved!=214))
