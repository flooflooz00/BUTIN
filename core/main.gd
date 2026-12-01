extends Node3D
## Point d'entrée du jeu : construit la villa, place les joueurs et les gardes, et gère la partie
## (chrono, menus, fin de partie).
##
## Multijoueur : l'HÔTE décide de tout (objets, gardes, chrono, arrestations, fin de partie)
## et envoie 20 fois par seconde un « instantané » de la partie aux autres joueurs.
## Chaque invité déplace son propre personnage et envoie sa position à l'hôte.
## En solo, on est son propre hôte : le même code sert dans les deux cas.

const Tuning := preload("res://core/tuning.gd")
const Contracts := preload("res://core/contracts.gd")
const LevelBase := preload("res://levels/level_base.gd")
const PlayerScript := preload("res://player/player.gd")
const HudScript := preload("res://ui/hud.gd")
const MenuScript := preload("res://ui/menu.gd")
const GuardScript := preload("res://ai/guard.gd")
const DogScript := preload("res://ai/dog.gd")
const PostFxScript := preload("res://core/post_fx.gd")
const MusicScript := preload("res://core/music.gd")
const RolesScript := preload("res://roles/roles.gd")

## Nombre d'images physiques entre deux envois réseau (60 / 3 = 20 envois par seconde).
const NET_SEND_EVERY := 3

## La carte du contrat en cours (villa, bijouterie…), construite par code.
var level: LevelBase
## Le contrat en cours (voir core/contracts.gd).
var contract: Dictionary
## Le joueur de cet ordinateur.
var player: PlayerScript
## Tous les joueurs de la partie : identifiant réseau -> joueur.
var players := {}
var hud: HudScript
var menu: MenuScript
var guards: Array[GuardScript] = []
## Le chien de garde.
var dog: DogScript
var music: MusicScript
## L'objectif, la balance et le vote.
var roles: RolesScript
## Hôte : secondes avant que la camionnette démarre (-1 = pas de départ en cours).
var departure_left := -1.0
## L'horloge de la partie (secondes depuis le début), la même chez tous les joueurs :
## les caméras et les lasers clignotants s'en servent pour bouger en même temps partout.
var elapsed := 0.0
var finished := false
var _last_tick := -1
## L'objet de butin que le joueur regarde (sa valeur s'affiche au-dessus).
var _highlighted: Node = null
var _net_frame := 0
## Hôte : les invités qui ont fini de charger la villa (on peut leur envoyer la partie).
var _ready_peers: Array[int] = []
## Spectateur : le joueur dont on regarde la caméra après s'être fait attraper.
var _spectated: PlayerScript = null
## Avancement de la libération d'un coéquipier (de 0 à 1), décidé par l'hôte.
var _rescue := 0.0
var _rescue_noise_timer := 0.0


func _ready() -> void:
	contract = Contracts.find(Net.contract_id)
	level = (load(contract["level"]) as GDScript).new()
	level.name = "Niveau" # Nom fixe : le réseau désigne les objets par leur chemin.
	add_child(level)
	level.alarm.quiet_left = contract["quiet"]
	level.alarm.police_delay = contract["police"]

	_spawn_players()

	for i in level.guard_routes.size():
		var route: Array[Vector3] = []
		route.assign(level.guard_routes[i])
		var guard: GuardScript = GuardScript.new()
		guard.name = "Garde_%d" % i
		guard.setup(route, players.values())
		guard.alarm = level.alarm
		guard.position = route[0]
		add_child(guard)
		guard.player_caught.connect(_on_player_caught)
		guards.append(guard)

	# Le chien de garde, si la carte en a un.
	var roam := level.dog_roam_points
	if not roam.is_empty():
		dog = DogScript.new()
		dog.name = "Chien"
		dog.setup(roam, players.values())
		dog.position = roam[0]
		add_child(dog)
		dog.bit.connect(_on_dog_bite)

	hud = HudScript.new()
	add_child(hud)

	# Le filtre « style BUTIN » (contours de bande dessinée).
	add_child(PostFxScript.new())
	roles = RolesScript.new()
	roles.setup(self)
	add_child(roles)
	roles.vote_finished.connect(func(lines: PackedStringArray) -> void: _finish(true, "", lines))
	if Net.is_host():
		roles.host_start(contract["objective"])

	# La musique de braquage (elle s'emballe quand l'alarme sonne).
	music = MusicScript.new()
	music.name = "Musique"
	add_child(music)
	music.add_to_group(&"musique")

	menu = MenuScript.new()
	add_child(menu)
	menu.play_pressed.connect(_on_play)
	menu.restart_pressed.connect(_restart)
	menu.leave_pressed.connect(_leave)

	multiplayer.peer_disconnected.connect(_on_peer_left)
	level.alarm.started.connect(_on_alarm_started)
	level.alarm.disabled.connect(_on_alarm_disabled)
	level.alarm.police_arrived.connect(func() -> void: _finish(false, "police"))

	# L'écran titre est à la planque : ici, on est directement dans le casse.
	menu.close()
	_on_play()
	hud.flash(contract["name"], Color(1.0, 0.85, 0.3), 2.5)

	if Net.is_online() and not Net.is_host():
		_client_ready.rpc_id(1) # « J'ai fini de charger la villa. »


