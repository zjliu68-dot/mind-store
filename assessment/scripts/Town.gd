extends Control

const UI = preload("res://assessment/scripts/StoryUI.gd")
const MAP = preload("res://assessment/art/town.png")
const Cast = preload("res://assessment/scripts/SummerCast.gd")
var pedestrians := Node2D.new()
var player = Cast.new()
var friend = Cast.new()
var walker = Cast.new()

func place_student(parent,student,role:int,feet:Vector2,zoom:float):
	student.role = role
	student.position = feet
	student.scale = Vector2.ONE*zoom
	student.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(student)
const PLACES = ["樱花公园","学校","公交站","礼堂","我的家","便利店","河边","小伙伴"]
const FEET = [Vector2(166,201),Vector2(480,186),Vector2(712,312),Vector2(800,190),Vector2(480,426),Vector2(198,318),Vector2(220,482),Vector2(536,308)]
const TAGS = [Vector2(163,85),Vector2(480,95),Vector2(811,263),Vector2(800,95),Vector2(480,481),Vector2(105,270),Vector2(220,514)]
const AREAS = [Rect2(18,194,925,26),Rect2(450,175,60,236),Rect2(773,174,54,26),Rect2(151,170,33,32),Rect2(186,296,539,34),Rect2(346,278,259,66),Rect2(447,402,65,26),Rect2(221,421,247,14),Rect2(203,437,39,157),Rect2(522,424,118,14)]
const FLAVOR = ["门上挂着一把星星锁。等你集齐五段小镇故事，再来看看吧。","你靠在桥边，看见两条小鱼从荷叶底下钻过去。","我刚从公园回来，花落了我一书包！你今天想先去哪儿？"]
var occluders: Array[Polygon2D] = []
var grid := AStarGrid2D.new()
var pos := Vector2(480,314)
var path := PackedVector2Array()
var target := -1
var near := -1
var face := 0
var clock := 0.0
var walking := false
var modal: ColorRect
var prompt: Button
var hud: Control
var completed: Dictionary
var stories: Array
var leaving := false
var unlocked := false
var delivery: Button
var invited := false


