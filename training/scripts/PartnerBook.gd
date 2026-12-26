extends CanvasLayer

const UI = preload("res://training/scripts/JourneyUI.gd")
const D = preload("res://training/scripts/PartnerData.gd")
const Cast = preload("res://training/scripts/SchoolCast.gd")
const Pet = preload("res://training/scripts/Tuantuan.gd")
const POINTS := [Vector2(92,179),Vector2(275,121),Vector2(458,179),Vector2(485,310),Vector2(354,426),Vector2(179,426),Vector2(55,310)]
const CENTER := Vector2(273,274)
var host: Node
var allowed: Callable
var travel: Callable
var entry: Button
var shade: ColorRect
var paper: Panel
var notice: Button
var mode_before: int
var selected := 6
var tab := 1
var first_row := 0
var filter_id := -1
var gift: Panel
var tick := 0.0

func attach(owner_node: Node, pos: Vector2, can_open: Callable, go := Callable()) -> void:
	name = "PartnerBook"
	layer = 16
	process_mode = PROCESS_MODE_ALWAYS
	host = owner_node
	allowed = can_open
	travel = go
	host.add_child(self)
	entry = _button(self,"伙伴册  P",Rect2(pos,Vector2(112,40)),open_book,true)
	GameManager.partner_added.connect(_introduce)

func _button(parent: Node, title: String, rect: Rect2, cb: Callable, on := false) -> Button:
	var b := Button.new()
	UI.dress(b,on)
	b.add_theme_font_size_override("font_size",16)
	b.text = title
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _process(delta: float) -> void:
	tick += delta
	entry.visible = not shade and allowed.call()
	if is_instance_valid(notice):
		notice.visible = entry.visible and not (host.name == "TrainingJourney" and host.get("mode") in ["practice","draft"])
	if is_instance_valid(gift):
		gift.visible = entry.visible
	if paper:
		paper.get_child(0).queue_redraw()

func welcome() -> void:
	if GameManager.friends.welcomed:
		return
	var holder := Control.new()
	add_child(holder)
	gift = UI.frame(holder,Rect2(12,192,324,173))
	UI.label(gift,"团团送你一本伙伴册！",Rect2(22,13,285,36),20,UI.TEAL)
	UI.label(gift,"按 P 看看我认识了谁，点头像找回忆。",Rect2(22,48,281,53),16)
	_button(gift,"翻开看看",Rect2(18,112,140,40),open_book,true)
	_button(gift,"收进书包",Rect2(167,112,139,40),_accept)

func _accept() -> void:
	if is_instance_valid(gift):
		gift.get_parent().queue_free()
		gift = null
		GameManager.friends.welcomed = true
		GameManager.friends.remember("gift")
		GameManager.save_game(GameManager.partner_save_path)

func _introduce(id: int) -> void:
	if is_instance_valid(notice):
		notice.queue_free()
	selected = id
	notice = _button(self,"        "+D.NAMES[id]+"  ·  "+D.ROLES[id]+"   ›",Rect2(20,74,296,52),_profile.bind(id))
	_avatar(notice,id,Vector2(33,26),42)
	var timer := notice.create_tween()
	timer.tween_interval(3.4)
	timer.tween_callback(notice.queue_free)

func _profile(id: int) -> void:
	selected = id
	tab = 0
	open_book()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	if shade:
		get_viewport().set_input_as_handled()
		if not event.echo and event.keycode in [KEY_P,KEY_ESCAPE]:
			close_book()
	elif event.keycode == KEY_P and not event.echo and allowed.call():
		get_viewport().set_input_as_handled()
		open_book()

func open_book() -> void:
	if shade or not allowed.call():
		return
	_accept()
	if is_instance_valid(notice):
		notice.queue_free()
	mode_before = host.process_mode
	host.process_mode = Node.PROCESS_MODE_DISABLED
	entry.hide()
	shade = ColorRect.new()
	shade.size = Vector2(960,600)
	shade.color = Color("211629ac")
	shade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(shade)
	if selected not in GameManager.friends.people:
		selected = 6
	_page(tab)

func close_book() -> void:
	if not shade:
		return
	host.process_mode = mode_before
	remove_child(shade)
	shade.queue_free()
	shade = null
	paper = null
	entry.show()

