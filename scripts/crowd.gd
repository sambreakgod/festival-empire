extends RefCounted

const MEAL = 800
const SPEED = 2.2
const GROWTH = {"food": 3.0, "water": 4.0, "toilet": 2.5}
var people := []
var visits := {"stage": 0, "food": 0, "water": 0, "toilet": 0}
var rng := RandomNumberGenerator.new()


func admit(show, site, ledger):
	while show.admitted < show.LIMIT and show.admitted <= show.elapsed * 6:
		var needs = {}
		for key in GROWTH:
			needs[key] = rng.randf_range(0, 65)
		people.append(
			{
				"id": show.admitted,
				"pos": Vector2(site.spawn),
				"needs": needs,
				"offset": Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.3, 0.3)),
				"route": PackedVector2Array(),
				"index": 0,
				"target": "",
				"stay": 0.0
			}
		)
		show.admitted += 1
		ledger.post(show.id, "tickets", show.ticket)


func choose(person, site):
	var target = "stage"
	var threshold = 65.0
	for key in person.needs:
		if person.needs[key] > threshold and not site.stops[key].is_empty():
			target = key
			threshold = person.needs[key]
	var options = site.stops[target]
	var destination = options[rng.randi_range(0, options.size() - 1)]
	person.route = site.route(Vector2i(person.pos), destination)
	person.index = 0
	person.target = target


func step(dt: float, show, site, ledger):
	admit(show, site, ledger)
	for person in people:
		for key in person.needs:
			person.needs[key] = minf(100, person.needs[key] + dt * GROWTH[key])
		if person.stay > 0:
			person.stay -= dt
			continue
		if person.target == "":
			choose(person, site)
		if person.index < person.route.size():
			var next = person.route[person.index]
			person.pos = person.pos.move_toward(next, dt * SPEED)
			if person.pos == next:
				person.index += 1
			continue
		var kind = person.target
		visits[kind] += 1
		if kind == "food":
			ledger.post(show.id, "food", MEAL)
		if kind != "stage":
			person.needs[kind] = 0.0
		person.stay = rng.randf_range(3, 8) if kind == "stage" else 1.5
		person.target = ""
