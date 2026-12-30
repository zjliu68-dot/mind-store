extends Control

const NAMES = ["你","你","小阳","小哲","小雨","浩浩","老师","萌萌","安安","佩佩","姐姐","弟弟","妈妈","小满","小杰","思思"]
const COLORS = ["249fc1","249fc1","e76247","355ea2","ac72b7","368867","386b72","e68088","9271bd","4483a4","c77554","72aa5a","92688a","d97352","507cb9","db799b"]
const HAIR = ["44323b","47313c","723e31","302938","613637","362938","473740","653634","342635","5d4238","54373b","382b35","4c3436","65383a","432c35","322735"]
const INK = "342634"
const FACE = "ffe0b6"
const WHITE = "fff5db"
var backpack := true
var outfit := 0
var costume := false
var broken := false
var serious := false
var tip := Vector2.ZERO
var role := 0
var facing := 0:
	set(value):
		if facing != value:
			facing = value
			queue_redraw()
var seated := false
var clock := 0.0
var pose := "":
	set(value):
		if pose != value:
			clock = 0
			pose = value
			queue_redraw()

func _process(delta):
	clock += delta
	if pose != "":
		queue_redraw()

func pixel(x:int,y:int,w:int,h:int,c:String):
	draw_rect(Rect2(x,y,w,h),Color(c))

func tile(x:int,y:int,w:int,h:int,c:String):
	pixel(x,y,w,h,INK)
	pixel(x+1,y+1,w-2,h-2,c)

func _draw():
	draw_student()
	if pose=="raise":
		var lift := smoothstep(0,.38,clock)
		var elbow := Vector2(7,-16)+Vector2(6,0).rotated(lerpf(1.42,-.65,lift))
		var hand := elbow+Vector2(9,0).rotated(lerpf(1.58,-1.65,lift))
		for outline in [true,false]:
			var w := 5 if outline else 3
			for i in 13:
				for point in [Vector2(7,-16).lerp(elbow,i/12.0),elbow.lerp(hand,i/12.0)]:
					pixel(roundi(point.x)-int(w/2),roundi(point.y)-int(w/2),w,w,INK if outline else COLORS[role])
		tile(roundi(hand.x)-2,roundi(hand.y)-4,5,6,FACE)
	if pose in ["list","carry"]:
		tile(1,-17,11,12,WHITE)
		for i in 3:
			pixel(4,-14+i*3,6,1,"8f8064")
		pixel(1,-11,3,3,FACE)
	if costume or outfit:
		var parts = 3 if costume else outfit
		var side = abs(facing)==1
		if parts & 1:
			var w = 6 if side else 8
			tile(-w,-18,w*2,10,"ffbc28")
			tile(-w+2,-12,w*2-4,5,"ef9522")
			pixel(-w+1,-16,w*2-2,6,"ffdf63")
			pixel(-3,-16,6,6,"fff3b7")
			pixel(-2,-17,4,8,"fff3b7")
			pixel(-2,-18,4,2,"ee6934")
			if !broken and (side or facing==2):
				var tail = -11 if side else -3
				tile(tail,-14,7,6,"ee9624")
				pixel(tail+1,-14,4,3,"fff1a3")
			for d in ([-1] if side else [-1,1]):
				var lift = roundi(4*sin(clock*17)) if pose=="flap" else 0
				var x = -4 if side else (5 if d==1 else -11)
				tile(x,-16+lift,7,6,"df8328")
				tile(x+1,-18+lift,5,8,"ffbe26")
				pixel(x+1,-16+lift,5,4,"ffdc53")
				pixel(x+2,-16+lift,3,2,"fff19c")
		if parts & 2:
			tile(-10,-34,21,6,"ffcf36")
			pixel(-8,-33,16,2,"fff19b")
			if facing!=2:
				for eye in ([5] if side else [-5,5]):
					pixel(eye,-33,2,2,INK)
			if facing!=2:
				tile(7 if side else -3,-31,7,4,"f08627")
			if !broken:
				tile(-4,-38,9,5,"e44c35")
				pixel(-1,-39,3,4,"ff6951")

