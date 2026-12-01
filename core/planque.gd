extends Node3D
## La planque : le garage de la bande, où l'on se retrouve entre deux casses.
## - le tableau des contrats (E) : choisir le prochain casse ;
## - l'établi (E) : acheter de l'équipement avec son magot ;
## - la camionnette (E) : l'hôte lance le casse quand toute la bande est à bord.
##
## En multijoueur, les amis rejoignent la planque à tout moment ; chacun déplace son
## personnage, et l'hôte renvoie à tous la position de chacun (20 fois par seconde).

const GarageScript := preload("res://levels/garage.gd")
const PlayerScript := preload("res://player/player.gd")
const MenuScript := preload("res://ui/menu.gd")
const PostFxScript := preload("res://core/post_fx.gd")
const MusicScript := preload("res://core/music.gd")
const ContractsUI := preload("res://ui/contracts_ui.gd")
const ShopUI := preload("res://ui/shop_ui.gd")
const WardrobeUI := preload("res://ui/wardrobe_ui.gd")
const Contracts := preload("res://core/contracts.gd")

## Distance (m) pour interagir avec le tableau, l'établi, la camionnette…
const REACH := 2.2
## Toute la bande doit être à moins de cette distance de la camionnette pour partir.
const VAN_GATHER := 5.0
const NET_SEND_EVERY := 3

var garage: GarageScript
var player: PlayerScript
var players := {}
var menu: MenuScript
var _overlay: CanvasLayer
var _ready_peers: Array[int] = []
var _net_frame := 0
# L'affichage de la planque.
var _hud: CanvasLayer
var _top_left: Label
var _top_right: Label
var _prompt: Label
var _flash: Label
var _flash_tween: Tween


