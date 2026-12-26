extends Control

const Cast = preload("res://training/scripts/SchoolCast.gd")

signal ask
signal reacted

const UI = preload("res://training/scripts/JourneyUI.gd")
const Map = preload("res://training/scripts/SchoolMap.gd")
var world := Map.new()
var hud := Control.new()
var box: Panel
var prompt: Label
var menu: Array[Button] = []
var state := "start"
var phase := 0
var pen := ""
var met := false
var paid := false
var spare := true
var sugar := false
var unwrapped := false
var prepared := false
var inhaling := false
var breath := 0.0
var chapter_data: Dictionary
var logbook: Array[String] = []
var practice := -1
var bringing_pen := false
var social := -1
var objective := ""
var goal_ids: Array = []

var ink_layer: Control
var trace_step := 0
const STROKES := [
	[Vector2(323,127),Vector2(299,176)],
	[Vector2(367,106),Vector2(374,179),Vector2(384,202),Vector2(416,213),Vector2(472,210),Vector2(486,174)],
	[Vector2(410,53),Vector2(442,100)],
	[Vector2(495,104),Vector2(527,153)]
]

# Draw above the inner paper of the shared frame, below the buttons.
func _paper_layer(paint: Callable) -> void:
	ink_layer = Control.new()
	ink_layer.mouse_filter = MOUSE_FILTER_IGNORE
	ink_layer.size = box.size
	box.add_child(ink_layer)
	ink_layer.draw.connect(paint)

func _trace() -> void:
	_clear()
	state = "trace"
	trace_step = 0
	box = UI.frame(hud,Rect2(70,112,820,376))
	UI.badge(box,"语文小测  ·  "+pen,Rect2(28,-20,240,42))
	_paper_layer(_draw_writing)
	prompt = UI.label(box,"跟着星星点四下，写出一个“心”字。",Rect2(42,253,728,44),20,UI.TEAL)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in STROKES.size():
		var start: Vector2 = STROKES[i][0]
		var b := _button(box,str(i+1),Rect2(start-Vector2(22,22),Vector2(44,44)),_stroke.bind(i),i==0)
		b.disabled = i != 0
	_button(box,"直接交卷",Rect2(602,304,177,46),_ask,false)

func _draw_writing() -> void:
	var paper := Color("eec79b")
	for x in [271,411,551]:
		ink_layer.draw_line(Vector2(x,32),Vector2(x,239),paper,2)
	for y in [32,135,239]:
		ink_layer.draw_line(Vector2(271,y),Vector2(551,y),paper,2)
	for i in STROKES.size():
		var color := Color("417188") if pen == "海蓝铅笔" else Color("995f31")
		ink_layer.draw_polyline(PackedVector2Array(STROKES[i]),color if i<trace_step else Color("ecd8b9"),10)
	if trace_step<4:
		var star: Vector2 = STROKES[trace_step][0]+Vector2(31,-11)
		ink_layer.draw_rect(Rect2(star-Vector2(3,10),Vector2(6,20)),Color("ef9f36"))
		ink_layer.draw_rect(Rect2(star-Vector2(10,3),Vector2(20,6)),Color("ef9f36"))

func _stroke(i: int) -> void:
	if trace_step != i:
		return
	menu[i].hide()
	trace_step += 1
	ink_layer.queue_redraw()
	if trace_step < 4:
		menu[trace_step].disabled = false
		UI.dress(menu[trace_step],true)
		prompt.text = ["","一点，接着写弯弯的钩。","再点一下，还有最后两笔。","最后一点，落在右边。"][trace_step]
	else:
		_remember("我用新铅笔写了一个“心”字。")
		menu.back().text = "交卷看结果"
		UI.dress(menu.back(),true)
		prompt.text = "写好啦！我把卷子仔细检查了一遍。"

func _ready() -> void:
	size = Vector2(960,600)
	add_child(world)
	world.reached.connect(_interact)
	world.nearby_changed.connect(_near)
	add_child(hud)
	hud.size = size
	hud.mouse_filter = MOUSE_FILTER_IGNORE

