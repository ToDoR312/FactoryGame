class_name PortDef extends Resource
## Un port typé d'un composant : type de flux + capacité maximale.
## Une liaison n'est valide que si les ports sont compatibles
## (même flux, une sortie vers une entrée).

@export var flow: Enums.FlowType = Enums.FlowType.ENERGY
@export var is_output: bool = false
## Énergie en W, données en Gbps...
@export var capacity: float = 0.0
## Côté du composant (utile pour l'affichage plus tard).
@export var side: Enums.Direction = Enums.Direction.WEST
