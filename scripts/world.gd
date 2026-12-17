extends Control

signal cleared
signal feedback(message: String)
const TILE = 32
var game
var art = {}
var tool = ""
var turn = 0
var zoom = 1.25
var focus = Vector2(11, 7)
var demo = false
var time = 0.0
var painting = false
var last = Vector2i(-100, -100)
var hover = Vector2i(-1, -1)
var dragging = false


func setup(model, showcase := false):
	game = model
	demo = showcase
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for key in game.catalog.buildings:
		art[key] = load("res://assets/%s.png" % key)
	for pair in [["grass", 5], ["tree", 3], ["fan", 12]]:
		for i in pair[1]:
			var key = pair[0] + str(i + int(pair[0] == "grass"))
			art[key] = load("res://assets/%s.png" % key)
	if demo:
		zoom = 3.25
		focus = Vector2(8.5, 5.65)
	mouse_exited.connect(
		func():
			hover = Vector2i(-1, -1)
			painting = false
			queue_redraw()
	)
	game.changed.connect(queue_redraw)


func origin() -> Vector2:
	return (size * 0.5 - focus * TILE * zoom).round()


func tile_at(pos: Vector2) -> Vector2i:
	return Vector2i(((pos - origin()) / (zoom * TILE)).floor())


func select(kind):
	tool = kind
	turn = 0
	painting = false
	queue_redraw()


func rotate_tool():
	if not tool in ["", "sell", "path"]:
		turn = (turn + 1) % 4
		queue_redraw()


func change_zoom(delta, anchor):
	var before = (anchor - origin()) / (TILE * zoom)
	zoom = clampf(zoom + delta, 0.75, 3)
	focus = before - (anchor - size * 0.5) / (zoom * TILE)
	constrain()


func constrain():
	focus = focus.clamp(Vector2.ZERO, Vector2(game.site.size))
	hover = tile_at(get_local_mouse_position())
	queue_redraw()


func _gui_input(event):
	if demo:
		return
	if event is InputEventMouseButton:
		hover = tile_at(event.position)
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = event.pressed
		if event.button_index == MOUSE_BUTTON_LEFT:
			painting = event.pressed and tool in ["path", "sell"]
			if event.pressed and not game.show.live:
				apply(hover)
		if event.pressed:
			match event.button_index:
				MOUSE_BUTTON_WHEEL_UP:
					change_zoom(0.25, event.position)
				MOUSE_BUTTON_WHEEL_DOWN:
					change_zoom(-0.25, event.position)
				MOUSE_BUTTON_RIGHT:
					if tool != "":
						select("")
						cleared.emit()
						feedback.emit("Choose a build tool.")
	if event is InputEventMouseMotion:
		if dragging:
			focus -= event.relative / (TILE * zoom)
			constrain()
		hover = tile_at(event.position)
		if painting and last != hover:
			# Fill skipped cells even on fast diagonal drags.
			while last != hover:
				var d = hover - last
				apply(
					(
						last
						+ (
							Vector2i(signi(d.x), 0)
							if absi(d.x) >= absi(d.y)
							else Vector2i(0, signi(d.y))
						)
					)
				)
		queue_redraw()


func apply(cell):
	last = cell
	if tool == "" or game.show.live:
		return
	var error = game.sell(cell) if tool == "sell" else game.build(tool, cell, turn)
	if error:
		feedback.emit(error)
	else:
		feedback.emit(
			"Sold for full cost." if tool == "sell" else game.catalog.buildings[tool].hint
		)
	queue_redraw()


func _process(dt):
	time += dt
	if demo or game.show.live:
		queue_redraw()
	if demo:
		return
	var dir = Vector2(
		int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W))
	)
	if dir != Vector2.ZERO:
		focus += dir.normalized() * dt * 11 / zoom
		constrain()


