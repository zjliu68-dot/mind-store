extends "res://assessment/scripts/StoryProp.gd"

func _draw():
	if kind=="box":
		block(-55,-5,118,11,"59322542")
		box(-55,-59,110,60,"c17e48")
		block(-51,-51,85,47,"dc9854")
		block(-50,-11,84,6,"d08a47")
		block(33,-52,3,48,"8a4e31")
		box(-56,-67,112,17,"f2bd76")
		block(-19,-64,18,32,"ffe3a2")
		block(-18,-60,16,5,"fff0ba")
		box(4,-39,24,20,"ffefcb")
		for i in 2:
			block(9,-34+i*6,13-i*4,2,"926344")
		for x in [-44,-35]:
			block(x,-25,3,11,"814831")
			block(x-2,-23,7,3,"814831")
		if active:
			block(-52,-64,104,11,"754431")
			box(-68,-72,41,14,"ffda91")
			box(25,-72,41,14,"ffda91")
	elif kind=="painting":
		box(-80,-101,160,103,"cc8857")
		block(-76,-97,152,3,"fed699")
		block(-74,-94,148,89,"fff0c9")
		block(-69,-89,138,79,"90d4e6")
		block(-69,-40,138,30,"99c761")
		for x in [-54,-19]:
			block(x,-79,22,5,"fff7df")
			block(x+6,-83,9,4,"fff7df")
		block(42,-83,14,14,"ffdd63")
		for i in 5:
			var x = -53+26*i
			var y = [-46,-50,-43,-51,-47][i]
			var hair = ["512e30","824037","372638","462c2d","774438"][i]
			for d in [-1,1]:
				block(x+d*4-2,y+13,5,12,"314361")
				block(x+d*4-3,y+23,7,3,"fff2cf")
				for k in 6:
					block(x+d*(7+k)-1,y+4+(k if i in [1,3] else -k),3,4,"ffd19e")
			block(x-8,y,16,15,["c94f45","e88cb0","258398","5966a4","f7ac38"][i])
			block(x-6,y+9,12,2,"fff2c6")
			block(x-10,y-18,20,19,hair)
			if i%2:
				block(x-13,y-13,26,18,hair)
			block(x-8,y-13,16,13,"ffdbad")
			block(x-8,y-14,5+i,4,hair)
			for d in [-1,1]:
				block(x+d*4-1,y-9,2,3,INK)
			block(x-2,y-4,4,2,"bb573d")
		for x in [-64,-37,38,60]:
			block(x,-18,3,4,"fff1a7")
		block(-16,-67,7,5,"e75949")
		block(-13,-62,2,2,"e75949")
	else:
		super()
