extends Control

const Cast = preload("res://training/scripts/SchoolCast.gd")

## Small, reversible activities. Only the chapter controller commits an answer.
signal finished(entry: String)
signal sent(index: int)
const UI = preload("res://training/scripts/JourneyUI.gd")
const PEOPLE = preload("res://shared/scripts/TeamworkStage.gd").PUPILS
const INSPECT := {
	1: ["小测前的几分钟","点一点墙上的钟、书包和纪云月，看看她在担心什么。",[
		["看时间",Vector2(428,95),"分针又往前挪了一格。再过几分钟就要开始小测了。"],
		["书包",Vector2(667,324),"她把小夹层也翻遍了，只有橡皮和几张纸。"],
		["纪云月",Vector2(786,230),"“我明明记得放进去了……”她拉上拉链，又把它拉开。"]]],
	10: ["回到美术教室","你去接水时，教室里发生了什么？点一点现场，听听陈宇怎么说。",[
		["桌角",Vector2(271,238),"桌面边缘还湿着。我的模型原来就放在这里。"],
		["碎片",Vector2(412,286),"小房子的一边断了。我捧着两半屋顶，想起整整一周的功夫。"],
		["陈宇",Vector2(710,120),"他手里还拿着抹布。“对不起，我真没看见，擦桌子的时候胳膊碰到的。”"]]],
	15: ["画前的三处细节","展厅有点吵。点一点画和周围的人，听听刚才发生了什么。",[
		["画框",Vector2(269,96),"画签上写着吴子涵的名字。你们一起画过校园漫画，这一幅她准备了很久。"],
		["吴子涵",Vector2(600,238),"她低着头，脸色发白。手指紧紧攥着笔，画纸上却没有多出一笔。"],
		["路过的同学",Vector2(740,114),"“歪歪扭扭的，看不懂。”两个同学从画前走过，离她只有几步远。"]]]
}
const DRAFTS := {
	7:["给妈妈的信",["我不理你了","留下白纸","下次先问我"],"放到枕头下"],
	14:["给陈宇的纸条",["告诉他别碰","暂时不写","说说我的猜测"],"把纸条交给他"],
	23:["私聊 · 陈宇",["快删掉吧","我有点担心","开玩笑啦"],"发送私信"]
}
const ACTIONS := {
	6: [["塞进书包","等消气再写","马上写信"],"我会这样做"],
	16: [["留些空间","走近问问","请老师来"],"试试这个做法"],
	17: [["转身走开","坐下陪她","再问一次"],"试试这个做法"],
	24: [["不再过问","再说一句","结束聊天"],"这是我的想法"]
}
const FACTS := ["模型的一边摔断了。","我很心疼。","他就是故意的。"]
const BINS := ["看见的事实","心里的感受","还要核实的猜测"]
const COLORS := [Color("d76d47"),Color("6495bf"),Color("9c739e"),Color("5ca584"),Color("dca243")]
const FEELINGS := ["生气","难过","委屈","平静","说不清"]
var id: int
var item: Dictionary
var box: Panel
var message: Label
var proceed: Button
var skip_button: Button
var buttons: Array[Button] = []
var chosen: Array[int] = []
var selection := -1
var sentence := ""
var pieces: Array[Button] = []
var overlay: Control
var draft := false
var complete := false
var photo: Panel

func start(data: Dictionary, compose := false) -> void:
	item = data
	id = int(item.id)
	draft = compose
	size = Vector2(960,600)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	if draft and ACTIONS.has(id):
		_act()
	elif draft:
		_write()
	elif INSPECT.has(id):
		_inspect()
	else:
		match id:
			5: _feel()
			9: _reply()
			13: _sort()
			14: _repair()
			18: _painting()
			20: _group()

func _button(parent: Control,title: String,r: Rect2,cb: Callable,on := false) -> Button:
	var b := Button.new()
	UI.dress(b,on)
	b.add_theme_font_size_override("font_size",17)
	b.text = title
	b.position = r.position
	b.size = r.size
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _frame(title: String, line: String, height := 199) -> void:
	box = UI.frame(self,Rect2(38,574-height,884,height))
	UI.badge(box,title,Rect2(28,-23,maxi(150,title.length()*20+40),41))
	message = UI.label(box,line,Rect2(32,28,817,71),19)
	if not draft:
		skip_button = _button(box,"略过练习",Rect2(32,height-68,146,44),_finish.bind(false))
	proceed = _button(box,"继续",Rect2(621,height-68,228,44),_finish.bind(true),true)
	proceed.disabled = true

