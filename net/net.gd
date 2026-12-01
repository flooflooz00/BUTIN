extends Node
## Connexion réseau et salon d'attente (autoload « Net »).
##
## Pour l'instant en réseau local (ENet, par adresse IP) ; Steam remplacera plus tard
## la connexion par IP, sans changer le reste du jeu.
##
## Règle d'or : l'HÔTE décide de tout (physique des objets, gardes, chrono, fin de partie).
## Les autres joueurs déplacent seulement leur propre personnage et reçoivent le reste.
## En solo, Godot nous considère comme l'hôte : le même code marche dans les deux cas.

const Contracts := preload("res://core/contracts.gd")

signal players_changed
## Quelqu'un a changé de tenue (couleur de salopette ou de cagoule).
signal outfits_changed
## Le contrat choisi au tableau de la planque a changé.
signal contract_changed
## Le salon a un message à afficher (erreur de connexion, hôte parti…).
signal status_changed(text: String)

const PORT := 7777
const MAX_PLAYERS := 6

## Les joueurs du salon : identifiant réseau -> pseudo. L'hôte a toujours l'identifiant 1.
var players := {}
## Vrai une fois la partie lancée (on n'accepte plus de nouveaux joueurs).
var in_game := false
## Pseudo du joueur sur cet ordinateur.
var my_name := "Joueur"
## Le contrat choisi au tableau de la planque (voir core/contracts.gd).
var contract_id := "villa"
const PLANQUE_SCENE := "res://scenes/planque.tscn"
const HEIST_SCENE := "res://scenes/main.tscn"
## L'équipement acheté à la planque par chaque joueur : identifiant réseau -> liste.
var equipment := {}
## La tenue de chaque joueur : identifiant -> [salopette, cagoule].
var outfits := {}


func _ready() -> void:
	my_name = Settings.player_name
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


## Vrai en partie à plusieurs (hôte ou invité), faux en solo.
func is_online() -> bool:
	var peer := multiplayer.multiplayer_peer
	return peer != null and not peer is OfflineMultiplayerPeer \
		and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


## Vrai sur l'ordinateur qui décide (l'hôte, ou le joueur seul).
func is_host() -> bool:
	return multiplayer.is_server()


func my_id() -> int:
	return multiplayer.get_unique_id()


## Les identifiants des joueurs, toujours dans le même ordre sur tous les ordinateurs.
func player_ids() -> Array:
	if not is_online():
		return [1]
	var ids := players.keys()
	ids.sort()
	return ids


## Le joueur a-t-il cet équipement de la planque ?
func has_equipment(id: int, item: String) -> bool:
	if not is_online():
		return Profil.has(item)
	return item in equipment.get(id, [])


## La tenue d'un joueur ([salopette, cagoule]) ; en solo, celle du profil.
func outfit_of(id: int) -> Array:
	if not is_online():
		return Profil.outfit
	return outfits.get(id, [0, 0])


## Change sa propre tenue (sauvegardée), et prévient les autres joueurs.
func set_outfit(outfit: Array) -> void:
	Profil.outfit = outfit.duplicate()
	Profil.save()
	if is_online():
		if is_host():
			outfits[1] = Profil.outfit
			_set_players.rpc(players, equipment, outfits)
		else:
			_update_outfit.rpc_id(1, Profil.outfit)
	outfits_changed.emit()


## Un invité change de tenue : l'hôte prévient tout le monde.
@rpc("any_peer", "call_remote", "reliable")
func _update_outfit(outfit: Array) -> void:
	if not is_host():
		return
	outfits[multiplayer.get_remote_sender_id()] = outfit
	_set_players.rpc(players, equipment, outfits)
	outfits_changed.emit()


## Quelqu'un dans l'équipe a-t-il cet équipement ?
func team_has(item: String) -> bool:
	for id in player_ids():
		if has_equipment(id, item):
			return true
	return false


func player_name(id: int) -> String:
	return str(players.get(id, "Joueur %d" % (player_ids().find(id) + 1)))


func host_game() -> bool:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT, MAX_PLAYERS - 1)
	if error != OK:
		status_changed.emit("Impossible d'héberger (port %d déjà utilisé ?)" % PORT)
		return false
	multiplayer.multiplayer_peer = peer
	players = {1: my_name}
	equipment = {1: Profil.owned.duplicate()}
	outfits = {1: Profil.outfit.duplicate()}
	in_game = false
	players_changed.emit()
	return true


