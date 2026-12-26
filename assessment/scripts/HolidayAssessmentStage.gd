extends Control

const MEETING := "res://assets/bg/assessment/01_holiday_discussion.png"
const EMPTY_TABLE := "res://assets/bg/assessment/01_holiday_empty_table.png"
const DEPARTURE := "res://assets/bg/assessment/01_holiday_departure.png"
const BEACH := "res://assets/bg/assessment/01_holiday_beach.png"
const CAMP := "res://assets/bg/assessment/01_holiday_camp.png"
const ACTORS := {
	"player": "res://assets/characters/player.png",
	"fangyao": "res://assets/characters/fangyao.png",
	"friend": "res://assets/characters/wangyinuo.png",
	"sunhao": "res://assets/characters/sunhao.png",
	"friend2": "res://assets/characters/xulele.png",
}

var _scene: TextureRect
var _actors: Dictionary = {}
var _motion: Tween
var _moving := {}
var _place := ""
var _time := 0.0
var _elapsed := 0.0
var _frame := 0
var _beat_token := 0
var _seated: Dictionary = {}


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene = TextureRect.new()
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scene.stretch_mode = TextureRect.STRETCH_SCALE
	_scene.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scene)
	_scene.draw.connect(_draw_weather)
	for name in ["friend","friend2","sunhao","fangyao","player"]:
		var actor := TextureRect.new()
		actor.size = Vector2(48, 72)
		actor.draw.connect(_draw_legs.bind(actor, name))
		actor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		actor.stretch_mode = TextureRect.STRETCH_SCALE
		actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		actor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var atlas := AtlasTexture.new()
		atlas.atlas = load(ACTORS[name]) as Texture2D
		atlas.region = Rect2(0, 0, 16, 24)
		actor.texture = atlas
		add_child(actor)
		if name == "player":
			actor.draw.connect(func(): preload("res://shared/scripts/StoryLabels.gd").paint(actor,"你",Vector2(24,-15)))
		_actors[name] = actor
		_seated[name] = false
	show_beat(-1)


func show_beat(item_index: int) -> void:
	_beat_token += 1
	if _motion:
		_motion.kill()
	_moving.clear()
	_set_scene(DEPARTURE if item_index == 5 else (EMPTY_TABLE if item_index <= 0 else MEETING))
	for id in _actors:
		_actors[id].visible = item_index != 5 or id in ["player", "sunhao"]
		_pose(id, item_index in [-1,0,1,2,3,4] and id in ["player","fangyao"])
	_positions({"player":Vector2(306,113), "fangyao":Vector2(606,113),
		"friend":Vector2(390,58), "friend2":Vector2(522,58), "sunhao":Vector2(696,116)})
	match item_index:
		-1, 0:
			_pose("player", false)
			_actors.player.position = Vector2(155,133)
			if item_index == 0:
				_walk({"player":Vector2(260,116)}, 0.95)
				_motion.chain().tween_property(_actors.player,"position",Vector2(306,113),0.28)
				_motion.chain().tween_callback(_pose.bind("player",true))
		1:
			_imagine(_beat_token)
		2:
			_pose("friend",false,3)
			_pose("friend2",false,2)
		3:
			_walk({"friend":Vector2(375,44),"friend2":Vector2(535,44)},0.75)
		4:
			_positions({"friend":Vector2(375,44),"friend2":Vector2(535,44)})
			_pose("friend",false,3)
			_pose("friend2",false,2)
		5:
			_positions({"player":Vector2(255,138),"sunhao":Vector2(315,131)})
			_walk({"player":Vector2(480,138),"sunhao":Vector2(540,131)},2.8)


func _positions(points: Dictionary) -> void:
	for id in points:
		_actors[id].position = points[id]


func _pose(id: String, sitting: bool, row := 0, frame := 0) -> void:
	var actor: TextureRect = _actors[id]
	_seated[id] = sitting
	if sitting:
		row = 3 if id == "player" else 2
	var h := 17 if sitting else 24
	actor.size = Vector2(48,h*3)
	(actor.texture as AtlasTexture).region = Rect2(frame*16,row*24,16,h)
	actor.queue_redraw()