func _avatar(parent: Control, id: int, at: Vector2, extent: int) -> void:
	if id == 6:
		var pet := Control.new()
		pet.position = at+Vector2(0,extent*0.46)
		pet.scale = Vector2.ONE*extent/21.0
		pet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(pet)
		pet.draw.connect(func(): Pet.paint(pet,Vector2.ZERO,0,6 in GameManager.campus_stars))
	else:
		Cast.add_portrait(parent,D.NAMES[id],Cast.CALM,at-Vector2.ONE*extent/2,extent)

func _page(which: int) -> void:
	tab = which
	if paper:
		shade.remove_child(paper)
		paper.queue_free()
	paper = UI.frame(shade,Rect2(25,42,910,518))
	paper.get_child(0).draw.connect(_lines)
	paper.get_child(0).gui_input.connect(_line_click)
	UI.label(paper,"我的伙伴册",Rect2(30,13,160,46),23,UI.TEAL)
	UI.label(paper,"%d / 7" % GameManager.friends.people.size(),Rect2(171,15,66,42),17)
	for i in 3:
		_button(paper,["人物档案","关系地图","共同回忆"][i],Rect2(254+i*148,15,139,41),_switch.bind(i),tab==i)
	_button(paper,"收起  P",Rect2(776,15,111,41),close_book)
	if tab == 2:
		_memories()
	else:
		_people()

func _switch(which: int) -> void:
	filter_id = -1
	first_row = 0
	_page(which)

func _select(id: int) -> void:
	selected = id
	_page(tab)

func _people() -> void:
	for i in 7:
		var known: bool = i in GameManager.friends.people
		var at: Vector2 = POINTS[i] if tab==1 else Vector2(113+int(i/4)*258,125+i%4*101)
		var span := Vector2(99,87) if tab==1 else Vector2(240,86)
		var b := _button(paper,"",Rect2(at-span/2+Vector2(14 if tab==1 else 35,0),span),_select.bind(i),selected==i)
		b.disabled = not known
		if not known:
			b.text = "？" if tab==1 else "？    等待相遇"
			continue
		var tint := UI.CREAM if selected==i else UI.INK
		if tab==1:
			_avatar(b,i,Vector2(49,31),54)
			var l := UI.label(b,D.NAMES[i],Rect2(0,55,99,28),16,tint)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			_avatar(b,i,Vector2(43,43),67)
			UI.label(b,D.NAMES[i],Rect2(85,8,136,35),20,tint)
			UI.label(b,D.ROLES[i],Rect2(85,42,136,33),16,tint)
	if tab == 1:
		for id in GameManager.friends.people:
			var pos := CENTER.lerp(POINTS[id],0.52)+Vector2(14,0)
			var keys := _keys(id)
			var action := _select.bind(id) if keys.is_empty() else _show_notes.bind(id)
			var marker := _button(paper,"",Rect2(pos-Vector2(17,17),Vector2(34,34)),action)
			marker.tooltip_text = D.ROLES[id]
			if keys.is_empty():
				marker.text = "·"
			else:
				_sticker(marker,keys[0],Vector2(4,4),26)

		var me := UI.label(paper,"我",Rect2(237,298,100,30),17,UI.TEAL)
		me.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.label(paper,"点头像看关系，点连线上的贴纸读回忆。",Rect2(96,468,459,36),16,UI.TEAL)
	else:
		UI.label(paper,"七位伙伴都认识啦！" if GameManager.friends.people.size()==7 else "和他们见面，\n就能点亮头像啦。",Rect2(332,380,210,87),18,UI.TEAL)
	_detail()

func _detail() -> void:
	var card := Panel.new()
	card.position = Vector2(576,77)
	card.size = Vector2(310,415)
	card.add_theme_stylebox_override("panel",UI.tile(Color("fffaf0"),Color("c28756"),3,2))
	paper.add_child(card)
	_avatar(card,selected,Vector2(61,64),91)
	UI.label(card,D.NAMES[selected],Rect2(124,22,160,42),25)
	UI.label(card,D.ROLES[selected],Rect2(124,66,181,34),17,UI.TEAL)
	UI.label(card,D.BIOS[selected],Rect2(22,114,266,107),17)
	var peers: Array[String] = []
	if selected in [0,1,2]:
		for j in [0,1,2]:
			if j != selected and j in GameManager.friends.people:
				peers.append(D.NAMES[j])
	var info: String = "故事线索  ·  "+D.PLACES[selected]
	if peers.size()>0:
		info = "同组伙伴  ·  "+"、".join(peers)
	UI.label(card,info,Rect2(22,217,273,62),16,UI.TEAL)
	_button(card,"共同回忆  ·  %d" % _keys(selected).size(),Rect2(20,288,270,44),_show_notes.bind(selected),true)
	if travel.is_valid():
		var title: String = ["去找纪云月","去找孙浩","去找陈宇","去画展找吴子涵","去红邮筒看家里的故事","去便利店找阿朵","和团团看地图"][selected]
		_button(card,title,Rect2(20,346,270,44),_go)
	else:
		UI.label(card,"回到校园后，可以请团团带路。",Rect2(22,339,268,60),16)

