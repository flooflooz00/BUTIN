extends CanvasLayer
## Interface en partie : chrono, butin sécurisé, objet visé, écran de fin.

const Tuning := preload("res://core/tuning.gd")

var timer_label: Label
var secured_label: Label
var aim_label: Label
var end_label: Label
var alert_label: Label
var details_label: Label
## Message du moment (spectateur…), en bas au-dessus de l'aide.
var status_label: Label
## Conseil sous le viseur (couper l'alarme…).
var hint_label: Label
## Grande annonce au milieu de l'écran (l'alarme sonne…), qui s'efface toute seule.
var flash_label: Label
## En bas à gauche : l'objectif, et les pouvoirs de la balance.
var role_label: Label
var _flash_tween: Tween


func _ready() -> void:
	timer_label = _make_label(0.0, 16.0, HORIZONTAL_ALIGNMENT_LEFT, 28)
	secured_label = _make_label(0.0, 16.0, HORIZONTAL_ALIGNMENT_RIGHT, 24)
	var crosshair := _make_label(0.5, -14.0, HORIZONTAL_ALIGNMENT_CENTER, 20)
	crosshair.text = "+"
	aim_label = _make_label(0.5, 30.0, HORIZONTAL_ALIGNMENT_CENTER, 20)
	var help := _make_label(1.0, -40.0, HORIZONTAL_ALIGNMENT_CENTER, 15)
	help.text = "ZQSD : bouger · Maj : courir · Ctrl : se baisser · Clic gauche maintenu : porter · Clic droit : lancer · E : couper l'alarme · F dans la zone verte : partir · Échap : menu"
	end_label = _make_label(0.5, -80.0, HORIZONTAL_ALIGNMENT_CENTER, 40)
	end_label.visible = false
	details_label = _make_label(0.5, 60.0, HORIZONTAL_ALIGNMENT_CENTER, 22)
	details_label.offset_bottom = 340.0
	details_label.visible = false
	alert_label = _make_label(0.0, 70.0, HORIZONTAL_ALIGNMENT_CENTER, 30)
	alert_label.modulate = Color(1.0, 0.3, 0.25)
	alert_label.visible = false
	status_label = _make_label(1.0, -90.0, HORIZONTAL_ALIGNMENT_CENTER, 22)
	status_label.modulate = Color(1.0, 0.85, 0.3)
	hint_label = _make_label(0.5, 110.0, HORIZONTAL_ALIGNMENT_CENTER, 20)
	hint_label.modulate = Color(0.6, 1.0, 0.7)
	flash_label = _make_label(0.0, 130.0, HORIZONTAL_ALIGNMENT_CENTER, 30)
	flash_label.offset_bottom = 230.0
	flash_label.visible = false
	role_label = _make_label(1.0, -150.0, HORIZONTAL_ALIGNMENT_LEFT, 17)
	role_label.offset_bottom = -60.0
	role_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	role_label.modulate = Color(1.0, 0.85, 0.3)


## alarm : vrai quand l'alarme sonne (le temps est alors celui avant la police),
## faux quand tout est calme (le temps est alors celui avant l'aube).
func set_timer(alarm: bool, seconds_left: float) -> void:
	var s := maxi(0, int(ceil(seconds_left)))
	if alarm:
		timer_label.text = "ALARME ! Police dans %d:%02d" % [s / 60, s % 60]
		timer_label.modulate = Color(1, 0.35, 0.3)
	else:
		timer_label.text = "Tout est calme · le jour se lève dans %d:%02d" % [s / 60, s % 60]
		timer_label.modulate = Color(0.8, 0.85, 1.0)


func set_hint(text: String) -> void:
	hint_label.text = text


## Grande annonce qui reste quelques secondes, puis s'efface.
func flash(text: String, color: Color, duration := 3.5) -> void:
	flash_label.text = text
	flash_label.modulate = color
	flash_label.visible = true
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_interval(duration)
	_flash_tween.tween_property(flash_label, "modulate:a", 0.0, 1.0)


## hint : « Appuie sur F pour partir », « Attends tes coéquipiers… », ou rien.
## bag_count, bag_value : les petits objets rangés dans le sac du joueur.
func set_secured(amount: int, hint := "", bag_count := 0, bag_value := 0, objective := 0) -> void:
	secured_label.text = "Dans la camionnette : %d $" % amount
	if objective > 0:
		secured_label.text += " / %d $" % objective
	if bag_count > 0:
		secured_label.text += "\nDans ton sac : %d/%d objets (%d $)" % [bag_count, Tuning.BAG_CAPACITY, bag_value]
	if hint != "":
		secured_label.text += "\n" + hint


func set_role(text: String) -> void:
	role_label.text = text
	role_label.modulate = Color(1.0, 0.45, 0.85) if text.begins_with("TU ES LA BALANCE") else Color(1.0, 0.85, 0.3)


func set_status(text: String) -> void:
	status_label.text = text


func set_aimed(target: Object) -> void:
	if target != null and target.has_method("describe"):
		aim_label.text = str(target.call("describe"))
	else:
		aim_label.text = ""


## text : le message d'alerte (un garde t'a repéré…), ou "" pour le cacher.
func set_alert(text: String) -> void:
	alert_label.text = text
	alert_label.visible = text != ""


## details : le détail du butin emporté et de l'argent perdu (une ligne par élément).
## again : comment rejouer (en multijoueur, seul l'hôte relance la partie).
func show_end(success: bool, amount: int, reason := "", details := "", again := "Entrée : rejouer") -> void:
	aim_label.text = ""
	end_label.visible = true
	if success:
		end_label.text = "EXTRACTION RÉUSSIE\nButin : %d $" % amount
		end_label.modulate = Color(0.5, 1.0, 0.5)
	elif reason == "guard":
		end_label.text = "TOUT LE MONDE S'EST FAIT ATTRAPER\nTout le butin est perdu" if Net.is_online() \
			else "ATTRAPÉ PAR UN GARDE\nTout le butin est perdu"
		end_label.modulate = Color(1.0, 0.4, 0.4)
	else:
		end_label.text = "ARRÊTÉ PAR LA POLICE\nTout le butin est perdu"
		end_label.modulate = Color(1.0, 0.4, 0.4)
	details_label.visible = true
	details_label.text = details + ("\n\n" if details != "" else "") + again + " · Échap : menu"


func _make_label(anchor_y: float, offset_y: float, align: HorizontalAlignment, size: int) -> Label:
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
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(label)
	return label