func start(story: Dictionary) -> void:
	chapter_data = story
	world.enter(0)
	GameManager.meet_partner(5)
	var greeting := "我叫阿朵，进来看看吧！" if GameManager.student.is_empty() else GameManager.student_name()+"，早上好！"
	_speak("阿朵",greeting+"今天有语文小测验，铅笔在正前方的文具架上。挑好后，来左边的收银台找我付钱吧！","进店看看",_explore)

func _clear() -> void:
	bringing_pen = false
	world.enable(false)
	menu.clear()
	# The old controls must stop receiving input before the next event.
	for node in hud.get_children():
		hud.remove_child(node)
		node.queue_free()
	box = null
	prompt = null

func _button(parent: Control, title: String, rect: Rect2, action: Callable, green := true) -> Button:
	var b := Button.new()
	UI.dress(b,green)
	b.focus_mode = FOCUS_NONE
	b.text = title
	b.position = rect.position
	b.size = rect.size
	b.pressed.connect(action)
	parent.add_child(b)
	if parent == box:
		menu.append(b)
	return b

func _near(id: String) -> void:
	if not is_instance_valid(prompt):
		return
	if phase == 0 and not pen.is_empty() and id in ["aduo","ji"]:
		prompt.text = "按 E 或点击收银台，去找阿朵付钱" if not paid else "按 E 或点击纪云月，去和她打个招呼"
		return
	prompt.text = "方向键 / WASD 移动     E 互动     也可点击人物或物品" if id == "" else "按 E 互动     ·     "+world.targets[id].label

func _explore() -> void:
	_clear()
	state = "explore"
	goal_ids = []
	world.checkout = phase == 0 and not pen.is_empty() and not paid
	match phase:
		0:
			if pen.is_empty():
				goal_ids = ["pens"]
				objective = "去正前方的文具架挑一支笔"
			elif not paid:
				goal_ids = ["aduo"]
				objective = "拿好"+pen+"，去左边收银台付钱"
			else:
				goal_ids = ["ji"]
				objective = "付好钱啦，去看看纪云月在找什么"
		1:
			goal_ids = ["aduo"] if world.lent else ["ji","aduo"]
			objective = "找阿朵聊聊自己的心情" if world.lent else "可以借笔给纪云月，或去找阿朵"
		2:
			if world.room == 0:
				objective = "带上阿朵的糖，出门去教室"
				goal_ids = ["door"]
			elif not unwrapped:
				objective = "打开书包，试试今天会很好糖"
			elif not prepared and practice == 2:
				objective = "找陈宇聊几句，或直接入座"
				goal_ids = ["friend","desk"]
			else:
				objective = "到座位参加小测，也可以先复习"
				goal_ids = ["desk"]
		3:
			objective = "去看看台阶上的同班同学孙浩"
			goal_ids = ["sun","bench","track"]
	var tag := Panel.new()
	tag.position = Vector2(278,18)
	tag.size = Vector2(306,46)
	tag.add_theme_stylebox_override("panel",UI.tile(Color("433024ed"),UI.GOLD,2,2))
	hud.add_child(tag)
	UI.label(tag,"目标   "+objective,Rect2(10,0,290,46),15,UI.CREAM)
	_button(hud,"书包  B",Rect2(592,19,84,42),_bag)
	var strip := Panel.new()
	strip.position = Vector2(193,552)
	strip.size = Vector2(574,39)
	strip.mouse_filter = MOUSE_FILTER_IGNORE
	strip.add_theme_stylebox_override("panel",UI.tile(Color("412a22e5"),UI.INK))
	hud.add_child(strip)
	prompt = UI.label(strip,"",Rect2(0,0,574,39),16,UI.CREAM)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world.enable(true)
	world.set_goals(goal_ids)
	_near(world.possible)

func _dialog(who: String, line: String) -> void:
	_clear()
	state = "dialog"
	world.frame_dialog(true)
	box = UI.frame(hud,Rect2(38,370,884,204))
	UI.badge(box,who,Rect2(28,-22,maxi(126,who.length()*20+36),42))
	var speaker := "孙浩" if who == "台阶旁" else who
	if speaker in Cast.CAST:
		var mood := Cast.CALM
		match speaker:
			"纪云月": mood = Cast.RELIEVED if world.lent else Cast.WORRIED
			"孙浩": mood = Cast.story_mood(speaker,4,world.reaction)
			"陈宇": mood = Cast.RELIEVED
			"阿朵": mood = Cast.THINKING if phase == 1 else Cast.HAPPY
		Cast.add_portrait(box,speaker,mood,Vector2(25,25),100)
		UI.label(box,line,Rect2(146,20,710,106),19)
	else:
		UI.label(box,line,Rect2(33,23,816,99),19)

