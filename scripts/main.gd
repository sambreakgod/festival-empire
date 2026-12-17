extends "res://scripts/ui.gd"

const Game = preload("game.gd")
const World = preload("world.gd")
const Storage = preload("storage.gd")
var game
var world
var screen
var sidebar
var cash
var status
var note
var action
var save_button
var menu_button
var live_text
var slot = 0
var mode = ""
var starter = true
var layout_choice
var tools = {}
var music = preload("music.gd").new()
var sound_button


func _ready():
	add_child(music)
	menu()


func reset():
	if screen:
		remove_child(screen)
		screen.queue_free()
	screen = Control.new()
	screen.size = Vector2(1280, 720)
	add_child(screen)
	note = null
	mode = ""
	slot = 0


func money(pence):
	return ("−" if pence < 0 else "") + "£" + str(absi(pence) / 100)


func menu():
	reset()
	game = Game.new()
	game.ledger.unlimited = true
	game.starter()
	game.show.book(0, "gull", game.catalog, game.ledger)
	game.open()
	game.advance(12.0)
	world = put(screen, World.new(), 0, 0, 1280, 720)
	world.setup(game, true)
	panel(screen, 0, 0, 422, 720, INK)
	panel(screen, 422, 0, 6, 720, GOLD)
	for i in 15:
		var height = [10, 18, 32, 13, 24][i % 5]
		panel(screen, 48 + i * 7, 63 - height / 2, 4, height, MINT, 2)
	label(screen, "BREAKGOD  STUDIOS", 164, 44, 220, 38, 15, MINT, true)
	label(screen, "FESTIVAL", 43, 94, 360, 90, 69, PAPER, true)
	label(screen, "EMPIRE", 43, 165, 360, 96, 81, GOLD, true)
	label(screen, "Build the grounds. Bring the crowd.", 49, 273, 350, 34, 17, MUTED)
	layout_choice = button(screen, "", 48, 310, 326, 30, toggle_layout, NAVY, 14)
	show_layout()
	button(screen, "New game", 48, 348, 326, 54, begin.bind(false), GOLD, 20)
	button(screen, "Sandbox  ·  Unlimited cash", 48, 414, 326, 50, begin.bind(true), MINT, 17)
	button(screen, "Load game", 48, 478, 158, 44, restore.bind(false)).disabled = not (
		FileAccess.file_exists(Storage.STANDARD)
	)
	button(screen, "Load sandbox", 216, 478, 158, 44, restore.bind(true)).disabled = not (
		FileAccess.file_exists(Storage.SANDBOX)
	)
	note = label(screen, "", 48, 537, 326, 60, 15, CORAL)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(screen, "PHASE  01   /   CLOVER FIELD", 48, 644, 255, 40, 13, MUTED, true)
	button(screen, "Quit", 293, 644, 81, 40, get_tree().quit)


func toggle_layout():
	starter = not starter
	show_layout()


func show_layout():
	layout_choice.text = "Layout    ‹    %s    ›" % ("Starter site" if starter else "Empty field")


func begin(unlimited):
	var next = Game.new()
	next.ledger.unlimited = unlimited
	if starter:
		next.starter()
	play(next)


func restore(unlimited):
	var next = Storage.restore(Storage.SANDBOX if unlimited else Storage.STANDARD)
	if next and next.ledger.unlimited == unlimited:
		play(next)
	else:
		feedback("Could not read this save.")


func save():
	var path = Storage.SANDBOX if game.ledger.unlimited else Storage.STANDARD
	feedback("Layout, cash and lineup saved." if Storage.save(game, path) else "Save failed.")


func feedback(message):
	if is_instance_valid(note):
		note.text = message


func play(next):
	reset()
	game = next
	world = put(screen, World.new(), 0, 68, 950, 604)
	world.setup(game)
	world.feedback.connect(feedback)
	world.cleared.connect(highlight.bind(""))
	panel(screen, 0, 0, 1280, 68, INK)
	label(screen, "FESTIVAL", 22, 5, 154, 32, 23, PAPER, true)
	label(screen, "EMPIRE", 22, 31, 150, 30, 22, GOLD, true)
	label(screen, "CLOVER FIELD", 189, 13, 182, 42, 18, MINT, true)
	status = label(screen, "", 389, 12, 320, 44, 17)
	cash = label(screen, "", 661, 11, 191, 46, 20, GOLD, true)
	sound_button = button(screen, "", 853, 13, 99, 42, toggle_audio, NAVY, 14)
	save_button = button(screen, "Save", 968, 13, 134, 42, save)
	menu_button = button(screen, "Main menu", 1114, 13, 147, 42, confirm_menu)
	panel(screen, 0, 672, 950, 48, INK)
	label(
		screen,
		"WASD / middle drag   Pan      •      Wheel   Zoom      •      R   Rotate      •      Right click   Clear tool",
		18,
		672,
		809,
		48,
		14,
		MUTED
	)
	button(screen, "−", 843, 679, 40, 34, world.change_zoom.bind(-0.25, world.size / 2))
	button(screen, "+", 891, 679, 40, 34, world.change_zoom.bind(0.25, world.size / 2))
	panel(screen, 950, 68, 330, 652, INK)
	sidebar = put(screen, Control.new(), 950, 68, 330, 515)
	note = label(screen, "", 968, 584, 292, 53, 15, PAPER)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action = button(screen, "", 968, 650, 294, 52, toggle_show, GOLD, 19)
	game.changed.connect(refresh)
	game.finished.connect(report)
	build_tab()
	refresh()


