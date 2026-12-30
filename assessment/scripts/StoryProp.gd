extends Control

var kind := ""
var t := 0.0
var active := false
var progress := 0.0
const INK = "473333"

func _process(delta):
	t += delta
	if active:
		progress = minf(1,progress+delta*1.6)
	queue_redraw()

func block(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),Color(c))

func box(x,y,w,h,c):
	block(x,y,w,h,INK)
	block(x+3,y+3,w-6,h-6,c)

func _draw():
	var bob = roundi(2*sin(t*3))
	draw_set_transform(Vector2(0,bob if !active else 0))
	match kind:
		"box","truck","leave":
			box(-55,-61,110,64,"ca8652")
			box(-55,-65,110,16,"e8b674")
			block(-10,-62,20,34,"ffdc96")
			block(21,-23,19,13,"fff3dc")
			if active:
				block(-51,-62,102,10,"71462f")
				block(-63,-67,43,10,"ffdc96")
				block(20,-67,43,10,"ffdc96")
		"gift","wish":
			box(-42,-59,84,60,"e86459")
			box(-48,-68,96,18,"ff9275")
			block(-7,-65,14,62,"ffe082")
			for sign_x in [-1,1]:
				box(sign_x*13-12,-82,24,17,"ffd455")
			if active:
				block(-3,-104,6,20,"fff09b")
				block(-10,-97,20,6,"fff09b")
		"coat":
			box(-49,-78,47,76,"4e6491")
			block(-29,-42,6,41,"fff2df")
			box(5,-75,49,70,"ed9965")
			block(27,-72,4,64,"ffe6bf")
			for i in 3:
				block(33,-61+i*16,4,4,INK)
		"painting","frame":
			box(-80,-101,160,103,"c28b54")
			block(-73,-94,146,89,"93daed")
			block(-73,-41,146,36,"83ba69")
			block(41,-86,20,20,"ffe27c")
			for i in 5:
				var x = -59+25*i
				block(x,-62,18,19,INK)
				block(x+3,-56,12,12,"ffdfb8")
				block(x,-43,18,19,["e88e66","dd87b4","37a8b8","668bbd","ffd350"][i])
				block(x-4,-40,26,5,"ffdfb8")
		"nose","ears","comic","torn":
			box(-82,-108,164,110,"fff5da")
			box(-74,-100,148,92,"ffeed2")
			if kind=="comic":
				block(-4,-97,4,87,INK)
				block(-71,-54,140,4,INK)
				for i in 4:
					block(-60+i*33,-90,18,10,"cc9b67")
				return
			box(-28,-84,56,53,"ffdbad")
			block(-28,-85,56,15,INK)
			for x in [-14,10]:
				block(x,-60,5,6,INK)
			if kind=="nose":
				box(-8,-53,41,16,"ed9c7b")
			else:
				for x in [-61,25]:
					box(x,-75,36,55,"d4cad6")
					block(x+8,-65,19,35,"edb9ba")
			if kind=="torn":
				for i in 11:
					block(-8+i%2*6,-108+i*10,12,11,"644a39")
		"chick","idea","badge":
			box(-52,-91,104,94,"fff4d4")
			if kind=="idea":
				box(-29,-65,58,42,"4eb3c6")
				for x in [-22,10]:
					block(x,-52,12,9,INK)
				block(-2,-79,4,14,INK)
				block(-6,-83,12,8,"f16d4d")
			else:
				box(-28,-64,56,49,"ffce42")
				block(-9,-74,18,12,"ef6043")
				for x in [-14,10]:
					block(x,-51,5,7,INK)
				block(-8,-42,16,8,"ed7734")
		"fall":
			var drop = progress
			if drop==0:
				return
			box(12+drop*32,-126+drop*119,22,14,"ef5440")
			box(-18-drop*24,-45+drop*43,17,13,"ffce42")
		"chat","gate":
			for i in 3:
				box(-50+i*34,-45+int(5*sin(t*4+i)),20,20,"ffde84")
		_:
			box(-48,-89,96,94,"fff4d9")
			box(-25,-94,50,15,"ce9964")
			for i in 4:
				block(-35,-68+i*15,69,4,"a48b74")
			if active and kind=="signed":
				for i in 3:
					block(-30,-74+15*i,roundi(progress*40),5,"428777")
	if !active:
		var y = -121+bob*2
		block(-3,y-9,6,20,"ffcf51")
		block(-10,y-2,20,6,"fff3c5")
		block(-3,y-3,6,8,"ffffff")