func _spawn_players() -> void:
	var ids := Net.player_ids()
	for i in ids.size():
		var id: int = ids[i]
		var p: PlayerScript = PlayerScript.new()
		p.setup(id, id == Net.my_id(), i, Net.player_name(id))
		# Les joueurs arrivent côte à côte, face à la maison.
		var side := (i - (ids.size() - 1) / 2.0) * 1.2
		p.position = level.player_spawn + Vector3(side, 0.0, 0.0)
		p.rotation.y = level.player_spawn_yaw
		add_child(p)
		players[id] = p
		if p.is_local:
			player = p
			p.grab_requested.connect(_on_grab_requested)
			p.release_requested.connect(_on_release_requested)
			p.throw_requested.connect(_on_throw_requested)


func _process(delta: float) -> void:
	if finished or finished_departure:
		return
	var alarm := level.alarm
	if Net.is_host():
		elapsed += delta
		alarm.host_tick(delta, players.values())
	music.intense = alarm.ringing
	if Net.is_host():
		_host_rescue(delta)
		_host_departure(delta)
		for node in get_tree().get_nodes_in_group(&"forcable"):
			node.call("host_tick", delta, _free_players())
	# Tic-tac pendant les 10 dernières secondes avant la police.
	var seconds := int(ceil(alarm.police_left))
	if alarm.ringing and seconds <= 10 and seconds != _last_tick and seconds > 0:
		_last_tick = seconds
		Sfx.play_ui("ui/tick", -4.0)
	hud.set_timer(alarm.ringing, alarm.police_left if alarm.ringing else alarm.quiet_left)
	hud.set_secured(level.extraction_zone.secured_value(), _extract_hint(), player.bag.size(), _bag_value(player), roles.objective)
	var aimed: Object = null if player.caught else player.get_aimed()
	hud.set_aimed(aimed)
	_highlight(aimed)
	var alert := ""
	if not player.caught:
		if guards.any(func(g: GuardScript) -> bool: return g.is_raising_alarm()):
			alert = "UN GARDE COURT DÉCLENCHER L'ALARME — ASSOMME-LE !"
		elif dog and dog.state == DogScript.State.BITE and dog.global_position.distance_to(player.global_position) < 2.5:
			alert = "LE CHIEN TE MORD LE MOLLET !"
		elif dog and dog.state == DogScript.State.ALERT and dog.global_position.distance_to(player.global_position) < 15.0:
			alert = "LE CHIEN T'A FLAIRÉ — SES ABOIEMENTS ATTIRENT LES GARDES !"
		elif guards.any(func(g: GuardScript) -> bool: return g.is_chasing()):
			alert = "UN GARDE T'A REPÉRÉ — FUIS !"
	hud.set_alert(alert)
	var hint := _rescue_hint()
	if hint == "" and not player.caught:
		for node in get_tree().get_nodes_in_group(&"forcable"):
			hint = node.call("hint_for", player)
			if hint != "":
				break
	hud.set_hint(hint if hint != "" else _alarm_hint())


## Hôte : le chien a mordu un joueur. Le joueur mordu est ralenti (chez lui).
func _on_dog_bite(p: Node3D) -> void:
	if Net.is_online():
		_player_bitten.rpc(p.get("peer_id"))
	else:
		_player_bitten(p.get("peer_id"))


