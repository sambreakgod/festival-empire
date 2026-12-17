extends SceneTree

const Game = preload("res://scripts/game.gd")
const Storage = preload("res://scripts/storage.gd")
const SAVE = "user://phase1-test-only.save"
var failures = 0
var checks = 0
var reports = []


func check(ok, description):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", description)


func _initialize():
	construction()
	programme()
	routes()
	event()
	saves()
	call_deferred("interface_test")


func construction():
	var g = Game.new()
	check(g.catalog.buildings.size() == 9, "building catalog")
	for key in g.catalog.buildings:
		for i in 4:
			check(g.build(key, Vector2i.ZERO, i) == "", "place " + key)
			check(g.sell(Vector2i.ZERO) == "", "remove " + key)
	check(g.ledger.cash == g.ledger.INITIAL, "full refunds")
	check(g.build("stage", Vector2i(20, 11)) != "", "edge collision")
	check(g.build("stage", Vector2i(20, 11), 1) == "", "rotated footprint")
	check(g.build("bin", Vector2i(21, 13)) != "", "occupied corner")
	check(g.sell(Vector2i(21, 13)) == "" and g.site.occupied.is_empty(), "remove via corner")
	g.ledger.cash = 999
	check(g.build("path", Vector2i.ZERO) != "" and g.ledger.cash == 999, "insufficient funds")
	check(
		g.show.book(0, "gull", g.catalog, g.ledger) != "" and g.show.slots[0] == "",
		"unaffordable artist"
	)
	g.ledger.unlimited = true
	check(g.build("stage", Vector2i.ZERO) == "" and g.ledger.cash == 999, "sandbox")


func programme():
	var g = Game.new()
	var genres = {}
	for a in g.catalog.artists.values():
		genres[a.genre] = true
	check(g.catalog.artists.size() == 12 and genres.size() == 3, "roster")
	check(g.open() != "", "reject empty lineup")
	check(g.show.book(0, "loom", g.catalog, g.ledger) == "", "booking")
	check(g.show.book(1, "loom", g.catalog, g.ledger) != "", "duplicate performer")
	check(g.show.book(0, "gull", g.catalog, g.ledger) != "", "overlap")
	check(g.ledger.cash == 385000, "charge once")
	g.show.book(0, "", g.catalog, g.ledger)
	check(g.ledger.cash == 400000, "cancel")


func routes():
	var g = Game.new()
	g.show.book(0, "loom", g.catalog, g.ledger)
	g.build("entrance", Vector2i.ZERO)
	g.build("stage", Vector2i(4, 0))
	g.build("path", Vector2i(2, 0))
	g.build("path", Vector2i(3, 1))
	g.build("bin", Vector2i(3, 0))
	check(g.open() != "", "no diagonal shortcut around bin")
	g.build("path", Vector2i(2, 1))
	g.build("food", Vector2i(10, 10))
	check(g.open() == "", "detour connects")
	g.advance(45)
	check(g.crowd.visits.food == 0 and g.crowd.visits.stage > 0, "ignore unreachable food")
	check(g.ledger.totals(1).food == 0, "no phantom revenue")
	g.close()


