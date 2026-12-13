class_name ComponentDef extends Resource
## Définition d'un composant élémentaire (donnée pure, éditable dans l'inspecteur).
## Les 6 composants du MVP sont 6 fichiers .tres de ce même type.

@export var id: StringName
@export var display_name: String = ""
## Empreinte en cases.
@export var size: Vector2i = Vector2i.ONE
## Couche de pose : 0 = fond, 1 = capot.
@export var layer: int = 0
@export var cost: float = 0.0
@export var ports: Array[PortDef] = []

@export_group("Effets physiques")
## Énergie consommée (W). Il faut une liaison ENERGY entrante.
@export var power_draw: float = 0.0
## Chaleur produite (répartie sur l'empreinte).
@export var heat_output: float = 0.0
## Chaleur retirée sur l'empreinte et les cases adjacentes (dissipateur).
@export var cooling: float = 0.0
## Chaleur retirée sur toute la grille (capot ventilé).
@export var global_cooling: float = 0.0
## Calcul produit (CPU).
@export var compute: float = 0.0
## Multiplie le calcul des CPU reliés par une liaison DATA (RAM).
@export var compute_multiplier: float = 1.0

@export_group("Affichage")
## Couleur du placeholder géométrique.
@export var color: Color = Color.WHITE


## Capacité totale fournie sur un type de flux (somme des ports de sortie).
func supply(flow: Enums.FlowType) -> float:
	var total := 0.0
	for p in ports:
		if p.is_output and p.flow == flow:
			total += p.capacity
	return total


func has_port(flow: Enums.FlowType, is_output: bool) -> bool:
	for p in ports:
		if p.flow == flow and p.is_output == is_output:
			return true
	return false
