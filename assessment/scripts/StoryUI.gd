extends RefCounted

const TITLES = ["夏日计划","小组合作","搬家那天","校园艺术节","生日愿望"]
const INK := Color("48342d")
const TEAL := Color("23625b")
const PAPER := Color("fff3d6")
const HONEY := Color("ffd484")
const RUST := Color("a54c32")
const BOY = preload("res://assets/characters/player.png")
const GIRL = preload("res://assets/characters/jiyunyue.png")

static func box(fill: Color, edge: Color, border := 2, radius := 7, shadow := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color("321d1b55")
	style.shadow_size = shadow
	style.shadow_offset = Vector2(0,shadow)
	return style

static func place(parent: Control, node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
	parent.add_child(node)

static func panel(parent: Control, rect: Rect2, fill := PAPER) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel",box(fill,INK,3,10,4))
	place(parent,p,rect)
	return p

static func label(parent: Control, rect: Rect2, value: String, font := 17, color := INK) -> Label:
	var l := Label.new()
	l.text = value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",font)
	place(parent,l,rect)
	return l

static func button(parent: Control, rect: Rect2, value: String, action: Callable, light := false) -> Button:
	var b := Button.new()
	b.text = value
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_stylebox_override("normal",box(Color("fffaf0") if light else TEAL,Color("dbc199") if light else INK))
	b.add_theme_stylebox_override("hover",box(Color("ffedbf") if light else Color("32796a"),TEAL if light else INK))
	b.add_theme_stylebox_override("pressed",box(HONEY,INK))
	b.add_theme_stylebox_override("focus",box(Color.TRANSPARENT,Color("e59441")))
	b.add_theme_stylebox_override("disabled",box(Color("ddd0b4"),Color("c3ad88")))
	for state in ["font_color","font_hover_color","font_focus_color"]:
		b.add_theme_color_override(state,INK if light else PAPER)
	b.add_theme_color_override("font_pressed_color",INK)
	b.add_theme_color_override("font_disabled_color",Color("716452"))
	b.pressed.connect(action)
	place(parent,b,rect)
	return b


static func demo_path() -> String:
	if "--town-demo" not in OS.get_cmdline_user_args():
		return ""
	if not GameManager.has_meta("town_demo"):
		GameManager.set_meta("town_demo","user://town_demo_%d.json"%int(Time.get_unix_time_from_system()*1000))
	return GameManager.get_meta("town_demo")

static func keepsake(card:Control,index:int,style:=0):
	var souvenir
	var caption:String
	if index==4:
		souvenir = preload("res://assessment/scripts/BirthdayProp.gd").new()
		souvenir.kind = "card"
		souvenir.fruit = clampi(style%3,0,2)
		souvenir.icing = clampi(floori(style/3.0),0,2)
		souvenir.candles = 7
		souvenir.position = Vector2(269,157)
		souvenir.scale = Vector2.ONE*1.22
		caption = "生日愿望卡  ·  把这晚的烛光留在这里"
	elif index==3:
		souvenir = preload("res://assessment/scripts/FestivalProp.gd").new()
		souvenir.kind = "medal"
		souvenir.position = Vector2(269,157)
		souvenir.scale = Vector2.ONE*1.6
		caption = "校园艺术节 · 小鸡徽章已收入纪念册"
	elif index==1:
		souvenir = preload("res://assessment/scripts/TeamFurniture.gd").new()
		souvenir.kind = "page"
		souvenir.variant = 1+int(GameManager.assessment_avatar==GIRL)
		souvenir.position = Vector2(269,152)
		souvenir.scale = Vector2.ONE*.61
		caption = "学年漫画册 · 草稿影印页已收入纪念册"
	else:
		souvenir = preload("res://assessment/scripts/MovingProp.gd").new()
		souvenir.kind = "painting"
		souvenir.active = true
		souvenir.position = Vector2(269,229)
		souvenir.scale = Vector2.ONE*1.45
		caption = "送别画纪念卡已收入纪念册  ·  原画留在老家"
	card.add_child(souvenir)
	label(card,Rect2(0,250,538,40),caption,17)
