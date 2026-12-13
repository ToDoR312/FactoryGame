class_name StaticSimulator extends RefCounted
## Simulateur statique : fonction pure `evaluate(grid) -> GridStats`.
## Calcule le bilan énergétique, le calcul, la chaleur par case et le coût.
## Tous les coefficients sont ici, faciles à équilibrer.

const AMBIENT_TEMP := 25.0
## Part de la chaleur d'une case voisine qui "déborde" sur la case (îlot de chaleur).
const NEIGHBOR_DIFFUSION := 0.25
## Perte d'énergie par segment de piste (2 %).
const ENERGY_LOSS_PER_UNIT := 0.02
## Perte d'efficacité d'une liaison de données par segment (latence, 5 %).
const DATA_LOSS_PER_UNIT := 0.05
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


static func evaluate(grid: AssemblyGrid) -> GridStats:
	var s := GridStats.new()
	var placements := grid.get_placements()
	for p in placements:
		s.cost += p.def.cost
	var powered := _evaluate_power(grid, placements, s)
	_evaluate_compute(grid, placements, powered, s)
	_evaluate_thermal(grid, placements, s)
	return s


## Bilan énergétique. Renvoie l'ensemble des consommateurs alimentés (id -> true).
static func _evaluate_power(grid: AssemblyGrid, placements: Array[Placement], s: GridStats) -> Dictionary:
	var load_by_source: Dictionary = {}  # id source -> W demandés
	var powered: Dictionary = {}
	for l in grid.links:
		if l.flow != Enums.FlowType.ENERGY:
			continue
		var source := grid.get_placement(l.from_id)
		var consumer := grid.get_placement(l.to_id)
		var draw := consumer.def.power_draw * (1.0 + ENERGY_LOSS_PER_UNIT * l.length)
		var current: float = load_by_source.get(source.id, 0.0)
		load_by_source[source.id] = current + draw
		powered[consumer.id] = true

	for p in placements:
		s.power_supplied += p.def.supply(Enums.FlowType.ENERGY)
		if p.def.power_draw > 0.0 and not powered.has(p.id):
			s.errors.append("%s en %s n'est pas alimenté" % [p.def.display_name, str(p.pos)])

	for id in load_by_source:
		var source: Placement = grid.get_placement(id)
		var demand: float = load_by_source[id]
		var capacity := source.def.supply(Enums.FlowType.ENERGY)
		s.power_used += demand
		if demand > capacity:
			s.errors.append("%s en %s : demande %.0f W > capacité %.0f W"
				% [source.def.display_name, str(source.pos), demand, capacity])
	return powered


## Calcul : chaque CPU alimenté produit `compute`, multiplié par les RAM
## reliées en DATA (atténuées par la longueur de la liaison).
static func _evaluate_compute(grid: AssemblyGrid, placements: Array[Placement], powered: Dictionary, s: GridStats) -> void:
	for p in placements:
		if p.def.compute <= 0.0:
			continue
		if p.def.power_draw > 0.0 and not powered.has(p.id):
			continue  # CPU éteint
		var mult := 1.0
		for l in grid.links:
			if l.flow != Enums.FlowType.DATA or l.to_id != p.id:
				continue
			var src := grid.get_placement(l.from_id)
			var m := src.def.compute_multiplier
			if is_equal_approx(m, 1.0):
				continue
			if src.def.power_draw > 0.0 and not powered.has(src.id):
				continue  # RAM non alimentée : aucun effet
			var quality := maxf(0.0, 1.0 - DATA_LOSS_PER_UNIT * l.length)
			mult *= 1.0 + (m - 1.0) * quality
		s.compute += p.def.compute * mult


## Chaleur : production répartie sur l'empreinte, refroidissement local des
## dissipateurs (empreinte + cases adjacentes), diffusion vers les voisines
## (effet d'îlot de chaleur), puis refroidissement global (capot).
static func _evaluate_thermal(grid: AssemblyGrid, placements: Array[Placement], s: GridStats) -> void:
	var w := grid.size.x
	var h := grid.size.y
	var heat: Array = []
	for y in h:
		var row: Array = []
		row.resize(w)
		row.fill(0.0)
		heat.append(row)

	# 1. Chaleur brute
	for p in placements:
		if p.def.heat_output <= 0.0:
			continue
		var cells := p.cells()
		var per_cell := p.def.heat_output / cells.size()
		for c in cells:
			heat[c.y][c.x] += per_cell

	# 2. Refroidissement local
	for p in placements:
		if p.def.cooling <= 0.0:
			continue
		var zone: Dictionary = {}
		for c in p.cells():
			zone[c] = true
			for d in DIRS:
				zone[c + d] = true
		for c in zone:
			if grid.in_bounds(c):
				heat[c.y][c.x] = maxf(0.0, heat[c.y][c.x] - p.def.cooling)

	# 3. Refroidissement global
	var global_cooling := 0.0
	for p in placements:
		global_cooling += p.def.global_cooling

	# 4. Diffusion + température finale
	for y in h:
		var out_row: Array = []
		for x in w:
			var total: float = heat[y][x]
			for d in DIRS:
				var n := Vector2i(x, y) + d
				if grid.in_bounds(n):
					total += NEIGHBOR_DIFFUSION * float(heat[n.y][n.x])
			var temp := AMBIENT_TEMP + maxf(0.0, total - global_cooling)
			out_row.append(temp)
			s.max_temperature = maxf(s.max_temperature, temp)
		s.heat_map.append(out_row)