func _finish(record: bool) -> void:
	if complete:
		return
	complete = true
	if draft:
		sent.emit(selection)
	else:
		finished.emit(sentence if record else "")

func _tray(r: Rect2) -> Panel:
	var paper := Panel.new()
	paper.position = r.position
	paper.size = r.size
	paper.add_theme_stylebox_override("panel",UI.tile(Color("fff6df"),Color("674330"),4,4))
	add_child(paper)
	return paper

# The shop markers use the same 20 px camera lift as the conversation with Ji.
var shop_marks: Control

func follow_shop(world: Control) -> void:
	# The player may have met Ji before paying, so pan from the register first.
	var delta_y := 20.0 - float(world.camera_lift)
	shop_marks.position.y = delta_y
	if absf(delta_y) > 0.5:
		shop_marks.create_tween().tween_property(shop_marks,"position:y",0.0,0.18).set_trans(Tween.TRANS_SINE)

func _inspect() -> void:
	var data: Array = INSPECT[id]
	var hotspots: Array = []
	var marks: Control = self
	if id == 1:
		shop_marks = Control.new()
		shop_marks.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(shop_marks)
		marks = shop_marks
	match id:
		1: hotspots = [Rect2(540,79,75,75),Rect2(660,248,49,74),Rect2(709,214,71,108)]
		10: hotspots = [Rect2(243,198,160,125),Rect2(409,176,143,132),Rect2(710,158,112,164)]
		15: hotspots = [Rect2(372,67,220,94),Rect2(526,150,80,160),Rect2(709,160,104,145)]
	for k in 3:
		var hit := Button.new()
		hit.flat = true
		hit.focus_mode = FOCUS_NONE
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit.position = hotspots[k].position
		hit.size = hotspots[k].size
		hit.pressed.connect(_look.bind(k))
		marks.add_child(hit)
	_frame(data[0],data[1])
	for i in 3:
		var loc: Vector2 = data[2][i][1]
		var width := 110 if id == 1 else 134
		var b := _button(marks,data[2][i][0],Rect2(loc,Vector2(width,40)),_look.bind(i),true)
		if id == 1:
			var pointer := ColorRect.new()
			pointer.color = UI.TEAL
			pointer.size = Vector2(11,11)
			pointer.pivot_offset = Vector2(5.5,5.5)
			pointer.rotation = PI/4
			pointer.position = [Vector2(104,14),Vector2(13,-6),Vector2(-6,14)][i]
			pointer.mouse_filter = MOUSE_FILTER_IGNORE
			b.add_child(pointer)
		buttons.append(b)
	proceed.text = "说说我的想法"
	_count()

func _count() -> void:
	var l := UI.label(box,"已观察  0 / 3",Rect2(211,box.size.y-68,332,44),17,UI.TEAL)
	l.name = "Count"

func _look(i: int) -> void:
	message.text = INSPECT[id][2][i][2]
	if i not in chosen:
		chosen.append(i)
		UI.dress(buttons[i],false)
		if id == 1:
			buttons[i].get_child(0).hide()
		box.get_node("Count").text = "已观察  %d / 3" % chosen.size()
	proceed.disabled = false
	if chosen.size() == 3:
		sentence = {1:"我留意到纪云月看了钟，又把书包翻了一遍。",10:"我看过碎片，也听了陈宇的解释。",15:"我看了画，也听到了画前的议论。"}[id]

func _feel() -> void:
	_frame("心情瓶","妈妈看了我的日记。此刻，我心里装着什么？可以选好几种，再点一次就能取出来。")
	var tray := _tray(Rect2(265,88,430,233))
	overlay = Control.new()
	overlay.size = Vector2(146,185)
	overlay.position = Vector2(23,24)
	tray.add_child(overlay)
	overlay.draw.connect(_bottle)
	for i in FEELINGS.size():
		var x := 185+110*(i%2)
		var b := _button(tray,FEELINGS[i],Rect2(x,29+62*(i/2),104,49),_toggle.bind(i))
		buttons.append(b)
	proceed.text = "收好心情瓶"