# Bent knees and shoes extend inward from the two bench seats.
func _draw_legs(actor: TextureRect, id: String) -> void:
	if not _seated.get(id,false):
		return
	actor.draw_set_transform(Vector2(0 if id == "player" else 48,0),0,Vector2(3 if id == "player" else -3,3))
	actor.draw_rect(Rect2(4,17,12,3),Color("333343"))
	actor.draw_rect(Rect2(5,17,10,2),Color("53536a"))
	actor.draw_rect(Rect2(12,19,4,4),Color("393746"))
	actor.draw_rect(Rect2(12,22,6,2),Color("30272a"))
	actor.draw_rect(Rect2(13,23,5,1),Color("f4e3cf"))
	actor.draw_set_transform(Vector2.ZERO)


func _walk(points: Dictionary, duration: float) -> void:
	_motion = create_tween()
	for id in points:
		_moving[id] = 3 if points[id].x > _actors[id].position.x else 2
		_motion.parallel().tween_property(_actors[id],"position",points[id],duration)
	_motion.finished.connect(func():
		for id in _moving:
			if not _seated[id]:
				_pose(id,false,_moving[id])
		_moving.clear())


func _set_scene(path: String) -> void:
	_place = path
	_time = 0
	var crop := AtlasTexture.new()
	crop.atlas = load(path)
	crop.region = Rect2(0, 38, 320, 96)
	_scene.texture = crop
	_scene.queue_redraw()


func _imagine(token: int) -> void:
	await get_tree().create_timer(0.7).timeout
	for path in [BEACH,CAMP]:
		if token != _beat_token:
			return
		for actor in _actors.values():
			actor.hide()
		_set_scene(path)
		await get_tree().create_timer(2.8).timeout
	if token == _beat_token:
		_set_scene(MEETING)
		for actor in _actors.values():
			actor.show()


func _process(delta: float) -> void:
	_time += delta
	if _place in [BEACH,CAMP]:
		_scene.queue_redraw()
	_elapsed += delta
	if _elapsed >= 0.14:
		_elapsed = 0
		_frame = (_frame+1)%4
		for id in _moving:
			if not _seated[id]:
				_pose(id,false,_moving[id],_frame)


func _draw_weather() -> void:
	if _place not in [BEACH,CAMP]:
		return
	_scene.draw_set_transform(Vector2(0,-38*size.y/96),0,size/Vector2(320,96))
	if _place == BEACH:
		for i in range(12):
			var wave := _time*3+i*1.7
			var x := 145+(i*31)%114+roundi(5*sin(wave))
			var y := 84+(i*7)%24+roundi(2*cos(wave))
			_scene.draw_rect(Rect2(x,y,7+roundi(5*cos(wave)),1),Color(1,1,0.94,0.65+0.3*sin(wave)))
		for i in range(3):
			var bird := Vector2(145+roundi(_time*19)+i*12,55+i*4)
			for j in [-1,1]:
				_scene.draw_line(bird,bird+Vector2(j*4,roundi(2*sin(_time*9+i))),Color("53696b"),1)
	else:
		for i in range(16):
			var x := 70+(i*23)%180
			var y := 115+(i*11)%16
			var sway := roundi(2*sin(_time*4+i))
			_scene.draw_line(Vector2(x,y),Vector2(x+sway,y-4),Color("719454"),1.5)
		for i in range(3):
			var p := Vector2(104+i*51+roundi(10*sin(_time*2+i)),83+i*12+roundi(5*cos(_time*3+i)))
			var wing := 1+roundi(abs(sin(_time*10+i))*2)
			for side in [-1,1]:
				_scene.draw_rect(Rect2(p+Vector2(side*wing,-2),Vector2(2,3)),Color("ffdb84"))
			_scene.draw_rect(Rect2(p,Vector2(1,3)),Color("674938"))


