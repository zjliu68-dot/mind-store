extends "res://assessment/scripts/StoryProp.gd"

var live := false

func _draw():
	match kind:
		"rack":
			for x in [-65,60]:
				box(x,-134,7,135,"92573f")
				box(x-9,-5,26,6,"92573f")
			box(-70,-137,141,9,"edb15e")
			for x in [-40,0,40]:
				block(x,-128,4,13,INK)
				box(x-21,-117,43,10,"cc8940")
				box(x-17,-110,34,63,"f9b321")
				block(x-12,-103,24,48,"ffe36b")
				block(x-9,-100,18,12,"fff6be")
				box(x-20,-95,14,24,"ffd049")
				box(x+8,-95,14,24,"ffd049")
				box(x-14,-42,28,28,"f6c358")
		"caps":
			box(-58,-49,116,51,"b97238")
			box(-64,-58,128,16,"edb15e")
			for x in [-28,26]:
				box(x-20,-83,41,26,"ffdc54")
				box(x-8,-92,16,12,"e04937")
				block(x-8,-74,4,6,INK)
				block(x+5,-74,4,6,INK)
				block(x-5,-67,12,6,"ef832a")
		"crest":
			box(-13,-12,27,15,"ed503c")
			block(-6,-16,10,10,"ff7153")
		"tail":
			box(-13,-17,24,20,"fba327")
			block(-8,-13,10,11,"ffe578")
		"medal":
			for x in [-19,3]:
				box(x,10,18,38,"d74732")
				block(x+6,15,4,30,"ffb345")
			for layer in [[35,"54303a"],[32,"f9aa2b"],[28,"fff3ac"],[25,"b1412d"]]:
				for y in range(-layer[0],layer[0],2):
					var w = roundi(sqrt(layer[0]*layer[0]-y*y))
					block(-w,y-6,2*w,2,layer[1])
			box(-17,-20,34,31,"ffdc56")
			box(-6,-27,12,10,"f26136")
			for x in [-10,6]:
				block(x,-11,4,5,INK)
			block(-5,-5,10,6,"eb7721")
		"lights":
			for i in 3:
				var x = 214+i*265
				var at = x+sin(t*1.7+i)*61
				draw_colored_polygon(PackedVector2Array([Vector2(x-12,53),Vector2(x+12,53),Vector2(at+108,400),Vector2(at-108,400)]),Color("fff8aa24" if live else "fff9ab0d"))
				draw_set_transform(Vector2(at,400),0,Vector2(1,.2))
				draw_circle(Vector2.ZERO,108,Color("fffac52e"))
				draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			if live:
				for i in 48:
					block(fmod(87*i+sin(i+t)*26+960,960),fmod(i*43+t*70,482),6,4,["ffe272","fff6d9","ff815a"][i%3])
		_: super()
