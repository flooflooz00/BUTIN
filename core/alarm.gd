extends Node3D
## L'alarme de la villa : le boîtier près de l'entrée, la sirène sur la façade, et la police.
##
## Déroulement (voir le GDD) :
## - au début, tout est calme : pas de police, mais le jour finit par se lever (QUIET_TIME) ;
## - l'alarme se déclenche si un garde atteint le boîtier, si la baie vitrée casse,
##   ou à l'aube (un voisin appelle la police, même si l'alarme a été coupée) ;
## - les braqueurs peuvent couper l'alarme en restant devant le boîtier (touche E) ;
## - une fois l'alarme déclenchée, la police arrive au bout de POLICE_DELAY secondes.
##
## C'est l'hôte qui décide ; les autres joueurs reçoivent l'état dans l'instantané réseau.

const Tuning := preload("res://core/tuning.gd")
const Props := preload("res://levels/props.gd")

## L'alarme vient de se déclencher (chez tout le monde). reason : "garde", "vitre" ou "aube".
signal started(reason: String)
## Le boîtier vient d'être coupé.
signal disabled
## Hôte : la police est arrivée.
signal police_arrived

## Vrai tant que le boîtier n'a pas été saboté.
var armed := true
## Vrai quand l'alarme sonne.
var ringing := false
var reason := ""
## Secondes avant l'aube.
var quiet_left := Tuning.QUIET_TIME
## Secondes entre l'alarme et l'arrivée de la police (dépend du contrat).
var police_delay := Tuning.POLICE_DELAY
## Secondes avant l'arrivée de la police (le compte à rebours ne démarre qu'avec l'alarme).
var police_left := Tuning.POLICE_DELAY
## Avancement du sabotage, de 0 à 1.
var sabotage := 0.0

var _panel: Node3D
var _panel_light: OmniLight3D
var _siren: Node3D
var _siren_light: OmniLight3D
var _siren_sound: AudioStreamPlayer3D
var _siren_playback: AudioStreamGeneratorPlayback
var _siren_phase := 0.0
var _siren_time := 0.0
var _blink := 0.0
var _noise_timer := 0.0
var _arrived := false
var _police_car: Node3D
var _gyro_lights: Array[OmniLight3D] = []


## panel_position : le boîtier, accroché à un mur ; panel_yaw : vers où il regarde (degrés).
## siren_position : la sirène sur la façade.
func setup(panel_position: Vector3, panel_yaw: float, siren_position: Vector3) -> void:
	add_to_group(&"alarme")
	_panel = Props.place(self, "butin_props/alarmPanel", panel_position, panel_yaw, 1.0, false)
	_panel_light = OmniLight3D.new()
	_panel_light.light_color = Color(1.0, 0.15, 0.1)
	_panel_light.omni_range = 4.0
	_panel_light.light_energy = 0.0
	_panel.add_child(_panel_light)
	_panel_light.position = Vector3(0.0, 0.4, 0.0)

	_siren = Props.place(self, "butin_props/sirenBox", siren_position, 0.0, 1.0, false)
	_siren_light = OmniLight3D.new()
	_siren_light.light_color = Color(1.0, 0.2, 0.1)
	_siren_light.omni_range = 9.0
	_siren_light.light_energy = 0.0
	_siren.add_child(_siren_light)
	_siren_light.position = Vector3(0.0, 0.3, 0.4)

	# La sirène : un son « pin-pon » calculé par le jeu (pas de fichier audio).
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 22050.0
	generator.buffer_length = 0.3
	_siren_sound = AudioStreamPlayer3D.new()
	_siren_sound.stream = generator
	_siren_sound.unit_size = 12.0
	_siren_sound.max_distance = 70.0
	_siren_sound.volume_db = -6.0
	_siren.add_child(_siren_sound)


## Là où un garde doit se tenir pour appuyer sur le boîtier (au sol, devant lui).
func guard_spot() -> Vector3:
	var front := _panel.global_transform.basis.z # Le modèle regarde vers son +Z.
	var spot := _panel.global_position + front * 0.6
	spot.y = 0.1
	return spot


## Vrai si un garde peut encore déclencher l'alarme en allant au boîtier.
func can_be_raised() -> bool:
	return armed and not ringing


## Le joueur est-il assez près du boîtier pour le saboter ?
func in_sabotage_range(position_now: Vector3) -> bool:
	var flat := guard_spot() - position_now
	flat.y = 0.0
	return flat.length() <= Tuning.SABOTAGE_RANGE


## Hôte : déclenche l'alarme. Un boîtier coupé ne sonne plus, sauf à l'aube (le voisin appelle).
## Un boîtier coupé ne sonne plus… sauf à l'aube (le voisin) ou après le SMS de la balance.
func trigger(why: String) -> void:
	if ringing or (not armed and why != "aube" and why != "sms"):
		return
	ringing = true
	reason = why
	police_left = police_delay
	started.emit(reason)


