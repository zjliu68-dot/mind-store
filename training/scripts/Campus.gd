extends Control

const Cast = preload("res://training/scripts/SchoolCast.gd")

const StoryMap = preload("res://training/scripts/StoryMap.gd")
static var show_stories_on_arrival := false

var story_props := preload("res://training/scripts/StoryProps.gd").new()
const CLUE_POS := [Vector2(136,165),Vector2(240,264),Vector2(186,308),Vector2(556,164),Vector2(415,324)]
var save_path := ""
const UI = preload("res://training/scripts/JourneyUI.gd")
const MAP = preload("res://assets/bg/schoolyard.png")
const FRIENDS := {0:"纪云月",2:"孙浩",3:"吴子涵",4:"陈宇"}
# Points are expressed in source pixels. The first five follow TRAINING_TITLES.
const SPOTS := [Vector2(119,165),Vector2(240,264),Vector2(163,308),Vector2(535,164),Vector2(397,324),Vector2(320,158),Vector2(90,310),Vector2(428,250),Vector2(473,317)]
const NAMES := ["纪云月","红邮筒","孙浩","小画展","班级群","心灵便利店","投篮","小花圃","池塘"]
const HINTS := ["教室门口","长椅旁","篮球场","展厅门口","池塘边","广场","篮球场","长椅东边","木栈桥"]
const HOOKS := [
	"纪云月把书包翻了个底朝天。“咦？我明明把文具袋放进来了呀……”",
	"邮筒里露出一角熟悉的信纸。要是那些说不出口的话，可以写给妈妈呢？",
	"孙浩朝我挥手。“上次你带来那个小模型，还记得吗？”我当然记得，那可是我拼了好久的宝贝。",
	"画都挂起来了。吴子涵却一个人缩在展厅角落，手里攥着一支笔。",
	"口袋里的手机震了好几下。陈宇往群里发了张照片，怎么一下冒出这么多条消息？"
]
const BLOCKS := [Rect2(26,10,159,131),Rect2(253,12,134,141),Rect2(461,12,147,129),
	Rect2(32,151,44,20),Rect2(140,151,95,20),Rect2(401,151,107,20),Rect2(560,151,57,20),
	Rect2(247,242,37,17),Rect2(360,242,38,17),Rect2(553,236,42,17),Rect2(230,277,52,18),Rect2(355,277,52,18),
	Rect2(49,282,22,31),Rect2(429,278,174,29),Rect2(429,325,174,44),Rect2(470,307,133,18),Rect2(393,252,77,11)]
const VIEW := Vector2(320,200)
var grid := AStarGrid2D.new()
var foot := Vector2(321,208)
var pet := Vector2(300,209)
var camera := Vector2.ZERO
var path := PackedVector2Array()
var target := -1
var nearest := -1
var facing := 0
var walking := false
var clock := 0.0
var hud := Control.new()
var tags: Array[Button] = []
var hint: Button
var count: Button
var modal: Control
var primary: Button
var challenge := -1
var hits := 0
var flight := -1.0
var goal := false
var meter: ColorRect
var message: Label
var pieces: Array[Button] = []

func _ready() -> void:
	if not GameManager.is_training_mode():
		GameManager.change_scene_with_fade("res://shared/scenes/Main.tscn",true)
		set_process(false)
		return
	texture_filter = TEXTURE_FILTER_NEAREST
	grid.region = Rect2i(0,0,160,100)
	grid.cell_size = Vector2(4,4)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in 160:
		for y in 100:
			var cell := Vector2i(x,y)
			grid.set_point_solid(cell,not _clear(Vector2(cell)*4))
	add_child(hud)
	hud.size = size
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	for i in SPOTS.size():
		var tag := _button(hud,NAMES[i],Rect2(0,0,106,34),_walk.bind(i),i<5)
		tag.add_theme_font_size_override("font_size",16)
		tags.append(tag)
	_button(hud,"故事地图  M",Rect2(18,16,148,44),_directory)
	count = _button(hud,"",Rect2(179,16,179,44),_companion,false)
	_button(hud,"回到小店",Rect2(812,16,128,44),_store,false)
	hint = _button(hud,"",Rect2(200,542,560,42),_use)
	_update_hud()
	var book := preload("res://training/scripts/PartnerBook.gd").new()
	book.attach(self,Vector2(544,16),_can_read,_find_partner)
	if show_stories_on_arrival:
		show_stories_on_arrival = false
		var dest := GameManager.partner_destination
		GameManager.partner_destination = -1
		_find_partner(dest)