func _ready() -> void:
	GameManager.set_input_locked(false)
	GameManager.set_experience_mode(GameManager.MODE_ASSESSMENT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	var progress_path = UI.demo_path()
	completed = GameManager.load_assessment_progress(GameManager.ASSESSMENT_PROGRESS_PATH if progress_path.is_empty() else progress_path).get("stories",{})
	stories = JSON.parse_string(FileAccess.get_file_as_string("res://assessment/data/dcsej_full.json")).stories
	grid.region = Rect2i(0,0,160,100)
	grid.cell_size = Vector2(6,6)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in 160:
		for y in 100:
			grid.set_point_solid(Vector2i(x,y),not _road(Vector2(x,y)*6))
	add_child(pedestrians)
	pedestrians.y_sort_enabled = true
	place_student(pedestrians,walker,4,Vector2(300,210),1.65)
	place_student(pedestrians,friend,5,Vector2(553,303),1.65)
	place_student(pedestrians,player,int(GameManager.assessment_avatar==UI.GIRL),GameManager.assessment_spawn,1.75)
	player.visible = GameManager.assessment_avatar!=null
	for layer in FRONT:
		var mask := Polygon2D.new()
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for point in layer[1]:
			var vertex := Vector2(point[0],point[1])
			points.append(vertex)
			uv.append(vertex*Vector2(MAP.get_size())/Vector2(960,600))
		mask.texture = MAP
		mask.polygon = points
		mask.uv = uv
		add_child(mask)
		occluders.append(mask)
	hud = Control.new()
	hud.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(self,hud,Rect2(0,0,960,600))
	UI.button(hud,Rect2(14,12,95,35),"‹  首页",_home)
	UI.button(hud,Rect2(796,12,150,35),"纪念册   %d / 5" % completed.size(),_book)
	var summary = preload("res://assessment/scripts/AbilityChart.gd").summary(stories,completed)
	unlocked = !summary.is_empty()
	if unlocked:
		delivery = UI.button(hud,Rect2(309,12,296,35),"阿朵的来信  ·  拆开看看",_read_mail)
		if GameManager.has_meta("town_invited") or GameManager.has_meta("letter_read"):
			_invited()

		UI.button(hud,Rect2(630,12,151,35),"小镇成长手账",show_chart.bind(summary))
	for i in TAGS.size():
		var done := i < 5 and completed.has(stories[i].id)
		var b := UI.button(hud,Rect2(TAGS[i]-Vector2(51,16),Vector2(102,32)),("心愿便利店" if unlocked and i==5 else ("✓ " if done else "")+PLACES[i]),_go.bind(i),not done and !(unlocked and i==5))
		b.add_theme_font_size_override("font_size",15)
	prompt = UI.button(hud,Rect2(295,546,370,40),"",_interact)
	prompt.hide()
	pos = GameManager.assessment_spawn
	set_process_unhandled_input(true)
	if GameManager.assessment_avatar == null:
		_choose()

func _road(p: Vector2) -> bool:
	if (p-Vector2(480,300)).length() < 104:
		return true
	for r in AREAS:
		if r.has_point(p):
			return true
	return (p-Vector2(466,412)).length()<24 or (p-Vector2(226,437)).length()<18 or (p-Vector2(516,414)).length()<23

func _popup(rect: Rect2) -> Panel:
	_close()
	modal = ColorRect.new()
	modal.color = Color("211c23a6")
	UI.place(self,modal,Rect2(0,0,960,600))
	return UI.panel(modal,rect)

func _close() -> void:
	path.clear()
	target = -1
	walking = false
	if modal:
		modal.queue_free()
		modal = null

func _choose() -> void:
	hud.hide()
	var p := _popup(Rect2(202,85,556,430))
	UI.label(p,Rect2(0,25,556,45),"今天，你想用哪个形象？",26)
	UI.label(p,Rect2(0,73,556,25),"心灵便利店   /   小镇故事",15,UI.RUST)
	for i in 2:
		var actor: Texture2D = [UI.BOY,UI.GIRL][i]
		var b := UI.button(p,Rect2(52+234*i,120,216,218),"",_start.bind(actor),true)
		place_student(b,Cast.new(),i,Vector2(108,158),4.7)
		UI.label(b,Rect2(0,165,216,38),["男生","女生"][i],20,UI.TEAL)
	UI.button(p,Rect2(196,361,164,41),"返回首页",_home)

func _start(actor: Texture2D) -> void:
	clock = 0
	GameManager.assessment_avatar = actor
	player.role = int(actor==UI.GIRL)
	player.queue_redraw()
	player.show()
	pos = Vector2(480,314)
	_close()
	hud.show()

	if "--team-direct" in OS.get_cmdline_user_args():
		_enter(1)
	elif "--move-direct" in OS.get_cmdline_user_args():
		_enter(2)
	elif "--festival-direct" in OS.get_cmdline_user_args():
		_enter(3)
	elif "--birthday-direct" in OS.get_cmdline_user_args():
		_enter(4)

func show_chart(data):
	_close()
	var chart = preload("res://assessment/scripts/AbilityChart.gd").new()
	modal = chart
	add_child(chart)
	chart.setup(data,completed,stories)
	chart.accepted.connect(_invited)
	chart.tree_exiting.connect(func():
		if modal==chart:
			modal=null
	)

func _read_mail():
	show_chart(preload("res://assessment/scripts/AbilityChart.gd").summary(stories,completed))
	modal.letter()

func _invited():
	_close()
	if GameManager.has_meta("town_invited"):
		GameManager.remove_meta("town_invited")
	if invited:
		return
	invited = true
	GameManager.set_meta("letter_read",true)
	delivery.pressed.disconnect(_read_mail)
	delivery.text = "去广场左边的心愿便利店  ›"
	delivery.pressed.connect(_go.bind(5))
	if near==5:
		_shop()

func _shop():
	var card = _popup(Rect2(204,159,552,282))
	UI.label(card,Rect2(0,24,552,36),"心愿便利店",24,UI.TEAL)
	var fresh = GameManager.student.is_empty()
	UI.label(card,Rect2(0,76,552,30),"邀请信上的星星亮了。玻璃门后，竟然是一片操场。",17)
	UI.label(card,Rect2(0,117,552,32),"阿朵：“穿过这扇门，来明珠小学找我吧！”" if fresh else "阿朵：“还记得门那边的你吗？我在店里等你。”",18,UI.RUST)
	UI.label(card,Rect2(0,158,552,26),"小镇故事已保存，进店后可以继续之前的旅程。" if !fresh else "把邀请信贴在门上，听听门铃会不会响。",15)
	UI.button(card,Rect2(68,207,190,44),"再逛逛",_close,true)
	UI.button(card,Rect2(283,207,200,44),"贴上邀请信" if fresh else "穿过星光门",_train).grab_focus()

func _train():
	if leaving or not unlocked or not invited or near!=5:
		return
	leaving = true
	GameManager.assessment_spawn = pos
	_close()
	hud.hide()
	var portal = preload("res://assessment/scripts/StarDoor.gd").new()
	UI.place(self,portal,Rect2(0,0,960,600))
	await portal.arrived
	GameManager.set_experience_mode(GameManager.MODE_TRAINING)
	if GameManager.student.is_empty():
		GameManager.set_meta("town_look",int(GameManager.assessment_avatar==UI.BOY))
		GameManager.change_scene_with_fade(GameManager.FITTING_ROOM,true)
	else:
		GameManager.change_scene_with_fade("res://shared/scenes/Main.tscn" if GameManager.opening_seen else "res://shared/scenes/Opening.tscn",true)

func _book() -> void:
	var p := _popup(Rect2(198,66,564,468))
	UI.label(p,Rect2(0,18,564,45),"小镇纪念册   ·   %d / 5"%completed.size(),24)
	for i in 5:
		var mark:String = ["旅行折页","漫画影印页","送别画纪念卡","小鸡徽章","愿望卡"][i] if completed.has(stories[i].id) else "去看看"
		var inspect = i in [1,2,3,4] and completed.has(stories[i].id)
		UI.button(p,Rect2(32,79+i*60,500,50),"%s    ·    %s      %s"%[PLACES[i],UI.TITLES[i],mark],_keepsake.bind(i) if inspect else _go.bind(i),true)
	UI.button(p,Rect2(185,395,194,46),"收起纪念册",_close)

func _keepsake(i:int):
	var card = _popup(Rect2(211,100,538,400))
	UI.label(card,Rect2(0,18,538,48),UI.TITLES[i]+"  ·  纪念册",25,UI.TEAL)
	UI.keepsake(card,i,int(completed.get(stories[i].id,{}).get("card_style",0)))
	UI.button(card,Rect2(55,318,196,46),"返回纪念册",_book,true)
	UI.button(card,Rect2(287,318,196,46),"前往故事地点",_go.bind(i))

func _home() -> void:
	leaving = true
	GameManager.change_scene_with_fade("res://shared/scenes/Home.tscn")

func _go(i: int) -> void:
	_close()
	_route(FEET[i])
	target = i

func _route(point: Vector2) -> void:
	target = -1
	var start := Vector2i((pos/6).round())
	var end := Vector2i((point/6).round())
	if not grid.is_in_boundsv(end) or grid.is_point_solid(end):
		return
	path = grid.get_point_path(start,end)

func _interact() -> void:
	if near < 0 or modal:
		return
	var i := near
	if i==5 and unlocked:
		if not invited:
			_read_mail()
		else:
			_shop()
		return
	var p := _popup(Rect2(185,179,590,242))
	UI.label(p,Rect2(0,26,590,32),PLACES[i],18,UI.RUST)
	if i < 5:
		UI.label(p,Rect2(0,69,590,46),UI.TITLES[i],24)
		var done := completed.has(stories[i].id)
		if done:
			UI.label(p,Rect2(0,119,590,26),"已完成，再次完成将更新本篇记录。",15)
		UI.button(p,Rect2(306,164,200,47),"重新体验" if done else "进入故事  ›",_enter.bind(i))
		UI.button(p,Rect2(84,164,200,47),"再逛逛",_close,true)
	else:
		UI.label(p,Rect2(20,68,550,68),FLAVOR[i-5],17).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UI.button(p,Rect2(202,164,186,45),"继续散步",_close)

func _enter(i: int) -> void:
	leaving = true
	GameManager.assessment_spawn = pos
	GameManager.selected_assessment_story = stories[i].id
	GameManager.change_scene_with_fade("res://assessment/scenes/SummerStory.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if leaving:
		return
	if modal:
		if event.is_action_pressed("ui_cancel") and hud.visible:
			_close()
		return
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E):
		_interact()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_M:
		_book()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pt := get_local_mouse_position()
		for i in FEET.size():
			if pt.distance_to(FEET[i]-Vector2(0,20)) < 31:
				_go(i)
				return
		for i in TAGS.size():
			if (i==4 and pt.y>411 and absf(pt.x-480)<100) or pt.distance_to(TAGS[i]) < 72 or (i == 2 and Rect2(844,266,105,70).has_point(pt)):
				_go(i)
				return
		_route(pt)

func _process(delta: float) -> void:
	clock += delta
	var distance := fmod(clock*32,680)
	walker.position.x = 300+minf(distance,680-distance)
	walker.facing = 1 if distance<340 else -1
	walker.pose = "walk"
	friend.facing = -1 if sin(clock)>0 else 0
	player.position = pos.round()
	player.facing = [0,2,-1,1][face]
	player.pose = "walk" if walking and !modal else ""
	queue_redraw()
	for i in occluders.size():
		occluders[i].visible = pos.y <= FRONT[i][0]
	if leaving or modal:
		return
	var dir := Input.get_vector("move_left","move_right","move_up","move_down")
	var old := pos
	var step := 154.0*minf(delta,0.045)
	if dir != Vector2.ZERO:
		if get_viewport().gui_get_focus_owner():
			get_viewport().gui_release_focus()
		path.clear()
		target = -1
		for axis in [Vector2(dir.x,0),Vector2(0,dir.y)]:
			var to: Vector2 = pos+axis*step
			if _road(to) and _road((to/6).round()*6):
				pos = to
	elif not path.is_empty():
		pos = pos.move_toward(path[0],step)
		if pos == path[0]:
			path.remove_at(0)
	var d := pos-old
	walking = d.length() > 0.01
	if walking:
		face = (3 if d.x>0 else 2) if absf(d.x)>absf(d.y) else (0 if d.y>0 else 1)
	near = -1
	for i in FEET.size():
		if pos.distance_to(FEET[i]) < 42:
			near = i
			break
	prompt.visible = near >= 0
	if near >= 0:
		prompt.text = "E   ·   "+("心愿便利店" if near==5 and unlocked else (UI.TITLES[near] if near<5 else PLACES[near]))
	if path.is_empty() and target >= 0:
		if near == target:
			_interact()
		target = -1

# Foot positions determine depth. Repaint the foreground silhouettes with
# exactly the same UVs as the base map so the background never moves.
const FRONT = [
	[290, [[285,216],[303,216],[300,230],[288,230]]],
	[290, [[651,216],[669,216],[666,230],[654,230]]],
	[525, [[374,472],[418,416],[520,416],[520,402],[537,402],[537,416],[573,416],[575,474],[374,474]]],
	[456, [[277,448],[282,430],[298,426],[303,417],[322,417],[335,425],[339,446],[316,462],[285,461]]],
	[460, [[556,463],[569,431],[590,415],[616,419],[630,436],[618,466]]],
	[291, [[207,257],[213,234],[227,222],[245,220],[254,232],[270,242],[269,264],[252,279],[240,279],[240,292],[231,292],[231,280],[216,274]]],
	[291, [[573,251],[579,232],[591,226],[601,211],[616,209],[628,222],[637,236],[637,263],[624,275],[612,278],[612,291],[605,291],[605,278],[586,271]]]
]

func _draw() -> void:
	draw_texture_rect(MAP,Rect2(0,0,960,600),false)
	for i in 21:
		var at := Vector2(44+fmod(i*119+clock*11,243),30+fmod(i*47+clock*19,184))
		draw_rect(Rect2(at.round(),Vector2(5,3)),Color("ffdad9"))
	for lamp in [Vector2(294,221),Vector2(660,221),Vector2(211,374),Vector2(745,374)]:
		draw_circle(lamp,11+sin(clock*2),Color("ffef9970"))
	draw_string(ThemeDB.fallback_font,Vector2(542,252),"···",HORIZONTAL_ALIGNMENT_LEFT,-1,20,UI.INK)
	if not path.is_empty():
		draw_arc(path[-1],8,0,TAU,16,UI.TEAL,3)
	if GameManager.assessment_avatar:
		if near == -1 and not modal and clock < 13:
			draw_style_box(UI.box(UI.INK,UI.INK,0,6),Rect2(288,550,384,36))
			draw_string(ThemeDB.fallback_font,Vector2(288,574),"方向键 / WASD 移动    ·    点击地点前往    ·    M 纪念册",HORIZONTAL_ALIGNMENT_CENTER,384,14,UI.PAPER)