@rpc("authority", "call_local", "reliable")
func _player_bitten(id: int) -> void:
	var p: PlayerScript = players.get(id)
	if p:
		p.bitten_time = Tuning.DOG_BITE_TIME


## Valeur du contenu du sac d'un joueur.
func _bag_value(p: PlayerScript) -> int:
	var items := level.loot_items()
	var total := 0
	for index in p.bag:
		total += int(items[index].call("current_value"))
	return total


## Le message près du boîtier d'alarme : comment le couper, et où en est le sabotage.
func _alarm_hint() -> String:
	var alarm := level.alarm
	if player.caught or not alarm.armed or alarm.ringing or not alarm.in_sabotage_range(player.global_position):
		return ""
	if alarm.sabotage > 0.0:
		return "Sabotage de l'alarme : %d %%" % int(alarm.sabotage * 100.0)
	return "Maintiens E pour couper l'alarme (ça fait un peu de bruit)"


func _on_alarm_started(reason: String) -> void:
	var why: String = {
		"garde": "Un garde a déclenché l'alarme !",
		"vitre": "La vitre brisée a déclenché l'alarme !",
		"aube": "Le jour se lève : un voisin appelle la police !",
		"sms": "Un appel anonyme a prévenu la police !",
		"vitrine": "Une vitrine brisée a déclenché l'alarme !",
		"camera": "Une caméra t'a repéré : l'alarme sonne !",
		"laser": "Un laser a été coupé : l'alarme sonne !",
		"nitro": "BOUM ! L'explosion a déclenché l'alarme !",
	}.get(reason, "L'alarme sonne !")
	var delay := int(level.alarm.police_delay)
	var when := "%d minutes" % (delay / 60) if delay % 60 == 0 else "%d min %02d" % [delay / 60, delay % 60]
	hud.flash("%s\nLa police arrive dans %s." % [why, when], Color(1.0, 0.3, 0.25))
	Sfx.play_ui("ui/glitch", -2.0)


func _on_alarm_disabled() -> void:
	hud.flash("Alarme coupée !\nLes gardes ne pourront plus la déclencher.", Color(0.5, 1.0, 0.5))


func _physics_process(_delta: float) -> void:
	if finished:
		return
	_update_carriers()
	if Net.is_host():
		_host_carry()
	if not Net.is_online():
		return
	_net_frame += 1
	if _net_frame % NET_SEND_EVERY != 0:
		return
	if Net.is_host():
		var data := _build_snapshot()
		for id in _ready_peers:
			_snapshot.rpc_id(id, data)
	elif not player.caught:
		_player_state.rpc_id(1, player.net_state())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		menu.show_pause(finished)
		get_viewport().set_input_as_handled()
		return
	if finished:
		if event.is_action_pressed("restart") and Net.is_host():
			_restart()
		return
	if player.caught and event.is_action_pressed("grab"):
		_spectate_next() # Spectateur : un clic change de coéquipier à regarder.
		return
	if event.is_action_pressed("extract") and not player.caught:
		if Net.is_host():
			_host_extract()
		else:
			_request_extract.rpc_id(1)


func _on_play() -> void:
	hud.visible = true
	if not finished:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Retour à la planque (après un casse, ou en abandonnant) : l'hôte y ramène tout le monde.
func _restart() -> void:
	Net.go_to_planque()


## Quitte la partie à plusieurs et revient à l'écran titre.
func _leave() -> void:
	Net.leave()
	Engine.remove_meta("skip_title")
	get_tree().paused = false
	get_tree().change_scene_to_file(Net.PLANQUE_SCENE)


## Affiche la valeur au-dessus de l'objet regardé, et la cache sur l'objet d'avant.
func _highlight(target: Object) -> void:
	var item: Node = target as Node if target != null and target.has_method("set_highlighted") else null
	if item == _highlighted:
		return
	if _highlighted != null and is_instance_valid(_highlighted):
		_highlighted.call("set_highlighted", false)
	_highlighted = item
	if item != null:
		item.call("set_highlighted", true)


