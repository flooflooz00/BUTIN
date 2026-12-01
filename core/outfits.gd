extends RefCounted
## Les tenues des braqueurs : la couleur de la salopette et celle de la cagoule.
## Certaines couleurs se débloquent avec les casses réussis (la progression se voit).
## Le choix est sauvegardé dans le profil (Profil.outfit) et envoyé aux autres joueurs.

const SALOPETTES := [
	{"name": "Jaune BUTIN", "color": Color(1.0, 0.68, 0.0), "unlock": 0},
	{"name": "Rouge pompier", "color": Color(0.78, 0.16, 0.12), "unlock": 0},
	{"name": "Bleu de travail", "color": Color(0.12, 0.3, 0.72), "unlock": 0},
	{"name": "Vert sapin", "color": Color(0.1, 0.45, 0.25), "unlock": 1},
	{"name": "Violet", "color": Color(0.45, 0.2, 0.7), "unlock": 2},
	{"name": "Orange chantier", "color": Color(0.98, 0.45, 0.05), "unlock": 3},
	{"name": "Rose bonbon", "color": Color(0.95, 0.45, 0.7), "unlock": 5},
	{"name": "Blanc", "color": Color(0.92, 0.92, 0.9), "unlock": 8},
	{"name": "Noir de nuit", "color": Color(0.08, 0.08, 0.1), "unlock": 12},
	{"name": "Or", "color": Color(1.0, 0.8, 0.25), "unlock": 20},
]

const CAGOULES := [
	{"name": "Noire", "color": Color(0.03, 0.03, 0.035), "unlock": 0},
	{"name": "Bleu nuit", "color": Color(0.08, 0.11, 0.3), "unlock": 0},
	{"name": "Rouge", "color": Color(0.6, 0.08, 0.08), "unlock": 0},
	{"name": "Verte", "color": Color(0.1, 0.35, 0.15), "unlock": 1},
	{"name": "Rose", "color": Color(0.9, 0.4, 0.65), "unlock": 3},
	{"name": "Blanche", "color": Color(0.9, 0.9, 0.88), "unlock": 5},
	{"name": "Jaune", "color": Color(1.0, 0.75, 0.1), "unlock": 8},
	{"name": "Dorée", "color": Color(1.0, 0.8, 0.25), "unlock": 15},
]


## La couleur de salopette numéro index (la première si le numéro n'existe pas).
static func salopette(index: int) -> Color:
	return SALOPETTES[index if index >= 0 and index < SALOPETTES.size() else 0]["color"]


static func cagoule(index: int) -> Color:
	return CAGOULES[index if index >= 0 and index < CAGOULES.size() else 0]["color"]


## Vrai si la couleur est débloquée avec ce nombre de casses réussis.
static func unlocked(entry: Dictionary, heists_won: int) -> bool:
	return heists_won >= int(entry["unlock"])