func join_game(address: String) -> bool:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address.strip_edges(), PORT)
	if error != OK:
		status_changed.emit("Adresse invalide : %s" % address)
		return false
	multiplayer.multiplayer_peer = peer
	players = {}
	in_game = false
	status_changed.emit("Connexion à %s…" % address)
	return true


## Quitte la partie ou le salon, et revient au jeu solo.
func leave() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players = {}
	in_game = false
	players_changed.emit()


## L'hôte (ou le joueur seul) choisit le prochain contrat, au tableau de la planque.
func set_contract(id: String) -> void:
	if not is_host():
		return
	if is_online():
		_set_contract.rpc(id)
	else:
		_set_contract(id)


@rpc("authority", "call_local", "reliable")
func _set_contract(id: String) -> void:
	contract_id = id
	contract_changed.emit()


## L'hôte lance le casse pour tout le monde (il paie l'entrée si le contrat est payant).
## Renvoie faux si son magot ne suffit pas.
func start_heist() -> bool:
	if not is_host():
		return false
	var fee := int(Contracts.find(contract_id)["fee"])
	if Profil.money < fee:
		return false
	if fee > 0:
		Profil.money -= fee
		Profil.save()
	in_game = true
	if is_online():
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).refuse_new_connections = true
		_load_heist.rpc(contract_id)
	else:
		_load_heist(contract_id)
	return true


@rpc("authority", "call_local", "reliable")
func _load_heist(id: String) -> void:
	contract_id = id
	in_game = true
	_change_scene(HEIST_SCENE)


## Retour à la planque pour tout le monde (après un casse, ou en abandonnant).
func go_to_planque() -> void:
	if not is_host():
		return
	in_game = false
	if is_online():
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).refuse_new_connections = false
		_load_planque.rpc()
	else:
		_load_planque()


@rpc("authority", "call_local", "reliable")
func _load_planque() -> void:
	in_game = false
	_change_scene(PLANQUE_SCENE)


func _change_scene(path: String) -> void:
	Engine.set_meta("skip_title", true) # Pas d'écran titre en revenant.
	get_tree().paused = false
	get_tree().change_scene_to_file(path)


# --- Salon : qui est là ----------------------------------------------------------

func _on_connected() -> void:
	status_changed.emit("Connecté ! Direction la planque…")
	_register.rpc_id(1, my_name, Profil.owned, Profil.outfit)


func _on_connection_failed() -> void:
	leave()
	status_changed.emit("Connexion impossible. Vérifie l'adresse, et que l'hôte a bien cliqué sur « Héberger ».")


func _on_server_disconnected() -> void:
	var was_in_game := in_game
	leave()
	# Retour à sa propre planque, avec l'écran titre et un message.
	Engine.remove_meta("skip_title")
	Engine.set_meta("net_message", "L'hôte a quitté la partie." if was_in_game else "L'hôte a fermé la planque.")
	get_tree().paused = false
	get_tree().change_scene_to_file(PLANQUE_SCENE)


func _on_peer_connected(_id: int) -> void:
	pass # Le nouveau joueur s'annonce lui-même avec _register.


func _on_peer_disconnected(id: int) -> void:
	equipment.erase(id)
	if players.erase(id):
		players_changed.emit()
		if is_host():
			_set_players.rpc(players, equipment)


## Un invité donne son pseudo à l'hôte, qui prévient tout le monde.
@rpc("any_peer", "call_remote", "reliable")
func _register(player_name: String, gear: Array, outfit: Array = [0, 0]) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if in_game:
		# Partie déjà commencée : on ne peut pas la rejoindre en cours.
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)
		return
	players[id] = _unique_name(player_name.strip_edges().left(16))
	equipment[id] = gear
	outfits[id] = outfit
	_set_players.rpc(players, equipment, outfits)
	players_changed.emit()
	# Le nouveau venu rejoint la bande à la planque, avec le contrat déjà choisi.
	_set_contract.rpc_id(id, contract_id)
	_load_planque.rpc_id(id)


@rpc("authority", "call_remote", "reliable")
func _set_players(list: Dictionary, gear: Dictionary, outfit_list: Dictionary = {}) -> void:
	players = list
	equipment = gear
	outfits = outfit_list
	players_changed.emit()
	outfits_changed.emit()


## Évite deux joueurs avec le même pseudo (« Joueur », « Joueur 2 »…).
func _unique_name(wanted: String) -> String:
	if wanted == "":
		wanted = "Joueur"
	var candidate := wanted
	var n := 2
	while candidate in players.values():
		candidate = "%s %d" % [wanted, n]
		n += 1
	return candidate
