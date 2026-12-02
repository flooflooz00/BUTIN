extends RigidBody3D
## Un objet de butin : il a une valeur, une fragilité, et perd de la valeur quand il se cogne.
##
## En multijoueur, seul l'hôte le simule (chutes, chocs, dégâts). Chez les autres joueurs,
## il est figé et suit simplement les positions envoyées par l'hôte.

const Tuning := preload("res://core/tuning.gd")

## Vitesse maximale (radians/s) à laquelle un objet tenu pivote pour suivre ses porteurs.
const HELD_TURN_SPEED := 2.5

var item_name := "Objet"
var base_value := 100
var value := 100
## 0 = incassable, 1 = normal, 2 = très fragile.
var fragility := 1.0
var is_broken := false
## Matière pour le son des chocs : "glass", "metal", "wood", "plastic" ou "soft".
var sound_material := "soft"
## Numéro de l'objet dans la villa (le même sur tous les ordinateurs).
var loot_index := 0
## Vrai quand l'objet est rangé dans le sac d'un joueur (il disparaît de la villa).
var stowed := false
## Hôte : piégé par la balance, l'objet bipe (et fait du bruit) dès qu'on le déplace.
var trapped := false
## Hôte : un porteur a des sangles (l'objet s'abîme moins) ; dure un instant après l'avoir lâché.
var _strapped_time := 0.0
var _trap_timer := 0.0

var _last_speed := 0.0
## Délai de grâce au démarrage : les objets se posent sans s'abîmer.
var _hit_cooldown := 1.0
var _visual: Node3D
var _size := Vector3.ONE
## Étiquette « 1500 $ » affichée au-dessus de l'objet quand le joueur le regarde.
var _value_label: Label3D
## Chez les invités : la dernière position reçue de l'hôte, vers laquelle l'objet glisse.
var _net_transform := Transform3D()
var _has_net_transform := false


## visual : le modèle 3D de l'objet, déjà à la bonne taille. Sans modèle, on affiche une boîte de la couleur donnée.
func setup(p_name: String, p_value: int, p_mass: float, size: Vector3, p_fragility: float, color: Color,
		visual: Node3D = null) -> void:
	add_to_group(&"butin") # Le chien repère ainsi les objets qu'on lui lance.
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

	if Net.is_host():
		# Nécessaire pour détecter les chocs.
		contact_monitor = true
		max_contacts_reported = 4
		body_entered.connect(_on_body_entered)
	else:
		# Chez un invité, l'objet ne tombe pas tout seul : il suit l'hôte.
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		freeze = true


func _process(delta: float) -> void:
	if _has_net_transform:
		# Glisse en douceur vers la position envoyée par l'hôte (20 fois par seconde).
		var t := minf(1.0, delta * 15.0)
		var current := global_transform
		var rotation_now := current.basis.get_rotation_quaternion()
		var rotation_target := _net_transform.basis.get_rotation_quaternion()
		global_transform = Transform3D(Basis(rotation_now.slerp(rotation_target, t)),
			current.origin.lerp(_net_transform.origin, t))
	if _value_label.visible:
		# L'étiquette reste au-dessus de l'objet, même s'il tourne.
		_value_label.global_position = global_position + Vector3.UP * (_size.length() / 2.0 + 0.2)


## Chez un invité : nouvelle position reçue de l'hôte.
func net_apply(position_now: Vector3, rotation_now: Quaternion) -> void:
	_net_transform = Transform3D(Basis(rotation_now), position_now)
	if not _has_net_transform:
		global_transform = _net_transform
	_has_net_transform = true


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
	_strapped_time = maxf(0.0, _strapped_time - delta)
	_last_speed = linear_velocity.length()
	if trapped and not stowed and Net.is_host() and _last_speed > 0.3:
		_trap_timer -= delta
		if _trap_timer <= 0.0:
			_trap_timer = 1.0
			Sfx.play_3d_all("ui/tick", global_position, 4.0, 0.0) # Bip !
			NoiseBus.emit_noise(global_position, Tuning.TRAP_NOISE)


func current_value() -> int:
	return 0 if is_broken else value


func is_heavy() -> bool:
	return mass > Tuning.LIFT_LIMIT


## Les petits objets (bijoux, montre, liasses) se rangent dans le sac.
func is_small() -> bool:
	return mass <= Tuning.SMALL_ITEM_MASS


