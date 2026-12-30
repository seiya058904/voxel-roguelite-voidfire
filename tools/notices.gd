extends SceneTree
## Write the engine and third-party notices of the exact editor used for export.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		push_error("Expected one output location")
		quit(1)
		return
	var file := FileAccess.open(args[0],FileAccess.WRITE)
	if file==null:
		quit(2)
		return
	file.store_line("Godot Engine "+Engine.get_version_info().string+"\n")
	file.store_line(Engine.get_license_text())
	for entry in Engine.get_copyright_info():
		file.store_line("\n"+entry.name)
		for part in entry.parts:
			for holder in part.copyright:
				file.store_line("Copyright "+holder)
			file.store_line("License: "+part.license)
	var licenses := Engine.get_license_info()
	for key in licenses:
		file.store_line("\n"+key+"\n"+licenses[key])
	file.close()
	quit()
