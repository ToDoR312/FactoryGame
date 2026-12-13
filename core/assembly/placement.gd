class_name Placement extends RefCounted
## Un composant posé sur une grille.

var id: int
var def: ComponentDef
## Case d'origine (coin haut-gauche de l'empreinte).
var pos: Vector2i
var layer: int


func _init(p_id: int, p_def: ComponentDef, p_pos: Vector2i) -> void:
	id = p_id
	def = p_def
	pos = p_pos
	layer = p_def.layer


## Toutes les cases couvertes par l'empreinte.
func cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for dy in def.size.y:
		for dx in def.size.x:
			result.append(pos + Vector2i(dx, dy))
	return result


func covers(cell: Vector2i) -> bool:
	return cell.x >= pos.x and cell.y >= pos.y \
		and cell.x < pos.x + def.size.x and cell.y < pos.y + def.size.y
