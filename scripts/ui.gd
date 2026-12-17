extends Node

const INK = Color("172438")
const NAVY = Color("293b52")
const MINT = Color("70e0b8")
const GOLD = Color("ffcd60")
const PAPER = Color("fff5dc")
const MUTED = Color("b5cbda")
const CORAL = Color("ff9075")


func style(color, radius := 8):
	var box = StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box


func put(parent, node, x, y, w, h):
	parent.add_child(node)
	node.position = Vector2(x, y)
	node.size = Vector2(w, h)
	return node


func panel(parent, x, y, w, h, color, radius := 0):
	var node = Panel.new()
	node.add_theme_stylebox_override("panel", style(color, radius))
	return put(parent, node, x, y, w, h)


func label(parent, content, x, y, w, h, font_size := 16, color := PAPER, bold := false):
	var node = Label.new()
	node.text = content
	node.add_theme_color_override("font_color", color)
	node.add_theme_font_size_override("font_size", font_size)
	if bold:
		var font = FontVariation.new()
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = 0.8
		node.add_theme_font_override("font", font)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return put(parent, node, x, y, w, h)


func button(parent, content, x, y, w, h, callback, color := NAVY, font_size := 16):
	var node = Button.new()
	node.text = content
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var shade = color
		match state:
			"hover":
				shade = color.lightened(0.13)
			"pressed":
				shade = color.darkened(0.12)
			"disabled":
				shade = NAVY.darkened(0.25)
		node.add_theme_stylebox_override(state, style(shade))
		var fg = PAPER if color == NAVY or color == INK else INK
		if state == "disabled":
			fg = Color("8094a5")
		node.add_theme_color_override(
			"font_" + ("" if state == "normal" else state + "_") + "color", fg
		)
	node.pressed.connect(callback)
	return put(parent, node, x, y, w, h)