## Le texte sous le butin sécurisé : partir, ou attendre les coéquipiers.
func _extract_hint() -> String:
	if departure_left >= 0.0:
		return "La camionnette démarre… %d" % int(ceil(departure_left))
	if player.caught or not level.extraction_zone.has_player(player):
		return ""
	var free := _free_players()
	var inside := free.filter(func(p: PlayerScript) -> bool: return level.extraction_zone.has_player(p))
	if inside.size() < free.size():
		return "Attends tes coéquipiers : %d/%d dans la zone" % [inside.size(), free.size()]
	return "Appuie sur F pour partir"


## Les joueurs qui ne se sont pas fait attraper.
func _free_players() -> Array:
	return players.values().filter(func(p: PlayerScript) -> bool: return not p.caught)


# --- Porter le butin ------------------------------------------------------------------

## Chacun sait combien de joueurs tiennent le même objet que lui (pour sa vitesse).
func _update_carriers() -> void:
	for p in players.values():
		var count := 0
		if p.held:
			for other in players.values():
				if other.held == p.held:
					count += 1
		p.carriers = maxi(count, 1)


## Hôte : déplace chaque objet tenu vers les mains de ses porteurs.
func _host_carry() -> void:
	var holders_by_item := {}
	for p in players.values():
		if p.held == null:
			continue
		if not is_instance_valid(p.held):
			p.set_held(null)
			continue
		if p.hold_target().distance_to(p.held.global_position) > PlayerScript.GRAB_RANGE + 1.5:
			p.set_held(null) # L'objet est resté coincé : on le lâche.
			continue
		if not holders_by_item.has(p.held):
			holders_by_item[p.held] = []
		holders_by_item[p.held].append(p)
	for item in holders_by_item:
		item.carry(holders_by_item[item])


func _on_grab_requested(item: RigidBody3D) -> void:
	if Net.is_host():
		_host_grab(player, item)
	else:
		_request_grab.rpc_id(1, item.get("loot_index"))


func _on_release_requested() -> void:
	if Net.is_host():
		player.set_held(null)
	else:
		_request_release.rpc_id(1)


func _on_throw_requested() -> void:
	if Net.is_host():
		_host_throw(player)
	else:
		_request_throw.rpc_id(1)


func _host_grab(p: PlayerScript, item: RigidBody3D) -> void:
	if p.caught or item == null or finished:
		return
	if p.eyes_position().distance_to(item.global_position) > PlayerScript.GRAB_RANGE + 1.5:
		return # Trop loin (l'invité a peut-être un peu de retard).
	if item.call("is_small") and p.bag.size() < Tuning.BAG_CAPACITY and not item.get("stowed"):
		# Un petit objet va directement dans le sac.
		for other in players.values():
			if other.held == item:
				other.set_held(null)
		p.bag.append(item.get("loot_index"))
		item.call("stow")
		Sfx.play_3d_all("ui/pluck", item.global_position, -4.0)
		return
	p.set_held(item)
	item.sleeping = false
	Sfx.play_3d_all("impact/impactSoft_medium", item.global_position, -12.0)


func _host_throw(p: PlayerScript) -> void:
	var item := p.held
	if item == null or item.mass > Tuning.LIFT_LIMIT:
		return
	# Tous ceux qui le tenaient le lâchent.
	for other in players.values():
		if other.held == item:
			other.set_held(null)
	var impulse := minf(item.mass * PlayerScript.THROW_IMPULSE_PER_KG, PlayerScript.MAX_THROW_IMPULSE)
	item.apply_central_impulse(p.look_direction() * impulse)
	Sfx.play_3d_all("impact/impactSoft_heavy", item.global_position, -10.0, 0.2)


func _host_extract() -> void:
	var free := _free_players()
	for p in free:
		if not level.extraction_zone.has_player(p):
			return # Tout le monde doit être dans la camionnette.
	if free.is_empty() or departure_left >= 0.0:
		return
	# Le moteur démarre… plus lentement si la balance l'a saboté.
	departure_left = Tuning.VAN_START_TIME + (Tuning.VAN_SABOTAGE_DELAY if roles.van_sabotaged else 0.0)


## Vrai une fois la camionnette partie (pendant le vote, plus rien ne bouge).
var finished_departure := false