func _draw():
	var base = origin()
	draw_set_transform(base, 0, Vector2.ONE * zoom)
	var extent = game.site.size
	var start = tile_at(Vector2.ZERO) - Vector2i(2, 2)
	var end = tile_at(size) + Vector2i(2, 3)
	for y in range(start.y, end.y):
		for x in range(start.x, end.x):
			var pos = Vector2(x, y) * TILE
			var cell = Vector2i(x, y)
			var n = hash(cell)
			var outside = not Rect2i(Vector2i.ZERO, extent).has_point(cell)
			draw_texture(
				art["grass" + str(n % 5 + 1)], pos, Color("98b78c") if outside else Color.WHITE
			)
			if outside and n % 4 != 0 and y != extent.y:
				draw_texture(art["tree" + str(n % 3)], pos - Vector2(6, 22))
			elif not outside and not game.show.live:
				draw_rect(
					Rect2(pos, Vector2.ONE * TILE),
					Color("33453655" if tool else "33453622"),
					false,
					1
				)
	# The two strings are scenery outside the playable footprint.
	for edge in [0, extent.y]:
		for x in range(extent.x):
			var y = edge * TILE + (-10 if edge == 0 else 7)
			var start_x = x * TILE
			draw_line(Vector2(start_x, y), Vector2(start_x + 32, y), Color("513752"), 1)
			for j in 3:
				var v = Vector2(start_x + 4 + j * 10, y)
				var tint = [Color("ff6961"), Color("ffde79"), Color("47d7bb")][(x + j) % 3]
				draw_colored_polygon(
					PackedVector2Array([v, v + Vector2(6, 0), v + Vector2(3, 6)]), tint
				)
	var bounds = Rect2(Vector2.ZERO, Vector2(extent) * TILE)
	draw_rect(bounds, Color("814953"), false, 4)
	draw_rect(bounds, Color("ffdf91"), false, 2)
	for x in range(extent.x + 1):
		for y in [0, extent.y]:
			draw_rect(Rect2(x * TILE - 2, y * TILE - 3, 5, 6), Color("854d47"))
			draw_rect(Rect2(x * TILE - 2, y * TILE - 4, 5, 3), Color("ffe69f"))
	for b in game.site.buildings.values():
		if b.kind == "path":
			draw_texture(art.path, Vector2(b.pos) * TILE)
	for b in game.site.buildings.values():
		if b.kind != "path":
			structure(b, false)
	var fans = game.crowd.people.duplicate()
	fans.sort_custom(func(a, b): return a.pos.y + a.offset.y < b.pos.y + b.offset.y)
	for fan in fans:
		var pos = ((fan.pos + fan.offset + Vector2(0.5, 0.5)) * TILE).round()
		var bounce = 2 if sin(time * 14 + fan.id) > 0 else 0
		draw_rect(Rect2(pos - Vector2(6, 2), Vector2(12, 4)), Color("50243c55"))
		draw_texture(art["fan" + str(fan.id % 12)], pos - Vector2(6, 17 + bounce))
	if tool != "" and Rect2i(Vector2i.ZERO, extent).has_point(hover) and not game.show.live:
		var rect = Rect2i(hover, Vector2i.ONE)
		var valid = false
		if tool == "sell":
			if game.site.occupied.has(hover):
				rect = game.site.footprint(game.site.buildings[game.site.occupied[hover]])
		else:
			var ghost = game.item(tool, hover, turn)
			structure(ghost, true)
			rect = game.site.footprint(ghost)
			valid = game.site.fits(ghost) and game.ledger.can_spend(ghost.cost)
		var outline = Rect2(Vector2(rect.position) * TILE, Vector2(rect.size) * TILE)
		draw_rect(outline, Color("76ffe344") if valid else Color("fa485488"))
		draw_rect(outline, Color.WHITE if valid else Color("a0263f"), false, 2)
		if not valid:
			draw_line(outline.position, outline.end, Color.WHITE, 2)
			draw_line(
				outline.position + Vector2(outline.size.x, 0),
				outline.position + Vector2(0, outline.size.y),
				Color.WHITE,
				2
			)


func structure(b, ghost):
	var rect = game.site.footprint(b)
	var center = Vector2(rect.position) * TILE + Vector2(rect.size) * TILE / 2
	var offset = -Vector2(b.size) * TILE / 2
	if not ghost:
		var shadow = center + Vector2(3, rect.size.y * TILE * 0.34)
		draw_set_transform(origin() + shadow * zoom, 0, Vector2(rect.size.x, 0.35) * zoom)
		draw_circle(Vector2.ZERO, 15, Color("22453755"))
	draw_set_transform(origin() + center * zoom, b.turn * PI / 2, Vector2.ONE * zoom)
	draw_texture(art[b.kind], offset, Color(1, 1, 1, 0.65 if ghost else 1.0))
	if b.kind == "stage" and game.show.live:
		for i in range(12):
			var color = [Color("fff066"), Color("6dfffa"), Color("ff8bcc")][(i + int(time * 7)) % 3]
			draw_rect(Rect2(offset + Vector2(13 + i * 6, 13), Vector2(4, 3)), color)
			var h = 2 + absf(sin(time * 6 + i)) * 4
			draw_rect(Rect2(offset + Vector2(13 + i * 6, 58 - h), Vector2(3, h)), color)
	draw_set_transform(origin(), 0, Vector2.ONE * zoom)