func _ready() -> void:
	garage = GarageScript.new()
	garage.name = "Garage"
	add_child(garage)
	_sync_players()
	Net.players_changed.connect(_sync_players)
	Net.outfits_changed.connect(func() -> void:
		for p in players.values():
			p.refresh_outfit())
	Net.contract_changed.connect(func() -> void: garage.set_contract_text())
	add_child(PostFxScript.new())
	var music := MusicScript.new()
	music.add_to_group(&"musique")
	add_child(music)
	_build_hud()

	menu = MenuScript.new()
	add_child(menu)
	menu.play_pressed.connect(func() -> void:
		_hud.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	menu.leave_pressed.connect(_leave)
	menu.close()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Message laissé par la partie précédente (l'hôte est parti…).
	if Engine.has_meta("net_message"):
		flash.call_deferred(str(Engine.get_meta("net_message")), Color(1.0, 0.6, 0.4))
		Engine.remove_meta("net_message")
	if Net.is_online() and not Net.is_host():
		_client_ready.rpc_id(1)


## Ajoute ou retire des personnages selon qui est dans la bande.
func _sync_players() -> void:
	var ids := Net.player_ids()
	for id in players.keys():
		if id not in ids:
			players[id].queue_free()
			players.erase(id)
			_ready_peers.erase(id)
	for i in ids.size():
		var id: int = ids[i]
		if players.has(id):
			continue
		var p: PlayerScript = PlayerScript.new()
		p.setup(id, id == Net.my_id(), i, Net.player_name(id))
		p.position = garage.player_spawn + Vector3((i - (ids.size() - 1) / 2.0) * 1.2, 0.0, 0.0)
		p.rotation.y = garage.player_spawn_yaw
		add_child(p)
		players[id] = p
		if p.is_local:
			player = p


func _process(_delta: float) -> void:
	_top_right.text = "Ton magot : %d $" % Profil.money
	var c := Contracts.find(Net.contract_id)
	var crew := "" if not Net.is_online() else "\nLa bande : " + ", ".join(Net.player_ids().map(func(id: int) -> String: return Net.player_name(id)))
	var address := ""
	if Net.is_online() and Net.is_host():
		address = "\nTes amis te rejoignent avec l'adresse : " + ", ".join(_local_addresses())
	_top_left.text = "LA PLANQUE · prochain casse : %s %s%s%s" % [c["name"], Contracts.stars_text(c), crew, address]
	_prompt.text = "" if _overlay else _prompt_text(_nearest_spot())


func _physics_process(_delta: float) -> void:
	if not Net.is_online():
		return
	_net_frame += 1
	if _net_frame % NET_SEND_EVERY != 0:
		return
	if Net.is_host():
		var states := []
		for id in players:
			states.append([id, players[id].net_state()])
		for id in _ready_peers:
			_states.rpc_id(id, states)
	elif player:
		_player_state.rpc_id(1, player.net_state())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _overlay == null:
		menu.show_pause(false, true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and _overlay == null and not menu.is_open():
		get_viewport().set_input_as_handled()
		_interact(_nearest_spot())


func _nearest_spot() -> String:
	if player == null:
		return ""
	var best := ""
	var best_distance := REACH
	for name in garage.spots:
		var flat: Vector3 = garage.spots[name] - player.global_position
		flat.y = 0.0
		if flat.length() < best_distance:
			best = name
			best_distance = flat.length()
	return best


func _prompt_text(spot: String) -> String:
	match spot:
		"board":
			return "E : le tableau des contrats"
		"bench":
			return "E : l'établi (acheter de l'équipement)"
		"trophies":
			return "Le mur des trophées"
		"wardrobe":
			return "E : la penderie (choisir sa tenue)"
		"van":
			return "E : lancer le casse" if Net.is_host() else "La camionnette (c'est l'hôte qui lance le casse)"
	return ""


func _interact(spot: String) -> void:
	match spot:
		"board":
			var ui := ContractsUI.new()
			add_child(ui)
			ui.open(player)
			_set_overlay(ui)
		"bench":
			var ui := ShopUI.new()
			add_child(ui)
			ui.open(player)
			ui.bought.connect(garage.refresh_equipment)
			_set_overlay(ui)
		"wardrobe":
			var ui := WardrobeUI.new()
			add_child(ui)
			ui.open(player)
			_set_overlay(ui)
		"van":
			_try_start()


func _set_overlay(ui: CanvasLayer) -> void:
	_overlay = ui
	ui.closed.connect(func() -> void: _overlay = null)


## L'hôte lance le casse : toute la bande doit être près de la camionnette.
func _try_start() -> void:
	if not Net.is_host():
		flash("C'est l'hôte qui lance le casse.", Color(1.0, 0.85, 0.3))
		return
	var c := Contracts.find(Net.contract_id)
	if not Contracts.available(c):
		flash("Ce contrat n'est pas encore prêt : choisis-en un autre au tableau.", Color(1.0, 0.5, 0.4))
		return
	var far := players.values().filter(func(p: PlayerScript) -> bool:
		return p.global_position.distance_to(garage.spots["van"]) > VAN_GATHER)
	if not far.is_empty():
		flash("Toute la bande doit monter : il manque %d joueur(s) près de la camionnette." % far.size(), Color(1.0, 0.5, 0.4))
		return
	if not Net.start_heist():
		flash("Pas assez d'argent pour l'entrée : %d $ (ton magot : %d $)." % [int(c["fee"]), Profil.money], Color(1.0, 0.5, 0.4))


func _leave() -> void:
	Net.leave()
	Engine.remove_meta("skip_title")
	get_tree().paused = false
	get_tree().change_scene_to_file(Net.PLANQUE_SCENE)


## Les adresses de cet ordinateur sur le réseau local (à donner aux amis).
func _local_addresses() -> Array:
	var result := []
	for address in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172."):
			result.append(address)
	return result if not result.is_empty() else ["127.0.0.1"]


# --- Affichage ---------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	_top_left = _hud_label(0.0, 16.0, HORIZONTAL_ALIGNMENT_LEFT, 22)
	_top_left.offset_bottom = 140.0
	_top_right = _hud_label(0.0, 16.0, HORIZONTAL_ALIGNMENT_RIGHT, 24)
	_top_right.modulate = Color(1.0, 0.85, 0.3)
	var crosshair := _hud_label(0.5, -14.0, HORIZONTAL_ALIGNMENT_CENTER, 20)
	crosshair.text = "+"
	_prompt = _hud_label(0.5, 40.0, HORIZONTAL_ALIGNMENT_CENTER, 24)
	_prompt.modulate = Color(0.6, 1.0, 0.7)
	_flash = _hud_label(0.0, 160.0, HORIZONTAL_ALIGNMENT_CENTER, 26)
	_flash.offset_bottom = 260.0
	var help := _hud_label(1.0, -40.0, HORIZONTAL_ALIGNMENT_CENTER, 15)
	help.text = "ZQSD : bouger · E : utiliser (tableau, établi, penderie, camionnette) · Échap : menu"


func flash(text: String, color: Color) -> void:
	_flash.text = text
	_flash.modulate = color
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_interval(3.0)
	_flash_tween.tween_property(_flash, "modulate:a", 0.0, 1.0)


func _hud_label(anchor_y: float, offset_y: float, align: HorizontalAlignment, size: int) -> Label:
	var label := Label.new()
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.anchor_top = anchor_y
	label.anchor_bottom = anchor_y
	label.offset_left = 20.0
	label.offset_right = -20.0
	label.offset_top = offset_y
	label.offset_bottom = offset_y + size * 1.6
	label.horizontal_alignment = align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud.add_child(label)
	return label


# --- Réseau ------------------------------------------------------------------------

## Invité : la position de tous les membres de la bande, envoyée par l'hôte.
@rpc("authority", "call_remote", "unreliable_ordered")
func _states(states: Array) -> void:
	for entry in states:
		var p: PlayerScript = players.get(entry[0])
		if p and not p.is_local:
			p.net_apply(entry[1])


## Hôte : un invité envoie la position de son personnage.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _player_state(state: Array) -> void:
	var p: PlayerScript = players.get(multiplayer.get_remote_sender_id())
	if p:
		p.net_apply(state)


## Hôte : un invité a fini de charger la planque.
@rpc("any_peer", "call_remote", "reliable")
func _client_ready() -> void:
	var id := multiplayer.get_remote_sender_id()
	if id not in _ready_peers:
		_ready_peers.append(id)
