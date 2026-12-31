extends Control

signal arrived
const UI = preload("res://assessment/scripts/StoryUI.gd")
const Avatar = preload("res://training/scripts/StudentAvatar.gd")
const Cast = preload("res://assessment/scripts/SummerCast.gd")
const CAMPUS = preload("res://assets/bg/campus.png")
var hero = Cast.new()
var other: Texture2D
var caption: Label
var t := 0.0
var finished := false
var rang := false

func _ready():
	texture_filter = TEXTURE_FILTER_NEAREST
	var style = GameManager.student.duplicate()
	if not style.is_empty():
		other = Avatar.new().sheet(style)
	hero.role = int(GameManager.assessment_avatar==UI.GIRL)
	hero.facing = 2
	hero.scale = Vector2.ONE*4
	hero.position = Vector2(480,465)
	add_child(hero)
	caption = UI.label(self,Rect2(30,513,900,58),"",22,UI.PAPER)
	caption.add_theme_constant_override("outline_size",7)
	caption.add_theme_color_override("font_outline_color",Color("242039"))
	UI.button(self,Rect2(837,20,99,36),"跳过  ›",finish,true)
	modulate.a = 0
	create_tween().tween_property(self,"modulate:a",1.0,.35)

func finish():
	if finished:
		return
	finished = true
	set_process(false)
	arrived.emit()

func _process(delta):
	t += delta
	if t>.65 and !rang:
		rang = true
		GameManager.play_doorbell()
	hero.visible = t<2.55
	hero.pose = "walk" if t>1.35 else ""
	hero.position.y = roundf(465-85*smoothstep(1.35,2.5,t))
	caption.text = "信封上的星星，刚好嵌进了门锁。" if t<1.55 else ("门后吹来一阵风，星光落在了我的衣袖上。" if t<3.1 else "是我熟悉的样子。阿朵还在店里等我！")
	queue_redraw()
	if t>=(5.45 if other else 2.57):
		finish()

func box(x,y,w,h,c):
	draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),Color(c))

func star(x,y,r,c):
	box(x-r,y-2,2*r,4,c)
	box(x-2,y-r,4,2*r,c)
	box(x-r*.45,y-r*.45,r*.9,r*.9,c)

func _draw():
	var dawn = smoothstep(2.5,3.5,t)
	var open = smoothstep(.68,1.55,t)
	for i in 30:
		var night = Color("171933").lerp(Color("805892"),i/29.0)
		box(0,i*20,960,20,night)
	if dawn>0:
		var src = CAMPUS.get_size()
		draw_texture_rect_region(CAMPUS,Rect2(0,0,960,600),Rect2(0,0,src.y*1.6,src.y),Color(1,1,1,dawn))
		box(0,0,960,600,Color(.12,.13,.29,dawn*.43))
	for i in 65:
		var x = (i*193+81)%960
		var y = fposmod(i*73-t*(6+i%9),495)
		star(x,y,3+2*sin(t*3+i),Color(1,.92,.66,.55+.34*sin(i+t*3)))
	for i in 10:
		box(0,469+14*i,960,14,Color("52436d").lerp(Color("241f42"),i/9.0))
	for i in 8:
		var w = 420-i*39
		box(480-w,459-i*9,w*2,10,"443865" if i%2 else "655480")
		box(480-w,459-i*9,w*2,2,"a98cb7")
	for i in 3:
		var pad = 32-i*12
		box(350-pad,106-pad,260+pad*2,294+pad,["30273e","f5b870","733e52"][i])
	box(350,106,260,294,"fff1ac")
	for i in 22:
		box(358,114+i*13,244,13,Color("5445aa").lerp(Color("fff7c2"),i/21.0))
	for i in 33:
		star(368+i*107%222,128+fposmod(i*71-t*39,256),4+i%6,"fff7c5")
	for side in [-1,1]:
		var w = 130-open*118
		var x = 350 if side<0 else 610-w
		box(x,106,w,294,"352c48")
		box(x+3,111,w-6,284,"277678")
		if w>32:
			for y in [124,245]:
				box(x+9,y,w-18,110,"ffc780")
				box(x+13,y+4,w-26,102,"205460")
	for i in 10:
		box(320+i*32,66,32,28,"f08b60" if i%2 else "ffe1a0")
		box(324+i*32,94,24,6,"b3574d" if i%2 else "f9b976")
	star(480,75,23,"ffda7e")
	star(480,75,12,"fffbd3")
	if t<1.2:
		var y = 201-31*smoothstep(0,.65,t)
		box(444,y,72,46,"492c45")
		box(448,y+4,64,38,"fff2ca")
		for i in 8:
			for side in [-1,1]:
				box(478+side*i*4,y+23-i*2,4,3,"c68859")
		star(480,y+23,10,"f0923d")
	if other and t>=2.55:
		var walk = smoothstep(2.65,3.95,t)
		var frame = int(t*8)%4 if walk<1 else 0
		draw_texture_rect_region(other,Rect2(396,209+63*walk,168,196),Avatar.region(0,frame))
	for i in 22:
		var angle = i*TAU/22+t*.45
		var r = 100+fposmod(53*i+t*70,320)
		star(480+cos(angle)*r,270+sin(angle)*r*.66,4+i%7,Color(1,.93,.56,open*.85))
	var light = smoothstep(2.05,2.5,t)*(1.0-smoothstep(2.64,3.26,t))
	box(0,0,960,600,Color(1,.97,.8,light))
	hero.modulate.a = 1-light
