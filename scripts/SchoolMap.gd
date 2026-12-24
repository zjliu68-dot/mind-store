extends Control

## Foot coordinates use the same 960 x 600 space as the illustrated maps.
signal reached(id: String)
signal nearby_changed(id: String)

const PEOPLE = preload("res://scripts/TeamworkStage.gd").PUPILS
const ADUO = preload("res://assets/characters/aduo.png")
const ART = [preload("res://assets/bg/store_interior.png"), preload("res://assets/bg/assessment/02_group_work.png"), preload("res://assets/bg/assessment/01_holiday_departure.png")]
const ITEMS = [preload("res://assets/props/candy_unlocked.png"),preload("res://assets/props/letter_unlocked.png"),preload("res://assets/props/pen_unlocked.png"),preload("res://assets/props/water_unlocked.png"),preload("res://assets/props/mint_unlocked.png")]
const UI = preload("res://scripts/JourneyUI.gd")
const CELL := 10
var grid := AStarGrid2D.new()
var targets := {}
var route := PackedVector2Array()
var foot := Vector2.ZERO
var facing := 0
var moving := false
var clock := 0.0
var room := -1
var active := false
var possible := ""
var destination := ""
var highlight: Array = []
var lent := false
var reaction := -1
var controls: Dictionary = {}
var camera_lift := 0.0
var lift_tween: Tween

func _ready() -> void:
	size = Vector2(960,600)
	texture_filter = TEXTURE_FILTER_NEAREST
	grid.region = Rect2i(0,0,96,60)
	grid.cell_size = Vector2.ONE*CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()

func _block(rect: Rect2i) -> void:
	grid.fill_solid_region(rect,true)

func _spot(id: String, title: String, anchor: Vector2, walk_to: Vector2, above := 99) -> void:
	targets[id] = {"label":title,"anchor":anchor,"point":walk_to}
	var tag := Button.new()
	UI.dress(tag,false)
	tag.add_theme_font_size_override("font_size",16)
	tag.text = title
	tag.size = Vector2(maxi(78,title.length()*17+32),34)
	tag.position = Vector2(anchor.x-tag.size.x/2,anchor.y-above)
	tag.focus_mode = FOCUS_NONE
	tag.pressed.connect(approach.bind(id))
	add_child(tag)
	controls[id] = tag

func enter(which: int) -> void:
	if room == which:
		return
	for tag in controls.values():
		remove_child(tag)
		tag.queue_free()
	controls.clear()
	targets.clear()
	_stop()
	room = which
	facing = 1
	grid.fill_solid_region(grid.region,true)
	match room:
		0:
			foot = Vector2(620,500)
			grid.fill_solid_region(Rect2i(10,19,76,34),false)
			_block(Rect2i(10,37,49,9)) # counter
			_block(Rect2i(29,33,10,5))
			_block(Rect2i(76,19,10,22)) # cooler
			_block(Rect2i(65,28,8,6))
			_spot("pens","文具架",Vector2(416,120),Vector2(420,230),-10)
			_spot("ji","纪云月",Vector2(690,310),Vector2(620,330),143)
			_spot("aduo","阿朵",Vector2(340,369),Vector2(340,470),135)
			_spot("door","去教室",Vector2(410,546),Vector2(410,510),59)
		1:
			foot = Vector2(140,500)
			grid.fill_solid_region(Rect2i(6,30,84,25),false)
			_block(Rect2i(24,31,48,22))
			_block(Rect2i(75,36,8,6))
			_spot("desk","我的座位",Vector2(480,446),Vector2(480,540),64)
			_spot("notes","复习本",Vector2(173,267),Vector2(160,330),70)
			_spot("friend","陈宇",Vector2(790,395),Vector2(790,460),139)
		2:
			foot = Vector2(280,480)
			grid.fill_solid_region(Rect2i(5,39,86,15),false)
			_block(Rect2i(57,38,10,5))
			_spot("sun","孙浩",Vector2(620,405),Vector2(540,420),143)
			_spot("bench","空台阶",Vector2(426,393),Vector2(430,405),73)
			_spot("track","操场",Vector2(140,513),Vector2(160,480),111)
	queue_redraw()

func set_goals(goals: Array) -> void:
	highlight = goals
	for key in controls:
		UI.dress(controls[key],key in goals)
		controls[key].add_theme_font_size_override("font_size",16)
	possible = ""
	_refresh_nearby()

func frame_dialog(talking: bool) -> void:
	# Lift the scene for low characters. Only the map moves, never the HUD.
	var offset := clampf(foot.y-340.0,0.0,201.0) if talking else 0.0
	if lift_tween:
		lift_tween.kill()
	if talking:
		lift_tween = create_tween()
		lift_tween.tween_property(self,"camera_lift",offset,0.18).set_trans(Tween.TRANS_SINE)
	else:
		camera_lift = 0.0

func enable(on: bool) -> void:
	active = on
	frame_dialog(false)
	for tag in controls.values():
		tag.visible = on
	if not on:
		_stop()
	queue_redraw()

func _stop() -> void:
	route.clear()
	destination = ""
	moving = false

func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p/CELL).round())

func _valid(p: Vector2) -> bool:
	var cell := _cell(p)
	return grid.is_in_boundsv(cell) and not grid.is_point_solid(cell)

func approach(id: String) -> void:
	if not active:
		return
	var point: Vector2 = targets[id].point
	if foot.distance_to(point) <= 46:
		_arrive(id)
		return
	_walk(point,id)

func _walk(point: Vector2,id := "") -> void:
	if not _valid(point):
		return
	route = grid.get_point_path(_cell(foot),_cell(point))
	destination = id

