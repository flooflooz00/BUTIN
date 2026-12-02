extends SceneTree
# Test de la musique : elle joue en boucle au calme, passe au morceau de l'alarme en
# fondu enchaîné, puis revient au calme là où elle s'était arrêtée.

var music: Node
var frame := 0
var calm_pos := 0.0

func _initialize() -> void:
	music = load("res://core/music.gd").new()
	root.add_child(music)

func _process(_delta: float) -> bool:
	frame += 1
	var calm: AudioStreamPlayer = music._calm
	var alarm: AudioStreamPlayer = music._alarm
	if frame == 30:
		print("calme : joue=%s boucle=%s duree=%.1f s" % [calm.playing, calm.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, calm.stream.get_length()])
		music.intense = true
	if frame == 300:
		calm_pos = calm.get_playback_position()
		print("alarme : joue=%s calme en pause=%s melange=%.2f duree=%.1f s" % [alarm.playing, calm.stream_paused, music._mix, alarm.stream.get_length()])
		music.intense = false
	if frame == 700:
		print("retour au calme : alarme arretee=%s calme reprend=%s melange=%.2f" % [not alarm.playing, calm.playing and not calm.stream_paused, music._mix])
		quit()
	return false
