extends RefCounted

static func paint(layer: CanvasItem, foot: Vector2, clock: float, scarf: bool) -> void:
	var ink := Color("4b3129")
	var p := foot.round()-Vector2(0,10+roundf(sin(clock*4)*2))
	layer.draw_rect(Rect2(foot-Vector2(5,1),Vector2(10,2)),Color("47333144"))
	for side in [-1,1]:
		layer.draw_rect(Rect2(p+Vector2(side*5-2,-8),Vector2(4,6)),ink)
		layer.draw_rect(Rect2(p+Vector2(side*5-1,-7),Vector2(2,4)),Color("ffb661"))
	layer.draw_circle(p,8,ink)
	layer.draw_circle(p,7,Color("ffcf67"))
	layer.draw_circle(p+Vector2(0,1),5,Color("fff3c2"))
	for side in [-1,1]:
		layer.draw_rect(Rect2(p+Vector2(side*3-1,-1),Vector2(2,1 if fmod(clock,3.2)<0.17 else 2)),ink)
		layer.draw_rect(Rect2(p+Vector2(side*5-1,2),Vector2(2,1)),Color("f17661"))
	layer.draw_rect(Rect2(p+Vector2(-1,1),Vector2(2,1)),ink)
	if scarf:
		layer.draw_rect(Rect2(p+Vector2(-5,5),Vector2(10,2)),Color("df563c"))
		layer.draw_rect(Rect2(p+Vector2(-7,6),Vector2(3,4)),Color("c14d32"))
