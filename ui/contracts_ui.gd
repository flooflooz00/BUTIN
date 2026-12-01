extends "res://ui/overlay.gd"
## Le tableau des contrats : on y choisit le prochain casse.
## Seul l'hôte (ou le joueur seul) choisit ; les autres voient le choix.

const Contracts := preload("res://core/contracts.gd")

var _rows: VBoxContainer


func open(player: Node) -> void:
	open_for(player, "LE TABLEAU DES CONTRATS")
	var who := "Choisis le prochain casse." if Net.is_host() else "C'est l'hôte qui choisit le prochain casse."
	box.add_child(label(who, 18, Color(0.85, 0.85, 0.95)))
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 10)
	box.add_child(_rows)
	box.add_child(button("Fermer (Échap)", close))
	_refresh()
	Net.contract_changed.connect(_refresh)


func _refresh() -> void:
	for child in _rows.get_children():
		child.queue_free()
	for c in Contracts.LIST:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var can_play := Contracts.available(c)
		var chosen: bool = c["id"] == Net.contract_id
		var title := "%s   %s" % [c["name"], Contracts.stars_text(c)]
		var info := "%s · objectif %d à %d $ · police %d min %02d après l'alarme\n%s" % [
			Contracts.fee_text(c), c["objective"][0], c["objective"][1],
			int(c["police"]) / 60, int(c["police"]) % 60, c["desc"]]
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var color := Color(1.0, 0.85, 0.3) if chosen else (Color.WHITE if can_play else Color(0.55, 0.55, 0.6))
		text.add_child(label(title, 21, color, HORIZONTAL_ALIGNMENT_LEFT))
		text.add_child(label(info, 14, Color(0.8, 0.82, 0.9) if can_play else Color(0.5, 0.5, 0.55), HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(text)
		var id: String = c["id"]
		var b := button("", func() -> void: Net.set_contract(id), 170.0)
		if not can_play:
			b.text = "Bientôt"
			b.disabled = true
		elif chosen:
			b.text = "Choisi ✓"
			b.disabled = true
		else:
			b.text = "Choisir"
			b.disabled = not Net.is_host()
		row.add_child(b)
		_rows.add_child(row)