func _speak(who: String, line: String, title: String, next: Callable) -> void:
	_dialog(who,line)
	_button(box,title,Rect2(599,132,250,46),next)

func _options(who: String, line: String, labels: Array, choices: Array) -> void:
	_dialog(who,line)
	var w := 830.0/labels.size()
	for i in labels.size():
		_button(box,labels[i],Rect2(33+i*w,132,w-12,46),choices[i],i==0)

func _interact(id: String) -> void:
	if bringing_pen:
		bringing_pen = false
		if id == "ji":
			_lend()
			return
	match id:
		"pens":
			if paid:
				_speak("文具架","你已经买好了一支"+pen+"。","收好笔",_explore)
			else:
				_options("文具架","阳光照在两支铅笔上，一支是海蓝色，一支是杏黄色。你想拿哪一支？",["海蓝铅笔","杏黄铅笔"],[_take_pen.bind("海蓝铅笔"),_take_pen.bind("杏黄铅笔")])
		"ji":
			if not met:
				met = true
				var intro := "是我的同班同学纪云月！我们还一起做过小组作业。" if 0 not in GameManager.friends.people else "纪云月拉开书包，又翻了翻小口袋。"
				GameManager.meet_partner(0)
				_speak("纪云月",intro+"\n她看向墙上的钟：“昨晚复习到很晚，今早把文具袋落家里了。我再找找，看有没有备用的笔。”","看看能做什么",_check_ready)
			elif not spare:
				_speak("纪云月","谢谢你！等考完试，我就把笔还给你。","点点头",_explore)
			elif phase > 0:
				_options("纪云月","她还在翻书包。你想起自己的书包里有一支备用铅笔。",["打开书包","先不打扰"],[_bag,_explore])
			else:
				_speak("纪云月","她把书包里的东西一件件摆好，还是没有找到笔。","看看文具架",_explore)
		"aduo":
			if phase == 1:
				_speak("阿朵","你的手一直攥着笔。想到马上要小测了，你现在是什么感觉？","想一想",_ask)
			elif phase == 2:
				_speak("阿朵","糖放在书包里啦。祝你小测顺利！","去教室",_enter_class)
			elif pen.is_empty():
				_speak("阿朵","要买笔吗？文具架就在那边，挑好了拿到柜台来吧。","去看看",_explore)
			elif not paid:
				_speak("阿朵","你选的是"+pen+"。把零钱放在收银盘里，就可以把笔装进书包啦。","付钱，收好铅笔",_pay)
			else:
				_speak("阿朵","听见了吗？旁边有个小朋友在翻书包。","去看看",_explore)
		"door":
			if phase == 2:
				_enter_class()
			elif phase == 1:
				_options("店门口","要离开了。先跟阿朵说说话，还是再看看纪云月？",["找阿朵","再等等"],[_walk_to.bind("aduo"),_explore])
			else:
				_speak("店门口",objective+"，再出发吧。","回到店里",_explore)
		"friend":
			prepared = true
			GameManager.remember_partner("talk")
			_remember("我和陈宇聊了聊，原来他也会紧张。")
			_speak("陈宇","我刚才也在担心会忘字呢。说出来以后，心里好像轻松了一点。","聊完了",_explore)
		"notes":
			_remember("我翻了复习本，想起昨晚练过的字。")
			_speak("复习本","铅笔写过的地方留下了浅浅的印子。你用手指在桌上又写了一遍昨天练过的字。","合上本子",_explore)
		"desk":
			if not unwrapped:
				_bag()
			else:
				_trace()
		"bench":
			_remember("我在孙浩旁边坐了一会儿。")
			_options("台阶旁","你坐在旁边。过了一会儿，孙浩低声说：“这次我考砸了。”",["想想怎么回应","再坐一会儿"],[_ask,_explore])
		"track":
			_options("操场边","你往操场走了几步，又回头看见孙浩低着头。他还坐在台阶上。",["想想怎么做","走回台阶"],[_ask,_walk_to.bind("bench")])
		"sun":
			_speak("孙浩","他用鞋尖拨着地上的小石子，轻轻说：“我复习了好几天，可还是考砸了……”","我想……",_ask)