func _can_read() -> bool:
	return not modal or modal.get_child(0) is StoryMap

func _find_partner(id: int) -> void:
	if id < 0:
		_directory()
	else:
		_walk(id)

func _button(parent: Control, title: String, rect: Rect2, action: Callable, green := true) -> Button:
	var b := Button.new()
	UI.dress(b,green)
	b.text = title
	b.focus_mode = FOCUS_NONE
	b.position = rect.position
	b.size = rect.size
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _clear(p: Vector2) -> bool:
	if not Rect2(26,67,590,310).has_point(p):
		return false
	for r in BLOCKS:
		if r.has_point(p):
			return false
	return true

func _cell(p: Vector2) -> Vector2i:
	var base := Vector2i((p/4).round())
	for radius in 23:
		for x in range(-radius,radius+1):
			for y in range(-radius,radius+1):
				if maxi(absi(x),absi(y)) != radius:
					continue
				var c := base+Vector2i(x,y)
				if grid.is_in_boundsv(c) and not grid.is_point_solid(c):
					return c
	return Vector2i(80,52)

func _walk(i: int) -> void:
	_close()
	target = i
	var approach := Vector2(-16,10) if i in FRIENDS else Vector2(0,10)
	if i == 6:
		approach = Vector2(15,10)
	if i == 8:
		approach = Vector2(-13,0)
	path = grid.get_point_path(_cell(foot),_cell(SPOTS[i]+approach))
	if path.is_empty():
		target = -1

func _gui_input(event: InputEvent) -> void:
	if modal or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var p: Vector2 = event.position/3+camera
	if p.distance_to(pet-Vector2(0,6)) < 10:
		_companion()
		return
	for i in CLUE_POS.size():
		if Rect2(CLUE_POS[i]-Vector2(8,18),Vector2(16,21)).has_point(p):
			_walk(i)
			return
	for i in SPOTS.size():
		if i == 5 and Rect2(259,74,122,88).has_point(p):
			_walk(i)
			return
		if Rect2(SPOTS[i]-Vector2(11,24),Vector2(22,29)).has_point(p):
			_walk(i)
			return
	target = -1
	var end := _cell(p)
	path = grid.get_point_path(_cell(foot),end)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if modal:
			_close()
		else:
			_directory()
	elif event.is_action_pressed("interact"):
		if modal:
			if is_instance_valid(primary) and primary.is_inside_tree():
				primary.pressed.emit()
		else:
			_use()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		if modal:
			_close()
		else:
			_directory()
	else:
		return
	get_viewport().set_input_as_handled()

func _use() -> void:
	if target >= 0:
		return
	if nearest >= 0:
		_interact(nearest)
	else:
		_directory()

