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
## Pseudo affiché au-dessus du personnage en multijoueur.
var player_name := "Joueur"
## Dernière adresse utilisée pour rejoindre une partie (127.0.0.1 = ce même ordinateur).
var join_address := "127.0.0.1"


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
	apply()


## Applique les réglages (le volume au mixeur audio de Godot).
func apply() -> void:
	AudioServer.set_bus_mute(0, volume <= 0.01)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.01)))
	if DisplayServer.get_name() != "headless":
		var is_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen and not is_full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not fullscreen and is_full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func save() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "volume", volume)
	file.set_value("controles", "sensibilite_souris", mouse_sensitivity)
	file.set_value("graphismes", "contours", outlines)
	file.set_value("audio", "musique", music_volume)
	file.set_value("multijoueur", "pseudo", player_name)
	file.set_value("multijoueur", "adresse", join_address)
	file.set_value("graphismes", "plein_ecran", fullscreen)
	file.save(SAVE_PATH)
