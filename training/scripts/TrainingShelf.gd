extends CanvasLayer

var save_path := ""
const UI = preload("res://training/scripts/JourneyUI.gd")
const CANDY = preload("res://assets/props/candy_unlocked.png")
const MAIL = preload("res://assets/props/letter_unlocked.png")
const MINT = preload("res://assets/props/mint_unlocked.png")
const Pet = preload("res://training/scripts/Tuantuan.gd")
var mascot := Control.new()
var bar := Control.new()
var shade: ColorRect
var board: Panel
var selected := -1
var slots: Array[Button] = []
var items: Array[Button] = []
var caption: Label
var diary: Label
var journal := {}

func _ready() -> void:
	name = "TrainingShelf"
	layer = 8
	bar.size = Vector2(960,600)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	var entry := _button(bar,"校园故事地图",Rect2(22,510,152,49),_campus)
	UI.label(bar,"团团带你去",Rect2(56,397,132,36),17,UI.CREAM)
	mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mascot.position = Vector2(78,-14)
	entry.add_child(mascot)
	mascot.draw.connect(_draw_companion)
	entry.tooltip_text = "和团团一起找同学，收集三颗星星"
	_hotspot(Rect2(68,435,62,70),_campus)
	# Keep the five original keyboard interactions available alongside direct clicks.
	for prop in get_tree().get_nodes_in_group("story_prop"):
		_hotspot(Rect2(prop.global_position-Vector2(43,30),Vector2(86,88)),prop.interacted.emit)
	_hotspot(Rect2(763,450,175,58),_open)
	_button(bar,"学生证 · 换装",Rect2(762,38,176,44),_wardrobe,false)
	_refresh()

func _wardrobe() -> void:
	if not GameManager.is_input_locked and not DialogueManager.is_active():
		GameManager.change_scene_with_fade(GameManager.FITTING_ROOM,true)

func _hotspot(rect: Rect2, action: Callable) -> void:
	var hit := Button.new()
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.position = rect.position
	hit.size = rect.size
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.pressed.connect(action)
	bar.add_child(hit)

func _button(parent: Control, msg: String, rect: Rect2, action: Callable, green := true) -> Button:
	var b := Button.new()
	UI.dress(b,green)
	b.focus_mode = Control.FOCUS_NONE
	b.position = rect.position
	b.size = rect.size
	b.text = msg
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _draw_companion() -> void:
	mascot.draw_set_transform(Vector2.ZERO,0,Vector2(3,3))
	Pet.paint(mascot,Vector2.ZERO,Time.get_ticks_msec()*0.001,6 in GameManager.campus_stars)

func _process(_delta: float) -> void:
	mascot.queue_redraw()

func _campus() -> void:
	if not GameManager.is_input_locked and not DialogueManager.is_active():
		preload("res://training/scripts/Campus.gd").show_stories_on_arrival = true
		GameManager.change_scene_with_fade("res://training/scenes/Campus.tscn",true)

func _refresh() -> void:
	for node in bar.get_children():
		if node.name == "RackButton":
			bar.remove_child(node)
			node.queue_free()
	var count := 5-GameManager.display_slots.count(-1)
	var waiting := GameManager.training_stamps.size()-count
	var title := "纪念架  %d / 5" % count if waiting == 0 else "%d 件待摆放" % waiting
	var switch := _button(bar,title,Rect2(763,510,175,49),_open,waiting>0)
	switch.name = "RackButton"
	switch.tooltip_text = "查看手记，布置纪念架"
	var shelf := Panel.new()
	shelf.position = Vector2(0,-50)
	shelf.size = Vector2(175,50)
	shelf.add_theme_stylebox_override("panel",UI.tile(Color("704538"),Color("d69a59"),3))
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	switch.add_child(shelf)
	for j in 5:
		var pos := Vector2(8+j*32,8)
		var id := GameManager.display_slots[j]
		if id >= 0:
			_icon(shelf,id,pos,32)
		else:
			_rect(shelf,pos+Vector2(8,27),Vector2(16,3),Color("a77351"))
	_lights(shelf,Vector2(35,-10),52)

func _rect(parent: Control, pos: Vector2, extent: Vector2, color: Color) -> void:
	var r := ColorRect.new()
	r.position = pos
	r.size = extent
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)

func _lights(parent: Control, start: Vector2, spacing: int) -> void:
	for i in 3:
		var p := start+Vector2(i*spacing,0)
		var lit := i+6 in GameManager.campus_stars
		_rect(parent,p-Vector2(2,14),Vector2(4,14),UI.INK)
		for k in [10,8]:
			var tint := UI.INK if k==10 else (Color("ffe06a") if lit else Color("aa8f78"))
			_rect(parent,p-Vector2(4,k),Vector2(8,k*2),tint)
			_rect(parent,p-Vector2(k,4),Vector2(k*2,8),tint)
		if lit:
			_rect(parent,p-Vector2(3,3),Vector2(6,6),Color.WHITE)