func _process(delta: float) -> void:
	clock += delta
	if modal:
		if challenge >= 0 or modal.get_child(0).size.y < 250:
			camera = (foot-Vector2(160,82)).clamp(Vector2.ZERO,Vector2(320,235)).round()
		if challenge == 6 and flight >= 0:
			flight += delta*1.6
			if flight >= 1:
				flight = -1
				if goal:
					_win("空心球！团团跳得老高，给自己系上了红围巾。")
				else:
					message.text = "擦着篮筐飞过去了！再试试，看准中间的绿色。"
					primary.disabled = false
		elif challenge == 6:
			meter.position.x = 180+490*(sin(clock*2.8)+1)*0.5
		if challenge == 8:
			for i in pieces.size():
				pieces[i].position.x = 110+220*i+sin(clock*1.7+i*2)*29
		queue_redraw()
		return
	var start := foot
	var dir := Input.get_vector("move_left","move_right","move_up","move_down")
	var step := minf(delta*87,9)
	if not dir.is_zero_approx():
		target = -1
		path.clear()
		var dx := Vector2(dir.x*step,0)
		var dy := Vector2(0,dir.y*step)
		if _clear(foot+dx):
			foot += dx
		if _clear(foot+dy):
			foot += dy
	elif not path.is_empty():
		while step > 0 and not path.is_empty():
			var dist := foot.distance_to(path[0])
			foot = foot.move_toward(path[0],step)
			if dist <= step:
				path.remove_at(0)
			step -= dist
	var motion := foot-start
	walking = motion.length_squared()>0.001
	if walking:
		if absf(motion.x)>absf(motion.y):
			facing = 2 if motion.x<0 else 3
		else:
			facing = 1 if motion.y<0 else 0
	if pet.distance_to(foot)>18:
		pet = pet.move_toward(foot,minf(106*delta,pet.distance_to(foot)-18))
	_update_hud()
	if target >= 0 and path.is_empty():
		_interact(target)
	queue_redraw()

func _update_hud() -> void:
	camera = (foot-Vector2(160,142)).clamp(Vector2.ZERO,Vector2(320,200)).round()
	var distance := 24.0
	nearest = -1
	for i in tags.size():
		var d := foot.distance_to(SPOTS[i])
		if d < distance:
			nearest = i
			distance = d
		var tag := tags[i]
		tag.position = (SPOTS[i]-camera)*3-Vector2(53,112 if i<5 else 83)
		tag.visible = i != 5 and tag.position.y>62 and tag.position.y<503 and tag.position.x>=0 and tag.position.x<=854
		tag.text = NAMES[i]+(" ✓" if _done(i) else "")
	hint.text = "E   ·   "+NAMES[nearest] if nearest>=0 else "点击地点自动走过去    /    方向键移动    ·    E 互动"
	if target >= 0:
		hint.text = "正前往  "+NAMES[target]+"    ·    点击地面改道"
	count.text = "团团  ·  星星  %d / 3" % GameManager.campus_stars.size()

func _done(i: int) -> bool:
	return GameManager.TRAINING_TITLES[i] in GameManager.training_stamps if i < 5 else i in GameManager.campus_stars

func _draw() -> void:
	draw_set_transform(-camera*3,0,Vector2(3,3))
	draw_texture(MAP,Vector2.ZERO)
	for i in CLUE_POS.size():
		story_props.paint(self,i,(CLUE_POS[i]-camera)*3,0.68)
	draw_set_transform(-camera*3,0,Vector2.ONE)
	draw_string(get_theme_default_font(),Vector2(855,271),"心灵便利店",HORIZONTAL_ALIGNMENT_CENTER,210,27,UI.INK)
	draw_set_transform(-camera*3,0,Vector2(3,3))
	for i in range(0,path.size(),3):
		draw_circle(path[i],1.6,Color("fffef3"))
	if not path.is_empty():
		draw_arc(path[-1],5,0,TAU,16,Color("257768"),2)
	for i in 14:
		var t := clock*0.9+i*7.34
		var p := Vector2(189+i*17+sin(t)*13,135+fmod(clock*12+i*23,172))
		draw_rect(Rect2(p,Vector2(2,1)),Color("fffac3"))
	for i in 3:
		var p := Vector2(510+i*21+sin(clock+i*2)*14,304+i*13+sin(clock*2+i)*4)
		draw_rect(Rect2(p,Vector2(6,3)),Color("ff8952"))
		draw_rect(Rect2(p+Vector2(5,-1),Vector2(2,5)),UI.CREAM)
	if _done(8):
		for i in 5:
			var loc := Vector2(495+sin(i*4+clock)*8,335-fmod(clock*12+i*9,42))
			draw_arc(loc,2.5,0,TAU,10,Color("fff3b1"))
	if _done(7):
		for i in 7:
			var p := Vector2(405+i*8,235+sin(clock*3+i*4)*6)
			draw_rect(Rect2(p,Vector2(4,2)),Color("ffb3c0"))
			draw_rect(Rect2(p+Vector2(1,1),Vector2(2,3)),UI.CREAM)
	var ball := SPOTS[6]-Vector2(0,7+absf(sin(clock*3))*8)
	if flight >= 0:
		var end := Vector2(60,270) if goal else Vector2(43,285)
		ball = Vector2(91,300).lerp(end,flight)-Vector2(0,40*sin(PI*flight))
	draw_circle(ball,7,UI.INK)
	draw_circle(ball,6,Color("ec7a3f"))
	draw_line(ball-Vector2(6,0),ball+Vector2(6,0),UI.INK)
	draw_arc(ball+Vector2(5,0),6,PI*0.55,PI*1.45,9,UI.INK)
	for i in FRIENDS:
		if SPOTS[i].y <= foot.y:
			Cast.draw(self,FRIENDS[i],SPOTS[i],26,_friend_mood(i),clock)
	_person(GameManager.student_texture(),foot,facing,int(clock*10)%4 if walking else 0)
	for i in FRIENDS:
		if SPOTS[i].y > foot.y:
			Cast.draw(self,FRIENDS[i],SPOTS[i],26,_friend_mood(i),clock)
	_draw_pet()
	for i in SPOTS.size():
		if i == 5 or _done(i):
			continue
		var p: Vector2 = SPOTS[i]-Vector2(0,(28 if i<5 else 20)+sin(clock*3+i)*2)
		draw_rect(Rect2(p-Vector2(1,4),Vector2(2,8)),Color("ffb437"))
		draw_rect(Rect2(p-Vector2(4,1),Vector2(8,2)),Color("fff8bb"))

