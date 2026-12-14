extends SceneTree

func _init() -> void:
	var file:=FileAccess.open("res://build/Godot-LICENSE.txt",FileAccess.WRITE)
	file.store_line(Engine.get_license_text())
	for item in Engine.get_copyright_info():
		file.store_line("\n"+str(item["name"]))
		for part in item["parts"]:
			for attribution in part["copyright"]:
				file.store_line(str(attribution))
			file.store_line(str(part["license"]))
	var terms:=Engine.get_license_info()
	for key in terms:
		file.store_line("\n"+str(key)+"\n"+terms[key])
	file.close()
	quit()
