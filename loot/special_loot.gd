extends "res://loot/loot_item.gd"
## Les objets spéciaux du GDD : des objets vivants ou instables qui ajoutent une règle.
## - « perroquet » : quand on le transporte, il crie (« AU VOLEUR ! ») et les gardes l'entendent ;
## - « nitro » : la bouteille de nitroglycérine explose au moindre gros choc. L'explosion
##   assomme les gardes proches, envoie valser les objets et déclenche l'alarme.
## Seul l'hôte décide (cris, explosion) ; tout le monde voit et entend le résultat.

const PARROT_LINES := [
	"AU VOLEUR !", "COCO VEUT UN BISCUIT !", "Bonjour monsieur le notaire !", "ALERTE ! ALERTE !",
	"Coucou !", "Qui va là ?", "Ça va, ça va !", "Les mains en l'air !",
]

## "perroquet" ou "nitro".
var kind := ""
var _talk_timer := 3.0
var _bubble: Label3D


func _ready() -> void:
	_bubble = Label3D.new()
	_bubble.font_size = 56
	_bubble.outline_size = 12
	_bubble.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.no_depth_test = true
	add_child(_bubble)


func describe() -> String:
	var text := super.describe()
	if is_broken:
		return text
	match kind:
		"perroquet":
			return text + "\nIl crie quand on le transporte : les gardes l'entendent !"
		"nitro":
			return text + "\nNITRO : un choc trop fort, et BOUM !"
	return text


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _bubble.modulate.a > 0.0:
		_bubble.modulate.a = maxf(0.0, _bubble.modulate.a - delta * 0.4)
		_bubble.position = Vector3.UP * (_size.y / 2.0 + 0.5)
	if kind != "perroquet" or stowed or is_broken or not Net.is_host():
		return
	# Transporté (à la vitesse d'un porteur), le perroquet parle fort ; posé ou glissant
	# doucement sur le pont du yacht, il bavarde de temps en temps, tout bas.
	var carried := _last_speed > 1.0
	_talk_timer -= delta * (1.0 if carried else 0.12)
	if _talk_timer <= 0.0:
		_talk_timer = randf_range(3.5, 6.0)
		var line: String = PARROT_LINES[randi() % PARROT_LINES.size()]
		NoiseBus.emit_noise(global_position, Tuning.PARROT_NOISE if carried else Tuning.PARROT_NOISE * 0.3)
		if Net.is_online():
			_squawk.rpc(line)
		else:
			_squawk(line)


@rpc("authority", "call_local", "reliable")
func _squawk(line: String) -> void:
	_bubble.text = line
	_bubble.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_bubble.position = Vector3.UP * (_size.y / 2.0 + 0.5)
	Sfx.play_3d("ui/glitch", global_position, 2.0, 0.25)


func _on_body_entered(body: Node) -> void:
	if kind == "nitro" and not is_broken and _hit_cooldown <= 0.0 and _last_speed > Tuning.NITRO_IMPACT:
		_explode_host()
		return
	super._on_body_entered(body)


## Hôte : la nitro saute. Les gardes proches sont assommés, les objets voltigent, l'alarme sonne.
func _explode_host() -> void:
	var center := global_position
	NoiseBus.emit_noise(center, 1.0)
	var alarm := get_tree().get_first_node_in_group(&"alarme")
	if alarm:
		alarm.call("trigger", "nitro")
	for guard in get_tree().get_nodes_in_group(&"gardes"):
		if (guard as Node3D).global_position.distance_to(center) < Tuning.NITRO_RADIUS and guard.has_method("take_hit"):
			guard.call("take_hit", 9999.0)
	for item in get_tree().get_nodes_in_group(&"butin"):
		if item == self or not item is RigidBody3D or item.get("stowed"):
			continue
		var offset: Vector3 = (item as RigidBody3D).global_position - center
		if offset.length() < Tuning.NITRO_RADIUS:
			var push := (offset.normalized() + Vector3.UP * 0.6) * (Tuning.NITRO_RADIUS - offset.length()) * 2.5
			(item as RigidBody3D).apply_central_impulse(push * (item as RigidBody3D).mass)
	if Net.is_online():
		_explode.rpc()
	else:
		_explode()


@rpc("authority", "call_local", "reliable")
func _explode() -> void:
	value = 0
	is_broken = true
	_visual.visible = false
	_popup("BOUM !", 96)
	Sfx.play_3d("impact/impactMetal_heavy", global_position, 8.0, 0.1)
	Sfx.play_3d("impact/impactGlass_heavy", global_position, 6.0, 0.1)
	# Un éclair et un nuage de fumée.
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.6, 0.2)
	flash.light_energy = 12.0
	flash.omni_range = 9.0
	add_child(flash)
	flash.create_tween().tween_property(flash, "light_energy", 0.0, 0.6)
	var smoke := CPUParticles3D.new()
	smoke.one_shot = true
	smoke.amount = 40
	smoke.lifetime = 1.6
	smoke.explosiveness = 0.95
	smoke.direction = Vector3.UP
	smoke.spread = 180.0
	smoke.initial_velocity_min = 2.0
	smoke.initial_velocity_max = 5.0
	smoke.gravity = Vector3(0.0, 0.5, 0.0)
	smoke.scale_amount_min = 0.4
	smoke.scale_amount_max = 1.0
	var puff := SphereMesh.new()
	puff.radius = 0.3
	puff.height = 0.6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.3, 0.32, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = mat
	smoke.mesh = puff
	add_child(smoke)
	smoke.emitting = true
	# Et une gerbe de flammes orange, plus courte.
	var fire := smoke.duplicate() as CPUParticles3D
	fire.amount = 30
	fire.lifetime = 0.6
	fire.initial_velocity_min = 3.0
	fire.initial_velocity_max = 7.0
	fire.scale_amount_min = 0.3
	fire.scale_amount_max = 0.7
	var flame := SphereMesh.new()
	flame.radius = 0.25
	flame.height = 0.5
	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.albedo_color = Color(1.0, 0.55, 0.1)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.45, 0.05)
	flame_mat.emission_energy_multiplier = 4.0
	flame.material = flame_mat
	fire.mesh = flame
	add_child(fire)
	fire.emitting = true
