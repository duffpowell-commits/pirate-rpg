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
	var ship_rect: Rect2 = diorama.ship_screen_bounds()
	var frame := Rect2(Vector2.ZERO, Vector2.ONE)
	if not frame.encloses(ship_rect) or ship_rect.size.x < 0.28 or ship_rect.size.y < 0.25:
		push_error("TITLE PHONE FAIL: full ship is not framed readably: %s" % ship_rect)
		quit(1)
		return
	var actual: Rect2 = diorama.get_global_rect()
	var ship_px := transform * Rect2(actual.position + ship_rect.position * actual.size, ship_rect.size * actual.size)
	for r in rects:
		if r.intersects(ship_px):
			push_error("TITLE PHONE FAIL: ship overlaps menu")
			quit(1)
			return
	var sign := title.get_node("Banner") as Node2D
	var sign_px := transform * Rect2(sign.position + Vector2(257, 193) * sign.scale, Vector2(830, 385) * sign.scale)
	if sign_px.intersects(ship_px):
		push_error("TITLE PHONE FAIL: sign obscures projected ship")
		quit(1)
		return
	print("TITLE SHIP FRAME PASS: %s; approved sign and planks separate" % ship_px)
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
