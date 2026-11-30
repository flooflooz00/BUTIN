extends Node
## Joue les effets sonores (sons Kenney CC0, dossier assets/).
## Chargé au démarrage (autoload « Sfx ») : n'importe quel script peut appeler Sfx.play_3d(...).
##
## Un son est désigné par sa « famille », par exemple "impact/footstep_wood" :
## toutes ses variantes (footstep_wood_000.ogg, _001…) sont chargées, et on en tire une au hasard.

const FOLDERS := {
	"impact": "res://assets/kenney_impact_sounds/",
	"ui": "res://assets/kenney_interface_sounds/",
}

## Matière d'un objet -> famille de sons de choc (sans le suffixe _light/_medium/_heavy).
const IMPACT_BY_MATERIAL := {
	"glass": "impact/impactGlass",
	"metal": "impact/impactMetal",
	"wood": "impact/impactWood",
	"plastic": "impact/impactPlate",
	"soft": "impact/impactSoft",
}

var _cache := {}


## Joue un son à un endroit du monde : il est plus fort quand on est près.
## volume_db : 0 = normal, -6 = deux fois moins fort, +6 = deux fois plus fort.
func play_3d(family: String, position: Vector3, volume_db := 0.0, pitch_jitter := 0.08) -> void:
	var stream := _pick(family)
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.unit_size = 4.0 # Distance (m) jusqu'à laquelle le son garde tout son volume.
	player.max_distance = 40.0
	add_child(player)
	player.global_position = position
	player.finished.connect(player.queue_free)
	player.play()


## Comme play_3d, mais entendu par tous les joueurs de la partie (utilisé par l'hôte
## pour les sons qu'il est seul à calculer : chocs des objets, gardes…).
func play_3d_all(family: String, position: Vector3, volume_db := 0.0, pitch_jitter := 0.08) -> void:
	play_3d(family, position, volume_db, pitch_jitter)
	if Net.is_online():
		_play_remote.rpc(family, position, volume_db, pitch_jitter)


@rpc("any_peer", "call_remote", "unreliable")
func _play_remote(family: String, position: Vector3, volume_db: float, pitch_jitter: float) -> void:
	play_3d(family, position, volume_db, pitch_jitter)


## Joue un son d'interface, entendu pareil partout (alerte, réussite…).
func play_ui(family: String, volume_db := 0.0) -> void:
	var stream := _pick(family)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


## Son de choc d'un objet selon sa matière et la force du choc (vitesse en m/s).
## Entendu par tous les joueurs : seul l'hôte calcule les chocs.
func play_impact(material: String, position: Vector3, impact_speed: float) -> void:
	var base: String = IMPACT_BY_MATERIAL.get(material, "impact/impactSoft")
	var strength := "light"
	if impact_speed > 7.0:
		strength = "heavy"
	elif impact_speed > 3.5:
		strength = "medium"
	var family := "%s_%s" % [base, strength]
	if _variants(family).is_empty(): # Toutes les matières n'ont pas les trois forces.
		family = "%s_medium" % base
	play_3d_all(family, position, clampf(-14.0 + impact_speed * 2.0, -14.0, 3.0))


## Nature du sol sous un point : "wood", "grass" ou "concrete" (pour le bruit des pas).
## Le niveau range cette information dans la métadonnée « surface » des blocs du sol.
## exclude : les corps à ignorer (le personnage lui-même).
func surface_at(world: World3D, position: Vector3, exclude: Array = []) -> String:
	var query := PhysicsRayQueryParameters3D.create(position + Vector3.UP * 0.3, position + Vector3.DOWN * 0.4)
	var ignored: Array[RID] = []
	for rid in exclude:
		ignored.append(rid)
	query.exclude = ignored
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return "wood"
	var collider: Object = hit["collider"]
	return str(collider.get_meta("surface", "wood"))


# --- Chargement des variantes -------------------------------------------------------

func _pick(family: String) -> AudioStream:
	var list := _variants(family)
	if list.is_empty():
		push_warning("Son introuvable : %s" % family)
		return null
	return list[randi() % list.size()]


func _variants(family: String) -> Array:
	if _cache.has(family):
		return _cache[family]
	var parts := family.split("/")
	var list := []
	if parts.size() == 2 and FOLDERS.has(parts[0]):
		for i in 12:
			var path := "%s%s_%03d.ogg" % [FOLDERS[parts[0]], parts[1], i]
			if ResourceLoader.exists(path):
				list.append(load(path))
	_cache[family] = list
	return list