func _bottle() -> void:
	var ink := Color("694536")
	for r in [Rect2(44,4,58,34),Rect2(26,30,94,18),Rect2(10,44,126,120),Rect2(22,162,102,10)]:
		overlay.draw_rect(r,ink)
	overlay.draw_rect(Rect2(50,10,46,33),Color("edd2aa"))
	overlay.draw_rect(Rect2(32,35,82,23),Color("c2e1da"))
	overlay.draw_rect(Rect2(16,49,114,110),Color("dfefdf"))
	for j in chosen.size():
		var h := mini(39,104/chosen.size())
		overlay.draw_rect(Rect2(16,159-h*(j+1),114,h),COLORS[chosen[j]])
	overlay.draw_rect(Rect2(26,56,8,59),Color("ffffff99"))
	overlay.draw_rect(Rect2(26,119,8,9),Color("ffffff99"))

func _toggle(i: int) -> void:
	if i in chosen:
		chosen.erase(i)
	else:
		chosen.append(i)
	UI.dress(buttons[i],i in chosen)
	overlay.queue_redraw()
	var words := PackedStringArray()
	for k in chosen:
		words.append(FEELINGS[k])
	proceed.disabled = chosen.is_empty()
	sentence = "我把“"+"、".join(words)+"”放进了心情瓶。"
	message.text = "你可以把几种心情放在一起。" if chosen.is_empty() else sentence+" 想换一种也可以。"

func _reply() -> void:
	_frame("第三天 · 书包里","收拾书包时，里面传来沙沙声。看看纸条藏在哪里。")
	var bag := _tray(Rect2(245,94,470,223))
	bag.add_theme_stylebox_override("panel",UI.tile(Color("bc764a"),UI.INK,4,4))
	UI.label(bag,"我的书包",Rect2(188,20,170,35),20,UI.CREAM)
	for i in 3:
		var b := _button(bag,["文具袋","内侧夹层","侧袋"][i],Rect2(24+143*i,86,135,100),_search.bind(i))
		buttons.append(b)
	proceed.text = "收好回信"

func _search(i: int) -> void:
	if i != 1:
		message.text = ["铅笔、橡皮……纸条不在这里。","", "水壶旁只有一张旧糖纸。再找找。"][i]
		buttons[i].disabled = true
		return
	for b in buttons:
		b.disabled = true
	var letter := _tray(Rect2(227,103,507,207))
	UI.label(letter,"宝贝，",Rect2(30,13,400,44),21,UI.TEAL)
	UI.label(letter,"对不起，妈妈不该没问你就翻你的日记。周末我们聊聊，好吗？",Rect2(30,53,444,87),20)
	UI.label(letter,"妈妈",Rect2(402,145,80,40),20,UI.TEAL)
	letter.position.y += 50
	letter.create_tween().tween_property(letter,"position:y",103.0,0.32)
	message.text = "纸条折了两折。你认出了妈妈的笔迹。"
	sentence = "我在书包夹层里找到了妈妈的回信。"
	proceed.disabled = false

func _sort() -> void:
	_frame("阿朵的卡片","先选一句话，再把它放进下方对应的位置。顺序由你决定。",280)
	message.size.y = 47
	for i in [2,0,1]:
		var b := _button(self,FACTS[i],Rect2(62+buttons.size()*284,208,266,60),_select_card.bind(i))
		b.set_meta("card",i)
		buttons.append(b)
	for i in 3:
		var bin := _button(box,BINS[i],Rect2(31+i*277,90,265,80),_place.bind(i),true)
		pieces.append(bin)
	proceed.text = "听听陈宇怎么说"

func _select_card(i: int) -> void:
	selection = i
	for b in buttons:
		UI.dress(b,b.get_meta("card") == i)
	message.text = "“%s”放在哪里？" % FACTS[i]

func _place(i: int) -> void:
	if selection < 0:
		message.text = "先从上面挑一句话。"
		return
	if i != selection:
		message.text = ["这件事能被相机拍下来。","这句话说的是我心里的滋味。","我没有看见模型摔下去的那一刻。"][selection]
		return
	for b in buttons:
		if b.get_meta("card") == i:
			b.hide()
	pieces[i].text = BINS[i]+"\n"+FACTS[i]
	pieces[i].disabled = true
	chosen.append(i)
	selection = -1
	message.text = "还剩 %d 张。可以从任意一张开始。" % (3-chosen.size())
	if chosen.size() == 3:
		message.text = "心疼是真的。至于他是不是故意的，可以再听听他的解释。"
		sentence = "我把看见的事、自己的感受和猜测分开了。"
		proceed.disabled = false

