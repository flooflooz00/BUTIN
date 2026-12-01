extends RefCounted
## Le style d'interface de BUTIN : jaune et noir, gros contours façon bande dessinée,
## ombres franches, et bandes « attention chantier » jaunes et noires.
##
## Le thème est posé sur le premier Control de chaque menu (theme = StyleUi.theme()) :
## tous les boutons, curseurs, champs de texte et panneaux en dessous le prennent.
## (Un thème ne traverse pas les CanvasLayer : il faut le poser dans chaque menu.)

const JAUNE := Color(1.0, 0.72, 0.0)
const JAUNE_CLAIR := Color(1.0, 0.86, 0.3)
const JAUNE_FONCE := Color(0.85, 0.52, 0.0)
const NOIR := Color(0.04, 0.04, 0.05)
const BLANC := Color(0.97, 0.96, 0.92)
const GRIS := Color(0.45, 0.45, 0.48)

static var _theme: Theme
static var _stripes: ImageTexture


## Le thème BUTIN (fabriqué une seule fois).
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	# Police : celle de Godot, épaissie pour un look plus « gros feutre ».
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.7
	t.default_font = font
	t.default_font_size = 20

	# --- Boutons : plaque jaune, bord noir épais, ombre noire décalée ---
	t.set_stylebox("normal", "Button", _plate(JAUNE))
	t.set_stylebox("hover", "Button", _plate(JAUNE_CLAIR))
	t.set_stylebox("pressed", "Button", _plate(JAUNE_FONCE, true))
	t.set_stylebox("disabled", "Button", _plate(GRIS))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, "Button", NOIR)
	t.set_color("font_disabled_color", "Button", Color(0.2, 0.2, 0.22))

	# --- Textes : blancs, contour noir ---
	t.set_color("font_color", "Label", BLANC)
	t.set_color("font_outline_color", "Label", NOIR)
	t.set_constant("outline_size", "Label", 6)

	# --- Champs de texte : fond noir, bord jaune ---
	var field := _box(NOIR, JAUNE, 3, 6)
	field.content_margin_left = 12
	field.content_margin_right = 12
	field.content_margin_top = 6
	field.content_margin_bottom = 6
	t.set_stylebox("normal", "LineEdit", field)
	var field_focus := field.duplicate() as StyleBoxFlat
	field_focus.border_color = JAUNE_CLAIR
	field_focus.set_border_width_all(4)
	t.set_stylebox("focus", "LineEdit", field_focus)
	t.set_color("font_color", "LineEdit", BLANC)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.6, 0.6, 0.6))
	t.set_color("caret_color", "LineEdit", JAUNE)

	# --- Curseurs : une rainure noire bordée de jaune, remplie de jaune ---
	var groove := _box(NOIR, JAUNE, 2, 8)
	groove.content_margin_top = 5
	groove.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", groove)
	var fill := _box(JAUNE, JAUNE, 0, 8)
	fill.content_margin_top = 5
	fill.content_margin_bottom = 5
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _knob(false))
	t.set_icon("grabber_highlight", "HSlider", _knob(true))

	# --- Cases à cocher ---
	t.set_color("font_color", "CheckBox", BLANC)
	t.set_color("font_hover_color", "CheckBox", JAUNE_CLAIR)
	t.set_color("font_pressed_color", "CheckBox", BLANC)
	t.set_color("font_outline_color", "CheckBox", NOIR)
	t.set_constant("outline_size", "CheckBox", 5)
	t.set_icon("checked", "CheckBox", _check_icon(true))
	t.set_icon("unchecked", "CheckBox", _check_icon(false))
	# (Sans fond : sinon elles prendraient la plaque jaune des boutons.)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	t.set_color("font_hover_pressed_color", "CheckBox", JAUNE_CLAIR)
	t.set_color("font_focus_color", "CheckBox", BLANC)

	# --- Panneaux : fond presque noir, cadre jaune, ombre ---
	var panel := _box(Color(0.07, 0.07, 0.09, 0.96), JAUNE, 4, 10)
	panel.shadow_color = Color(0, 0, 0, 0.6)
	panel.shadow_size = 1
	panel.shadow_offset = Vector2(8, 8)
	panel.set_content_margin_all(22)
	t.set_stylebox("panel", "PanelContainer", panel)

	# --- Barre de défilement (crédits) ---
	t.set_stylebox("scroll", "VScrollBar", _box(NOIR, JAUNE, 2, 6))
	t.set_stylebox("grabber", "VScrollBar", _box(JAUNE, NOIR, 2, 6))
	t.set_stylebox("grabber_highlight", "VScrollBar", _box(JAUNE_CLAIR, NOIR, 2, 6))
	t.set_stylebox("grabber_pressed", "VScrollBar", _box(JAUNE_FONCE, NOIR, 2, 6))

	# --- Bulles d'aide ---
	t.set_stylebox("panel", "TooltipPanel", _box(NOIR, JAUNE, 2, 6))
	t.set_color("font_color", "TooltipLabel", BLANC)
	_theme = t
	return t


