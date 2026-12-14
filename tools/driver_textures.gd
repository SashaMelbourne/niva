# Offline only. Unpack textures before importing the character into Godot.
extends SceneTree

func _initialize() -> void:
	for i in int(OS.get_cmdline_user_args()[0]):
		var file:="res://build/driver/"+str(i)
		var image:=Image.new()
		var result:=image.load_ktx_from_buffer(FileAccess.get_file_as_bytes(file+".ktx2"))
		if result!=OK or (image.is_compressed() and image.decompress()!=OK):
			quit(1)
			return
		image.clear_mipmaps()
		image.convert(Image.FORMAT_RGB8)
		if image.save_png(file+".png")!=OK:
			quit(1)
			return
	quit()