func event():
	var g = Game.new()
	g.finished.connect(reports.append)
	g.starter()
	g.show.ticket = 3000
	g.show.book(0, "gull", g.catalog, g.ledger)
	g.show.book(1, "loom", g.catalog, g.ledger)
	check(g.open(18) == "" and g.open() != "", "open once")
	check(g.sell(g.site.spawn) != "" and g.build("bin", Vector2i.ZERO) != "", "freeze paths")
	check(not Storage.save(g, SAVE), "reject live saves")
	var stayed_on_paths = true
	var relieved = false
	for i in 1800:
		g.advance(g.STEP)
		for person in g.crowd.people:
			var cell = Vector2i(person.pos.round())
			if (
				not g.site.occupied.has(cell)
				or g.site.buildings[g.site.occupied[cell]].kind != "path"
			):
				stayed_on_paths = false
			if person.needs.food == 0.0:
				relieved = true
		if i == 1000:
			check(g.show.current_slot() == 1, "second set")
	check(stayed_on_paths, "all visitor positions stay on path")
	check(relieved, "eating satisfies hunger")
	check(g.show.admitted == 50 and g.crowd.people.size() == 50, "capacity")
	g.advance(31)
	check(reports.size() == 1 and g.show.id == 2, "automatic report")
	var r = reports[0]
	for key in r.visits:
		check(r.visits[key] > 0, "visited " + key)
	check(r.tickets == 150000 and r.food == r.visits.food * 800, "sales")
	check(r.net == g.ledger.cash - 400000 and r.artists == -33000, "reconcile")
	check(g.show.slots.count("") == 3 and g.ledger.totals(2).net == 0, "fresh programme")
	g.show.book(2, "gull", g.catalog, g.ledger)
	check(g.open() == "", "reuse site")
	g.close()
	g.close()
	check(
		reports.size() == 2 and reports[1].guests == 1 and reports[1].build == 0, "early close once"
	)


func saves():
	for sandbox in [false, true]:
		var g = Game.new()
		g.ledger.unlimited = sandbox
		g.starter()
		g.build("stage", Vector2i(0, 0), 3)
		g.show.book(2, "gull", g.catalog, g.ledger)
		g.show.ticket = 3500
		check(Storage.save(g, SAVE), "save")
		var other = Storage.restore(SAVE)
		check(other != null and other.ledger.unlimited == sandbox, "restore mode")
		check(
			other.ledger.cash == g.ledger.cash and other.ledger.entries == g.ledger.entries,
			"cash and ledger"
		)
		check(
			other.site.buildings == g.site.buildings and other.show.slots == g.show.slots,
			"layout and booking"
		)
		check(other.show.ticket == 3500 and other.open() == "", "play after loading")
	var file = FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_var({"schema": 99})
	file.close()
	check(Storage.restore(SAVE) == null, "unsupported save")
	DirAccess.remove_absolute(SAVE)


func interface_test():
	var app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.toggle_layout()
	app.begin(false)
	check(app.game.site.buildings.is_empty(), "blank site")
	var center = app.world.size / 2
	var before = app.world.tile_at(center)
	app.world.change_zoom(0.5, center)
	check(app.world.tile_at(center) == before, "zoom anchor")
	app.pick("path")
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = center
	event.pressed = true
	app.world._gui_input(event)
	var move = InputEventMouseMotion.new()
	move.position = center + Vector2(170, 0)
	app.world._gui_input(move)
	event.pressed = false
	app.world._gui_input(event)
	check(app.game.site.occupied.size() == 4, "drag path fills intermediate tiles")
	app.pick("stage")
	app.world.rotate_tool()
	app.world.apply(Vector2i.ZERO)
	check(
		app.game.site.buildings[app.game.site.occupied[Vector2i.ZERO]].turn == 1,
		"rotated placement via tool"
	)
	app.menu()
	app.toggle_layout()
	app.begin(true)
	app.lineup_tab()
	app.price(500)
	app.choose_slot(0)
	app.book(0, "loom")
	app.toggle_show()
	check(app.mode == "live" and app.game.show.ticket == 3000, "live UI")
	check(app.music.playing, "artist playback")
	for track in app.music.LOOPS.values():
		check(
			track.loop_mode == AudioStreamWAV.LOOP_FORWARD and track.get_length() > 5, "loop import"
		)
	app.toggle_audio()
	check(not app.music.playing, "mute")
	app.toggle_audio()
	check(app.music.playing, "unmute")
	app.game.advance(31)
	check(not app.music.playing, "intermission")
	app.game.advance(61)
	check(app.mode == "build" and app.game.show.id == 2, "report UI")
	app.queue_free()
	await process_frame
	print(checks, " checks, ", failures, " failed")
	quit(1 if failures else 0)
