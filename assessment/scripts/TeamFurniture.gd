extends Control

var kind := ""
var variant := 0
var half := 0

func rect(x,y,w,h,c):
	if half!=0:
		var edge = clampi(-x,0,w)
		if half<0:
			w = edge
		else:
			x += edge
			w -= edge
	if w>0:
		draw_rect(Rect2(x,y,w,h),Color(c))

func wood(x,y,w,h):
	rect(x,y,w,h,"673d31")
	rect(x+2,y+2,w-4,h-4,"b5683d")
	rect(x+3,y+3,w-6,h-8,"efa853")
	rect(x+4,y+3,w-8,3,"ffda84")

func _draw():
	match kind:
		"desk":
			rect(-54,0,108,9,"56312738")
			for x in [-48,38]:
				wood(x,-28,10,36)
			wood(-51,-35,102,22)
			wood(-55,-54,110,34)
			var offset := 1 if variant%2==0 else -1
			rect(-19+offset*18,-48,38,22,"ad6940")
			rect(-19+offset*18,-49,38,20,"fff5da")
			rect(offset*18,-49,2,20,"dccaa0")
			for i in 3:
				rect(-15+offset*18,-45+i*5,12,2,"a6bed0")
			rect(-33*offset,-45,4,18,"267993" if variant%3 else "b84245")
		"chair":
			for x in [-21,15]:
				rect(x,-24,6,27,"663f32")
			wood(-24,-27,48,19)
			rect(-18,-19,36,2,"cd7f45")
		"easel":
			for x in [-48,40]:
				wood(x,-96,9,102)
			wood(-8,-134,16,140)
			wood(-80,-121,160,112)
			rect(-73,-114,146,95,"fff5dc")
			for x in [-67,2]:
				for y in [-109,-65]:
					draw_rect(Rect2(x,y,64,39),Color("725044"),false,2)
			if ink>0 or variant>0:
				draw_sketch()
			wood(-86,-17,172,12)
			rect(12,-22,25,5,"e65f44")
			rect(42,-22,16,5,"3389a2")
		"page":
			rect(-173,-109,346,228,"402b2455")
			rect(-173,-116,346,224,"fdf1ca")
			rect(-160,-103,320,4,"584337")
			rect(-160,89,320,4,"584337")
			rect(-160,-103,4,196,"584337")
			rect(156,-103,4,196,"584337")
			for i in 9:
				rect(-151+i*36,-114,14,6,"b59975")
			draw_set_transform(Vector2(0,50),0,Vector2.ONE*3.5)
			rect(-12,1,24,9,"358ea8" if variant!=0 else "5389bf")
			rect(-14,-30,28,30,"392b35")
			rect(-12,-22,24,20,"ffd2a9")
			rect(-12,-28,22,4,"694349")
			for x in [-8,5]:
				rect(x,-17,3,5,"382632")
				if variant==0:
					draw_rect(Rect2(x-3,-20,10,10),Color("382632"),false,1)
			if variant==0:
				rect(-2,-12,23,9,"5a3836")
				rect(-1,-11,21,7,"f1a481")
			else:
				if variant==2:
					rect(-19,-15,6,16,"583737")
				for x in [-32,13]:
					rect(x,-23,19,22,"514150")
					rect(x+2,-21,15,18,"c8b9d4")
					rect(x+5,-18,9,12,"e49eaa")
			rect(-4,-5,6,1,"7f4b43")

# The pen and the revealed line use the same path, in easel coordinates.
const STROKES = [
	Vector2(59,-100),Vector2(36,-100),Vector2(36,-74),Vector2(59,-74),
	Vector2(59,-100),Vector2(37,-96),Vector2(58,-96),Vector2(37,-94),
	Vector2(38,-90),Vector2(45,-90),Vector2(45,-84),Vector2(38,-84),
	Vector2(38,-90),Vector2(56,-90),Vector2(56,-84),Vector2(49,-84),
	Vector2(49,-90),Vector2(49,-83),Vector2(28,-83),Vector2(28,-78),
	Vector2(49,-78)
]
var ink := 0.0

func pen_tip() -> Vector2:
	var position_on_path := ink*(STROKES.size()-1)
	var i := mini(floori(position_on_path),STROKES.size()-2)
	return STROKES[i].lerp(STROKES[i+1],position_on_path-i).round()

func draw_sketch():
	var count := STROKES.size()-1 if variant>0 else floori(ink*(STROKES.size()-1))
	if variant>0:
		rect(36,-99,23,25,"ffdbb4")
		rect(37,-100,22,7,"654137")
		rect(28,-83,21,5,"eaa177")
	for i in count:
		draw_line(STROKES[i],STROKES[i+1],Color("503641"),2)
	if count<STROKES.size()-1:
		draw_line(STROKES[count],pen_tip(),Color("503641"),2)
