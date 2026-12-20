extends SceneTree
## Drawn phone-scale title proof. Runs with a real renderer in tools/pirate_autoplay.sh.
## Checks the actual touch rectangles and writes a still only after a frame has drawn.

func _initialize() -> void:
	await process_frame
	var shots := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=")
	change_scene_to_file("res://scenes/title.tscn")
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var title := current_scene
	var menu := title.get_node("PlankMenu")
	var transform := root.get_final_transform()
	var viewport := transform * root.get_visible_rect()
	var rects: Array[Rect2] = []
	for name in ["NewGame", "Continue", "Settings"]:
		var button := menu.get_node(name) as Button
		var rect := transform * button.get_global_rect()
		if rect.size.x < 48.0 or rect.size.y < 48.0 or not viewport.encloses(rect):
			push_error("TITLE PHONE FAIL: %s touch rect %s outside %s" % [name, rect, viewport])
			quit(1)
			return
		for previous in rects:
			if rect.intersects(previous):
				push_error("TITLE PHONE FAIL: overlapping touch rectangles")
				quit(1)
				return
		rects.append(rect)
	var diorama: Node = title.get_node("Diorama")
	var first: Vector3 = diorama.camera.position
	await create_timer(0.45).timeout
	await RenderingServer.frame_post_draw
	if diorama.camera.position.distance_to(first) <= 0.001:
		push_error("TITLE PHONE FAIL: camera did not drift")
		quit(1)
		return
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or not menu.get_node("Continue").disabled:
		push_error("TITLE PHONE FAIL: missing drawn frame or invalid continue state")
		quit(1)
		return
	if shots != "":
		var output := "%s/title_%dx%d.png" % [shots, image.get_width(), image.get_height()]
		if image.save_png(output) != OK:
			push_error("TITLE PHONE FAIL: cannot save still")
			quit(1)
			return
	print("TITLE PHONE PASS (%dx%d, three 48px+ touch targets, disabled Continue, live drift)" % [image.get_width(), image.get_height()])
	quit()
