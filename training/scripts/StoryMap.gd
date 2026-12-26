extends Control

# Overview for the existing walkable campus. Chapter IDs stay in save-file order.
const UI = preload("res://training/scripts/JourneyUI.gd")
const Cast = preload("res://training/scripts/SchoolCast.gd")
const Pet = preload("res://training/scripts/Tuantuan.gd")
const MAP = preload("res://assets/bg/schoolyard.png")
const TITLES := ["小测前的几分钟","枕头下的两张纸","谁碰了我的模型？","画展角落里的她","群里多了一张照片"]
const CLUES := [
	"纪云月在教学楼前翻书包。我们去看看她在找什么吧！",
	"长椅旁的红邮筒里露出一角信纸。是谁写的呢？",
	"孙浩在球场向你招手。他好像知道小模型出了什么事。",
	"画展快开始了，吴子涵却躲在角落。去看看她吧！",
	"池塘边传来消息提示。班级群里怎么突然这么热闹？"
]
const CENTERS := [Vector2(170,230),Vector2(445,444),Vector2(177,444),Vector2(794,230),Vector2(731,444)]
const Props = preload("res://training/scripts/StoryProps.gd")
# Illustrative paths on the overview. Campus uses the walkable grid after selection.
const ROUTES := [
	[Vector2(445,304),Vector2(170,294)],
	[Vector2(482,349),Vector2(496,397)],
	[Vector2(445,315),Vector2(272,316),Vector2(247,362)],
	[Vector2(515,304),Vector2(794,294)],
	[Vector2(484,349),Vector2(503,433),Vector2(650,433)]
]
var props := Props.new()
var next := -1
var clock := 0.0
var guide: Button
var stops: Array[Button] = []
var mascot: Control

func _button(text: String, rect: Rect2, action: Callable, green := false) -> Button:
	var button := Button.new()
	UI.dress(button,green)
	button.position = rect.position
	button.size = rect.size
	button.text = text
	button.focus_mode = FOCUS_NONE
	button.add_theme_font_size_override("font_size",17)
	button.pressed.connect(action)
	add_child(button)
	return button

func setup(walk: Callable, explore: Callable, places: Callable) -> void:
	size = Vector2(960,600)
	texture_filter = TEXTURE_FILTER_NEAREST
	for i in TITLES.size():
		var done: bool = GameManager.TRAINING_TITLES[i] in GameManager.training_stamps
		if not done and next < 0:
			next = i
		var pos: Vector2 = CENTERS[i]
		var hit := Button.new()
		hit.flat = true
		hit.focus_mode = FOCUS_NONE
		hit.size = Vector2(148,86)
		hit.position = pos-Vector2(71,85)
		hit.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		hit.pressed.connect(walk.bind(i))
		add_child(hit)
		var title: String = TITLES[i]+("  ✓" if done else "")
		var label := _button(title,Rect2(pos-Vector2(101,-7),Vector2(202,39)),walk.bind(i),i==next)
		stops.append(label)
	UI.label(self,"校园故事地图",Rect2(24,3,195,46),23,UI.CREAM)
	UI.label(self,"故事印章   %d / 5" % GameManager.training_stamps.size(),Rect2(211,5,170,43),17,UI.GOLD)
	UI.label(self,"点故事去看看",Rect2(392,5,145,43),17,UI.CREAM)
	_button("更多地点",Rect2(671,7,121,38),places)
	_button("自由探索",Rect2(805,7,136,38),explore)
	_button("心灵便利店",Rect2(401,97,158,37),walk.bind(5),true)
	var footer := UI.frame(self,Rect2(14,511,932,79))
	UI.label(footer,"团团",Rect2(90,2,120,33),17,UI.TEAL)
	var clue: String = CLUES[next] if next >= 0 else "五枚印章都集齐啦！点故事可以重温，也可以回店摆放纪念品。"
	UI.label(footer,clue,Rect2(90,29,653,40),18)
	guide = _button("带我去   E" if next>=0 else "回小店   E",Rect2(779,528,147,45),walk.bind(next if next>=0 else 5),true)
	mascot = Control.new()
	mascot.position = Vector2(48,64)
	mascot.scale = Vector2(3,3)
	mascot.mouse_filter = MOUSE_FILTER_IGNORE
	footer.add_child(mascot)
	mascot.draw.connect(func(): Pet.paint(mascot,Vector2.ZERO,clock,6 in GameManager.campus_stars))
	mascot.name = "Guide"

func _process(delta: float) -> void:
	clock += delta
	mascot.queue_redraw()
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(MAP,Rect2(0,-18,960,600),false)
	draw_rect(Rect2(0,0,960,54),UI.TEAL)
	draw_rect(Rect2(0,51,960,4),UI.GOLD)
	if next>=0:
		var route: Array = ROUTES[next]
		var start: Vector2 = route[0]
		for k in range(1,route.size()):
			var point: Vector2 = route[k]
			var count := ceili(start.distance_to(point)/14)
			for i in count:
				var p := start.lerp(point,float(i)/count)
				draw_circle(p,5,Color("94532e"))
				draw_circle(p,3.5,UI.GOLD if (i-int(clock*7))%4==0 else UI.CREAM)
			start = point
	Cast.draw(self,"阿朵",Vector2(480,230),86,Cast.HAPPY,clock)
	draw_texture_rect_region(GameManager.student_texture(),Rect2(446,264,68,80),GameManager.Student.region(0))
	var tip := 250+roundi(sin(clock*4)*3)
	draw_colored_polygon(PackedVector2Array([Vector2(470,tip),Vector2(490,tip),Vector2(480,tip+11)]),UI.INK)
	draw_colored_polygon(PackedVector2Array([Vector2(474,tip+2),Vector2(486,tip+2),Vector2(480,tip+8)]),UI.GOLD)
	for i in [0,2,3,4]:
		var done: bool = GameManager.TRAINING_TITLES[i] in GameManager.training_stamps
		var mood: int = Cast.CALM if done else [Cast.WORRIED,0,Cast.THINKING,Cast.SAD,Cast.CALM][i]
		Cast.draw(self,["纪云月","","孙浩","吴子涵","陈宇"][i],CENTERS[i]-Vector2(32,0),81,mood,clock)
	for i in 5:
		props.paint(self,i,Props.PROP_POINTS[i],1.0)