func _friend_mood(i: int) -> int:
	if _done(i):
		return Cast.CALM
	match i:
		0: return Cast.WORRIED
		2: return Cast.HAPPY
		3: return Cast.SAD
	return Cast.THINKING

func _person(tex: Texture2D, p: Vector2, row: int, frame: int) -> void:
	draw_rect(Rect2(p-Vector2(7,2),Vector2(14,3)),Color("624b4966"))
	draw_texture_rect_region(tex,Rect2(p.round()-Vector2(11,25),Vector2(22,26)),GameManager.Student.region(row,frame))

func _draw_pet() -> void:
	preload("res://training/scripts/Tuantuan.gd").paint(self,pet,clock,_done(6))

func _close() -> void:
	if modal:
		remove_child(modal)
		modal.queue_free()
		modal = null
	primary = null
	challenge = -1
	flight = -1
	pieces.clear()
	hud.show()

func _panel(title: String, rect := Rect2(40,365,880,208)) -> Panel:
	_close()
	path.clear()
	target = -1
	walking = false
	hud.hide()
	modal = ColorRect.new()
	modal.color = Color("20122655") if rect.size.y>250 else Color("20122611")
	modal.size = size
	add_child(modal)
	var box := UI.frame(modal,rect)
	UI.badge(box,title,Rect2(25,-20,225,42))
	_button(box,"收起",Rect2(rect.size.x-112,10,92,36),_close,false)
	return box

func _directory() -> void:
	_close()
	path.clear()
	target = -1
	walking = false
	hud.hide()
	modal = ColorRect.new()
	modal.size = size
	add_child(modal)
	var overview := StoryMap.new()
	modal.add_child(overview)
	overview.setup(_walk,_close,_places)
	primary = overview.guide