func _go() -> void:
	close_book()
	travel.call(D.ROUTES[selected])

func _keys(id: int) -> Array:
	var result := []
	for key in GameManager.friends.notes:
		if id < 0 or D.NOTES[key][0] == id:
			result.push_front(key)
	return result

func _show_notes(id: int) -> void:
	selected = id
	filter_id = id
	first_row = 0
	_page(2)

func _sticker(parent: Control,key: String,pos: Vector2,extent: int) -> void:
	var img := TextureRect.new()
	img.texture = load("res://assets/props/"+D.NOTES[key][1]+"_unlocked.png")
	img.position = pos
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.size = Vector2.ONE*extent
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(img)

func _turn(step: int) -> void:
	first_row += step
	_page(2)

func _memories() -> void:
	var keys := _keys(filter_id)
	var title: String = "我们的故事" if filter_id<0 else "我和"+D.NAMES[filter_id]
	UI.label(paper,title+"   ·   %d 段回忆" % keys.size(),Rect2(42,71,520,47),21,UI.TEAL)
	if filter_id>=0:
		_button(paper,"查看全部",Rect2(724,75,147,38),_switch.bind(2))
	if keys.is_empty():
		_avatar(paper,selected,Vector2(455,221),108)
		var l := UI.label(paper,"这里留给我们一起经历的事。\n去故事里走一走吧！",Rect2(160,302,590,92),20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in range(first_row,mini(first_row+3,keys.size())):
		var data: Array = D.NOTES[keys[i]]
		var y := 129+(i-first_row)*104
		_sticker(paper,keys[i],Vector2(50,y+13),58)
		UI.label(paper,D.NAMES[data[0]]+"   ·   "+data[2],Rect2(131,y,700,33),18,UI.TEAL)
		UI.label(paper,data[3],Rect2(131,y+34,731,57),17)
	if first_row > 0:
		_button(paper,"上一页",Rect2(37,450,134,41),_turn.bind(-3))
	if first_row+3 < keys.size():
		_button(paper,"下一页",Rect2(736,450,134,41),_turn.bind(3))

func _lines() -> void:
	var c := paper.get_child(0) as Panel
	c.draw_line(Vector2(18,60),Vector2(878,60),Color("dbb481"),2)
	if tab!=1:
		return
	c.draw_set_transform(Vector2(7,-7))
	for i in GameManager.friends.people:
		var a: Vector2 = POINTS[i]
		c.draw_dashed_line(CENTER,a,UI.TEAL if selected==i else Color("b28b61"),4 if selected==i else 2,7)
		if i == selected:
			c.draw_circle(CENTER.lerp(a,fmod(tick*0.46,1.0)),5,UI.GOLD)
		if selected in [0,1,2] and i in [0,1,2] and selected!=i:
			c.draw_dashed_line(POINTS[selected],a,Color("dd8a43"),3,6)
	c.draw_circle(CENTER,58,UI.GOLD)
	c.draw_circle(CENTER,54,Color("bee2ce"))
	c.draw_texture_rect_region(GameManager.student_texture(),Rect2(CENTER-Vector2(36,48),Vector2(72,84)),GameManager.Student.region(0))
	c.draw_set_transform(Vector2.ZERO)


func _line_click(event: InputEvent) -> void:
	if tab != 1 or not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var p: Vector2 = event.position - Vector2(7,-7)
	if p.distance_to(CENTER)<54:
		return
	for i in GameManager.friends.people:
		if Geometry2D.get_closest_point_to_segment(p,CENTER,POINTS[i]).distance_to(p)<12:
			_select(i)
			return
	if selected in [0,1,2]:
		for i in [0,1,2]:
			if i != selected and i in GameManager.friends.people and Geometry2D.get_closest_point_to_segment(p,POINTS[selected],POINTS[i]).distance_to(p)<10:
				_select(i)
				return
