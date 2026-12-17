extends RefCounted

signal changed
signal finished(report: Dictionary)

const Show = preload("show.gd")
const Crowd = preload("crowd.gd")
const STEP = 1.0 / 30
var company_id := "company_1"
var catalog = preload("catalog.gd").new()
var ledger = preload("ledger.gd").new()
var site = preload("site.gd").new()
var show = Show.new()
var crowd = Crowd.new()
var accumulator := 0.0


func item(kind: String, p: Vector2i, turn: int) -> Dictionary:
	var spec = catalog.buildings[kind]
	return {
		"id": site.next_id,
		"kind": kind,
		"pos": p,
		"turn": turn,
		"size": Vector2i(spec.w, spec.h),
		"cost": spec.cost
	}


func build(kind: String, p: Vector2i, turn := 0) -> String:
	if show.live or not catalog.buildings.has(kind) or turn < 0 or turn > 3:
		return "Can't build now."
	var b = item(kind, p, turn)
	if not site.fits(b):
		return "Choose clear ground inside the fence."
	if not ledger.post(show.id, "build", -b.cost):
		return "Not enough cash. Sell a structure first."
	site.insert(b)
	changed.emit()
	return ""


func sell(p: Vector2i) -> String:
	if show.live or not site.occupied.has(p):
		return "Select a structure to sell."
	var b = site.buildings[site.occupied[p]]
	site.remove(b)
	ledger.post(show.id, "build", b.cost)
	changed.emit()
	return ""


func starter():
	for y in range(5, 12):
		build("path", Vector2i(10, y))
	for x in range(5, 17):
		if x != 10:
			build("path", Vector2i(x, 8))
	for x in range(8, 13):
		if x != 10:
			build("path", Vector2i(x, 5))
			build("path", Vector2i(x, 6))
	build("entrance", Vector2i(10, 12))
	build("stage", Vector2i(9, 3))
	build("food", Vector2i(5, 7))
	build("water", Vector2i(15, 7))
	build("toilet", Vector2i(16, 7))
	build("bin", Vector2i(7, 7))
	build("generator", Vector2i(13, 4))
	build("camping", Vector2i(4, 4))
	build("camping", Vector2i(6, 4))
	build("camping", Vector2i(16, 3))


func open(seed_value := 1234) -> String:
	if show.live:
		return "Already live."
	if show.slots.count("") == show.slots.size():
		return "Book an artist in Lineup first."
	if not site.connect_paths():
		return "Link the entrance and stage with paths."
	if show.ticket < Show.MIN_PRICE or show.ticket > Show.MAX_PRICE:
		return "Invalid ticket price."
	crowd = Crowd.new()
	crowd.rng.seed = seed_value + show.id
	accumulator = 0
	show.live = true
	crowd.admit(show, site, ledger)
	changed.emit()
	return ""


func advance(dt: float):
	if not show.live:
		return
	var second = int(show.elapsed)
	accumulator += dt
	while accumulator >= STEP:
		accumulator -= STEP
		show.elapsed += STEP
		crowd.step(STEP, show, site, ledger)
		if show.elapsed >= Show.SLOT_SECONDS * show.slots.size() - 0.00001:
			close()
			return
	if second != int(show.elapsed):
		changed.emit()


func close():
	if not show.live:
		return
	show.live = false
	var report = ledger.totals(show.id)
	report.guests = show.admitted
	report.visits = crowd.visits.duplicate()
	report.id = show.id
	var previous = show
	show = Show.new()
	show.id = previous.id + 1
	show.ticket = previous.ticket
	crowd = Crowd.new()
	changed.emit()
	finished.emit(report)
