extends SceneTree
## A rendered-driver compilation check with no scene or file writes. The
## launcher also checks the engine log because a bad shader can return code 0.
var loaded: Array[ShaderMaterial] = []

func _initialize() -> void:
	_scan.call_deferred()

func _scan() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Use a rendering driver for shader preflight")
		quit(1)
		return
	_directory("res://art")
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	print("SHADERS ",loaded.size()," materials")
	quit(int(loaded.size()==0))

func _directory(dir: String) -> void:
	for entry in DirAccess.get_files_at(dir):
		if entry.get_extension()!="gdshader": continue
		var path := dir.path_join(entry)
		var material := ShaderMaterial.new()
		material.shader = load(path)
		material.get_rid()
		material.shader.get_shader_uniform_list()
		loaded.append(material)
	for nested in DirAccess.get_directories_at(dir): _directory(dir.path_join(nested))
