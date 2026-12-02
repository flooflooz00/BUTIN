extends Node3D
## Une vitrine à bijoux : on brise sa vitre en restant devant (touche E maintenue).
## Ça fait du bruit, et ça déclenche l'alarme (si personne ne l'a coupée).
## Tant que la vitre est là, on ne peut pas attraper les bijoux dessous.
##
## Comme pour l'alarme : c'est l'hôte qui décide ; la vitre se brise chez tout le monde.

const Tuning := preload("res://core/tuning.gd")
const Props := preload("res://levels/props.gd")
const SIZE := Vector3(1.4, 0.95, 0.7)
const GLASS_HEIGHT := 0.5

var broken := false
## Avancement du bris de la vitre, de 0 à 1.
var progress := 0.0
var _glass: StaticBody3D
var _noise_timer := 0.0


func _ready() -> void:
	add_to_group(&"forcable")
	Props.place(self, "butin_props/displayCase", Vector3.ZERO, 0.0, 1.0)
	_glass = StaticBody3D.new()
	# Une cloche de verre creuse : un dessus et quatre côtés. (Pleine, elle enfermerait
	# les bijoux dans sa collision, et le moteur physique les ferait tourner pour les éjecter.)
	var inner := Vector3(SIZE.x - 0.04, GLASS_HEIGHT, SIZE.z - 0.04)
	var pane := 0.02
	for part in [
			[Vector3(inner.x, pane, inner.z), Vector3(0.0, inner.y / 2.0 - pane / 2.0, 0.0)],
			[Vector3(inner.x, inner.y, pane), Vector3(0.0, 0.0, -inner.z / 2.0 + pane / 2.0)],
			[Vector3(inner.x, inner.y, pane), Vector3(0.0, 0.0, inner.z / 2.0 - pane / 2.0)],
			[Vector3(pane, inner.y, inner.z), Vector3(-inner.x / 2.0 + pane / 2.0, 0.0, 0.0)],
			[Vector3(pane, inner.y, inner.z), Vector3(inner.x / 2.0 - pane / 2.0, 0.0, 0.0)]]:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = part[0]
		col.shape = shape
		col.position = part[1]
		_glass.add_child(col)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = inner
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.7, 0.85, 1.0, 0.18)
	mat.roughness = 0.05
	mat.metallic = 0.3
	box.material = mat
	mesh.mesh = box
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.add_child(mesh)
	_glass.position.y = SIZE.y + GLASS_HEIGHT / 2.0
	add_child(_glass)


## Là où se posent les bijoux (sur le velours, sous la vitre).
func shelf_point(offset_x: float) -> Vector3:
	return global_transform * Vector3(offset_x, SIZE.y + 0.06, 0.0)


func _near(p: Node3D) -> bool:
	var flat := global_position - p.global_position
	flat.y = 0.0
	return flat.length() <= 1.6 and absf(global_position.y - p.global_position.y) < 1.5


## Hôte : un joueur qui maintient E devant la vitrine la brise peu à peu.
func host_tick(delta: float, players: Array) -> void:
	if broken:
		return
	var working := false
	var suction := false
	for p in players:
		if p.get("interacting") and _near(p):
			working = true
			if Net.has_equipment(p.get("peer_id"), "ventouses"):
				suction = true
	if not working:
		return
	var rate := Tuning.SUCTION_SPEED if suction else 1.0
	progress = minf(1.0, progress + delta * rate / Tuning.CASE_BREAK_TIME)
	_noise_timer -= delta
	if _noise_timer <= 0.0 and not suction:
		_noise_timer = 0.7
		Sfx.play_3d_all("impact/impactGlass_light", global_position + Vector3.UP, -4.0, 0.3)
	if progress >= 1.0:
		# Avec les ventouses, la vitre est découpée proprement : ni bruit, ni alarme.
		if not suction:
			NoiseBus.emit_noise(global_position, Tuning.CASE_NOISE)
			var alarm := get_tree().get_first_node_in_group(&"alarme")
			if alarm:
				alarm.call("trigger", "vitrine")
		if Net.is_online():
			_shatter.rpc(suction)
		else:
			_shatter(suction)


## quiet : découpée aux ventouses (un petit « pop » au lieu du fracas).
@rpc("authority", "call_local", "reliable")
func _shatter(quiet := false) -> void:
	if broken:
		return
	broken = true
	progress = 1.0
	if quiet:
		Sfx.play_3d("ui/pluck", global_position + Vector3.UP, -6.0)
	else:
		Sfx.play_3d("impact/impactGlass_heavy", global_position + Vector3.UP, 3.0)
	_glass.queue_free()
	# Les bijoux dessous se réveillent (le moteur physique les avait mis en veille).
	for item in get_tree().get_nodes_in_group(&"butin"):
		if item is RigidBody3D and (item as RigidBody3D).global_position.distance_to(global_position) < 1.2:
			(item as RigidBody3D).sleeping = false


## Le message à afficher au joueur devant la vitrine.
func hint_for(p: Node3D) -> String:
	if broken or not _near(p):
		return ""
	var suction := Net.has_equipment(p.get("peer_id"), "ventouses")
	if progress > 0.0:
		return ("Tu découpes la vitrine : %d %%" if suction else "Tu brises la vitrine : %d %%") % int(progress * 100.0)
	if suction:
		return "Maintiens E pour découper la vitrine aux ventouses (sans bruit)"
	return "Maintiens E pour briser la vitrine (bruyant, et l'alarme sonne si elle marche)"


func net_state() -> float:
	return progress


func net_apply(value: float) -> void:
	progress = value
