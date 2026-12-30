extends Control

const HOME = preload("res://assets/bg/assessment/03_moving_home.png")
const HALL = preload("res://assets/bg/assessment/04_arts_festival.png")
const DINNER = preload("res://assets/bg/assessment/05_birthday_gift.png")
const SCHOOL = preload("res://assets/bg/assessment/01_holiday_departure.png")
const CLASS = preload("res://assets/bg/assessment/02_group_work.png")
const PEOPLE = preload("res://shared/scripts/TeamworkStage.gd").PUPILS
const INK = Color("49372e")
const GOLD = Color("ffcb51")
const RED = Color("d65b44")
const PAPER = Color("fff1ce")
var story: String
var q := 0
var t := 0.0
var replay: Button
var repeat_drop := false
var reviewing_drop := false

func _init(id: String) -> void:
	story = id
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST

func show_beat(index: int) -> void:
	q = index + 1
	repeat_drop = story == "festival" and q == 5
	reviewing_drop = false
	_restart_animation()

func _review_drop() -> void:
	repeat_drop = false
	reviewing_drop = true
	_restart_animation()

func _restart_animation() -> void:
	t = 0
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if repeat_drop and t >= 6.5:
		repeat_drop = false
		t = 0.0
	elif not repeat_drop and t > 5.5 and not (story == "moving" and q == 6):
		set_process(false)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(3,3))
	match story:
		"moving": _moving()
		"festival": _festival()
		"birthday": _birthday()

func _box(x: float,y: float,w: float,h: float,color: Color) -> void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h),color)

func _tag(label: String,x: float,y: float,kind := "name") -> void:
	draw_set_transform(Vector2.ZERO)
	preload("res://shared/scripts/StoryLabels.gd").paint(self,label,Vector2(x*3,y*3-5),kind)
	draw_set_transform(Vector2.ZERO,0,Vector2(3,3))

func _actor(id: int) -> Texture2D:
	if id == 4 and GameManager.assessment_avatar == PEOPLE[4]:
		return preload("res://assets/characters/xulele.png")
	return GameManager.assessment_avatar if id == 0 and GameManager.assessment_avatar else PEOPLE[id]

func _person(id: int,x: float,y: float,label := "",row := 0,walking := false) -> void:
	var frame := int(t*8)%4 if walking else 0
	_box(x-6,y-1,12,2,Color("52382244"))
	draw_texture_rect_region(_actor(id),Rect2(roundf(x)-8,roundf(y)-24,16,24),Rect2(frame*16,row*24,16,24))
	if label != "":
		_tag(label,x,y-26)

func _progress(start := 0.0,duration := 1.0) -> float:
	return smoothstep(start,start+duration,t)

func _picture(x: float,y: float) -> void:
	_box(x,y,47,32,INK)
	_box(x+1,y+1,45,30,PAPER)
	_box(x+3,y+3,41,19,Color("90c4d4"))
	_box(x+34,y+5,6,6,GOLD)
	_box(x+3,y+20,41,9,Color("91af68"))
	for i in range(3):
		var px := x+10+i*12
		_box(px-3,y+12,7,7,INK)
		_box(px-2,y+14,5,5,PAPER)
		_box(px-3,y+19,7,6,[RED,GOLD,Color("537eae")][i])
		_box(px-5,y+20,11,2,PAPER)

func _clothes(x: float,y: float) -> void:
	_box(x,y,14,18,Color("436382"))
	_box(x+6,y+7,2,11,Color("cba679"))
	_box(x+18,y+3,24,10,RED)
	_box(x+22,y,16,17,Color("c65d49"))
	_box(x+29,y,2,17,PAPER)
	_box(x+26,y,8,3,PAPER)

# The camera sees 240 x 150 source pixels. Keep the same floor level
# under the actors and continue the road or tiled floor below the action.
func _street() -> void:
	draw_texture(SCHOOL,Vector2(0,-78))
	_box(40,92,240,35,Color("938985"))
	for x in range(46,280,42):
		_box(x,109,22,2,PAPER)