func _walk_to(id: String) -> void:
	_explore()
	world.approach(id)

func _take_pen(kind: String) -> void:
	pen = kind
	_explore()

func _pay() -> void:
	if paid or pen.is_empty():
		return
	paid = true
	world.checkout = false
	_check_ready()

func _check_ready() -> void:
	if met and paid:
		_ask()
	else:
		_explore()

func _ask() -> void:
	var lift := world.camera_lift
	_clear()
	state = "choice"
	# Keep the live shop behind the practice, choices and replies.
	if world.room == 0:
		world.camera_lift = lift
		if phase == 0:
			world.focus_view(20.0)
	else:
		hide()
	ask.emit()

func _enter_class() -> void:
	world.enter(1)
	GameManager.meet_partner(2)
	_explore()

func _remember(text: String) -> void:
	if text not in logbook:
		logbook.append(text)

func _bag() -> void:
	_clear()
	state = "bag"
	box = UI.frame(hud,Rect2(170,102,620,396))
	UI.badge(box,"我的书包",Rect2(30,-19,146,42))
	var contents := [
		[Map.ITEMS[2],pen if not pen.is_empty() else "铅笔盒","已结账" if paid else ("等结账" if pen else "还没买笔")],
		[Map.ITEMS[2],"备用铅笔","可以借给同学" if spare else "借给了纪云月"],
		[Map.ITEMS[0],"今天会很好糖" if sugar else "小口袋","只剩下糖纸" if unwrapped else ("阿朵送的" if sugar else "空的")]
	]
	for i in 3:
		var y := 40+84*i
		var icon := TextureRect.new()
		icon.texture = contents[i][0]
		if i == 0 and pen != "":
			icon.modulate = Color("91cfff") if pen == "海蓝铅笔" else Color("ffcb5e")
		icon.texture_filter = TEXTURE_FILTER_NEAREST
		icon.position = Vector2(34,y)
		icon.size = Vector2(60,60)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if (i == 2 and not sugar) or (i == 0 and pen.is_empty()) or (i == 1 and not spare):
			icon.modulate.a = 0.25
		box.add_child(icon)
		UI.label(box,contents[i][1],Rect2(114,y,260,32),19)
		UI.label(box,contents[i][2],Rect2(114,y+30,270,29),16,UI.TEAL)
	if phase in [1,2] and spare and world.room == 0:
		_button(box,"借给纪云月",Rect2(387,132,198,44),_lend)
	if sugar and not unwrapped:
		_button(box,"剥开糖纸",Rect2(387,215,198,44),_unwrap)
	_button(box,"收起书包",Rect2(387,319,198,46),_explore,false)

func _lend() -> void:
	if world.foot.distance_to(world.targets.ji.point)>96:
		_explore()
		bringing_pen = true
		world.approach("ji")
		return
	spare = false
	world.lent = true
	GameManager.remember_partner("pen")
	_remember("我把备用笔借给了纪云月，她终于不用再翻书包了。")
	_speak("纪云月","“谢谢你！我还以为要没笔考试了。”她接过铅笔，拉好书包拉链。","收起书包",_explore)

func _unwrap() -> void:
	unwrapped = true
	_options("今天会很好糖","你把糖放进嘴里。不甜不酸，一股温暖的味道慢慢化开。想试试跟着糖纸上的光圈呼吸吗？",["跟着光圈试试","先收好糖纸"],[_breathe,_explore])

func _breathe() -> void:
	_clear()
	state = "breath"
	inhaling = false
	breath = 0
	box = UI.frame(hud,Rect2(160,102,640,396))
	UI.badge(box,"我的呼吸",Rect2(30,-16,160,42))
	_paper_layer(_ring)
	prompt = UI.label(box,"按住下方按钮或空格吸气，松开呼气。按自己的节奏来。",Rect2(35,236,570,60),18)
	var b := _button(box,"按住吸气",Rect2(307,320,296,50),_release)
	b.button_down.connect(_inhale)
	b.button_up.connect(_release)
	_button(box,"跳过",Rect2(36,320,128,50),_end_breath.bind(false),false)

