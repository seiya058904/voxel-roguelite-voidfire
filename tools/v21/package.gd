extends SceneTree
## This runs from outside the extracted PCK. A successful procedural fallback
## in the source project is insufficient evidence of a complete export.
const Stage := preload("res://battle/stage.gd")
const Bakery := preload("res://art/bakery.gd")
var failed := false

func verify(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	if not Bakery.packaged or not FileAccess.file_exists("res://project.binary"):
		push_error("Supply the exported game with --main-pack")
		quit(1)
		return
	var font := load("res://web/VoidfireSC.otf") as FontFile
	verify(font!=null and font.has_char("虚".unicode_at(0)) and not font.allow_system_fallback,"Embedded Chinese glyphs")
	verify(not ResourceLoader.exists("res://web/NotoSansSC-Bold.otf"),"Full development font in package")
	for id in Stage.Build.WEAPONS:
		var path := "res://baked/gun%d.scn"%id
		var gun := Stage.Weapon.new(id)
		verify(Stage.Weapon._model(id).resource_path==path and gun._jet!=null,path)
		gun.set_rank(2)
		gun.pose(0.2,0.4,0.5)
		gun.free()
	for id in Stage.World.Encounter.NAMES.size():
		var path := "res://baked/foe%d.res"%id
		var foe := Stage.Foe.new(id)
		verify(foe.body.mesh.resource_path==path and foe.body.mesh.get_surface_count()>0,path)
		foe.free()
	var counts := [Stage.Build.WEAPONS.size(),Stage.Build.MODS.size(),Stage.World.Encounter.NAMES.size()]
	var icons := 0
	for group in counts.size():
		for id in counts[group]:
			var tex := Bakery.portrait(group,id)
			verify(tex.get_size()==[Vector2(768,512),Vector2(256,256),Vector2(512,512)][group],"icon %d/%d"%[group,id])
			icons += 1
	var moon: Stage.Market.Moon = load("res://baked/land0.scn").instantiate()
	verify(moon.lamps.size()==30 and moon.berths.fans.size()==8,"Moon lanterns and rotors")
	verify(moon.gates.dials.size()==2 and moon.quay.train.size()>0 and moon.gates.moon!=null,"Moon rig")
	verify(moon.get_node("PositionLights").material_override == moon.lights,"Moon shared lamps")
	var initial := moon.lamps[0].rotation.z
	moon.advance(1.23)
	verify(moon.lamps[0].rotation.z!=initial and moon.quay.track.size()==2,"Moon animation")
	moon.free()
	var batches := 0
	var instances := 0
	for id in range(1,Stage.Market.LANDS.size()):
		var path := "res://baked/land%d.scn"%id
		var land: Stage.Market.Region = load(path).instantiate()
		verify(land.site==id and land.close_sky!=null and land.wide_sky!=null,path)
		var bodies := land.find_children("*","MultiMeshInstance3D",true,false)
		verify(bodies.size()>1,path+" scenery")
		for body: MultiMeshInstance3D in bodies:
			var batch := body.multimesh
			var stride := 20 if batch.use_colors else 16
			var data: PackedFloat32Array = batch.get_meta(&"instances",PackedFloat32Array())
			verify(batch.instance_count>0 and data.size()==batch.instance_count*stride,path+" instance buffer")
			batches += 1
			instances += batch.instance_count
		land.restore(null)
		for body: MultiMeshInstance3D in bodies:
			verify(not body.multimesh.has_meta(&"instances"),path+" consumed")
		for near in [true,false]:
			land.display(near)
			land.advance(1.23)
		land.free()
	print("PACK resources=",Stage.Build.WEAPONS.size()+Stage.World.Encounter.NAMES.size()+Stage.Market.LANDS.size(),
		" icons=",icons," batches=",batches," instances=",instances," failed=",failed)
	quit(int(failed))
