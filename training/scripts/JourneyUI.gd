extends RefCounted

const INK := Color("4b3129")
const TEAL := Color("22665d")
const CREAM := Color("fff2d4")
const GOLD := Color("edb561")

static func tile(fill: Color, edge: Color, border := 2, lift := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_corner_radius_all(6)
	s.corner_detail = 1
	s.anti_aliasing = false
	if lift:
		s.shadow_size = 1
		s.shadow_offset = Vector2(0,lift)
		s.shadow_color = Color("382322aa")
	return s

static func frame(parent: Control, rect: Rect2) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel",tile(GOLD,INK,4,4))
	parent.add_child(p)
	var paper := Panel.new()
	paper.position = Vector2(7,7)
	paper.size = p.size - Vector2(14,14)
	paper.add_theme_stylebox_override("panel",tile(CREAM,Color("a96940"),2))
	p.add_child(paper)
	return p

static func label(parent: Control, msg: String, rect: Rect2, fs: int, color := INK) -> Label:
	var l := Label.new()
	l.position = rect.position
	l.size = rect.size
	l.text = msg
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",color)
	l.add_theme_constant_override("line_spacing",4)
	parent.add_child(l)
	return l

static func badge(parent: Control, msg: String, rect: Rect2, fill := TEAL) -> void:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", tile(fill,INK,3,2))
	parent.add_child(p)
	var l := label(p,msg,Rect2(Vector2.ZERO,p.size),17,CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

static func dress(b: Button, primary: bool) -> void:
	var edge := INK if primary else Color("bd8556")
	var fill := TEAL if primary else Color("fffaf0")
	var hover := Color("327f70") if primary else Color("ffe2a3")
	for state in ["normal","hover","pressed","disabled","hover_pressed"]:
		var color := fill if state == "normal" else hover
		if state == "disabled":
			color = Color("ddceb3")
		var style := tile(color, edge,2,0 if state == "pressed" else 2)
		style.content_margin_left = 12
		style.content_margin_right = 12
		b.add_theme_stylebox_override(state,style)
	var focus := tile(Color.TRANSPARENT,Color("d47234"),3)
	focus.draw_center = false
	b.add_theme_stylebox_override("focus",focus)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(key,CREAM if primary else INK)
	b.add_theme_color_override("font_disabled_color",Color("795f51"))
	b.add_theme_font_size_override("font_size",18)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
