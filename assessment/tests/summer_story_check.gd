extends SceneTree
var game
func _initialize():
	if "--summer" not in OS.get_cmdline_user_args():
		quit(1)
		return
	run.call_deferred()

func snap(label):
	await create_timer(.2,true,false,true).timeout
	if DisplayServer.get_name()!="headless":
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../夏日计划组会/"+label+".png"))

func press(key):
	var event = InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func run():
	Engine.time_scale=3 if DisplayServer.get_name()!="headless" else 12
	for c in range(5 if DisplayServer.get_name()=="headless" else 1):
		game = load("res://assessment/scenes/SummerStory.tscn").instantiate()
		root.add_child(game)
		if c==0:
			await snap("01选角")
		assert(game.memory.spoken_line("我撇了撇嘴，“说得轻巧。”","回退")=="回退")
		assert(game.memory.spoken_line("“我还是想一起去。”","回退")=="我还是想一起去。")
		game.start((c+1)%2)
		if c==0:
			await snap("02庭院")
		var click = InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=true
		click.position=Vector2(292,330)
		root.push_input(click,true)
		click.pressed=false
		root.push_input(click,true)
		print("mouse ",game.auto_walk)
		if c==0 and DisplayServer.get_name()!="headless":
			while game.hero.pose!="wave":
				await process_frame
			await create_timer(.45).timeout
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../夏日计划组会/招手.png"))
		for i in 6:
			var deadline=Time.get_ticks_msec()+9000
			while game.phase!="question":
				if game.phase=="invite":
					game.continue_story()
				if Time.get_ticks_msec()>deadline:
					print("FAIL ",game.phase,i)
					quit(1)
					return
				await process_frame
			if c==0:
				await snap("题目"+str(i+1))
				print(i," content ",game._prompt.get_content_height()," height ",game._prompt.size.y," options ",game._options.size.y)
			game.unlock=0
			if c==0:
				if i==0:
					click.position=game._option_scroll.get_global_rect().get_center()
					click.button_index=MOUSE_BUTTON_WHEEL_DOWN
					click.pressed=true
					root.push_input(click,true)
					click.pressed=false
					root.push_input(click,true)
					await process_frame
					assert(game._option_scroll.scroll_vertical==0)
					game._option_scroll.scroll_vertical=0
				for step in 5:
					press(KEY_DOWN)
				await process_frame
				assert(game._options.get_child(4).has_focus())
				assert(game._option_scroll.scroll_vertical==0)
				for step in 4:
					press(KEY_UP)
				assert(game._options.get_child(0).has_focus())
				press(KEY_ENTER)
				assert(game._answers.size()==i+1)
			else:
				game._on_option_pressed(c)
			game._on_option_pressed(c)
			if i==4:
				assert(game.hero.seated == (c in [1,2,4]))
			if i==5:
				assert(not game.hero.seated)
			assert(game._answers.size()==i+1)
			assert(game._answers[i].item_score==game._items[i].scores[c])
			if c==0 and i==5:
				await snap("03同行")
			game.unlock=0
			if i in [1,5]:
				while game.phase!="invite":
					await process_frame
				game.continue_story()
			else:
				game._on_next_pressed()
			if i==0:
				if c==0:
					await snap("桌边")
				game.unlock=0
				game.advance()
				if c==0:
					if DisplayServer.get_name()!="headless":
						await RenderingServer.frame_post_draw
						root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../夏日计划组会/翻折页.png"))
					if DisplayServer.get_name()!="headless":
						for scene in ["海边","露营"]:
							while game.layer.get_child_count()!=4:
								await process_frame
							var bubble = game.layer.get_child(2)
							await snap(scene+"气泡")
							assert(bubble.size.x==208)
							while bubble.size.x<960:
								await process_frame
							await snap(scene)
							assert(bubble.size==Vector2(960,600))
							while is_instance_valid(bubble):
								await process_frame
			if i==2 and c==0:
				await create_timer(.35).timeout
				await snap("讨论")
		await create_timer(2.0).timeout
		game.unlock=0
		game.advance()
		print("route ",c," ",game.phase," ",game._answers.size())
		assert(game.phase=="saved")
		var record = JSON.parse_string(FileAccess.get_file_as_string(game._record_path_override))
		assert(record.stories.excursion.answers.size()==6)
		if c==0:
			await snap("04纪念册")
		DirAccess.remove_absolute(game._record_path_override)
		if c==0:
			await sheet()
		game.queue_free()
		await process_frame
	for player in root.get_node("GameManager").get_children():
		if player is AudioStreamPlayer:
			player.stop()
	await create_timer(.65,true,false,true).timeout
	quit()

func sheet():
	game.clear_layer()
	var card = game.UI.panel(game.layer,Rect2(0,0,960,600))
	card.z_index=20
	game.UI.label(card,Rect2(20,6,920,42),"夏日计划    /    角色与动作",22,game.UI.TEAL)
	for i in 6:
		var y=127+i*90
		game.UI.label(card,Rect2(28,y-55,220,32),("" if i<2 else game.Cast.NAMES[i]+"   ·   ")+["男主角","女主角","男生，支持露营","男生，支持海边","女生，展开折页","男生，同行好友"][i],16)
		for j in 4:
			var kid=game.actor(card,i,Vector2(315+j*152,y),2.65)
			kid.facing=[0,1,2,1 if i==5 else 0][j]
			if j==3:
				kid.pose=["wave","wave","talk","talk","map","walk"][i]
		game.UI.label(card,Rect2(818,y-55,108,32),["招手","招手","提问","发言","翻看","同行"][i],16)
	await snap("角色三视图")
	if DisplayServer.get_name()=="headless":
		return
	game.clear_layer()
	var strip = game.UI.panel(game.layer,Rect2(0,0,960,220))
	strip.z_index=20
	for i in 7:
		var sample=game.actor(strip,1,Vector2(60+i*134,166),4)
		sample.seated=true
		sample.facing=1
		sample.pose="wave"
		sample.clock=[0,.14,.3,.5,.7,1,1.15][i]
		sample.set_process(false)
	await RenderingServer.frame_post_draw
	var shot = root.get_texture().get_image()
	shot.get_region(Rect2i(0,0,shot.get_width(),int(shot.get_height()*0.36))).save_png(ProjectSettings.globalize_path("res://../夏日计划组会/挥手分镜.png"))