## Hôte : range l'objet dans un sac (il disparaît chez tous les joueurs).
func stow() -> void:
	if Net.is_online():
		_apply_stow.rpc()
	else:
		_apply_stow()


@rpc("authority", "call_local", "reliable")
func _apply_stow() -> void:
	stowed = true
	visible = false
	collision_layer = 0
	collision_mask = 0
	freeze = true
	set_highlighted(false)


## Nombre de porteurs qu'il faut pour soulever l'objet (au-delà, on le traîne).
func lifters_needed() -> int:
	return int(ceil(mass / Tuning.LIFT_LIMIT))


func describe() -> String:
	if is_broken:
		return "%s — CASSÉ (0 $)" % item_name
	var text := "%s — %d $" % [item_name, value]
	if value < base_value:
		text += "  (abîmé, valait %d $)" % base_value
	if is_heavy():
		text += "\nTrop lourd : il faut le traîner, ou le porter à %d" % lifters_needed()
		if is_inside_tree() and get_tree().get_first_node_in_group(&"chariot"):
			text += " (ou le chariot élévateur !)"
	elif is_small():
		text += "\nPetit objet : clic gauche pour le mettre dans le sac"
	elif fragility >= 1.5:
		text += "\nFragile !"
	return text


# --- Transport (calculé par l'hôte) ------------------------------------------------

## Déplace l'objet vers les mains de ceux qui le tiennent. Appelé par l'hôte à chaque image.
## holders : les joueurs qui le tiennent. À plusieurs, leurs forces s'additionnent.
func carry(holders: Array) -> void:
	var target := Vector3.ZERO
	for holder in holders:
		target += holder.call("hold_target")
	target /= holders.size()

	var strength := Tuning.STRENGTH * holders.size()
	var dragging := holders.size() < lifters_needed()
	for holder in holders:
		var id: int = holder.get("peer_id")
		if dragging and Net.has_equipment(id, "diable"):
			strength *= Tuning.DOLLY_STRENGTH # Un diable suffit pour toute l'équipe de porteurs.
			break
	for holder in holders:
		if Net.has_equipment(holder.get("peer_id"), "sangles"):
			_strapped_time = 0.5
	var max_speed := clampf(strength * 4.0 / mass, 0.8, 10.0)
	var desired := (target - global_position) * 12.0
	if desired.length() > max_speed:
		desired = desired.normalized() * max_speed
	if dragging:
		# Pas assez de bras pour le soulever : on le traîne au sol.
		desired.y = linear_velocity.y
	linear_velocity = desired

	# Il pivote pour garder le même angle par rapport au premier porteur, et ne bascule pas.
	var leader: Node3D = holders[0]
	var wanted_yaw: float = leader.global_rotation.y + float(leader.get("held_yaw_offset"))
	var yaw_error := wrapf(wanted_yaw - yaw(), -PI, PI)
	var turn := clampf(yaw_error * 8.0, -HELD_TURN_SPEED, HELD_TURN_SPEED)
	angular_velocity = Vector3(angular_velocity.x * 0.8, turn, angular_velocity.z * 0.8)


## Direction horizontale de l'objet (angle autour de l'axe vertical), même s'il est penché.
func yaw() -> float:
	var forward := global_transform.basis.z
	return atan2(forward.x, forward.z)


# --- Chocs et dégâts (calculés par l'hôte) -----------------------------------------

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
	var loss := int(base_value * Tuning.DAMAGE_PER_SPEED * (impact - Tuning.SAFE_IMPACT_SPEED) * fragility)
	if _strapped_time > 0.0:
		loss = int(loss * Tuning.STRAPS_DAMAGE) # Bien sanglé, il encaisse mieux.
	var new_value := maxi(0, value - maxi(loss, 1))
	var breaks := new_value <= int(base_value * Tuning.BROKEN_RATIO)
	if breaks:
		NoiseBus.emit_noise(global_position, 1.0)
	# Tout le monde voit les dégâts (montant en rouge, objet cassé).
	if Net.is_online():
		_apply_damage.rpc(new_value, breaks)
	else:
		_apply_damage(new_value, breaks)


## Appliqué chez tous les joueurs : nouvelle valeur, montant perdu en rouge, et casse éventuelle.
@rpc("authority", "call_local", "reliable")
func _apply_damage(new_value: int, breaks: bool) -> void:
	var old_value := value
	value = new_value
	if breaks:
		_break()
		_popup("CASSÉ !  -%d $" % old_value, 64)
	else:
		_popup("-%d $" % (old_value - value), 48)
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