func draw_student():
	var side := absi(facing)==1
	var back := facing==2
	var shirt:String = COLORS[role]
	var hair:String = HAIR[role]
	var stride := roundi(2*sin(clock*13)) if pose in ["walk","carry"] else 0
	var bob := int(absi(stride)==2)
	if pose=="breathe":
		bob = roundi(sin(clock*4))
	draw_set_transform(Vector2(0,-bob),0,Vector2(-.8 if facing==-1 else .8,.8))
	if seated and back:
		tile(-6,-10,12,8,"454969")
	elif seated:
		# The hip rests on the plank. Draw the far knee behind the near one.
		pixel(-8,-5,17,3,"44203955")
		for offset in [2,0]:
			tile(-5+offset,-10-offset,17,6,"414568")
			tile(7+offset,-8-offset,5,9,"414568")
			tile(7+offset,-2-offset,7,4,"464660")
			pixel(8+offset,-offset,5,1,WHITE)
			pixel(-4+offset,-9-offset,15,3,"515578")
	elif side:
		pixel(-7,-1,15,2,"43233344")
		for direction in [-1,1]:
			var step:int = stride*direction
			tile(-4,-11,8,7,"424764")
			tile(-3+step,-7,6,6,"515578")
			tile(-3+step*2,-3,9,4,"464660")
			pixel(-2+step*2,-1,7,1,WHITE)
	else:
		pixel(-8,-1,16,2,"43233344")
		tile(-6,-11,12,6,"424764")
		for direction in [-1,1]:
			var x:int = direction*3-3
			var foot:int = x+direction*stride
			tile(x,-9,6,6,"424764")
			tile(foot,-6,6,5,"424764")
			pixel(x+1,-8,4,4,"505474")
			tile(foot,-3,6,4,"464660")
			pixel(foot+1,-1,4,1,WHITE)
	if role in [1,7,10,15] and !back:
		tile(-13,-26,7,11,hair)
		pixel(-14,-22,3,6,INK)
		pixel(-13,-23,3,5,hair)
		pixel(-12,-26,4,2,"f58461")
	if role in [4,8,12,13]:
		tile(-10,-29,20,16,hair)
	if side:
		profile(shirt,hair,stride)
		return
	tile(-7,-20,14,12,shirt)
	pixel(-6,-10,12,1,Color(shirt).darkened(.22).to_html(false))
	pixel(-5,-18,2,8,Color(shirt).lightened(.18).to_html(false))
	if role in [0,1,5]:
		pixel(-6,-15,12,2,"b4df79" if role==5 else "bff4ed")
		pixel(-6,-12,12,1,"75b760" if role==5 else "59c5dc")
	if !back:
		pixel(-3,-19,6,2,WHITE)
		pixel(-1,-17,2,1,WHITE)
		if role in [4,8,12,13]:
			pixel(2,-15,2,4,"ffdb73")
			pixel(1,-14,4,2,WHITE)
		if role in [2,3]:
			pixel(2,-15,3,3,"ffbd57")
			pixel(2,-15,3,1,WHITE)
			pixel(-1,-16,1,6,WHITE)
	for x in [-9,5]:
		if x==5 and pose in ["wave","talk","raise"]:
			continue
		tile(x,-18,5,10,WHITE if role==2 else shirt)
		pixel(x+1,-13,3,1,WHITE)
		pixel(x+1,-12,3,3,FACE)
	if role<2 and backpack:
		if back:
			var bx := -6
			var width := 12
			tile(bx,-19,width,12,"ffb435")
			tile(bx+1,-14,width-2,6,"ef8b34")
			pixel(bx+2,-13,width-4,1,"ffe589")
		else:
			for x in [-6,4]:
				pixel(x,-18,2,7,"ffc14a")
				pixel(x,-13,2,1,WHITE)
	if pose=="wave":
		wave(shirt)
	head(side,back,hair)
	if pose=="talk":
		tile(6,-17,7,6,shirt)
		tile(11,-18,6,5,FACE)
	elif pose=="phone":
		tile(5,-17,6,9,"83ddfa")
		pixel(6,-16,4,2,WHITE)
	elif pose=="map":
		tile(-10,-17,20,10,WHITE)
		pixel(-8,-15,7,6,"63c6e7")
		pixel(1,-15,7,6,"78b761")
		pixel(-10,-13,3,3,FACE)
		pixel(7,-13,3,3,FACE)

