extends RefCounted
## Le poste de conduite d'un véhicule (chariot élévateur, grue) : qui est aux commandes ?
##
## L'hôte décide : un joueur libre qui appuie sur E près du poste en prend les commandes,
## le conducteur qui rappuie sur E en descend. Le numéro du conducteur part dans l'instantané
## réseau ; chaque ordinateur « assoit » alors son joueur local s'il est le conducteur
## (player.vehicle), et le joueur envoie ses commandes (player.drive_input) à l'hôte.

## Identifiant réseau du conducteur (0 = personne).
var driver_id := 0
## Le joueur qui conduit (chez l'hôte), ou null.
var driver: Node3D = null
## Distance (m) à laquelle on peut monter.
var reach := 1.8

var _was_pressing := {}
var _was_action := false


## Hôte : à chaque image. players : les joueurs libres ; seat : là où monter.
## Renvoie vrai quand le conducteur vient d'appuyer sur Espace (prendre ou lâcher).
func host_update(players: Array, seat: Vector3) -> bool:
	# Le conducteur a été attrapé (il n'est plus dans les joueurs libres) : le poste se libère.
	if driver and not players.has(driver):
		_set_driver(null)
	var action_pressed := false
	for p in players:
		var id: int = p.get("peer_id")
		var pressing: bool = p.get("interacting")
		var just_pressed: bool = pressing and not _was_pressing.get(id, false)
		_was_pressing[id] = pressing
		if not just_pressed:
			continue
		if p == driver:
			_set_driver(null) # Il descend.
		elif driver == null and p.get("vehicle") == null and _flat_distance(p.global_position, seat) <= reach:
			_set_driver(p)
	if driver:
		var action: bool = driver.get("drive_action")
		action_pressed = action and not _was_action
		_was_action = action
	return action_pressed


## Les commandes du conducteur (zéro s'il n'y a personne).
func input() -> Vector3:
	return driver.get("drive_input") if driver else Vector3.ZERO


func _set_driver(p: Node3D) -> void:
	driver = p
	driver_id = p.get("peer_id") if p else 0
	_was_action = true # Un appui d'Espace en cours ne compte pas tout de suite.


## Sur chaque ordinateur : assoit (ou relève) le joueur local selon le conducteur choisi.
static func seat_local_player(tree: SceneTree, vehicle: Node3D, id: int) -> void:
	for p in tree.get_nodes_in_group(&"joueurs"):
		if not p.get("is_local"):
			continue
		if id != 0 and p.get("peer_id") == id:
			p.set("vehicle", vehicle)
		elif p.get("vehicle") == vehicle:
			p.set("vehicle", null)


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
