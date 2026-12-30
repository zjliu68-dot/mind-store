extends Control

const ROOM = preload("res://assets/bg/assessment/02_group_work.png")
const PUPILS = [
	preload("res://assets/characters/player.png"),
	preload("res://assets/characters/sunhao.png"),
	preload("res://assets/characters/fangyao.png"),
	preload("res://assets/characters/wangyinuo.png"),
	preload("res://assets/characters/jiyunyue.png")
]
const INK = Color("49382f")
const PAPER = Color("fff6df")
var beat := -1
var t := 0.0

func _ready() -> void:
	clip_contents = true
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE

func show_beat(index: int) -> void:
	beat = index
	t = 0
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if t > 3.0:
		set_process(false)

func _tag(label: String, center: Vector2) -> void:
	preload("res://shared/scripts/StoryLabels.gd").paint(self,label,center)

func _person(id: int, x: int, y: int, label: String, row := 0, raise_delay := -1.0) -> void:
	var pos := Vector2(x,y)
	draw_rect(Rect2(x+6,y+68,36,5),Color("60422555"))
	var actor: Texture2D = PUPILS[id]
	if GameManager.is_assessment_mode() and GameManager.assessment_avatar:
		if id == 0:
			actor = GameManager.assessment_avatar
		elif actor == GameManager.assessment_avatar:
			actor = preload("res://assets/characters/xulele.png")
	draw_texture_rect_region(actor,Rect2(pos,Vector2(48,72)),Rect2(0,row*24,16,24))
	if raise_delay >= 0.0 and t >= raise_delay:
		_raised_arm(id, pos, t - raise_delay)
	if label != "":
		_tag(label,pos+Vector2(24,-14))

# Draw on the same three-pixel grid as the body, starting inside the shoulder.
func _raised_arm(id: int, origin: Vector2, elapsed: float) -> void:
	var sleeves := [Color("579cbe"), Color("698b62"), Color("aa82a5"), Color("b66d66"), Color("ac9560")]
	var frame := mini(2, int(elapsed * 11))
	var elbows: Array[Vector2] = [Vector2(15,16), Vector2(15,13), Vector2(14,11)]
	var hands: Array[Vector2] = [Vector2(16,13), Vector2(16,9), Vector2(15,5)]
	var shoulder := origin + Vector2(12,14)*3
	var elbow := origin + elbows[frame]*3
	var hand := origin + hands[frame]*3
	_pixel_arm_segment(shoulder, elbow, sleeves[id])
	_pixel_arm_segment(elbow, hand, Color("efc399"))
	draw_rect(Rect2(hand-Vector2(3,3),Vector2(9,9)), INK)
	draw_rect(Rect2(hand,Vector2(6,6)), Color("ffe0bd"))

func _pixel_arm_segment(start: Vector2, end: Vector2, color: Color) -> void:
	var steps := maxi(1, roundi(start.distance_to(end)/3))
	for i in range(steps+1):
		var p := start.lerp(end, float(i)/steps).snapped(Vector2(3,3))
		draw_rect(Rect2(p-Vector2(3,3),Vector2(9,9)), INK)
	for i in range(steps+1):
		var p := start.lerp(end, float(i)/steps).snapped(Vector2(3,3))
		draw_rect(Rect2(p,Vector2(3,3)), color)


func _draw() -> void:
	draw_texture_rect(ROOM,Rect2(0,-132,960,540),false)
	if beat <= 0:
		_person(4,451,53,"")
		_person(0,232,134,"你",1)
		_person(1,152,116,"",1,0.4 if beat == 0 else -1.0)
		_person(2,680,128,"",1,0.9 if beat == 0 else -1.0)
		_person(3,755,111,"",1,1.3 if beat == 0 else -1.0)
		if beat == 0:
			_tag("老师",Vector2(475,40))
		return
	var laugh := roundi(5*abs(sin(t*11))) if beat == 3 and t > 1 and t < 2.6 else 0
	_person(0,183,135,"你",3)
	_person(1,251,121,"佩佩",3 if beat != 2 else 2)
	_person(2,395,55-laugh,"萌萌",0,0.3 if beat == 1 else -1.0)
	_person(3,511,55,"安安")
	if beat == 1:
		_person(4,690,126,"",2)
		preload("res://shared/scripts/StoryLabels.gd").paint(self,"画的部分我来吧",Vector2(324,48),"aside")
	else:
		_comic()
		if beat == 3 and laugh > 0:
			preload("res://shared/scripts/StoryLabels.gd").paint(self,"哈哈",Vector2(473,78-laugh),"speech")
		if beat == 5:
			preload("res://shared/scripts/StoryLabels.gd").paint(self,"…",Vector2(275,75),"speech")

func _comic() -> void:
	var slide := 0 if beat > 3 else roundi(190*pow(1-clampf(t*3,0,1),3))
	draw_set_transform(Vector2(646+slide,59))
	draw_rect(Rect2(5,5,172,158),Color("48362866"))
	draw_rect(Rect2(0,0,172,158),PAPER)
	draw_rect(Rect2(7,7,158,144),INK,false,2)
	_tag("草图 · 佩佩" if beat == 2 else "草图 · 你",Vector2(86,24))
	var lines := [
		[54,58,64,64],[59,50,54,12],[67,44,38,8],
		[61,65,50,50],[70,79,6,7],[96,79,6,7],[81,105,11,3],
		[71,122,30,12],[61,128,11,12],[101,128,11,12]
	]
	if beat == 2:
		lines.append_array([[77,85,18,7],[67,90,39,14],[73,101,27,5]])
	else:
		for x in [17,116]:
			lines.append_array([[x+6,59,28,61],[x,67,40,45],[x+10,120,19,7],[x+13,76,14,24]])
	var progress := 1.0 if beat > 3 else clampf((t-0.32)*1.4,0,1)
	var count := int(progress*lines.size())
	for i in range(count):
		var b: Array = lines[i]
		var rect := Rect2(b[0],b[1],b[2],b[3])
		draw_rect(rect,Color("735545") if i < 3 else (INK if i in [4,5,6] else Color("efbf97")))
		if beat == 2 and i >= 10:
			draw_rect(rect,Color("dc8261"))
			if i == 11:
				for nostril in [74,92]:
					draw_rect(Rect2(nostril,98,6,4),INK)
		if beat >= 3 and i in [13,17]:
			draw_rect(rect,Color("df926f"))
		if i == 3 or (beat >= 3 and i in [13,17]):
			draw_rect(rect,INK,false,2)
	if count < lines.size():
		var next: Array = lines[count]
		var tip := Vector2(next[0],next[1])
		draw_line(tip,tip+Vector2(28,-28),INK,9)
		draw_line(tip+Vector2(4,-4),tip+Vector2(27,-27),Color("e7a34c"),6)
	draw_set_transform(Vector2.ZERO)




