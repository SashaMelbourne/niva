extends RefCounted

# Outlines from the light lettering and projecting sign drawings in the WB pickup point manual.
const NAMEPLATE:=preload("res://assets/shop/wildberries.svg")
const BLADE:=preload("res://assets/shop/wb.svg")

static func face(parent: Node3D,at: Vector3,yaw: float,width: float,texture: Texture2D,outdoors:=false) -> void:
	var panel:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(width,width/texture.get_size().aspect())
	if outdoors:
		# Fade the lit face and its metal housing together as the camera passes the wall.
		var sign_material:=ShaderMaterial.new()
		sign_material.shader=preload("res://shaders/shop_sign.gdshader")
		sign_material.set_shader_parameter("print_map",texture)
		parent.storefront_materials.append(sign_material)
		quad.material=sign_material
	else:
		var ink:=StandardMaterial3D.new()
		ink.albedo_texture=texture
		ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ink.emission_enabled=true
		ink.emission_texture=texture
		ink.emission=Color.BLACK
		ink.emission_energy_multiplier=1.24
		ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		quad.material=ink
	panel.mesh=quad
	panel.position=at
	panel.rotation.y=yaw
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(panel)
