extends Node
## La balance et le vote (voir le GDD).
##
## - Chaque partie a un objectif d'argent, tiré au hasard.
## - À partir de BALANCE_MIN_PLAYERS joueurs, l'un d'eux est secrètement la balance :
##   elle gagne si l'équipe rapporte moins que l'objectif (ou se fait arrêter), sans être démasquée.
## - Ses pouvoirs (touches 1, 2, 3), avec un temps de recharge :
##   1 : SMS à la police (l'alarme sonne 30 s plus tard),
##   2 : piéger l'objet visé (il bipe quand on le déplace),
##   3 : saboter la camionnette (elle met 10 s de plus à démarrer).
## - À la fin, dans la camionnette, chacun vote pour désigner la balance ; le résultat
##   décide qui touche sa part.
##
## L'hôte tire les rôles et valide tout. Chaque joueur ne connaît que SON rôle.

const Tuning := preload("res://core/tuning.gd")
const VoteScript := preload("res://ui/vote.gd")

## Hôte : le vote est terminé. lines : le résultat à afficher sur l'écran de fin.
signal vote_finished(lines: PackedStringArray)

## L'objectif d'argent de la partie (connu de tous).
var objective := 0
## Vrai si cette partie a une balance (connu de tous, mais pas QUI c'est).
var with_balance := false
## Mon rôle : "balance" ou "braqueur".
var my_role := "braqueur"
## Hôte : l'identifiant réseau de la balance (0 s'il n'y en a pas).
var balance_id := 0
## Hôte : la camionnette a été sabotée.
var van_sabotaged := false
## Hôte : la part de chacun après le vote (identifiant réseau -> $).
var payouts := {}

var main: Node
## Temps de recharge restant de chaque pouvoir (chez la balance).
var _cooldowns := {"sms": 0.0, "trap": 0.0, "sabotage": 0.0}
## Pouvoirs à usage unique déjà utilisés.
var _used := {}
## Hôte : secondes avant que la police reçoive le SMS (-1 = pas de SMS en cours).
var _sms_timer := -1.0
# Hôte : le vote en cours.
var _votes := {}
var _voters: Array = []
var _vote_timer := -1.0
var _vote_ui: VoteScript


func setup(p_main: Node) -> void:
	main = p_main
	name = "Roles" # Nom fixe : le réseau désigne ce nœud par son chemin.


# --- Début de partie : objectif et rôles (hôte) ---------------------------------------

## objective_range : [minimum, maximum] de l'objectif, selon le contrat.
func host_start(objective_range: Array = [Tuning.OBJECTIVE_MIN, Tuning.OBJECTIVE_MAX]) -> void:
	objective = int(round(randi_range(objective_range[0], objective_range[1]) / 500.0)) * 500
	var ids: Array = Net.player_ids()
	var minimum: int = Engine.get_meta("balance_min", Tuning.BALANCE_MIN_PLAYERS)
	with_balance = ids.size() >= minimum
	balance_id = 0
	if with_balance:
		balance_id = ids[randi() % ids.size()]
		if Engine.has_meta("balance_force_guest"): # Pour les tests : l'invité est la balance.
			for id in ids:
				if id != 1:
					balance_id = id
	send_role(1)


## Hôte : envoie à un joueur l'objectif et SON rôle (et rien sur les autres).
func send_role(id: int) -> void:
	if id == Net.my_id():
		_receive_role(objective, with_balance, id == balance_id)
	else:
		_receive_role.rpc_id(id, objective, with_balance, id == balance_id)


@rpc("authority", "call_remote", "reliable")
func _receive_role(p_objective: int, p_with_balance: bool, is_balance: bool) -> void:
	objective = p_objective
	with_balance = p_with_balance
	my_role = "balance" if is_balance else "braqueur"
	if not main.is_node_ready():
		await main.ready
	if is_balance:
		main.hud.flash("TU ES LA BALANCE.\nFais échouer le casse sans te faire démasquer.", Color(1.0, 0.45, 0.85), 7.0)
	elif with_balance:
		main.hud.flash("Objectif : %d $.\nMéfie-toi : l'un de vous travaille pour la police…" % objective, Color(1.0, 0.85, 0.3), 6.0)
	else:
		main.hud.flash("Objectif : %d $." % objective, Color(1.0, 0.85, 0.3), 4.0)


