extends Node
## La musique de BUTIN : un jazz-funk de braquage décontracté, à laisser tourner en fond.
##
## Deux morceaux en boucle, composés par tools/musique/compose.py (100 % originaux) :
## - au calme : swing tranquille, piano électrique, basse ronde, balais, vibraphone ;
## - quand l'alarme sonne (intense = true) : le même morceau, plus rapide, avec cuivres
##   et batterie complète.
## On passe de l'un à l'autre par un fondu enchaîné ; en revenant au calme, le morceau
## reprend là où il s'était arrêté.

const CALM := preload("res://assets/butin_music/calme.wav")
const ALARM := preload("res://assets/butin_music/alarme.wav")
## Durée du fondu enchaîné (secondes).
const FADE := 1.5
## Volume de la musique par rapport aux bruitages (dB) : elle reste en fond.
const BASE_DB := -10.0

## Vrai quand l'alarme sonne : la musique passe au morceau « course-poursuite ».
var intense := false
## En plus du réglage du joueur (dB) : la bande-annonce met la musique au premier plan.
var boost_db := 0.0

var _calm: AudioStreamPlayer
var _alarm: AudioStreamPlayer
## 0 = tout au calme, 1 = tout à l'alarme.
var _mix := 0.0


func _ready() -> void:
	_calm = _make_player(CALM)
	_alarm = _make_player(ALARM)
	_calm.play()
	_apply()


func _make_player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	# La boucle couvre tout le morceau (le fichier l'indique aussi, ceinture et bretelles).
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	return player


## Applique le réglage « Musique » du menu.
func apply_volume() -> void:
	_apply()


func _process(delta: float) -> void:
	var target := 1.0 if intense else 0.0
	if is_equal_approx(_mix, target):
		return
	if target > 0.5 and not _alarm.playing:
		_alarm.play() # L'alarme part du début : ça démarre en trombe.
	if target < 0.5 and _calm.stream_paused:
		_calm.stream_paused = false # Le calme reprend là où il s'était arrêté.
	_mix = move_toward(_mix, target, delta / FADE)
	_apply()
	if _mix >= 1.0:
		_calm.stream_paused = true
	elif _mix <= 0.0:
		_alarm.stop()


func _apply() -> void:
	if _calm == null:
		return
	var volume := maxf(Settings.music_volume, 0.001)
	# Fondu à puissance constante : pas de creux au milieu.
	_calm.volume_db = linear_to_db(volume * cos(_mix * PI / 2.0) + 0.0001) + BASE_DB + boost_db
	_alarm.volume_db = linear_to_db(volume * sin(_mix * PI / 2.0) + 0.0001) + BASE_DB + boost_db