func head(side:bool,back:bool,hair:String):
	var top := -36
	tile(-10,top+3,20,-top-21,hair)
	tile(-8,top+1,16,5,hair)
	pixel(-6,top,11,1,INK)
	pixel(-7,top+2,14,5,hair)
	var shine := Color(hair).lightened(.23).to_html(false)
	pixel(-6,top+4,4,2,shine)
	pixel(-2,top+3,3,1,shine)
	if back:
		if role in [1,7,10,15]:
			tile(-4,-26,8,13,hair)
			pixel(-3,-26,6,2,"f58d65")
			pixel(-2,-23,2,6,shine)
		if role in [4,8,12,13]:
			tile(-9,-26,18,12,hair)
			pixel(-8,-26,16,10,hair)
		return
	var left := -1 if side else -7
	pixel(left,-28,8 if side else 14,9,FACE)
	pixel(left,-28,8 if side else 14,1,"eeb48f")
	pixel(left,-19,8 if side else 14,1,INK)
	if side:
		pixel(-3,-26,4,4,"f4b58f")
		pixel(0,-29,3,3,hair)
	elif role==2:
		pixel(1,-29,6,2,hair)
		pixel(4,-27,3,2,hair)
	elif role==5:
		pixel(-7,-29,14,2,hair)
		pixel(-7,-28,3,3,hair)
		pixel(-3,-28,4,2,hair)
		pixel(3,-28,4,3,hair)
		pixel(4,-33,3,1,shine)
	else:
		pixel(-7,-29,7,2,hair)
		pixel(-7,-27,4,2,hair)
		pixel(2,-29,2,2,hair)
	for eye in ([4] if side else [-4,3]):
		if role in [3,6,9]:
			tile(eye-2,-26,6,6,"fff1d7")
			if !side:
				pixel(0,-24,2,1,INK)
		if serious:
			pixel(eye-1,-26,4,1,INK)
		pixel(eye,-24,2,3,INK)
		pixel(eye,-24,1,1,WHITE)
		if role!=3:
			pixel(eye-1,-21,3,1,"f3ab90")
	if !side:
		pixel(-1,-21,2,1,"824842")
	if role in [4,8,13]:
		pixel(-7,-28,4,2,"ffcd54")
		pixel(-6,-29,2,4,"ffe783")

func wave(shirt:String):
	var lift := smoothstep(0.0,.28,minf(clock,1.15-clock))
	var shoulder := Vector2(1,-16) if absi(facing)==1 else Vector2(6,-16)
	var elbow := shoulder+Vector2(5,0).rotated(lerpf(1.55,-.32,lift))
	var rest_angle := .08 if seated else 1.55
	var angle := lerpf(rest_angle,-1.23+.4*sin(clock*16),lift)
	var direction := Vector2.from_angle(angle)
	var wrist := elbow+direction*4
	var palm := wrist+direction*2
	# One shared silhouette, then fill across the joints without inner borders.
	for outline in [true,false]:
		var width := 5 if outline else 3
		for i in 9:
			var t := i/8.0
			var upper := shoulder.lerp(elbow,t).round()
			var lower := elbow.lerp(wrist,t).round()
			var hand := wrist.lerp(palm,t).round()
			var offset := int(width/2)
			pixel(int(upper.x)-offset,int(upper.y)-offset,width,width,INK if outline else shirt)
			pixel(int(lower.x)-offset,int(lower.y)-offset,width,width,INK if outline else shirt)
			pixel(int(hand.x)-offset,int(hand.y)-offset,width,width,INK if outline else FACE)
	pixel(int(shoulder.x)-1,-17,3,4,shirt)
	pixel(roundi(wrist.x)-1,roundi(wrist.y),3,1,WHITE)


