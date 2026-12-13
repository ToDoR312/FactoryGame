class_name AssemblyGrid extends RefCounted
## Données d'une grille d'assemblage (sous-ensemble ou produit final).
## Aucune dépendance à l'affichage : la vue s'abonne au signal `changed`.

signal changed

var size: Vector2i
var layer_count: int
var links: Array[Link] = []

var _cells: Array = []  # [layer][y][x] -> Placement ou null
var _placements: Dictionary = {}  # id -> Placement
var _next_id: int = 1


func _init(p_size: Vector2i, p_layer_count: int = 1) -> void:
	size = p_size
	layer_count = p_layer_count
	for l in layer_count:
		var layer: Array = []
		for y in size.y:
			var row: Array = []
			row.resize(size.x)  # rempli de null
			layer.append(row)
		_cells.append(layer)


# --- Lecture -----------------------------------------------------------------

func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


func get_placement(id: int) -> Placement:
	return _placements.get(id)


func get_placements() -> Array[Placement]:
	var result: Array[Placement] = []
	for p in _placements.values():
		result.append(p)
	return result


func get_at(cell: Vector2i, layer: int) -> Placement:
	if layer < 0 or layer >= layer_count or not in_bounds(cell):
		return null
	return _cells[layer][cell.y][cell.x]


## Une case est verrouillée si une pièce est posée au-dessus, sur une couche supérieure.
## L'assemblage s'effectue de l'intérieur vers l'extérieur.
func is_cell_locked(cell: Vector2i, layer: int) -> bool:
	for l in range(layer + 1, layer_count):
		if get_at(cell, l) != null:
			return true
	return false


# --- Pose / retrait ----------------------------------------------------------

## Renvoie "" si la pose est possible, sinon la raison du refus.
func placement_error(def: ComponentDef, pos: Vector2i) -> String:
	if def.layer < 0 or def.layer >= layer_count:
		return "Cette grille n'a pas de couche %d" % def.layer
	for dy in def.size.y:
		for dx in def.size.x:
			var cell := pos + Vector2i(dx, dy)
			if not in_bounds(cell):
				return "Hors de la grille"
			if get_at(cell, def.layer) != null:
				return "Case occupée"
			if is_cell_locked(cell, def.layer):
				return "Case verrouillée par une couche supérieure"
	return ""


func can_place(def: ComponentDef, pos: Vector2i) -> bool:
	return placement_error(def, pos) == ""


## Pose un composant sur la couche définie par son ComponentDef.
## Renvoie le Placement, ou null si la pose est refusée.
func place(def: ComponentDef, pos: Vector2i) -> Placement:
	if not can_place(def, pos):
		return null
	var p := Placement.new(_next_id, def, pos)
	_next_id += 1
	_placements[p.id] = p
	for cell in p.cells():
		_cells[p.layer][cell.y][cell.x] = p
	changed.emit()
	return p


## Retire un composant (et ses liaisons). Refusé si une pièce posée au-dessus verrouille l'accès.
func remove(id: int) -> bool:
	var p := get_placement(id)
	if p == null:
		return false
	for cell in p.cells():
		if is_cell_locked(cell, p.layer):
			return false
	for cell in p.cells():
		_cells[p.layer][cell.y][cell.x] = null
	_placements.erase(id)
	links = links.filter(func(l: Link) -> bool: return l.from_id != id and l.to_id != id)
	changed.emit()
	return true


# --- Liaisons ----------------------------------------------------------------

## Renvoie "" si la liaison est valide, sinon la raison du refus.
func link_error(from_id: int, to_id: int, flow: Enums.FlowType) -> String:
	var a := get_placement(from_id)
	var b := get_placement(to_id)
	if a == null or b == null:
		return "Composant introuvable"
	if from_id == to_id:
		return "Un composant ne peut pas se relier à lui-même"
	if not a.def.has_port(flow, true):
		return "%s n'a pas de port de sortie de ce type" % a.def.display_name
	if not b.def.has_port(flow, false):
		return "%s n'a pas de port d'entrée de ce type" % b.def.display_name
	for l in links:
		if l.from_id == from_id and l.to_id == to_id and l.flow == flow:
			return "Liaison déjà existante"
	return ""


## Crée une liaison de la sortie de `from_id` vers l'entrée de `to_id`.
## Sans `path`, la longueur est la distance de Manhattan entre les origines.
func add_link(from_id: int, to_id: int, flow: Enums.FlowType, path: Array[Vector2i] = []) -> Link:
	if link_error(from_id, to_id, flow) != "":
		return null
	var l := Link.new()
	l.flow = flow
	l.from_id = from_id
	l.to_id = to_id
	l.path = path
	if path.is_empty():
		var a := get_placement(from_id)
		var b := get_placement(to_id)
		var d := (a.pos - b.pos).abs()
		l.length = maxi(1, d.x + d.y)
	else:
		l.length = path.size()
	links.append(l)
	changed.emit()
	return l


func remove_link(l: Link) -> void:
	links.erase(l)
	changed.emit()
