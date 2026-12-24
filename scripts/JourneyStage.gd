extends Control

const PEOPLE = preload("res://scripts/TeamworkStage.gd").PUPILS
const TAG = preload("res://scripts/StoryLabels.gd")
const BACKS := ["store_interior", "assessment/05_birthday_gift", "assessment/02_group_work", "assessment/04_arts_festival", "assessment/03_moving_home"]
const PROPS := ["candy", "letter", "water", "pen", "mint"]
const PLACES := ["心灵便利店", "家里的餐桌", "美术教室", "艺术节展厅", "班级活动群"]
var stock: Array[Texture2D] = []
var background: Texture2D
var item: Texture2D
var chapter := 0
var place := 0
var q := 1
var clock := 0.0
var step := 0
var moment := ""
var activity := false
var companion := ""
var actor: Texture2D

func show_scene(index: int, number: int, beat: int, doing: bool) -> void:
	beat_id = beat
	chapter = index
	q = number
	step = 0
	clock = 0
	activity = doing
	texture_filter = TEXTURE_FILTER_NEAREST
	clip_contents = true
	place = index
	if (q == 3 and beat < 0 and not doing) or q == 4:
		place = 2
	if q in [6,12,13,14,22]:
		place = 0
	if q == 10 and beat == 5:
		place = 0
	if q == 9:
		place = 1
	background = load("res://assets/bg/" + BACKS[place] + ".png")
	if stock.is_empty():
		for prop in PROPS:
			stock.append(load("res://assets/props/" + prop + "_unlocked.png"))
	item = stock[chapter]
	moment = PLACES[place]
	companion = ""
	if (q == 1 and (beat < 0 or beat >= 2)) or q == 2:
		companion = "纪云月"
		actor = PEOPLE[4]
	elif q == 4:
		companion = "孙浩"
		actor = PEOPLE[1]
	elif q in [10,11,13,14] and beat != 0 and beat != 5:
		companion = "陈宇"
		actor = PEOPLE[3]
	elif chapter == 3:
		companion = "吴子涵"
		actor = PEOPLE[2]
	elif place == 0:
		companion = "阿朵"
		actor = preload("res://assets/characters/aduo.png")
	if q == 5 and beat != 3:
		companion = "妈妈"
		actor = preload("res://assets/characters/aduo.png")
	if q == 1 and beat == 0:
		companion = ""
		moment = "操场东角"
		background = preload("res://assets/bg/campus.png")
	if q == 4:
		moment = "教室外的台阶"
		background = preload("res://assets/bg/assessment/01_holiday_departure.png")
	if q in [21,23,24]:
		moment = "私聊  ·  陈宇"
	var key := str(place)+companion
	if previous != key:
		entrance = 0
		previous = key
	queue_redraw()

var horizon := 350.0
var entrance := 0.0
var previous := ""
var beat_id := -1

func set_horizon(top: int) -> void:
	horizon = top
	queue_redraw()

func _process(delta: float) -> void:
	clock += delta
	entrance += delta
	queue_redraw()

func _rect(x: float,y: float,w: float,h: float,c: String) -> void:
	draw_rect(Rect2(x,y,w,h),Color(c))

func _shadow(x: float, y: float, w := 55) -> void:
	_rect(x-w,y-4,2*w,9,"48291645")
	_rect(x-w+8,y-8,2*w-16,17,"48291630")

func _person(tex: Texture2D, x: float, foot: float, who: String, row: int, moving := false) -> void:
	var frame := 0
	if moving and entrance < 0.64:
		x -= roundf((0.64-entrance)*118)
		frame = int(entrance*10)%4
	_shadow(x,foot,39)
	var bob := roundf(sin(clock*2.6+x)*1.4)
	draw_texture_rect_region(tex,Rect2(x-40,foot-120+bob,80,120),Rect2(frame*16,row*24,16,24))
	if who == "妈妈":
		_rect(x+6,foot-130+bob,22,16,"55342b")
		_rect(x+3,foot-120+bob,26,5,"cc9062")
		_rect(x-16,foot-59+bob,32,25,"985457")
		_rect(x-18,foot-38+bob,36,9,"7a4050")
	TAG.paint(self,who,Vector2(x,foot+20))