func _gui_input(event: InputEvent) -> void:
	if not active or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	for id in targets:
		var anchor: Vector2 = targets[id].anchor
		if Rect2(anchor-Vector2(50,92),Vector2(100,117)).has_point(event.position):
			approach(id)
			return
	_walk(event.position)

func _refresh_nearby() -> void:
	var nearest := ""
	var distance := 92.0
	for id in targets:
		var d := foot.distance_to(targets[id].point)
		if d < distance:
			distance = d
			nearest = id
	if nearest != possible:
		possible = nearest
		nearby_changed.emit(nearest)

func _arrive(id: String) -> void:
	_stop()
	var diff: Vector2 = targets[id].anchor-foot
	facing = (3 if diff.x>0 else 2) if absf(diff.x)>absf(diff.y) else (0 if diff.y>0 else 1)
	reached.emit(id)

func _process(delta: float) -> void:
	if not visible:
		return
	clock += delta
	queue_redraw()
	if not active:
		return
	var direction := Input.get_vector("move_left","move_right","move_up","move_down")
	var before := foot
	var travel := minf(0.05,delta)*286
	if direction.length_squared()>0:
		_stop()
		var dx := Vector2(direction.x*travel,0)
		var dy := Vector2(0,direction.y*travel)
		if _valid(foot+dx):
			foot += dx
		if _valid(foot+dy):
			foot += dy
	elif not route.is_empty():
		while travel>0 and not route.is_empty():
			var d := foot.distance_to(route[0])
			foot = foot.move_toward(route[0],travel)
			travel -= d
			if foot.is_equal_approx(route[0]):
				route.remove_at(0)
		if route.is_empty() and destination != "":
			_arrive(destination)
			return
	moving = not before.is_equal_approx(foot)
	if moving:
		var diff := foot-before
		facing = (3 if diff.x>0 else 2) if absf(diff.x)>absf(diff.y) else (0 if diff.y>0 else 1)
	_refresh_nearby()

func _actor(tex: Texture2D, at: Vector2, row: int, frame := 0, scale_px := 4) -> void:
	var p := at.round()
	draw_rect(Rect2(p-Vector2(30,5),Vector2(60,10)),Color("42271954"))
	var bob := roundf(sin(clock*3+p.x)*1.4)
	draw_texture_rect_region(tex,Rect2(p.x-8*scale_px,p.y-24*scale_px+bob,16*scale_px,24*scale_px),Rect2(16*frame,row*24,16,24))

func _draw() -> void:
	if room < 0:
		return
	draw_set_transform(Vector2(0,-roundf(camera_lift)))
	draw_texture_rect(ART[room],Rect2(-160,-40,1280,720),false)
	match room:
		0:
			for i in 5:
				draw_texture_rect(ITEMS[i],Rect2(134+128*i,72,52,52),false)
			_actor(ADUO,Vector2(340,371),0)
			_actor(PEOPLE[4],Vector2(690,310),0 if lent else 2,0 if lent else int(clock*4)%4)
			if lent:
				draw_texture_rect(ITEMS[2],Rect2(626,246,37,37),false)
			else:
				var y := 263+roundi(4*sin(clock*6))
				draw_rect(Rect2(634,y,39,48),Color("6e4334"))
				draw_rect(Rect2(638,y+5,31,39),Color("ce7649"))
				draw_rect(Rect2(643,y+19,21,15),Color("ffbc69"))
			draw_texture_rect_region(ART[0],Rect2(128,400,448,48),Rect2(72,110,112,12))
		1:
			_actor(PEOPLE[3],Vector2(790,395),2)
			draw_rect(Rect2(140,232,62,42),Color("815235"))
			draw_rect(Rect2(143,235,56,35),Color("f8edcb"))
			draw_rect(Rect2(170,235,3,35),Color("b89461"))
			for j in 3:
				for x in [148,178]:
					draw_rect(Rect2(x,242+8*j,17,3),Color("bb8b65"))
			draw_string(get_theme_default_font(),Vector2(407,196),"语 文 小 测 验",0,-1,23,Color("e3ecd8"))
		2:
			for i in 3:
				draw_rect(Rect2(326-i*16,335+i*24,408+i*32,24),Color("dbc8a9"))
				draw_rect(Rect2(326-i*16,353+i*24,408+i*32,7),Color("af9376"))
			_actor(PEOPLE[1],Vector2(620,405),2 if reaction in [0,2] else 0)
			# Shoes over the edge of the step.
			for sx in [601,623]:
				draw_rect(Rect2(sx,388,14,17),Color("614847"))
				draw_rect(Rect2(sx-3,401,18,9),Color("382f3a"))
			if reaction < 0:
				draw_string(get_theme_default_font(),Vector2(655,313),"……",0,-1,22,Color("533b31"))
	for i in range(0,route.size(),3):
		draw_circle(route[i],3,Color("fff0ad"))
	_actor(PEOPLE[0],foot,facing,int(clock*10)%4 if moving else 0)
	if active:
		for id in highlight:
			var tag: Button = controls[id]
			var pos := tag.position+Vector2(tag.size.x+15,17+sin(clock*4)*4)
			draw_colored_polygon(PackedVector2Array([pos+Vector2(-9,0),pos+Vector2(0,-12),pos+Vector2(9,0),pos+Vector2(0,12)]),Color("865333"))
			draw_colored_polygon(PackedVector2Array([pos+Vector2(-6,0),pos+Vector2(0,-8),pos+Vector2(6,0),pos+Vector2(0,8)]),Color("ffdc66"))
