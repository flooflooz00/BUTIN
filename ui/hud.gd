extends CanvasLayer
## Interface en partie : chrono, butin sécurisé, objet visé, écran de fin.

var timer_label: Label
var secured_label: Label
var aim_label: Label
var end_label: Label
var alert_label: Label
var details_label: Label


func _ready() -> void:
	timer_label = _make_label(0.0, 16.0, HORIZONTAL_ALIGNMENT_LEFT, 28)
	secured_label = _make_label(0.0, 16.0, HORIZONTAL_ALIGNMENT_RIGHT, 24)
	var crosshair := _make_label(0.5, -14.0, HORIZONTAL_ALIGNMENT_CENTER, 20)
	crosshair.text = "+"
	aim_label = _make_label(0.5, 30.0, HORIZONTAL_ALIGNMENT_CENTER, 20)
	var help := _make_label(1.0, -40.0, HORIZONTAL_ALIGNMENT_CENTER, 15)
	help.text = "ZQSD : bouger · Maj : courir · Ctrl : se baisser · Clic gauche maintenu : porter · Clic droit : lancer · F dans la zone verte : partir · Échap : menu"
	end_label = _make_label(0.5, -80.0, HORIZONTAL_ALIGNMENT_CENTER, 40)
	end_label.visible = false
	details_label = _make_label(0.5, 60.0, HORIZONTAL_ALIGNMENT_CENTER, 22)
	details_label.offset_bottom = 340.0
	details_label.visible = false
	alert_label = _make_label(0.0, 70.0, HORIZONTAL_ALIGNMENT_CENTER, 30)
	alert_label.text = "UN GARDE T'A REPÉRÉ — FUIS !"
	alert_label.modulate = Color(1.0, 0.3, 0.25)
	alert_label.visible = false


func set_timer(seconds_left: float) -> void:
	var s := maxi(0, int(ceil(seconds_left)))
	timer_label.text = "Police dans %d:%02d" % [s / 60, s % 60]
	timer_label.modulate = Color(1, 0.35, 0.3) if s <= 60 else Color.WHITE


func set_secured(amount: int, player_in_zone: bool) -> void:
	secured_label.text = "Dans la camionnette : %d $" % amount
	if player_in_zone:
		secured_label.text += "\nAppuie sur F pour partir"


func set_aimed(target: Object) -> void:
	if target != null and target.has_method("describe"):
		aim_label.text = str(target.call("describe"))
	else:
		aim_label.text = ""


func set_alert(chased: bool) -> void:
	alert_label.visible = chased


## details : le détail du butin emporté et de l'argent perdu (une ligne par élément).
func show_end(success: bool, amount: int, reason := "", details := "") -> void:
	aim_label.text = ""
	end_label.visible = true
	if success:
		end_label.text = "EXTRACTION RÉUSSIE\nButin : %d $" % amount
		end_label.modulate = Color(0.5, 1.0, 0.5)
	elif reason == "guard":
		end_label.text = "ATTRAPÉ PAR UN GARDE\nTout le butin est perdu"
		end_label.modulate = Color(1.0, 0.4, 0.4)
	else:
		end_label.text = "ARRÊTÉ PAR LA POLICE\nTout le butin est perdu"
		end_label.modulate = Color(1.0, 0.4, 0.4)
	details_label.visible = true
	details_label.text = details + ("\n\n" if details != "" else "") + "Entrée : rejouer · Échap : menu"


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
