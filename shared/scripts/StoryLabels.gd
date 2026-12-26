extends RefCounted

static func paint(c: Control, msg: String, p: Vector2, kind := "name") -> void:
	var font := c.get_theme_default_font()
	var speech := kind in ["speech","aside"]
	var event := kind == "event"
	var fs := 16 if speech else 14
	var w := ceilf(font.get_string_size(msg,0,-1,fs).x)
	var bg := Color("265660") if msg == "你" else Color("453832ed")
	var fg := Color("fff5df")
	if speech:
		bg = Color("fff6df")
		fg = Color("433329")
	if event:
		p = Vector2(140+w/2,25)
		bg = Color("354638")
	var h := 15 if speech else 11
	var r := Rect2(roundf(p.x-w/2)-8,p.y-h,w+16,h*2)
	c.draw_rect(r,bg)
	if kind == "aside":
		c.draw_rect(Rect2(r.end.x-1,p.y,9,5),bg)
		c.draw_rect(Rect2(r.end.x+6,p.y+3,6,4),bg)
	elif speech:
		c.draw_rect(Rect2(p.x-5,p.y+h,10,4),bg)
		c.draw_rect(Rect2(p.x-2,p.y+h+4,4,4),bg)
	if event:
		c.draw_rect(Rect2(r.position,Vector2(4,h*2)),Color("f2bf72"))
	c.draw_string(font,Vector2(r.position.x+8,p.y+5),msg,0,-1,fs,fg)