func _places() -> void:
	var box := _panel("明珠小学  ·  选个地方",Rect2(50,52,860,500))
	UI.label(box,"点一下，团团陪我走过去。",Rect2(280,1,450,42),18)
	var map := TextureRect.new()
	map.texture = MAP
	map.position = Vector2(46,48)
	map.stretch_mode = TextureRect.STRETCH_SCALE
	map.size = Vector2(768,400)
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(map)
	for i in SPOTS.size():
		var pos: Vector2 = SPOTS[i]*Vector2(1.2,1)+map.position
		if i == 7:
			pos.y -= 13
		if i == 8:
			pos.x += 61
		if i == 6:
			pos.x -= 39
		if i == 2:
			pos.x += 22
			pos.y += 14
		var title: String = GameManager.TRAINING_TITLES[i] if i<5 else NAMES[i]
		_button(box,title+(" ✓" if _done(i) else ""),Rect2(pos-Vector2(66,22),Vector2(132,43)),_walk.bind(i),i<5)
	UI.label(box,"故事印章   %d / 5       ·       校园星星   %d / 3       ·       M  收起地图" % [GameManager.training_stamps.size(),GameManager.campus_stars.size()],Rect2(145,444,650,43),18)

func _companion() -> void:
	var box := _panel("团团  ·  我的校园搭档")
	var todo := 6
	while todo <= 8 and _done(todo):
		todo += 1
	var lines := ["我看见一个篮球在自己蹦！去试试能不能投进篮筐？","花圃里还有三朵花苞。给它们浇点水，说不定会有蝴蝶来。","池塘里有一群小鱼，一条金色的偷偷藏在里面。去找找？","三颗星星都找齐啦！回店看看，纪念架上的星星灯全亮了。"]
	UI.label(box,GameManager.student_name("搭档")+"，"+lines[todo-6],Rect2(38,50,802,64),20)
	primary = _button(box,"带我去",Rect2(624,134,210,46),_walk.bind(todo if todo<9 else 5))
	_button(box,"看看地图",Rect2(425,134,180,46),_directory,false)

func _interact(i: int) -> void:
	if i == 5:
		_store()
	elif i >= 6:
		_play(i)
	else:
		facing = 3 if foot.x < SPOTS[i].x-4 else 1
		var box := _panel(NAMES[i]+"  ·  "+HINTS[i])
		var line: String = GameManager.campus_echoes.get(i,HOOKS[i])
		if i in FRIENDS:
			var person := GameManager.Friends.NAMES.find(FRIENDS[i])
			if person not in GameManager.friends.people:
				line = ["纪云月是我的同班同学。","","孙浩是我的同班同学。","我和吴子涵一起画过校园漫画。","陈宇是我的同班同学。"][i]+line
			GameManager.meet_partner(person,save_path)
		if i in FRIENDS:
			Cast.add_portrait(box,FRIENDS[i],_friend_mood(i),Vector2(23,40),116)
			UI.label(box,line,Rect2(151,45,685,83),19)
		else:
			UI.label(box,line,Rect2(35,49,801,70),20)
		_button(box,"再逛逛",Rect2(369,134,173,46),_close,false)
		primary = _button(box,("重温" if _done(i) else "进入")+"《"+StoryMap.TITLES[i]+"》",Rect2(562,134,290,46),_story.bind(i))

func _story(i: int) -> void:
	GameManager.training_index = i
	GameManager.change_scene_with_fade("res://training/scenes/TrainingJourney.tscn")

func _store() -> void:
	GameManager.change_scene_with_fade("res://shared/scenes/Main.tscn",true)

