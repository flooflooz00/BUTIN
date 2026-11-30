extends MeshInstance3D
## Le filtre « style BUTIN » : les contours de bande dessinée (core/style_butin.gdshader).
##
## C'est un rectangle collé devant la caméra active, que le shader étire sur tout l'écran.
## Il suit la caméra utilisée à l'instant (celle du joueur, ou d'un coéquipier en spectateur).

const SHADER := preload("res://core/style_butin.gdshader")


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	# Dessiné avant les autres objets transparents (vitres, cônes, étiquettes) :
	# ils restent par-dessus les contours.
	mat.render_priority = -100
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0 # Jamais caché par le calcul de visibilité.
	visible = Settings.outlines


func _process(_delta: float) -> void:
	visible = Settings.outlines
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_transform = camera.global_transform.translated_local(Vector3(0.0, 0.0, -1.0))
