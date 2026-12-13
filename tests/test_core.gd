extends Node
## Test console du core (sans aucun affichage).
## Dans l'éditeur : ouvre tests/test_core.tscn et lance la scène (F6), puis regarde
## le panneau "Sortie". En ligne de commande :
##   godot --headless res://tests/test_core.tscn

const CPU: ComponentDef = preload("res://data/components/socket_cpu.tres")
const RAM: ComponentDef = preload("res://data/components/slot_ram.tres")
const VRM: ComponentDef = preload("res://data/components/regulateur_vrm.tres")
const HEATSINK: ComponentDef = preload("res://data/components/dissipateur.tres")
const CONN: ComponentDef = preload("res://data/components/connecteur_externe.tres")
const CAP: ComponentDef = preload("res://data/components/capot_ventile.tres")
const CONTRACT: ContractDef = preload("res://data/contracts/contrat_pc_01.tres")

var _failures := 0


func _ready() -> void:
	print("=== Contrat : %s ===" % CONTRACT.title)
	_test_good_board()
	_test_no_heatsink()
	_test_unpowered_cpu()
	_test_power_overload()
	_test_layers_lock()
	_test_cap_cooling()
	_test_link_validation()
	print("")
	if _failures == 0:
		print("TOUS LES TESTS PASSENT")
	else:
		print("%d ÉCHEC(S)" % _failures)
	if DisplayServer.get_name() == "headless":
		get_tree().quit(1 if _failures > 0 else 0)


# --- Construction d'une carte mère type --------------------------------------

## VRM(0,1) -> CPU(1,1) <- RAM(2,1), CPU -> Connecteur(3,1), dissipateur (1,0) en option.
func _populate_board(g: AssemblyGrid, with_heatsink: bool, with_power: bool = true) -> void:
	var vrm := g.place(VRM, Vector2i(0, 1))
	var cpu := g.place(CPU, Vector2i(1, 1))
	var ram := g.place(RAM, Vector2i(2, 1))
	var conn := g.place(CONN, Vector2i(3, 1))
	if with_heatsink:
		g.place(HEATSINK, Vector2i(1, 0))
	if with_power:
		g.add_link(vrm.id, cpu.id, Enums.FlowType.ENERGY)
		g.add_link(vrm.id, ram.id, Enums.FlowType.ENERGY)
	g.add_link(ram.id, cpu.id, Enums.FlowType.DATA)
	g.add_link(cpu.id, conn.id, Enums.FlowType.DATA)


# --- Tests -------------------------------------------------------------------

func _test_good_board() -> void:
	print("\n[1] Carte mère correcte (avec dissipateur)")
	var g := AssemblyGrid.new(Vector2i(4, 4), 1)
	_populate_board(g, true)
	var s := StaticSimulator.evaluate(g)
	print(s.summary())
	_check(s.is_valid(), "aucune erreur bloquante")
	_check(_near(s.compute, 59.0), "calcul = 59 (40 x 1.475)")
	_check(_near(s.cost, 160.0), "coût = 160 $")
	_check(_near(s.power_used, 71.6), "énergie utilisée = 71.6 W")
	_check(s.max_temperature <= 80.0, "température <= 80 °C")
	var failures := CONTRACT.check(s)
	_check(failures.is_empty(), "contrat respecté")


func _test_no_heatsink() -> void:
	print("\n[2] Même carte sans dissipateur")
	var g := AssemblyGrid.new(Vector2i(4, 4), 1)
	_populate_board(g, false)
	var s := StaticSimulator.evaluate(g)
	print(s.summary())
	_check(s.max_temperature > 80.0, "température > 80 °C")
	var failures := CONTRACT.check(s)
	print("  Échecs contrat : ", failures)
	_check(failures.size() == 1, "le contrat échoue uniquement sur la température")


func _test_unpowered_cpu() -> void:
	print("\n[3] CPU non alimenté")
	var g := AssemblyGrid.new(Vector2i(4, 4), 1)
	_populate_board(g, true, false)
	var s := StaticSimulator.evaluate(g)
	print(s.summary())
	_check(not s.is_valid(), "erreurs bloquantes détectées")
	_check(_near(s.compute, 0.0), "calcul = 0")


func _test_power_overload() -> void:
	print("\n[4] Dépassement de capacité du VRM (3 CPU)")
	var g := AssemblyGrid.new(Vector2i(4, 4), 1)
	var vrm := g.place(VRM, Vector2i(0, 0))
	for x in range(1, 4):
		var cpu := g.place(CPU, Vector2i(x, 0))
		g.add_link(vrm.id, cpu.id, Enums.FlowType.ENERGY)
	var s := StaticSimulator.evaluate(g)
	print(s.summary())
	_check(not s.is_valid(), "dépassement signalé")


func _test_layers_lock() -> void:
	print("\n[5] Couches : le capot verrouille l'intérieur")
	var g := AssemblyGrid.new(Vector2i(6, 6), 2)
	var inner := g.place(HEATSINK, Vector2i(2, 2))
	_check(inner != null, "pose sur le fond avant le capot")
	var cap := g.place(CAP, Vector2i(0, 0))
	_check(cap != null, "pose du capot")
	_check(not g.can_place(HEATSINK, Vector2i(3, 3)), "pose sous le capot refusée")
	print("  Raison : ", g.placement_error(HEATSINK, Vector2i(3, 3)))
	_check(not g.remove(inner.id), "retrait sous le capot refusé")
	_check(g.remove(cap.id), "retrait du capot")
	_check(g.remove(inner.id), "retrait de l'intérieur une fois le capot retiré")


func _test_cap_cooling() -> void:
	print("\n[6] Le capot ventilé refroidit toute la grille")
	var open := AssemblyGrid.new(Vector2i(6, 6), 2)
	_populate_board(open, true)
	var closed := AssemblyGrid.new(Vector2i(6, 6), 2)
	_populate_board(closed, true)
	closed.place(CAP, Vector2i(0, 0))
	var t_open := StaticSimulator.evaluate(open).max_temperature
	var t_closed := StaticSimulator.evaluate(closed).max_temperature
	print("  Sans capot : %.2f °C | avec capot : %.2f °C" % [t_open, t_closed])
	_check(_near(t_open - t_closed, 10.0), "écart de 10 °C")


func _test_link_validation() -> void:
	print("\n[7] Validation des liaisons (ports)")
	var g := AssemblyGrid.new(Vector2i(4, 4), 1)
	var vrm := g.place(VRM, Vector2i(0, 0))
	var cpu := g.place(CPU, Vector2i(1, 0))
	var ram := g.place(RAM, Vector2i(2, 0))
	_check(g.add_link(vrm.id, cpu.id, Enums.FlowType.ENERGY) != null, "VRM -> CPU (énergie) valide")
	_check(g.add_link(vrm.id, cpu.id, Enums.FlowType.ENERGY) == null, "doublon refusé")
	_check(g.add_link(cpu.id, vrm.id, Enums.FlowType.ENERGY) == null, "CPU -> VRM refusé (pas de sortie énergie)")
	_check(g.add_link(vrm.id, ram.id, Enums.FlowType.DATA) == null, "VRM -> RAM en données refusé")
	_check(g.add_link(ram.id, cpu.id, Enums.FlowType.DATA) != null, "RAM -> CPU (données) valide")


# --- Utilitaires ---------------------------------------------------------------

func _near(a: float, b: float, tolerance: float = 0.1) -> bool:
	return absf(a - b) <= tolerance


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  OK     ", label)
	else:
		print("  ÉCHEC  ", label)
		_failures += 1