func confirm_menu():
	var modal = panel(screen, 0, 0, 1280, 720, Color("10182dbb"))
	var box = panel(modal, 420, 260, 440, 200, INK, 16)
	label(box, "Return to main menu?", 25, 18, 390, 45, 24, GOLD, true)
	label(box, "Unsaved changes will be lost.", 25, 70, 390, 32)
	button(box, "Stay", 25, 126, 182, 48, modal.queue_free)
	button(box, "Leave", 230, 126, 182, 48, menu, CORAL)


func clear_tab(tab):
	tools.clear()
	mode = tab
	for child in sidebar.get_children():
		sidebar.remove_child(child)
		child.queue_free()
	world.select("")
	if tab != "live":
		button(sidebar, "Build", 18, 10, 142, 41, build_tab, MINT if tab == "build" else NAVY)
		button(sidebar, "Lineup", 170, 10, 142, 41, lineup_tab, MINT if tab == "lineup" else NAVY)


func build_tab():
	clear_tab("build")
	label(sidebar, "Site kit", 18, 62, 270, 40, 24, PAPER, true)
	for i in game.catalog.buildings.size():
		var key = game.catalog.buildings.keys()[i]
		var spec = game.catalog.buildings[key]
		var tile = button(
			sidebar, "", 18 + 100 * (i % 3), 110 + 108 * (i / 3), 94, 100, pick.bind(key)
		)
		tools[key] = tile
		tile.tooltip_text = spec.hint
		var icon = TextureRect.new()
		icon.texture = world.art[key]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		put(tile, icon, 10, 7, 74, 42)
		label(tile, spec.name, 0, 51, 94, 21, 14, PAPER, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label(tile, money(spec.cost), 0, 73, 94, 20, 14, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button(sidebar, "Rotate  R", 18, 448, 142, 44, world.rotate_tool)
	button(sidebar, "Sell", 170, 448, 142, 44, pick.bind("sell"), CORAL)
	feedback("Place a gate and stage linked by paths, then book an act in Lineup.")


func highlight(key):
	for k in tools:
		var background = style(NAVY)
		if k == key:
			background.border_color = MINT
			background.set_border_width_all(2)
		tools[k].add_theme_stylebox_override("normal", background)


func pick(key):
	world.select(key)
	highlight(key)
	feedback(
		(
			"Sell tool  ·  Click or drag for a full refund."
			if key == "sell"
			else game.catalog.buildings[key].name + "  ·  " + game.catalog.buildings[key].hint
		)
	)


func lineup_tab():
	clear_tab("lineup")
	label(sidebar, "General admission", 18, 61, 200, 34, 16, PAPER, true)
	button(sidebar, "−", 18, 99, 54, 36, price.bind(-500))
	label(sidebar, money(game.show.ticket), 78, 99, 173, 36, 21, GOLD, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button(sidebar, "+", 258, 99, 54, 36, price.bind(500))
	label(sidebar, "Choose a set", 18, 151, 200, 30, 16, PAPER, true)
	for i in game.show.slots.size():
		var key = game.show.slots[i]
		var title = "Add artist" if key == "" else game.catalog.artists[key].name
		var y = 188 + i * 50
		button(
			sidebar,
			"%d:00    %s" % [18 + i, title],
			18,
			y,
			246,
			43,
			choose_slot.bind(i),
			MINT if slot == i else NAVY,
			15
		)
		button(sidebar, "×", 270, y, 42, 43, book.bind(i, ""), NAVY, 21).disabled = key == ""
	button(sidebar, "Browse 12 artists", 18, 352, 294, 49, artists, GOLD, 17)
	label(sidebar, "50 guests   ·   18:00 – 21:00", 18, 420, 294, 32, 16, MUTED)
	label(
		sidebar,
		"Ticket income   " + money(game.show.ticket * game.show.LIMIT),
		18,
		455,
		294,
		36,
		18,
		MINT,
		true
	)
	feedback("Select a time and browse acts. Remove an act with × for a full refund.")


func price(delta):
	game.show.ticket = clampi(game.show.ticket + delta, game.show.MIN_PRICE, game.show.MAX_PRICE)
	lineup_tab()


func choose_slot(i):
	slot = i
	artists()


func artists():
	clear_tab("artists")
	label(sidebar, "Book for %d:00" % (18 + slot), 18, 58, 290, 37, 19, GOLD, true)
	for i in game.catalog.artists.size():
		var key = game.catalog.artists.keys()[i]
		var a = game.catalog.artists[key]
		var text = "%s   /   %s    %s" % [a.name, a.genre, money(a.fee)]
		var b = button(sidebar, text, 18, 101 + 34 * i, 294, 31, book.bind(slot, key), NAVY, 13)
		b.disabled = game.show.slots.has(key) or game.show.slots[slot] != ""
	feedback(
		(
			"Remove the current act in Lineup first."
			if game.show.slots[slot]
			else "Each set lasts 30 seconds. Fees are paid on booking."
		)
	)


func book(i, key):
	var error = game.show.book(i, key, game.catalog, game.ledger)
	if error:
		feedback(error)
	else:
		slot = (i + 1) % 3 if key else i
		lineup_tab()
		refresh()


func toggle_show():
	if game.show.live:
		game.close()
		return
	var error = game.open()
	if error:
		feedback(error)
		return
	clear_tab("live")
	label(sidebar, "Live at Clover", 18, 18, 294, 50, 27, MINT, true)
	live_text = label(sidebar, "", 18, 91, 294, 380, 18, PAPER)
	live_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var missing = []
	for key in ["food", "water", "toilet"]:
		if game.site.stops[key].is_empty():
			missing.append(game.catalog.buildings[key].name)
	feedback(
		(
			"No access to " + ", ".join(missing)
			if missing
			else "All services connected. Doors close at 21:00."
		)
	)
	refresh()


func toggle_audio():
	music.muted = not music.muted
	refresh()


func refresh():
	music.sync(game)
	sound_button.text = "Music off" if music.muted else "Music on"
	var show = game.show
	cash.text = "Unlimited cash" if game.ledger.unlimited else "Cash   " + money(game.ledger.cash)
	status.text = (
		"Event %d    /    %s" % [show.id, "LIVE   " + show.clock() if show.live else "Planning"]
	)
	save_button.disabled = show.live
	menu_button.disabled = show.live
	action.text = "End event" if show.live else "Open gates"
	if show.live and mode == "live":
		var act = show.slots[show.current_slot()]
		var name_text = game.catalog.artists[act].name if act else "Intermission"
		var totals = game.ledger.totals(show.id)
		var visits = game.crowd.visits
		live_text.text = (
			"ON STAGE\n%s\n\nGuests     %d / 50\nTickets     %s\nFood         %s\n\nMeals served      %d\nWater refills        %d\nToilet visits         %d\n\nNet so far     %s"
			% [
				name_text,
				show.admitted,
				money(totals.tickets),
				money(totals.food),
				visits.food,
				visits.water,
				visits.toilet,
				money(totals.net)
			]
		)


func report(r):
	build_tab()
	var modal = panel(screen, 0, 0, 1280, 720, Color("10182dbb"))
	var box = panel(modal, 407, 96, 466, 528, INK, 16)
	label(box, "CLOVER FIELD     /     EVENT %d" % r.id, 34, 24, 390, 34, 15, MINT, true)
	label(box, "Event report", 32, 66, 390, 48, 32, GOLD, true)
	label(
		box,
		"%d guests    •    %d meals sold" % [r.guests, r.visits.food],
		34,
		125,
		395,
		32,
		18,
		MUTED
	)
	var names = ["Tickets", "Food sales", "Artists", "Site purchases & sales", "Net change"]
	var values = [r.tickets, r.food, r.artists, r.build, r.net]
	for i in names.size():
		var color = GOLD if i == 4 else PAPER
		label(box, names[i], 34, 180 + 45 * i, 275, 38, 18, color, i == 4)
		label(box, money(values[i]), 300, 180 + 45 * i, 130, 38, 18, color, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label(
		box,
		(
			"Sandbox · Simulated totals"
			if game.ledger.unlimited
			else "Company balance   " + money(game.ledger.cash)
		),
		34,
		405,
		395,
		28,
		16,
		MINT
	)
	button(box, "Plan next event", 34, 452, 398, 50, modal.queue_free, GOLD, 18)


func _unhandled_key_input(event):
	if mode == "build" and event.pressed and not event.echo and event.keycode == KEY_R:
		world.rotate_tool()


func _process(dt):
	if mode == "live":
		game.advance(dt)
	elif mode == "":
		game.advance(dt)
		if not game.show.live:
			game.ledger.entries.clear()
			game.show.book(0, "gull", game.catalog, game.ledger)
			game.open()
