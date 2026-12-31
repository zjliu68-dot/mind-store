extends SceneTree
const STORY = "res://assessment/scenes/SummerStory.tscn"
var capture := DisplayServer.get_name()!="headless"
var manager
var record := "user://chapters_check_%d.json"%Time.get_ticks_usec()

func _initialize():
	run.call_deferred()

func shot(label):
	if "--v3" in OS.get_cmdline_user_args() and !str(label).begins_with("v3_bubble_") and label not in ["T3","Co1","F5","Ci2"]:
		return
	if "--seating" in OS.get_cmdline_user_args() and not label.begins_with("cake_layer_") and label not in ["dinner1","dinner2","Co1","birthday_dining2","birthday_cake4","birthday_album","birthday_cake3"]:
		return
	if "--wings" in OS.get_cmdline_user_args() and label!="festival_wings":
		return
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://.godot/"+label+".png"))

func run():
	manager = root.get_node("GameManager")
	var town = load("res://assessment/scenes/Town.tscn").instantiate()
	root.add_child(town)
	await process_frame
	await shot("choose")
	town._start(town.UI.GIRL)
	await process_frame
	await shot("map")
	for index in [1,2,3,4]:
		town._keepsake(index)
		assert(town.modal.visible)
		town._book()
	town._close()
	town.queue_free()
	await process_frame
	Engine.time_scale=8 if capture else 30
	for c in ([1,2] if "--seating" in OS.get_cmdline_user_args() else [4] if "--wings" in OS.get_cmdline_user_args() else range(1 if capture else 5)):
		var ids = ["teamwork"] if "--team" in OS.get_cmdline_user_args() else ["teamwork","moving","festival","birthday"]
		if "--pair" in OS.get_cmdline_user_args():
			ids=["teamwork","moving"]
		if "--moving" in OS.get_cmdline_user_args():
			ids=["moving"]
		if "--festival" in OS.get_cmdline_user_args():
			ids=["festival"]
		if "--birthday" in OS.get_cmdline_user_args():
			ids=["birthday"]
		for id in ids:
			if id=="birthday":
				manager.assessment_avatar=town_avatar(c)
			manager.selected_assessment_story=id
			var game=load(STORY).instantiate()
			game._record_path_override=record
			game._final_path_override=record+".result"
			root.add_child(game)
			if id=="teamwork":
				game.chapter.test_run=true
				await create_timer(3).timeout
				await shot("team_open")
			var visited := 0
			var sketched := false
			var snapped := false
			var performed := false
			var retried := false
			var seated := false
			var retry := false
			var deadline=Time.get_ticks_msec()+90000
			while game.phase!="saved":
				if Time.get_ticks_msec()>deadline:
					print("TIMEOUT ",id,game.phase)
					quit(1)
					return
				game.unlock=0
				if id=="birthday" and !game._pending_record.is_empty():
					assert(retry and game._next.visible and not game._next.disabled)
					game._record_path_override=record
					game._on_next_pressed()
					continue
				match game.phase:
					"invite":
						await shot("v3_bubble_"+str(game._items[game._index].id))
						game.continue_story()
					"birthday":
						var ch=game.chapter
						if ch.recipe<4:
							assert(game.hero.z_index==0)
							assert(game._background.z_index<game._story_stage.z_index)
							assert(game._story_stage.z_index+4<game.layer.z_index)
							if ch.flames in [0,7] and "--seating" in OS.get_cmdline_user_args():
								await shot("cake_layer_%d_%d"%[c,ch.recipe])
						if ch.recipe==3 or (ch.recipe==4 and ch.plates in [3,5,6]):
							await shot("birthday_cake"+str(ch.recipe))
						if c==4:
							retry=true
							game._record_path_override=record+"/missing.json"
							ch.finish()
						else:
							var i = c%ch.choices.size()
							while ch.choices[i].disabled:
								i=(i+1)%ch.choices.size()
							ch.pick(i)
					"practice":
						await shot("practice")
						if c==2 and !retried:
							retried=true
							game.chapter.imitate(1)
						else:
							game.chapter.imitate(game.chapter.practice)
					"flip":
						await shot("team_flip")
						game.chapter.interact()
					"playing":
						if id=="birthday" and game.hero.seated and !seated:
							assert(game.hero.facing==1 and game.chapter.people[11].facing==-1)
							await create_timer(.43).timeout
							await shot("dinner"+str(c))
							seated=true
						if id=="festival" and game.chapter.live and !performed:
							for kid in game.chapter.people.values():
								assert(kid.position.y>270 and kid.position.y<520)
							await create_timer(.65).timeout
							await shot("festival_live" if game.chapter.joining else "festival_wings")
							performed=true
						if id=="moving" and !snapped and game.hero.pose=="phone":
							await shot("camera")
							snapped=true
						if id=="teamwork" and !sketched and game.chapter.location=="studio" and game.chapter.board.ink>.52:
							await shot("team_sketch")
							sketched=true
					"explore":
						var team=game.chapter
						if team.route.is_empty() and team.intended=="":
							var destination=team.points.keys().back()
							if id=="festival" and c==2 and team.points.has("取羽衣"):
								destination="取羽衣"
							elif id=="teamwork" and c==1 and team.location=="hall" and visited==0:
								destination="回教室"
								visited=1
							elif id=="teamwork" and c==1 and team.location=="studio" and game._index==1 and visited==1:
								destination="去走廊"
								visited=2
							await shot(("festival_"+destination if id=="festival" else id+"_"+team.location+str(game._index)))
							if destination=="拍下送别画":
								await shot("before_photo")
							print("navigate ",destination)
							team.go(destination,team.points[destination])
					"object","collect","resume":
						await shot(game.chapter.current+game.phase)
						game.unlock=0
						game.advance()
					"question":
						var item=game._items[game._index]
						if id in ["teamwork","moving","festival","birthday"]:
							assert(game._prompt.text==item.prompt)
							assert(game.panel.get_node("Collapse").visible)
							game._toggle_panel()
							assert(game._toggle.visible)
							game._toggle_panel()
						if id=="birthday" and capture:
							await create_timer(.32).timeout
						await shot(item.id)
						game.unlock=0
						game._on_option_pressed(c)
						game._on_option_pressed(c)
						assert(game._answers.size()==game._index+1)
						assert(game._answers.back().item_score==item.scores[c])
					"reply":
						game._on_next_pressed()
				await process_frame
			await shot(id+"_album")
			assert(game._next.visible)
			var data=JSON.parse_string(FileAccess.get_file_as_string(record))
			assert(data.stories[id].answers.size()==game._items.size())
			if id=="birthday":
				assert(data.stories[id].card_style==game.chapter.card_style())
				var book=load("res://assessment/scenes/Town.tscn").instantiate()
				root.add_child(book)
				book.completed=data.stories
				book._keepsake(4)
				var saved_card=book.modal.get_child(0).get_child(1)
				assert(saved_card.icing==game.chapter.icing and saved_card.fruit==game.chapter.fruit)
				book.queue_free()
			print(id," ",c," ",game._answers.size())
			game.queue_free()
			await process_frame
	DirAccess.remove_absolute(record)
	for player in root.get_node("GameManager").get_children():
		if player is AudioStreamPlayer:
			player.stop()
	if "--fixed-fps" in OS.get_cmdline_args():
		# Allow the real-time audio mixer to release playback in accelerated tests.
		OS.delay_msec(600)
	await create_timer(.65,true,false,true).timeout
	quit()





func town_avatar(c):
	var ui = load("res://assessment/scripts/StoryUI.gd")
	return ui.BOY if c%2==0 else ui.GIRL

