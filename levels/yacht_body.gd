extends AnimatableBody3D
## La coque du yacht : elle tangue doucement (roulis et tangage) autour de la passerelle.
## C'est un corps « animé » : les joueurs et les gardes tiennent debout dessus, et le butin
## posé sur le pont glisse d'un bord à l'autre. Le mouvement suit l'horloge commune de la
## partie : il est le même chez tous les joueurs.

const Tuning := preload("res://core/tuning.gd")


func _ready() -> void:
	sync_to_physics = true
	var deck := PhysicsMaterial.new()
	deck.friction = Tuning.YACHT_DECK_FRICTION # Un pont bien ciré : ça glisse.
	physics_material_override = deck


func _physics_process(_delta: float) -> void:
	var scene := get_tree().current_scene
	var clock: float = scene.get("elapsed") if scene and scene.get("elapsed") != null else 0.0
	rotation = Vector3(deg_to_rad(sin(clock * 0.8) * Tuning.YACHT_ROLL), 0.0, deg_to_rad(sin(clock * 0.5 + 1.0) * Tuning.YACHT_PITCH))
