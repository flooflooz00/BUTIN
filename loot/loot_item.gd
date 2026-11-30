extends RigidBody3D
## Un objet de butin : il a une valeur, une fragilité, et perd de la valeur quand il se cogne.

const Tuning := preload("res://core/tuning.gd")

signal value_changed(item: RigidBody3D)
signal broke(item: RigidBody3D)

var item_name := "Objet"
var base_value := 100
var value := 100
## 0 = incassable, 1 = normal, 2 = très fragile.
var fragility := 1.0
var is_broken := false
## Matière pour le son des chocs : "glass", "metal", "wood", "plastic" ou "soft".
var sound_material := "soft"

var _last_speed := 0.0
## Délai de grâce au démarrage : les objets se posent sans s'abîmer.
var _hit_cooldown := 1.0
var _visual: Node3D
var _size := Vector3.ONE
## Étiquette « 1500 $ » affichée au-dessus de l'objet quand le joueur le regarde.
var _value_label: Label3D


## visual : le modèle 3D de l'objet, déjà à la bonne taille. Sans modèle, on affiche une boîte de la couleur donnée.
func setup(p_name: String, p_value: int, p_mass: float, size: Vector3, p_fragility: float, color: Color,
		visual: Node3D = null) -> void:
	item_name = p_name
	base_value = p_value
	value = p_value
	mass = p_mass
	fragility = p_fragility
	_size = size
	# Couche 1 = le monde, couche 2 = les vitres : le butin se cogne aux deux.
	collision_mask = 1 | 2

	if visual == null:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		box.material = mat
		mesh.mesh = box
		visual = mesh
	_visual = visual
	add_child(_visual)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	add_child(col)

	_value_label = _make_label(48)
	_value_label.visible = false
	add_child(_value_label)

	# Nécessaire pour détecter les chocs.
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)


func _process(_delta: float) -> void:
	if _value_label.visible:
		# L'étiquette reste au-dessus de l'objet, même s'il tourne.
		_value_label.global_position = global_position + Vector3.UP * (_size.length() / 2.0 + 0.2)


## Affiche ou cache la valeur au-dessus de l'objet (quand le joueur le regarde).
func set_highlighted(on: bool) -> void:
	_value_label.visible = on
	if not on:
		return
	if is_broken:
		_value_label.text = "CASSÉ"
		_value_label.modulate = Color(0.6, 0.6, 0.6)
	elif value < base_value:
		_value_label.text = "%d $" % value
		_value_label.modulate = Color(1.0, 0.6, 0.25) # Orange : abîmé.
	else:
		_value_label.text = "%d $" % value
		_value_label.modulate = Color(1.0, 0.85, 0.3) # Or : intact.


func _physics_process(delta: float) -> void:
	_hit_cooldown = maxf(0.0, _hit_cooldown - delta)
	_last_speed = linear_velocity.length()


func current_value() -> int:
	return 0 if is_broken else value


func is_heavy() -> bool:
	return mass > Tuning.LIFT_LIMIT


func describe() -> String:
	if is_broken:
		return "%s — CASSÉ (0 $)" % item_name
	var text := "%s — %d $" % [item_name, value]
	if value < base_value:
		text += "  (abîmé, valait %d $)" % base_value
	if is_heavy():
		text += "\nTrop lourd : il faut le traîner (ou être plusieurs)"
	elif fragility >= 1.5:
		text += "\nFragile !"
	return text


func _on_body_entered(body: Node) -> void:
	if is_broken or _hit_cooldown > 0.0:
		return
	var impact := _last_speed
	if impact < Tuning.SAFE_IMPACT_SPEED:
		# Petit choc : on l'entend, mais il ne fait pas de dégât et les gardes ne l'entendent pas.
		if impact > 1.0:
			_hit_cooldown = 0.15
			Sfx.play_impact(sound_material, global_position, impact)
		return
	_hit_cooldown = 0.25
	Sfx.play_impact(sound_material, global_position, impact)
	if body.has_method("take_hit"):
		body.call("take_hit", impact * mass) # Un garde touché peut être assommé.
	NoiseBus.emit_noise(global_position, impact / 10.0)
	if fragility <= 0.0:
		return
	var old_value := value
	var loss := int(base_value * Tuning.DAMAGE_PER_SPEED * (impact - Tuning.SAFE_IMPACT_SPEED) * fragility)
	value = maxi(0, value - maxi(loss, 1))
	if value <= int(base_value * Tuning.BROKEN_RATIO):
		_break()
		_popup("CASSÉ !  -%d $" % old_value, 64)
	else:
		_popup("-%d $" % (old_value - value), 48)
	value_changed.emit(self)
	if _value_label.visible:
		set_highlighted(true) # Met à jour le montant affiché.


func _break() -> void:
	is_broken = true
	value = 0
	# Bruit de casse : verre pour tout ce qui a un écran ou de la porcelaine, sinon un gros choc.
	if sound_material == "glass":
		Sfx.play_3d("impact/impactGlass_heavy", global_position, 4.0)
	Sfx.play_3d("impact/impactPlank_medium", global_position, 2.0, 0.15)
	# Tout le modèle devient gris foncé.
	var broken_mat := StandardMaterial3D.new()
	broken_mat.albedo_color = Color(0.22, 0.22, 0.22)
	broken_mat.roughness = 1.0
	_set_material(_visual, broken_mat)
	NoiseBus.emit_noise(global_position, 1.0)
	broke.emit(self)


func _set_material(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for child in node.get_children():
		_set_material(child, mat)


func _make_label(font_size: int) -> Label3D:
	var label := Label3D.new()
	label.font_size = font_size
	label.outline_size = 12
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true # Visible même si un meuble est devant.
	label.top_level = true # Ne tourne pas avec l'objet.
	return label


## Montant perdu qui s'envole en rouge au-dessus de l'objet, puis disparaît.
func _popup(text: String, font_size: int) -> void:
	var label := _make_label(font_size)
	label.text = text
	label.modulate = Color(1.0, 0.25, 0.2)
	get_parent().add_child(label)
	label.global_position = global_position + Vector3.UP * (_size.length() / 2.0 + 0.3)
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position", label.global_position + Vector3.UP * 1.2, 1.5)
	tween.tween_property(label, "modulate:a", 0.0, 1.5).set_delay(0.5)
	tween.chain().tween_callback(label.queue_free)