func profile(shirt:String,hair:String,stride:int):
	# Local +X always points toward the table or the walking direction.
	tile(-5,-20,11,12,shirt)
	pixel(-4,-10,9,1,Color(shirt).darkened(.22).to_html(false))
	if role in [0,1,5]:
		pixel(-4,-15,9,2,"b4df79" if role==5 else "bff4ed")
		pixel(-4,-12,9,1,"75b760" if role==5 else "59c5dc")
	if role<2 and backpack:
		tile(-11,-19,7,12,"ffb435")
		tile(-11,-14,6,6,"ef8b34")
		pixel(-10,-13,4,1,"ffe589")
		pixel(-4,-18,2,7,"ffc14a")
	if role in [4,8,12,13]:
		tile(-10,-26,7,13,hair)
	var sleeve := WHITE if role==2 else shirt
	match pose:
		"wave":
			head(true,false,hair)
			wave(shirt)
			return
		"sketch":
			head(true,false,hair)
			var nib := Vector2(-tip.x,tip.y)/.8
			var shoulder := Vector2(1,-16)
			var hand := shoulder+(nib-shoulder).limit_length(10)
			var elbow := shoulder.lerp(hand,.5)+Vector2(0,2)
			for outline in [true,false]:
				var width := 5 if outline else 3
				for i in 9:
					for joint in [shoulder.lerp(elbow,i/8.0),elbow.lerp(hand,i/8.0)]:
						pixel(roundi(joint.x)-int(width/2),roundi(joint.y)-int(width/2),width,width,INK if outline else shirt)
			draw_line(hand-Vector2(3,-2),nib,Color(INK),2.4)
			draw_line(hand,nib-(nib-hand).normalized(),Color("ffd05b"),1.2)
			pixel(roundi(hand.x)-1,roundi(hand.y)-1,3,3,FACE)
			return
		"supper":
			var lift = (1-cos(minf(clock,1.65)*TAU/1.65))*.5
			var hx = roundi(12-5*lift)
			var hy = roundi(-13-6*lift)
			tile(-2,-18,6,8,sleeve)
			for j in 10:
				var arm = Vector2(1,-12).lerp(Vector2(hx,hy),j*.1)
				tile(roundi(arm.x)-2,roundi(arm.y)-2,5,5,sleeve)
			tile(hx-2,hy-2,5,5,FACE)
			for k in [0,2]:
				draw_line(Vector2(hx,hy+k),Vector2(hx+7,hy-3+k),Color("79442b"),1.0)
			pixel(hx+6,hy-4,3,3,WHITE)
		"map","phone","talk":
			tile(-2,-18,6,8,sleeve)
			tile(0,-15,10,5,sleeve)
			pixel(1,-15,2,2,sleeve)
			if pose=="map":
				tile(8,-19,8,10,WHITE)
				pixel(9,-18,3,7,"63c6e7")
				pixel(12,-18,3,7,"78b761")
			elif pose=="phone":
				tile(8,-18,5,9,"83ddfa")
			pixel(7,-14,3,3,FACE)
		_:
			tile(-2,-18,5,8,sleeve)
			if seated:
				tile(-2,-13,9,5,sleeve)
				pixel(-1,-14,3,4,sleeve)
				pixel(3,-12,3,3,FACE)
			else:
				tile(-2-stride,-14,5,6,sleeve)
				pixel(-1-stride,-13,3,1,WHITE)
				pixel(-1-stride,-12,3,3,FACE)
	head(true,false,hair)








