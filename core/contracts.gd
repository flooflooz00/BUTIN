extends RefCounted
## Les contrats : les casses qu'on peut choisir au tableau de la planque.
##
## Chaque contrat a sa carte (un script de niveau construit par code), sa difficulté
## (en étoiles), son prix d'entrée (0 = gratuit, sinon payé par l'hôte à chaque casse),
## sa fourchette d'objectif, et ses délais (calme avant l'aube, police après l'alarme).

const LIST := [
	{
		"id": "bijouterie", "name": "La bijouterie du centre-ville", "stars": 1, "fee": 0,
		"level": "res://levels/bijouterie.gd", "objective": [2000, 4000], "quiet": 360.0, "police": 240.0,
		"desc": "Petite boutique, un seul gardien de nuit. Des vitrines pleines de bijoux à fracturer.",
	},
	{
		"id": "villa", "name": "La villa du notaire", "stars": 2, "fee": 0,
		"level": "res://levels/villa_greybox.gd", "objective": [4000, 9000], "quiet": 480.0, "police": 180.0,
		"desc": "Deux étages, trois gardes et un chien. Le piano à queue vaut une fortune.",
	},
	{
		"id": "musee", "name": "Le musée municipal", "stars": 3, "fee": 3000,
		"level": "res://levels/musee.gd", "objective": [8000, 15000], "quiet": 420.0, "police": 150.0,
		"desc": "Caméras, lasers, quatre gardes. La statue de 300 kg se porte à quatre.",
	},
	{
		"id": "entrepot", "name": "L'entrepôt du port", "stars": 4, "fee": 5000,
		"level": "res://levels/entrepot.gd", "objective": [15000, 22000], "quiet": 540.0, "police": 150.0,
		"desc": "Quatre gardes et un chien. Grue et chariot élévateur : le conteneur de montres est tout en haut de la pile.",
	},
	{
		"id": "yacht", "name": "Le yacht", "stars": 5, "fee": 8000,
		"level": "res://levels/yacht.gd", "objective": [16000, 22000], "quiet": 480.0, "police": 120.0,
		"desc": "Le bateau tangue et tout glisse. L'aquarium et son poisson rare pèsent 180 kg… et c'est du verre.",
	},
]

const DEFAULT_ID := "villa"


static func find(id: String) -> Dictionary:
	for c in LIST:
		if c["id"] == id:
			return c
	return LIST[1]


## Vrai si la carte du contrat existe déjà (les autres sont « bientôt disponibles »).
static func available(contract: Dictionary) -> bool:
	return ResourceLoader.exists(contract["level"])


static func stars_text(contract: Dictionary) -> String:
	return "★".repeat(contract["stars"]) + "☆".repeat(maxi(0, 5 - int(contract["stars"])))


static func fee_text(contract: Dictionary) -> String:
	return "Gratuit" if int(contract["fee"]) == 0 else "Entrée : %d $" % int(contract["fee"])
