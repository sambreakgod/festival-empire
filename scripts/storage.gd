extends RefCounted

const VERSION = 1
const STANDARD = "user://company.save"
const SANDBOX = "user://sandbox.save"


static func save(game, path: String) -> bool:
	if game.show.live:
		return false
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_var(
		{
			"schema": VERSION,
			"company": game.company_id,
			"festival": game.site.id,
			"buildings": game.site.buildings.values(),
			"next_id": game.site.next_id,
			"entries": game.ledger.entries,
			"cash": game.ledger.cash,
			"sandbox": game.ledger.unlimited,
			"event": game.show.id,
			"slots": game.show.slots,
			"ticket": game.show.ticket
		}
	)
	file.flush()
	var ok = file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(path + ".tmp", path) == OK


# Deserialize into a separate game. Never mutate the current session on failure.
static func restore(path: String):
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return null
	var state = file.get_var(false)
	if not state is Dictionary or state.get("schema") != VERSION:
		return null
	var g = preload("game.gd").new()
	if state.get("company") != g.company_id or state.get("festival") != g.site.id:
		return null
	if not state.get("sandbox") is bool or not state.get("event") is int or state.event < 1:
		return null
	if not state.get("buildings") is Array or not state.get("entries") is Array:
		return null
	g.ledger.unlimited = state.sandbox
	g.show.id = state.event
	for e in state.entries:
		if not e is Dictionary or not e.get("event") is int or not e.get("amount") is int:
			return null
		if e.get("category") not in ["tickets", "food", "build", "artists"]:
			return null
		if not g.ledger.post(e.event, e.category, e.amount):
			return null
	if g.ledger.cash != state.get("cash"):
		return null
	for b in state.buildings:
		if not b is Dictionary or not g.catalog.buildings.has(b.get("kind")):
			return null
		if not b.get("id") is int or b.id < g.site.next_id or not b.get("pos") is Vector2i:
			return null
		if not b.get("turn") is int or b.turn < 0 or b.turn > 3:
			return null
		var item = g.item(b.kind, b.pos, b.turn)
		item.id = b.id
		if not g.site.fits(item):
			return null
		g.site.insert(item)
	if not state.get("next_id") is int or state.next_id < g.site.next_id:
		return null
	g.site.next_id = state.next_id
	if (
		not state.get("ticket") is int
		or state.ticket < g.show.MIN_PRICE
		or state.ticket > g.show.MAX_PRICE
	):
		return null
	g.show.ticket = state.ticket
	if not state.get("slots") is Array or state.slots.size() != g.show.slots.size():
		return null
	for i in state.slots.size():
		var act = state.slots[i]
		if act != "" and (not g.catalog.artists.has(act) or g.show.slots.has(act)):
			return null
		g.show.slots[i] = act
	return g
