extends Node
## La musique de braquage, jouée par le jeu lui-même (aucun fichier audio : 100 % originale).
##
## Un petit groupe de funk calculé note par note :
## - au calme : basse funky, charleston feutrée, clavier doux (96 battements par minute) ;
## - quand l'alarme sonne (intense = true) : batterie complète, accords de cuivres,
##   basse doublée, et ça accélère (124 battements par minute).
##
## Le morceau tourne en boucle sur 2 mesures de 16 doubles-croches.

const RATE := 22050.0
const CALM_BPM := 96.0
const ALARM_BPM := 124.0

## Vrai quand l'alarme sonne : la musique passe en mode « course-poursuite ».
var intense := false

# La partition (32 pas de double-croche = 2 mesures), en demi-tons au-dessus de mi grave.
# -1 = silence.
const BASS := [0, -1, 0, 12, -1, 10, -1, 7, 0, -1, 3, -1, 5, -1, 7, 10,
	0, -1, 0, 12, -1, 10, -1, 7, 12, -1, 10, -1, 7, 5, 3, 2]
const KICK_CALM := [0, 8, 16, 24, 27]
const KICK_ALARM := [0, 6, 10, 16, 22, 26, 30]
const SNARE_CALM := [12, 28]
const SNARE_ALARM := [4, 12, 20, 28]
const GHOST_ALARM := [15, 31]
const STABS := [3, 11, 19, 27]
const PADS := [0, 16]
## L'accord de mi mineur neuvième (mi, sol, si, ré, fa#), en demi-tons au-dessus du mi grave.
const CHORD := [24, 27, 31, 34, 38]
const E1 := 41.2

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _step := 0
var _sample_in_step := 0.0
var _bpm := CALM_BPM
# État de chaque instrument : temps depuis la dernière note, et sa phase.
var _bass_t := 10.0
var _bass_freq := E1
var _bass_phase := 0.0
var _bass_low := 0.0
var _kick_t := 10.0
var _kick_phase := 0.0
var _snare_t := 10.0
var _snare_gain := 1.0
var _hat_t := 10.0
var _hat_gain := 1.0
var _hat_low := 0.0
var _stab_t := 10.0
var _stab_phases := [0.0, 0.0, 0.0, 0.0, 0.0]
var _stab_low := 0.0
var _pad_t := 10.0
var _pad_phases := [0.0, 0.0, 0.0]


func _ready() -> void:
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = RATE
	generator.buffer_length = 0.25
	_player = AudioStreamPlayer.new()
	_player.stream = generator
	add_child(_player)
	apply_volume()
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


## Applique le réglage « Musique » du menu.
func apply_volume() -> void:
	if _player:
		_player.volume_db = linear_to_db(maxf(Settings.music_volume, 0.001)) - 8.0


func _process(delta: float) -> void:
	if _playback == null:
		return
	# Le tempo glisse doucement vers celui du moment.
	_bpm = move_toward(_bpm, ALARM_BPM if intense else CALM_BPM, delta * 20.0)
	var frames := _playback.get_frames_available()
	if frames <= 0:
		return
	var buffer := PackedVector2Array()
	buffer.resize(frames)
	var step_length := RATE * 60.0 / _bpm / 4.0
	var dt := 1.0 / RATE
	for i in frames:
		if _sample_in_step <= 0.0:
			_trigger_step()
			_sample_in_step += step_length
			_step = (_step + 1) % 32
		_sample_in_step -= 1.0
		var s := _render(dt)
		buffer[i] = Vector2(s, s)
	_playback.push_buffer(buffer)


