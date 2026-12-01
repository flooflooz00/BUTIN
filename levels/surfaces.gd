extends RefCounted
## Les matières des murs et des sols (briques, parquet, carrelage, moquette, béton…).
##
## Chaque matière est une petite image en niveaux de gris, calculée par le jeu au lancement
## (pas de fichier à dessiner : contenu 100 % original), multipliée par la couleur du bloc.
## Elle est posée en « triplanaire » : projetée sur le bloc selon sa position dans le monde,
## elle se répète proprement quelle que soit la taille du bloc. Une carte choisit la matière
## de chaque couleur dans son dictionnaire surface_patterns (voir level_base.gd).

const SIZE := 128

static var _albedo := {}
static var _normal := {}


## Pose la matière pattern sur mat. tile : taille (m) d'une répétition de l'image.
static func apply(mat: StandardMaterial3D, pattern: String, tile: float) -> void:
	if not _albedo.has(pattern):
		_build(pattern)
	mat.albedo_texture = _albedo[pattern]
	mat.normal_enabled = true
	mat.normal_texture = _normal[pattern]
	mat.normal_scale = 0.7
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE / tile
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


static func _build(pattern: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(pattern) # Toujours la même image pour une même matière.
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.06
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var height := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	match pattern:
		"brick":
			_bricks(img, height, rng, noise, 4, 2, 3, 0.55)
		"stone":
			_bricks(img, height, rng, noise, 2, 2, 3, 0.6)
		"pavers":
			_bricks(img, height, rng, noise, 4, 4, 2, 0.6)
		"tiles":
			_tiles(img, height, rng, noise, 4, 2)
		"big_tiles":
			_tiles(img, height, rng, noise, 2, 3)
		"planks":
			_planks(img, height, rng, noise)
		"wallpaper":
			_wallpaper(img, height, noise)
		"shingles":
			_shingles(img, height, rng, noise)
		"carpet":
			_noise_fill(img, height, noise, 0.82, 1.0, 0.25)
		"grass":
			noise.frequency = 0.12
			_noise_fill(img, height, noise, 0.7, 1.0, 0.6)
			_speckles(img, rng, 900, 0.6, 1.0)
		"asphalt":
			noise.frequency = 0.1
			_noise_fill(img, height, noise, 0.8, 1.0, 0.3)
			_speckles(img, rng, 700, 0.6, 1.25)
		"concrete":
			noise.frequency = 0.03
			_noise_fill(img, height, noise, 0.86, 1.0, 0.2)
			_speckles(img, rng, 250, 0.75, 1.0)
		"metal":
			_metal(img, height, noise)
		_: # "plaster" : un enduit presque lisse
			noise.frequency = 0.04
			_noise_fill(img, height, noise, 0.93, 1.0, 0.12)
	img.generate_mipmaps()
	_albedo[pattern] = ImageTexture.create_from_image(img)
	height.bump_map_to_normal_map(2.0)
	height.generate_mipmaps()
	_normal[pattern] = ImageTexture.create_from_image(height)


static func _grey(v: float) -> Color:
	v = clampf(v, 0.0, 1.0)
	return Color(v, v, v)


## Briques ou pierres : rows rangées, cols par rangée, joints de joint px, décalées d'une demi.
static func _bricks(img: Image, height: Image, rng: RandomNumberGenerator, noise: FastNoiseLite,
		rows: int, cols: int, joint: int, joint_value: float) -> void:
	var row_h := SIZE / rows
	var col_w := SIZE / cols
	var shades := []
	for i in rows * cols:
		shades.append(rng.randf_range(0.8, 1.0))
	for y in SIZE:
		var row := y / row_h
		var shift := (col_w / 2) if row % 2 == 1 else 0
		for x in SIZE:
			var xs := (x + shift) % SIZE
			var col := xs / col_w
			var in_joint := (y % row_h) < joint or (xs % col_w) < joint
			var grain := noise.get_noise_2d(x * 2.0, y * 2.0) * 0.08
			if in_joint:
				img.set_pixel(x, y, _grey(joint_value + grain))
				height.set_pixel(x, y, _grey(0.0))
			else:
				img.set_pixel(x, y, _grey(shades[row * cols + col] + grain))
				height.set_pixel(x, y, _grey(0.8 + grain))


## Carreaux : count par côté, joints de joint px.
static func _tiles(img: Image, height: Image, rng: RandomNumberGenerator, noise: FastNoiseLite, count: int, joint: int) -> void:
	var step := SIZE / count
	var shades := []
	for i in count * count:
		shades.append(rng.randf_range(0.9, 1.0))
	for y in SIZE:
		for x in SIZE:
			var in_joint := (x % step) < joint or (y % step) < joint
			var shine := noise.get_noise_2d(x, y) * 0.03
			if in_joint:
				img.set_pixel(x, y, _grey(0.62))
				height.set_pixel(x, y, _grey(0.0))
			else:
				img.set_pixel(x, y, _grey(shades[(y / step) * count + x / step] + shine))
				height.set_pixel(x, y, _grey(0.9))


## Parquet : des lames (dans le sens x), chacune un peu plus claire ou foncée, avec le fil du bois.
static func _planks(img: Image, height: Image, rng: RandomNumberGenerator, noise: FastNoiseLite) -> void:
	var lanes := 4
	var lane_h := SIZE / lanes
	var shades := []
	var cuts := []
	for i in lanes:
		shades.append(rng.randf_range(0.78, 1.0))
		cuts.append(rng.randi_range(0, SIZE - 1))
	for y in SIZE:
		var lane := y / lane_h
		for x in SIZE:
			var seam := (y % lane_h) < 2 or absi(x - cuts[lane]) < 2
			# Le fil du bois : des veines allongées dans le sens de la lame.
			var grain := sin(y * 1.7 + noise.get_noise_2d(x * 0.3, y * 3.0) * 6.0) * 0.06
			if seam:
				img.set_pixel(x, y, _grey(0.45))
				height.set_pixel(x, y, _grey(0.0))
			else:
				img.set_pixel(x, y, _grey(shades[lane] + grain))
				height.set_pixel(x, y, _grey(0.85 + grain))


## Papier peint : des rayures verticales et une rangée de petits motifs.
static func _wallpaper(img: Image, height: Image, noise: FastNoiseLite) -> void:
	for y in SIZE:
		for x in SIZE:
			var stripe := 1.0 if (x / 8) % 2 == 0 else 0.9
			var motif := Vector2((x % 32) - 16, (y % 32) - 16).length() < 3.0 and (x / 16) % 2 == 1
			var v := (0.82 if motif else stripe) + noise.get_noise_2d(x, y) * 0.02
			img.set_pixel(x, y, _grey(v))
			height.set_pixel(x, y, _grey(0.5))


## Tuiles de toit : des rangées qui se chevauchent, plus sombres en bas de chaque tuile.
static func _shingles(img: Image, height: Image, rng: RandomNumberGenerator, noise: FastNoiseLite) -> void:
	var row_h := SIZE / 8
	var col_w := SIZE / 4
	for y in SIZE:
		var row := y / row_h
		var shift := (col_w / 2) if row % 2 == 1 else 0
		var t := float(y % row_h) / row_h
		for x in SIZE:
			var gap := ((x + shift) % col_w) < 2
			var v := 1.0 - t * 0.25 + noise.get_noise_2d(x, y) * 0.05
			if gap or t > 0.9:
				v = 0.5
			img.set_pixel(x, y, _grey(v))
			height.set_pixel(x, y, _grey(t if not gap else 0.0))


## Tôle ondulée (rideaux, conteneurs) : des ondulations verticales.
static func _metal(img: Image, height: Image, noise: FastNoiseLite) -> void:
	for y in SIZE:
		for x in SIZE:
			var wave := 0.5 + 0.5 * sin(x * TAU / 16.0)
			img.set_pixel(x, y, _grey(0.82 + wave * 0.16 + noise.get_noise_2d(x, y) * 0.03))
			height.set_pixel(x, y, _grey(wave))


## Un bruit doux entre low et high (béton, moquette, herbe…).
static func _noise_fill(img: Image, height: Image, noise: FastNoiseLite, low: float, high: float, relief: float) -> void:
	for y in SIZE:
		for x in SIZE:
			# Bruit qui se raccorde sur les bords (l'image se répète sans couture visible).
			var n := _tileable(noise, x, y)
			img.set_pixel(x, y, _grey(lerpf(low, high, n)))
			height.set_pixel(x, y, _grey(n * relief))


static func _tileable(noise: FastNoiseLite, x: int, y: int) -> float:
	var u := float(x) / SIZE
	var v := float(y) / SIZE
	var a := noise.get_noise_2d(x, y)
	var b := noise.get_noise_2d(x - SIZE, y)
	var c := noise.get_noise_2d(x, y - SIZE)
	var d := noise.get_noise_2d(x - SIZE, y - SIZE)
	var n := lerpf(lerpf(a, b, u), lerpf(c, d, u), v)
	return clampf(n * 0.5 + 0.5, 0.0, 1.0)


## Petits points clairs ou foncés semés au hasard (gravillons, brins d'herbe…).
static func _speckles(img: Image, rng: RandomNumberGenerator, count: int, low: float, high: float) -> void:
	for i in count:
		var x := rng.randi_range(0, SIZE - 1)
		var y := rng.randi_range(0, SIZE - 1)
		var c := img.get_pixel(x, y)
		img.set_pixel(x, y, _grey(c.r * rng.randf_range(low, high)))
