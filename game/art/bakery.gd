extends Resource
## Keep editable source independent of stale geometry from a previous export.
static var packaged := not OS.has_feature("editor") or FileAccess.file_exists("res://project.binary") or "--baked" in OS.get_cmdline_user_args()

const PORTRAITS := ["gun","mod","foe"]

# Lossless WebP cuts baked portrait storage by ~32% while preserving
# bit-exact RGBA8 pixels on decode (verified by tools/v21/bake.gd).
@export_storage var size := Vector2i.ZERO
@export_storage var format := Image.FORMAT_RGBA8
@export_storage var raw_size := 0
@export_storage var data := PackedByteArray()

func encode(image: Image) -> void:
	size = image.get_size()
	format = image.get_format()
	raw_size = 0
	data = image.save_webp_to_buffer(false)

func decode() -> Image:
	if raw_size == 0:
		var img := Image.new()
		img.load_webp_from_buffer(data)
		return img
	return Image.create_from_data(size.x,size.y,false,format,data.decompress(raw_size,FileAccess.COMPRESSION_ZSTD))

static func portrait(group: int,id: int) -> Texture2D:
	var key: String = PORTRAITS[group]+"%d"%id
	if packaged:
		return ImageTexture.create_from_image(load("res://baked/icon_"+key+".res").decode())
	return load("res://ui/"+key+".png")

static func available(path: String) -> bool:
	return packaged and ResourceLoader.exists(path)