## La plaque d'un bouton. pressed : enfoncée (l'ombre disparaît, le texte descend).
static func _plate(color: Color, pressed := false) -> StyleBoxFlat:
	var box := _box(color, NOIR, 4, 8)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 6 + (3 if pressed else 0)
	box.content_margin_bottom = 6 - (3 if pressed else 0)
	box.shadow_color = NOIR
	box.shadow_size = 0 if pressed else 1
	box.shadow_offset = Vector2(5, 5)
	box.skew = Vector2(0.06, 0.0) # Légèrement penché : ça bouge, c'est un casse !
	return box


static func _box(bg: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	return box


## La poignée d'un curseur : un rond jaune cerclé de noir (dessiné pixel par pixel).
static func _knob(highlight: bool) -> ImageTexture:
	var size := 26
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size, size) / 2.0 - Vector2(0.5, 0.5)
	for y in size:
		for x in size:
			var dist := Vector2(x, y).distance_to(center)
			if dist <= 12.5:
				img.set_pixel(x, y, NOIR if dist > 9.0 else (JAUNE_CLAIR if highlight else JAUNE))
	return ImageTexture.create_from_image(img)


## La case à cocher : un carré noir bordé de jaune, avec une coche jaune.
static func _check_icon(checked: bool) -> ImageTexture:
	var size := 26
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(JAUNE)
	img.fill_rect(Rect2i(3, 3, size - 6, size - 6), NOIR)
	if checked:
		# Une coche épaisse en deux traits.
		for i in 6:
			img.fill_rect(Rect2i(6 + i, 12 + i, 3, 3), JAUNE)
		for i in 10:
			img.fill_rect(Rect2i(11 + i, 17 - i, 3, 3), JAUNE)
	return ImageTexture.create_from_image(img)


## Bandes diagonales jaunes et noires (« attention chantier »), à répéter en mosaïque.
static func stripes_texture() -> ImageTexture:
	if _stripes:
		return _stripes
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			img.set_pixel(x, y, JAUNE if (x + y) % size < size / 2 else NOIR)
	_stripes = ImageTexture.create_from_image(img)
	return _stripes


## Une bande « chantier » horizontale, prête à poser en haut ou en bas d'un écran.
static func stripes_bar(height: float) -> TextureRect:
	var bar := TextureRect.new()
	bar.texture = stripes_texture()
	bar.stretch_mode = TextureRect.STRETCH_TILE
	bar.custom_minimum_size = Vector2(0, height)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


## Le titre « BUTIN » : grosses lettres jaunes, contour noir épais.
static func title_label(size: int) -> Label:
	var label := Label.new()
	label.text = "BUTIN"
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", JAUNE)
	label.add_theme_color_override("font_outline_color", NOIR)
	label.add_theme_constant_override("outline_size", int(size * 0.22))
	label.add_theme_color_override("font_shadow_color", NOIR)
	label.add_theme_constant_override("shadow_offset_x", int(size * 0.07))
	label.add_theme_constant_override("shadow_offset_y", int(size * 0.07))
	return label


## Petits sons et petit mouvement quand la souris passe sur un bouton ou clique dessus.
static func juice(button: BaseButton) -> void:
	button.mouse_entered.connect(func() -> void:
		Sfx.play_ui("ui/tick", -8.0)
		button.pivot_offset = button.size / 2.0
		button.create_tween().tween_property(button, "scale", Vector2(1.04, 1.04), 0.08))
	button.mouse_exited.connect(func() -> void:
		button.create_tween().tween_property(button, "scale", Vector2.ONE, 0.08))
	button.pressed.connect(func() -> void: Sfx.play_ui("ui/click", -4.0))
