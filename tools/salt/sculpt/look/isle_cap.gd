extends SceneTree
# -- out tier ports(comma) [foot x,y]
func _initialize(): go.call_deferred()
func go():
	var a=OS.get_cmdline_user_args(); root.size=Vector2i(1560,720); root.msaa_3d=Viewport.MSAA_4X; load("res://scripts/salt/look.gd").force=a[1]
	var V=load("res://scripts/pirate/voyage.gd")
	for k in a[2].split(","):
		var L=load("res://scripts/pirate/nearwater_rules.gd").new(); L.open(2,0); L.port=int(k); L.foot=Vector2(float(a[3]),float(a[4])) if a.size()>4 else Vector2(0,2.6)
		var v=V.new(); v.create(0,2,[1,1,1,0,0,0],7); v.step="answer"
		for f in [["user://pirate_nearwater_v1.json",L.snapshot()],["user://pirate_voyage_v1.json",v.snapshot()]]: var h=FileAccess.open(f[0],FileAccess.WRITE); h.store_string(JSON.stringify(f[1])); h.close()
		var p=(load("res://scenes/pirate/nearwater.tscn") as PackedScene).instantiate(); root.add_child(p)
		for i in 60: await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s_%s.jpg"%[a[0],k],0.9)
		print("OK ",k," port ",p.logbook.port," tris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		p.queue_free(); await physics_frame; await physics_frame
	quit()
