class_name ContractDef extends Resource
## Cahier des charges d'un contrat.

@export var title: String = ""
@export var quantity: int = 10
@export var min_compute: float = 50.0
@export var max_temperature: float = 80.0
@export var max_unit_cost: float = 200.0
## Catalogue de pièces disponibles pour ce contrat.
@export var available_components: Array[ComponentDef] = []


## Compare les stats d'une grille aux seuils. Renvoie la liste des échecs
## (vide = conforme).
func check(stats: GridStats) -> Array[String]:
	var failures: Array[String] = []
	if not stats.errors.is_empty():
		failures.append("Erreurs bloquantes dans le plan (%d)" % stats.errors.size())
	if stats.compute < min_compute:
		failures.append("Calcul %.1f < %.1f" % [stats.compute, min_compute])
	if stats.max_temperature > max_temperature:
		failures.append("Température %.1f °C > %.1f °C" % [stats.max_temperature, max_temperature])
	if stats.cost > max_unit_cost:
		failures.append("Coût %.0f $ > %.0f $" % [stats.cost, max_unit_cost])
	return failures