## Hôte : le compte à rebours du démarrage. Tout le monde doit rester à bord !
func _host_departure(delta: float) -> void:
	if departure_left < 0.0 or finished:
		return
	for p in _free_players():
		if not level.extraction_zone.has_player(p):
			departure_left = -1.0
			return # Quelqu'un est descendu : on attend qu'il remonte et qu'on rappuie sur F.
	var before := int(ceil(departure_left))
	departure_left -= delta
	if int(ceil(departure_left)) != before:
		Sfx.play_3d_all("impact/impactMetal_light", level.extraction_zone.global_position, -4.0, 0.3) # Le moteur tousse.
	if departure_left > 0.0:
		return
	departure_left = -1.0
	if roles.with_balance and _free_players().size() >= 2:
		# La camionnette est partie : plus rien ne bouge dans la villa (ni gardes, ni chien,
		# ni police) pendant que, dans la camionnette, on vote pour désigner la balance.
		finished_departure = true
		for guard in guards:
			guard.set_physics_process(false)
		if dog:
			dog.set_physics_process(false)
		roles.host_start_vote(_free_players().map(func(p: PlayerScript) -> int: return p.peer_id))
	else:
		_finish(true)


# --- Arrestations et spectateurs ------------------------------------------------------

func _on_player_caught(p: Node3D) -> void:
	if finished or not Net.is_host() or p.get("caught"):
		return
	if Net.is_online():
		_set_caught.rpc(p.get("peer_id"))
	else:
		_set_caught(p.get("peer_id"))
	if _free_players().is_empty():
		_finish(false, "guard")


@rpc("authority", "call_local", "reliable")
func _set_caught(id: int, on := true) -> void:
	var p: PlayerScript = players.get(id)
	if p == null:
		return
	p.set_caught(on)
	if not on:
		# Libéré ! Il ressort par l'arrière du fourgon, et retrouve sa propre vue.
		if p == player:
			p.global_position = level.security_van_door + Vector3(-0.8, 0.0, 0.0)
			p.camera.current = true
			_spectated = null
			hud.set_status("")
			hud.flash("Libéré ! Tes coéquipiers ont forcé le fourgon.", Color(0.5, 1.0, 0.5))
		else:
			hud.flash("%s est libéré !" % Net.player_name(id), Color(0.5, 1.0, 0.5))
		return
	if p == player and not _free_players().is_empty():
		hud.set_status("Un garde t'a attrapé ! Tu es enfermé dans le fourgon de sécurité :\ntes coéquipiers peuvent te libérer (clic : changer de vue).")
		_spectate_next()
	elif _spectated == p:
		_spectate_next() # Le coéquipier qu'on regardait vient de se faire prendre.


## Hôte : un joueur libre qui maintient E derrière le fourgon libère un coéquipier attrapé.
func _host_rescue(delta: float) -> void:
	var prisoners := players.values().filter(func(p: PlayerScript) -> bool: return p.caught)
	if prisoners.is_empty():
		_rescue = 0.0
		return
	var speed := 0.0
	for p in _free_players():
		if p.interacting and _near_security_van(p):
			speed = maxf(speed, Tuning.CUTTERS_SPEED if Net.has_equipment(p.peer_id, "pince") else 1.0)
	if speed == 0.0:
		return
	_rescue += delta * speed / Tuning.RESCUE_TIME
	_rescue_noise_timer -= delta
	if _rescue_noise_timer <= 0.0:
		_rescue_noise_timer = 1.0
		NoiseBus.emit_noise(level.security_van_door, Tuning.RESCUE_NOISE)
		Sfx.play_3d_all("impact/impactMetal_medium", level.security_van_door + Vector3.UP, -6.0, 0.3)
	if _rescue >= 1.0:
		_rescue = 0.0
		var freed: PlayerScript = prisoners[0]
		Sfx.play_3d_all("ui/confirmation", level.security_van_door + Vector3.UP, 0.0)
		if Net.is_online():
			_set_caught.rpc(freed.peer_id, false)
		else:
			_set_caught(freed.peer_id, false)


func _near_security_van(p: Node3D) -> bool:
	var flat := level.security_van_door - p.global_position
	flat.y = 0.0
	return flat.length() <= 2.0