func _repair() -> void:
	_frame("美术课后 · 小屋修补台","选一块零件，再点小屋上对应的位置。你也可以把零件收好，等准备好了再修。")
	var tray := _tray(Rect2(172,88,616,236))
	for i in [1,2,0]:
		var b := _button(tray,["红瓦","窗框","木门"][i],Rect2(25,22+buttons.size()*67,164,53),_pick_part.bind(i))
		b.set_meta("part",i)
		buttons.append(b)
	var house := Panel.new()
	house.position = Vector2(286,85)
	house.size = Vector2(250,132)
	house.add_theme_stylebox_override("panel",UI.tile(Color("f1bd78"),UI.INK,4))
	tray.add_child(house)
	var spots := [Rect2(249,25,325,65),Rect2(307,119,86,65),Rect2(430,108,77,109)]
	for i in 3:
		pieces.append(_button(tray,["屋顶","窗户","入口"][i],spots[i],_fit.bind(i)))
	proceed.text = "收好小屋"

func _pick_part(i: int) -> void:
	selection = i
	for b in buttons:
		UI.dress(b,b.get_meta("part") == i)
	message.text = ["这块红瓦用来挡雨。","窗框里还嵌着一小片透明纸。","木门上有一枚小小的把手。"][i]

func _fit(i: int) -> void:
	if selection != i:
		message.text = "先从左边挑一个零件。" if selection < 0 else "这里对不上，看看另外两处。"
		return
	pieces[i].disabled = true
	pieces[i].text = ""
	pieces[i].add_theme_stylebox_override("disabled",UI.tile([Color("c45c43"),Color("82c8cb"),Color("955b3b")][i],UI.INK,4))
	var detail := ColorRect.new()
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.color = [Color("9c422d"),Color("e7f6df"),Color("efc674")][i]
	detail.position = [Vector2(7,47),Vector2(41,3),Vector2(13,55)][i]
	detail.size = [Vector2(311,5),Vector2(4,59),Vector2(8,8)][i]
	pieces[i].add_child(detail)
	if i == 1:
		var cross := detail.duplicate() as ColorRect
		cross.position = Vector2(3,31)
		cross.size = Vector2(80,4)
		pieces[i].add_child(cross)
	for b in buttons:
		if b.get_meta("part") == i:
			b.disabled = true
	selection = -1
	chosen.append(i)
	message.text = "咔哒。还差 %d 块。" % (3-chosen.size())
	if chosen.size() == 3:
		sentence = "我把三块零件装回了小屋。"
		message.text = "小屋又站稳了，屋顶上还留着一道细细的接缝。"
		proceed.disabled = false

func _painting() -> void:
	_frame("画里的故事","你和吴子涵一起看画。点一点画里的事物，听听她想画的是什么。")
	var canvas := _tray(Rect2(253,84,454,243))
	canvas.add_theme_stylebox_override("panel",UI.tile(Color("a5cdd2"),UI.INK,5,4))
	canvas.draw.connect(func():
		canvas.draw_circle(Vector2(327,63),41,Color("ffe196"))
		for i in 37:
			var h := 102+roundi(sin(i*0.28)*25)
			canvas.draw_rect(Rect2(5+i*12,h,12,237-h),Color("71a277"))
			canvas.draw_rect(Rect2(5+i*12,164+sin(i*0.5)*10,12,32),Color("438474"))
			canvas.draw_rect(Rect2(5+i*12,184,12,53),Color("40766e"))
	)
	var coords := [Vector2(304,51),Vector2(46,116),Vector2(165,187)]
	for i in 3:
		buttons.append(_button(canvas,["太阳","小山","水面"][i],Rect2(coords[i],Vector2(102,38)),_listen.bind(i)))
	proceed.text = "回到画展"
	proceed.disabled = false

func _listen(i: int) -> void:
	UI.dress(buttons[i],true)
	message.text = ["“那天放学，太阳就要落下去了。我想把那一点光留住。”","“我和奶奶常常走那条山路。它真的有这么多弯。”","“水里的山歪歪扭扭的，因为风吹过来了。”"][i]
	sentence = "我听吴子涵讲了她画里的故事。"

func _group() -> void:
	_frame("班级活动群","群里突然热闹起来了。点开同班同学陈宇发的照片，看看群里的动静。")
	photo = _tray(Rect2(145,84,670,245))
	photo.add_theme_stylebox_override("panel",UI.tile(Color("eaf0e6"),UI.INK,4,3))
	Cast.add_portrait(photo,"陈宇",Cast.HAPPY,Vector2(25,8),40)
	UI.label(photo,"陈宇    大家快来看，睡得也太夸张了！",Rect2(77,11,570,36),18,UI.TEAL)
	buttons.append(_button(photo,"点开照片",Rect2(25,55,280,164),_read_chat.bind(0)))
	buttons.append(_button(photo,"同学们    哈哈哈……",Rect2(328,65,311,52),_read_chat.bind(1)))
	buttons.append(_button(photo,"查看回复",Rect2(438,167,201,48),_read_chat.bind(2),true))
	proceed.text = "想想他的感受"