func _home() -> void:
	draw_texture(HOME,Vector2(0,-80))
	# Copy a clean pair of floor tiles, avoiding the packing box on the left.
	for x in range(40,280,30):
		for y in [90,120]:
			draw_texture_rect_region(HOME,Rect2(x,y,30,30),Rect2(100,140,30,30))

func _ride() -> void:
	_box(0,-30,320,160,Color("b4d5d7"))
	_box(0,53,320,76,Color("888284"))
	_box(0,96,320,32,Color("92ab77"))
	_box(0,91,320,5,Color("e4d5bd"))
	for i in range(8):
		var x := 40+fposmod(i*40-t*6,320)-40
		var y := 9+i%3*5
		_box(x,y,34,42,Color("e7d6ba"))
		_box(x-1,y,36,2,Color("c6aa8c"))
		for j in range(4):
			_box(x+3+j*8,y+5,5,9,Color("9ebbbe"))
			_box(x+3+j*8,y+9,5,1,PAPER)
	_box(0,37,320,14,Color("8d9e71"))
	for i in range(6):
		var x := 40+fposmod(i*54-t*22,324)-26
		_box(x,22,4,26,Color("886a50"))
		_box(x-11,14,26,14,Color("72875e"))
		_box(x-8,8,20,17,Color("91a970"))
		_box(x-4,5,12,7,Color("a6b77a"))
	_box(0,48,320,5,Color("e3d2b3"))
	_box(0,53,320,21,Color("888284"))
	for i in range(6):
		_box(fposmod(i*55-t*59,330)-20,69,28,2,PAPER)
	_box(93,62,138,3,Color("575359"))
	var trim := Color("34454a")
	var body := Color("66999b")
	# Stepped roofline and two side windows.
	for y in range(24):
		var l := 116-maxi(0,y-2)
		var r := 171+roundi(y*1.42)
		_box(l,12+y,r-l,1,trim)
		if y >= 2:
			_box(l+3,12+y,r-l-7,1,body)
		if y >= 5:
			_box(l+6,12+y,149-l-6,1,Color("394751"))
			_box(154,12+y,r-164,1,Color("8fb5bc"))
	_box(116,13,55,2,Color("a9ccbf"))
	_box(109,27,8,10,Color("76685c"))
	_box(111,24,6,4,Color("76685c"))
	draw_texture_rect_region(_actor(0),Rect2(118,17,16,19),Rect2(0,48,16,19))
	_box(135,20,9,16,Color("576268"))
	for j in range(14):
		_box(167-j,18+j,3,1,Color("bdd5d2"))
		_box(173-j,18+j,1,1,Color("bdd5d2"))
	_box(91,35,119,25,trim)
	_box(88,39,144,20,trim)
	_box(203,36,19,4,trim)
	_box(90,40,140,15,body)
	_box(93,36,112,11,body)
	_box(94,36,115,2,Color("bad5c4"))
	_box(207,38,16,2,Color("bad5c4"))
	_box(90,53,140,4,Color("49777d"))
	_box(89,40,7,6,RED)
	_box(222,41,9,4,PAPER)
	_box(151,36,1,21,Color("49777d"))
	for x in [124,157]:
		_box(x,40,8,2,trim)
		_box(x,40,7,1,PAPER)
	_box(187,32,8,5,trim)
	_box(188,32,7,3,body)
	_box(87,54,12,4,Color("d2c6b0"))
	_box(221,54,13,4,Color("d2c6b0"))
	for x in [112,207]:
		for y in range(-10,10):
			var w := roundi(sqrt(100-y*y))
			_box(x-w,56+y,2*w,1,Color("302e34"))
			if abs(y)<6:
				var hub := roundi(sqrt(36-y*y))
				_box(x-hub,56+y,2*hub,1,Color("c6c6bb"))
		for i in range(4):
			var angle := t*6+i*PI/2
			_box(x-1+cos(angle)*3,55+sin(angle)*3,2,2,trim)
	_box(0,0,40,74,Color("2b2420"))
	_box(280,0,40,74,Color("2b2420"))
	_tag("你",126,5.8)

