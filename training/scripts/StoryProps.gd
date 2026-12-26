extends RefCounted

# Both the overview and the walking scene draw these clues at their own scale.
const UI = preload("res://training/scripts/JourneyUI.gd")
const PROP_POINTS := [Vector2(192,228),Vector2(445,445),Vector2(214,441),Vector2(829,227),Vector2(768,441)]
var canvas: Control

func _block(x: int,y: int,w: int,h: int,c: String) -> void:
	canvas.draw_rect(Rect2(x,y,w,h),Color(c))

func _frame(x: int,y: int,w: int,h: int,c: String) -> void:
	_block(x,y,w,h,"462b32")
	_block(x+3,y+3,w-6,h-6,c)

func paint(surface: Control, index: int, anchor: Vector2, zoom: float) -> void:
	canvas = surface
	var origin: Vector2 = PROP_POINTS[index]
	canvas.draw_set_transform((anchor-origin*zoom).round(),0,Vector2.ONE*zoom)
	match index:
		0:
			_frame(177,195,31,33,"ce6644")
			_frame(183,190,19,9,"ffe290")
			_frame(182,209,21,15,"ffbd5f")
		1:
			_frame(437,411,16,31,"be6c40")
			_frame(414,436,62,9,"b16847")
			_frame(408,361,74,59,"cb4840")
			_frame(416,369,58,14,"843537")
			_frame(425,375,40,27,"fff6e0")
			canvas.draw_polyline(PackedVector2Array([Vector2(427,379),Vector2(445,391),Vector2(462,379)]),UI.INK,2)
		2:
			for i in 2:
				var x := 183+i*33
				var y := 398+i*10
				_frame(x,y,29,33,"ffc972")
				_frame(x+6,y+7,15,19,"99dae0")
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(x-4,y+1),Vector2(x+14,y-18),Vector2(x+33,y+1)]),Color("a14234"))
		3:
			for sign_x in [-1,1]:
				canvas.draw_line(Vector2(828,145),Vector2(828+32*sign_x,227),UI.INK,5)
			_frame(793,153,74,56,"fff5ce")
			_block(800,160,60,42,"a5dfde")
			canvas.draw_circle(Vector2(844,171),7,UI.GOLD)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(800,202),Vector2(824,174),Vector2(860,202)]),UI.TEAL)
		4:
			_frame(745,368,47,73,"366277")
			_block(750,378,37,52,"bfe8df")
			for i in 3:
				_block(753+i%2*9,384+14*i,23,10,"2b796e" if i%2 else "fff9e9")
			canvas.draw_circle(Vector2(791,370),13,UI.INK)
			canvas.draw_circle(Vector2(791,370),11,Color("dc4745"))
			canvas.draw_string(canvas.get_theme_default_font(),Vector2(787,375),"3",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
	canvas.draw_set_transform(Vector2.ZERO)
	canvas = null
