extends RefCounted

const DIRECTIONS = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
var id := "clover"
var size := Vector2i(22, 14)
var buildings := {}
var occupied := {}
var next_id := 1
var graph := AStar2D.new()
var stops := {}
var spawn := Vector2i.ZERO


func footprint(item: Dictionary) -> Rect2i:
	var dims = item.size
	if item.turn % 2:
		dims = Vector2i(dims.y, dims.x)
	return Rect2i(item.pos, dims)


func cells(rect: Rect2i) -> Array:
	var result = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			result.append(Vector2i(x, y))
	return result


func fits(item: Dictionary) -> bool:
	var rect = footprint(item)
	if not Rect2i(Vector2i.ZERO, size).encloses(rect):
		return false
	for p in cells(rect):
		if occupied.has(p):
			return false
	return true


func insert(item: Dictionary):
	buildings[item.id] = item
	for p in cells(footprint(item)):
		occupied[p] = item.id
	next_id = maxi(next_id, item.id + 1)


func remove(item: Dictionary):
	for p in cells(footprint(item)):
		occupied.erase(p)
	buildings.erase(item.id)


func point(p: Vector2i) -> int:
	return p.y * size.x + p.x


func adjacent(item: Dictionary) -> Array:
	var result = []
	for p in cells(footprint(item)):
		for d in DIRECTIONS:
			var neighbor = p + d
			if occupied.has(neighbor) and buildings[occupied[neighbor]].kind == "path":
				result.append(neighbor)
	return result


# Freeze the path graph at opening. Pick a gate component with a reachable
# stage, preferring the one with the most connected service positions.
func connect_paths() -> bool:
	graph.clear()
	stops.clear()
	var gates = []
	for b in buildings.values():
		if b.kind == "path":
			graph.add_point(point(b.pos), b.pos)
		if b.kind == "entrance":
			gates.append_array(adjacent(b))
	for b in buildings.values():
		if b.kind == "path":
			for n in adjacent(b):
				graph.connect_points(point(b.pos), point(n))
	var seen = {}
	var best = -1
	for gate in gates:
		if seen.has(gate):
			continue
		var frontier = [gate]
		var component = {}
		while not frontier.is_empty():
			var p = frontier.pop_back()
			if component.has(p):
				continue
			component[p] = true
			seen[p] = true
			frontier.append_array(adjacent(buildings[occupied[p]]))
		var options = {"stage": [], "water": [], "food": [], "toilet": []}
		var count = 0
		for b in buildings.values():
			if options.has(b.kind):
				for n in adjacent(b):
					if component.has(n):
						options[b.kind].append(n)
						count += 1
		if not options.stage.is_empty() and count > best:
			spawn = gate
			stops = options
			best = count
	return best >= 0


func route(from: Vector2i, to: Vector2i) -> PackedVector2Array:
	return graph.get_point_path(point(from), point(to))