func _moving() -> void:
	if q == 6:
		_ride()
		return
	if q in [4,5] and (q == 5 or t >= 1.8):
		_street()
		# Open hatch, packed trunk and bumper.
		_box(162,15,83,51,Color("475963"))
		_box(166,20,75,36,INK)
		_box(159,9,89,9,Color("749ba6"))
		for i in range(6):
			var x := 168+i%3*24
			var y := 22+floori(i/3.0)*17
			_box(x,y,23,16,Color("bd8955") if i%2 else Color("deb079"))
			_box(x+10,y,4,8,PAPER)
		for x in [164,234]:
			_box(x,57,9,5,RED)
			_box(x,66,9,5,INK)
		_box(185,58,36,5,PAPER)
		_person(0,86,64,"你",3)
		_person(4,260,65,"家人",2)
		_picture(105+7*_progress(1.8),32)
		_tag("搬家当天",0,0,"event")
		return
	if q == 4:
		_street()
	else:
		_home()
	_person(0,109,71,"你",3)
	match q:
		0,1:
			_person(4,216,69,"家人",2)
			_box(176,47,29,21,Color("b98856"))
			_box(177,47,27,6,INK)
			_box(182,24+24*_progress(0.2),17,5,Color("527990"))
			_box(176,52,29,16,Color("dbaf7b"))
		2:
			_person(2,198,71,"姐姐",2 if t<0.6 else 0)
			_tag("我想留在这里",198,33,"speech")
		3:
			_person(1,257-43*_progress(),71,"弟弟",2,t<1)
			_tag("我想去新学校",257-43*_progress(),33,"speech")
		4:
			_person(3,221,68,"朋友",2)
			_picture(167-46*_progress(0.2),30)
		7:
			_person(4,222,68,"家人",2)
			_clothes(134,19+14*_progress())

func _chick(x: float,y: float,fall := false) -> void:
	var crest := 0.0
	var tail := 0.0
	if fall:
		crest = 1.0 if q == 6 and not reviewing_drop else _progress(1.1,1.1)
		tail = 1.0 if q == 6 and not reviewing_drop else _progress(2.55,1.15)
	# Keep both pieces on the floor when the performer takes a step.
	var anchor := 0.0 if fall else x
	var tx := anchor+7+15*tail
	var ty := y-11+9*tail-5*sin(PI*tail)
	_box(tx,ty,7,4,Color("b46b29"))
	_box(tx+1,ty-2,6,4,Color("ed912c"))
	_box(tx+4,ty-4,4,3,GOLD)
	_box(x-7,y-14,14,13,GOLD)
	_box(x-4,y-11,8,8,PAPER)
	_box(x-8,y-26,16,14,GOLD)
	_box(x-6,y-20,12,7,Color("f6d1af"))
	for dx in [-4,3]:
		_box(x+dx,y-24,2,2,INK)
		_box(x+dx,y-18,1,1,INK)
		_box(x+dx-1,y-2,4,2,Color("cd7633"))
	_box(x-3,y-22,6,2,Color("e28128"))
	var cx := anchor-4-22*crest
	var cy := y-29+26*crest-4*sin(PI*crest)
	_box(cx,cy,8,3,RED)
	_box(cx+2,cy-2,4,3,RED)

