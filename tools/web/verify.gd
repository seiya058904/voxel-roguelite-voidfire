extends SceneTree
## Run outside the Web PCK. Exercise the embedded font without any OS
## fallback, require all source recordings and check motion dispatch.
const Foe := preload("res://art/foe.gd")
const K := preload("res://battle/species.gd").Id
var glyphs := {}
var clips := 0
var failed := false

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true

func scan(root: String, folder: String) -> void:
	var path := root+"/"+folder
	for file in DirAccess.get_files_at(path):
		var key := folder+"/"+file
		if file.get_extension() in ["wav","ogg"]:
			check(load("res://"+key) is AudioStream,key)
			clips += 1
		elif file.ends_with(".gd"):
			var source := FileAccess.get_file_as_string(root+"/"+key)
			for i in source.length():
				var code := source.unicode_at(i)
				if code>=32:
					glyphs[code] = true
	for child in DirAccess.get_directories_at(path):
		scan(root,folder+"/"+child)

func _initialize() -> void:
	var root_dir := OS.get_cmdline_user_args()[0]
	for dir in ["art","battle","audio","ui"]:
		scan(root_dir,dir)
	for c in FileAccess.get_file_as_string(root_dir+"/main.gd"):
		if c.unicode_at(0)>=32: glyphs[c.unicode_at(0)] = true
	if OS.get_cmdline_user_args().size() > 1:
		# Ship a small, already imported mip of the actual title on the loading page.
		var title: Texture2D = load("res://ui/voidfire.png")
		var image := title.get_image()
		check(image != null and image.get_mipmap_count()>=3 and not image.is_compressed(),"Missing title mipmaps")
		if not failed:
			var pixels := image.get_data().slice(image.get_mipmap_offset(2),image.get_mipmap_offset(3))
			var mark := Image.create_from_data(image.get_width()>>2,image.get_height()>>2,false,image.get_format(),pixels)
			check(mark.save_webp(OS.get_cmdline_user_args()[1],true,0.94)==OK,"Cannot write title")
	var font: FontFile = load("res://web/VoidfireSC.otf")
	for unused in ["ui/placard.png","ui/casing.png","ui/logo.png","ui/action.png","web/NotoSansSC-Bold.otf"]:
		check(not ResourceLoader.exists("res://"+unused),"Unexpected resource "+unused)
	check(not font.allow_system_fallback,"Must not require a local font")
	for code in glyphs:
		check(font.has_char(code),"Missing glyph "+String.chr(code))
	check(clips>=214 and glyphs.size()>=950,"Incomplete source inventory")
	for kind in K.FOUNDRY:
		var material := Foe.web_family(kind)
		var bounds := [0,100,200,300,400,600]
		var index := 0
		for first in [K.RATTLE,K.TOP,K.SKATER,K.BARGE]:
			if kind>=first: index += 1
		var joints: PackedVector2Array = Foe.geometry(kind).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		for uv in joints:
			var joint := roundi(uv.x)
			if joint<bounds[index] or joint>=bounds[index+1]:
				check(false,"Unexpected joint %d for %d"%[joint,kind])
				break
		check(material.shader.code.begins_with("#define FAMILY %d\n"%[1,5,2,3,4][index]),"Wrong motion family")
	print("WEB glyphs=",glyphs.size()," audio=",clips," families=",Foe.families.size()," failed=",failed)
	quit(int(failed))
