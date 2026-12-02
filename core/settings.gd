extends Node
## Réglages du joueur (volume, sensibilité de la souris), sauvegardés sur le disque.
## Chargé au démarrage (autoload « Settings »).

const SAVE_PATH := "user://reglages.cfg"

## Volume général, de 0.0 (muet) à 1.0 (maximum).
var volume := 0.8
## Volume de la musique, de 0.0 (coupée) à 1.0.
var music_volume := 0.6
## Multiplicateur de la sensibilité de la souris (1.0 = normal).
var mouse_sensitivity := 1.0
## Contours de bande dessinée autour des formes (le style BUTIN).
var outlines := true
## Jeu en plein écran (sinon, dans une fenêtre).
var fullscreen := false
## L'écran où s'ouvre le jeu (numéro donné par Windows) ; -1 = l'écran principal.
var screen := -1
## Pseudo affiché au-dessus du personnage en multijoueur.
var player_name := "Joueur"
## Dernière adresse utilisée pour rejoindre une partie (127.0.0.1 = ce même ordinateur).
var join_address := "127.0.0.1"

## L'écran où la fenêtre a déjà été placée (pour ne la déplacer que si le réglage change).
var _placed_screen := -2


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		volume = float(file.get_value("audio", "volume", volume))
		mouse_sensitivity = float(file.get_value("controles", "sensibilite_souris", mouse_sensitivity))
		outlines = bool(file.get_value("graphismes", "contours", outlines))
		music_volume = float(file.get_value("audio", "musique", music_volume))
		player_name = str(file.get_value("multijoueur", "pseudo", player_name))
		join_address = str(file.get_value("multijoueur", "adresse", join_address))
		fullscreen = bool(file.get_value("graphismes", "plein_ecran", fullscreen))
		screen = int(file.get_value("graphismes", "ecran", screen))
	apply()


## Applique les réglages : le volume, le plein écran, et l'écran où s'affiche le jeu.
func apply() -> void:
	AudioServer.set_bus_mute(0, volume <= 0.01)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.01)))
	if DisplayServer.get_name() == "headless":
		return
	_place_window()
	var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if fullscreen and not is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


## L'écran choisi (s'il n'est plus branché : l'écran principal).
func target_screen() -> int:
	if screen >= 0 and screen < DisplayServer.get_screen_count():
		return screen
	return DisplayServer.get_primary_screen()


## Place la fenêtre au centre de l'écran choisi, réduite s'il le faut pour y tenir.
func _place_window() -> void:
	var target := target_screen()
	if target == _placed_screen:
		return
	_placed_screen = target
	var was_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if was_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var area := DisplayServer.screen_get_usable_rect(target)
	var size := DisplayServer.window_get_size()
	var fit := minf(1.0, minf(area.size.x * 0.95 / size.x, area.size.y * 0.95 / size.y))
	size = Vector2i(int(size.x * fit), int(size.y * fit))
	DisplayServer.window_set_size(size)
	DisplayServer.window_set_position(area.position + (area.size - size) / 2)
	if was_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func save() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "volume", volume)
	file.set_value("controles", "sensibilite_souris", mouse_sensitivity)
	file.set_value("graphismes", "contours", outlines)
	file.set_value("audio", "musique", music_volume)
	file.set_value("multijoueur", "pseudo", player_name)
	file.set_value("multijoueur", "adresse", join_address)
	file.set_value("graphismes", "plein_ecran", fullscreen)
	file.set_value("graphismes", "ecran", screen)
	file.save(SAVE_PATH)