func _spark(x: float,y: float,side: float) -> void:
	_rect(x-1,y-side,3,2*side+1,"fff8c6")
	_rect(x-side,y-1,2*side+1,3,"fff8c6")

func _object(tex: Texture2D, x: float,y: float, w: int) -> void:
	draw_texture_rect(tex,Rect2(x-w/2.0,y-w/2.0,w,w),false)

func _paint_shop(offset: float) -> void:
	# Stock the existing five shelves in the same order as the shop.
	for i in PROPS.size():
		_object(stock[i],160+i*128,offset+141,47)
	for x in [60,888]:
		_rect(x,offset+179,30,22,"bd7951")
		_rect(x-4,offset+171,38,10,"91523b")
		_rect(x+7,offset+141,15,30,"5a8762")
		_rect(x-2,offset+150,20,16,"81a467")
		_rect(x+19,offset+144,14,17,"498456")

func _model(y: float) -> void:
	var gap := 16 if not (beat_id == 0 or (activity and step >= 2)) else 0
	_shadow(478,y,61)
	for side in [-1,1]:
		var edge: int = 478 + gap*side
		var x := edge-40 if side < 0 else edge
		_rect(x,y-44,40,44,"85462f")
		_rect(x+3,y-42,34,38,"f3c278")
		_rect(x+11,y-32,19,23,"4e6262")
		_rect(x+14,y-29,13,15,"98c9ce")
		for r in 9:
			var w := 5*(r+1)
			_rect(edge-w if side<0 else edge,y-78+4*r,w,5,"954232" if r==8 else "cf6344")