# --- Pouvoirs de la balance --------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if my_role != "balance" or main == null or main.finished or main.player.caught:
		return
	if event.is_action_pressed("power_sms"):
		_use_power("sms", -1)
	elif event.is_action_pressed("power_trap"):
		var aimed: Object = main.player.get_aimed()
		if aimed and aimed.has_method("current_value") and not main.player.held:
			_use_power("trap", aimed.get("loot_index"))
		else:
			main.hud.flash("Vise un objet de butin pour le piéger.", Color(1.0, 0.45, 0.85), 2.0)
	elif event.is_action_pressed("power_sabotage"):
		if main.level.extraction_zone.global_position.distance_to(main.player.global_position) > Tuning.BALANCE_SABOTAGE_RANGE + 2.0:
			main.hud.flash("Approche-toi de la camionnette pour la saboter.", Color(1.0, 0.45, 0.85), 2.0)
		else:
			_use_power("sabotage", -1)


func _use_power(kind: String, arg: int) -> void:
	if _cooldowns[kind] > 0.0 or _used.has(kind):
		return
	_cooldowns[kind] = Tuning.BALANCE_COOLDOWN
	if kind != "trap":
		_used[kind] = true # Le SMS et le sabotage ne servent qu'une fois.
	var messages := {
		"sms": "SMS envoyé : la police arrive dans %d s…" % int(Tuning.BALANCE_SMS_DELAY),
		"trap": "Objet piégé : il bipera dès qu'on le déplacera.",
		"sabotage": "Camionnette sabotée : elle mettra %d s de plus à démarrer." % int(Tuning.VAN_SABOTAGE_DELAY),
	}
	main.hud.flash(messages[kind], Color(1.0, 0.45, 0.85), 3.0)
	if Net.is_host():
		_host_power(Net.my_id(), kind, arg)
	else:
		_request_power.rpc_id(1, kind, arg)


@rpc("any_peer", "call_remote", "reliable")
func _request_power(kind: String, arg: int) -> void:
	_host_power(multiplayer.get_remote_sender_id(), kind, arg)


func _host_power(sender: int, kind: String, arg: int) -> void:
	if sender != balance_id or main.finished:
		return # Seule la balance a ces pouvoirs.
	match kind:
		"sms":
			if _sms_timer < 0.0 and not main.level.alarm.ringing:
				_sms_timer = Tuning.BALANCE_SMS_DELAY
		"trap":
			var items: Array = main.level.loot_items()
			if arg >= 0 and arg < items.size():
				items[arg].set("trapped", true)
		"sabotage":
			van_sabotaged = true


func _process(delta: float) -> void:
	for kind in _cooldowns:
		_cooldowns[kind] = maxf(0.0, _cooldowns[kind] - delta)
	if main and main.is_node_ready():
		main.hud.set_role(role_text())
	if not Net.is_host():
		return
	if _sms_timer >= 0.0:
		_sms_timer -= delta
		if _sms_timer < 0.0:
			main.level.alarm.trigger("sms")
	if _vote_timer >= 0.0:
		_vote_timer -= delta
		if _vote_timer < 0.0:
			_host_close_vote()


## Le texte en bas à gauche : l'objectif, et les pouvoirs si on est la balance.
func role_text() -> String:
	if objective == 0:
		return ""
	if my_role != "balance":
		var suffix := " · l'un de vous est peut-être la balance" if with_balance else ""
		return "Objectif : %d $%s" % [objective, suffix]
	var lines := PackedStringArray(["TU ES LA BALANCE · l'équipe doit rapporter moins de %d $" % objective])
	for entry in [["sms", "1 : SMS à la police"], ["trap", "2 : piéger l'objet visé"], ["sabotage", "3 : saboter la camionnette"]]:
		var kind: String = entry[0]
		var state := "prêt"
		if _used.has(kind):
			state = "utilisé"
		elif _cooldowns[kind] > 0.0:
			state = "%d s" % int(ceil(_cooldowns[kind]))
		lines.append("%s (%s)" % [entry[1], state])
	return "\n".join(lines)


# --- Le vote dans la camionnette ------------------------------------------------------