## Début d'une double-croche : on déclenche les notes de ce pas.
func _trigger_step() -> void:
	var note: int = BASS[_step]
	if note >= 0:
		_bass_t = 0.0
		_bass_freq = E1 * pow(2.0, note / 12.0)
	if _step in (KICK_ALARM if intense else KICK_CALM):
		_kick_t = 0.0
		_kick_phase = 0.0
	if intense:
		if _step in SNARE_ALARM:
			_snare_t = 0.0
			_snare_gain = 1.0
		elif _step in GHOST_ALARM:
			_snare_t = 0.0
			_snare_gain = 0.35
		if _step in STABS:
			_stab_t = 0.0
		_hat_t = 0.0
		_hat_gain = 1.0 if _step % 2 == 1 else 0.6
	else:
		if _step in SNARE_CALM:
			_snare_t = 0.0
			_snare_gain = 0.45 # Un simple coup de baguette sur le bord.
		if _step % 2 == 0:
			_hat_t = 0.0
			_hat_gain = 0.5 if _step % 4 == 2 else 0.3
		if _step in PADS:
			_pad_t = 0.0


## Un échantillon de son : la somme de tous les instruments.
func _render(dt: float) -> float:
	var out := 0.0
	# Basse : dent de scie filtrée, attaque nette et qui s'éteint vite (façon basse slappée).
	_bass_t += dt
	if _bass_t < 0.4:
		_bass_phase = fmod(_bass_phase + _bass_freq * dt, 1.0)
		var saw := _bass_phase * 2.0 - 1.0
		_bass_low += (saw - _bass_low) * (0.25 if intense else 0.15)
		var bass := _bass_low * exp(-_bass_t * 7.0)
		if intense:
			bass += sin(_bass_phase * 2.0 * TAU) * 0.25 * exp(-_bass_t * 7.0) # Doublée à l'octave.
		out += bass * 0.5
	# Grosse caisse : une sinusoïde dont la note tombe très vite.
	_kick_t += dt
	if _kick_t < 0.25:
		var kick_freq := 45.0 + 85.0 * exp(-_kick_t * 30.0)
		_kick_phase = fmod(_kick_phase + kick_freq * dt, 1.0)
		out += sin(_kick_phase * TAU) * exp(-_kick_t * 12.0) * 0.6
	# Caisse claire : du souffle et un peu de ton.
	_snare_t += dt
	if _snare_t < 0.2:
		out += (randf_range(-1.0, 1.0) * exp(-_snare_t * 22.0) * 0.35
			+ sin(_snare_t * 190.0 * TAU) * exp(-_snare_t * 35.0) * 0.2) * _snare_gain
	# Charleston : du souffle aigu, très court.
	_hat_t += dt
	if _hat_t < 0.06:
		var noise := randf_range(-1.0, 1.0)
		_hat_low += (noise - _hat_low) * 0.5
		out += (noise - _hat_low) * exp(-_hat_t * 70.0) * 0.18 * _hat_gain
	# Accords de cuivres (alarme) : cinq notes en dents de scie, courtes et punchy.
	_stab_t += dt
	if _stab_t < 0.3:
		var stab := 0.0
		for k in CHORD.size():
			var freq: float = E1 * pow(2.0, CHORD[k] / 12.0) * (1.0 + 0.003 * k)
			_stab_phases[k] = fmod(_stab_phases[k] + freq * dt, 1.0)
			stab += _stab_phases[k] * 2.0 - 1.0
		_stab_low += (stab / CHORD.size() - _stab_low) * 0.3
		out += _stab_low * exp(-_stab_t * 9.0) * 0.35
	# Clavier doux (au calme) : un accord rond et feutré, une fois par mesure.
	_pad_t += dt
	if _pad_t < 1.8:
		var pad := 0.0
		for k in 3:
			var freq: float = E1 * pow(2.0, CHORD[k + 1] / 12.0)
			_pad_phases[k] = fmod(_pad_phases[k] + freq * dt, 1.0)
			pad += sin(_pad_phases[k] * TAU)
		out += pad / 3.0 * minf(1.0, _pad_t * 20.0) * exp(-_pad_t * 1.8) * 0.18
	return clampf(out * 0.55, -1.0, 1.0)