func _chat() -> void:
	var top := maxf(70,(horizon-189)/2.0+12)
	_rect(182,top+4,596,191,"351f1f80")
	_rect(180,top,596,190,"463431")
	_rect(184,top+4,588,182,"f8e7c6")
	_rect(184,top+4,588,36,"32645d")
	var font := get_theme_default_font()
	draw_string(font,Vector2(201,top+29),moment,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("fff9e8"))
	for i in 3:
		_rect(711+i*15,top+19,7,7,"efc076")
	var peer := {20:"大家快来看，睡得也太夸张了！",21:"你什么时候变得这么爱装好人了？",23:"你什么时候变得这么爱装好人了？",24:"我就是开个玩笑，你也太认真了吧，开不起玩笑。"}
	draw_texture_rect_region(PEOPLE[3],Rect2(200,top+49,36,54),Rect2(0,0,16,24))
	draw_string(font,Vector2(249,top+84),"陈宇  "+str(peer[q]),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("512f26"))
	var reply := "这样发会不会不太好？"
	if q == 20:
		reply = "群里的同学   哈哈哈……"
	elif q == 23:
		reply = ["正在编辑私信……","我知道你觉得好玩。","我担心他看到会难过。","能先撤回照片吗？"][step]
	elif q == 24:
		reply = "我想了想……"
	var w := font.get_string_size(reply,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x + 32
	_rect(745-w,top+120,w,43,"c2ddbd")
	draw_string(font,Vector2(761-w,top+148),reply,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("234c43"))

func _draw() -> void:
	if not background:
		return
	var foot := minf(285.0,horizon-53.0)
	var campus := q == 1 and beat_id == 0
	var offset: float = foot - [300,384,382,380,390][place]
	if q == 4:
		offset = foot-430
	offset = minf(-40,offset)
	if campus:
		draw_texture_rect_region(background,Rect2(0,0,960,360),Rect2(480,0,480,180))
		_rect(0,360,960,240,"b69c72")
		_rect(0,375,960,225,"cbb78e")
		return
	else:
		draw_texture_rect(background,Rect2(-160,offset,1280,720),false)
	# The bottom of the stage sits behind the dialogue.
	draw_rect(Rect2(0,horizon,960,600-horizon),Color("35201952"))
	if place == 4:
		_rect(0,0,960,600,"25283d8a")
		_chat()
		return
	if place == 0 and not campus:
		_paint_shop(offset)
	if chapter == 3:
		_draw_picture(maxf(-85,offset))
	_draw_cast(foot)

func _draw_picture(offset: float) -> void:
	_rect(372,offset+109,216,121,"613f30")
	_rect(378,offset+115,204,109,"f0c07c")
	_rect(385,offset+122,190,95,"a2c8cb")
	draw_circle(Vector2(511,offset+154),21,Color("ffdd89"))
	for i in 19:
		_rect(385+10*i,offset+180+sin(i*0.53)*9,10,26,"669980")
		_rect(385+10*i,offset+196+sin(i*0.72)*6,10,15,"41776e")
	_rect(385,offset+207,190,10,"41776e")

func _draw_cast(foot: float) -> void:
	# Warm window light and small drifting motes.
	draw_colored_polygon(PackedVector2Array([Vector2(118,0), Vector2(256,0),Vector2(574,horizon),Vector2(326,horizon)]),Color("fff2ae1f"))
	for i in 15:
		var x := fmod(i*137+clock*8,950.0)
		var y := 72+fmod(i*123+sin(clock+i)*10,188.0)
		_rect(x,y,3,3,"fff3af93")
	var left := 330.0
	var right := 602.0
	if place in [1,2] and q != 4:
		left = 191
		right = 768
	if chapter == 3:
		left = 307 + (step*32 if activity else 0)
		right = 568
	if q in [7,8,9]:
		left = 215
	_person(PEOPLE[0],left,foot,"你",3,true)
	if not companion.is_empty():
		_person(actor,right,foot,companion,2)
	if q == 19:
		_person(PEOPLE[1],750,foot-6,"同学",2)
	if q in [10,11,12,13,14]:
		_model(foot-10)
	if q == 2:
		TAG.paint(self,"有点紧张……",Vector2(left,foot-148),"aside")
	if q == 4:
		TAG.paint(self,"……",Vector2(right,foot-148),"aside")
	if q == 5 and companion == "妈妈":
		TAG.paint(self,"我有点担心你。",Vector2(right,foot-151),"speech")
	if q == 1 and companion == "纪云月":
		var y := foot-104+roundf(4*sin(clock*4))
		_rect(right+48,y,52,58,"6c4936")
		_rect(right+53,y+5,42,48,"b77147")
		_rect(right+57,y+23,34,23,"e09d59")
		_rect(right+62,y+27,24,4,"754833")
		TAG.paint(self,"还没有找到……",Vector2(right+111,foot-122),"speech")
	if q in [3,6,7,8,9,22] and not (q==3 and place==2):
		var mid := Vector2(476,foot-75+roundf(sin(clock*2)*4))
		if activity and chapter == 0:
			var r := 42.0+24.0*(1.0-cos(clock*PI/3.0)) if step in [1,2] else 42.0
			draw_circle(mid,r,Color("ffefbda0"))
			draw_arc(mid,r,0,TAU,64,Color("fffae0"),4.0)
		if activity and chapter == 1 and step > 0:
			var w := 56+step*42
			_rect(mid.x-w/2.0,mid.y-47,w,104,"855936")
			_rect(mid.x-w/2.0+4,mid.y-43,w-8,96,"ffefc9")
			for i in range(step+1):
				_rect(mid.x-w/2.0+16,mid.y-25+17*i,w-34,4,"b58c6a")
		else:
			_object(item,mid.x,mid.y,66)
		_spark(mid.x+39,mid.y-30,5+sin(clock*4)*3)
		_spark(mid.x-34,mid.y+22,5+cos(clock*3)*2)
