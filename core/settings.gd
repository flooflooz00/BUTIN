extends Node
## Réglages du joueur (volume, sensibilité de la souris), sauvegardés sur le disque.
## Chargé au démarrage (autoload « Settings »).

const SAVE_PATH := "user://reglages.cfg"

## Volume général, de 0.0 (muet) à 1.0 (maximum).
var volume := 0.8
## Multiplicateur de la sensibilité de la souris (1.0 = normal).
var mouse_sensitivity := 1.0


func _ready() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		volume = float(file.get_value("audio", "volume", volume))
		mouse_sensitivity = float(file.get_value("controles", "sensibilite_souris", mouse_sensitivity))
	apply()


## Applique les réglages (le volume au mixeur audio de Godot).
func apply() -> void:
	AudioServer.set_bus_mute(0, volume <= 0.01)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.01)))


func save() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "volume", volume)
	file.set_value("controles", "sensibilite_souris", mouse_sensitivity)
	file.save(SAVE_PATH)
