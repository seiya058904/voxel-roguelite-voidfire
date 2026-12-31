extends Resource
## Keep editable source independent of stale geometry from a previous export.
static var packaged := not OS.has_feature("editor") or FileAccess.file_exists("res://project.binary") or "--baked" in OS.get_cmdline_user_args()

const PORTRAITS := ["gun","mod","foe"]

# A single Zstd frame per image avoids dispatching hundreds of tiny
# compressed blocks when opening a 12-item page.
@export_storage var size := Vector2i.ZERO
@export_storage var format := Image.FORMAT_RGBA8
@export_storage var raw_size := 0
@export_storage var data := PackedByteArray()

func encode(image: Image) -> void:
	size = image.get_size()
	format = image.get_format()
	var rgba := image.get_data()
	raw_size = rgba.size()
	data = rgba.compress(FileAccess.COMPRESSION_ZSTD)

func decode() -> Image:
	return Image.create_from_data(size.x,size.y,false,format,data.decompress(raw_size,FileAccess.COMPRESSION_ZSTD))

static func portrait(group: int,id: int) -> Texture2D:
	var key: String = PORTRAITS[group]+"%d"%id
	if packaged:
		return ImageTexture.create_from_image(load("res://baked/icon_"+key+".res").decode())
	return load("res://ui/"+key+".png")

static func available(path: String) -> bool:
	return packaged and ResourceLoader.exists(path)