func _festival() -> void:
	if q <= 2:
		draw_texture(CLASS,Vector2(0,-44))
		_person(0,87,67,"你",3)
		_person(3,225,66,"同伴",2)
		if q:
			var x := 172-36*_progress() if q == 1 else 101+35*_progress()
			_box(x,20,43,41,PAPER)
			if q == 1:
				_chick(x+21,56)
			else:
				_box(x+9,30,25,17,Color("537eae"))
				_box(x+12,35,19,7,PAPER)
				_box(x+15,37,3,3,INK)
				_box(x+25,37,3,3,INK)
				_box(x+20,24,3,7,INK)
				_box(x+19,23,5,4,GOLD)
				_tag("动画角色",x+21,56)
		return
	if q == 3:
		draw_texture(HALL,Vector2(0,-44))
		_person(0,173-24*_progress(),62,"你",2,t<1)
		return
	draw_texture_rect_region(HALL,Rect2(40,-24,240,150),Rect2(100,34,120,75))
	if q == 7:
		_person(0,139,55,"你",3)
		_person(3,206-25*_progress(),55,"同伴",2,t<1)
		_tag("开放日演出，你报名吗？",206-25*_progress(),17,"speech")
		return
	if q in [5,6]:
		_chick(87,54)
		_chick(221,54)
		draw_set_transform(Vector2(480,0),0,Vector2(5,5))
		var step := 4.0 if q == 6 and not reviewing_drop else 2*_progress(3.85,0.32)+2*_progress(4.55,0.32)
		_chick(step,37,true)
		draw_set_transform(Vector2.ZERO,0,Vector2(3,3))
		if (q == 6 and not reviewing_drop) or t >= 2.2:
			_tag("鸡冠",123,71)
		if (q == 6 and not reviewing_drop) or t >= 3.7:
			_tag("尾巴",203,71)
		return
	for i in range(4):
		var hop := roundi(abs(sin(t*5))*6) if t<2.5 else 0
		_chick(101+i*39,56-hop)
	if q == 4:
		for x in [113,152,191]:
			var gap := roundi(4*abs(sin(t*8)))
			for side in [-1,1]:
				var palm: int = x+side*(gap+2)
				_box(palm-2,65,4,6,INK)
				_box(palm-1,65,3,5,Color("ffdbb6"))
				_box(palm-2,70,5,4,Color("567996"))
		for i in range(12):
			_box(78+i*14, fmod(t*22+i*13,50),2,3,[RED,GOLD,PAPER][i%3])


func _birthday() -> void:
	if q <= 3:
		draw_texture(DINNER,Vector2(0,-44))
		for i in range(2):
			var x := 142+i*36
			draw_texture_rect_region(_actor(4 if i == 0 else 2),Rect2(x-8,18,16,17),Rect2(0,0,16,17))
			_tag("家人" if i == 0 else "家人",x,16)
		_box(116,35,88,29,Color("c89c6e"))
		for i in range(2):
			var x := 106+i*108
			var d := 1-i*2
			draw_texture_rect_region(_actor(i*3),Rect2(x-8,39,16,17),Rect2(0,72-i*24,16,17))
			_box(x-6,55,13,3,Color("565268"))
			_box(x+d*6-2,55,4,8,Color("565268"))
			_box(x+d*7-2,62,5,2,INK)
			_tag("你" if i == 0 else "弟弟",x,37)
		for x in [124,142,178,196]:
			_box(x-4,46,9,4,Color("769da8"))
			_box(x-3,44,7,3,PAPER)
			_box(x-5,52,11,1,INK)
		for i in range(3):
			var x := 143+i*17
			var y := 58 if i != 1 else 42
			_box(x-7,y-2,15,5,PAPER)
			_box(x-5,y-3,11,5,[RED,Color("718944"),GOLD][i])
			_box(x-2,y-4,4,3,Color("eeac65"))
		if q == 2:
			_tag("…",106,24,"speech")
		if q == 3:
			_clothes(54,15+12*_progress())
		return
	if q == 7:
		if t < 1.8:
			_street()
			_person(0,90+74*_progress(0,1.8),63,"你",3,true)
		else:
			_home()
			_tag("想起搬家的事",0,0,"event")
		return
	_street()
	if q == 4 and t<1.1:
		_tag("第二天",0,0,"event")
	var speaker := 1 if q == 5 else (3 if q == 6 else 2)
	var names := ["你","浩浩","同学","思思"]
	for id in [0,2,1,3]:
		var x: int = [85,185,136,231][id]
		var y: int = [68,68,59,59][id]
		var active: bool = speaker == id and (q != 5 or t < 1.5)
		var facing := 3 if x < 160 else 2
		if q == 6 and id == 1:
			facing = 3
		_person(id,x,y,names[id],facing)
		if active:
			_tag("···".left(1+int(t*4)%3),x,y-38,"speech")