## Hôte : fait avancer l'alarme. players : tous les joueurs (pour le sabotage).
func host_tick(delta: float, players: Array) -> void:
	if not ringing:
		quiet_left -= delta
		if quiet_left <= 0.0:
			quiet_left = 0.0
			trigger("aube")
		_host_sabotage(delta, players)
		return
	police_left = maxf(0.0, police_left - delta)
	if police_left <= 0.0 and not _arrived:
		_arrived = true
		police_arrived.emit()


func _host_sabotage(delta: float, players: Array) -> void:
	if not armed:
		return
	var speed := 0.0
	for p in players:
		if p.get("interacting") and not p.get("caught") and in_sabotage_range(p.global_position):
			var rate := Tuning.CUTTERS_SPEED if Net.has_equipment(p.get("peer_id"), "pince") else 1.0
			speed = maxf(speed, rate)
	if speed == 0.0:
		return
	sabotage = minf(1.0, sabotage + delta * speed / Tuning.SABOTAGE_TIME)
	# Trafiquer les fils fait un peu de bruit.
	_noise_timer -= delta
	if _noise_timer <= 0.0:
		_noise_timer = 1.0
		NoiseBus.emit_noise(_panel.global_position, Tuning.SABOTAGE_NOISE)
		Sfx.play_3d_all("impact/impactMetal_light", _panel.global_position, -10.0, 0.3)
	if sabotage >= 1.0:
		armed = false
		Sfx.play_3d_all("ui/switch", _panel.global_position, 0.0)
		disabled.emit()


# --- Réseau ------------------------------------------------------------------------

func net_state() -> Array:
	return [armed, ringing, quiet_left, police_left, sabotage, reason]


## Invité : nouvel état reçu de l'hôte (les signaux suivent, pour l'affichage et les sons).
func net_apply(state: Array) -> void:
	var was_ringing := ringing
	var was_armed := armed
	armed = state[0]
	ringing = state[1]
	quiet_left = state[2]
	police_left = state[3]
	sabotage = state[4]
	reason = state[5]
	if ringing and not was_ringing:
		started.emit(reason)
	if was_armed and not armed:
		disabled.emit()


# --- Lumières, sirène, voiture de police (chez tout le monde) ------------------------

func _process(delta: float) -> void:
	if _panel_light == null:
		return
	_blink += delta
	if ringing:
		# Les lumières rouges clignotent et la sirène hurle.
		var on := fmod(_blink, 0.5) < 0.25
		_panel_light.light_energy = 2.0 if on else 0.0
		_siren_light.light_energy = 4.0 if on else 0.3
		if not _siren_sound.playing:
			_siren_sound.play()
			_siren_playback = _siren_sound.get_stream_playback() as AudioStreamGeneratorPlayback
		_fill_siren()
		if police_left <= 7.0:
			_drive_police_car(delta)
	else:
		# Boîtier armé : un petit voyant qui palpite. Coupé : éteint.
		_panel_light.light_energy = (0.15 + 0.15 * sin(_blink * 3.0)) if armed else 0.0
		_siren_light.light_energy = 0.0


## Calcule le son de la sirène : deux notes qui alternent (« pin-pon »).
func _fill_siren() -> void:
	if _siren_playback == null:
		return
	var rate := 22050.0
	var frames := _siren_playback.get_frames_available()
	for i in frames:
		_siren_time += 1.0 / rate
		var pitch := 660.0 if fmod(_siren_time, 1.2) < 0.6 else 880.0
		_siren_phase = fmod(_siren_phase + pitch / rate, 1.0)
		# Un peu de « carré » dans la sinusoïde, pour le côté sirène.
		var wave := sin(_siren_phase * TAU) * 0.7 + signf(sin(_siren_phase * TAU)) * 0.15
		_siren_playback.push_frame(Vector2.ONE * wave * 0.35)


## Les dernières secondes : la voiture de police arrive dans la rue, gyrophares allumés.
func _drive_police_car(delta: float) -> void:
	if _police_car == null:
		_police_car = Props.place(self, "butin_props/policeCar", Vector3(-45.0, 0.05, 21.5), 90.0, 1.0, false)
		for color in [Color(0.2, 0.4, 1.0), Color(1.0, 0.15, 0.1)]:
			var light := OmniLight3D.new()
			light.light_color = color
			light.omni_range = 10.0
			_police_car.add_child(light)
			light.position = Vector3(0.0, 1.8, 0.0)
			_gyro_lights.append(light)
	# Elle freine en arrivant près de la camionnette.
	var target_x := -6.0
	var x := _police_car.global_position.x
	_police_car.global_position.x = move_toward(x, target_x, delta * clampf((target_x - x) * 0.8, 3.0, 16.0))
	var blue := fmod(_blink, 0.4) < 0.2
	_gyro_lights[0].light_energy = 5.0 if blue else 0.0
	_gyro_lights[1].light_energy = 0.0 if blue else 5.0
