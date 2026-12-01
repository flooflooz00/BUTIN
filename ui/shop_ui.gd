extends "res://ui/overlay.gd"
## L'établi de la planque : on y achète l'équipement avec son magot.

## Un équipement vient d'être acheté (la planque met ses étagères à jour).
signal bought

var _money: Label
var _rows: VBoxContainer


func open(player: Node) -> void:
	open_for(player, "L'ÉTABLI")
	_money = label("", 22, Color(1.0, 0.85, 0.3))
	box.add_child(_money)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 8)
	box.add_child(_rows)
	box.add_child(label("L'équipement sert à chaque casse (en multijoueur, celui de chacun compte).", 14, Color(0.75, 0.78, 0.9)))
	box.add_child(button("Fermer (Échap)", close))
	_refresh()


func _refresh() -> void:
	_money.text = "Ton magot : %d $" % Profil.money
	for child in _rows.get_children():
		child.queue_free()
	for entry in Profil.CATALOG:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var text := label("%s\n%s" % [entry["name"], entry["desc"]], 15, Color(0.9, 0.9, 0.95), HORIZONTAL_ALIGNMENT_LEFT)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var id: String = entry["id"]
		var b := button("", func() -> void:
			if Profil.buy(id):
				Sfx.play_ui("ui/confirmation", -4.0)
				bought.emit()
				_refresh(), 160.0)
		if Profil.has(id):
			b.text = "Acheté ✓"
			b.disabled = true
		else:
			b.text = "%d $" % int(entry["price"])
			b.disabled = Profil.money < int(entry["price"])
		row.add_child(b)
		_rows.add_child(row)
