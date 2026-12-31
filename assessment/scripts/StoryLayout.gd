extends RefCounted
const UI = preload("res://assessment/scripts/StoryUI.gd")

# Five answers have just 16 possible ordered row partitions. Measure real glyphs
# so a wide answer can take its own row without reordering the numbered choices.
static func arrange(game):
	var area = game._options
	var options = area.get_children()

	var best = []
	var cost = INF
	for mask in 16:
		var boxes = []
		var first = 0
		var y = 0
		var penalty = 0
		for last in 5:
			if last<4 and !(mask & (1<<last)):
				continue
			var n = last-first+1
			var width = floori(844.0/n)-6
			var h = 40
			for i in range(first,last+1):
				var label = options[i].get_child(1)
				label.size.x = width-51
				var lines = label.get_line_count()
				var measured = lines*label.get_line_height()+(lines-1)*label.get_theme_constant("line_spacing")
				h = maxi(h,measured+16)
				penalty += (lines-1)*7
				if n>=4 and lines>=3:
					penalty += 90
			for i in n:
				boxes.append(Rect2(i*(width+6),y,width,h))
			if n==1:
				penalty += 5
			y += h+6
			first = last+1
		if y+penalty<cost:
			best = boxes
			cost = y+penalty
	var height = best.back().end.y
	for i in 5:
		var b = options[i]
		var r = best[i]
		b.custom_minimum_size = Vector2.ZERO
		b.position = r.position
		b.size = r.size
		b.get_child(0).position.y = (r.size.y-26)/2
		var label = b.get_child(1)
		label.position = Vector2(43,4)
		label.size = r.size-Vector2(51,8)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.get_child(0).get_child(0).mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.custom_minimum_size = Vector2(838,height)
	area.size = area.custom_minimum_size
	game.panel.position.x = 43
	game.panel.size.x = 874
	game.panel.get_node("Collapse").position.x = 782
	game._prompt.size.x = 838
	game._prompt.size.y = maxf(24,game._prompt.get_content_height()+4)
	game._option_scroll.position = Vector2(18,game._prompt.position.y+game._prompt.size.y+6)
	game._option_scroll.size = Vector2(838,height)
	game.panel.size.y = game._option_scroll.position.y+height+14
	game._progress.position = Vector2(14,-16)
	game._progress.size = Vector2(96,32)
	game._progress.text = "第 %d / %d 题"%[game._index+1,game._items.size()]
	game.badge.position.x = 116

static func bubble(parent,actor,who:String,words:String,actors:Array):
	var tip = actor.global_position - Vector2(0,actor.scale.y*(37 if actor.costume or actor.outfit else 31)+24)
	var font = actor.get_theme_font("font","Label")
	var natural = font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+32
	var w = clampf(natural if natural<=350 else natural/2+35,116,350)
	var h = font.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,w-28,17).y+28
	var x = clampf(tip.x-w*.5,12,948-w)
	var y = tip.y-h-13
	if y<52:
		y = 52
		x = clampf(tip.x+46 if tip.x<480 else tip.x-w-46,12,948-w)
	else:
		# Slide the speech panel along its bottom edge before covering a neighbour.
		var best_cost = INF
		for fraction in [.5,.28,.72,.1,.9]:
			var candidate = clampf(tip.x-w*fraction,12,948-w)
			var rect = Rect2(candidate,y,w,h)
			var cost = absf(candidate+w*.5-tip.x)
			for other in actors:
				if other==actor or !other.is_visible_in_tree():
					continue
				var head = Rect2(other.global_position-Vector2(38,other.scale.y*31+26),Vector2(76,85))
				cost += rect.intersection(head).get_area()
			if cost<best_cost:
				best_cost = cost
				x = candidate
	var box = UI.panel(parent,Rect2(x,y,w,h))
	box.name = "Speech"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel",UI.box(Color("fffae8"),UI.INK,3,14,3))
	var end = tip-Vector2(x,y)
	var base = Vector2(clampf(end.x,21,w-21),h-2)
	var axis = Vector2(10,0)
	if end.x<0 or end.x>w:
		base = Vector2(2 if end.x<0 else w-2,clampf(end.y,18,h-18))
		axis = Vector2(0,9)
		end = base+Vector2(-18 if end.x<0 else 18,6)
	box.draw.connect(func():
		box.draw_colored_polygon(PackedVector2Array([base-axis,end,base+axis]),Color("fffae8"))
		box.draw_polyline(PackedVector2Array([base-axis,end,base+axis]),UI.INK,3)
	)
	var label = Label.new()
	label.add_theme_font_size_override("font_size",17)
	label.add_theme_color_override("font_color",UI.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI.place(box,label,Rect2(12,5,w-24,h-10))
	label.text = words
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.accessibility_name = who+"："+words
