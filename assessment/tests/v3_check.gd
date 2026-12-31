extends SceneTree

var game
var capture := DisplayServer.get_name()!="headless"
var record := "user://v3_check_%d.json"%Time.get_ticks_usec()
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok:bool,where):
	if !ok:
		printerr("CHECK FAILED ",where)
		failures+=1

func shot(label):
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://.godot/v3_"+label+".png"))

func run():
	var gm = root.get_node("GameManager")
	gm.selected_assessment_story="excursion"
	game = load("res://assessment/scenes/SummerStory.tscn").instantiate()
	game._record_path_override = record
	game._final_path_override = record+".final"
	root.add_child(game)
	game.hero.position=Vector2(292,392)
	game.hero.seated=true
	game.phase="playing"
	game.clear_layer()
	game.say("小雨","我亲戚在海边有住处，可以借给我们住一个星期！")
	await shot("speech")
	for text in ["嗯。","今天的事我想再聊聊，有些地方我还是不明白，你能听听我怎么想的吗？","我亲戚在海边有住处，可以借给我们住一个星期！","这是我今天想和你说的第一件事。".repeat(3)]:
		game.say("小雨",text)
		await process_frame
		var bubble = game.layer.get_child(0)
		var speech = bubble.get_child(0)
		check(bubble.get_global_rect().encloses(speech.get_global_rect()),"bubble overflow "+text)
		check(speech.get_line_count()==speech.get_visible_line_count(),"bubble lines "+text)

	var samples = {}
	for story in game._stories:
		game._items = story.items
		var answers = []
		for i in story.items.size():
			var item=story.items[i]
			game._index=i
			game._show_item()
			game._motion.custom_step(.3)
			await process_frame
			await process_frame
			check(game._option_scroll.get_v_scroll_bar().max_value<=game._option_scroll.size.y+1,item.id+" scroll")
			check(game._prompt.get_content_height()<=game._prompt.size.y+1,item.id+" prompt")
			check(game._options.get_child_count()==5,item.id)
			for button in game._options.get_children():
				var label=button.get_child(1)
				check(label.get_line_count()==label.get_visible_line_count(),item.id+" "+label.text+" "+str(label.get_line_count())+"/"+str(label.get_visible_line_count()))
				check(button.get_rect().end.y<=game._option_scroll.size.y+1,item.id+" clipped")
			if item.id in ["Ex1","T4","Ci2","Co1","Co6","F4"]:
				await shot(item.id)
			answers.append({"item_id":item.id,"option_id":i%5+1,"item_score":item.scores[i%5]})
		samples[story.id]={"answers":answers,"duration_ms":(i_value(story.id)+1)*133555}
	check(game.Chart.summary(game._stories,{}).is_empty(),"no premature result")
	for upper in [false,true]:
		var limits=samples.duplicate(true)
		for story in game._stories:
			for i in story.items.size():
				var points=story.items[i].scores
				limits[story.id].answers[i].option_id=points.find(points.max() if upper else points.min())+1
		var axes=game.Chart.summary(game._stories,limits).radar
		check(axes.size()==6,"six axes")
		for i in 6:
			check(axes[i].low==[1,0,0,0,0,0.5][i] and axes[i].high==[25,24,21,22,23.5,24][i],"axis range")
			check(axes[i].percent==(100.0 if upper else 0.0),"axis endpoint")
	var partial=samples.duplicate(true)
	partial.erase("birthday")
	check(game.Chart.summary(game._stories,partial).is_empty(),"four stories locked")
	partial=samples.duplicate(true)
	partial.birthday.answers.pop_back()
	check(game.Chart.summary(game._stories,partial).is_empty(),"32 choices locked")
	var map=load("res://assessment/scenes/Town.tscn").instantiate()
	root.add_child(map)
	map.completed=samples
	map.show_chart(game.Chart.summary(game._stories,samples))
	check(map.modal.visible,"town chart")
	map.modal.queue_free()
	await process_frame
	check(!map.modal,"town chart close")
	map.queue_free()
	await process_frame
	game._items=game._stories[0].items
	game._index=5
	game._selected_option=0
	game.panel.hide()
	game.invite(5,"我还是希望大家能一起去。")
	await shot("invite")
	game.open_chat(5)
	for phrase in ["我也想去。","你怎么想？","我有点难过。"]:
		game.chat.submit(phrase)
	check(game.chat.history[5].size()==7,"conversation")
	await shot("chat")
	game.chat.close()
	await process_frame
	check(game.phase=="playing","resume")
	game._answers.assign(samples.excursion.answers)
	var f = FileAccess.open(record,FileAccess.WRITE)
	f.store_string(JSON.stringify({"stories":samples}))
	f.close()
	game._finish_story()
	await process_frame
	await shot("result")
	var chart=game.get_child(-1)
	check(chart.get_script()==game.Chart,"chart on completion")
	if chart.get_script()==game.Chart:
		for i in chart.TOPICS.size():
			for n in chart.TOPICS[i][2].size():
				chart.detail(i,n)
				await process_frame
		await shot("detail")
		chart.scores()
		await shot("scores")
		chart.overview()
		chart.letter()
		await create_timer(.4).timeout
		await shot("letter")
		chart.overview()
		chart.queue_free()
	await process_frame
	game._motion.custom_step(.3)
	await shot("album")
	game.open_chat(-1)
	game.chat.submit("嗨！")
	game.chat.select(5)
	game.chat.submit("我想再听听。")
	check(game.chat.history[4].size()==3 and game.chat.history[5].size()==3,"separate roles")
	await shot("roster")
	game.chat.close()
	await process_frame
	check(game.phase=="saved","back to album")
	var persisted=FileAccess.get_file_as_string(record)
	check(!persisted.contains("我也想去。") and persisted.contains("duration_ms"),"record privacy")
	for chapter_id in 5:
		game._story_index=chapter_id
		game.open_chat(-1)
		for guest in game.chat.GUESTS[chapter_id]:
			game.chat.select(guest)
			game.chat.submit("你当时怎么想？")
			check(game.chat.history[guest].size()==3,"guest "+str(guest))
		game.chat.close()
		await process_frame
	game.queue_free()
	await process_frame
	for path in [record,record+".final"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("V3 checks, failures = ",failures)
	quit(int(failures>0))

func i_value(id):
	return ["excursion","teamwork","moving","festival","birthday"].find(id)