func _play(i: int) -> void:
	var box := _panel("团团和我  ·  "+NAMES[i],Rect2(40,315,880,257))
	challenge = i
	hits = 0
	message = UI.label(box,"",Rect2(48,42,740,56),20)
	match i:
		6:
			message.text = "等橙色滑块进入绿色区域，点投篮或按 E！"
			var bar := ColorRect.new()
			bar.position = Vector2(180,112)
			bar.size = Vector2(508,23)
			bar.color = Color("e3c49e")
			box.add_child(bar)
			var zone := ColorRect.new()
			zone.position.x = 189
			zone.size = Vector2(130,23)
			zone.color = UI.TEAL
			bar.add_child(zone)
			meter = ColorRect.new()
			meter.size = Vector2(18,39)
			meter.position = Vector2(180,104)
			meter.color = Color("e16b36")
			box.add_child(meter)
			primary = _button(box,"投篮  E",Rect2(330,167,210,55),_throw_ball)
		7:
			message.text = "点一朵花浇水，旁边的花也会喝到水。让三朵花一起开吧！"
			for k in 3:
				pieces.append(_button(box,"花苞",Rect2(145+201*k,118,180,80),_water.bind(k),false))
				pieces[k].set_meta("open",false)
				pieces[k].draw.connect(_flower.bind(pieces[k]))
			_flip_flower(1)
		8:
			message.text = "跟着鱼群游一会儿，找到金色的小鱼，轻轻点它一下。"
			var lucky := randi_range(0,2)
			for k in 3:
				var fish := _button(box,"",Rect2(110+220*k,111+26*k,156,62),_fish.bind(k==lucky),false)
				var tint := Color("ffc02e") if k==lucky else Color("56b3bd")
				var shape := Polygon2D.new()
				shape.polygon = PackedVector2Array([Vector2(30,10),Vector2(51,24),Vector2(63,16),Vector2(102,16),Vector2(119,31),Vector2(102,46),Vector2(63,46),Vector2(51,38),Vector2(30,52)])
				shape.color = tint
				fish.add_child(shape)
				var eye := ColorRect.new()
				eye.position = Vector2(98,24)
				eye.size = Vector2(6,7)
				eye.color = UI.INK
				eye.mouse_filter = MOUSE_FILTER_IGNORE
				fish.add_child(eye)
				pieces.append(fish)

func _throw_ball() -> void:
	if flight >= 0:
		return
	goal = absf(meter.position.x-425) <= 65
	flight = 0
	primary.disabled = true

func _flower(b: Button) -> void:
	var p := Vector2(35,30)
	b.draw_rect(Rect2(p,Vector2(5,32)),Color("6cab57"))
	b.draw_rect(Rect2(p+Vector2(-10,18),Vector2(14,6)),Color("95cb57"))
	if b.get_meta("open"):
		for i in 6:
			b.draw_circle(p+Vector2.from_angle(i*PI/3)*12,8,Color("ff957c"))
		b.draw_circle(p,8,UI.GOLD)
	else:
		b.draw_circle(p,10,Color("f8b6a9"))
		b.draw_rect(Rect2(p-Vector2(10,1),Vector2(21,9)),Color("8abc66"))

func _flip_flower(k: int) -> void:
	var b := pieces[k]
	var opened := not bool(b.get_meta("open"))
	b.set_meta("open",opened)
	b.text = "花开啦" if opened else "花苞"
	UI.dress(b,opened)
	hits += 1 if opened else -1

func _water(k: int) -> void:
	for j in range(maxi(0,k-1),mini(3,k+2)):
		_flip_flower(j)
	if hits == 3:
		_win("三朵都开啦！一群粉色的小蝴蝶飞到了花圃上。")
	else:
		# Each tap toggles its own flower and its immediate neighbours.
		var closed_left := not bool(pieces[0].get_meta("open"))
		var closed_mid := not bool(pieces[1].get_meta("open"))
		var closed_right := not bool(pieces[2].get_meta("open"))
		var next := "左边" if closed_mid != closed_right else ("右边" if closed_mid != closed_left else "中间")
		message.text = "花开了再浇会合起来。团团朝%s的花指了指。" % next

func _fish(gold: bool) -> void:
	if gold:
		_win("金色小鱼甩了甩尾巴。水面上冒出一串星星泡泡！")
	else:
		message.text = "这条小鱼穿着蓝衣服。金色的那条游到哪里啦？"

func _win(line: String) -> void:
	var i := challenge
	if not _done(i):
		GameManager.campus_stars.append(i)
		GameManager.friends.remember("star")
		GameManager.save_game(save_path)
		if GameManager.campus_stars.size() == 3:
			line += " 三颗星星集齐啦！回店打开更衣柜，试试团团背包吧。"
	var box := _panel("校园星星  ·  %d / 3" % GameManager.campus_stars.size())
	UI.label(box,line,Rect2(36,43,795,75),20)
	_button(box,"再玩一次",Rect2(400,134,185,46),_play.bind(i),false)
	primary = _button(box,"继续逛逛",Rect2(610,134,216,46),_close)
