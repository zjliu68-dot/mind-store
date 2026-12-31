extends SceneTree

func _initialize():
	run.call_deferred()

func shot(id):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/v3_"+id+".png")

func run():
	if "--town-demo" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var gm = root.get_node("GameManager")
	var preview = "--preview" in OS.get_cmdline_user_args()
	var path = "user://invitation_preview.json" if preview else "user://invite_demo_%d.json"%Time.get_ticks_usec()
	gm.set_meta("town_demo",path)
	gm.assessment_avatar = load("res://assets/characters/player.png")
	var records = {}
	for story in JSON.parse_string(FileAccess.get_file_as_string("res://assessment/data/dcsej_full.json")).stories:
		var answers = []
		for i in story.items.size():
			answers.append({"item_id":story.items[i].id,"option_id":1+i%5})
		records[story.id]={"answers":answers}
	if not preview:
		var partial = records.duplicate(true)
		partial.birthday.answers.pop_back()
		var temp = FileAccess.open(path,FileAccess.WRITE)
		temp.store_string(JSON.stringify({"stories":partial}))
		temp.close()
		gm.offline_mode=true
		var home=load("res://shared/scenes/Home.tscn").instantiate()
		root.add_child(home)
		current_scene=home
		home._on_start_pressed()
		await create_timer(1.25).timeout
		assert(current_scene.scene_file_path=="res://assessment/scenes/Town.tscn")
		assert(!current_scene.unlocked and gm.is_assessment_mode())
		current_scene.near=5
		current_scene._interact()
		current_scene._train()
		assert(!current_scene.leaving and gm.is_assessment_mode())
		current_scene.queue_free()
		await process_frame
		print("HOME AND LOCK OK")
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"stories":records}))
	file.close()
	var town=load("res://assessment/scenes/Town.tscn").instantiate()
	root.add_child(town)
	current_scene=town
	if preview and "--fresh-door" in OS.get_cmdline_user_args():
		town._invited()
		town.delivery.pressed.emit()
		return
	town.show_chart({})
	if preview:
		return
	gm.student={}
	town.modal.mail.pressed.emit()
	await create_timer(.4).timeout
	await shot("letter")
	town.modal.accepted.emit()
	await process_frame
	await shot("route")
	town.delivery.pressed.emit()
	for i in 150:
		if town.modal:
			break
		town._process(.04)
	assert(town.near==5 and town.modal and town.invited)
	await shot("door")
	town._train()
	await create_timer(1.5).timeout
	await shot("portal")
	await create_timer(3.75).timeout
	assert(current_scene.scene_file_path==gm.FITTING_ROOM and current_scene.draft.look==1)
	var room=current_scene
	assert(room.first_visit and !room.editing and room.intro)
	await shot("wake")
	room.advance.pressed.emit()
	await create_timer(1.35).timeout
	assert(room.step==2)
	await shot("mirror")
	room.advance.pressed.emit()
	await create_timer(.65).timeout
	await shot("tuantuan")
	room.advance.pressed.emit()
	room.advance.pressed.emit()
	await create_timer(.75).timeout
	assert(room.editing and !room.intro and room.tab==3)
	await shot("register")
	current_scene._choose_tab(3)
	current_scene._try_on(1)
	assert(current_scene.draft.outfit==1 and gm.student.is_empty())
	await create_timer(.5).timeout
	await shot("outfit")
	DirAccess.remove_absolute(path)
	print("INVITATION OK")
	quit()
