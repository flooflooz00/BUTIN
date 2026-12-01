extends Node
## Connexion réseau et salon d'attente (autoload « Net »).
##
## Pour l'instant en réseau local (ENet, par adresse IP) ; Steam remplacera plus tard
## la connexion par IP, sans changer le reste du jeu.
##
## Règle d'or : l'HÔTE décide de tout (physique des objets, gardes, chrono, fin de partie).
## Les autres joueurs déplacent seulement leur propre personnage et reçoivent le reste.
## En solo, Godot nous considère comme l'hôte : le même code marche dans les deux cas.

signal players_changed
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
## L'équipement acheté à la planque par chaque joueur : identifiant réseau -> liste.
var equipment := {}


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


## L'hôte lance la partie pour tout le monde.
func start_game() -> void:
	if not is_host():
		return
	in_game = true
	(multiplayer.multiplayer_peer as ENetMultiplayerPeer).refuse_new_connections = true
	_load_game.rpc()


## L'hôte relance une partie (après une fin de partie).
func restart_game() -> void:
	if is_host():
		_load_game.rpc()


@rpc("authority", "call_local", "reliable")
func _load_game() -> void:
	in_game = true
	Engine.set_meta("skip_title", true)
	get_tree().paused = false
	get_tree().reload_current_scene()


# --- Salon : qui est là ----------------------------------------------------------

func _on_connected() -> void:
	status_changed.emit("Connecté ! En attente du lancement par l'hôte…")
	_register.rpc_id(1, my_name, Profil.owned)


func _on_connection_failed() -> void:
	leave()
	status_changed.emit("Connexion impossible. Vérifie l'adresse, et que l'hôte a bien cliqué sur « Héberger ».")


func _on_server_disconnected() -> void:
	var was_in_game := in_game
	leave()
	if was_in_game:
		# Retour à l'écran titre.
		Engine.remove_meta("skip_title")
		Engine.set_meta("net_message", "L'hôte a quitté la partie.")
		get_tree().paused = false
		get_tree().reload_current_scene()
	else:
		status_changed.emit("L'hôte a fermé le salon.")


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
func _register(player_name: String, gear: Array) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if in_game:
		# Partie déjà commencée : on ne peut pas la rejoindre en cours.
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)
		return
	players[id] = _unique_name(player_name.strip_edges().left(16))
	equipment[id] = gear
	_set_players.rpc(players, equipment)
	players_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _set_players(list: Dictionary, gear: Dictionary) -> void:
	players = list
	equipment = gear
	players_changed.emit()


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
