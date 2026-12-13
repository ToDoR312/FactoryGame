class_name Link extends RefCounted
## Une liaison (piste) entre deux composants posés : de la sortie de `from_id`
## vers l'entrée de `to_id`.

var flow: Enums.FlowType
var from_id: int
var to_id: int
## Nombre de segments parcourus. Chaque segment ajoute des pertes
## (chute de tension, latence). Sans tracé explicite : distance de Manhattan.
var length: int = 1
## Tracé exact sur la grille (optionnel, rempli plus tard par l'outil de routage).
var path: Array[Vector2i] = []