func _icon(parent: Control, id: int, pos: Vector2, extent: int) -> void:
	var icon := TextureRect.new()
	icon.position = pos
	icon.size = Vector2(16,16)
	icon.scale = Vector2.ONE*extent/16.0
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(icon)
	if id in [0,1,4]:
		icon.texture = [CANDY,MAIL,null,null,MINT][id]
	elif id == 2:
		_rect(icon,Vector2(2,7),Vector2(12,8),UI.INK)
		_rect(icon,Vector2(3,7),Vector2(10,7),UI.GOLD)
		for i in 7:
			_rect(icon,Vector2(7-i,1+i),Vector2(2+i*2,1),Color("ce5a3c"))
		_rect(icon,Vector2(6,9),Vector2(4,5),UI.TEAL)
	else:
		_rect(icon,Vector2(0,1),Vector2(16,14),UI.INK)
		_rect(icon,Vector2(1,2),Vector2(14,12),UI.GOLD)
		_rect(icon,Vector2(2,3),Vector2(12,10),Color("486489"))
		_rect(icon,Vector2(6,4),Vector2(2,6),UI.CREAM)
		_rect(icon,Vector2(4,6),Vector2(6,2),UI.CREAM)
		_rect(icon,Vector2(11,9),Vector2(2,2),UI.GOLD)

func _open() -> void:
	if shade or GameManager.is_input_locked or DialogueManager.is_active():
		return
	GameManager.set_input_locked(true)
	shade = ColorRect.new()
	shade.color = Color("2015269d")
	shade.size = bar.size
	add_child(shade)
	board = UI.frame(shade,Rect2(54,58,852,490))
	UI.badge(board,GameManager.student_name("我")+"的纪念架",Rect2(28,-21,298,44))
	_button(board,"收好",Rect2(720,18,105,43),_close)
	var rack := Panel.new()
	rack.position = Vector2(35,83)
	rack.size = Vector2(782,135)
	rack.add_theme_stylebox_override("panel",UI.tile(Color("92573c"),UI.INK,4,5))
	board.add_child(rack)
	_lights(rack,Vector2(233,-9),158)
	caption = UI.label(board,"",Rect2(43,223,775,47),18,UI.TEAL)
	diary = UI.label(board,"",Rect2(46,375,757,88),17)
	for i in 5:
		var b := _button(rack,"",Rect2(21+i*150,18,140,99),_place.bind(i),false)
		slots.append(b)
		var owned: bool = GameManager.TRAINING_TITLES[i] in GameManager.training_stamps
		var item := _button(board,"",Rect2(45+i*154,273,145,91),_select.bind(i),false)
		items.append(item)
		item.disabled = not owned
		if owned:
			_icon(item,i,Vector2(47,3),48)
			var label := UI.label(item,GameManager.KEEPSAKES[i],Rect2(0,49,145,35),17)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			item.text = "完成后获得\n"+GameManager.TRAINING_TITLES[i]
			item.add_theme_font_size_override("font_size",16)
	_load_journal()
	_update_slots()
	_select_next()

func _load_journal() -> void:
	if not FileAccess.file_exists(GameManager.REFLECTION_PATH):
		return
	var records = JSON.parse_string(FileAccess.get_file_as_string(GameManager.REFLECTION_PATH))
	if records is Array:
		for rec in records:
			if rec is Dictionary and rec.get("mode") == "training_v2":
				journal[rec.get("story","")] = str(rec.get("diary","")).replace("\n"," ")

func _update_slots() -> void:
	for j in 5:
		var b := slots[j]
		for child in b.get_children():
			b.remove_child(child)
			child.queue_free()
		var id := GameManager.display_slots[j]
		b.text = "空位" if id == -1 else ""
		if id >= 0:
			_icon(b,id,Vector2(32,11),76)

func _select_next() -> void:
	for i in 5:
		if not items[i].disabled and i not in GameManager.display_slots:
			_select(i)
			return
	selected = -1
	caption.text = "点下面的纪念物，再点上面的格子来摆放。点架上的物品可以收回。" if not GameManager.training_stamps.is_empty() else "五个空位，等我装进五段校园回忆。"
	diary.text = "去校园或店里挑一个故事，写完手记就能领到第一件纪念物。投篮、浇花和找鱼还能点亮架子上的三盏星星灯！" if GameManager.training_stamps.is_empty() else "点下面的纪念物，翻翻那天的手记。"

func _select(i: int) -> void:
	selected = i
	caption.text = "拿起了「"+GameManager.KEEPSAKES[i]+"」！点上面任意一格摆放，也可以和别的物品换位置。"
	var title: String = GameManager.TRAINING_TITLES[i]
	var line: String = journal.get(title,"我在这段故事里收下了一枚印章。")
	diary.text = "《"+title+"》  "+(line.left(97)+"…" if line.length()>97 else line)
	for k in 5:
		items[k].modulate = Color.WHITE if k==i else Color("ddcfbd")

func _place(j: int) -> void:
	var rack := GameManager.display_slots
	if selected == -1 and rack[j] < 0:
		return
	var old := rack.find(selected) if selected >= 0 else -1
	if old != -1:
		rack[old] = rack[j]
	rack[j] = selected
	GameManager.save_game(save_path)
	_update_slots()
	_refresh()
	for item in items:
		item.modulate = Color.WHITE
	_select_next()
	if not rack.has(-1):
		diary.text = "五件纪念物摆齐啦！阿朵正在柜台等我，一起去关灯打烊吧。"

func _close() -> void:
	slots.clear()
	items.clear()
	shade.queue_free()
	shade = null
	GameManager.set_input_locked(false)

func _input(event: InputEvent) -> void:
	if shade and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