## Le message derrière le fourgon : qui on peut libérer, et où en est le cadenas.
func _rescue_hint() -> String:
	if player.caught or not _near_security_van(player):
		return ""
	var prisoners := players.values().filter(func(p: PlayerScript) -> bool: return p.caught)
	if prisoners.is_empty():
		return ""
	var who := Net.player_name(prisoners[0].peer_id)
	if _rescue > 0.0:
		return "Tu forces le cadenas pour libérer %s : %d %%" % [who, int(_rescue * 100.0)]
	return "Maintiens E pour libérer %s (ça fait du bruit)" % who


## Spectateur : passe à la caméra du coéquipier suivant encore libre.
func _spectate_next() -> void:
	var free := _free_players()
	if free.is_empty():
		return
	var index := (free.find(_spectated) + 1) % free.size()
	_spectated = free[index]
	_spectated.camera.current = true


# --- Fin de partie --------------------------------------------------------------------

## reason : "police" (temps écoulé) ou "guard" (attrapé par un garde), seulement en cas d'échec.
## Seul l'hôte appelle cette fonction ; elle prévient ensuite tout le monde.
## La valeur de tout ce qui part : le butin dans la zone et les sacs des joueurs libres.
func secured_total() -> int:
	var total := 0
	for item in level.extraction_zone.secured_items():
		total += int(item.call("current_value"))
	for p in _free_players():
		total += _bag_value(p)
	return total


## extra : des lignes de plus pour l'écran de fin (le résultat du vote…).
func _finish(success: bool, reason := "", extra := PackedStringArray()) -> void:
	if finished:
		return
	# Ce qui a été emporté, et ce qui a été perdu en cassant des objets.
	var secured := 0
	var lines := PackedStringArray()
	if success:
		secured = secured_total()
		for item in level.extraction_zone.secured_items():
			lines.append("%s : %d $" % [item.get("item_name"), item.call("current_value")])
		# Le contenu des sacs de ceux qui partent (les sacs des joueurs attrapés sont confisqués).
		var items := level.loot_items()
		for p in _free_players():
			for index in p.bag:
				var item: Node = items[index]
				var owner_text := "" if players.size() == 1 else " (sac de %s)" % Net.player_name(p.peer_id)
				lines.append("%s : %d $%s" % [item.get("item_name"), item.call("current_value"), owner_text])
		if roles.objective > 0 and not roles.with_balance:
			lines.append("Objectif %s : %d $ sur %d $" % ["atteint" if secured >= roles.objective else "raté", secured, roles.objective])
	var lost := 0
	for item in level.loot_items():
		lost += int(item.get("base_value")) - int(item.call("current_value"))
	if lost > 0:
		lines.append("Perdu en cassant ou abîmant des objets : -%d $" % lost)
	if not success and roles.failure_text() != "":
		lines.append(roles.failure_text())
	lines.append_array(extra)
	var details := "\n".join(lines)
	# Les parts de chacun, versées dans les magots.
	var payouts := {}
	if success:
		if roles.with_balance and not roles.payouts.is_empty():
			payouts = roles.payouts
		else:
			var free := _free_players()
			for p in free:
				payouts[p.peer_id] = secured / maxi(free.size(), 1)
	if Net.is_online():
		_end_game.rpc(success, reason, secured, details, payouts)
	else:
		_end_game(success, reason, secured, details, payouts)


@rpc("authority", "call_local", "reliable")
func _end_game(success: bool, reason: String, secured: int, details: String, payouts: Dictionary) -> void:
	finished = true
	# Ma part va dans mon magot (à dépenser à la planque).
	var mine: int = payouts.get(Net.my_id(), 0)
	if success:
		Profil.record_heist(secured, mine)
		details += ("\n" if details != "" else "") + "Ta part : %d $ · ton magot : %d $" % [mine, Profil.money]
	_highlight(null)
	for p in players.values():
		p.set_held(null)
		p.set_physics_process(false)
	for guard in guards:
		guard.set_physics_process(false)
	hud.set_alert("")
	hud.set_hint("")
	hud.set_status("")
	var again := "Entrée : retour à la planque" if Net.is_host() else "L'hôte va vous ramener à la planque"
	hud.show_end(success, secured, reason, details, again)
	if success:
		Sfx.play_ui("ui/confirmation", 0.0)
	else:
		Sfx.play_ui("ui/glitch", 0.0)


