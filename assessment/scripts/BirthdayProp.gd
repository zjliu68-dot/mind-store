extends "res://assessment/scripts/StoryProp.gd"

var fruit := 0
var icing := 0
var candles := 0
var cut := false
var smoke := {}
var served := 0
var party := false
var lights := false
var count := 0
var side := 1

func _draw():
	match kind:
		"rug":
			draw_set_transform(Vector2(0,404),0,Vector2.ONE)
			box(-265,-101,530,203,"a94f3d")
			for d in [-1,1]:
				block(-256,90*d,512,3,"f4b868")
				for i in 24:
					block(-246+21*i,79*d,6,6,"ffdc95")
					block(-243+21*i,75*d,3,3,"f09749")
				for i in 20:
					block(262*d-6,-94+i*10,14,5,"eaa958")
			block(-243,-67,486,137,"8f4137")
		"seat":
			draw_set_transform(Vector2.ZERO,0,Vector2(side,1))
			block(-32,-2,67,8,"49272c65")
			for x in [-26,17]:
				box(x,-18,10,31,"b76d40")
			box(-36,-72,10,64,"b56539")
			box(-38,-74,15,10,"efa54e")
			box(-36,-15,63,10,"e6a157")
			block(-32,-13,54,3,"ffda7f")
			box(-33,-20,58,9,"ba5043")
		"dinner":
			block(-118,-1,237,10,"3d1f2244")
			for x in [-105,90]:
				box(x,-51,15,57,"a85d32")
				block(x+3,-41,3,38,"e29a51")
			box(-114,-63,228,36,"994728")
			block(-109,-39,218,6,"d87a39")
			box(-117,-123,234,81,"d48848")
			for i in 6:
				block(-113,-118+12*i,226,2,"c97a41")
			block(-113,-48,226,3,"ffc876")
			block(-49,-120,98,77,"f9dfaa")
			for x in [-46,41]:
				block(x,-120,5,77,"d35e48")
			for i in 3:
				var x = [-83,83,0][i]
				var y = [-81,-81,-106][i]
				plate(x,y)
				if !party:
					box(x-12,y-10,24,11,"fff5cd")
					block(x-8,y-13,16,5,"fffbe8")
					for k in 2:
						block(x-16,y+13+k*4,32,2,"783526")
				elif served & (1<<i):
					portion(x,y)
			if !party:
				for x in [-61,59]:
					box(x-7,-112,14,17,"e2f0ca")
					block(x-4,-109,8,6,"cd8339")
				plate(0,-66)
				for i in 7:
					block(-15+4*i,-74+i%2*4,7,7,["659342","e27035","a54529"][i%3])
				for i in 3:
					var drift = int(sin(t*3+i)*4)
					block(-12+i*10+drift,-87-int(fmod(t*14+i*7,18)),3,7,"fff3d49d")
			elif served!=7:
				draw_set_transform(Vector2(0,-56),0,Vector2.ONE*.38)
				cake()
		"cake": cake()
		"slice": portion(0,0)
		"card":
			box(-98,-66,196,132,"fff2ca")
			for y in [-59,54]:
				for i in 15:
					block(-91+i*12,y,8,4,"d17856")
			for x in [-75,75]:
				for y in [-32,27]:
					block(x-6,y,13,4,"f1af38")
					block(x-2,y-5,5,14,"f1af38")
			draw_set_transform(Vector2(0,34),0,Vector2.ONE*.72)
			cake()
		"garland":
			for i in 32:
				var x = i*31
				var y = 41+roundi(41*abs(sin(i*PI/10.0)))
				draw_line(Vector2(x,y),Vector2(x+31,41+roundi(41*abs(sin((i+1)*PI/10.0)))),Color(INK),3)
				if i%2==0:
					if lights:
						draw_circle(Vector2(x,y+9),17+sin(i+t*3)*3,Color("ffda6e38"))
					box(x-6,y,13,16,["ffe573","ff9065","a3ece5"][i%3] if lights else "958066")
					if lights:
						block(x-3,y+3,5,6,"ffffdc")
		"count":
			for i in 10:
				box(-97+i*20,-6,14,14,"ffdc75" if i<count else "83604a")
		_: super()

func portion(x,y):
	box(x-11,y-18,22,19,"ffd991")
	block(x-8,y-11,16,4,["fff4d9","ffb6b8","a85f43"][icing])
	berry(x,y-20)

func plate(x,y):
	block(x-17,y-9,34,18,INK)
	block(x-21,y-5,42,10,INK)
	block(x-16,y-7,32,14,"fffdea")
	block(x-19,y-4,38,8,"fdf4ce")
	block(x-14,y-4,28,8,"9fd0cd")

func berry(x,y):
	box(x-7,y-7,15,14,["e64c46","5267a7","f4a334"][fruit])
	block(x-4,y-4,4,4,"fff1c4")
	block(x-5,y-10,9,5,"5c9147")

func cake():
	var cream = ["fff4d9","ffb6b8","a85f43"][icing]
	box(-82,-5,164,17,"f4e8cb")
	block(-74,5,148,4,"8ebac3")
	box(-70,-55,140,56,"e29a59")
	block(-66,-26,132,10,cream)
	for i in 8:
		block(-63+i*17,-23,9,5,"d65751")
	box(-72,-65,144,27,cream)
	block(-63,-70,126,8,INK)
	block(-60,-67,120,9,cream)
	for i in 9:
		var x = -66+i*15
		block(x,-43,12,9+(i%3)*3,cream)
		block(x,-57,8,5,"fff7d5")
	for x in [-57,-34,-11,12,35,58]:
		berry(x,-50)
	if cut:
		return
	for i in 3:
		var x = (i-1)*30
		if smoke.has(i):
			var age = t-smoke[i]
			for k in 3:
				var rise = age*29-k*4
				if rise>0 and rise<22:
					block(x+roundi(5*sin(rise*.3)),-100-rise,4,4,"bbb5b398")
		box(x-5,-94,11,32,["fb7855","66c6bd","f5b442"][i])
		for k in 3:
			block(x-3,-87+8*k,7,3,"fff8df")
		block(x-1,-98,3,6,INK)
		if candles & (1<<i):
			var y = -106+roundi(2*sin(t*9+i))
			draw_circle(Vector2(x,y),20+sin(t*6+i)*3,Color("ffca3844"))
			block(x-5,y-4,11,12,"ff8423")
			block(x-2,y-9,6,14,"ffcb37")
			block(x-2,y,6,7,"fffaca")
