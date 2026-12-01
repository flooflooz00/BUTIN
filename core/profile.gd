extends Node
## Le profil du joueur (autoload « Profil ») : son magot et l'équipement acheté à la planque.
## Sauvegardé sur cet ordinateur (plus tard : Steam Cloud, voir le GDD).

## Le catalogue de la planque, dans l'ordre d'affichage.
## id : identifiant (utilisé dans le code) ; prix en $ ; desc : ce que ça change.
const CATALOG := [
	{"id": "chaussures", "name": "Chaussures silencieuses", "price": 1500,
		"desc": "Tes pas font beaucoup moins de bruit (même en courant)."},
	{"id": "pince", "name": "Pince coupante", "price": 1000,
		"desc": "Tu coupes l'alarme et tu libères un coéquipier deux fois plus vite."},
	{"id": "sangles", "name": "Sangles", "price": 2000,
		"desc": "Les objets que tu portes s'abîment deux fois moins."},
	{"id": "diable", "name": "Diable", "price": 2500,
		"desc": "Tu traînes les objets lourds bien plus vite (piano, coffre-fort…)."},
	{"id": "camionnette", "name": "Camionnette plus grande", "price": 4000,
		"desc": "Une zone de chargement plus large, pour toute l'équipe."},
]

const DEFAULT_PATH := "user://profil.cfg"

## Le magot, en $.
var money := 0
## Les identifiants de l'équipement acheté.
var owned: Array = []
var _path := DEFAULT_PATH


func _ready() -> void:
	load_profile()


## Change de fichier de sauvegarde (les tests utilisent un profil à part).
func use_path(path: String) -> void:
	_path = path
	load_profile()


func load_profile() -> void:
	money = 0
	owned = []
	var file := ConfigFile.new()
	if file.load(_path) == OK:
		money = int(file.get_value("planque", "magot", 0))
		owned = Array(file.get_value("planque", "equipement", []))


func save() -> void:
	var file := ConfigFile.new()
	file.set_value("planque", "magot", money)
	file.set_value("planque", "equipement", owned)
	file.save(_path)


func has(id: String) -> bool:
	return id in owned


static func item(id: String) -> Dictionary:
	for entry in CATALOG:
		if entry["id"] == id:
			return entry
	return {}


## Achète un équipement. Renvoie faux s'il est déjà acheté ou trop cher.
func buy(id: String) -> bool:
	var entry := item(id)
	if entry.is_empty() or has(id) or money < int(entry["price"]):
		return false
	money -= int(entry["price"])
	owned.append(id)
	save()
	return true


func add_money(amount: int) -> void:
	money += maxi(amount, 0)
	save()