# --- Réseau ---------------------------------------------------------------------------

## Hôte : l'état de toute la partie, envoyé 20 fois par seconde aux invités.
func _build_snapshot() -> Array:
	var loot := []
	for item in level.loot_items():
		loot.append([item.global_position, item.global_transform.basis.get_rotation_quaternion()])
	var guard_states := []
	for guard in guards:
		guard_states.append(guard.net_state())
	var player_states := []
	for id in players:
		var p: PlayerScript = players[id]
		var held_index: int = p.held.get("loot_index") if p.held else -1
		player_states.append([id, p.net_state(), held_index, p.bag])
	var forcables := get_tree().get_nodes_in_group(&"forcable").map(func(n: Node) -> Variant: return n.call("net_state"))
	return [level.alarm.net_state(), loot, guard_states, player_states, dog.net_state() if dog else [], _rescue, departure_left, forcables, elapsed]


## Invité : applique l'instantané reçu de l'hôte.
@rpc("authority", "call_remote", "unreliable_ordered")
func _snapshot(data: Array) -> void:
	if finished:
		return
	level.alarm.net_apply(data[0])
	var items := level.loot_items()
	var loot: Array = data[1]
	for i in mini(loot.size(), items.size()):
		items[i].net_apply(loot[i][0], loot[i][1])
	var guard_states: Array = data[2]
	for i in mini(guard_states.size(), guards.size()):
		guards[i].net_apply(guard_states[i])
	if dog and not data[4].is_empty():
		dog.net_apply(data[4])
	_rescue = data[5]
	departure_left = data[6]
	elapsed = data[8]
	var forcables := get_tree().get_nodes_in_group(&"forcable")
	for i in mini(forcables.size(), data[7].size()):
		forcables[i].call("net_apply", data[7][i])
	for entry in data[3]:
		var p: PlayerScript = players.get(entry[0])
		if p == null:
			continue
		if not p.is_local:
			p.net_apply(entry[1])
		var held_index: int = entry[2]
		p.set_held(items[held_index] if held_index >= 0 and held_index < items.size() else null)
		p.bag = entry[3]


## Hôte : un invité envoie la position de son personnage.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _player_state(state: Array) -> void:
	var p: PlayerScript = players.get(multiplayer.get_remote_sender_id())
	if p and not p.caught:
		p.net_apply(state)


## Hôte : un invité a fini de charger la villa.
@rpc("any_peer", "call_remote", "reliable")
func _client_ready() -> void:
	var id := multiplayer.get_remote_sender_id()
	if id not in _ready_peers:
		_ready_peers.append(id)
		roles.send_role(id) # Son rôle secret, et l'objectif.


@rpc("any_peer", "call_remote", "reliable")
func _request_grab(loot_index: int) -> void:
	var p: PlayerScript = players.get(multiplayer.get_remote_sender_id())
	var items := level.loot_items()
	if p and loot_index >= 0 and loot_index < items.size():
		_host_grab(p, items[loot_index])


@rpc("any_peer", "call_remote", "reliable")
func _request_release() -> void:
	var p: PlayerScript = players.get(multiplayer.get_remote_sender_id())
	if p:
		p.set_held(null)


@rpc("any_peer", "call_remote", "reliable")
func _request_throw() -> void:
	var p: PlayerScript = players.get(multiplayer.get_remote_sender_id())
	if p:
		_host_throw(p)


@rpc("any_peer", "call_remote", "reliable")
func _request_extract() -> void:
	var p: PlayerScript = players.get(multiplayer.get_remote_sender_id())
	if p and not p.caught:
		_host_extract()


## Un joueur a quitté la partie : son personnage disparaît.
func _on_peer_left(id: int) -> void:
	var p: PlayerScript = players.get(id)
	if p == null:
		return
	players.erase(id)
	_ready_peers.erase(id)
	for guard in guards:
		guard.players.erase(p)
	if dog:
		dog.players.erase(p)
	if _spectated == p:
		_spectated = null
		_spectate_next()
	p.queue_free()
	if Net.is_host() and not finished and _free_players().is_empty():
		_finish(false, "guard")