func _snapshot() -> void:
	# Small fictional class photo, deliberately anonymous.
	var pic := Control.new()
	pic.position = Vector2(6,6)
	pic.size = Vector2(268,152)
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	buttons[0].add_child(pic)
	pic.draw.connect(func():
		pic.draw_texture_rect_region(preload("res://assets/bg/assessment/02_group_work.png"),Rect2(0,0,268,152),Rect2(48,17,190,100))
		pic.draw_rect(Rect2(0,0,268,152),Color("fff1cf44"))
		pic.draw_rect(Rect2(30,105,209,30),Color("8a5a3f"))
		pic.draw_rect(Rect2(30,105,209,18),Color("e9b577"))
		pic.draw_rect(Rect2(140,63,45,46),Color("457c80"))
		pic.draw_rect(Rect2(89,91,110,23),Color("669ba5"))
		pic.draw_rect(Rect2(75,87,39,22),Color("ffd3a9"))
		pic.draw_rect(Rect2(92,46,67,51),Color("553932"))
		pic.draw_rect(Rect2(86,52,59,38),Color("553932"))
		pic.draw_rect(Rect2(92,65,36,26),Color("ffdab0"))
		pic.draw_rect(Rect2(96,75,15,4),Color("553932"))
		pic.draw_rect(Rect2(118,53,33,19),Color("553932"))
		pic.draw_string(get_theme_default_font(),Vector2(161,44),"Z  z",0,-1,22,UI.INK)
	)

func _read_chat(i: int) -> void:
	message.text = ["照片里，一位同学正趴在课桌上睡觉。发照片的是陈宇。","几条笑声一条接一条。照片里的同学平时很安静，很少发消息。","照片里的同学没有回复。只看这条记录，还不知道他有什么感受。"][i]
	if i == 0 and i not in chosen:
		buttons[0].text = ""
		_snapshot()
	if i not in chosen:
		chosen.append(i)
	proceed.disabled = 0 not in chosen
	if chosen.size() == 3:
		sentence = "我看了群里的消息，发现照片里的同学一直没有说话。"

func _act() -> void:
	var spec: Array = ACTIONS[id]
	_frame("我想试试",item.prompt,239)
	message.size.y = 77
	for i in 3:
		var title: String = spec[0][i]
		var button := _button(box,title,Rect2(33+i*276,109,262,48),_edit.bind(i))
		buttons.append(button)
	proceed.text = spec[1]
	_button(box,"再看情境",Rect2(32,171,146,44),_edit.bind(-1))

func _write() -> void:
	var spec: Array = DRAFTS[id]
	_frame(spec[0],item.prompt,251)
	message.size.y = 54
	for i in 3:
		var b := _button(box,spec[1][i],Rect2(32+277*i,92,264,56),_edit.bind(i))
		buttons.append(b)
	proceed.text = spec[2]
	_button(box,"重新起草",Rect2(32,183,146,44),_edit.bind(-1))
	var tray := _tray(Rect2(178,88,604,186))
	var who := "给妈妈" if id == 7 else ("陈宇  ·  仅在游戏中发送" if id == 23 else "给陈宇")
	UI.label(tray,who,Rect2(27,13,557,39),18,UI.TEAL)
	var line := ColorRect.new()
	line.position = Vector2(26,56)
	line.size = Vector2(549,2)
	line.color = Color("e9c595")
	tray.add_child(line)
	overlay = UI.label(tray,"",Rect2(27,63,552,110),19)
	_edit(-1)

func _edit(i: int) -> void:
	selection = i
	proceed.disabled = i < 0
	for k in 3:
		UI.dress(buttons[k],i == k)
	if ACTIONS.has(id):
		message.text = item.prompt if i < 0 else item.options[i]
		return
	var body: Label = overlay as Label
	body.text = "选一种说法，先读一遍。还可以改主意。" if i < 0 else str(item.options[i])
	if id == 14 and i == 1:
		proceed.text = "先收起纸条"
	else:
		proceed.text = DRAFTS[id][2]