## Hôte : ouvre le vote. voters : les joueurs partis dans la camionnette.
func host_start_vote(voters: Array) -> void:
	_votes = {}
	_voters = voters
	_vote_timer = Tuning.VOTE_TIME
	var ids: Array = Net.player_ids()
	var names: Array = ids.map(func(id: int) -> String: return Net.player_name(id))
	if Net.is_online():
		_open_vote.rpc(ids, names, Tuning.VOTE_TIME)
	else:
		_open_vote(ids, names, Tuning.VOTE_TIME)


@rpc("authority", "call_local", "reliable")
func _open_vote(ids: Array, names: Array, duration: float) -> void:
	_vote_ui = VoteScript.new()
	main.add_child(_vote_ui)
	_vote_ui.open(ids, names, Net.my_id(), duration, not main.player.caught)
	_vote_ui.voted.connect(_send_vote)


func _send_vote(target_id: int) -> void:
	if Net.is_host():
		_host_receive_vote(Net.my_id(), target_id)
	else:
		_cast_vote.rpc_id(1, target_id)


@rpc("any_peer", "call_remote", "reliable")
func _cast_vote(target_id: int) -> void:
	_host_receive_vote(multiplayer.get_remote_sender_id(), target_id)


func _host_receive_vote(voter: int, target_id: int) -> void:
	if _vote_timer < 0.0 or voter not in _voters:
		return
	_votes[voter] = target_id
	if _votes.size() >= _voters.size():
		_host_close_vote()


## Hôte : dépouille le vote, calcule les parts, et prévient tout le monde.
func _host_close_vote() -> void:
	_vote_timer = -1.0
	var counts := {}
	for voter in _votes:
		var target: int = _votes[voter]
		if target != 0:
			counts[target] = counts.get(target, 0) + 1
	var accused := 0
	var best := 0
	var tie := false
	for id in counts:
		if counts[id] > best:
			best = counts[id]
			accused = id
			tie = false
		elif counts[id] == best:
			tie = true
	if tie:
		accused = 0
	var lines := shares_text(accused)
	if Net.is_online():
		_close_vote.rpc()
	else:
		_close_vote()
	vote_finished.emit(lines)


@rpc("authority", "call_local", "reliable")
func _close_vote() -> void:
	if _vote_ui:
		_vote_ui.queue_free()
		_vote_ui = null


## Hôte : le résultat du vote et les parts de chacun. accused : l'accusé (0 = personne).
func shares_text(accused: int) -> PackedStringArray:
	var total: int = main.secured_total()
	var lines := PackedStringArray()
	var balance_name := Net.player_name(balance_id)
	var receivers: Array = _voters.duplicate()
	var bonus := 0
	if accused == 0:
		lines.append("Personne n'est accusé. La balance était %s : elle touche une petite prime." % balance_name)
		bonus = int(objective * Tuning.BALANCE_BONUS_NOBODY)
	elif accused == balance_id:
		lines.append("%s est démasqué(e) : c'était bien la balance ! Sa part est redistribuée." % balance_name)
		receivers.erase(balance_id)
	else:
		lines.append("%s est accusé(e) à tort… La balance était %s : elle touche une prime de la police." % [Net.player_name(accused), balance_name])
		receivers.erase(accused)
		bonus = int(objective * Tuning.BALANCE_BONUS_INNOCENT)
	var share := total / maxi(receivers.size(), 1)
	var parts := PackedStringArray()
	payouts = {}
	for id in Net.player_ids():
		var amount := share if id in receivers else 0
		if id == balance_id and accused != balance_id:
			amount += bonus
		payouts[id] = amount
		parts.append("%s : %d $" % [Net.player_name(id), amount])
	lines.append("Parts : " + " · ".join(parts))
	if accused == balance_id or total >= objective:
		lines.append("L'équipe a gagné !" if total >= objective else "La balance est démasquée, mais l'objectif n'est pas atteint.")
	else:
		lines.append("Objectif raté (%d $ sur %d $) : la balance a gagné !" % [total, objective])
	return lines


## Hôte : à la fin d'une partie ratée, on révèle qui était la balance.
func failure_text() -> String:
	if balance_id == 0:
		return ""
	return "La balance était %s : la police la remercie, elle a gagné !" % Net.player_name(balance_id)