func _ring() -> void:
	var r := 42+breath*51
	ink_layer.draw_circle(Vector2(320,133),r,Color("b2dfc5"))
	ink_layer.draw_arc(Vector2(320,133),r,0,TAU,64,UI.TEAL,3.0,true)
	ink_layer.draw_texture_rect(Map.ITEMS[0],Rect2(287,100,66,66),false)

func _inhale() -> void:
	if state == "breath":
		inhaling = true
		prompt.text = "慢慢吸气，准备好了就松开。"

func _release() -> void:
	if state == "breath" and inhaling:
		inhaling = false
		breath = maxf(breath,0.2)
		prompt.text = "轻轻呼气，让肩膀也放松下来。"

func _process(delta: float) -> void:
	if state != "breath" or not is_visible_in_tree():
		return
	if inhaling:
		breath = minf(1.0,breath+delta/3)
	elif breath > 0:
		breath = maxf(0,breath-delta/3.5)
		if breath <= 0:
			_end_breath(true)
			return
	ink_layer.queue_redraw()

func _end_breath(done: bool) -> void:
	if done:
		_remember("我跟着光圈试了一次慢慢吸气、轻轻呼气。")
		_speak("我","我已经复习过了，尽力就好。","收好糖纸",_explore)
	else:
		_explore()

func resume_after(question: int, selected: int) -> void:
	show()
	phase = question
	match phase:
		1:
			_explore()
		2:
			practice = selected
			sugar = true
			GameManager.remember_partner("sugar")
			_speak("阿朵",chapter_data.items[2].intro[0]+"\n她递给你一颗糖：“尝尝，免费的。这叫‘今天会很好糖’，有效期到放学。”","放进书包",_explore)
		3:
			world.enter(2)
			GameManager.meet_partner(1)
			if world.lent:
				spare = true
				GameManager.remember_partner("returned")
				_remember("考完试，她把笔还给了我。")
				_speak("纪云月","“"+GameManager.student_name("等一下")+"！你的笔！”纪云月从教室追出来。\n“谢谢你呀。下次你要是忘带文具，也可以来找我。”","把笔收回书包",_explore)
			else:
				_explore()
		4:
			social = selected
			world.reaction = selected
			if selected == 1:
				world.foot = Vector2(221,481)
				world.facing = 2
			else:
				world.foot = Vector2(530,417)
				world.facing = 3
			var line: String = ["你告诉孙浩自己也紧张过。孙浩抬起头：“我还以为只有我一个人会这样。”","你走向操场。回头看时，孙浩还坐在台阶上，低着头。","你拍拍孙浩：“下次加油。”他点点头，小声说：“嗯，我想先坐一会儿。”"][selected]
			_speak("台阶旁",line,"走下台阶",_done)

func _done() -> void:
	_clear()
	hide()
	reacted.emit()

func diary() -> String:
	var lines := PackedStringArray(["我在小店买了一支"+pen+"。"])
	for entry in logbook:
		lines.append(entry)
	lines.append(["我告诉孙浩，我考前也会紧张。","最后我走向了操场。","我拍了拍孙浩，给他加油。"][social])
	return "".join(lines)

func handle(event: InputEvent) -> bool:
	if state == "trace" and event.is_action_pressed("interact"):
		if trace_step<4:
			_stroke(trace_step)
		else:
			_ask()
	elif state == "breath" and event is InputEventKey and event.keycode == KEY_SPACE and not event.echo:
		if event.pressed:
			_inhale()
		else:
			_release()
	elif event is InputEventKey and event.keycode == KEY_B and event.pressed and not event.echo and state in ["bag","explore"]:
		if state == "bag":
			_explore()
		else:
			_bag()
	elif event.is_action_pressed("ui_cancel") and state == "bag":
		_explore()
	elif event.is_action_pressed("interact"):
		if state == "explore" and world.possible != "":
			world.approach(world.possible)
		elif state == "dialog" and menu.size() == 1:
			menu.front().pressed.emit()
	elif event is InputEventKey and event.pressed and not event.echo and state == "dialog" and event.keycode in [KEY_1,KEY_2] and event.keycode-KEY_1 < menu.size():
		menu[event.keycode-KEY_1].pressed.emit()
	else:
		return false
	return true
