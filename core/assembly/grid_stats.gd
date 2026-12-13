class_name GridStats extends RefCounted
## Résultat de l'évaluation statique d'une grille (bilan physique continu).

var power_supplied: float = 0.0
var power_used: float = 0.0
var compute: float = 0.0
var cost: float = 0.0
var max_temperature: float = 0.0
## Températures par case : heat_map[y][x] en °C. Sert à la vue Thermique.
var heat_map: Array = []
## Erreurs bloquantes (port non alimenté, dépassement de capacité...).
var errors: Array[String] = []


func is_valid() -> bool:
	return errors.is_empty()


func summary() -> String:
	var lines: Array[String] = []
	lines.append("  Énergie  : %.1f W utilisés / %.1f W fournis" % [power_used, power_supplied])
	lines.append("  Calcul   : %.1f" % compute)
	lines.append("  Temp max : %.1f °C" % max_temperature)
	lines.append("  Coût     : %.0f $" % cost)
	if errors.is_empty():
		lines.append("  Erreurs  : aucune")
	else:
		for e in errors:
			lines.append("  ERREUR   : " + e)
	return "\n".join(lines)
